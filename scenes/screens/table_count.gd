extends RefCounted
## The count: how a resolved spin is presented at the table, in three beats.
##   1. reveal  - the pocket lights up on the felt (and the wheel already shows it)
##   2. build   - every winning bet and triggered effect pulses in turn, building the score
##   3. count   - the spin's Take flows into the payment meter
## Ordinary spins stay brisk; exceptional ones (a one-spin clear, a final-ball clear, a personal
## best, a big combo) get a longer beat and a musical sting. The Fastest speed (the >> button) shrinks every pause.
## Split out of table_screen.gd; `t` is the table screen.

const P := preload("res://scenes/ui/palette.gd")
const Moments := preload("res://scenes/ui/moments.gd")
const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const RunState := preload("res://core/run_state.gd")

var t   ## the table screen
var _pour_tw: Tween = null   ## the meter filling towards the running score
var _target := 1.0
var _last_tick := 0
var _meter_at := Vector2.ZERO
var shown_tier := 0   ## the highest win title shown during this spin's count (Moments.TITLES)
var _title_shown := -1   ## the last title word put up
var _climb_top := 0      ## the title the total climbs to (its last rung)


func _init(table) -> void:
	t = table


func _wait(secs: float) -> void:
	if t.instant():   # Options > Count: INSTANT - a frame, no pause
		await t.get_tree().process_frame
		return
	await t.get_tree().create_timer(secs * (0.25 if t.fast() else 1.0)).timeout


## ctx: {before, target, spins_before, stakes}
func play(res: Dictionary, ctx: Dictionary) -> void:
	var main = t.main
	var run = main.run
	var B = run.felt.board
	var fx = main.fx
	var felt_view = t.felt_view
	var before: float = ctx.before
	var target: int = ctx.target
	var meter_at: Vector2 = t.meter_center()
	fx.clear_callouts()
	_title_shown = -1
	fx.call_beat = 0.07 if t.fast() else 0.16

	# --- Beat 1: reveal -------------------------------------------------------------
	var pkey := Board.straight_key(res.pocket)
	var pocket_pos: Vector2 = fx.local(felt_view.key_global(pkey))
	felt_view.flash(pkey, 1.4)
	felt_view.glow_win(pkey, 600.0)   # held through the count; it fades once the count is done
	var straight_hit: bool = res.events.any(func(e): return e.kind == "win" and e.label == "straight")
	if B.is_zero(res.pocket):
		fx.callout("ZERO!", P.GOOD, 16)
	elif straight_hit:
		fx.callout("STRAIGHT UP!", P.GOLD, 16)
		fx.burst(pocket_pos, 26, [P.GOLD, P.CREAM, P.RED])
	else:
		fx.pop_text(pocket_pos - Vector2(0, 10), "%s %s" % [B.label(res.pocket), B.colour_name(res.pocket).to_upper()], P.CREAM, 0.8)
	if res.has("pocket2"):   # Twin Ball: the gold ball's pocket too
		var k2 := Board.straight_key(res.pocket2)
		felt_view.flash(k2, 1.4)
		felt_view.glow_win(k2, 600.0)
		var p2: Vector2 = fx.local(felt_view.key_global(k2))
		if res.pocket2 == res.pocket:
			fx.callout("TWIN!", P.GOLD, 24)
			fx.burst(p2, 40, [P.GOLD, P.CREAM, P.CYAN], 150.0)
			Sfx.play("jackpot")
			main.buzz("jackpot")
		else:
			fx.pop_text(p2 - Vector2(0, 10), "%s %s" % [B.label(res.pocket2), B.colour_name(res.pocket2).to_upper()], P.GOLD, 0.8)
	if run.felt.extra_ball:
		fx.callout("EXTRA BALL", P.CYAN, 8)
	# Streaks: a run of scoring throws gets a banner; a hit after a cold run gets a bigger burst.
	var streak: int = int(res.get("streak", 0))
	if streak >= 2:
		fx.callout("STREAK x%d" % streak, Color("#ffb347"), 8 if streak < 4 else 16)
		if streak >= 3:
			Sfx.play("sting")
	if res.take > 0.0 and int(res.get("cold_before", 0)) >= 3:
		fx.callout("BACK IN IT!", P.CYAN, 16)
		fx.burst(pocket_pos, 36, [P.CYAN, P.CREAM, P.GOLD], 150.0)
		main.buzz("big")
	if res.get("zero_sweep", false):
		fx.callout("THE SWEEPER TAKES 20%", P.DANGER, 8)
		before *= 1.0 - Content.ZERO_SWEEP
	if res.zero_tax:
		fx.callout("ORO TAKES 10%", P.DANGER, 8)
		before *= 1.0 - Content.ZERO_TAX
	t.shown_take = before
	_target = maxf(1.0, target)
	_meter_at = meter_at
	await _wait(0.3)

	# --- Beat 2: light up the build --------------------------------------------------
	t.spin_score_vis = true
	t.score_view.visible = true
	# The breakdown follows the spin exactly as it was scored (Resolver.replay): wins and bonuses
	# add, multipliers multiply what's built so far, losses come off, a Twin Ball's second ball
	# builds on its own, and a split ball's share and extra pockets act on the finished Take.
	var gross := 0.0
	var g1 := 0.0
	var lost := 0.0
	var post := -1.0   # once the "post" steps start: the running Take they act on
	var delay := 0.24
	var combo := 0
	t.hits = 0
	var events: Array = res.events
	var raked := []   # the losing spots, swept off by the magic rake once the build is lit
	var streak_pitch: float = 0.04 * mini(6, maxi(0, streak - 1))
	var mult_total := 1.0   # the multiplier stack so far: it slams in bigger as it builds
	shown_tier = 0
	var n_mult := 0
	for e in events:
		var key: String = e.key
		var at: Vector2 = fx.local(felt_view.key_global(key)) if key != "" else Vector2(353, 120)
		var who: Array = _who(e, res)   # [icon, "Magnet on 17"]
		var is_post: bool = e.get("post", false)
		if is_post and post < 0.0:
			post = maxf(0.0, g1 + gross - maxf(0.0, lost))
		match e.kind:
			"win":
				# The bet's own payout first; then every felt upgrade, House Rule and cluster line
				# that changed it, one line each, the score climbing with every one.
				var parts := _parts(e)
				var first: float = parts[0][2]
				if is_post:
					post += first
				else:
					gross += first
				_add_base(first)
				felt_view.flash(key, 0.6)
				felt_view.pop(key)
				felt_view.float_text(key, "+" + P.num(e.amount), P.GOLD)
				fx.burst(at, 6 + mini(20, int(minf(e.amount, 1e6) / 4.0)), [P.GOLD, P.CREAM])
				fx.coin_spill(at, clampf(log(1.0 + e.amount) / log(10.0), 0.0, 8.0))   # gold tumbles out of the spot
				fx.fly(at, meter_at, P.GOLD, 2 + mini(6, int(minf(e.amount, 1e6) / 6.0)))
				fx.chip_drop(at, 1 + int(minf(e.amount, 48.0) / 6.0), P.GOLD)   # the payout lands on the square
				t.hits += 1
				t.score_rows.append({"kind": "win", "text": "%s  %s" % [who[1], e.label.to_upper()], "amount": "+%s" % t._fmt(first), "icon": who[0]})
				Sfx.play("win", 1.0 + 0.09 * combo + streak_pitch)
				main.buzz("win")
				combo += 1
				for i in range(1, parts.size()):
					var pt: Array = parts[i]
					t.spin_score = post if post >= 0.0 else maxf(0.0, g1 + gross - maxf(0.0, lost))
					t.score_view.queue_redraw()
					await _wait(_step_delay(delay))
					if is_post:
						post += pt[2]
					else:
						gross += pt[2]
					_mod_row(pt, at)
			"bonus":
				var bparts := _parts(e)
				if is_post:
					post += bparts[0][2]
				else:
					gross += bparts[0][2]
				_add_base(bparts[0][2])
				felt_view.flash(key, 0.4)
				felt_view.float_text(key, "+%s" % t._fmt(e.amount), P.CYAN)
				fx.burst(at, 8, [P.CYAN, P.CREAM])
				fx.glint(at, 8, P.CYAN.lightened(0.4))
				fx.fly(at, meter_at, P.CYAN, 2)
				t.hits += 1
				t.score_rows.append({"kind": "bonus", "text": "%s  %s" % [who[1], e.label.to_upper()], "amount": "+%s" % t._fmt(bparts[0][2]), "icon": who[0]})
				Sfx.play("win", 1.0 + 0.09 * combo + streak_pitch)
				combo += 1
				for i in range(1, bparts.size()):
					t.spin_score = post if post >= 0.0 else maxf(0.0, g1 + gross - maxf(0.0, lost))
					t.score_view.queue_redraw()
					await _wait(_step_delay(delay))
					if is_post:
						post += bparts[i][2]
					else:
						gross += bparts[i][2]
					_mod_row(bparts[i], at)
			"loss":
				lost += -e.amount
				_add_base(e.amount)   # a loss comes off the TAKE box as it's counted
				felt_view.float_text(key, P.num(e.amount), P.DANGER)
				if key != "":
					raked.append(at)
				t.score_rows.append({"kind": "loss", "text": "%s  LOST%s" % [who[1], (" (" + e.label + ")") if e.label != "" else ""], "amount": P.num(e.amount), "icon": who[0]})
				Sfx.play("lose")
			"refund":
				lost -= e.amount
				_add_base(e.amount)
				t.score_rows.append({"kind": "push", "text": e.label.to_upper(), "amount": "+%s BACK" % P.num(e.amount), "icon": "insurance" if e.label == "insurance" else ""})
			"ball2":
				g1 += gross
				gross = 0.0
				t.score_rows.append({"kind": "push", "text": "SECOND BALL", "amount": "", "icon": ""})
			"divider":   # another ball's Take joins the pile (multipliers come after them all)
				t.score_rows.append({"kind": "push", "text": e.label.to_upper(), "amount": "", "icon": "ball"})
				fx.callout(e.label.to_upper(), P.CYAN, 8)
			"mult":
				if is_post:
					post *= e.amount
				else:
					gross *= e.amount
				mult_total *= e.amount
				n_mult += 1
				t.spin_mult *= e.amount
				t.mult_pop = 1.0
				t.score_jitter = maxf(t.score_jitter, 1.5 + minf(3.0, mult_total * 0.3))
				# The running multiplier: one word that re-slams on top, bigger and hotter each time.
				var heat: float = clampf((mult_total - 1.0) / 9.0, 0.0, 1.0)
				var mtxt: String = "x%s %s" % [t._fmt(e.amount), e.label.to_upper()] if n_mult == 1 else "x%s  (%s)" % [t._fmt(mult_total), e.label.to_upper()]
				fx.callout(mtxt, P.VIOLET.lerp(P.GOLD, heat), 8 if n_mult == 1 and mult_total < 2.0 else Moments.slam_size(mult_total), "", {"replace": "mult"})
				if n_mult >= 2 or mult_total >= 2.0:
					fx.burst(meter_at, 6 + n_mult * 4, [P.VIOLET, P.GOLD, P.CREAM], 90.0 + 30.0 * n_mult)
				t.score_rows.append({"kind": "mult", "text": e.label.to_upper(), "amount": "x" + t._fmt(e.amount), "icon": who[0]})
				main.shake(1.2 + minf(2.4, mult_total * 0.25), 0.15 + 0.03 * n_mult)
				main.buzz("big" if mult_total >= 4.0 else "win")
				Sfx.play("mult", 1.0 + 0.12 * mini(n_mult - 1, 6))
				await _wait(0.1 * mini(n_mult, 4))   # a beat between slams so each one lands
			"cash":
				felt_view.float_text(key, "+$%d" % int(e.amount), P.GOOD)
				t.score_rows.append({"kind": "cash", "text": "%s  %s" % [who[1], e.label.to_upper()], "amount": "+$%d" % int(e.amount), "icon": who[0] if who[0] != "bet" else "cash"})
				Sfx.play("cash")
			"push":
				felt_view.float_text(key, e.label.to_upper(), P.DIM)
				t.score_rows.append({"kind": "push", "text": "%s  %s" % [who[1], e.label.to_upper()], "amount": "0", "icon": who[0]})
		t.spin_score = post if post >= 0.0 else maxf(0.0, g1 + gross - maxf(0.0, lost))
		t.score_pop = 1.0
		t.score_view.queue_redraw()
		_pour(before + t.spin_score, e.kind == "mult")
		await _wait(delay)
		delay = maxf(0.04 if events.size() > 20 else 0.08, delay * 0.82)   # a long count speeds up
	# More than one multiplier: the whole stack lands at once.
	if n_mult >= 2:
		fx.callout("TOTAL x%s" % t._fmt(mult_total), P.GOLD, Moments.slam_size(mult_total * 2.0), "", {"replace": "mult"})
		fx.burst(meter_at, 40, [P.GOLD, P.CREAM, P.VIOLET], 170.0)
		main.shake(2.4, 0.25)
		t.score_jitter = maxf(t.score_jitter, 4.0)
		t.mult_pop = 1.0
		Sfx.play("jackpot" if mult_total >= 10.0 else "sting")
		await _wait(0.35)
	# The magic rake sweeps the losing chips off towards the wheel.
	# The losers go now (the rake takes them); the winners stay on the felt till the count ends.
	var lost_keys := {}
	for e in events:
		if e.kind == "loss" and e.key != "":
			lost_keys[e.key] = true
	felt_view.held_bets = felt_view.held_bets.filter(func(c): return not lost_keys.has(c.bet))
	felt_view.queue_redraw()
	if not raked.is_empty():
		t.last_rake = raked.size()
		fx.rake(raked, fx.local(t.wheel_view.get_global_transform() * (t.wheel_view.size / 2.0)))
		Sfx.play("clear_all")
	# Permanent chips that grew: a ring of sparks where they sit, and a line each in the count.
	for ef in res.get("effects", []):
		if ef.get("type", "") == "value" and ef.get("delta", 0) > 0:
			var gc = run.felt.find(ef.id)
			if gc != null:
				fx.ring(fx.local(felt_view.key_global(gc.bet)), P.CYAN)
				felt_view.pop(gc.bet)
				var gname: String = Content.CHIPS[gc.kind].name.to_upper() if Content.CHIPS.has(gc.kind) else gc.kind.to_upper()
				t.score_rows.append({"kind": "grow", "text": "%s ON %s  LEVELS UP" % [gname, t._bet_name(gc.bet)], "amount": "LV +%d" % ef.delta, "icon": gc.kind})
	if res.respins > 0:
		fx.callout("+%d SPIN" % res.respins, P.CYAN, 8)
		t.score_rows.append({"kind": "push", "text": "EXTRA BALL%s" % ("S" if res.respins > 1 else ""), "amount": "+%d" % res.respins, "icon": "ball"})
	if res.get("zero_sweep", false):
		t.score_rows.append({"kind": "loss", "text": "THE SWEEPER TAKES 20% OF THE TABLE", "amount": "-20%", "icon": ""})
	if res.zero_tax:
		t.score_rows.append({"kind": "loss", "text": "ORO TAKES 10% OF THE TABLE", "amount": "-10%", "icon": ""})
	var listed_cash := 0.0
	for e in res.events:
		if e.kind == "cash":
			listed_cash += e.amount
	if res.cash > int(listed_cash):   # cash from felt upgrades and rules that have no line of their own
		t.score_rows.append({"kind": "cash", "text": "OTHER CASH THIS SPIN", "amount": "+$%d" % (res.cash - int(listed_cash)), "icon": "cash"})
	# The sum lands: TAKE x MULT = TOTAL. The MULT box keeps the multipliers the spin really hit; losses
	# (and the rest of what came off after) come out of the TAKE box, so the three always agree.
	if t.spin_mult > 0.0:
		t.spin_base = maxf(0.0, res.take / t.spin_mult)
	else:
		t.spin_mult = 1.0
		t.spin_base = res.take
	t.score_totalled = true
	_climb_top = Moments.win_tier(res.take, _target)
	t.rung_passed = _on_rung
	t.start_climb(res.take, _target)   # the total climbs its title ladder; every rung stacks a title (_on_rung)
	t.score_pop = 1.0
	t.base_pop = 1.0
	t.mult_pop = 1.0
	t.score_jitter = maxf(t.score_jitter, 2.0 + minf(4.0, Moments.win_tier(res.take, _target) * 1.0))
	if res.take > 0.0:
		var hp: Vector2 = fx.local(t.score_view.get_global_transform() * Vector2(t.score_view.size.x * 0.6, 24.0))
		fx.burst(hp, 20, [P.GOLD, P.CREAM], 110.0)
		shown_tier = _climb_top   # the climb puts each title up as it passes (_on_rung)
	if res.events.is_empty():
		t.score_rows.append({"kind": "push", "text": "%s %s - nothing on it" % [B.label(res.pocket), B.colour_name(res.pocket).to_upper()], "amount": "0", "icon": ""})
	t.receipt = receipt(res)
	t.score_view.queue_redraw()

	# --- Beat 3: count the Take into the payment -------------------------------------
	var after: float = before + res.take
	var cleared: bool = run.phase == RunState.Phase.SHOP or run.phase == RunState.Phase.VICTORY
	var final_ball: bool = cleared and ctx.spins_before <= 1
	var personal_best: bool = res.take > 0.0 and res.take > main.profile.best_spin and not main.in_demo() and not run.is_practice()
	if personal_best:
		main.profile.best_spin = res.take
	var ratio: float = res.take / maxf(1.0, target)
	var exceptional: bool = final_ball or ratio >= 1.0 or (personal_best and res.take >= 20.0) or t.hits >= 5
	if res.take > 0.0:
		var waited := 0.0
		while t.climbing() and waited < 4.0:   # the big calls wait for the last rung of the climb
			await t.get_tree().process_frame
			waited += t.get_process_delta_time() / maxf(0.01, Engine.time_scale)
		t.meter_pulse = 1.0
		_coins(ratio)
		if ratio >= 0.4 or final_ball:
			Sfx.play("cheer")
		if final_ball:
			fx.callout("ON THE LAST BALL!", P.GOLD, 16)
			fx.flash(0.6)
			main.shake(3.0, 0.45)
			fx.coin_rain(50)
			Sfx.play("sting")
			main.buzz("jackpot")
		elif ratio >= 1.0:
			# One spin paid the whole table: the full treatment (the climb has already named it, JACKPOT!! or up).
			fx.flash(0.7)
			main.shake(3.5, 0.5)
			fx.coin_rain(60)
			fx.burst(meter_at, 60, [P.GOLD, P.CREAM, P.GOOD, P.CYAN], 170.0)
			Sfx.play("jackpot")
		elif ratio >= 0.4:
			if shown_tier < 3:   # a bigger title already said it
				fx.callout("BIG WIN", P.GOLD, 16)
			fx.flash(0.3)
			main.shake(2.5, 0.35)
			fx.burst(meter_at, 40, [P.GOLD, P.CREAM, P.GOOD], 140.0)
			Sfx.play("big_win")
			main.buzz("big")
		elif ratio >= 0.15 and shown_tier < 1:   # a title is already showing: it says it
			fx.callout("NICE", P.GOOD, 8)
		if personal_best and res.take >= 20.0 and not final_ball and ratio < 1.0:
			fx.callout("PERSONAL BEST +" + P.num(res.take), P.CYAN, 8)
			Sfx.play("sting")
		if final_ball or ratio >= 0.4 or shown_tier >= 1:   # a big win: the felt flares and its rare chips glint hard
			t.felt_view.flare_sweep()
		_note_titles(res.take)
		var legend: bool = Moments.title_id(Moments.win_tier(res.take, _target)) == "legendary"
		if ((exceptional and not t.fast()) or legend) and not t.instant():
			Engine.time_scale = (0.3 if legend else 0.45) * t.main.base_time_scale()
			await t.get_tree().create_timer(1.1 if legend else 0.35, true, false, true).timeout
			t.main.apply_speed()
		if not t.instant():
			await fx.wait_callouts(1.5)   # let the last word land before the meter settles
		# The meter has mostly filled during the build; settle it on the real Take.
		if _pour_tw != null and _pour_tw.is_valid():
			_pour_tw.kill()
		var tw: Tween = t.create_tween()
		var settle: float = 0.55 if t.fast() or absf(after - t.shown_take) > 0.25 * _target else 0.3
		tw.tween_method(_set_take, t.shown_take, after, 0.05 if t.instant() else settle * (0.4 if t.fast() else 1.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw.finished
	else:
		if _pour_tw != null and _pour_tw.is_valid():
			_pour_tw.kill()
		t.shown_take = after
		near_miss(res)
	if res.get("tempo_cut", 0.0) > 0.0:
		fx.callout("MISSED A BEAT  -%d" % int(res.tempo_cut), P.DANGER, 8)
		Sfx.play("lose")
	if run.phase == RunState.Phase.TABLE and run.table.target > target:
		fx.pop_text(meter_at + Vector2(0, 14), "PAYMENT +" + P.num(run.table.target - target), P.DANGER, 1.0)
	fx.callouts_done(1.4 if exceptional else 0.7)
	await _wait(0.6 if exceptional else 0.25)


## The climb passed a rung: stack its title. The last rung is the spin's word.
func _on_rung(tier: int) -> void:
	if tier >= 1:
		_title_banner(tier, tier == _climb_top)


## A win title over the felt. `final`: the spin's last word (it paid the table, or it's the
## biggest title yet), so it holds longer and lands harder. Every step up the ladder hits harder
## than the last; LEGENDARY gets the works.
func _title_banner(tier: int, final: bool) -> void:
	var T: Array = Moments.TITLES[tier]
	var fx = t.main.fx
	var lvl: int = T[5]
	var legend: bool = T[0] == "legendary"
	var style: String = "legendary" if legend else ("wave" if lvl >= 4 else "")
	if not (final and tier == _title_shown):   # the spin's last word doesn't repeat a title already up
		fx.callout(T[1], T[3], T[4], style)   # each title up the ladder stacks on top of the last
	_title_shown = tier
	if not final:   # a rung on the way up: a pop that grows, the sting a step higher each time
		fx.burst(_meter_at, 6 + 3 * lvl, [T[3], P.CREAM], 80.0 + 10.0 * lvl)
		t.main.shake(0.4 + 0.25 * lvl, 0.08 + 0.02 * lvl)
		Sfx.play("sting", 1.0 + 0.06 * tier)
		return
	fx.burst(_meter_at, 10 + 6 * lvl, [T[3], P.CREAM, P.GOLD], 100.0 + 15.0 * lvl)
	t.main.shake(0.6 + 0.36 * lvl, 0.12 + 0.03 * lvl)
	Sfx.play("sting", 1.0 + 0.06 * tier)
	if lvl >= 5:
		fx.edge_pulse(T[3], 0.4 + 0.06 * lvl)
		t.main.buzz("big")
	if lvl >= 6:
		fx.flash(0.15 + 0.05 * (lvl - 6))
		fx.coin_rain(20 + 10 * (lvl - 6))
	if legend:
		fx.flash(1.0)
		fx.stamp("LEGENDARY", P.GOLD, 2.8)
		fx.coin_rain(140)
		for i in range(5):
			fx.burst(Vector2(P.W * (0.1 + 0.2 * i), P.H * 0.3), 30, [Color.from_hsv(i / 5.0, 0.8, 1.0), P.GOLD, P.CREAM], 220.0)
		t.main.shake(10.0, 1.2)
		t.main.buzz("jackpot")
		Sfx.play("jackpot")
		Sfx.play("jackpot", 1.25)


## Every title this spin reached goes in the Casebook; a new one gets a toast.
func _note_titles(take: float) -> void:
	if t.main.in_demo() or t.main.run.is_practice():   # a demo felt (or a Sandbox run) isn't on your record
		return
	var prof = t.main.profile
	var top: int = Moments.win_tier(take, _target)
	var newest := ""
	for i in range(1, top + 1):
		if prof.note_title(Moments.title_id(i), take):
			newest = Moments.TITLES[i][1]
	if newest != "":
		t.main.fx.toast("NEW TITLE: " + newest, "See them all in the Casebook.")


## Coins, layered by the size of the win: one tink for a small one, a cascade for a big one.
func _coins(ratio: float) -> void:
	var n: int = clampi(int(ratio * 14.0) + 1, 1, 9)
	for i in range(n):
		Sfx.play("cash", 1.0 + 0.07 * i + randf() * 0.05)
		if i < n - 1:
			await t.get_tree().create_timer(0.045).timeout


## A win or bonus split into its lines: [label, tag, Take it adds, icon]. The first is the bet's
## own payout; the rest are the modifiers the resolver recorded (e.steps). A share taken off later
## (a multi ball's extra pocket) scales every line alike, so the lines always add up to e.amount.
static func _parts(e: Dictionary) -> Array:
	var steps: Array = e.get("steps", [])
	if steps.is_empty():
		return [["", "", e.amount, ""]]
	var raw: float = float(e.get("base", 0.0))
	for st in steps:
		raw += st.d
	var k: float = e.amount / raw if absf(raw) > 1e-9 else 1.0
	var out := [["", "", float(e.get("base", 0.0)) * k, ""]]
	for st in steps:
		out.append([st.label, st.tag, st.d * k, st.icon])
	return out


## The pause between one modifier line and the next: quick, and quicker on a crowded spin.
func _step_delay(delay: float) -> float:
	return clampf(delay * 0.5, 0.04, 0.12)


## One modifier's line under the bet it changed, and a little flourish where it landed.
## The TAKE box: everything the spin's bets and chips added, before multipliers.
func _add_base(v: float) -> void:
	t.spin_base = maxf(0.0, t.spin_base + v)
	t.base_pop = 1.0


func _mod_row(pt: Array, at: Vector2) -> void:
	_add_base(pt[2])
	var neg: bool = pt[2] < 0.0
	t.score_rows.append({"kind": "mod", "text": "%s  %s" % [str(pt[0]).to_upper(), pt[1]], "amount": ("-" if neg else "+") + t._fmt(absf(pt[2])), "icon": pt[3], "sub": true, "neg": neg})
	t.main.fx.burst(at, 4, [P.VIOLET if not neg else P.DANGER, P.CREAM], 70.0)
	t.main.fx.glint(at, 5, (P.VIOLET if not neg else P.DANGER).lightened(0.5), 6.0)   # the chip shimmers as its modifier lands
	Sfx.play("mult", 1.2 + 0.05 * mini(8, t.score_rows.size() % 9))


## Who a scoring step belongs to, for its pill: [icon, "Magnet on 17"]. Chips by their own kind
## (not just the top chip on the square), betting chips as bets, the ball by its kind, rules by name.
func _who(e: Dictionary, res: Dictionary) -> Array:
	var key: String = e.get("key", "")
	var where: String = t._bet_name(key)
	var chip: String = e.get("chip", "")
	if Content.CHIPS.has(chip):
		var nm: String = Content.CHIPS[chip].name.to_upper()
		return [chip, nm + (" ON " + where if where != "" else "")]
	if chip == "bet":
		return ["bet", "BET ON " + where]
	if chip == "ball":
		var bk: String = res.get("ball", {}).get("kind", "ivory")
		return ["ball:" + bk, Content.BALLS.get(bk, {}).get("name", "Ball").to_upper() + (" " + where if where != "" else "")]
	if e.kind == "mult":
		for k in ["kingmaker", "ace", "crown"]:
			if e.label == Content.CHIPS[k].name:
				return [k, e.label.to_upper()]
		for r in Content.HOUSE_RULES:
			if Content.HOUSE_RULES[r].name == e.label:
				return [r, e.label.to_upper()]
		return ["dealer_signature", e.label.to_upper()]
	return [t._chip_icon(key) if key != "" else "", where]


## Pour the payment meter towards `to` as the build lights up: each win fills a little more,
## a multiplier surges it, a loss drains it back. Fastest speed skips this (one fill at the end).
func _pour(to: float, surge: bool = false) -> void:
	if t.fast() or is_equal_approx(to, t.shown_take):
		return
	if _pour_tw != null and _pour_tw.is_valid():
		_pour_tw.kill()
	var dur: float = clampf(0.22 + absf(to - t.shown_take) / _target * 0.6, 0.22, 0.45)
	if surge:
		dur = 0.5
	_pour_tw = t.create_tween()
	_pour_tw.tween_method(_set_take, t.shown_take, to, dur).set_trans(Tween.TRANS_BACK if surge else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## One step of the meter: coin ticks rising in pitch as it fills, a pulse at halfway, a flash when paid.
func _set_take(v: float) -> void:
	var old: float = t.shown_take
	t.shown_take = v
	if v > old:
		t.meter_pulse = maxf(t.meter_pulse, 0.45)
		var now := Time.get_ticks_msec()
		if now - _last_tick > 55:
			_last_tick = now
			Sfx.play("cash", 1.0 + 0.8 * clampf(v / _target, 0.0, 1.0))
		if old < _target * 0.5 and v >= _target * 0.5 and v < _target:
			t.meter_pulse = 1.0
			t.main.fx.pop_text(_meter_at + Vector2(0, 16), "HALFWAY", P.CREAM, 0.6)
		if old < _target and v >= _target:
			t.meter_pulse = 1.0
			t.meter_paid_flash = 1.0
			Sfx.play("bell")
			t.main.fx.pop_text(_meter_at + Vector2(0, 16), "PAID!", P.GOLD, 1.0)
			t.main.fx.burst(_meter_at + Vector2(150, 0), 30, [P.GOLD, P.CREAM, P.GOOD], 130.0)
			Sfx.play("buy", 1.2)


## A one-line summary of where the spin's Take came from.
func receipt(res: Dictionary) -> String:
	var B = t.main.run.felt.board
	var parts := []
	var wins := 0.0
	var bonus := 0.0
	for e in res.events:
		match e.kind:
			"win":
				wins += e.amount
			"bonus":
				bonus += e.amount
	if wins > 0.0:
		parts.append("Bets +" + P.num(wins))
	if bonus > 0.0:
		parts.append("Chips +" + P.num(bonus))
	for e in res.events:
		if e.kind == "mult":
			parts.append("%s x%s" % [e.label, t._fmt(e.amount)])
	if res.lost > 0:
		parts.append("Lost -%d" % res.lost)
	if res.cash > 0:
		parts.append("+$%d" % res.cash)
	if parts.is_empty():
		return "%s %s: nothing on it" % [B.label(res.pocket), B.colour_name(res.pocket)]
	return "  ·  ".join(parts) + "   =  +" + P.num(res.take)


## The ball landed right next to one of your numbers: let the player feel it.
func near_miss(res: Dictionary) -> void:
	var run = t.main.run
	var B = run.felt.board
	for c in run.felt.chips:
		if not Board.is_straight(c.bet):
			continue
		var n := Board.straight_number(c.bet)
		if n == res.pocket:
			continue
		if B.wheel_distance(n, res.pocket) == 1 or res.pocket in B.neighbours(n):
			t.felt_view.near(c.bet)
			t.main.fx.pop_text(t.main.fx.local(t.felt_view.key_global(c.bet)) - Vector2(0, 8), "SO CLOSE", P.CREAM)
			Sfx.play("near")
			Sfx.play("ooh")
			return


## The reward breakdown after a table is paid.
func show_tally() -> void:
	var run = t.main.run
	var info: Dictionary = t.main.last_clear
	if info.is_empty():
		return
	var rows := [
		["PAYMENT", "%s / %s" % [P.num(info.take), P.num(info.target)], P.CREAM],
		["BASE PAY", "+$%d" % Content.CLEAR_CASH[info.table], P.GOLD],
	]
	if info.get("bonus_pick", false):
		rows.append(["%d BALLS LEFT" % info.spins_left, "PICK A BONUS", P.CYAN])
	elif info.spins_left > 0:
		rows.append(["%d SPIN%s LEFT" % [info.spins_left, "" if info.spins_left == 1 else "S"], "+$%d" % (info.spins_left * Content.CASH_PER_SPIN_LEFT), P.GOLD])
	if info.comps > 0:
		rows.append(["INTEREST", "+$%d" % info.comps, P.GOLD])
	for x in info.get("extras", []):
		rows.append([x[0], "+$%d" % x[1], P.CYAN])
	var spare: float = maxf(0.0, floor(info.take - info.target))
	if spare > 0.0:
		rows.append(["SPARE TAKE SAVED", "+" + P.num(spare), P.VIOLET, "take"])
		rows.append(["DEALER'S BANK", P.num(run.overflow), P.VIOLET.lightened(0.3), "take"])
	rows.append(["GOAL", (P.num(run.goal_left()) + " TO GO") if run.goal_left() > 0.0 else "MADE IT", P.DANGER if run.goal_left() > 0.0 else P.GOOD])
	t.main.fx.show_tally("TABLE CLEARED  +$%d" % info.reward, rows)
