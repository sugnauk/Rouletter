extends Control
## The Enforcer comic: three panels the first time you sit down at an Enforcer's table.
##   1. The Enforcer, with their opening line in a speech bubble.
##   2. THE TWIST: what their table does to you.
##   3. Uncle Wei and Auntie Mei with a word of advice.
## Panels turn over one at a time (click, tap or any key); SKIP closes it at once. Options can
## switch it off ("Enforcer intros"). `done` runs when it closes.

const P := preload("res://scenes/ui/palette.gd")
const Controls := preload("res://core/controls.gd")
const Content := preload("res://core/content.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const Lore := preload("res://core/lore.gd")

var main
var id := ""
var e: Dictionary = {}
var shown := 0             ## panels turned over so far (1..3)
var t := 0.0
var done: Callable
var skip_btn: Button
var panels: Array = []     ## [Rect2] in local space
var lines: Array = []      ## [Label] caption per panel
var heads: Array = []      ## [Label] heading per panel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	for i in 3:
		var h := P.label(self, "", P.FONT, P.GOLD)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heads.append(h)
		var l := P.label(self, "", P.FONT, P.CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.append(l)
	skip_btn = P.button(self, "SKIP", close)


## Should the comic show for `who` now? (core/lore.gd)
static func wanted(profile, who: String) -> bool:
	return Lore.comic_wanted(profile, who)


func open(who: String, done_in: Callable = Callable()) -> void:
	id = who
	e = Content.ENFORCERS[who]
	done = done_in
	shown = 1
	t = 0.0
	var adv: Array = Lore.COMIC_ADVICE.get(who, ["Wei", "Watch, then bet."])
	heads[0].text = e.name.to_upper()
	lines[0].text = "\"%s\"" % e.intro
	heads[1].text = "THE TWIST"
	lines[1].text = e.desc
	heads[2].text = (Guides.WEI if adv[0] == "Wei" else Guides.MEI).to_upper()
	lines[2].text = "\"%s\"" % adv[1]
	visible = true
	move_to_front()
	set_process(true)
	relayout()
	Sfx.play("chip_place", 0.7)


func is_open() -> bool:
	return visible


func relayout() -> void:
	size = Vector2(P.W, P.H)
	position = Vector2.ZERO
	var portrait := P.H > P.W
	var gap := 10.0
	var bottom := 44.0
	panels.clear()
	if portrait:
		var w := minf(P.W - 32.0, 360.0)
		var h := floorf((P.H - 60.0 - bottom - gap * 2.0) / 3.0)
		h = minf(h, 230.0)
		var y0 := floorf((P.H - bottom - (h * 3.0 + gap * 2.0)) / 2.0)
		for i in 3:
			panels.append(Rect2(floorf((P.W - w) / 2.0), y0 + i * (h + gap), w, h))
	else:
		var w := floorf(minf((P.W - 48.0 - gap * 2.0) / 3.0, 220.0))
		var h := minf(P.H - 60.0 - bottom, 300.0)
		var x0 := floorf((P.W - (w * 3.0 + gap * 2.0)) / 2.0)
		var y0 := floorf((P.H - bottom - h) / 2.0)
		for i in 3:
			panels.append(Rect2(x0 + i * (w + gap), y0, w, h))
	for i in 3:
		var r: Rect2 = panels[i]
		var face := _face_rect(r)
		if portrait:
			# Face on the left, words on the right.
			P.place(heads[i], Vector2(face.end.x + 8, r.position.y + 8), Vector2(r.end.x - face.end.x - 16, 18))
			P.place(lines[i], Vector2(face.end.x + 8, r.position.y + 30), Vector2(r.end.x - face.end.x - 16, r.size.y - 38))
		else:
			P.place(heads[i], Vector2(r.position.x + 6, face.end.y + 6), Vector2(r.size.x - 12, 18))
			P.place(lines[i], Vector2(r.position.x + 8, face.end.y + 26), Vector2(r.size.x - 16, r.end.y - face.end.y - 30))
		heads[i].visible = i < shown
		lines[i].visible = i < shown
	P.place(skip_btn, Vector2(floorf((P.W - 90.0) / 2.0), P.H - bottom + 4), Vector2(90, 30))
	queue_redraw()


## Where a panel's picture goes: a square at the top (side by side) or on the left (stacked).
func _face_rect(r: Rect2) -> Rect2:
	if P.H > P.W:
		var s := minf(r.size.y - 16.0, r.size.x * 0.42)
		return Rect2(r.position + Vector2(8, (r.size.y - s) / 2.0), Vector2(s, s)).abs()
	var s2 := minf(r.size.x - 24.0, r.size.y * 0.55)
	return Rect2(r.position + Vector2((r.size.x - s2) / 2.0, 10), Vector2(s2, s2))


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2(-4000, -4000), Vector2(8640, 8360)), Color(P.BG, 0.9))
	for i in panels.size():
		var r: Rect2 = panels[i]
		if i >= shown:
			# Face down: a plain card back with a question mark, so you know there's more.
			draw_rect(r, P.PANEL.darkened(0.3))
			draw_rect(r.grow(-4), P.DIM, false, 1.0)
			var f := P.title_font()
			var q := "?"
			var qs := f.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, 32)
			draw_string(f, r.get_center() + Vector2(-qs.x / 2.0, 12), q, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, P.DIM)
			continue
		var col: Color = P.DANGER if i < 2 else P.GOLD
		draw_rect(r, P.PANEL)
		draw_rect(r, col, false, 2.0)
		var face := _face_rect(r)
		match i:
			0:
				Portraits.draw(self, e.name, face, t, i == shown - 1 and t < 2.0, "smile")
			1:
				_draw_twist(face)
			2:
				Portraits.draw(self, Guides.BOTH, face, t, i == shown - 1 and t < 2.0, "talk")
	# The page count, bottom right of the last panel.
	if not panels.is_empty():
		var last: Rect2 = panels[2]
		var txt := "%d/3   %s" % [shown, "ANY KEY: NEXT" if shown < 3 else "ANY KEY: PLAY"]
		var f2 := P.font()
		var ts := f2.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size())
		draw_string(f2, Vector2(last.end.x - ts.x, last.end.y + 16), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size(), P.DIM)


## Panel 2's picture: the wheel the Enforcer has rigged, a red ring and a warning sign.
func _draw_twist(r: Rect2) -> void:
	draw_rect(r, Color("#14141c"))
	var c := r.get_center()
	var rad := r.size.x * 0.36
	var spin := t * 0.6
	for k in 37:
		var a0 := spin + TAU * k / 37.0
		var a1 := spin + TAU * (k + 1) / 37.0
		var pc: Color = P.GREEN if k == 0 else (P.RED if k % 2 == 1 else P.BLACK)
		draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a0) * rad, c + Vector2.from_angle(a1) * rad]), PackedColorArray([pc]))
	draw_circle(c, rad * 0.45, P.K_GOLD.darkened(0.5), true, -1.0, false)
	draw_arc(c, rad + 3.0, 0, TAU, 48, P.DANGER, 2.0, false)
	# The warning sign: a red triangle with a "!".
	var s := rad * 0.5
	var tri := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.95, s * 0.7), c + Vector2(-s * 0.95, s * 0.7)])
	draw_polygon(tri, PackedColorArray([P.DANGER]))
	draw_rect(Rect2(c + Vector2(-2, -s * 0.45), Vector2(4, s * 0.65)), P.CREAM)
	draw_rect(Rect2(c + Vector2(-2, s * 0.32), Vector2(4, 4)), P.CREAM)
	draw_rect(r, P.K_GOLD.darkened(0.1), false, 1.0)


## Turn the next panel over, or close after the third.
func advance() -> void:
	if shown < 3:
		shown += 1
		t = 0.0
		Sfx.play("chip_place", 0.8 + shown * 0.1)
		relayout()
	else:
		close()


func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	var cb := done
	done = Callable()
	if cb.is_valid():
		cb.call()


func _gui_input(ev: InputEvent) -> void:
	if not visible:
		return
	if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
		advance()
		accept_event()


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE:
			close()
		else:
			advance()
		get_viewport().set_input_as_handled()
	elif visible and ev is InputEventAction and ev.pressed:   # a pad button's action
		if ev.action == "pause":
			close()
		else:
			advance()
		get_viewport().set_input_as_handled()
