extends RefCounted
## Felt upgrades re-cloth the box they sit on: each one has its own pattern woven into the felt
## (flames for Hot, quilting for a Fat Box, gold leaf for Gilded, an argyle lattice for Diamond...),
## an edge treatment, and a little life (a shine, embers, a flicker). Higher levels weave it
## richer. Used by the felt (FeltView) and by a dragged upgrade (a swatch of what it lays).
##   UpgradeCloth.paint(ci, rect, up, bg, level, t)

const P := preload("res://scenes/ui/palette.gd")

const N := 12   ## pattern tiles are 12x12 pixels
static var _tiles := {}


static func colour(up: String) -> Color:
	return P.UPGRADE_COLORS.get(up, P.K_CREAM)


## Paint upgrade `up` over the cloth in `r` (the square's inner rect). `bg` is the cloth's colour,
## `level` the upgrade's level (1+), `t` seconds (for the moving parts).
static func paint(ci: CanvasItem, r: Rect2, up: String, bg: Color, level: int, t: float) -> void:
	if r.size.x < 4 or r.size.y < 4:
		return
	var u: Color = colour(up)
	var rich: float = clampf(0.62 + 0.12 * (level - 1), 0.62, 1.0)
	# A new cloth: a wash in the upgrade's colour, then its woven pattern tiled across the box.
	var wash: Color = {"hot": Color("#6a1408"), "gilded": Color("#7a5214"), "silk": Color("#c0587a"), "lamp": Color("#7a4a08")}.get(up, u.darkened(0.35))
	ci.draw_rect(r, Color(wash, 0.30 + 0.08 * (level - 1) if up not in ["hot", "gilded"] else 0.62), true)
	ci.draw_texture_rect(_tile(up, bg), r, true, Color(1, 1, 1, rich))
	match up:
		"hot":   # embers rising off a glowing floor
			ci.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Color(Color("#ff7a1a"), 0.55))
			for i in range(int(r.size.x / 9.0) + level):
				var ph: float = fmod(t * (0.6 + 0.13 * (i % 4)) + i * 0.37, 1.0)
				var p := Vector2(r.position.x + fmod(i * 23.0 + 5.0, r.size.x - 2.0) + 1.0 + sin(t * 3.0 + i) * 1.5, r.end.y - 2.0 - ph * (r.size.y - 3.0))
				ci.draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(Color("#ffd04a").lerp(Color("#ff3a1a"), ph), 1.0 - ph))
		"gold_trim":   # a gold inlay border with filigree corners, and a shine running round it
			_inlay(ci, r, Color("#ffd166"), Color("#9a6a18"))
			_shine(ci, r, t, Color(1, 1, 0.85, 0.5))
		"fat_box":   # quilted and padded: a soft highlight along the top
			ci.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color(1, 1, 1, 0.14))
			_border(ci, r, Color(u.darkened(0.2), 0.8))
		"repeat_box":   # chevrons marching along, twice over
			var off: float = fmod(t * 8.0, 6.0)
			for x in range(int(r.position.x - 6 + off), int(r.end.x), 6):
				for k in range(2):
					var cy: float = r.get_center().y + (k * 2 - 1) * 3.0
					for d in range(3):
						var px := x + d
						if px >= r.position.x and px < r.end.x:
							ci.draw_rect(Rect2(px, cy - d, 1, 1), Color(u, 0.55))
							ci.draw_rect(Rect2(px, cy + d, 1, 1), Color(u, 0.55))
		"lucky_colour":   # clovers twinkling in
			for i in range(3 + level):
				var tw: float = 0.5 + 0.5 * sin(t * 2.5 + i * 1.9)
				var p := Vector2(r.position.x + fmod(i * 37.0 + 7.0, r.size.x - 6.0) + 3.0, r.position.y + fmod(i * 13.0 + 4.0, r.size.y - 6.0) + 3.0).floor()
				_sparkle(ci, p, Color(Color("#d8ffb0"), tw))
		"silk":   # a soft sheen sweeping across
			_shine(ci, r, t, Color(1, 0.92, 0.96, 0.6), 2.5)
		"gilded":   # gold leaf, shimmering
			_shine(ci, r, t, Color(1, 1, 0.8, 0.55))
			_border(ci, r, Color("#ffd86a"))
		"double_felt":   # a double row of stitching
			_stitch(ci, r.grow(-1.0), Color(u.lightened(0.3), 0.9))
			_stitch(ci, r.grow(-3.0), Color(u.lightened(0.3), 0.6))
		"link":   # a chain round the edge
			_chain(ci, r, u)
		"pinned":   # a pin in the top corner
			var pp := Vector2(r.end.x - 5, r.position.y + 2)
			ci.draw_rect(Rect2(pp + Vector2(1, 2), Vector2(1, 4)), P.K_CREAM)
			ci.draw_rect(Rect2(pp, Vector2(3, 3)), u)
			ci.draw_rect(Rect2(pp, Vector2(1, 1)), u.lightened(0.5))
		"diamond":   # an argyle lattice, its crossings catching the light
			var tw2: float = 0.5 + 0.5 * sin(t * 3.0)
			for y in range(int(r.position.y) + 6, int(r.end.y), N):
				for x in range(int(r.position.x) + 6, int(r.end.x), N):
					if (x + y + int(t * 2.0)) % 3 == 0:
						_sparkle(ci, Vector2(x, y), Color(1, 1, 1, tw2))
			_border(ci, r, Color(u, 0.8))
		"magnetized":   # north and south poles at the ends, the field pulsing between
			var pul: float = 0.5 + 0.5 * sin(t * 4.0)
			ci.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), Color(P.RED, 0.9))
			ci.draw_rect(Rect2(r.end.x - 2, r.position.y, 2, r.size.y), Color("#3a6ad8"))
			ci.draw_rect(Rect2(r.position + Vector2(2, 0), Vector2(r.size.x - 4, r.size.y)), Color(1, 1, 1, 0.05 * pul))
		"twin_square":   # a mirror line down the middle
			var mx: float = floor(r.get_center().x)
			for y in range(int(r.position.y), int(r.end.y), 2):
				ci.draw_rect(Rect2(mx, y, 1, 1), Color(u.lightened(0.4), 0.8))
		"spoke":   # spokes out from the middle, turning slowly
			var c := r.get_center()
			var len_: float = minf(r.size.x, r.size.y) * 0.48
			for k in range(6):
				var a: float = t * 0.4 + k * TAU / 6.0
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * len_, Color(u, 0.35), 1.0, false)
		"lamp":   # a warm pool of light, flickering
			var fl: float = 0.85 + 0.15 * sin(t * 9.0) * sin(t * 3.7)
			var c2 := r.get_center()
			for k in range(4):
				ci.draw_circle(c2, minf(r.size.x, r.size.y) * (0.5 - k * 0.1), Color(Color("#ffb703"), 0.06 * fl), true, -1.0, false)
		"sweet_spot":   # a target, its centre pulsing
			var c3 := r.get_center().floor()
			var rr: float = minf(r.size.x, r.size.y) * 0.42
			for k in range(3):
				ci.draw_arc(c3, rr * (1.0 - k * 0.3), 0, TAU, 20, Color(u, 0.45), 1.0, false)
			ci.draw_circle(c3, 1.5 + sin(t * 5.0), Color(u, 0.8), true, -1.0, false)
		"cornerstone":   # dressed stone at the corners
			for cn in [r.position, Vector2(r.end.x - 5, r.position.y), Vector2(r.position.x, r.end.y - 5), r.end - Vector2(5, 5)]:
				ci.draw_rect(Rect2(cn, Vector2(5, 5)), Color(u, 0.85))
				ci.draw_rect(Rect2(cn, Vector2(5, 1)), Color(u.lightened(0.4), 0.85))
	# Levels: one gold pip per level past the first, along the bottom edge.
	for i in range(mini(level - 1, 5)):
		ci.draw_rect(Rect2(r.position.x + 2 + i * 3, r.end.y - 3, 2, 2), P.K_GOLD)


# --- The woven tiles ---------------------------------------------------------------------------

static func _tile(up: String, bg: Color) -> Texture2D:
	var key := up + bg.to_html()
	if _tiles.has(key):
		return _tiles[key]
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var u: Color = colour(up)
	for y in range(N):
		for x in range(N):
			var c := Color(0, 0, 0, 0)
			match up:
				"hot":   # flame tongues licking up from the bottom of each tile
					var h: float = 6.0 + 3.0 * sin(x * 0.9 + 1.0) + 2.0 * sin(x * 2.3)
					if N - y <= h:
						var heat: float = float(N - y) / h   # 0 at the tip .. 1 at the base
						c = Color("#ffe07a").lerp(Color("#ff4a1a"), heat * 0.4 + (1.0 - heat) * 0.0) if heat < 0.45 else Color("#ff6a1a").lerp(Color("#c0200a"), heat)
						c.a = 0.55 if (x + y) % 2 == 0 else 0.42
					else:
						c = Color(0, 0, 0, 0)
				"gold_trim":   # a fine gold diagonal pinstripe
					if (x + y) % 6 == 0:
						c = Color(Color("#ffd166"), 0.35)
				"fat_box":   # quilted diamonds with a button at every crossing
					var dx: int = absi(x - 6)
					var dy: int = absi(y - 6)
					if dx + dy == 6:
						c = Color(u.darkened(0.45), 0.55)
					elif dx + dy < 6:
						c = Color(u.lightened(0.2), 0.10 + 0.12 * (1.0 - (dx + dy) / 6.0))
					if (x == 0 or x == 11) and (y == 0 or y == 11) or (x == 6 and y == 6 and false):
						c = Color(u.lightened(0.5), 0.9)
				"repeat_box":   # a faint double rule
					if y == 2 or y == 9:
						c = Color(u, 0.18)
				"lucky_colour":   # small clovers on a fresh wash
					c = Color(u, 0.10)
					if (x - 3) * (x - 3) + (y - 3) * (y - 3) <= 2 or (x - 9) * (x - 9) + (y - 9) * (y - 9) <= 2:
						c = Color(u.lightened(0.3), 0.45)
				"silk":   # fine diagonal satin lines
					if (x - y + N) % 4 == 0:
						c = Color(Color("#ffe0ea"), 0.38)
					elif (x - y + N) % 4 == 1:
						c = Color(Color("#ff8fab"), 0.22)
					else:
						c = Color(Color("#ff8fab"), 0.10)
				"gilded":   # gold leaf, its cracked sheets catching light unevenly
					var n: float = fmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
					c = Color("#b07a1c").lerp(Color("#ffd86a"), absf(n))
					c.a = 0.55
					if (x * 7 + y * 3) % 11 == 0:
						c = Color(Color("#6a4410"), 0.6)   # the cracks between sheets
				"double_felt":   # a tight double weave
					if (x % 2 == 0) != (y % 2 == 0):
						c = Color(u.darkened(0.3), 0.22)
				"link":   # a faint cyan grid, like mesh
					if x % 6 == 0 or y % 6 == 0:
						c = Color(u, 0.14)
				"pinned":   # violet pinstripes
					if x % 4 == 0:
						c = Color(u, 0.28)
				"diamond":   # argyle: a lattice of diamonds in two tones
					var ax: int = absi(x - 6)
					var ay: int = absi(y - 6)
					if ax + ay == 6 or ax + ay == 5:
						c = Color(u, 0.45)
					elif ax + ay < 5:
						c = Color(u.lightened(0.3), 0.12)
				"magnetized":   # field lines: waves running across
					if absf(y - (6.0 + 2.5 * sin(x * 0.52))) < 0.6:
						c = Color(u.lightened(0.3), 0.35)
				"twin_square":   # mirrored halves, one tinted
					c = Color(u, 0.16) if x < 6 else Color(0, 0, 0, 0)
				"spoke":   # a hint of rings
					if (x + y) % 3 == 0 and (x * y) % 5 == 0:
						c = Color(u, 0.2)
				"lamp":   # warm wash
					c = Color(u, 0.08)
				"sweet_spot":   # fine dots
					if x % 3 == 0 and y % 3 == 0:
						c = Color(u, 0.3)
				"cornerstone":   # a brick bond
					var row: int = y / 4
					if y % 4 == 0 or (x + (6 if row % 2 == 1 else 0)) % 12 == 0:
						c = Color(u.darkened(0.3), 0.35)
					else:
						c = Color(u, 0.10)
			c.a = minf(1.0, c.a * 1.8)   # bold enough to read at a glance on a phone
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_tiles[key] = tex
	return tex


# --- Edge pieces -------------------------------------------------------------------------------

static func _border(ci: CanvasItem, r: Rect2, c: Color) -> void:
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), c)
	ci.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), c.darkened(0.3))
	ci.draw_rect(Rect2(r.position, Vector2(1, r.size.y)), c)
	ci.draw_rect(Rect2(r.end.x - 1, r.position.y, 1, r.size.y), c.darkened(0.3))


static func _inlay(ci: CanvasItem, r: Rect2, hi: Color, lo: Color) -> void:
	_border(ci, r, hi)
	_border(ci, r.grow(-2.0), Color(lo, 0.8))
	for cn in [r.position, Vector2(r.end.x - 4, r.position.y), Vector2(r.position.x, r.end.y - 4), r.end - Vector2(4, 4)]:
		ci.draw_rect(Rect2(cn, Vector2(4, 4)), hi)
		ci.draw_rect(Rect2(cn + Vector2(1, 1), Vector2(2, 2)), lo)


static func _stitch(ci: CanvasItem, r: Rect2, c: Color) -> void:
	for x in range(int(r.position.x), int(r.end.x), 3):
		ci.draw_rect(Rect2(x, r.position.y, 2, 1), c)
		ci.draw_rect(Rect2(x, r.end.y - 1, 2, 1), c)
	for y in range(int(r.position.y), int(r.end.y), 3):
		ci.draw_rect(Rect2(r.position.x, y, 1, 2), c)
		ci.draw_rect(Rect2(r.end.x - 1, y, 1, 2), c)


static func _chain(ci: CanvasItem, r: Rect2, c: Color) -> void:
	for x in range(int(r.position.x) + 1, int(r.end.x) - 3, 4):
		ci.draw_rect(Rect2(x, r.position.y + 1, 3, 2), c, false, 1.0)
		ci.draw_rect(Rect2(x, r.end.y - 3, 3, 2), c, false, 1.0)
	for y in range(int(r.position.y) + 4, int(r.end.y) - 5, 4):
		ci.draw_rect(Rect2(r.position.x + 1, y, 2, 3), c, false, 1.0)
		ci.draw_rect(Rect2(r.end.x - 3, y, 2, 3), c, false, 1.0)


## A bright diagonal band sweeping across every few seconds.
static func _shine(ci: CanvasItem, r: Rect2, t: float, c: Color, period: float = 3.5) -> void:
	var ph: float = fmod(t, period) / 0.8
	if ph >= 1.0:
		return
	var x0: float = r.position.x - r.size.y + ph * (r.size.x + r.size.y)
	for y in range(int(r.size.y)):
		for w in range(3):
			var x: float = floor(x0 + (r.size.y - y) + w)
			if x >= r.position.x and x < r.end.x:
				ci.draw_rect(Rect2(x, r.position.y + y, 1, 1), Color(c, c.a * (1.0 if w == 1 else 0.5)))


static func _sparkle(ci: CanvasItem, p: Vector2, c: Color) -> void:
	ci.draw_rect(Rect2(p, Vector2(1, 1)), c)
	ci.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), Color(c, c.a * 0.5))
	ci.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), Color(c, c.a * 0.5))
