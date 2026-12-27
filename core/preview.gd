extends RefCounted
## "What if" previews built from Resolver dry-runs (never mutate the felt):
##   fires_at        - if this pocket hits, which bet areas score and how much
##   pays_on         - the pockets where a chip (placed on a given square) adds something
##   ev_gain_*       - how much an item would add to the average spin with your current felt
##   clearing_pockets - the pockets that would pay the rest of the table in one spin
## Used by the felt hover, the Cage hints and the payment-first HUD.

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Resolver := preload("res://core/resolver.gd")
const Balls := preload("res://core/balls.gd")


## Results are cached by the felt's state, so hovering back and forth (and the per-refresh
## "could clear" rings) don't re-run dozens of spin resolutions on slow devices.
## Bounded by count and keyed by a short hash of the layout, so a crowded late-game felt can't
## grow it into hundreds of MB (on the web, memory once grown is never given back, and iOS kills a
## Home Screen app that uses too much). The oldest quarter goes when it's full.
static var _cache := {}
const CACHE_MAX := 192


## How long the background previews may work in one frame (microseconds). A phone's browser
## runs this code several times slower than a desktop, so it gets a smaller slice: the work
## takes a few more frames, but no frame stutters. (Each step is at least one pocket.)
static func frame_budget() -> int:
	return 1500 if OS.has_feature("web") or DisplayServer.is_touchscreen_available() else 4000


## What's left of this frame's slice. Everything that works in the background (the HUD's odds, a
## held chip's pockets, its best spot) draws on the one slice: spend() what you used.
static var _slice_frame := -1
static var _slice_used := 0


static func frame_left() -> int:
	if Engine.get_process_frames() != _slice_frame:
		_slice_frame = Engine.get_process_frames()
		_slice_used = 0
	return maxi(0, frame_budget() - _slice_used)


static func spend(since_usec: int) -> void:
	frame_left()   # (a new frame starts a new slice)
	_slice_used += Time.get_ticks_usec() - since_usec


## Forget everything (a new table, a Cage visit, a new run: old layouts never come back).
static func clear() -> void:
	_cache.clear()


## How full it is: entries, and the felt copies held by unfinished hover jobs.
static func stats() -> String:
	var jobs := 0
	for k in _cache:
		if str(k).begins_with("w"):
			jobs += 1
	return "%d entries, %d jobs" % [_cache.size(), jobs]


## Make room: drop the oldest quarter (dictionaries keep insertion order).
static func _make_room() -> void:
	if _cache.size() < CACHE_MAX:
		return
	var drop: int = CACHE_MAX / 4
	for k in _cache.keys().slice(0, drop):
		_cache.erase(k)


## The layout's cache key: a hash of its full signature (thousands of characters late game).
static func sig(felt) -> String:
	return signature(felt).sha256_text()


static func signature(felt) -> String:
	var parts := []
	for c in felt.chips:
		parts.append("%s:%s:%d:%s:%s:%d" % [c.kind, c.bet, c.value, c.flaw, c.mod, c.copies])
	var all := [felt.board.wheel_id, ",".join(parts), ",".join(felt.house_rules), ",".join(felt.wheel_rules),
		felt.square_upgrades, felt.bet_upgrades, felt.boss_rule, felt.condition, felt.frozen_id,
		felt.red_streak, felt.hit_streak, felt.last_pocket, felt.spin_no, felt.final_spin,
		felt.weights, felt.arc_start, felt.extra_ball, felt.second_wind_used, felt.ovation_used, felt.ball, felt.nudged, felt.nudges_left]
	return "|".join(all.map(func(x): return str(x)))


static func _cached(key: String, make: Callable):
	if _cache.has(key):
		return _cache[key]
	_make_room()
	var v = make.call()
	_cache[key] = v
	return v


## Every pocket resolved once for this layout, slimmed down (no felt copies): pocket ->
## {take, gross, cash, stack, keys, acts}. The HUD's odds and Take/spin, the "could clear" rings,
## hovers and every chip's "pays on" read this, so a layout costs one pass over the wheel.
## `acts`: who acted in that spin: "kind|square" for each chip's own wins, bonuses, cash and
## multipliers, "id:<n>" for each chip that grew or moved.
static func spins(felt) -> Dictionary:
	fill_spins(felt, 1 << 30)
	return _cache["s#" + sig(felt)].pockets


## Resolve this layout's pockets for up to `budget_usec` (a hover steps it a few ms a frame).
## True once every pocket is done.
static func fill_spins(felt, budget_usec: int) -> bool:
	var key := "s#" + sig(felt)
	if not _cache.has(key):
		_make_room()
		_cache[key] = {"done": false, "pockets": {}}
	var entry: Dictionary = _cache[key]
	if entry.done:
		return true
	var t0 := Time.get_ticks_usec()
	for p in felt.board.pockets:
		if entry.pockets.has(p):
			continue
		entry.pockets[p] = _slim(Resolver.resolve_spin(felt, p))
		if Time.get_ticks_usec() - t0 >= budget_usec:
			break
	entry.done = entry.pockets.size() >= felt.board.pockets.size()
	return entry.done


static func _slim(r: Dictionary) -> Dictionary:
	var keys := {}
	var acts := {}
	for e in r.events:
		if e.key != "" and e.kind in ["win", "bonus", "cash"]:
			keys[e.key] = true
		var ch: String = e.get("chip", "")
		if Content.CHIPS.has(ch) and e.kind in ["win", "bonus", "cash", "mult"]:
			acts["%s|%s" % [ch, e.key]] = true
	for ef in r.effects:
		if (ef.get("type", "") == "value" and ef.get("delta", 0) > 0) or ef.get("type", "") == "move":
			acts["id:%d" % ef.id] = true
	return {"take": r.take, "gross": r.gross, "cash": r.cash, "stack": r.stack, "keys": keys.keys(), "acts": acts}


## Did chip `c` itself act in this slim spin? Its own events on its own square, its multiplier
## (any square), or growing / moving. Not what other chips do because it's there.
static func _acted(sl: Dictionary, c) -> bool:
	var a: Dictionary = sl.acts
	return a.has("%s|%s" % [c.kind, c.bet]) or a.has("%s|" % c.kind) or a.has("id:%d" % c.id)


## Resolver.expected_value, from spins(): the same numbers, shared with the other readers.
static func expected_value(felt) -> Dictionary:
	var sp := spins(felt)
	var t := 0.0
	var g := 0.0
	var st := 0.0
	var cash := 0.0
	for p in felt.board.pockets:
		var q: float = felt.pocket_chance(p)
		t += sp[p].take * q
		g += sp[p].gross * q
		st += sp[p].stack * q
		cash += sp[p].cash * q
	return {"take": t, "net": (g + st) - felt.bet_stakes(), "cash": cash}


## Are this layout's spins all worked out (so readers won't stall the frame)?
static func spins_ready(felt) -> bool:
	return _cache.get("s#" + sig(felt), {}).get("done", false)


## pays_on, a few milliseconds at a time: the pockets once they're known, null while working.
## The imagined layout (with the new chip) is kept so its spins can fill across frames.
static func pays_on_try(felt, kind: String, key: String, value: int, flaw: String, budget_usec: int):
	var pk := "p%s/%s/%d/%s#%s" % [kind, key, value, flaw, sig(felt)]
	if _cache.has(pk):
		return _cache[pk]
	var wk := "w" + pk
	if not _cache.has(wk):
		var with = felt.copy()
		var nc = with.add_chip(kind, key, value, flaw)
		_make_room()
		_cache[wk] = {"felt": with, "id": nc.id}
	var job: Dictionary = _cache[wk]
	if not fill_spins(job.felt, budget_usec):
		return null
	var sp: Dictionary = _cache["s#" + sig(job.felt)].pockets
	var nc2 = job.felt.find(job.id)
	var out := []
	for p in felt.board.pockets:
		if nc2 != null and _acted(sp[p], nc2):
			out.append(p)
	_cache[pk] = out
	_cache.erase(wk)   # the job's felt copy is done with
	return out


## If `pocket` hits: {keys (bet areas that score or trigger), take, cash}.
static func fires_at(felt, pocket: int) -> Dictionary:
	return _cached("f%d#%s" % [pocket, sig(felt)], func(): return _fires_at(felt, pocket))


static func _fires_at(felt, pocket: int) -> Dictionary:
	var sp: Dictionary = spins(felt)
	if not sp.has(pocket):
		return {"keys": [], "take": 0.0, "cash": 0}
	return {"keys": sp[pocket].keys, "take": sp[pocket].take, "cash": sp[pocket].cash}


## Pockets where adding chip `kind` on `key` gives more Take, cash or levels than without it.
static func pays_on(felt, kind: String, key: String, value: int = 1, flaw: String = "") -> Array:
	return _cached("p%s/%s/%d/%s#%s" % [kind, key, value, flaw, sig(felt)], func(): return _pays_on(felt, kind, key, value, flaw))


static func _pays_on(felt, kind: String, key: String, value: int = 1, flaw: String = "") -> Array:
	var with = felt.copy()
	var nc = with.add_chip(kind, key, value, flaw)
	var out := []
	for p in felt.board.pockets:
		if _acted(_slim(Resolver.resolve_spin(with, p)), nc):
			out.append(p)
	return out


## What a spin paid before losses are netted off (so a chip's bonus still shows on a spin
## where other bets lose more than it adds).
static func _gross(r: Dictionary) -> float:
	var g := 0.0
	var m := 1.0
	for e in r.events:
		if e.kind in ["win", "bonus"]:
			g += e.amount
		elif e.kind == "mult":
			m *= e.amount
	return g * m


## Pockets where an existing chip (by id) pays: where the chip itself acts (its own wins,
## bonuses, cash, multiplier, growth). What other chips do because of it (Ivory Tower paying on
## your tallest chip, Relay passing a win along) counts for those chips, not this one.
static func chip_pays_on(felt, chip_id: int) -> Array:
	var c = felt.find(chip_id)
	if c == null:
		return []
	var sp := spins(felt)
	var out := []
	for p in felt.board.pockets:
		if _acted(sp[p], c):
			out.append(p)
	return out


## Jobs for the chips in `ids` whose pockets aren't known yet (for a screen to step a few
## milliseconds a frame while you hover). One job per layout: every chip reads the same spins.
static func jobs_for(felt, ids: Array) -> Array:
	if ids.is_empty() or _cache.get("s#" + sig(felt), {}).get("done", false):
		return []
	return [{"felt": felt}]


## Step `jobs` within `budget_usec` in all; true when they're all done.
static func step_jobs(jobs: Array, budget_usec: int) -> bool:
	for j in jobs:
		if not fill_spins(j.felt, budget_usec):
			return false
	return true


## A chip's pockets, if this layout's spins are already worked out (null while they aren't).
static func chip_pays_cached(felt, chip_id: int):
	if not _cache.get("s#" + sig(felt), {}).get("done", false):
		return null
	return chip_pays_on(felt, chip_id)


## (Kept for callers that step one chip: the same job as jobs_for.)
static func chip_job(felt, _chip_id: int) -> Dictionary:
	return {"felt": felt}


static func step_job(job: Dictionary, budget_usec: int) -> bool:
	return fill_spins(job.felt, budget_usec)


## A legal square to imagine a chip on (for previews before it's placed).
static func rep_key(felt, kind: String) -> String:
	var spec: Dictionary = Content.CHIPS.get(kind, {})
	var B = felt.board
	if spec.get("zero_only", false):
		return Board.straight_key(B.zeros[0]) if not B.zeros.is_empty() else ""
	if spec.get("line_only", false):
		return "CO1" if B.has_bet("CO1") else "SP1_2"
	for lf in Content.LINE_FLAGS:
		if spec.get(lf, false):
			for k in B.all_bet_keys():
				if B.bet(k).type == Content.LINE_FLAGS[lf]:
					return k
	if spec.get("even_only", false):
		return "RED"
	if spec.get("box_only", false):
		return "RED"
	if spec.get("coldoz_only", false):
		return "COL1"
	if spec.get("column_only", false):
		return "COL1"
	if spec.get("black_only", false):
		for n in range(1, B.numbers + 1):
			if B.is_black(n):
				return Board.straight_key(n)
	var targets := Content.target_numbers(kind, B)
	if not targets.is_empty():
		return Board.straight_key(targets[0])
	return "S1"


## Triggers whose pockets don't depend on where the chip sits (safe to preview from the Cage).
static func absolute_trigger(kind: String) -> bool:
	var t: Dictionary = Content.CHIPS.get(kind, {}).get("trigger", {})
	return not t.is_empty() and t.on in ["odd", "even", "low", "high", "set", "zero", "by_zero"]


## Average extra Take per spin from adding a House Rule to your felt as it stands.
static func ev_gain_rule(felt, rule: String) -> float:
	var with = felt.copy()
	if rule in felt.house_rules:   # a level-up
		if rule not in Content.LEVELLING_RULES:
			return 0.0
		with.rule_levels[rule] = int(with.rule_levels.get(rule, 1)) + 1
	else:
		with.house_rules.append(rule)
	return Resolver.expected_value(with).take - Resolver.expected_value(felt).take


## Average extra Take per spin from adding chip `kind` on `key`.
static func ev_gain_chip(felt, kind: String, key: String) -> float:
	if key == "":
		return 0.0
	var with = felt.copy()
	with.add_chip(kind, key, Content.arrival_level(kind))   # rarer chips arrive levelled
	return Resolver.expected_value(with).take - Resolver.expected_value(felt).take


## Pockets whose spin alone would pay the remaining `need`.
static func clearing_pockets(felt, need: float) -> Array:
	return _cached("c%s#%s" % [str(need), sig(felt)], func(): return _clearing_pockets(felt, need))


static func _clearing_pockets(felt, need: float) -> Array:
	var out := []
	if need <= 0.0:
		return out
	var sp: Dictionary = spins(felt)
	for p in felt.board.pockets:
		if sp[p].take >= need:
			out.append(p)
	return out


## The felt as it would stand at the next table if you re-laid `bets` (key -> chips).
static func with_layout(felt, bets: Dictionary):
	var f = felt.copy()
	for k in bets:
		if f.board.has_bet(k) and bets[k] > 0:
			f.add_chip("bet", k, bets[k])
	return f


## Loadout-aware lines for a Cage item: what it would add to your felt and last layout.
## Returns {lines: Array[String], pockets: Array} (pockets to light on the Cage felt).
static func cage_hints(run, item: Dictionary) -> Dictionary:
	var out := {"lines": [], "pockets": []}
	var f = with_layout(run.felt, run.last_bets)
	var have_layout: bool = not run.last_bets.is_empty()
	match item.type:
		"ball":
			if have_layout:
				var fb = f.copy()
				fb.ball = {}
				var plain: float = Resolver.expected_value(fb).take
				fb.ball = Balls.make(item.id)
				var with_ball: float = Balls.expected_take(fb)
				if plain > 0.05:
					out.lines.append("With your last layout: a throw of it averages %.1f Take (Ivory %.1f)." % [with_ball, plain])
		"rule":
			if not have_layout:
				return out
			var g := ev_gain_rule(f, item.id)
			if absf(g) >= 0.05:
				out.lines.append("With your last layout: %s%.1f Take a spin on average." % ["+" if g > 0 else "", g])
			else:
				out.lines.append("Does little for your last layout.")
		"chip":
			var kind: String = item.id
			if absolute_trigger(kind):
				var key := rep_key(f, kind)
				out.pockets = pays_on(f, kind, key)
				out.lines.append("Pays on %d of %d pockets (lit on the felt): about +%.1f Take a spin." % [out.pockets.size(), f.board.pockets.size(), ev_gain_chip(f, kind, key)])
			elif have_layout:
				var best := ""
				var best_g := 0.0
				for k in run.last_bets:
					if run.can_place_chip(kind, k):
						var g := ev_gain_chip(f, kind, k)
						if g > best_g:
							best_g = g
							best = k
				if best != "":
					var B = f.board
					var where: String = B.label(Board.straight_number(best)) if Board.is_straight(best) else best
					out.lines.append("Best on your %s bet: about +%.1f Take a spin." % [where, best_g])
					out.pockets = pays_on(f, kind, best)
	return out
