extends Control
## The "made it" ceremony: the run's goal ticket (the Take it set out to score) slides in, a red
## MADE IT stamp slams onto it, coins rain and fireworks pop. Tap to skip. `play(...)` calls `done` when it ends.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")

const LENGTH := 4.2   ## seconds before it closes on its own
const STAMP_AT := 1.0 ## when the stamp lands

var main
var t := -1.0
var amount := 0.0
var wheel := ""
var line := ""
var done: Callable
var stamped := false
var next_pop := 0.0


func setup(main_in) -> void:
	main = main_in
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)


func play(amount_in: float, wheel_in: String, line_in: String, done_in: Callable) -> void:
	amount = amount_in
	wheel = wheel_in
	line = line_in
	done = done_in
	t = 0.0
	stamped = false
	next_pop = STAMP_AT + 0.3
	size = Vector2(P.W, P.H)
	visible = true
	set_process(true)
	Sfx.play("chip_place", 0.7)
	queue_redraw()


func playing() -> bool:
	return visible


func _gui_input(e: InputEvent) -> void:
	var tap: bool = (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed)
	if not tap:
		return
	accept_event()
	if t < STAMP_AT:
		t = STAMP_AT   # first tap: straight to the stamp
	elif t > STAMP_AT + 0.5:
		_finish()


func _process(delta: float) -> void:
	t += delta
	if t >= STAMP_AT and not stamped:
		stamped = true
		Sfx.play("jackpot")
		Sfx.play("cash")
		main.shake(5.0, 0.25)
		main.buzz("jackpot")
		main.fx.flash(0.5)
		main.fx.coin_rain(90)
		main.fx.burst(_note_rect().get_center(), 40, [P.K_GOLD, P.K_CREAM, P.K_DANGER], 180.0)
	if stamped and t >= next_pop and t < LENGTH - 0.6:
		# Fireworks: a burst somewhere over the room every so often.
		next_pop = t + randf_range(0.35, 0.6)
		var at := Vector2(randf_range(0.15, 0.85) * P.W, randf_range(0.12, 0.45) * P.H)
		main.fx.burst(at, 26, [[P.K_GOLD, P.K_CREAM], [P.K_VIOLET, P.K_CREAM], [P.K_CYAN, P.K_GOLD], [P.K_GOOD, P.K_CREAM]][randi() % 4], 140.0)
		Sfx.play("win", randf_range(1.3, 1.7))
	if t >= LENGTH:
		_finish()
	queue_redraw()


func _finish() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	t = -1.0
	if done.is_valid():
		done.call()


func _note_rect() -> Rect2:
	var w := 220.0
	var h := 120.0
	return Rect2(Vector2(P.W / 2.0 - w / 2.0, P.H * 0.42 - h / 2.0), Vector2(w, h))


func _draw() -> void:
	if t < 0.0:
		return
	var fade: float = clampf(t / 0.25, 0.0, 1.0) * clampf((LENGTH - t) / 0.3, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, Vector2(P.W, P.H)), Color(0.04, 0.02, 0.01, 0.93 * fade))
	var r := _note_rect()
	var c: Vector2 = r.get_center()
	# A slow gold sunburst behind the note once it's paid.
	if stamped:
		var k: float = clampf((t - STAMP_AT) / 0.4, 0.0, 1.0) * fade
		for i in range(16):
			var a: float = TAU * i / 16.0 + t * 0.25
			var a2: float = a + TAU / 40.0
			var far := 420.0
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * far, c + Vector2(cos(a2), sin(a2)) * far]),
				Color(P.K_GOLD, 0.07 * k))
		draw_circle(c, 120.0, Color(P.K_GOLD, 0.08 * k), true, -1.0, false)
	# The goal ticket slides down into place.
	var slide: float = clampf(t / 0.5, 0.0, 1.0)
	slide = 1.0 - pow(1.0 - slide, 3.0)
	var off := Vector2(0, -P.H * (1.0 - slide))
	var nr := Rect2(r.position + off, r.size)
	draw_set_transform(nr.get_center(), deg_to_rad(-2.0), Vector2.ONE)
	var lr := Rect2(-nr.size / 2.0, nr.size)
	draw_rect(lr.grow(3), Color(0, 0, 0, 0.5 * fade))
	draw_rect(lr, Color(Color("#efe2c0"), fade))
	draw_rect(lr.grow(-4), Color(Color("#8a6a3a"), fade), false, 1.0)
	var font := P.font()
	var tf := P.title_font()
	var ink := Color(Color("#3a2414"), fade)
	Art.text(self, tf, Vector2(0, lr.position.y + 22), "THE GOAL", 16, ink, true)
	Art.text(self, font, Vector2(0, lr.position.y + 40), "Tonight I will take the house for", 8, ink, true)
	var goal_s: String = P.num(amount) + " TAKE"
	if tf.get_string_size(goal_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > lr.size.x - 12:
		goal_s = P.num_short(amount) + " TAKE"
	Art.text(self, tf, Vector2(0, lr.position.y + 60), goal_s, 16, Color(Color("#6b1a14"), fade), true)
	Art.text(self, font, Vector2(0, lr.position.y + 78), wheel, 8, ink, true)
	draw_line(Vector2(lr.position.x + 40, lr.end.y - 18), Vector2(lr.end.x - 40, lr.end.y - 18), ink, 1.0)
	Art.text(self, font, Vector2(0, lr.end.y - 8), "signed, you", 8, Color(ink, 0.6 * fade), true)
	# The stamp: huge, then slammed flat and a little crooked.
	if stamped:
		var sk: float = clampf((t - STAMP_AT) / 0.12, 0.0, 1.0)
		var sc: float = lerpf(3.0, 1.0, sk)
		draw_set_transform(nr.get_center() + Vector2(52, 34), deg_to_rad(-14.0), Vector2(sc, sc))
		var red := Color(Color("#c8302a"), (0.35 + 0.6 * sk) * fade)
		var txt := "MADE IT"
		var w: float = tf.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var box := Rect2(Vector2(-w / 2.0 - 8, -19), Vector2(w + 16, 32))
		draw_rect(box, red, false, 3.0)
		draw_rect(box.grow(-4), red, false, 1.0)
		draw_string(tf, Vector2(-w / 2.0, 8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, red)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# The headline under the note.
	if stamped:
		var hk: float = clampf((t - STAMP_AT - 0.25) / 0.3, 0.0, 1.0) * fade
		var shimmer: Color = P.K_GOLD.lerp(P.K_CREAM, 0.5 + 0.5 * sin(t * 6.0))
		Art.text(self, tf, Vector2(P.W / 2.0, r.end.y + 34), "YOU MADE IT", 24, Color(shimmer, hk), true)
		Art.text(self, font, Vector2(P.W / 2.0, r.end.y + 52), line, 8, Color(P.K_CREAM, hk), true)
		if t > STAMP_AT + 0.8:
			Art.text(self, font, Vector2(P.W / 2.0, P.H - 12), "tap to play on", 8, Color(P.K_DIM, hk * (0.6 + 0.4 * sin(t * 4.0))), true)
