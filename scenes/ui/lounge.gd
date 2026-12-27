extends RefCounted
## The lounge (Pawn Shop > STYLES > LOUNGE): pieces that furnish the room around the home screen's
## table. Each is drawn in units `u` (one sprite pixel) about an origin at its foot, bottom centre,
## rising up the screen; the chandelier hangs, so its origin is its ceiling hook. Shared by the
## home scene (scenes/ui/table_scene.gd) and the Pawn Shop's tiles. `t` animates (seconds).

const P := preload("res://scenes/ui/palette.gd")

## Where each piece stands, as fractions of the home scene's play area (landscape, then upright):
## at the back of the room, clear of the menu, the logo and the table.
const SPOTS := {
	"chandelier": [Vector2(0.5, 0.0), Vector2(0.9, 0.0)],
	"bar": [Vector2(0.36, 0.53), Vector2(0.22, 0.30)],
	"piano": [Vector2(0.92, 0.55), Vector2(0.82, 0.30)],
	"palms": [Vector2(0.52, 0.56), Vector2(0.06, 0.31)],
	"neon_sign": [Vector2(0.87, 0.33), Vector2(0.86, 0.195)],
}
## Each piece's extent in its units (for fitting it in a shop tile).
const SIZE := {"chandelier": Vector2(26, 24), "bar": Vector2(66, 44), "piano": Vector2(40, 48), "palms": Vector2(32, 44), "neon_sign": Vector2(50, 16)}
## The second palm of the pair.
const PALM_2 := [Vector2(0.80, 0.56), Vector2(0.97, 0.31)]


static func _r(ci: CanvasItem, o: Vector2, u: float, x: float, y: float, w: float, h: float, col: Color) -> void:
	ci.draw_rect(Rect2((o + Vector2(x, y) * u).round(), (Vector2(w, h) * u).round().max(Vector2.ONE)), col)


## Draw piece `id` with its foot at `o`. `dim` (0..1) sinks it into the room's shadow.
static func draw(ci: CanvasItem, id: String, o: Vector2, u: float, t: float, dim: float = 0.0) -> void:
	match id:
		"chandelier":
			_chandelier(ci, o, u, t, dim)
		"bar":
			_bar(ci, o, u, t, dim)
		"piano":
			_piano(ci, o, u, t, dim)
		"palms":
			_palm(ci, o, u, t, dim)
		"neon_sign":
			_neon(ci, o, u, t, dim)


static func _d(c: Color, dim: float) -> Color:
	return c.darkened(dim)


static func _chandelier(ci: CanvasItem, o: Vector2, u: float, t: float, dim: float) -> void:
	var gold := _d(Color("#d4a640"), dim)
	var dark := _d(Color("#7a5a20"), dim)
	_r(ci, o, u, -0.5, 0, 1, 10, dark)                      # the chain
	_r(ci, o, u, -2, 10, 4, 2, gold)                        # the crown
	_r(ci, o, u, -11, 14, 22, 2, gold)                      # the arms
	_r(ci, o, u, -8, 12, 16, 2, dark)
	_r(ci, o, u, -3, 16, 6, 3, gold)                        # the bowl
	for i in 5:   # candles with flames, and a crystal drop under each arm
		var x: float = -10.0 + i * 5.0
		_r(ci, o, u, x, 11, 1, 3, _d(Color("#f4ead5"), dim))
		var fl: float = 0.6 + 0.4 * sin(t * 9.0 + i * 1.7)
		_r(ci, o, u, x, 9, 1, 2, Color(_d(Color("#ffd27a"), dim), fl))
		var tw: float = 0.5 + 0.5 * sin(t * 2.3 + i * 2.1)
		_r(ci, o, u, x, 17, 1, 2, Color(_d(Color("#cfefff"), dim), 0.5 + 0.5 * tw))
		if tw > 0.92:
			_r(ci, o, u, x - 1, 18, 3, 1, Color(1, 1, 1, 0.8 * (1.0 - dim)))
	_r(ci, o, u, -1, 19, 2, 3, Color(_d(Color("#cfefff"), dim), 0.9))
	# A faint glow under it.
	ci.draw_circle(o + Vector2(0, 14) * u, 22.0 * u, Color(1.0, 0.85, 0.55, 0.05 * (1.0 - dim)), true, -1.0, false)


static func _bar(ci: CanvasItem, o: Vector2, u: float, t: float, dim: float) -> void:
	var wood := _d(Color("#5a3418"), dim)
	var wood_l := _d(Color("#7a4a24"), dim)
	var brass := _d(Color("#c8a048"), dim)
	# The back wall: a mirror and two shelves of bottles.
	_r(ci, o, u, -30, -42, 60, 26, _d(Color("#2a1a12"), dim))
	_r(ci, o, u, -27, -40, 54, 22, _d(Color("#3a4a58"), dim + 0.15))   # the mirror
	_r(ci, o, u, -27, -40, 54, 1, _d(Color("#8aa0b0"), dim + 0.1))
	var cols := ["#2f7a3a", "#a8323a", "#d4a640", "#4a6ab0", "#e8e0c8", "#6a2a6a", "#b06a2a"]
	for shelf in 2:
		var sy: float = -31.0 + shelf * 10.0
		_r(ci, o, u, -28, sy, 56, 1, wood_l)
		for i in 9:
			var bx: float = -26.0 + i * 6.0 + (shelf * 3)
			var h: float = 5.0 + float((i * 7 + shelf * 3) % 3)
			var c := _d(Color(cols[(i + shelf * 2) % cols.size()]), dim)
			_r(ci, o, u, bx, sy - h, 2, h, c)
			_r(ci, o, u, bx + 0.5, sy - h - 1, 1, 1, c.darkened(0.3))
	# The counter: a lit top edge, panelled front and a brass foot rail.
	_r(ci, o, u, -32, -14, 64, 2, wood_l)
	_r(ci, o, u, -32, -12, 64, 12, wood)
	for i in 6:
		_r(ci, o, u, -30 + i * 10.5, -10, 8, 8, wood_l.darkened(0.2))
	_r(ci, o, u, -32, -3, 64, 1, brass)
	ci.draw_rect(Rect2(o + Vector2(-32, -16) * u, Vector2(64, 3) * u), Color(1.0, 0.8, 0.5, 0.08 * (1.0 - dim)))   # under-shelf glow
	# A glass catching the light.
	var g: float = 0.6 + 0.4 * sin(t * 1.3)
	_r(ci, o, u, 10, -17, 2, 3, Color(_d(Color("#cfefff"), dim), g))


static func _piano(ci: CanvasItem, o: Vector2, u: float, t: float, dim: float) -> void:
	var black := _d(Color("#2e2438"), dim)
	var edge := _d(Color("#5a4c6e"), dim)
	# The pianist behind it, swaying to the music.
	var bob: float = round(sin(t * 2.4)) * 1.0
	var sway: float = round(sin(t * 1.2) * 1.0)
	_r(ci, o, u, 6 + sway, -27 + bob, 6, 6, _d(Color("#d8a878"), dim))   # head
	_r(ci, o, u, 6 + sway, -28 + bob, 6, 2, _d(Color("#2a1a12"), dim))   # hair
	_r(ci, o, u, 4 + sway, -21 + bob, 10, 9, _d(Color("#1e2a48"), dim))  # jacket
	_r(ci, o, u, 8 + sway, -21 + bob, 2, 3, _d(Color("#f4ead5"), dim))   # shirt
	# The grand piano: the body side on, its lid raised, three legs.
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-20, -14) * u, o + Vector2(14, -14) * u, o + Vector2(16, -10) * u, o + Vector2(-20, -10) * u]), black)
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-18, -15) * u, o + Vector2(-4, -31) * u, o + Vector2(1, -28) * u, o + Vector2(-11, -14) * u]), black.lightened(0.08))   # the lid
	ci.draw_line(o + Vector2(-18, -15) * u, o + Vector2(-4, -31) * u, edge, maxf(1.0, u))   # the lid
	_r(ci, o, u, -20, -14, 36, 1, edge)
	_r(ci, o, u, 2, -12, 12, 1, _d(Color("#f4ead5"), dim))   # the keys
	for i in 4:
		_r(ci, o, u, 3 + i * 3, -12, 1, 1, black)
	for lx in [-18, -4, 12]:
		_r(ci, o, u, lx, -10, 2, 10, black)
	# Notes drifting up.
	for i in 3:
		var ph: float = fmod(t * 0.4 + i / 3.0, 1.0)
		var a: float = sin(ph * PI) * 0.6 * (1.0 - dim)
		var np := Vector2(-6 + i * 6 + sin(ph * 6.0 + i) * 2.0, -32 - ph * 14.0)
		_r(ci, o, u, np.x, np.y, 2, 2, Color(1, 0.9, 0.6, a))
		_r(ci, o, u, np.x + 1.5, np.y - 3, 0.6, 3, Color(1, 0.9, 0.6, a))


static func _palm(ci: CanvasItem, o: Vector2, u: float, t: float, dim: float) -> void:
	var pot := _d(Color("#8a4a2a"), dim)
	var trunk := _d(Color("#6a4a28"), dim)
	var leaf := _d(Color("#2f7a3a"), dim)
	var leaf_l := _d(Color("#4aa050"), dim)
	_r(ci, o, u, -5, -7, 10, 7, pot)
	_r(ci, o, u, -6, -8, 12, 2, pot.lightened(0.15))
	for i in 7:   # the trunk, in rings
		_r(ci, o, u, -1.5 + (1 if i % 2 == 0 else 0), -10 - i * 3.0, 3, 3, trunk if i % 2 == 0 else trunk.darkened(0.2))
	# Fronds fanning out from the crown, swaying a little.
	var crown := Vector2(0, -31)
	var sw: float = sin(t * 0.9) * 0.08
	for i in 7:
		var a: float = -PI + 0.2 + i * (PI - 0.4) / 6.0 + sw
		for s in 7:
			var p: Vector2 = crown + Vector2(cos(a), sin(a) * 0.6 + s * 0.06) * s * 2.2
			p.y += s * s * 0.12   # the tips droop
			_r(ci, o, u, p.x, p.y, 2, 1.5, leaf if s % 2 == 0 else leaf_l)


static func _neon(ci: CanvasItem, o: Vector2, u: float, t: float, dim: float) -> void:
	var on := Color("#ff4fa3")
	var off := Color("#4a2236")
	# The backing board.
	_r(ci, o, u, -24, -14, 48, 14, _d(Color("#1a0e18"), dim))
	_r(ci, o, u, -24, -14, 48, 1, _d(Color("#3a2236"), dim))
	# LUCKY, in pixel letters: the K flickers now and then.
	const L := {
		"L": ["x..", "x..", "x..", "x..", "xxx"], "U": ["x.x", "x.x", "x.x", "x.x", "xxx"],
		"C": ["xxx", "x..", "x..", "x..", "xxx"], "K": ["x.x", "xx.", "x..", "xx.", "x.x"], "Y": ["x.x", "x.x", ".x.", ".x.", ".x."]}
	var word := "LUCKY"
	for i in word.length():
		var ch: String = word[i]
		var lit := true
		if ch == "K":
			lit = not (fmod(t, 5.1) > 4.6 and fmod(t * 14.0, 2.0) > 1.0)
		var col: Color = on if lit else off
		var x0: float = -19.0 + i * 8.0
		for y in 5:
			for x in 3:
				if L[ch][y][x] == "x":
					if lit:
						_r(ci, o, u, x0 + x * 2 - 0.5, -12 + y * 2 - 0.5, 3, 3, Color(on, 0.18 * (1.0 - dim)))   # the glow
					_r(ci, o, u, x0 + x * 2, -12 + y * 2, 2, 2, _d(col, dim * 0.5))
	if not dim > 0.9:
		ci.draw_circle(o + Vector2(0, -7) * u, 30.0 * u, Color(on, 0.04 * (1.0 - dim)), true, -1.0, false)
