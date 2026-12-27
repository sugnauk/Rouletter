extends RefCounted
## Chance of reaching a Take target, assuming the felt as it stands now is repeated for every
## remaining spin (betting chips re-placed the same way), with the table's balls in their order.
## Exact over the fair wheel, apart from stateful effects (growth, streaks), which it ignores.
## Shown in the HUD as an estimate.

const Resolver := preload("res://core/resolver.gd")
const Preview := preload("res://core/preview.gd")
const Content := preload("res://core/content.gd")
const Balls := preload("res://core/balls.gd")


## Per-spin Take distribution: {take_bucket(int): probability}.
## Crooked pockets are weighted by width; on the Twin Ball wheel every pair of balls counts.
## Cached per felt (the HUD asks after every bet).
static func spin_distribution(felt) -> Dictionary:
	return Preview._cached("odds#" + Preview.sig(felt), func(): return _spin_distribution(felt))


static func _spin_distribution(felt) -> Dictionary:
	var dist := {}
	var pockets: Array = felt.board.pockets
	if not felt.board.def.get("twin", false):
		var sp: Dictionary = Preview.spins(felt)
		for pocket in pockets:
			var t: float = floor(sp[pocket].take)
			dist[t] = dist.get(t, 0.0) + felt.pocket_chance(pocket)
		return dist
	# Twin Ball: resolve each pocket once and group pockets that resolve the same way, then combine
	# every pair of groups with plain arithmetic (the rules of Resolver.combine_twin: a stake is
	# charged once; both balls in one pocket is x3, so same-pocket pairs are counted apart).
	var groups := {}   # outcome key -> {g, l, ls, q (chance), qq (sum of chance squared)}
	for p in pockets:
		var r := Resolver.resolve_spin(felt, p)
		var ls := Resolver._losses(r)
		var key := "%s|%d|%s" % [r.gross, r.lost, ls]
		if not groups.has(key):
			groups[key] = {"g": r.gross, "l": r.lost, "ls": ls, "q": 0.0, "qq": 0.0}
		var q: float = felt.pocket_chance(p)
		groups[key].q += q
		groups[key].qq += q * q
	for ga in groups.values():
		for gb in groups.values():
			var la: Dictionary = ga.ls
			var lb: Dictionary = gb.ls
			var refund := 0
			for k in la:
				var x: int = la[k]
				var y: int = lb.get(k, 0)
				refund += mini(x, y) if y > 0 else x
			for k in lb:
				if not la.has(k):
					refund += lb[k]
			var take: float = maxf(0.0, ga.g + gb.g - maxi(0, ga.l + gb.l - refund))
			var pair_q: float = ga.q * gb.q
			if is_same(ga, gb) and take > 0.0:   # the same pocket twice is a TWIN: x3
				var t3: float = floor(take * Content.TWIN_MULT)
				dist[t3] = dist.get(t3, 0.0) + ga.qq
				pair_q -= ga.qq
			if pair_q > 1e-12:
				var t: float = floor(take)
				dist[t] = dist.get(t, 0.0) + pair_q
	return dist


## One throw's Take distribution: {take: probability}, from the same per-pocket numbers as
## TAKE/SPIN (Balls.pocket_values), so a ball's extra pockets count here too. `ball` empty: the
## felt's own ball, exactly. Otherwise a later throw at this table, valued from the plain felt's
## pockets with that ball's extras (its payout effects aside), so it costs no wheel resolves.
static func throw_distribution(felt, ball: Dictionary = {}) -> Dictionary:
	if felt.board.def.get("twin", false):
		return spin_distribution(felt)
	var own: bool = ball.is_empty()
	return Preview._cached("td%s#%s" % ["" if own else str(ball), Preview.sig(felt)], func(): return _throw_distribution(felt, ball))


static func _throw_distribution(felt, ball: Dictionary) -> Dictionary:
	var vals := throw_values(felt, ball)
	var dist := {}
	for p in felt.board.pockets:
		var v: float = maxf(0.0, vals[p])
		dist[v] = dist.get(v, 0.0) + felt.pocket_chance(p)
	return dist


## What a throw is worth in every pocket: {pocket: Take} (`ball` as in throw_distribution).
static func throw_values(felt, ball: Dictionary = {}) -> Dictionary:
	var fb: Dictionary = felt.ball
	var own_plain: bool = fb.is_empty() or Balls.is_plain(fb)
	var plain_sp: Dictionary = Preview.spins(felt) if own_plain else Preview.spins(Balls._plain(felt))
	var vals: Dictionary
	if ball.is_empty():
		vals = Balls.pocket_values(felt, plain_sp, Preview.spins(felt))
	elif Balls.is_plain(ball):
		vals = Balls.pocket_values(felt, plain_sp, plain_sp, Balls.ivory())
	else:
		vals = Balls.pocket_values(felt, plain_sp, plain_sp, ball)
	return vals


## Chance of making `need` more Take in `spins` throws, betting as the felt stands every throw.
## `balls`: the table's balls still to come, in order (RunTable.upcoming_balls); the first is the
## one on the felt now. Without them every throw is the felt's own ball.
static func hit_chance(felt, need: float, spins: int, balls: Array = []) -> float:
	if need <= 0.0:
		return 1.0
	if spins <= 0:
		return 0.0
	var later := []
	for i in range(1, spins):
		later.append(str(balls[i]) if i < balls.size() else "")
	var bk: String = ",".join(later).sha256_text() if not balls.is_empty() else ""
	return Preview._cached("hc%s/%d/%s#%s" % [str(ceil(need)), spins, bk, Preview.sig(felt)], func(): return _hit_chance(felt, need, spins, balls))


## Sums are counted in BINS steps between 0 and the target (exact for small targets), so the
## work stays the same however big the late-game numbers get. On big targets a Take between two
## steps is split across both by distance, so the average stays true (always rounding down made
## lots of small hits add up to too little).
const BINS := 256


static func _hit_chance(felt, need: float, spins: int, balls: Array = []) -> float:
	var target: float = ceil(need)
	var scale: float = maxf(1.0, target / BINS)
	var goal: int = int(ceil(target / scale))
	var steps := {}   # distribution key -> binned steps
	var per_spin := []
	for i in range(spins):
		var b: Dictionary = {}
		if i > 0 and i < balls.size():
			b = balls[i]
		var key: String = str(b)
		if not steps.has(key):
			steps[key] = _bin(throw_distribution(felt, b), scale, goal)
		per_spin.append(steps[key])
	# Cap sums at the goal: everything at or above it counts as a hit. (Flat arrays: a big bag on a
	# crowded felt is tens of thousands of sums.)
	var cur := PackedFloat64Array()
	cur.resize(goal + 1)
	cur[0] = 1.0
	for step: Dictionary in per_spin:
		var nxt := PackedFloat64Array()
		nxt.resize(goal + 1)
		nxt[goal] = cur[goal]
		var ds := PackedInt32Array(step.keys())
		var qs := PackedFloat64Array(step.values())
		for a in range(goal):
			var ca: float = cur[a]
			if ca == 0.0:
				continue
			for i in range(ds.size()):
				nxt[mini(a + ds[i], goal)] += ca * qs[i]
		cur = nxt
	return clampf(cur[goal], 0.0, 1.0)


static func _bin(dist: Dictionary, scale: float, goal: int) -> Dictionary:
	var step := {}
	for d in dist:
		var q: float = dist[d]
		if scale <= 1.0:   # whole numbers: exact
			var b0: int = mini(int(floor(d)), goal)
			step[b0] = step.get(b0, 0.0) + q
			continue
		var x: float = d / scale
		if x >= goal:
			step[goal] = step.get(goal, 0.0) + q
			continue
		var lo: int = int(floor(x))
		var fr: float = x - lo
		step[lo] = step.get(lo, 0.0) + q * (1.0 - fr)
		if fr > 0.0:
			var hi: int = mini(lo + 1, goal)
			step[hi] = step.get(hi, 0.0) + q * fr
	return step


## hit_chance with nudges in hand: the chance if every nudge is used as well as it can be. Worked
## back from the last throw: for each Take so far and each number of nudges left, every pocket is
## worth the best that can be reached from it. It takes longer than a plain estimate, so it runs a
## little at a time: `begin`, then `step(budget)` until it's true, then read `result`.
class Nudged:
	const Odds := preload("res://core/odds.gd")
	const STEPS := 64   ## Take steps between 0 and the target (exact for small ones)
	var result := 0.0
	var key := ""
	var _q: Array = []       # per throw, first to last: [[chance, best Take for 0, 1, 2.. nudges], ...], in steps
	var _goal := 1
	var _n := 0              # nudges in hand
	var _v: Array = []       # chance from here: [nudges left][Take steps so far]
	var _i := -1             # the throw being worked out
	var _nxt: Array = []
	var _a := 0

	func begin(felt, need: float, spins: int, balls: Array, nudges: int) -> void:
		var target: float = maxf(1.0, ceil(need))
		var scale: float = maxf(1.0, target / STEPS)
		_goal = int(ceil(target / scale))
		var order: Array = felt.board.order
		_n = mini(nudges, (order.size() - 1) / 2)
		var made := {}
		for i in spins:
			var b: Dictionary = balls[i] if i > 0 and i < balls.size() else {}
			var bk := str(b)
			if not made.has(bk):
				made[bk] = _groups(felt, Odds.throw_values(felt, b), order, scale)
			_q.append(made[bk])
		for n in _n + 1:
			var last := PackedFloat64Array()
			last.resize(_goal + 1)
			last[_goal] = 1.0
			_v.append(last)
		_i = spins - 1
		_fresh()

	## Pockets that offer the same choices are worked out once.
	func _groups(felt, vals: Dictionary, order: Array, scale: float) -> Array:
		var by := {}
		for at in order.size():
			var row := PackedFloat64Array()
			var top := 0.0
			for c in _n + 1:
				for d in [c, -c]:
					top = maxf(top, float(vals[order[posmod(at + d, order.size())]]))
				row.append(minf(float(_goal), top / scale if scale > 1.0 else floor(top)))
			by[row] = by.get(row, 0.0) + felt.pocket_chance(order[at])
		return by.keys().map(func(r): return [by[r], r])

	func _fresh() -> void:
		_nxt = []
		for n in _n + 1:
			var e := PackedFloat64Array()
			e.resize(_goal + 1)
			e[_goal] = 1.0
			_nxt.append(e)
		_a = 0

	func step(budget_usec: int) -> bool:
		var t0 := Time.get_ticks_usec()
		while _i >= 0:
			# (the first throw starts from nothing: only that one sum is needed)
			while _a < (_goal if _i > 0 else 1):
				_sum(_a)
				_a += 1
				if Time.get_ticks_usec() - t0 > budget_usec:
					return false
			_v = _nxt
			_i -= 1
			_fresh()
		result = clampf(_v[_n][0], 0.0, 1.0)
		return true

	func _sum(a: int) -> void:
		var groups: Array = _q[_i]
		for n in range(0 if _i > 0 else _n, _n + 1):
			var s := 0.0
			for g: Array in groups:
				var row: PackedFloat64Array = g[1]
				var best := 0.0
				var was := -1.0
				for c in n + 1:
					var w: float = row[c]
					if w == was:   # no better for one more nudge
						continue
					was = w
					var x: float = a + w
					var v: PackedFloat64Array = _v[n - c]
					var y := 1.0
					if x < _goal:
						var lo := int(x)
						var fr: float = x - lo
						y = v[lo] + (v[lo + 1] - v[lo]) * fr if fr > 0.0 else v[lo]
					if y > best:
						best = y
				s += g[0] * best
			_nxt[n][a] = s


## Nudges change the chance of paying off (hit_chance ignores them). The whole answer at once.
static func nudged_chance(felt, need: float, spins: int, balls: Array, nudges: int) -> float:
	if need <= 0.0:
		return 1.0
	if spins <= 0:
		return 0.0
	if nudges <= 0 or felt.board.def.get("twin", false):
		return hit_chance(felt, need, spins, balls)
	var job := Nudged.new()
	job.begin(felt, need, spins, balls, nudges)
	while not job.step(1000000):
		pass
	return job.result
