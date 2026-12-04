extends Control
## Tonight at a glance: the night's three tables side by side (stacked when the phone is
## upright), Floor and High Roller, then the Enforcer: the BOSS, drawn bigger, in red, with
## their portrait and twist. Paid tables are stamped, the next one pulses. It opens at the start
## of every night and from the Cage's night track; a tap closes it and calls `done`.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Content := preload("res://core/content.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")

var main
var plan: Array = []
var title := ""
var sub := ""
var t := 0.0
var done: Callable


func setup(main_in) -> void:
	main = main_in
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)


func open(done_in: Callable = Callable()) -> void:
	var run = main.run
	plan = run.night_plan()
	title = ("THE FLOOR ABOVE  -  NIGHT %d" if run.upstairs() else "NIGHT %d") % (run.night + 1)
	if run.goal_reached():
		sub = "Goal made: playing on. %s Take so far." % P.num(run.goal_progress())
	else:
		sub = "Three tables a night, the boss last.   %s of %s Take to win." % [P.num(run.goal_progress()), P.num(run.goal_total())]
	done = done_in
	t = 0.0
	size = Vector2(P.W, P.H)
	position = Vector2.ZERO
	visible = true
	set_process(true)
	Sfx.play("chip_place", 0.8)
	queue_redraw()


func is_open() -> bool:
	return visible


func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	if done.is_valid():
		var d := done
		done = Callable()
		d.call()


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
		accept_event()
		if t > 0.25:   # a moment to land, so a stray tap doesn't skip it
			close()


func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and (e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]):
		close()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


## Where card `i` sits: in a row when wide, in a column when the phone is upright. The boss card
## is a little bigger.
func card_rect(i: int) -> Rect2:
	if P.portrait:
		var w := 300.0
		var h: float = 128.0 if i == 2 else 104.0
		var y: float = 92.0 + i * 118.0 + (0.0 if i < 2 else 0.0)
		return Rect2(Vector2((P.W - w) / 2.0, y), Vector2(w, h))
	var cw := 176.0
	var bw := 200.0
	var gap := 22.0
	var total: float = cw * 2 + bw + gap * 2
	var x0: float = (P.W - total) / 2.0
	var x: float = x0 + i * (cw + gap)
	var h2: float = 190.0 if i == 2 else 170.0
	return Rect2(Vector2(x, 96.0 - (10.0 if i == 2 else 0.0)), Vector2(bw if i == 2 else cw, h2))


func _draw() -> void:
	if not visible:
		return
	var k: float = clampf(t / 0.2, 0.0, 1.0)
	draw_rect(Rect2(Vector2(-4000, -4000), Vector2(8640, 8360)), Color(P.BG, 0.9 * k))
	var font := P.font()
	var tf := P.title_font()
	var ts: int = 24 if not P.portrait else 16
	while ts > 8 and tf.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x > P.W - 24:
		ts -= 8
	Art.text(self, tf, Vector2(P.W / 2.0, 44 if not P.portrait else 40), title, ts, Color(P.GOLD, k), true)
	Art.text(self, font, Vector2(P.W / 2.0, 62 if not P.portrait else 58), sub, 8, Color(P.CREAM, k), true)
	for i in range(plan.size()):
		_card(i, plan[i], font, tf, k)
	# The climb between tables.
	for i in range(plan.size() - 1):
		var a := card_rect(i)
		var b := card_rect(i + 1)
		var step: float = float(plan[i + 1].target) / maxf(1.0, float(plan[i].target))
		var mid: Vector2 = (Vector2(a.end.x, a.get_center().y) + Vector2(b.position.x, b.get_center().y)) / 2.0 if not P.portrait \
			else (Vector2(a.get_center().x, a.end.y) + Vector2(b.get_center().x, b.position.y)) / 2.0
		var arrow := ">" if not P.portrait else "v"
		Art.text(self, tf, mid + Vector2(0, 4 if not P.portrait else 3), arrow, 16, Color(P.GOLD, 0.8 * k), true)
		Art.text(self, font, mid + (Vector2(0, -12) if not P.portrait else Vector2(30, 3)), "x%s" % _ratio(step), 8, Color(P.CREAM, 0.8 * k), true)
	if t > 0.6:
		Art.text(self, font, Vector2(P.W / 2.0, P.H - 14), "tap to continue", 8, Color(P.DIM, 0.6 + 0.4 * sin(t * 4.0)), true)


func _ratio(x: float) -> String:
	return "%.1f" % x if x < 10.0 else P.num(x)


func _card(i: int, e: Dictionary, font: Font, tf: Font, k: float) -> void:
	var r := card_rect(i)
	var slide: float = clampf((t - 0.08 * i) / 0.3, 0.0, 1.0)
	slide = 1.0 - pow(1.0 - slide, 3.0)
	r.position.y += (1.0 - slide) * 40.0
	var a: float = slide * k
	var boss: bool = e.boss
	var edge: Color = P.DANGER if boss else P.LINE.darkened(0.2)
	var fill: Color = (Color("#f3d6d0") if P.LIGHT else Color("#2a0e0e")) if boss else P.PANEL
	if e.state == "next" or e.state == "now":
		var pulse: float = 0.5 + 0.5 * sin(t * 5.0)
		Art.rbox(self, r.grow(3), Color(P.GOLD, 0.12 * pulse * a), Color(P.GOLD, (0.5 + 0.5 * pulse) * a), 5, 2)
	Art.rbox(self, r, Color(fill, 0.97 * a), Color(edge, a), 4, 2 if boss else 1)
	var cx: float = r.get_center().x
	var y: float = r.position.y
	# The ribbon: which table of the night it is.
	var tag: String = ["FIRST TABLE", "SECOND TABLE", "BOSS"][i] if not (boss and i < 2) else "BOSS"
	var tw: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 12
	var rib := Rect2(Vector2(cx - tw / 2.0, y - 6), Vector2(tw, 12))
	Art.rbox(self, rib, Color(P.DANGER if boss else P.WOOD_DARK, a), Color(P.GOLD if boss else P.LINE, a), 3)
	Art.text(self, font, Vector2(cx, y + 3), tag, 8, Color(P.CREAM, a), true)
	if P.portrait:
		_card_body_wide(r, e, font, tf, a)
	else:
		_card_body_tall(r, e, font, tf, a)
	if e.state == "cleared":
		draw_set_transform(r.get_center(), deg_to_rad(-12.0), Vector2.ONE)
		var red := Color(Color("#c8302a"), 0.85 * a)
		var sw: float = tf.get_string_size("PAID", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var box := Rect2(Vector2(-sw / 2.0 - 8, -19), Vector2(sw + 16, 32))
		draw_rect(box, red, false, 3.0)
		draw_string(tf, Vector2(-sw / 2.0, 8), "PAID", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, red)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Wide screens: each card a tall column, portrait on top of the boss card.
func _card_body_tall(r: Rect2, e: Dictionary, font: Font, tf: Font, a: float) -> void:
	var cx: float = r.get_center().x
	var y: float = r.position.y + 22
	var nm: String = e.name.to_upper()
	if e.boss and e.enforcer != "":
		var en: Dictionary = Content.ENFORCERS[e.enforcer]
		Portraits.draw(self, en.name, Rect2(Vector2(cx - 24, y), Vector2(48, 48)))
		y += 54
		nm = en.name.to_upper()
	Art.text(self, tf, Vector2(cx, y + 10), nm, 16 if tf.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x < r.size.x - 10 else 8, Color(P.GOLD if not e.boss else P.CREAM, a), true)
	y += 24
	Art.text(self, font, Vector2(cx, y), "PAY", 8, Color(P.DIM, a), true)
	var pay_s: String = P.num(e.target)
	var pay_z := 16 if tf.get_string_size(pay_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x < r.size.x - 10 else 8
	if tf.get_string_size(pay_s, HORIZONTAL_ALIGNMENT_LEFT, -1, pay_z).x >= r.size.x - 10:
		pay_s = P.num_short(e.target)
	Art.text(self, tf, Vector2(cx, y + 20), pay_s, pay_z, Color(P.GOLD, a), true)
	y += 30
	for line in _notes(e):
		for wl in _wrap(line, font, r.size.x - 14):
			if y > r.end.y - 6:
				return
			Art.text(self, font, Vector2(cx, y + 6), wl, 8, Color(P.CREAM if not e.boss else (P.DANGER if P.LIGHT else Color("#ffb4a8")), a), true)
			y += 10


## Upright phones: each card a wide row, the portrait at its left.
func _card_body_wide(r: Rect2, e: Dictionary, font: Font, tf: Font, a: float) -> void:
	var x: float = r.position.x + 10
	var y: float = r.position.y + 12
	var nm: String = e.name.to_upper()
	if e.boss and e.enforcer != "":
		var en: Dictionary = Content.ENFORCERS[e.enforcer]
		Portraits.draw(self, en.name, Rect2(Vector2(x, y + 4), Vector2(48, 48)))
		x += 56
		nm = en.name.to_upper()
	Art.text(self, tf, Vector2(x, y + 14), nm, 16 if tf.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x < r.end.x - x - 70 else 8, Color(P.GOLD if not e.boss else P.CREAM, a))
	var pay := P.num_fit(e.target, r.size.x * 0.4, -1, "PAY ")
	Art.text(self, font, Vector2(r.end.x - 10 - font.get_string_size(pay, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x, y + 12), pay, 8, Color(P.GOLD, a))
	y += 26
	for line in _notes(e):
		for wl in _wrap(line, font, r.end.x - x - 10):
			if y > r.end.y - 6:
				return
			Art.text(self, font, Vector2(x, y + 6), wl, 8, Color(P.CREAM if not e.boss else (P.DANGER if P.LIGHT else Color("#ffb4a8")), a))
			y += 10


## What's known about a table: the Enforcer's twist, the table's condition and side job.
func _notes(e: Dictionary) -> Array:
	var out := []
	if e.boss and e.enforcer != "":
		out.append(Content.ENFORCERS[e.enforcer].desc)
	if e.condition != "" and Content.CONDITIONS.has(e.condition):
		out.append("Twist: " + Content.CONDITIONS[e.condition].name)
	if e.job != "" and Content.OBJECTIVES.has(e.job):
		out.append("Job: %s +$%d" % [Content.OBJECTIVES[e.job].name, Content.OBJECTIVES[e.job].cash])
	if out.is_empty() and e.state == "later" and not e.boss:
		out.append("Twist and job: ? (the Cage tells you)")
	return out


func _wrap(s: String, font: Font, w: float) -> Array:
	var out := []
	var line := ""
	for word in s.split(" "):
		var tryl: String = word if line == "" else line + " " + word
		if font.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x > w and line != "":
			out.append(line)
			line = word
		else:
			line = tryl
	if line != "":
		out.append(line)
	return out
