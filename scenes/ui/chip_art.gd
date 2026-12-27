extends RefCounted
## Item chips (the special chips that live on the felt), painted at twice the canvas resolution
## like the HD icons, so each one reads as its own thing:
##   - a shaded body in the item's colour with a bevelled rim, lit from the top left;
##   - a rim pattern that says what kind of chip it is (studs for numbers, stripes for outside
##     bets, a split rim for even money, chevrons for inside bets, reeding for cash, star inserts
##     for multipliers, growing ticks for growers, links for neighbours and the wheel), in the
##     colours of the item's own picture;
##   - the item's picture in a recessed dish;
##   - rarity: a silver ring round the dish (rare), a gold outer rim (legendary), a gold rim the
##     felt colour-cycles live (mythic).
##   - growth: a chip's level shows on its rim, baked into the texture (so a late, levelled felt
##     costs nothing extra to draw): a pip on the rim per level from level 2 (the ring is full at
##     8), and from level 6 an engraved edge, gold from level 10.
## Each kind, size and level step is painted once and cached; Art.chip draws the texture plus the live bits.

const P := preload("res://scenes/ui/palette.gd")
const HdIcons := preload("res://scenes/ui/hd_icons.gd")
const Content := preload("res://core/content.gd")

const PX := 2   ## image pixels per canvas pixel

static var _cache := {}
static var _small := {}


## Which rim pattern a chip wears, from its tags (first match wins).
static func pattern_of(kind: String) -> String:
	var tags: Array = Content.tags_of(kind)
	for t in ["cash", "multiplier", "grow", "even", "inside", "outside", "box", "neighbours", "wheel", "spins", "zero"]:
		if t in tags:
			return {"box": "outside", "wheel": "neighbours"}.get(t, t)
	return "numbers"


## The cached chip texture for `kind` at radius `rad` (canvas pixels, to the half pixel).
static func texture(kind: String, rad: float, body: Color, rows: Array, cols: Dictionary, hd: Texture2D, level: int = 1) -> Texture2D:
	var lv: int = growth_step(level)
	var key := "%s|%d|%s|%d" % [kind, int(round(rad * 2.0)), body.to_html(false), lv]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(paint(kind, round(rad * 2.0) / 2.0, body, rows, cols, hd, lv))
	return _cache[key]


const PIPS_MAX := 8       ## the pip ring is full at this level
const ENGRAVE_AT := 6     ## the engraved edge from this level...
const GOLD_AT := 10       ## ...in gold from this one


## The level steps that look different (1..GOLD_AT): every level past GOLD_AT looks the same, so
## the cache holds at most GOLD_AT textures per kind and size.
static func growth_step(level: int) -> int:
	return clampi(level, 1, GOLD_AT)


## The texture's side in canvas pixels for a chip of radius `rad`.
static func side(rad: float) -> int:
	return int(ceil(round(rad * 2.0) / 2.0 * 2.0)) + 2


static func _ramp(c: Color) -> Array:
	if c.get_luminance() < 0.18:
		return [c.darkened(0.3), c, c.lightened(0.16), c.lightened(0.32), c.lightened(0.5)]
	return [c.darkened(0.5), c.darkened(0.25), c, c.lightened(0.25), c.lightened(0.55)]


static func _tone(ramp: Array, light: float, x: int, y: int) -> Color:
	var t: float = clampf((light + 1.0) * 2.0, 0.0, 3.999)
	var i := int(t)
	if t - i > 0.7 and (x + y) % 2 == 0:
		i = mini(i + 1, 4)
	return ramp[i]


## The two main colours of an item's picture (most used first), skipping ink and anything too
## close to the chip's body, so the rim's inserts stand out from it.
static func accents(rows: Array, cols: Dictionary, body: Color) -> Array:
	var count := {}
	for r in rows:
		for ch in str(r):
			if ch != "." and ch != "k":
				count[ch] = count.get(ch, 0) + 1
	var keys: Array = count.keys()
	keys.sort_custom(func(a, b): return count[a] > count[b])
	var out: Array = []
	for ch in keys:
		var c := Color(cols.get(ch, "#f4ead5"))
		if _dist(c, body) < 0.22:
			continue
		var dup := false
		for o in out:
			if _dist(c, o) < 0.18:
				dup = true
		if not dup:
			out.append(c)
		if out.size() == 2:
			break
	# The first insert must stand out from the body: too close, and cream or ink takes its place.
	var pop := Color("#f4ead5") if body.get_luminance() < 0.55 else Color("#2a1d14")
	if out.is_empty():
		out.append(pop)
	elif _dist(out[0], body) < 0.4:
		out.insert(0, pop)
		out.resize(mini(out.size(), 2))
	if out.size() == 1:
		out.append(Color("#f4ead5") if out[0].get_luminance() < 0.5 else body.darkened(0.55))
	return out


static func _dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


static func paint(kind: String, rad: float, body: Color, rows: Array, cols: Dictionary, hd: Texture2D, level: int = 1) -> Image:
	var side_px: int = side(rad) * PX
	var img := Image.create(side_px, side_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var R: float = rad * PX
	var cc := Vector2(side_px, side_px) / 2.0
	var rimw: float = maxf(3.0, round(R * 0.26))
	var ri: float = R - rimw - 1.0            # the dish
	var rmid: float = R - rimw / 2.0
	var rar: String = Content.rarity_of(kind)
	var pat: String = pattern_of(kind)
	var acc: Array = accents(rows, cols, body)
	var bramp := _ramp(body)
	var a1 := _ramp(acc[0])
	var a2 := _ramp(acc[1])
	var gold := _ramp(Color("#e8b33e"))
	var silver := _ramp(Color("#c9d6e3"))
	var dish := _ramp(body.darkened(0.62) if body.get_luminance() > 0.12 else Color("#0e0b09"))
	var ink := Color("#1a1410")
	for y in range(side_px):
		for x in range(side_px):
			var v := Vector2(x + 0.5, y + 0.5) - cc
			var d: float = v.length()
			if d > R:
				continue
			var lt: float = clampf(-(v.x + v.y) / R * 0.75 + 0.1, -1.0, 1.0)
			var c: Color
			if d > R - 1.0:
				c = ink.lerp(bramp[0], 0.3)                         # the edge line
			elif d > R - rimw:
				var t: float = (d - (R - rimw)) / rimw              # 0 inner .. 1 outer
				c = _tone(bramp, lt * 1.05 + (0.25 - absf(t - 0.45)) * 0.6, x, y)
				var ins: int = _insert(pat, v, d, R, rimw, rmid, t)
				if ins == 1:
					c = _tone(a1, lt * 0.9 + 0.1, x, y)
				elif ins == 2:
					c = _tone(a2, lt * 0.9 + 0.1, x, y)
				elif ins == 3:
					c = bramp[0]
				if (rar == "legendary" or rar == "mythic") and d > R - 2.6:
					c = _tone(gold, lt * 1.2 + 0.1, x, y)              # the gold outer rim
			elif d > ri:
				c = bramp[0].darkened(0.35)                          # the groove round the dish
				if rar == "rare" or rar == "legendary" or rar == "mythic":
					c = _tone(silver if rar == "rare" else gold, lt * 1.1, x, y)
			else:
				c = _tone(dish, -lt * 0.6 - 0.2, x, y)               # the dish, lit from below right
			img.set_pixel(x, y, c)
	# The picture in the dish: the HD one when it fits, else a shaded 12x12.
	var face: Image = null
	var fs := 0
	if ri * 2.0 >= 21.0 and hd != null:
		face = hd.get_image()
		fs = 24
	elif rows.size() == 12:
		face = small_face(rows, cols)
		fs = 12
	if face != null:
		var o := Vector2i((cc - Vector2(fs, fs) / 2.0).round())
		img.blend_rect(face, Rect2i(0, 0, fs, fs), o)
	_grow(img, cc, R, rimw, rmid, level, rar)
	# A glint on the rim, top left.
	var g := Vector2i((cc + Vector2(-0.6, -0.6).normalized() * (R - rimw * 0.5)).floor())
	for p in [g, g + Vector2i(1, -1), g + Vector2i(-1, 1)]:
		if p.x >= 0 and p.y >= 0 and p.x < side_px and p.y < side_px:
			img.set_pixel(p.x, p.y, Color("#fff8d8") if p == g else img.get_pixel(p.x, p.y).lerp(Color("#fff8d8"), 0.5))
	return img


## Growth marks: a ring of pips on the rim (one per level from 2, full at PIPS_MAX) and, from
## ENGRAVE_AT, an engraved edge: fine notches all round the outer rim (gold from GOLD_AT).
static func _grow(img: Image, cc: Vector2, R: float, rimw: float, rmid: float, level: int, rar: String) -> void:
	if level < 2:
		return
	var n: int = mini(level, PIPS_MAX)
	var pip := Color("#fff4cc") if level < GOLD_AT else Color("#ffe27a")
	var core: int = 2 if R >= 14.0 else 1   # each pip: a bright core in a dark ring, so it reads on any rim
	for i in n:
		var a: float = -PI / 2.0 + TAU * i / PIPS_MAX
		var p := Vector2i((cc + Vector2(cos(a), sin(a)) * rmid).round()) - Vector2i(core / 2 + 1, core / 2 + 1)
		for yy in core + 2:
			for xx in core + 2:
				var q := p + Vector2i(xx, yy)
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
					var edge: bool = xx == 0 or yy == 0 or xx == core + 1 or yy == core + 1
					img.set_pixel(q.x, q.y, Color("#1a120c") if edge else pip)
	if level < ENGRAVE_AT:
		return
	# The engraving: alternate notches in the outermost two pixels of the rim.
	var light := Color("#ffd75a") if level >= GOLD_AT else Color("#e8e0d0")
	var dark := Color("#3a2a14") if level >= GOLD_AT else Color("#2a2620")
	var notches: int = int(TAU * R / 3.0)
	var w := img.get_width()
	for y in range(w):
		for x in range(w):
			var v := Vector2(x + 0.5, y + 0.5) - cc
			var d: float = v.length()
			if d > R - 1.0 or d < R - 3.0:
				continue
			var k: int = int(fposmod(atan2(v.y, v.x), TAU) / TAU * notches)
			var c: Color = img.get_pixel(x, y)
			img.set_pixel(x, y, c.lerp(light if k % 2 == 0 else dark, 0.8))


## Which insert (0 none, 1 first accent, 2 second, 3 a dark cut) the rim shows at this point.
static func _insert(pat: String, v: Vector2, d: float, R: float, rimw: float, rmid: float, t: float) -> int:
	var a: float = fposmod(atan2(v.y, v.x) + PI / 2.0, TAU)   # 0 at the top, clockwise
	var circ: float = TAU * rmid
	match pat:
		"numbers", "zero":   # round studs
			var k := 8 if R >= 14.0 else 6
			var f: float = fposmod(a * k / TAU, 1.0)
			var ds: float = (f - 0.5) * circ / k
			if Vector2(ds, d - rmid).length() < rimw * 0.42:
				return 1 if pat == "numbers" else 2
		"outside":   # long stripes, like a real casino chip's edge inserts
			var k := 4 if R < 16.0 else 6
			var f: float = fposmod(a * k / TAU, 1.0)
			if absf(f - 0.5) < 0.17 and t > 0.12 and t < 0.88:
				return 1
		"even":   # a split rim, one colour each side, cut at the seams
			if absf(a - PI / 2.0) < 0.09 or absf(a - PI * 1.5) < 0.09:
				return 3
			if t > 0.15 and t < 0.85:
				return 1 if a < PI else 2
		"inside":   # chevrons pointing round the rim
			var k := 6 if R < 16.0 else 8
			var f: float = fposmod(a * k / TAU, 1.0)
			var ds: float = (f - 0.5) * circ / k
			if absf(absf(t - 0.5) * rimw * 1.3 - ds) < 1.0:
				return 1
		"cash":   # reeding: fine ridges, like a coin's milled edge
			if t > 0.35 and int(floor(a * rmid / 1.5)) % 2 == 0:
				return 1
		"multiplier":   # star inserts (diamonds), alternating accents
			var k := 4 if R < 16.0 else 6
			var f: float = fposmod(a * k / TAU, 1.0)
			var ds: float = (f - 0.5) * circ / k
			var i := int(floor(a * k / TAU))
			if absf(ds) + absf(d - rmid) * 1.15 < rimw * 0.62:
				return 1 if i % 2 == 0 else 2
		"grow":   # ticks that get longer round the rim
			var k := 10 if R < 16.0 else 14
			var f: float = fposmod(a * k / TAU, 1.0)
			var i := int(floor(a * k / TAU))
			if absf(f - 0.5) * circ / k < 0.8 and t < 0.15 + 0.8 * (i + 1) / float(k):
				return 1
		"neighbours":   # links: alternating segments with dark joins
			var k := 8 if R < 16.0 else 10
			var f: float = fposmod(a * k / TAU, 1.0)
			if absf(f) * circ / k < 0.9:
				return 3
			if t > 0.12 and t < 0.88:
				return 1 if int(floor(a * k / TAU)) % 2 == 0 else 2
		"spins":   # three sweeps, fading round
			var f: float = fposmod(a * 3.0 / TAU, 1.0)
			if f < 0.42 and t > 0.2 and t < 0.8:
				return 1 if f < 0.28 else 2
	return 0


## A 12x12 picture for small chips: the item's sprite, each colour lit along its top left and
## shaded along its bottom right.
static func small_face(rows: Array, cols: Dictionary) -> Image:
	var key: String = str(rows.hash())
	if _small.has(key):
		return _small[key]
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(12):
		for x in range(12):
			var ch: String = rows[y][x]
			if ch == ".":
				continue
			var base := Color(cols.get(ch, "#ff00ff"))
			if ch == "k":
				img.set_pixel(x, y, base)
				continue
			var lt := 0.0
			if y == 0 or rows[y - 1][x] != ch or x == 0 or rows[y][x - 1] != ch:
				lt += 0.55
			if y == 11 or rows[y + 1][x] != ch or x == 11 or rows[y][x + 1] != ch:
				lt -= 0.55
			lt += -((x - 5.5) + (y - 5.5)) / 11.0 * 0.4
			img.set_pixel(x, y, _ramp(base)[clampi(int(round((lt + 1.0) * 2.0)), 0, 4)])
	_small[key] = img
	return img
