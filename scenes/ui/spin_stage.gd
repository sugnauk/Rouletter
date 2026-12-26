extends Control
## The spin, full screen: the felt gives way to tonight's painted room, with the wheel big in the
## middle and whoever runs the table (the Dealer, or tonight's Enforcer) standing behind it. One
## plaque says what the table still needs; the other slams in with the number when the ball lands.
## The table screen fades it in and out (`k`) and draws the real wheel over it, so the ball, its
## moments and the pocket positions are the same ones as ever.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const RoomArt := preload("res://scenes/ui/room_art.gd")

var k := 0.0 : set = _set_k   ## 0 gone .. 1 up
var room: Dictionary = {}
var who := "Dealer"
var boss := false
var wheel: Control
var wheel_at := Vector2.ZERO   ## the wheel's centre and radius once it's up (canvas units)
var wheel_r := 100.0
var need := ""                 ## what the table still needs, for the left plaque
var need_label := "STILL TO PAY"
var number := ""               ## the landed number ("" until it lands)
var number_col := Color.BLACK
var number_name := ""
var mood := "smile"
var level := 1.0
var t := 0.0
var _land_t := 0.0
var hush := 0.0                ## the house lights going down as the ball drops (0..1)
var _hush_to := 0.0
var win := 0                   ## what the number did: 0 nothing, 1 scored, 2 a big one
var _look := Vector2.ZERO        ## towards the ball (it trails: the Dealer's head follows it)
var _push := 0.0               ## the camera's slow push in, over the whole spin

## The front row, seen from behind along the bottom of the screen: [x (0..1 of the window), size, phase].
const FRONT := [[0.03, 1.0, 0.0], [0.115, 0.86, 1.4], [0.2, 1.05, 2.6], [0.285, 0.9, 0.8], [0.715, 0.95, 2.0], [0.8, 1.08, 0.4], [0.885, 0.88, 1.1], [0.97, 1.0, 3.0]]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	visible = false


func _set_k(v: float) -> void:
	k = v
	visible = k > 0.001
	modulate.a = clampf(k, 0.0, 1.0)


func open(room_in: Dictionary, who_in: String, boss_in: bool, need_in: String, label_in: String = "STILL TO PAY") -> void:
	room = room_in
	who = who_in
	boss = boss_in
	need = need_in
	need_label = label_in
	number = ""
	mood = "smile"
	hush = 0.0
	_hush_to = 0.0
	_push = 0.0
	win = 0
	if not wheel.dropped.is_connected(_on_drop):
		wheel.dropped.connect(_on_drop)


## The ball has left the track: the house lights go down and the room holds its breath.
func _on_drop() -> void:
	if visible:
		_hush_to = 1.0


func landed(label: String, colour_name: String, col: Color, mood_in: String, win_in: int = 0) -> void:
	win = win_in
	_hush_to = 0.0
	Guides.react(self, who, ("shake" if boss else "cheer") if win == 2 else ("nod" if win == 1 else "slump"))
	number = label
	number_name = colour_name
	number_col = col
	mood = mood_in
	_land_t = 0.0


func _process(delta: float) -> void:
	if visible:
		t += delta
		_land_t += delta
		_push = minf(1.0, _push + delta / 5.0)
		hush = move_toward(hush, _hush_to, delta * (1.1 if _hush_to > hush else 6.0))
		queue_redraw()


## The room fills the window even where the play area doesn't.
func _window() -> Rect2:
	var inv: Transform2D = get_global_transform_with_canvas().affine_inverse()
	return inv * Rect2(Vector2.ZERO, get_viewport_rect().size)


func _draw() -> void:
	var win_r := _window()
	draw_rect(win_r.grow(200), Color("#08060a"))
	# The camera: a little closer all through the spin, drifting, and pushed towards the ball. The
	# room is behind the table, so it moves against it.
	var ball := Vector2(cos(wheel.ball_angle), sin(wheel.ball_angle)) if wheel != null and number == "" else Vector2.ZERO
	_look = _look.lerp(ball, 0.12)
	var zoom: float = 1.0 + (0.03 + 0.07 * _push * _push * (3.0 - 2.0 * _push)) * level
	var pan := Vector2(sin(t * 0.35) * 5.0 - _look.x * 3.0, cos(t * 0.27) * 2.0) * level
	var rs: Vector2 = win_r.size * zoom
	RoomArt.draw(self, room, rs, t, 1.0, level, win_r.position - (rs - win_r.size) / 2.0 + pan)
	if boss:   # an Enforcer's table: the room goes red
		draw_rect(win_r, Color(0.35, 0.0, 0.02, 0.28))
	if hush > 0.0:
		draw_rect(win_r, Color(0.01, 0.0, 0.03, 0.55 * hush))
	if win == 2 and _land_t < 0.5 and level > 0.0:   # the lights come up all at once
		draw_rect(win_r, Color(1.0, 0.9, 0.65, 0.35 * (1.0 - _land_t / 0.5)))
	var c := wheel_at
	var r := wheel_r
	# The lamp overhead, and the light it throws on the table.
	var lamp: Color = Color(str(room.get("lamp", "#ffd27a")))
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - 26, win_r.position.y), Vector2(c.x + 26, win_r.position.y), Vector2(c.x + r * 1.55, c.y + r * 0.4), Vector2(c.x - r * 1.55, c.y + r * 0.4)]), Color(lamp, 0.07 + 0.08 * hush))
	# Whoever runs the table, behind the wheel: their head clear of it.
	var head: float = 36.0   # how much of the figure (in its own units) shows over the wheel's rim
	var room_h: float = c.y - r - win_r.position.y - (4.0 if not P.portrait else 60.0)
	var u: float = clampf(room_h / (head - 1.0), 1.6, 5.0)
	Guides.draw(self, who, Vector2(c.x, c.y - r + (52.0 - head) * u + 4.0), u, mood, t, false, false, _look * level)
	# The table: a deep oval of baize with a brass rim, the wheel sunk in it.
	for i in 3:
		_oval(c + Vector2(0, r * 0.34 + 4), Vector2(r * 1.95 + 10 - i * 3, r * 0.92 + 10 - i * 3), [Color(0, 0, 0, 0.5), P.K_WOOD.darkened(0.25), P.K_GOLD.darkened(0.25)][i])
	_oval(c + Vector2(0, r * 0.34), Vector2(r * 1.95, r * 0.92), Color("#0d4a30") if not boss else Color("#4a1016"))
	_oval(c + Vector2(0, r * 0.30), Vector2(r * 1.8, r * 0.82), Color("#11583a") if not boss else Color("#5a151b"))
	for i in 4:
		draw_circle(c, r * (1.22 - i * 0.05), Color(lamp, 0.045), true, -1.0, false)
	_front_row(win_r)
	_plaques(win_r, c, r)


## The front row: dark heads and shoulders between us and the table. They crane in as the ball
## drops; a win puts their hands up, a miss puts their heads down.
func _front_row(win_r: Rect2) -> void:
	var tall: bool = win_r.size.y > win_r.size.x
	var hr: float = 11.0 if not tall else 13.0
	var rim := Color(Color(str(room.get("lamp", "#ffd27a"))), 0.3 * (1.0 - 0.6 * hush))
	var down: float = clampf(_land_t / 0.4, 0.0, 1.0) if number != "" and win == 0 else 0.0
	for i in FRONT.size():
		if tall and i % 2 == 1:
			continue
		var f: Array = FRONT[i]
		var h: float = hr * f[1]
		var side: float = -1.0 if f[0] < 0.5 else 1.0
		var at := Vector2(win_r.position.x + win_r.size.x * f[0], win_r.end.y - h * 0.9)
		at.x += (sin(t * 0.8 + f[2]) * 1.5 - side * 4.0 * hush) * level
		at.y += (h * 0.55 * down - 3.0 * hush * level) + sin(t * 1.3 + f[2]) * 0.8 * level
		var arms := 0.0
		if number != "" and win > 0:
			var jt: float = _land_t - 0.04 * f[2]
			if jt > 0.0:
				arms = clampf(jt / 0.12, 0.0, 1.0) * (1.0 if win == 2 or i % 3 == 0 else 0.0)
				at.y -= absf(sin(jt * 9.0)) * h * (0.7 if win == 2 else 0.25) * level
		var body := Color(0.035, 0.025, 0.04)
		if arms > 0.0:   # up behind the head: two sleeves and two fists
			for a in [-1.0, 1.0]:
				var hand := at + Vector2(a * h * (1.7 + 0.2 * sin(t * 11.0 + i)), -h * 2.2 * arms)
				draw_line(at + Vector2(a * h * 1.5, h * 1.2), hand, body, h * 0.62)
				draw_circle(hand, h * 0.42, body, true, -1.0, false)
				draw_arc(hand, h * 0.42, PI * 1.1, PI * 1.9, 6, rim, 1.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-h * 2.0, h * 5.0), at + Vector2(-h * 2.0, h * 1.7), at + Vector2(-h * 1.3, h * 1.0),
			at + Vector2(h * 1.3, h * 1.0), at + Vector2(h * 2.0, h * 1.7), at + Vector2(h * 2.0, h * 5.0)]), body)
		draw_rect(Rect2(at.x - h * 0.4, at.y + h * 0.5, h * 0.8, h * 0.8), body)
		draw_circle(at, h, body, true, -1.0, false)
		draw_arc(at, h, PI * 1.12, PI * 1.88, 10, rim, 1.0)
		if i % 4 == 2:   # one in a hat
			draw_rect(Rect2(at.x - h * 1.5, at.y - h * 0.55, h * 3.0, h * 0.32), body)
			draw_rect(Rect2(at.x - h * 0.85, at.y - h * 1.45, h * 1.7, h * 1.0), body)
		elif i % 4 == 1:   # one with her hair up
			draw_circle(at + Vector2(0, -h * 0.95), h * 0.5, body, true, -1.0, false)


func _oval(c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a: float = TAU * i / 48.0
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
	draw_colored_polygon(pts, col)


func _plaques(win: Rect2, c: Vector2, r: float) -> void:
	var tf := P.title_font()
	var tall: bool = win.size.y > win.size.x
	var w: float = 112.0
	var ph: float = 56.0
	var y: float = minf(c.y + r * 0.62, win.end.y - ph - 10.0) if not tall else minf(c.y + r + 34.0, win.end.y - ph - 12.0)
	var lx: float = win.position.x + 16.0 if not tall else c.x - w - 8.0
	var rx: float = win.end.x - w - 16.0 if not tall else c.x + 8.0
	if need != "":
		var a := Rect2(lx, y if tall else win.position.y + 14.0, w, ph)   # (up top: the corner below is where people speak from)
		Art.card(self, a, P.K_GOLD, 1.0, 6, false, Color(0.05, 0.03, 0.04, 0.92))
		Art.text(self, P.font(), Vector2(a.get_center().x, a.position.y + 16), need_label, 8, P.K_DIM.lightened(0.3), true)
		var fs: int = Art.fit_size(tf, [need], 24, w - 14.0, 8)
		Art.text(self, tf, Vector2(a.get_center().x, Art.baseline_for(tf, fs, a.position.y + 36)), need, fs, P.K_GOLD, true)
	if number == "":
		return
	var e: float = clampf(_land_t / 0.16, 0.0, 1.0)
	var s: float = lerpf(1.7, 1.0, e * e)
	var b := Rect2(rx, y, w, ph)
	draw_set_transform(b.get_center(), 0.0, Vector2(s, s))
	var o := Rect2(-b.size / 2.0, b.size)
	Art.card(self, o, P.K_CREAM, e, 6, false, Color(number_col, 0.96))
	Art.text(self, tf, Vector2(0, Art.baseline_for(tf, 24, -7.0)), number, 24, Color(P.K_CREAM, e), true)
	Art.text(self, P.font(), Vector2(0, 20), number_name.to_upper(), 8, Color(P.K_CREAM, 0.85 * e), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
