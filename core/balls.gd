extends RefCounted
## The Ball Bag: the balls you throw (Content.BALLS) and their engravings (Content.ENGRAVINGS).
##
## Every ball lands with a fair roll; no ball steers where it goes. Payout balls and engravings
## change what the landing pocket pays (Resolver._ball_payout). Multi balls light more pockets:
## each extra pocket scores the whole felt again, as if it were its own throw, at a share, and
## the spin's Take is the sum. Extra pockets only add Take: stakes are only ever charged once,
## and the felt moves on from the landing pocket alone.
##
## A ball in the bag is plain data: {kind, eng, num, hits, piggy}.

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Resolver := preload("res://core/resolver.gd")

## How fancy a ball is (the Inspector and the Collector take the fanciest first).
const RANK := {"common": 1, "rare": 2, "legendary": 3, "mythic": 4}


static func ivory() -> Dictionary:
	return {"kind": "ivory", "eng": "", "num": -1, "hits": 0, "piggy": 0}


static func make(kind: String) -> Dictionary:
	var b := ivory()
	b.kind = kind if Content.BALLS.has(kind) else "ivory"
	return b


static func spec(kind: String) -> Dictionary:
	return Content.BALLS.get(kind, Content.BALLS.ivory)


static func is_plain(ball: Dictionary) -> bool:
	return ball.get("kind", "ivory") == "ivory" and ball.get("eng", "") == ""


static func is_multi(kind: String) -> bool:
	return spec(kind).family == "multi"


## A ball's name for cards and pills: "Gold Ball", "Gold Ball, Chalk Mark", "Engraved 17".
static func ball_name(ball: Dictionary) -> String:
	var n: String = spec(ball.get("kind", "ivory")).name
	var e: String = ball.get("eng", "")
	if e != "":
		n += ", " + engraving_name(e, int(ball.get("num", -1)))
	return n


static func engraving_name(e: String, num: int = -1) -> String:
	if e == "number" and num >= 0:
		return "Engraved %d" % num
	return Content.ENGRAVINGS.get(e, {}).get("name", e)


## A ball's card text: its own effect, its engraving's and any counters (Glass cracks, Piggy).
static func ball_desc(ball: Dictionary) -> String:
	var k: String = ball.get("kind", "ivory")
	var lines := [spec(k).desc]
	var e: String = ball.get("eng", "")
	if e != "":
		var ed: String = Content.ENGRAVINGS[e].desc
		if e == "number":
			ed = "Landing on %d: Take x3." % int(ball.get("num", -1))
		if e in ["seven", "chalk", "golden_touch", "lucky_zero"]:
			ed += " (The + Take grows with each night's payments.)"
		lines.append(engraving_name(e, int(ball.get("num", -1))) + ": " + ed)
	if k == "glass":
		lines.append("Cracks: %d of %d." % [int(ball.get("hits", 0)), Content.GLASS_HITS])
	if k == "piggy" and int(ball.get("piggy", 0)) > 0:
		lines.append("Saved inside: $%d." % int(ball.piggy))
	return "\n".join(lines)


## How fancy a ball is, for the Enforcers who take the best ones (0 for a plain Ivory ball).
static func fanciness(ball: Dictionary) -> int:
	var k: String = ball.get("kind", "ivory")
	var r: int = 0 if k == "ivory" else RANK.get(spec(k).rarity, 1) * 10 + spec(k).price
	if ball.get("eng", "") != "":
		r += 3
	return r


# --- Extra pockets -----------------------------------------------------------------------------

static func _at(B, p: int, k: int) -> int:
	var i: int = B.order.find(p)
	return B.order[posmod(i + k, B.order.size())]


## The nearest pocket of a colour round the wheel (not `p` itself).
static func _nearest(B, p: int, red: bool) -> int:
	var half: int = B.order.size() / 2 + 1
	for k in range(1, half):
		for d in [k, -k]:
			var q := _at(B, p, d)
			if B.colour_of(q) == ("red" if red else "black"):
				return q
	return p


## The extra pockets a throw lights, from its landing pocket: [{pocket, share, why}].
##   draw.call() -> a random pocket (fair, as the wheel deals), rnd.call(n) -> 0..n-1,
##   scores.call(p) -> does pocket p score on its own, main_scored: did the landing pocket score,
##   once: per-table flags (Ghost, Oiled, Split Seam), keyed by bag slot.
static func extras(ball: Dictionary, p: int, B, draw: Callable, rnd: Callable, scores: Callable,
		main_scored: bool, once: Dictionary) -> Array:
	var out := []
	var k: String = ball.get("kind", "ivory")
	var sp: Dictionary = spec(k)
	var x: float = sp.get("extra", 0.0)
	var slot: String = str(ball.get("slot", -1))
	match k:
		"bouncing":
			out.append({"pocket": _at(B, p, 1 if rnd.call(2) == 0 else -1), "share": x, "why": "hop"})
		"comet":
			for d in [1, 2]:
				out.append({"pocket": _at(B, p, d), "share": x, "why": "tail"})
		"twin_balls":
			out.append({"pocket": draw.call(), "share": x, "why": "twin"})
		"triplets":
			for i in range(2):
				out.append({"pocket": draw.call(), "share": x, "why": "triplet"})
		"scatter":
			for i in range(4):
				out.append({"pocket": draw.call(), "share": x, "why": "pellet"})
		"cue":
			out.append({"pocket": _at(B, p, B.order.size() / 2), "share": x, "why": "across"})
		"mirror_ball":
			if p > 0:
				out.append({"pocket": B.numbers + 1 - p, "share": x, "why": "mirror"})
		"rubber":
			var dir: int = 1 if rnd.call(2) == 0 else -1
			for d in [3, 6]:
				out.append({"pocket": _at(B, p, d * dir), "share": x, "why": "bounce"})
		"ripple":
			for d in [-1, 1]:
				out.append({"pocket": _at(B, p, d), "share": x, "why": "ripple"})
			for d in [-2, 2]:
				out.append({"pocket": _at(B, p, d), "share": x / 2.0, "why": "ripple"})
		"prism":
			for red in [true, false]:
				var q := _nearest(B, p, red)
				if q != p:
					out.append({"pocket": q, "share": x, "why": "red light" if red else "black light"})
		"chain":
			if main_scored:
				var s: float = x
				for d in range(1, Content.CHAIN_MAX + 1):
					var q := _at(B, p, d)
					out.append({"pocket": q, "share": s, "why": "chain"})
					if not scores.call(q):
						break
					s /= 2.0
		"popcorn":
			var pops := 0
			var due: int = 1 if main_scored else 0
			while due > 0 and pops < Content.POPCORN_MAX:
				due -= 1
				pops += 1
				var q: int = draw.call()
				out.append({"pocket": q, "share": x, "why": "pop"})
				if scores.call(q):
					due += 1
		"firework":
			var doz: int = B.dozen_of(p) if p > 0 else int(rnd.call(B.dozens))
			var per: int = B.numbers / B.dozens
			var pool := []
			for n in range(doz * per + 1, doz * per + per + 1):
				if n != p:
					pool.append(n)
			for i in range(mini(Content.FIREWORK_COUNT, pool.size())):
				var j: int = int(rnd.call(pool.size()))
				out.append({"pocket": pool[j], "share": x, "why": "spark"})
				pool.remove_at(j)
		"bomb":
			for d in [-1, 1]:
				out.append({"pocket": _at(B, p, d), "share": x, "why": "blast"})
		"splitter":
			if B.is_zero(p):   # the zero cracks it in two: two fresh throws
				for i in range(2):
					out.append({"pocket": draw.call(), "share": x, "why": "split"})
		"relay":
			if main_scored:   # a hit sends it round again, once
				out.append({"pocket": draw.call(), "share": x, "why": "relay"})
		"ghost":
			if not main_scored and not once.get("ghost" + slot, false):
				once["ghost" + slot] = true
				out.append({"pocket": draw.call(), "share": x, "why": "ghost"})
	match ball.get("eng", ""):
		"oiled":
			if not main_scored and not once.get("oiled" + slot, false):
				once["oiled" + slot] = true
				out.append({"pocket": _at(B, p, 1 if rnd.call(2) == 0 else -1), "share": 1.0, "why": "oiled"})
		"seam":
			if not once.get("seam" + slot, false):
				once["seam" + slot] = true
				out.append({"pocket": draw.call(), "share": Content.SEAM_SHARE, "why": "seam"})
	return out


## A copy of the felt with no ball: what any one pocket scores on its own.
static func _plain(felt):
	var f = felt.copy()
	f.ball = {}
	return f


## Score a thrown ball's extra pockets into `res` (a resolved spin of `before`'s landing pocket).
## Splitting balls (Twin, Triplets, Scatter) scale the landing pocket to their share first.
## The Juggler halves every extra pocket's share.
static func apply(res: Dictionary, before, ball: Dictionary, draw: Callable, rnd: Callable, once: Dictionary) -> void:
	res.lit = [{"pocket": res.pocket, "share": 1.0, "take": res.take, "why": "landed"}]
	var k: String = ball.get("kind", "ivory")
	if is_plain(ball) or (k == "ivory" and not ball.get("eng", "") in ["oiled", "seam"]):
		return
	var B = before.board
	var sp: Dictionary = spec(k)
	var name: String = sp.name
	var main_share: float = sp.get("share", 1.0)
	if main_share < 1.0:
		res.log.rules.append("%s: the landing pocket scores %d%%" % [name, int(round(main_share * 100))])
	var plain = _plain(before)
	var cache := {}
	var resolve_q := func(q: int) -> Dictionary:
		if not cache.has(q):
			cache[q] = Resolver.resolve_spin(plain, q)
		return cache[q]
	var scores := func(q: int) -> bool: return resolve_q.call(q).take > 0.0
	var xs := extras(ball, res.pocket, B, draw, rnd, scores, res.take > 0.0, once)
	var juggle: bool = before.boss_is("juggle")
	# Every ball's base Take first, then the multipliers once over the lot (Resolver.pool_balls).
	var parts := [{"res": res, "share": main_share}]
	for e in xs:
		var share: float = e.share * (Content.JUGGLE_SHARE if juggle else 1.0)
		var who: String = name if e.why not in ["oiled", "seam"] else Content.ENGRAVINGS[ball.eng].name
		var rq: Dictionary = resolve_q.call(e.pocket)
		parts.append({"res": rq, "share": share, "label": "%s: %s" % [who, B.label(e.pocket)], "pocket": e.pocket, "why": e.why})
	var post: Array = res.events.filter(func(ev): return ev.get("post", false))
	var pooled := Resolver.pool_balls(parts, false)
	res.lit[0].share = main_share
	for i in range(1, parts.size()):
		var pt: Dictionary = parts[i]
		var add: float = pt.res.gross * pt.share
		res.lit.append({"pocket": pt.pocket, "share": pt.share, "take": add, "why": pt.why})
		res.log.rules.append("%s scores at %s" % [pt.label, _share_text(pt.share)])
	res.events = pooled.events + post
	res.gross = pooled.base * pooled.m
	res.take = Resolver.replay(res)
	res.lit[0].take = res.take


static func _share_text(s: float) -> String:
	if is_equal_approx(s, 1.0):
		return "full"
	if is_equal_approx(s, 0.5):
		return "half"
	if is_equal_approx(s, 0.25):
		return "a quarter"
	if is_equal_approx(s, 1.0 / 3.0):
		return "a third"
	if is_equal_approx(s, 0.125):
		return "an eighth"
	return "%d%%" % int(round(s * 100))


# --- Odds ----------------------------------------------------------------------------------

## The expected Take of one throw of `felt.ball` on `felt` (payout effects, engravings and
## extra pockets included; random extra pockets averaged; once-a-table effects counted as if
## still to come).
## `plain_spins` / `ball_spins`: optional pocket -> {take} tables already worked out for the felt
## without and with its ball (Preview.spins), so the odds don't resolve the wheel again.
static func expected_take(felt, plain_spins: Dictionary = {}, ball_spins: Dictionary = {}) -> float:
	var ball: Dictionary = felt.ball
	if ball.is_empty() or is_plain(ball):
		return Resolver.expected_value(felt).take
	var vals := pocket_values(felt, plain_spins, ball_spins)
	var total := 0.0
	for p in felt.board.pockets:
		total += vals[p] * felt.pocket_chance(p)
	return total


## What one throw is worth by landing pocket: pocket -> Take, the landing pocket's own Take
## (at the ball's share) plus its extra pockets (random ones averaged). `expected_take` is these
## weighted by each pocket's chance, and the pay-off chance (Odds) reads the same numbers, so the
## two never disagree. `ball` stands in for `felt.ball` (a later throw at this table: valued
## from `ball_spins`, normally the plain felt's, so it costs no wheel resolves).
static func pocket_values(felt, plain_spins: Dictionary = {}, ball_spins: Dictionary = {}, ball_in: Dictionary = {}) -> Dictionary:
	var ball: Dictionary = ball_in if not ball_in.is_empty() else felt.ball
	var B = felt.board
	if ball.is_empty() or is_plain(ball):
		var out := {}
		for p in B.pockets:
			out[p] = ball_spins[p].take if ball_spins.has(p) else (plain_spins[p].take if plain_spins.has(p) else Resolver.resolve_spin(felt, p).take)
		return out
	var plain = _plain(felt)
	var T := {}
	var avg := 0.0
	var hit := 0.0
	for p in B.pockets:
		T[p] = plain_spins[p].gross if plain_spins.has(p) else Resolver.resolve_spin(plain, p).gross   # extra balls add their base (multipliers pool)
		avg += T[p] * felt.pocket_chance(p)
		if T[p] > 0.0:
			hit += felt.pocket_chance(p)
	var k: String = ball.get("kind", "ivory")
	var sp: Dictionary = spec(k)
	var x: float = sp.get("extra", 0.0) * (Content.JUGGLE_SHARE if felt.boss_is("juggle") else 1.0)
	var j: float = Content.JUGGLE_SHARE if felt.boss_is("juggle") else 1.0
	var vals := {}
	for p in B.pockets:
		var m: float = (ball_spins[p].take if ball_spins.has(p) else Resolver.resolve_spin(felt, p).take) * sp.get("share", 1.0)
		var v: float = m
		match k:
			"bouncing":
				v += x * (T[_at(B, p, 1)] + T[_at(B, p, -1)]) / 2.0
			"comet":
				v += x * (T[_at(B, p, 1)] + T[_at(B, p, 2)])
			"twin_balls":
				v += x * avg
			"triplets":
				v += x * avg * 2.0
			"scatter":
				v += x * avg * 4.0
			"cue":
				v += x * T[_at(B, p, B.order.size() / 2)]
			"mirror_ball":
				if p > 0:
					v += x * T[B.numbers + 1 - p]
			"rubber":
				v += x * (T[_at(B, p, 3)] + T[_at(B, p, 6)] + T[_at(B, p, -3)] + T[_at(B, p, -6)]) / 2.0
			"ripple":
				v += x * (T[_at(B, p, 1)] + T[_at(B, p, -1)]) + x / 2.0 * (T[_at(B, p, 2)] + T[_at(B, p, -2)])
			"prism":
				for red in [true, false]:
					var q := _nearest(B, p, red)
					if q != p:
						v += x * T[q]
			"chain":
				if m > 0.0:
					var s: float = x
					for d in range(1, Content.CHAIN_MAX + 1):
						var q := _at(B, p, d)
						v += s * T[q]
						if T[q] <= 0.0:
							break
						s /= 2.0
			"popcorn":
				if m > 0.0:
					v += x * avg * (1.0 + hit + hit * hit)
			"firework":
				var doz: int = B.dozen_of(p)
				var per: int = B.numbers / B.dozens
				var sum := 0.0
				var cnt := 0
				for dz in ([doz] if p > 0 else range(B.dozens)):
					for n in range(dz * per + 1, dz * per + per + 1):
						if n != p:
							sum += T[n]
							cnt += 1
				if cnt > 0:
					v += x * Content.FIREWORK_COUNT * sum / cnt
			"bomb":
				v += x * (T[_at(B, p, 1)] + T[_at(B, p, -1)])
			"splitter":
				if B.is_zero(p):
					v += x * avg * 2.0
			"relay":
				if m > 0.0:
					v += x * avg
			"ghost":
				if m <= 0.0:
					v += x * avg
		match ball.get("eng", ""):
			"oiled":
				if m <= 0.0:
					v += j * (T[_at(B, p, 1)] + T[_at(B, p, -1)]) / 2.0
			"seam":
				v += j * Content.SEAM_SHARE * avg
		vals[p] = v
	return vals
