extends RefCounted
## Detailed 24x24 pixel-art icons for the few ids that show big (the 46 px tokens of the Cage's
## reroll and stack buttons, the "balls to spare" bonus, the perks): painted pixel by pixel in
## hand-picked tones lit from the top left, with a dark outline, like the wheel. Art.icon draws one
## of these at half scale where a 12x12 sprite would be drawn at 2x: the same size, twice the detail.

const P := preload("res://scenes/ui/palette.gd")

const IDS := ["cash", "reroll", "stack", "respin", "momentum"]
const N := 24
const C := 12.0

static var _cache := {}


static func has(id: String) -> bool:
	return id in IDS


static func texture(id: String) -> Texture2D:
	if not _cache.has(id):
		var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		match id:
			"cash":
				_coin(img)
			"reroll":
				_reroll(img)
			"stack":
				_stack(img)
			"respin":
				_respin(img)
			"momentum":
				_momentum(img)
		_outline(img, Color("#1a1410"))
		_cache[id] = ImageTexture.create_from_image(img)
	return _cache[id]


# --- Helpers ---------------------------------------------------------------------------------

static func _ramp(c: Color) -> Array:
	return [c.darkened(0.5), c.darkened(0.25), c, c.lightened(0.25), c.lightened(0.55)]


## A tone from the ramp by light (-1 shade .. 1 lit), dithered between bands.
static func _tone(ramp: Array, light: float, x: int, y: int) -> Color:
	var t: float = clampf((light + 1.0) * 2.0, 0.0, 3.999)
	var i := int(t)
	if t - i > 0.7 and (x + y) % 2 == 0:
		i = mini(i + 1, 4)
	return ramp[i]


## Light from the top left at a point on a disc of radius r round (cx, cy).
static func _disc_light(x: float, y: float, cx: float, cy: float, r: float) -> float:
	var dx: float = (x - cx) / r
	var dy: float = (y - cy) / r
	return clampf(-(dx + dy) * 0.9 + 0.15, -1.0, 1.0)


## A one-pixel dark outline round everything painted.
static func _outline(img: Image, ink: Color) -> void:
	var src := img.duplicate()
	for y in range(N):
		for x in range(N):
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N and src.get_pixel(q.x, q.y).a > 0.5:
					img.set_pixel(x, y, ink)
					break


static func _put(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < N and y < N:
		img.set_pixel(x, y, c)


# --- The icons -----------------------------------------------------------------------------

## A thick gold coin: a bevelled rim, a stamped $, a glint.
static func _coin(img: Image) -> void:
	var gold := _ramp(Color("#e8b33e"))
	var deep := _ramp(Color("#b07a1c"))
	for y in range(N):
		for x in range(N):
			var fx: float = x + 0.5
			var fy: float = y + 0.5
			var d: float = Vector2(fx - C, fy - C).length()
			if d > 10.5:
				continue
			var lt: float = _disc_light(fx, fy, C, C, 10.5)
			var c: Color
			if d > 8.5:
				c = _tone(gold, lt * 1.1, x, y)            # the rim, lit top left
			elif d > 7.5:
				c = _tone(deep, -lt * 0.8, x, y)          # the rim's inner bevel (reversed light)
			else:
				c = _tone(gold, lt * 0.6 - 0.1, x, y)      # the face
			img.set_pixel(x, y, c)
	# The stamped $: cut into the face (dark), with a lit lip below right (embossed).
	var glyph := ["..X..", ".XXXX", "X.X..", ".XXX.", "..X.X", "XXXX.", "..X.."]
	var ox := 10
	var oy := 8
	for gy in range(glyph.size()):
		for gx in range(5):
			if glyph[gy][gx] == "X":
				_put(img, ox + gx + 1, oy + gy + 1, gold[4])
	for gy in range(glyph.size()):
		for gx in range(5):
			if glyph[gy][gx] == "X":
				_put(img, ox + gx, oy + gy, deep[0])
	# A glint on the rim.
	for p in [Vector2i(6, 5), Vector2i(7, 4), Vector2i(5, 6)]:
		_put(img, p.x, p.y, Color("#fff8d8"))


## A chunky circular arrow, cream and lit, with a bold arrowhead.
static func _reroll(img: Image) -> void:
	var cream := _ramp(Color("#e9dcc0"))
	for y in range(N):
		for x in range(N):
			var fx: float = x + 0.5
			var fy: float = y + 0.5
			var v := Vector2(fx - C, fy - C)
			var d: float = v.length()
			var a: float = fposmod(atan2(v.y, v.x), TAU)
			if d < 5.5 or d > 9.5:
				continue
			if a > deg_to_rad(280) and a < deg_to_rad(350):
				continue   # the gap the arrowhead sits in
			var band: float = (d - 5.5) / 4.0              # 0 inner edge .. 1 outer edge
			var lt: float = _disc_light(fx, fy, C, C, 9.5) * 0.7 + (0.35 - absf(band - 0.4)) * 0.8
			img.set_pixel(x, y, _tone(cream, lt, x, y))
	# The arrowhead: a solid triangle at the arc's end, pointing on round the circle (clockwise).
	var a0: float = deg_to_rad(278)
	var base_in := Vector2(cos(a0), sin(a0)) * 2.5 + Vector2(C, C)
	var base_out := Vector2(cos(a0), sin(a0)) * 12.5 + Vector2(C, C)
	var tip := Vector2(cos(deg_to_rad(335)), sin(deg_to_rad(335))) * 8.0 + Vector2(C, C)
	for y in range(N):
		for x in range(N):
			var pt := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.point_is_inside_triangle(pt, base_in, base_out, tip):
				var lt: float = 0.6 if pt.distance_to(base_in) < pt.distance_to(base_out) else 0.0
				img.set_pixel(x, y, _tone(cream, lt, x, y))


## A short stack of betting chips seen from a little above: red discs with white edge stripes
## and an inlaid ring on the top chip.
static func _stack(img: Image) -> void:
	var red := _ramp(Color("#c0392b"))
	var white := _ramp(Color("#f4ead5"))
	var rx := 9.5
	var ry := 3.2
	for k in range(4):   # bottom chip first; each one sits 3 px above the last
		var cy: float = 18.0 - k * 3.0
		var top: bool = k == 3
		for y in range(N):
			for x in range(N):
				var fx: float = x + 0.5
				var fy: float = y + 0.5
				var ex: float = (fx - C) / rx
				if absf(ex) > 1.0:
					continue
				var h: float = ry * sqrt(1.0 - ex * ex)
				var in_top: bool = absf(fy - cy) <= h
				var in_side: bool = fy > cy and fy <= cy + h + 2.0
				if not (in_top or in_side):
					continue
				var c: Color
				if in_top:
					c = _tone(red, -ex * 0.5 + 0.35, x, y)
					if top:
						var r2: float = ex * ex + pow((fy - cy) / ry, 2)
						if r2 > 0.35 and r2 < 0.6:
							c = white[3]                                 # the inlay ring
				else:
					c = _tone(red, -ex * 0.7 - 0.2, x, y)               # the edge, darker
					if int(floor((fx - C) / 2.5)) % 2 == 0:
						c = _tone(white, -ex * 0.7 - 0.1, x, y)          # its stripes
				img.set_pixel(x, y, c)


## Extra Spin: a white ball with a curved arc of motion round it.
static func _respin(img: Image) -> void:
	var ivory := _ramp(Color("#f1ead8"))
	var cyan := _ramp(Color("#5fd3d3"))
	var bc := Vector2(13.0, 13.0)
	for y in range(N):
		for x in range(N):
			var fx: float = x + 0.5
			var fy: float = y + 0.5
			var d: float = Vector2(fx, fy).distance_to(bc)
			if d <= 5.5:
				img.set_pixel(x, y, _tone(ivory, _disc_light(fx, fy, bc.x, bc.y, 5.5), x, y))
				continue
			var a: float = fposmod(atan2(fy - C, fx - C), TAU)
			if d >= 8.0 and Vector2(fx - C, fy - C).length() <= 10.5 and Vector2(fx - C, fy - C).length() >= 8.0 and a > deg_to_rad(150) and a < deg_to_rad(330):
				img.set_pixel(x, y, _tone(cyan, 0.3 - (a - deg_to_rad(150)) / PI, x, y))   # the arc, fading
	_put(img, 11, 10, Color.WHITE)
	_put(img, 10, 11, ivory[4])
	# A small arrowhead at the arc's leading end (upper right).
	for p in [Vector2i(19, 3), Vector2i(20, 4), Vector2i(21, 5), Vector2i(18, 4), Vector2i(19, 5), Vector2i(20, 6), Vector2i(17, 5), Vector2i(18, 6)]:
		_put(img, p.x, p.y, cyan[3])


## Head Start: a gold lightning bolt on a dark chip.
static func _momentum(img: Image) -> void:
	var dark := _ramp(Color("#3a2a4a"))
	var gold := _ramp(Color("#f2c14e"))
	for y in range(N):
		for x in range(N):
			var fx: float = x + 0.5
			var fy: float = y + 0.5
			var d: float = Vector2(fx - C, fy - C).length()
			if d <= 10.0:
				var c: Color = _tone(dark, _disc_light(fx, fy, C, C, 10.0) * 0.8, x, y)
				if d > 8.0 and int(atan2(fy - C, fx - C) * 8.0 / PI) % 2 == 0:
					c = dark[3]   # edge notches
				img.set_pixel(x, y, c)
	var bolt := ["....XXXX", "...XXXX.", "..XXXX..", ".XXXXXXX", "XXXXXXX.", "...XXX..", "..XXX...", ".XXX....", ".XX.....", "XX......"]
	for by in range(bolt.size()):
		for bx in range(8):
			if bolt[by][bx] == "X":
				var lit: bool = bx + by < 8
				_put(img, 8 + bx, 6 + by, gold[4] if lit else gold[2])
