extends SceneTree
## Headless balancing sim:  godot --headless --path . --script res://tools/sim.gd [-- runs=200 all act=2]
##   all    -> also every Pawn Shop extra (the Fence, kits); chips, rules and balls are always in the pool
##   act=2  -> Act II runs (8 nights, ending at the Owner)
##   grade=N -> marker grade N (1-9, difficulty ladder)
##   bot=smart -> a bot that builds a team: backs a second spot with copies it owns, prefers chips that play off
##               the ones it has (same family, or chips that feed other chips), skips the rest
##   report  -> also print item, Enforcer, condition and "where runs end" tables (docs/balance_report.md)
##   study bots=smart,columns,... wheels=european,... runs=12 seed0=10000 dump=user://x.json
##           -> the death-risk and pacing study: every run's tables, Cage visits and build growth,
##              dumped as JSON (merge batches with tools/study_report.py). Build bots: see BUILDS.
## Prints clear rates per table for each wheel, using a simple greedy bot.

var offered := {}     ## item id -> times on a Cage counter
var bought := {}      ## item id -> times the bot bought it
var enf := {}         ## enforcer -> [reached, cleared]
var cond := {}        ## table condition -> [reached, cleared]
var ends := {}        ## "N2 High Roller" -> runs that ended there

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Wheels := preload("res://core/wheels.gd")
const Resolver := preload("res://core/resolver.gd")
const RunState := preload("res://core/run_state.gd")
const Profile := preload("res://core/profile.gd")
const Preview := preload("res://core/preview.gd")

var smart := false
var backroom: bool = not ("backroom=0" in OS.get_cmdline_user_args())   ## `backroom=0`: the bot never sells a ball
var nudges: bool = not ("nonudge" in OS.get_cmdline_user_args())   ## `nonudge`: the bot never moves the ball
var strength := false  ## `strength`: rank every item by how much it adds to late-game builds
var stuck := 0          ## runs the bot left stuck in the Cage (a bot bug)
var snapshots := []     ## late-game runs saved for the strength report (run.to_dict())
var run_mode := ""     ## `mode=<id>`: every run in this run mode (Content.STARTERS)
var seed_base := 5000   ## `seed0=5100`: the first seed, so a long sim can be split into batches
var press := 0.0   ## `press=0.6`: paid tables stay open, and the bot presses while its hit chance is at least this
var press_n := [0, 0, 0]   ## paid tables with balls left, presses thrown, presses missed
var playon := false   ## `playon`: keep going past the marker until a table is lost, and report how deep builds get


func _initialize() -> void:
	var runs := 200
	var all := false
	var acts := 1
	var grade := 0
	var want_report := false
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a == "report":
			want_report = true
		if a.begins_with("runs="):
			runs = int(a.substr(5))
		elif a == "all":
			all = true
		elif a == "bot=smart":
			smart = true
		elif a.begins_with("seed0="):
			seed_base = int(a.substr(6))
		elif a.begins_with("press="):
			press = float(a.substr(6))
		elif a == "playon":
			playon = true
		elif a == "strength":
			strength = true
			playon = true
		elif a.begins_with("act="):
			acts = int(a.substr(4))
		elif a.begins_with("mode="):
			run_mode = a.substr(5)
		elif a.begins_with("wheel="):
			only = a.substr(6)
		elif a.begins_with("grade="):
			grade = int(a.substr(6)) - 1
	if "study" in OS.get_cmdline_user_args():
		_study(Profile.default_unlocks())
		quit()
		return
	var unlocks := Profile.default_unlocks()
	if all:
		for e in Profile.catalogue():
			unlocks.append(e.id)
	print("== Fairness: plain one-unit bets ==")
	for id in Wheels.ORDER:
		var f = preload("res://core/felt_state.gd").new(id)
		f.add_chip("bet", "RED", 2)
		print("  %-12s pockets %2d  even-money EV/unit %+.4f" % [id, f.board.pockets.size(), Resolver.expected_value(f).net / 2.0])
	print("== Bot runs (%d per wheel, %s pool, %s bot) ==" % [runs, "full" if all else "starting", "smart" if smart else "greedy"])
	for id in Wheels.ORDER:
		if only == "" or id == only:
			sim_wheel(id, runs, unlocks, acts, grade)
	if want_report:
		print_report()
	if strength:
		strength_report(unlocks)
	quit()


## How much each item adds to the late-game builds in `snapshots`: its best placement's gain in
## expected Take per spin, as a share of the build's Take (so big and small builds weigh the
## same). Chips at level 1; House Rules added; felt upgrades on their best target.
func strength_report(unlocks: Array) -> void:
	var picked := []
	var step: int = maxi(1, snapshots.size() / 10)
	for i in range(0, snapshots.size(), step):
		picked.append(snapshots[i])
	print("== Strength: %d late-game builds (night 4+) ==" % picked.size())
	var runs := []
	for d in picked:
		var r = RunState.new()
		r.start_run(1, d.wheel_id, unlocks)
		if r.from_dict(d):
			runs.append(r)
	var cats := [["CHIPS", Content.CHIPS], ["HOUSE RULES", Content.HOUSE_RULES], ["FELT UPGRADES", Content.UPGRADES]]
	if "rules_only" in OS.get_cmdline_user_args():
		cats = [["HOUSE RULES", Content.HOUSE_RULES]]
	var cash_gain := {}
	for cat in cats:
		var rows := []
		for id in cat[1]:
			var tot := 0.0
			var n := 0
			for r in runs:
				var base_f = Preview.with_layout(r.felt, r.last_bets)
				var base: float = Resolver.expected_value(base_f).take
				if base <= 0.0:
					continue
				var g := 0.0
				if cat[0] == "CHIPS":
					g = maxf(0.0, best_key(r, id)[1])
				elif cat[0] == "HOUSE RULES":
					# Played, not averaged: the table's spins with the same seed, with and without
					# the rule, so streaks, first/last spins, zeros, extra balls and cash all count.
					if id in r.felt.house_rules:
						continue
					var without: Array = _play_table(r, "")
					var with_r: Array = _play_table(r, id)
					if without[0] <= 0.0:
						continue
					g = (with_r[0] - without[0]) / without[0] * base
					cash_gain[id] = cash_gain.get(id, 0.0) + with_r[1] - without[1]
				elif Content.UPGRADES[id].target == "chip":   # Chip Polish: a level on the best chip
					var fp = base_f.copy()
					var top = null
					for c in fp.perm_chips():
						if top == null or c.value > top.value:
							top = c
					if top != null:
						top.value += 1
						g = Resolver.expected_value(fp).take - base
				else:
					var keys: Array = []
					r.shop["pending_upgrade"] = id
					keys = r._targets_for(id)
					r.shop.erase("pending_upgrade")
					var tried := 0
					for k in keys:
						var bk: Array = r.last_bets.keys() + r.felt.perm_chips().map(func(c): return c.bet)
						if not k in bk:
							continue
						var f = base_f.copy()
						if Board.is_straight(k):
							f.square_upgrades[Board.straight_number(k)] = id
						else:
							f.bet_upgrades[k] = id
						g = maxf(g, Resolver.expected_value(f).take - base)
						tried += 1
						if tried >= 8:
							break
				tot += g / base
				n += 1
			rows.append([id, tot / maxf(1, n), Content.rarity_of(id), cash_gain.get(id, 0.0) / maxf(1, n)])
		rows.sort_custom(func(a, b): return a[1] > b[1])
		print("== %s (gain in Take per spin, %% of the build) ==" % cat[0])
		for i in range(rows.size()):
			print("  %3d  %-20s %-9s %+7.1f%%%s" % [i + 1, rows[i][0], rows[i][2], 100.0 * rows[i][1], ("   cash %+.1f a table" % rows[i][3]) if cat[0] == "HOUSE RULES" else ""])


## Play `src`'s current table from a copy (same seed), with House Rule `rule` added ("" = none):
## [Take scored at the table, cash gained].
func _play_table(src, rule: String) -> Array:
	var r = RunState.new()
	r.start_run(1, src.wheel_id, src.unlocked)
	r.from_dict(src.to_dict())
	if rule != "":
		r.felt.house_rules.append(rule)
	var cash0: int = r.cash
	var take := 0.0
	var guard := 0
	while r.phase == RunState.Phase.TABLE and guard < 40:
		guard += 1
		if not r.table_offer.is_empty():
			r.skip_table_offer()
		bot_bet(r)
		var t0: float = r.table.take
		var res: Dictionary = r.spin()
		take += res.get("take", r.table.get("take", t0) - t0)
	return [take, float(r.cash - cash0)]


func _big(x: float) -> String:
	return preload("res://core/num.gd").num(x)


func _bump(d: Dictionary, k: String, i: int = -1) -> void:
	if i < 0:
		d[k] = d.get(k, 0) + 1
	else:
		if not d.has(k):
			d[k] = [0, 0]
		d[k][i] += 1


func print_report() -> void:
	print("== Items: bought / offered (bot buys left to right, so read this as 'how often it was in reach') ==")
	var ids: Array = offered.keys()
	ids.sort_custom(func(a, b): return float(bought.get(a, 0)) / offered[a] > float(bought.get(b, 0)) / offered[b])
	for id in ids:
		var nm: String = Content.CHIPS.get(id, Content.UPGRADES.get(id, Content.HOUSE_RULES.get(id, {}))).get("name", id)
		print("  %-22s %5d / %5d  %3.0f%%" % [nm, bought.get(id, 0), offered[id], 100.0 * bought.get(id, 0) / offered[id]])
	print("== Enforcers: cleared / reached ==")
	for e in enf:
		print("  %-22s %4d / %4d  %3.0f%%" % [Content.ENFORCERS[e].name, enf[e][1], enf[e][0], 100.0 * enf[e][1] / maxf(1, enf[e][0])])
	print("== Table conditions: cleared / reached ==")
	for c in cond:
		print("  %-22s %4d / %4d  %3.0f%%" % [Content.CONDITIONS[c].name if Content.CONDITIONS.has(c) else "(none)", cond[c][1], cond[c][0], 100.0 * cond[c][1] / maxf(1, cond[c][0])])
	print("== Where lost runs ended ==")
	var ks: Array = ends.keys()
	ks.sort_custom(func(a, b): return ends[a] > ends[b])
	for k in ks:
		print("  %-26s %4d" % [k, ends[k]])


func sim_wheel(wheel: String, runs: int, unlocks: Array, acts: int = 1, grade: int = 0) -> void:
	var reached := []
	var cleared := []
	var n: int = Content.NIGHTS if acts == 1 else Content.ACT2_NIGHTS
	if playon:
		n = 40
	var depth := []      ## play-on: nights cleared, best spin and biggest table Take per run
	reached.resize(n * 3)
	cleared.resize(n * 3)
	reached.fill(0)
	cleared.fill(0)
	var wins := 0
	for s in range(runs):
		var run = RunState.new()
		run.start_run(seed_base + s, wheel, unlocks, acts, grade, {"starter": run_mode})
		run.press_offers = press > 0.0
		var guard := 0
		var top_table := 0.0
		while guard < (6000 if playon else 400):
			guard += 1
			if not run.table.is_empty():
				top_table = maxf(top_table, float(run.table.get("take", 0.0)))
			if strength and run.phase == RunState.Phase.TABLE and run.night >= 3 and run.table_idx == 0 \
					and run.table.spins_used == 0 and run.felt.perm_chips().size() >= 4 and snapshots.size() < 400:
				var d: Dictionary = run.to_dict()
				if snapshots.is_empty() or snapshots.back().get("_tag", "") != "%d-%d" % [s, run.night]:
					d["_tag"] = "%d-%d" % [s, run.night]
					snapshots.append(d)
			if run.goal_reached() and not playon:   # the goal is reached: that is a win (the run would play on from here)
				break
			if run.phase == RunState.Phase.TABLE:
				var idx: int = run.night * 3 + run.table_idx
				while idx >= reached.size():   # runs that go on past the Act's last night
					reached.append(0)
					cleared.append(0)
				if run.table.spins_used == 0:
					reached[idx] += 1
					if run.table.boss:
						_bump(enf, run.table.enforcer, 0)
					else:
						_bump(cond, run.table.get("condition", ""), 0)
				if not run.table_offer.is_empty():
					var best := 0
					if smart:
						for i in range(run.table_offer.size()):
							if synergy_score(run, run.table_offer[i].id) > synergy_score(run, run.table_offer[best].id):
								best = i
					run.take_table_offer(best)
				bot_tricks(run)
				bot_bet(run)
				if run.is_paid():
					if hit_chance(run) < press:
						run.cash_out()
						cleared[idx] += 1
						continue
					press_n[1] += 1
				var was_paid: bool = run.is_paid()
				var boss_now: String = run.table.enforcer if run.table.boss else ""
				var cond_now: String = run.table.get("condition", "")
				bot_nudge(run)
				var pr: Dictionary = run.spin()
				if pr.has("press_lost"):
					press_n[2] += 1
				elif run.is_paid() and not was_paid:
					press_n[0] += 1
				if run.phase != RunState.Phase.TABLE and run.phase != RunState.Phase.GAME_OVER:
					cleared[idx] += 1
					if boss_now != "":
						_bump(enf, boss_now, 1)
					else:
						_bump(cond, cond_now, 1)
				elif run.phase == RunState.Phase.GAME_OVER:
					_bump(ends, "N%d %s" % [run.night + 1, run.table_name()])
			elif run.phase == RunState.Phase.SHOP:
				if not run.shop.offer.is_empty():
					run.take_offer(0)
				if not run.shop.bonus.is_empty():
					run.take_bonus(0)
				if not run.shop.get("stash", []).is_empty():
					if not run.take_stash(0):
						run.take_stash(1)
				if not run.shop.get("routes", []).is_empty():
					run.pick_route("")
				if run.shop.get("event", "") != "":
					run.answer_event(1)
				for it in run.shop.stock:
					if not it.sold and it.type in ["chip", "upgrade", "rule"]:
						_bump(offered, it.id)
				bot_shop(run)
				for it in run.shop.stock:
					if it.sold and it.type in ["chip", "upgrade", "rule"]:
						_bump(bought, it.id)
				if not run.leave_shop():   # a bot bug, not a balance result: say so and end the run
					stuck += 1
					print("STUCK IN CAGE: seed %d night %d upgrade '%s' ball %s rule '%s'" % [5000 + s, run.night,
						run.shop.pending_upgrade, run.shop.get("pending_ball", {}), run.shop.get("pending_rule", "")])
					break
			else:
				break
		if run.phase == RunState.Phase.VICTORY or run.goal_reached():
			wins += 1
		depth.append([run.nights_cleared, run.best_spin, top_table, run.total_take])
	var line := "  %-12s" % wheel
	for i in range(reached.size()):
		var rate: float = 0.0 if reached[i] == 0 else 100.0 * cleared[i] / reached[i]
		line += " %3.0f" % rate
	if playon:
		depth.sort_custom(func(a, b): return a[0] > b[0])
		var avg := 0.0
		var spin_top := 0.0
		var table_top := 0.0
		for d in depth:
			avg += d[0]
			spin_top = maxf(spin_top, d[1])
			table_top = maxf(table_top, d[2])
		var best: Array = depth[0]
		var at := func(nn: int) -> int: return depth.filter(func(d): return d[0] >= nn).size()
		var takes: Array = depth.map(func(d): return d[3])
		takes.sort()
		print("  %-12s reached night 8: %d%%, 12: %d%%, 15: %d%%  |  run Take median %s, best %s" % [wheel,
			100 * at.call(7) / depth.size(), 100 * at.call(11) / depth.size(), 100 * at.call(14) / depth.size(),
			_big(takes[takes.size() / 2]), _big(takes[-1])])
		print("  %-12s paid %3.0f%% | nights avg %.1f, best %d (top 10%%: %d) | biggest spin %s, biggest table Take %s" % [wheel, 100.0 * wins / runs,
			avg / depth.size(), best[0], depth[maxi(0, depth.size() / 10 - 1)][0], _big(spin_top), _big(table_top)])
		return
	if press > 0.0:
		print("  press: %d tables paid early, %d presses, %d missed" % press_n)
	print(line + "   | win %.0f%%" % (100.0 * wins / runs) + ("   STUCK %d" % stuck if stuck > 0 else ""))


## Spread the stack over the remaining spins on straight-up numbers next to our permanent chips.
func bot_bet(run) -> void:
	place_inventory(run)
	if run.is_called_spin():
		return
	# On pace (the stack could cover the need at dozen odds)? Play low variance; else go for straights.
	# Losses now come off each spin's Take, so concentrate: one outside box when on pace,
	# a couple of numbers when behind.
	var keys := []
	var need: float = run.table.target - run.table.take
	var on_pace: bool = need <= run.table.stack * run.table.spins_left * 0.5
	if run.can_bet_on("DOZ1"):
		keys = ["DOZ1"]
		for c in run.felt.perm_chips():   # an Odds Maker's box pays better: bet there
			if c.kind == "odds_maker" and run.can_bet_on(c.bet):
				keys = [c.bet]
	if not on_pace or keys.is_empty():
		# Novel wheels: a crooked wheel's fat pockets, or the Carousel's hot arc, come first.
		var fav := []
		for n in run.felt.weights.keys() + run.felt.arc_pockets():
			if n > 0 and n not in fav:
				fav.append(n)
		fav += favourite_numbers(run).filter(func(n): return n not in fav)
		for n in fav:
			if keys.size() < 3 and run.can_bet_on(Board.straight_key(n)):
				keys.append(Board.straight_key(n))
	spend_hand(run, keys)


## Lay the hand on the given keys, round-robin per chip type (wild chips last). Outside chips
## always go down (a box is near break-even); inside chips only where the keys ask for them,
## since a lost chip costs Take: keeping them in hand is the on-pace play.
func spend_hand(run, keys: Array) -> void:
	var inside: Array = keys.filter(func(k): return run.bet_type(k) == "inside")
	var outside: Array = keys.filter(func(k): return run.bet_type(k) == "outside")
	if outside.is_empty():
		for k in ["RED", "BLACK", "DOZ1", "DOZ2"]:
			if run.can_bet_on(k):
				outside = [k]
				break
	for pool in [[inside, "inside"], [outside, "outside"], [inside + outside, "wild"]]:
		var ks: Array = pool[0]
		var i := 0
		while not ks.is_empty() and int(run.table.hand.get(pool[1], 0)) > 0 and i < 60:
			run.place_bet(ks[i % ks.size()], 1)
			i += 1


func favourite_numbers(run) -> Array:
	var out := []
	for c in run.felt.perm_chips():
		if Board.is_straight(c.bet) and Board.straight_number(c.bet) > 0:
			out.append(Board.straight_number(c.bet))
	for n in range(1, run.felt.board.numbers + 1):
		if n not in out:
			out.append(n)
	return out


## Placement: line-only chips on a corner by our numbers, zero chips on a zero (if the wheel
## has one), everything else spread over fresh numbers.
func place_inventory(run) -> void:
	var guard := 0
	while not run.inventory.is_empty() and guard < 20:
		guard += 1
		var item: Dictionary = run.inventory[0]
		var key := ""
		if smart:   # the square where it adds the most, given everything already on the felt
			var bk: Array = best_key(run, item.kind, item.get("flaw", ""))
			if bk[0] != "" and run.place_chip(0, bk[0]):
				continue
		if key == "":   # (twins can't share a spot, so every copy looks for a square of its own)
			var B = run.felt.board
			if Content.CHIPS[item.kind].get("zero_only", false):
				key = "S0" if not B.zeros.is_empty() else ""
			elif Content.CHIPS[item.kind].get("even_only", false):
				key = "RED"
			elif Content.CHIPS[item.kind].get("black_only", false):
				for n in range(1, B.numbers + 1):
					if B.is_black(n) and run.felt.chips_on(Board.straight_key(n)).is_empty():
						key = Board.straight_key(n)
						break
			elif Content.CHIPS[item.kind].get("box_only", false):
				key = "RED" if item.kind == "odds_maker" else "ODD"
			elif Content.CHIPS[item.kind].get("coldoz_only", false):
				key = "DOZ%d" % (1 + run.felt.perm_chips().size() % 3)
				if not B.has_bet(key):
					key = "COL1"
			elif Content.CHIPS[item.kind].get("column_only", false):
				key = "COL%d" % (1 + run.felt.perm_chips().size() % 3)
			elif Content.CHIPS[item.kind].get("line_only", false):
				var n: int = favourite_numbers(run)[0]
				for k in ["CO%d" % n, "CO%d" % (n - 1), "SP%d_%d" % [n, n + 3], "ST%d" % (n - (n - 1) % 3)]:
					if B.has_bet(k):
						key = k
						break
			elif not Content.target_numbers(item.kind, B).is_empty():
				var ts: Array = Content.target_numbers(item.kind, B)
				key = Board.straight_key(ts[run.felt.perm_chips().size() % ts.size()])
				for n in ts:
					if run.felt.chips_on(Board.straight_key(n)).is_empty():
						key = Board.straight_key(n)
						break
			else:
				key = Board.straight_key(1 + (run.felt.perm_chips().size() * 7) % B.numbers)
		if key == "" or not run.place_chip(0, key):
			run.inventory.remove_at(0)


## How well an item fits the build: a copy of a chip you own (3); shares a family (tag) with chips
## you own (1 per chip); a chip that feeds other chips (Echo, Spotlight, Crescendo...) once you
## have a few (2).
const FEEDERS := ["echo", "ledger", "relay", "fuse", "conductor", "ivory_tower", "spotlight", "crescendo", "block_party", "true_colours", "amplifier", "collector", "kingmaker", "ace", "crown"]


## The smart bot's eye: the square where a chip of `kind` adds the most expected Take to the felt
## as it stands (with the last bet layout), among the squares of chips you own, their wheel
## neighbours, and a handful of others. [key, gain].
func best_key(run, kind: String, flaw: String = "") -> Array:
	var B = run.felt.board
	var cands := {}
	for c in run.felt.perm_chips():
		cands[c.bet] = true
		if Board.is_straight(c.bet):
			var n: int = Board.straight_number(c.bet)
			var i: int = B.order.find(n)
			for d in [-2, -1, 1, 2]:
				cands[Board.straight_key(B.order[posmod(i + d, B.order.size())])] = true
	var keys: Array = B.all_bet_keys()
	if Content.CHIPS.get(kind, {}).has("region"):   # cluster chips: any line over a number we own
		var owned := {}
		for c in run.felt.perm_chips():
			if Board.is_straight(c.bet):
				owned[Board.straight_number(c.bet)] = true
		for k in keys:
			if run.can_place_chip(kind, k) and B.bet(k).numbers.any(func(n): return owned.has(n)):
				cands[k] = true
	var start: int = (run.night * 7 + run.felt.next_id * 13) % keys.size()
	var extra := 0
	for j in range(keys.size()):
		if extra >= 8:
			break
		var k: String = keys[(start + j * 11) % keys.size()]
		if run.can_place_chip(kind, k) and not cands.has(k):
			cands[k] = true
			extra += 1
	var base_f = Preview.with_layout(run.felt, run.last_bets)
	var base: float = Resolver.expected_value(base_f).take
	var best := ""
	var gain := -1.0
	for k in cands:
		if not run.can_place_chip(kind, k):
			continue
		var f = base_f.copy()
		var tw = null
		for c in f.chips_on(k):
			if not c.is_bet() and c.kind == kind and c.flaw == flaw:
				tw = c
		var lv: int = 1 if strength else Content.arrival_level(kind)   # strength compares every chip at level 1
		if tw != null:
			tw.value += lv
			tw.copies += 1
		else:
			f.add_chip(kind, k, lv, flaw)
		var g: float = Resolver.expected_value(f).take - base
		if g > gain:
			gain = g
			best = k
	return [best, gain]


## The smart bot's worth of a chip: what it adds to a spin's expected Take on its best square, raised
## for what a spin can't see. A chip that pairs with ones it owns (Content.PAIRS, either way) is
## worth more as the build grows around it; a copy of a chip it owns backs a second spot; growth chips
## are worth more the more tables are left to grow over.
func build_value(run, kind: String, flaw: String = "") -> float:
	var g: float = maxf(0.0, best_key(run, kind, flaw)[1])
	var mult := 1.0
	if run.owns_kind(kind):
		mult += 0.8 if run.felt.set_size(kind) <= run.felt.SET_MAX else 0.3   # a copy levels the whole set
	for c in run.felt.perm_chips():
		if c.kind != kind and (c.kind in Content.PAIRS.get(kind, []) or kind in Content.PAIRS.get(c.kind, [])):
			mult += 0.5
	if "grow" in Content.tags_of(kind):
		var left: int = (run.nights_total() - run.night) * 3 - run.table_idx
		mult += 0.08 * left
	if "multiplier" in Content.tags_of(kind) and run.felt.perm_chips().size() >= 3:
		mult += 0.5
	return g * mult + 0.01 * synergy_score(run, kind)


func synergy_score(run, id: String) -> int:
	var sc := 0
	if Content.CHIPS.has(id) and run.owns_kind(id):
		sc += 3
	var tags: Array = Content.tags_of(id).filter(func(t): return t != "easy")
	for c in run.felt.perm_chips():
		if c.kind != id and Content.tags_of(c.kind).any(func(t): return t in tags):
			sc += 1
	if id in FEEDERS and run.felt.perm_chips().size() >= 2:
		sc += 2
	return sc


## The bot sets its throw order: Kissed for Luck first, then the fanciest balls (so a short
## table still throws them), Avalanche and Ivory last.
func bot_nudge(run) -> void:
	if nudges and run.nudges_left() > 0:
		var d: int = run.best_nudge(run.nudge_options())
		if d != 0:
			run.nudge(d)


func bot_order_bag(run) -> void:
	var Balls = load("res://core/balls.gd")
	var rank := func(b: Dictionary) -> int:
		if b.get("eng", "") == "kiss":
			return 1000
		if b.get("kind", "") == "avalanche":
			return -1 if b.get("eng", "") == "" else 0
		return Balls.fanciness(b)
	for to in range(run.balls.size()):
		var best: int = to
		for j in range(to + 1, run.balls.size()):
			if rank.call(run.balls[j]) > rank.call(run.balls[best]):
				best = j
		if best != to:
			run.move_ball(best, to)


## Where the bot puts a new ball (over an Ivory one, else the plainest) or an engraving (on
## the fanciest ball without one).
func bot_bag_slot(run) -> int:
	var Balls = load("res://core/balls.gd")
	var pb: Dictionary = run.pending_ball()
	var best := 0
	if pb.type == "ball":
		for i in range(run.balls.size()):
			if Balls.fanciness(run.balls[i]) < Balls.fanciness(run.balls[best]):
				best = i
		return best
	best = -1
	for i in range(run.balls.size()):
		if run.balls[i].get("eng", "") == "" and (best < 0 or Balls.fanciness(run.balls[i]) > Balls.fanciness(run.balls[best])):
			best = i
	return best if best >= 0 else 0


## Tricks: the bot saves them for a table's last ball (or plays one when the holder is full).
func bot_tricks(run) -> void:
	if run.tricks.is_empty():
		return
	if run.table.spins_left > 1 and run.tricks.size() < Content.TRICK_SLOTS:
		return
	for i in range(run.tricks.size() - 1, -1, -1):
		if run.tricks[i] == "hot":   # Hot Square: the spot with the most riding on it
			var best := ""
			var most := 0
			for c in run.felt.chips:
				if c.is_bet() and run.felt.bet_value_on(c.bet) > most:
					most = run.felt.bet_value_on(c.bet)
					best = c.bet
			run.play_trick(i, best)
		else:
			run.play_trick(i)


## Cash items first (chips, upgrades), Dealer perks with spare Take, then House Rules only if
## the Pit Boss's price leaves a healthy stack; never borrow.
func bot_shop(run) -> void:
	_take_free_chip(run)
	var order := []
	for t in ["chip", "upgrade", "ball", "engraving", "voucher", "favour", "rule", "trick"]:
		for i in range(run.shop.stock.size()):
			if run.shop.stock[i].type == t:
				order.append(i)
	var val := {}
	if smart:   # the most build value per dollar first (see build_value)
		for i in order:
			var it: Dictionary = run.shop.stock[i]
			if it.type == "chip" and not it.sold and run.buy_block(i) == "":
				val[i] = build_value(run, it.id, it.get("flaw", "")) / maxf(1.0, run.price_of(it))
			else:
				val[i] = 0.05 * synergy_score(run, it.id)
		order.sort_custom(func(a, b): return val[a] > val[b])
		# Nothing on the counter fits the build and there's cash to spare: look again (once).
		if not order.any(func(i): return val[i] > 0.05) and run.cash >= run.shop.get("reroll", 99) + 6 and not run.shop.get("bot_rolled", false):
			run.shop["bot_rolled"] = true
			if run.reroll():
				bot_shop(run)
				return
	for i in order:
		var item: Dictionary = run.shop.stock[i]
		if item.sold or not run.can_afford(item) or run.buy_block(i) != "":
			continue
		# The smart bot keeps its felt for a build: once it has a few chips, it only buys chips
		# and rules that level what it owns or play off what it has.
		if smart and item.type == "chip" and val.get(i, 0.0) <= 0.002 and run.felt.perm_chips().size() >= 3:
			continue
		# Like a player: box chips are the reliable start; past night 2 they can't keep up, so skip them.
		if item.type == "chip" and run.night >= 2 and "box" in Content.tags_of(item.id):
			continue
		# Slots full: a new rule only comes in for the owned rule that fits the build least.
		var worst := ""
		if item.type == "rule" and run.can_swap_rule(item.id):
			var ws := INF
			for r in run.felt.house_rules:
				var sc: float = synergy_score(run, r)
				if sc < ws:
					ws = sc
					worst = r
			if synergy_score(run, item.id) <= ws:
				continue
		if item.currency == "ball":   # the back room: a legendary rule for a ball, only with balls to spare
			if backroom and smart and Content.rarity_of(item.id) == "legendary" and run.throws_next_table() - 1 >= 6:
				if run.buy_with_ball(i, _plainest_ball(run)) and run.shop.get("pending_rule", "") != "":
					run.swap_rule(worst if worst != "" else run.felt.house_rules[0])
			continue
		if true:
			run.buy(i)
			if run.shop.get("pending_rule", "") != "":
				run.swap_rule(worst if worst != "" else run.felt.house_rules[0])
			if run.shop.pending_upgrade != "":
				# Empty spots first (under a chip if it can), then levelling the same upgrade,
				# replacing another only as a last resort.
				var t: Array = run.upgrade_targets()
				var up: String = run.shop.pending_upgrade
				var pick: String = t[0]
				var best := -1
				for k in t:
					var act: String = run.upgrade_action(up, k)
					var sc: int = {"place": 2, "level": 3, "replace": 0, "polish": 3}.get(act, 0)
					if run.felt.perm_chips().any(func(c): return c.bet == k):
						sc += 2 if act != "replace" else 1
					if sc > best:
						best = sc
						pick = k
				run.apply_upgrade(pick)
			if not run.pending_ball().is_empty():
				run.apply_ball(bot_bag_slot(run))
				bot_order_bag(run)
	var hk: String = "inside" if run.hand_size.inside <= run.hand_size.outside else "outside"
	if run.cash >= run.hand_price(hk) + 4:
		run.buy_hand(hk)
	place_inventory(run)


# --- The death-risk and pacing study ----------------------------------------------------------

## Themed bots that keep to one plan: where their betting chips go, which numbers their chips go
## on, and what they buy (anything else stays on the counter). Number lists are filtered per wheel.
const BUILDS := preload("res://core/builds.gd").BUILDS   ## (core/builds.gd: shared with the tutorial)

var _bot := "smart"
var _study_runs: Array = []


func _study(unlocks: Array) -> void:
	var runs := 12
	var seed0 := 10000
	var bots := ["smart"]
	var wheels: Array = Wheels.ORDER.duplicate()
	var dump := "user://study.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("runs="):
			runs = int(a.substr(5))
		elif a.begins_with("seed0="):
			seed0 = int(a.substr(6))
		elif a.begins_with("bots="):
			bots = Array(a.substr(5).split(","))
		elif a.begins_with("wheels="):
			wheels = Array(a.substr(7).split(","))
		elif a.begins_with("dump="):
			dump = a.substr(5)
	for w in wheels:
		for b in bots:
			var t0 := Time.get_ticks_msec()
			for s in range(runs):
				_study_runs.append(_study_run(w, b, seed0 + s, unlocks))
			var mine: Array = _study_runs.filter(func(r): return r.wheel == w and r.bot == b)
			var won: int = mine.filter(func(r): return r.won).size()
			print("STUDY %-12s %-12s runs %d  won %d  avg nights %.1f  (%.0fs)" % [w, b, mine.size(), won,
				mine.map(func(r): return r.nights).reduce(func(x, y): return x + y, 0) / float(maxi(1, mine.size())), (Time.get_ticks_msec() - t0) / 1000.0])
			var f := FileAccess.open(dump, FileAccess.WRITE)   # rewritten after each cell: a stopped batch keeps what it has
			f.store_string(JSON.stringify(_study_runs))
			f.close()


## One run with bot `bot` on `wheel`: a record of every table, Cage visit and night.
func _study_run(wheel: String, bot: String, sd: int, unlocks: Array) -> Dictionary:
	_bot = bot
	smart = bot == "smart"
	var run = RunState.new()
	run.start_run(sd, wheel, unlocks)
	var rec := {"wheel": wheel, "bot": bot, "seed": sd, "tables": [], "cages": [], "nights_at": [], "won": false, "nights": 0, "spins": 0}
	var tab := {}
	var guard := 0
	while guard < 600:
		guard += 1
		if run.goal_reached():
			break
		if run.phase == RunState.Phase.TABLE:
			if run.table.spins_used == 0 and tab.get("idx", -1) != run.night * 3 + run.table_idx:
				if run.table_idx == 0:
					rec.nights_at.append(_build_snapshot(run))
				tab = {"idx": run.night * 3 + run.table_idx, "night": run.night, "t": run.table_idx, "boss": bool(run.table.boss),
					"target": float(run.table.target), "avail": int(run.table.spins_left), "used": 0, "take": 0.0, "best": 0.0, "cleared": false}
			if not run.table_offer.is_empty():
				run.take_table_offer(_pick_offer(run))
			bot_tricks(run)
			if bot in BUILDS:
				_build_bet(run)
			else:
				bot_bet(run)
			bot_nudge(run)
			var res: Dictionary = run.spin()
			var tk: float = float(res.get("take", 0.0))
			tab.used += 1
			tab.take += tk
			tab.best = maxf(tab.best, tk)
			rec.spins += 1
			if run.phase != RunState.Phase.TABLE:
				tab.cleared = run.phase != RunState.Phase.GAME_OVER
				tab.spare = int(run.table.get("spins_left", 0)) if tab.cleared else 0
				rec.tables.append(tab)
				tab = {}
		elif run.phase == RunState.Phase.SHOP:
			if not run.shop.offer.is_empty():
				run.take_offer(0)
			if not run.shop.bonus.is_empty():
				run.take_bonus(0)
			if not run.shop.get("stash", []).is_empty():
				if not run.take_stash(0):
					run.take_stash(1)
			if not run.shop.get("routes", []).is_empty():
				run.pick_route("")
			if run.shop.get("event", "") != "":
				run.answer_event(1)
			var cash_in: int = run.cash
			var rr0: int = int(run.shop.get("reroll", 0))
			if bot in BUILDS:
				_build_shop(run)
			else:
				bot_shop(run)
			var by := {}
			for it in run.shop.stock:
				if it.sold:
					by[it.type] = int(by.get(it.type, 0)) + 1
			rec.cages.append({"night": run.night, "t": run.table_idx, "cash_in": cash_in, "spent": cash_in - run.cash, "bought": by,
				"rerolled": int(run.shop.get("reroll", 0)) != rr0})
			if not run.leave_shop():
				break
		else:
			break
	rec.won = run.goal_reached() or run.phase == RunState.Phase.VICTORY
	rec.nights = run.nights_cleared
	if not tab.is_empty():   # the table it was on when the loop ended
		rec.tables.append(tab)
	return rec


## The share of pockets that would score with the bets down now.
func hit_chance(run) -> float:
	var ps: Array = run.felt.board.pockets
	return float(ps.filter(func(p): return Resolver.resolve_spin(run.felt, p).take >= maxf(1.0, run.press_need())).size()) / ps.size()


func _build_snapshot(run) -> Dictionary:
	var lv := 0
	for c in run.felt.perm_chips():
		lv += c.value
	var rl := 0
	for r in run.felt.house_rules:
		rl += run.felt.rule_level(r)
	return {"night": run.night, "chips": run.felt.perm_chips().size(), "levels": lv, "rules": run.felt.house_rules.size(), "rule_levels": rl,
		"upgrades": run.felt.square_upgrades.size() + run.felt.bet_upgrades.size(), "cash": run.cash, "stack": RunState.hand_count(run.hand_size)}


func _pick_offer(run) -> int:
	var offer: Array = run.table_offer if not run.table_offer.is_empty() else run.shop.get("offer", [])
	if _bot in BUILDS:
		var want: Array = BUILDS[_bot].want
		for i in range(offer.size()):
			if offer[i].id in want:
				return i
		return 0
	var best := 0
	if smart:
		for i in range(offer.size()):
			if synergy_score(run, offer[i].id) > synergy_score(run, offer[best].id):
				best = i
	return best


## The night's free chip, in the Cage (0.3.22): every bot takes its pick of the three.
func _take_free_chip(run) -> void:
	if run.phase == RunState.Phase.SHOP and not run.shop.get("offer", []).is_empty():
		run.take_offer(_pick_offer(run))


## The numbers a build plays on this wheel (its chips go here; "nums2" bets on the first two).
func _theme_numbers(run) -> Array:
	var B = run.felt.board
	var nums: Array = range(1, B.numbers + 1)
	match BUILDS[_bot].nums:
		"col2":
			return nums.filter(func(n): return n % 3 == 2)
		"doz2":
			var d: int = maxi(1, B.numbers / 3)
			return nums.filter(func(n): return n > d and n <= 2 * d)
		"red":
			return nums.filter(func(n): return B.is_red(n))
		"black":
			return nums.filter(func(n): return B.is_black(n))
		"odd":
			return nums.filter(func(n): return n % 2 == 1)
		"few":
			return [17, 20, 14, 11].filter(func(n): return n <= B.numbers)
		"cluster":
			return [17, 14, 20, 16, 18, 13, 15, 19, 21].filter(func(n): return n <= B.numbers)
		"zero":
			var out: Array = B.zeros.duplicate()
			var i: int = B.order.find(0) if 0 in B.order else 0
			for d in [-2, -1, 1, 2]:
				out.append(B.order[posmod(i + d, B.order.size())])
			return out
		"sector":   # the slice opposite zero (or the start of the wheel's order)
			var j: int = (B.order.find(0) if 0 in B.order else 0) + B.order.size() / 2
			var sl := []
			for d in range(-3, 4):
				sl.append(B.order[posmod(j + d, B.order.size())])
			return sl
	return nums


func _build_bet(run) -> void:
	_build_place(run)
	if run.is_called_spin():
		return
	var keys := []
	var spec = BUILDS[_bot].bets
	if spec is Array:
		keys = spec.filter(func(k): return run.can_bet_on(k))
	elif run.night < 3 or _theme_chips(run) < 3 or (run.table.target - run.table.take) <= run.table.stack * run.table.spins_left * 0.5:
		# Number builds (straights, areas, zero, a wheel slice) bet their tokens on the
		# even-money boxes for the first nights, and whenever the table is on pace; what they buy
		# still goes on their numbers. The box that shares the most of their numbers.
		var best := ""
		var most := -1
		for k in ["RED", "BLACK", "ODD", "EVEN", "LOW", "HIGH"]:
			if run.can_bet_on(k):
				var cnt: int = run.felt.board.bet(k).numbers.filter(func(n): return n in _theme_numbers(run)).size()
				if cnt > most:
					most = cnt
					best = k
		if best != "":
			keys = [best]
	elif spec == "zero":
		for n in _theme_numbers(run).slice(0, 2):
			if run.can_bet_on(Board.straight_key(n)):
				keys.append(Board.straight_key(n))
	else:
		for n in _theme_numbers(run):
			if keys.size() < 2 and run.can_bet_on(Board.straight_key(n)):
				keys.append(Board.straight_key(n))
	if keys.is_empty():
		keys = ["DOZ1"] if run.can_bet_on("DOZ1") else []
	spend_hand(run, keys)


## How many of the build's wanted chips are on the felt.
func _theme_chips(run) -> int:
	var want: Array = BUILDS[_bot].want
	return run.felt.perm_chips().filter(func(c): return c.kind in want).size()


## A build places its chips in its theme: its bet boxes, then its numbers (empty spots first).
func _build_place(run) -> void:
	var guard := 0
	while not run.inventory.is_empty() and guard < 20:
		guard += 1
		var item: Dictionary = run.inventory[0]
		var keys := []
		var spec = BUILDS[_bot].bets
		if spec is Array:
			keys += spec
		for n in _theme_numbers(run):
			keys.append(Board.straight_key(n))
		var B = run.felt.board
		for k in B.all_bet_keys():   # lines and boxes over the theme's numbers, for line/box/cluster chips
			if k not in keys and B.bet(k).numbers.size() > 0 and B.bet(k).numbers.all(func(n): return n in _theme_numbers(run)):
				keys.append(k)
		var placed := false
		for k in keys:   # an empty spot first
			if run.can_place_chip(item.kind, k) and run.felt.perm_chips().filter(func(c): return c.bet == k).is_empty() and run.place_chip(0, k):
				placed = true
				break
		if not placed:
			for k in keys:   # then share a spot with a different chip (never its twin)
				if run.can_place_chip(item.kind, k) and run.place_chip(0, k):
					placed = true
					break
		if not placed:
			run.inventory.remove_at(0)


## A build buys only what its plan wants (in that order), and a bigger stack when it has spare cash.
func _build_shop(run) -> void:
	_take_free_chip(run)
	var want: Array = BUILDS[_bot].want
	for pass_i in range(2):
		var order := []
		for i in range(run.shop.stock.size()):
			var it: Dictionary = run.shop.stock[i]
			if not it.sold and it.get("id", "") in want and it.get("flaw", "") == "":
				order.append(i)
		order.sort_custom(func(a, b): return want.find(run.shop.stock[a].id) < want.find(run.shop.stock[b].id))
		var any := false
		for i in order:
			var item: Dictionary = run.shop.stock[i]
			if not run.can_afford(item) or run.buy_block(i) != "":
				continue
			var ball_buy: bool = item.currency == "ball"
			if ball_buy and not (backroom and Content.rarity_of(item.id) == "legendary" and run.throws_next_table() - 1 >= 6):
				continue
			if item.type == "rule" and run.can_swap_rule(item.id):
				var drop := ""
				for r in run.felt.house_rules:
					if r not in want:
						drop = r
				if drop == "":
					continue
				if ball_buy:
					run.buy_with_ball(i, _plainest_ball(run))
				else:
					run.buy(i)
				run.swap_rule(drop)
				any = true
				continue
			if ball_buy:
				any = run.buy_with_ball(i, _plainest_ball(run)) or any
				continue
			if run.buy(i):
				any = true
				if run.shop.pending_upgrade != "":
					var t: Array = run.upgrade_targets()
					var theme := {}
					for n in _theme_numbers(run):
						theme[Board.straight_key(n)] = true
					var spec = BUILDS[_bot].bets
					if spec is Array:
						for k in spec:
							theme[k] = true
					var pick: String = t[0]
					var best := -1
					for k in t:
						var act: String = run.upgrade_action(run.shop.pending_upgrade, k)
						var sc: int = {"place": 2, "level": 3, "replace": 0, "polish": 3}.get(act, 0) + (4 if theme.has(k) else 0)
						if sc > best:
							best = sc
							pick = k
					run.apply_upgrade(pick)
				if not run.pending_ball().is_empty():
					run.apply_ball(bot_bag_slot(run))
					bot_order_bag(run)
		# Nothing it wants on the counter and money to spare: one reroll.
		if pass_i == 0 and not any and run.cash >= run.shop.get("reroll", 99) + 8 and run.reroll():
			continue
		break
	_build_place(run)
	# Like a committed player: the theme first, then spare cash on whatever helps the build most
	# (the smart bot's eye), so early tables aren't lost for want of any chip at all.
	var was := smart
	smart = true
	bot_shop(run)
	smart = was
	_build_place(run)


## The ball the bot would miss least: the last Ivory in the bag (else the last ball).
func _plainest_ball(run) -> int:
	for k in range(run.balls.size() - 1, -1, -1):
		if run.balls[k].get("kind", "ivory") == "ivory" and str(run.balls[k].get("eng", "")) == "":
			return k
	return run.balls.size() - 1
