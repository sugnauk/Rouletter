extends RefCounted
## The painted rooms of the Gilded Ace (assets/rooms, made by tools/paint_rooms.py), one per
## Content.NIGHT_ROOMS entry, and the small things that move in each: bulbs chasing round the
## lounge's sign, fish in the Sapphire Room, windows going dark across the city, the fire.
## A room covers any window: scaled up to fill it and cropped evenly at the sides.

const P := preload("res://scenes/ui/palette.gd")
const ART := Vector2(640, 360)

static var _tex := {}


static func has(room: Dictionary) -> bool:
	return str(room.get("art", "")) != ""


static func texture(room: Dictionary) -> Texture2D:
	var n: String = str(room.get("art", ""))
	if not _tex.has(n):
		_tex[n] = load("res://assets/rooms/%s.png" % n) if n != "" else null
	return _tex[n]


## Where the 640x360 painting lands on a `size` window: [offset, scale].
static func fit(size: Vector2) -> Array:
	var k: float = maxf(size.x / ART.x, size.y / ART.y)
	return [((size - ART * k) / 2.0).round(), k]


## Draw `room` over the whole of `size` (from `at`). `a` fades it; `level` is how lively it is (0 = still).
static func draw(ci: CanvasItem, room: Dictionary, size: Vector2, t: float, a: float = 1.0, level: float = 1.0, at: Vector2 = Vector2.ZERO) -> void:
	var tex := texture(room)
	if tex == null or a <= 0.0:
		return
	var f: Array = fit(size)
	f[0] += at
	ci.draw_texture_rect(tex, Rect2(f[0], ART * f[1]), false, Color(1, 1, 1, a))
	if level <= 0.0:
		return
	ci.draw_set_transform(f[0], 0.0, Vector2(f[1], f[1]))
	match str(room.art):
		"ground_floor":
			for i in 8:   # the slots' reels light up, one machine after another
				var x: float = [18, 62, 106, 150, 452, 496, 540, 584][i]
				if fmod(t * 0.7 + i * 1.7, 8.0) < 0.9 and fmod(t * 9.0, 2.0) < 1.0:
					ci.draw_rect(Rect2(x + 4, 122, 28, 9), Color(1, 0.95, 0.7, 0.75 * a))
					ci.draw_rect(Rect2(x + 6, 144, 24, 22), Color(1, 0.85, 0.4, 0.35 * a))
		"velvet_lounge":
			for i in 24:
				if (i + int(t * 6.0)) % 4 == 0:
					ci.draw_circle(Vector2(181 + i * 12.1, 24), 3.5, Color(1, 0.95, 0.75, 0.8 * a), true, -1.0, false)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(280, 34), Vector2(292, 34), Vector2(322 + 6 * sin(t * 0.7), 215), Vector2(252 + 6 * sin(t * 0.7), 215)]),
				Color(1.0, 0.85, 0.75, 0.10 * a))
		"sapphire_room":
			for i in 7:
				var b: Array = [[60, 140], [230, 180], [440, 140]][i % 3]   # which tank: its left edge and width
				var sp: float = 9.0 + (i * 5) % 7
				var run: float = fposmod(t * sp + i * 61.0, 2.0 * (b[1] - 30.0))
				var right: bool = run < b[1] - 30.0
				var fx: float = b[0] + 15.0 + (run if right else 2.0 * (b[1] - 30.0) - run)
				_fish(ci, Vector2(fx, 88 + (i * 23) % 72 + 3.0 * sin(t * 1.3 + i)), 1.0 if right else -1.0,
					Color([Color("#ffb04a"), Color("#f4ead5"), Color("#ff7a6a"), Color("#a0f0ff")][i % 4], a))
			for i in 12:   # bubbles, straight up
				var by: float = 180.0 - fposmod(t * 22.0 + i * 31.0, 110.0)
				ci.draw_rect(Rect2(([96, 300, 500][i % 3] + (i * 7) % 24 + 2 * sin(t * 2 + i)), by, 2, 2), Color(0.8, 0.95, 1.0, 0.5 * a))
		"gold_room":
			for i in 20:
				if (i + int(t * 7.0)) % 5 == 0:
					var ang: float = TAU * i / 20.0
					ci.draw_circle(Vector2(320, 146) + Vector2(cos(ang), sin(ang)) * 84.0, 5.0, Color(1, 0.95, 0.65, 0.8 * a), true, -1.0, false)
			_glint(ci, Vector2(262 + int(t / 1.7) * 37 % 118, 122 + int(t / 1.7) * 23 % 70), fmod(t, 1.7) / 0.5, a)
		"mezzanine":
			for i in 5:   # the chandeliers' crystals
				_glint(ci, Vector2([288, 340, 104, 530, 318][i], [74, 80, 56, 54, 52][i]), fmod(t + i * 0.8, 3.1) / 0.45, a)
		"penthouse_bar":
			for i in 14:   # across the city, lights go on and off
				if fmod(t * 0.23 + i * 0.41, 2.0) < 1.0:
					ci.draw_rect(Rect2(20 + (i * 47) % 600, 122 + (i * 29) % 44, 2, 3), Color(1.0, 0.85, 0.5, 0.9 * a))
			if fmod(t, 2.2) < 0.4:   # a plane, or a mast
				ci.draw_circle(Vector2(fposmod(t * 6.0, 640.0), 34), 1.5, Color(1, 0.3, 0.25, a), true, -1.0, false)
		"smoke_room":
			for i in 11:   # the fire
				var hh: float = (16.0 + 26.0 * sin(PI * (i + 0.5) / 11.0)) * (0.65 + 0.35 * sin(t * (7.0 + i % 4) + i * 2.0))
				var x2: float = 281 + i * 7.8
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x2 - 6, 224), Vector2(x2 + 6, 224), Vector2(x2 + 2 * sin(t * 5 + i), 224 - hh)]), Color(1.0, 0.5, 0.12, 0.8 * a))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x2 - 3, 224), Vector2(x2 + 3, 224), Vector2(x2, 224 - hh * 0.55)]), Color(1.0, 0.85, 0.4, 0.9 * a))
			ci.draw_rect(Rect2(212, 226, 216, 90), Color(1.0, 0.5, 0.15, (0.05 + 0.025 * sin(t * 6.0)) * a))
			for i in 6:
				var ey: float = fposmod(t * 18.0 + i * 13.0, 60.0)
				ci.draw_rect(Rect2(286 + (i * 17) % 70 + 3 * sin(t * 3 + i), 208 - ey, 1, 1), Color(1, 0.7, 0.3, a * (1.0 - ey / 60.0)))
		"owners_office":
			var on: float = 0.0 if fmod(t, 6.1) < 0.12 or fmod(t, 4.7) < 0.07 else 1.0   # the neon outside, buzzing
			for x3 in [32, 516]:
				ci.draw_rect(Rect2(x3, 50, 92, 104), Color(1.0, 0.25, 0.15, 0.13 * on * a) if on > 0.0 else Color(0, 0, 0, 0.45 * a))
			ci.draw_rect(Rect2(339, 99, 2, 2), Color(1, 0.55, 0.2, (0.6 + 0.4 * sin(t * 2.0)) * a))   # his cigar never goes out
			for i in 9:
				ci.draw_circle(Vector2(341 + 4 * sin(t * 0.9 + i * 0.7), 95 - i * 5), 1.0 + i * 0.35, Color(0.8, 0.75, 0.75, (0.22 - i * 0.022) * a), true, -1.0, false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _fish(ci: CanvasItem, at: Vector2, d: float, col: Color) -> void:
	at = at.round()
	ci.draw_rect(Rect2(at.x - 5, at.y - 2, 10, 5), col)
	ci.draw_rect(Rect2(at.x - 3, at.y - 3, 6, 7), col)
	ci.draw_rect(Rect2(at.x - 8.0 * d - 1.5, at.y - 3, 3, 7), col.darkened(0.15))
	ci.draw_rect(Rect2(at.x + 3.0 * d - 0.5, at.y - 1, 1, 1), Color(0, 0, 0, col.a))


## A four-point sparkle at `at`: `k` runs 0..1 (nothing outside it).
static func _glint(ci: CanvasItem, at: Vector2, k: float, a: float) -> void:
	if k < 0.0 or k >= 1.0:
		return
	var arm: float = round(5.0 * sin(k * PI))
	var col := Color(1.0, 0.97, 0.85, 0.9 * a)
	ci.draw_rect(Rect2(at - Vector2(arm, 0), Vector2(arm * 2 + 1, 1)), col)
	ci.draw_rect(Rect2(at - Vector2(0, arm), Vector2(1, arm * 2 + 1)), col)
