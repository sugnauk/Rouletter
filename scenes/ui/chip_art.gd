extends RefCounted
## Item chips (the special chips that live on the felt), painted pixel for pixel at the window's own
## scale (px()), so they are as sharp as the screen allows:
##   - a bevelled rim in the item's colour, lit from the top left, with a pattern that says what
##     kind of chip it is (studs for numbers, stripes for outside bets, a split rim for even money,
##     chevrons for inside bets, reeding for cash, diamonds for multipliers, growing ticks for
##     growers, links for neighbours and the wheel), in the colours of the item's own picture;
##   - the item's picture, as large as the dish takes, over an engraved dish that is dark behind a
##     bright picture and light behind a dark one;
##   - rarity: a silver ring round the dish (rare), a gold ring and outer rim (legendary), a gold
##     rim the felt colour-cycles live (mythic);
##   - growth: a chip's level shows on its rim, baked into the texture (so a late, levelled felt
##     costs nothing extra to draw): a pip on the rim per level from level 2 (the ring is full at
##     8), and from level 6 an engraved edge, gold from level 10.
## The rim and dish of every size and pattern are worked out once (_plate) and only coloured in per
## chip; each chip, size and level step is painted once and cached. Art.chip draws the texture plus
## the live bits.

const P := preload("res://scenes/ui/palette.gd")
const Content := preload("res://core/content.gd")

const PX_MIN := 2   ## image pixels per canvas pixel: 2 on a 720p window...
const PX_MAX := 4   ## ...3 at 1080p, 4 from 1440p up

const Pictures := preload("res://scenes/ui/chip_pictures.gd")

static var _cache := {}
static var _small := {}    ## pictures, by item and size: [image, shadow, texture]
static var _sheets := {}   ## the baked sheets, by size
static var _plates := {}


## Image pixels per canvas pixel for the window as it is now.
static func px() -> int:
	var loop = Engine.get_main_loop()
	if loop is SceneTree and loop.root != null:
		return clampi(roundi(loop.root.get_final_transform().get_scale().x), PX_MIN, PX_MAX)
	return PX_MIN


## Which rim pattern a chip wears, from its tags (first match wins).
static func pattern_of(kind: String) -> String:
	var tags: Array = Content.tags_of(kind)
	for t in ["cash", "multiplier", "grow", "even", "inside", "outside", "box", "neighbours", "wheel", "spins", "zero"]:
		if t in tags:
			return {"box": "outside", "wheel": "neighbours"}.get(t, t)
	return "numbers"


## The cached chip texture for `kind` at radius `rad` (canvas pixels, to the half pixel).
static func texture(kind: String, rad: float, body: Color, rows: Array, cols: Dictionary, level: int = 1) -> Texture2D:
	var lv: int = growth_step(level)
	var u: int = px()
	var key := "%s|%d|%s|%d|%d" % [kind, int(round(rad * 2.0)), body.to_html(false), lv, u]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(paint(kind, round(rad * 2.0) / 2.0, body, rows, cols, lv, u))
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


## Colour slots of a plate: five tones each of the body, two accents, gold, silver and the dish,
## then the flat ones.
enum {BODY = 0, ACC1 = 5, ACC2 = 10, GOLD = 15, SILVER = 20, DISH = 25, EDGE = 30, CUT = 31, GROOVE = 32, CLEAR = 255}


static func paint(kind: String, rad: float, body: Color, rows: Array, cols: Dictionary, level: int = 1, u: int = PX_MIN) -> Image:
	var n: int = side(rad) * u
	var R: float = rad * u
	var rimw: float = maxf(3.0, R * 0.21)
	var ring: float = maxf(1.5, u * 0.75)      # the line round the dish
	var ri: float = R - rimw - ring
	var rar: String = Content.rarity_of(kind)
	var plate: PackedByteArray = _plate(n, R, rimw, ri, u, pattern_of(kind), rar)
	body.s = minf(1.0, body.s * 1.12)
	var acc: Array = accents(rows, cols, body)
	var lut: Array = _ramp(body) + _ramp(acc[0]) + _ramp(acc[1]) + _ramp(Color("#e8b33e")) + _ramp(Color("#c9d6e3")) + _dish(body)
	lut.append_array([Color("#1a1410").lerp(lut[0], 0.3), lut[0].darkened(0.3), lut[0].darkened(0.45)])
	var bytes := PackedByteArray()
	bytes.resize(n * n * 4)
	var words := PackedInt32Array()
	for c in lut:
		words.append((c as Color).to_abgr32())
	for i in plate.size():
		if plate[i] != CLEAR:
			bytes.encode_u32(i * 4, words[plate[i]])
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, bytes)
	# The picture: baked to fill a circle, so the biggest that fits the dish (it may touch the ring).
	if Pictures.ORDER.has(kind):
		var pic: Array = picture(kind, int(2.0 * ri + ring))
		var w: int = pic[0].get_width()
		var at := Vector2i((Vector2(n - w, n - w) / 2.0).round())
		img.blend_rect(pic[1], Rect2i(0, 0, w, w), at + Vector2i.ONE * maxi(1, u / 2))
		img.blend_rect(pic[0], Rect2i(0, 0, w, w), at)
	_grow(img, Vector2(n, n) / 2.0, R, rimw, R - rimw / 2.0, level, u)
	# A glint on the rim, top left.
	var g := Vector2i((Vector2(n, n) / 2.0 + Vector2(-0.7071, -0.7071) * (R - rimw * 0.5)).floor())
	for i in range(-u + 1, u):
		var q := g + Vector2i(i, -i)
		img.set_pixelv(q, img.get_pixelv(q).lerp(Color("#fff8d8"), 1.0 - 0.8 * absf(i) / u))
	return img


## The dish's five tones: deep, so the picture stands out.
static func _dish(body: Color) -> Array:
	var deep := Color.from_hsv(body.h, minf(1.0, body.s * 1.15), clampf(body.v * 0.36, 0.13, 0.34))
	return [deep.darkened(0.55), deep.darkened(0.28), deep, deep.lightened(0.1), deep.lightened(0.22)]


## A blank chip of this size, pattern and rarity: which colour slot each pixel takes.
static func _plate(n: int, R: float, rimw: float, ri: float, u: int, pat: String, rar: String) -> PackedByteArray:
	var key := "%d|%.1f|%d|%s|%s" % [n, R, u, pat, rar]
	if _plates.has(key):
		return _plates[key]
	var out := PackedByteArray()
	out.resize(n * n)
	out.fill(CLEAR)
	var ins := PackedByteArray()
	ins.resize(n * n)
	var cc := Vector2(n, n) / 2.0
	var fine: bool = rar == "legendary" or rar == "mythic"
	var edge: float = maxf(1.0, u * 0.5)
	for y in n:
		for x in n:
			var v := Vector2(x + 0.5, y + 0.5) - cc
			var d: float = v.length()
			if d > R:
				continue
			var i: int = y * n + x
			var lt: float = clampf(-(v.x + v.y) / R * 0.75 + 0.1, -1.0, 1.0)
			if d > R - edge:
				out[i] = EDGE
			elif d > R - rimw:
				var t: float = (d - (R - rimw)) / rimw                # 0 inner .. 1 outer
				var bevel: float = 0.55 if t > 0.72 else (-0.75 if t < 0.16 else 0.0)   # raised outside, falling to the dish
				var l: float = lt * (0.75 + bevel) + 0.12
				if fine and d > R - edge - (u * 1.1 if R >= 9.0 * u else u * 0.6):
					out[i] = GOLD + _step(lt * 1.25 + 0.1, x, y)      # the gold outer rim
					continue
				var k: int = _insert(pat, v, d, R / u, rimw, R - rimw / 2.0, t, u / 2.0)
				ins[i] = k
				out[i] = CUT if k == 3 else [BODY, ACC1, ACC2][k] + _step(l, x, y)
			elif d > ri:
				if rar == "rare" or fine:
					out[i] = (SILVER if rar == "rare" else GOLD) + _step(-lt * 1.1 if d < ri + (R - rimw - ri) * 0.5 and u > 2 else lt * 1.2, x, y)
				else:
					out[i] = GROOVE
			else:                                                       # the dish: sunk, lit low right, finely engraved
				var l: float = -lt * 0.55 - 0.05
				if d > ri * 0.86 and lt > 0.0:
					l -= 0.8 * lt                                      # the rim's shadow
				if int(floor(fposmod(atan2(v.y, v.x), TAU) / TAU * 32.0)) % 2 == 0:
					l += 0.22
				out[i] = DISH + _step(l, x, y)
	# A dark line round each insert, so the pattern stays crisp on any body.
	for y in range(1, n - 1):
		for x in range(1, n - 1):
			var i: int = y * n + x
			if ins[i] == 0 and out[i] < 5 and (ins[i - 1] in [1, 2] or ins[i + 1] in [1, 2] or ins[i - n] in [1, 2] or ins[i + n] in [1, 2]):
				out[i] = BODY
	_plates[key] = out
	return out


## Which of a ramp's five tones this light gives, with a dithered edge between two.
static func _step(light: float, x: int, y: int) -> int:
	var t: float = clampf((light + 1.0) * 2.0, 0.0, 3.999)
	var i := int(t)
	return mini(i + 1, 4) if t - i > 0.7 and (x + y) % 2 == 0 else i


## Growth marks: a ring of pips on the rim (one per level from 2, full at PIPS_MAX) and, from
## ENGRAVE_AT, an engraved edge: fine notches all round the outer rim (gold from GOLD_AT).
static func _grow(img: Image, cc: Vector2, R: float, rimw: float, rmid: float, level: int, u: int) -> void:
	if level < 2:
		return
	var n: int = mini(level, PIPS_MAX)
	var pip := Color("#fff4cc") if level < GOLD_AT else Color("#ffe27a")
	var core: int = maxi(1, u if R >= 7.0 * u else u / 2)   # each pip: a bright core in a dark ring, so it reads on any rim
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
	var notches: int = int(TAU * R / (1.5 * u))
	var w := img.get_width()
	for y in range(w):
		for x in range(w):
			var v := Vector2(x + 0.5, y + 0.5) - cc
			var d: float = v.length()
			if d > R - 0.5 * u or d < R - 1.5 * u:
				continue
			var k: int = int(fposmod(atan2(v.y, v.x), TAU) / TAU * notches)
			var c: Color = img.get_pixel(x, y)
			img.set_pixel(x, y, c.lerp(light if k % 2 == 0 else dark, 0.8))


## Which insert (0 none, 1 first accent, 2 second, 3 a dark cut) the rim shows at this point.
static func _insert(pat: String, v: Vector2, d: float, rad: float, rimw: float, rmid: float, t: float, h: float) -> int:
	var a: float = fposmod(atan2(v.y, v.x) + PI / 2.0, TAU)   # 0 at the top, clockwise
	var circ: float = TAU * rmid
	match pat:
		"numbers", "zero":   # round studs
			var k := 8 if rad >= 7.0 else 6
			var f: float = fposmod(a * k / TAU, 1.0)
			var ds: float = (f - 0.5) * circ / k
			if Vector2(ds, d - rmid).length() < rimw * 0.42:
				return 1 if pat == "numbers" else 2
		"outside":   # long stripes, like a real casino chip's edge inserts
			var k := 4 if rad < 8.0 else 6
			var f: float = fposmod(a * k / TAU, 1.0)
			if absf(f - 0.5) < 0.17 and t > 0.12 and t < 0.88:
				return 1
		"even":   # a split rim, one colour each side, cut at the seams
			if absf(a - PI / 2.0) < 0.09 or absf(a - PI * 1.5) < 0.09:
				return 3
			if t > 0.15 and t < 0.85:
				return 1 if a < PI else 2
		"inside":   # chevrons pointing round the rim
			var k := 6 if rad < 8.0 else 8
			var f: float = fposmod(a * k / TAU, 1.0)
			var ds: float = (f - 0.5) * circ / k
			if absf(absf(t - 0.5) * rimw * 1.3 - ds) < 1.1 * h:
				return 1
		"cash":   # reeding: fine ridges, like a coin's milled edge
			if t > 0.35 and int(floor(a * rmid / (1.5 * h))) % 2 == 0:
				return 1
		"multiplier":   # star inserts (diamonds), alternating accents
			var k := 4 if rad < 8.0 else 6
			var f: float = fposmod(a * k / TAU, 1.0)
			var ds: float = (f - 0.5) * circ / k
			var i := int(floor(a * k / TAU))
			if absf(ds) + absf(d - rmid) * 1.15 < rimw * 0.62:
				return 1 if i % 2 == 0 else 2
		"grow":   # ticks that get longer round the rim
			var k := 10 if rad < 8.0 else 14
			var f: float = fposmod(a * k / TAU, 1.0)
			var i := int(floor(a * k / TAU))
			if absf(f - 0.5) * circ / k < 0.9 * h and t < 0.15 + 0.8 * (i + 1) / float(k):
				return 1
		"neighbours":   # links: alternating segments with dark joins
			var k := 8 if rad < 8.0 else 10
			var f: float = fposmod(a * k / TAU, 1.0)
			if absf(f) * circ / k < 0.9 * h:
				return 3
			if t > 0.12 and t < 0.88:
				return 1 if int(floor(a * k / TAU)) % 2 == 0 else 2
		"spins":   # three sweeps, fading round
			var f: float = fposmod(a * 3.0 / TAU, 1.0)
			if f < 0.42 and t > 0.2 and t < 0.8:
				return 1 if f < 0.28 else 2
	return 0


## An item's picture no more than `side` pixels wide (exactly that where it was baked), as
## [image, shadow, texture]. Drawn by tools/chip_pictures.py at each size, so it is never stretched
## except past the biggest one, and then by whole pixels.
static func picture(kind: String, side_px: int) -> Array:
	var by: int = ceili(side_px / float(Pictures.SIZES[-1]))
	var size: int = Pictures.SIZES[0]
	for s in Pictures.SIZES:
		if s * by <= side_px:
			size = s
	var key := "%s|%d|%d" % [kind, size, by]
	if _small.has(key):
		return _small[key]
	if not _sheets.has(size):
		_sheets[size] = load("res://assets/chips/%d.png" % size)
	var i: int = Pictures.ORDER.find(kind)
	var img: Image = (_sheets[size] as Image).get_region(Rect2i(i % 16 * size, i / 16 * size, size, size))
	if by > 1:
		img.resize(size * by, size * by, Image.INTERPOLATE_NEAREST)
	var data: PackedByteArray = img.get_data()
	var shade: int = Color(0.03, 0.01, 0.05, 0.5).to_abgr32()
	for p in range(0, data.size(), 4):
		if data[p + 3] > 0:
			data.encode_u32(p, shade)
	_small[key] = [img, Image.create_from_data(size * by, size * by, false, Image.FORMAT_RGBA8, data), ImageTexture.create_from_image(img)]
	return _small[key]
