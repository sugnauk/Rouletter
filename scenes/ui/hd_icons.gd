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


# --- Every other item: its 12x12 sprite brought up to the same standard ------------------------
# The flat 12x12 sprites (Art.SPRITES) are doubled with Scale2x (curves and diagonals smooth out
# rather than going blocky), their thick ink lines thinned back to one pixel (an inside line keeps
# a shadow under it, like an engraving), and every colour shaded on its own ramp: lit along its top
# and left edges, shadowed along its bottom and right, brighter towards the top left overall and
# dithered between tones. Metals and glass get a stronger ramp and a glint, like the coin.

const INK := "k"
const SHINY := "yYgdDlwWcC"   ## gold, steel, ivory, glass: the stronger ramp and a glint

static func sprite_texture(id: String, rows: Array, cols: Dictionary) -> Texture2D:
	var key := "s:" + id
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(paint_sprite(rows, cols))
	return _cache[key]


## The 24x24 picture of a 12x12 string sprite (rows of colour letters, '.' clear, 'k' ink).
static func paint_sprite(rows: Array, cols: Dictionary) -> Image:
	var g: PackedStringArray = _scale2x(rows)
	g = _thin_ink(g)
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color(cols.get(INK, "#1a1410"))
	var best := -9.0
	var glint := Vector2i(-1, -1)
	var shiny_n := 0
	for y in range(N):
		for x in range(N):
			var ch: String = g[y][x]
			if ch == ".":
				continue
			if ch == INK:
				if _ink_fill(g, x, y):   # a solid block of ink is a black fill, not a line: shade it
					img.set_pixel(x, y, _tone(_ramp_for(ink, false), _sprite_light(g, x, y), x, y))
				else:
					img.set_pixel(x, y, ink)
				continue
			if ch == "#":   # an engraving mark: shaded after
				continue
			var base := Color(cols.get(ch, "#ff00ff"))
			var lt: float = _sprite_light(g, x, y)
			var shiny: bool = ch in SHINY
			if shiny:
				shiny_n += 1
				lt *= 1.25
				if lt > best + 0.01 or (absf(lt - best) <= 0.01 and x + y < glint.x + glint.y):
					best = lt
					glint = Vector2i(x, y)
			img.set_pixel(x, y, _tone(_ramp_for(base, shiny), lt, x, y))
	_apply_engraving(img, g, cols)   # the shadows under inside lines
	if shiny_n >= 10 and glint.x >= 0:
		_put(img, glint.x, glint.y, Color("#fff8d8"))
		if glint.x + 1 < N and glint.y + 1 < N and img.get_pixel(glint.x + 1, glint.y + 1).a > 0.0 and g[glint.y + 1][glint.x + 1] != INK:
			_put(img, glint.x + 1, glint.y + 1, Color("#fff8d8").lerp(img.get_pixel(glint.x + 1, glint.y + 1), 0.5))
	_outline_soft(img, ink)
	return img


## Ink with ink all round it (a 3x3 block, after doubling): a filled black area, not an outline.
static func _ink_fill(g: PackedStringArray, x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if _at(g, x + dx, y + dy) != INK:
				return false
	return true


static func _ramp_for(c: Color, shiny: bool) -> Array:
	if c.get_luminance() < 0.18:   # near-black: lit well clear of the dark panels, so it reads as a shape
		return [c.lightened(0.12), c.lightened(0.22), c.lightened(0.32), c.lightened(0.45), c.lightened(0.6)]
	if shiny:
		return [c.darkened(0.55), c.darkened(0.28), c, c.lightened(0.35), c.lightened(0.7)]
	return [c.darkened(0.45), c.darkened(0.22), c, c.lightened(0.22), c.lightened(0.45)]


## How lit a pixel of a sprite is (-1 .. 1): its colour region's top and left edges catch the
## light, its bottom and right edges fall into shadow, and the whole picture brightens to the top left.
static func _sprite_light(g: PackedStringArray, x: int, y: int) -> float:
	var ch: String = g[y][x]
	var up := _run(g, x, y, 0, -1, ch)
	var lf := _run(g, x, y, -1, 0, ch)
	var dn := _run(g, x, y, 0, 1, ch)
	var rt := _run(g, x, y, 1, 0, ch)
	var lt: float = -((x - 11.5) + (y - 11.5)) / 23.0 * 0.55 + 0.05
	var lit: int = mini(up, lf)
	var dark: int = mini(dn, rt)
	if lit == 1:
		lt += 0.55
	elif lit == 2:
		lt += 0.22
	if dark == 1:
		lt -= 0.6
	elif dark == 2:
		lt -= 0.2
	return clampf(lt, -1.0, 1.0)


## How many steps from (x, y) in direction (dx, dy) stay the same letter (1 = at the edge), up to 3.
static func _run(g: PackedStringArray, x: int, y: int, dx: int, dy: int, ch: String) -> int:
	for k in range(1, 4):
		var qx := x + dx * k
		var qy := y + dy * k
		if qx < 0 or qy < 0 or qx >= N or qy >= N or g[qy][qx] != ch:
			return k
	return 4


## Scale2x (EPX): each pixel becomes four, taking a neighbour's letter where two neighbours agree,
## so outlines round their corners instead of stair-stepping in 2x2 blocks.
static func _scale2x(rows: Array) -> PackedStringArray:
	var n: int = rows.size()
	var out := []
	for y in range(n * 2):
		var line := []
		line.resize(n * 2)
		out.append(line)
	for y in range(n):
		for x in range(n):
			var p: String = rows[y][x]
			var a: String = rows[y - 1][x] if y > 0 else "."
			var b: String = rows[y][x + 1] if x < n - 1 else "."
			var c: String = rows[y][x - 1] if x > 0 else "."
			var d: String = rows[y + 1][x] if y < n - 1 else "."
			out[2 * y][2 * x] = a if (c == a and c != d and a != b) else p
			out[2 * y][2 * x + 1] = b if (a == b and a != c and b != d) else p
			out[2 * y + 1][2 * x] = c if (d == c and d != b and c != a) else p
			out[2 * y + 1][2 * x + 1] = d if (b == d and b != a and d != c) else p
	var res := PackedStringArray()
	for line in out:
		res.append("".join(line))
	return res


static func _at(g: PackedStringArray, x: int, y: int) -> String:
	return "." if x < 0 or y < 0 or x >= N or y >= N else g[y][x]


static func _touches_colour(g: PackedStringArray, x: int, y: int) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var q := _at(g, x + d.x, y + d.y)
		if q != "." and q != INK:
			return true
	return false


## Doubling makes every ink line two pixels thick. The outer layer of an outline goes (the soft
## outline pass puts one pixel back all round), and the second pixel of an inside line becomes an
## engraving mark ("#"), shaded as the deepest tone of the colour below it (or to its right).
static func _thin_ink(g: PackedStringArray) -> PackedStringArray:
	var out := g.duplicate()
	for y in range(N):
		for x in range(N):
			if g[y][x] != INK:
				continue
			var drop := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _at(g, x + d.x, y + d.y) == "." and _at(g, x - d.x, y - d.y) == INK and _touches_colour(g, x - d.x, y - d.y):
					drop = true
					break
			if drop:
				out[y] = out[y].substr(0, x) + "." + out[y].substr(x + 1)
	var res := out.duplicate()
	for y in range(N):
		for x in range(N):
			if out[y][x] != INK:
				continue
			var below := _at(out, x, y + 1)
			var right := _at(out, x + 1, y)
			if _at(out, x, y - 1) == INK and below != "." and below != INK:
				res[y] = res[y].substr(0, x) + "#" + res[y].substr(x + 1)
			elif _at(out, x - 1, y) == INK and right != "." and right != INK:
				res[y] = res[y].substr(0, x) + "#" + res[y].substr(x + 1)
	return res


## Engraving marks: the darkest tone of the colour they sit against (below, else to the right).
static func _apply_engraving(img: Image, g: PackedStringArray, cols: Dictionary) -> void:
	for y in range(N):
		for x in range(N):
			if g[y][x] != "#":
				continue
			var ch := _at(g, x, y + 1)
			if ch == "." or ch == INK or ch == "#":
				ch = _at(g, x + 1, y)
			if ch == "." or ch == INK or ch == "#":
				img.set_pixel(x, y, Color(cols.get(INK, "#1a1410")))
				continue
			img.set_pixel(x, y, _ramp_for(Color(cols.get(ch, "#ff00ff")), ch in SHINY)[0])


## A one-pixel ink outline round painted colour (not round ink already at the edge).
static func _outline_soft(img: Image, ink: Color) -> void:
	var src := img.duplicate()
	for y in range(N):
		for x in range(N):
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N:
					var c: Color = src.get_pixel(q.x, q.y)
					if c.a > 0.5 and not c.is_equal_approx(ink):
						img.set_pixel(x, y, ink)
						break
