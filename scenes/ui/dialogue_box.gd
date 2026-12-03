extends Control
## Story overlay: a procedural pixel portrait, the speaker's name and typewriter text.
## `say(lines, on_done)`; click, Space or Enter advances (or completes the current line).

const P := preload("res://scenes/ui/palette.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const Art := preload("res://scenes/ui/art.gd")

var lines: Array = []
var idx := 0
var shown := 0.0
var on_done: Callable
var panel: Panel
var portrait: Control
var name_lbl: Label
var text_lbl: Label
var hint: Label
var skip_btn: Button      ## shown while the guided first run is talking (main.tutorial)
var on_skip: Callable
## SKIP AHEAD (the guided night): the skip button jumps past the chatter to the next key line
## (lines flagged "key": the ones a new player must take in), never past one. Off once it closes.
var skip_ahead := false
var read_t := 0.0     ## seconds the current page has been fully shown (the reading pause)
var page := 0             ## which page of a long line is showing
var pages: Array = [""]   ## the line, split to fit the box
var page_lines := 3       ## lines that fit in the text box
var shade: Control        ## the dimmed room; with a coach target it leaves a lit hole round it
var spot := Rect2()       ## the coach target (local), or a zero rect for none
var spot_t := 0.0
var panel_top := false    ## the box sits at the top when the target is low on the screen
## The guides (Uncle Wei and Auntie Mei) talk differently: they stand at the side of the screen
## (the side away from what's being explained), the speaker in front and their other half behind,
## in a comic speech bubble whose tail points at it. Other speakers use the box.
var guide_mode := false
var bubble: Control
var b_rect := Rect2()     ## the speech bubble
var b_wrapped: Array = [] ## this page's lines, wrapped to the bubble
var guide_right := false   ## she stands on the right (the target is on the left)
var guide_u := 1.7
var say_t := 0.0          ## since they started talking (their slide-in)
var line_t := 0.0         ## since this line started (the bubble's pop)
const B_LINES := 4


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	shade = Control.new()
	# Huge so it also covers the extra space around the 640x360 frame on wide/tall windows.
	shade.position = Vector2(-4000, -4000)
	shade.size = Vector2(8640, 8360)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(_gui_input)
	shade.draw.connect(_draw_shade)
	add_child(shade)
	bubble = Control.new()
	bubble.set_anchors_preset(Control.PRESET_FULL_RECT)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.draw.connect(_draw_bubble)
	add_child(bubble)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", P.cosy(P.PANEL, P.GOLD.darkened(0.15)))
	P.place(panel, Vector2(12, 266), Vector2(616, 84))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(panel)
	portrait = Control.new()
	P.place(portrait, Vector2(8, 8), Vector2(64, 64))
	portrait.draw.connect(_draw_portrait)
	panel.add_child(portrait)
	name_lbl = P.label(panel, "", P.FONT, P.GOLD)
	P.place(name_lbl, Vector2(82, 6))
	text_lbl = P.label(panel, "", P.FONT, P.CREAM)
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(text_lbl, Vector2(82, 22), Vector2(522, 50))
	hint = P.label(panel, "click / space", P.FONT_SMALL, P.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	P.place(hint, Vector2(456, 68), Vector2(152, 10))
	skip_btn = Button.new()
	skip_btn.text = "SKIP TUTORIAL"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.add_theme_font_size_override("font_size", P.FONT_SMALL)
	skip_btn.visible = false
	skip_btn.pressed.connect(func():
		if skip_ahead:
			_skip_ahead()
			return
		var cb := on_skip
		on_skip = Callable()
		visible = false
		on_done = Callable()
		if cb.is_valid():
			cb.call())
	add_child(skip_btn)
	relayout()


## Sit along the bottom of the play area, whichever way up the screen is. Large text (Options)
## makes the box taller and the words 16px; a line too long for it shows a page at a time.
func relayout() -> void:
	var tall: bool = P.portrait
	var k: float = P.text_k()   # SMALL 0, MEDIUM 0.5, LARGE 1
	var fs: int = P.read_size()
	var ph: float = lerpf(116.0, 200.0, k) if tall else lerpf(84.0, 130.0, k)
	P.place(panel, Vector2(8 if tall else 12, 10.0 if panel_top else P.H - ph - 10), Vector2(P.W - (16 if tall else 24), ph))
	P.read_style(name_lbl)
	P.read_style(text_lbl)
	text_lbl.add_theme_constant_override("line_spacing", 3 if P.text_level == 1 else 0)   # the reading font sits tight
	var top: float = lerpf(22.0, 30.0, k)
	var th: float = ph - top - 16.0
	P.place(name_lbl, Vector2(82, 6))
	P.place(text_lbl, Vector2(82, top), Vector2(panel.size.x - 94, th))
	var lh: float = P.read_font().get_height(fs) + text_lbl.get_theme_constant("line_spacing")
	page_lines = maxi(1, int(th / lh))
	P.place(hint, Vector2(panel.size.x - 160, ph - 14), Vector2(152, 10))
	P.place(skip_btn, panel.position + Vector2(panel.size.x - 96, 4), Vector2(88, 14))
	if visible and not lines.is_empty():
		_paginate()


func say(new_lines: Array, done: Callable = Callable()) -> void:
	if new_lines.is_empty():
		if done.is_valid():
			done.call()
		return
	lines = new_lines
	idx = 0
	say_t = 0.0
	on_done = done
	skip_btn.visible = on_skip.is_valid() or skip_ahead
	skip_btn.text = "SKIP AHEAD" if skip_ahead else "SKIP TUTORIAL"
	_show_line()
	visible = true


## Shut the box without running its done callback (SKIP TUTORIAL).
func close() -> void:
	visible = false
	guide_mode = false
	skip_ahead = false
	on_done = Callable()
	on_skip = Callable()
	spot = Rect2()
	if panel_top:
		panel_top = false
		relayout()


func is_open() -> bool:
	return visible


func _show_line() -> void:
	page = 0
	name_lbl.text = lines[idx].speaker
	# Coach lines can point at something: the room dims around it and the box moves out of its way.
	spot = Rect2()
	var tg = lines[idx].get("target", null)
	if tg is Callable and tg.is_valid():
		tg = tg.call()
	if tg is Rect2 and tg.size != Vector2.ZERO:
		spot = (get_global_transform().affine_inverse() * tg).grow(4.0)
	guide_mode = str(lines[idx].speaker) in [Guides.WEI, Guides.MEI, Guides.BOTH]
	panel.visible = not guide_mode
	line_t = 0.0
	if guide_mode:
		guide_right = spot.size != Vector2.ZERO and spot.get_center().x < P.W * 0.5
	else:
		var top := spot.size != Vector2.ZERO and spot.get_center().y > P.H * 0.5
		if top != panel_top:
			panel_top = top
			relayout()
	shade.queue_redraw()
	_paginate()
	portrait.queue_redraw()


## Split the line into pages that fit the box (one page when it fits) and show the current one.
func _paginate() -> void:
	if guide_mode:
		_paginate_bubble()
		return
	var font: Font = text_lbl.get_theme_font("font")
	var fs: int = text_lbl.get_theme_font_size("font_size")
	pages = split_pages(str(lines[idx].text), font, fs, text_lbl.size.x - 4.0, page_lines)
	page = mini(page, pages.size() - 1)
	text_lbl.text = pages[page]
	shown = 0.0
	read_t = 0.0
	text_lbl.visible_characters = 0
	hint.text = "more  >" if page + 1 < pages.size() else "click / space"


## A guide's line, wrapped to the bubble a page (B_LINES lines) at a time, and the bubble placed
## beside them, out of the way of what's being pointed at.
func _paginate_bubble() -> void:
	var font: Font = P.read_font()
	var fs: int = P.read_size()
	guide_u = 1.4 if P.portrait else 1.7
	var bw: float = minf(300.0, P.W - 74.0 * guide_u - 16.0)
	var wrapped: Array = []
	for para in str(lines[idx].text).split("\n"):
		var cur := ""
		for wd in para.split(" "):
			var trial: String = wd if cur == "" else cur + " " + wd
			if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > bw - 24.0:
				wrapped.append(cur)
				cur = wd
			else:
				cur = trial
		wrapped.append(cur)
	pages = []
	for k in range(0, wrapped.size(), B_LINES):
		pages.append(wrapped.slice(k, k + B_LINES))
	page = mini(page, pages.size() - 1)
	b_wrapped = pages[page]
	text_lbl.text = " ".join(b_wrapped)   # (advance() reads its length)
	shown = 0.0
	read_t = 0.0
	var lh: float = font.get_height(fs) + 3.0
	var bh: float = b_wrapped.size() * lh + 30.0
	var foot_x: float = P.W - 56.0 * guide_u if guide_right else 56.0 * guide_u
	var bx: float = (foot_x - 24.0 * guide_u - bw) if guide_right else (foot_x + 24.0 * guide_u)
	bx = clampf(bx, 6.0, P.W - bw - 6.0)
	var by: float = P.H - 30.0 * guide_u - bh
	b_rect = Rect2(bx, by, bw, bh)
	if spot.size != Vector2.ZERO and b_rect.intersects(spot.grow(6.0)):
		b_rect.position.y = 12.0   # pointing low: the bubble goes up top
		if b_rect.intersects(spot.grow(6.0)):
			b_rect.position.y = P.H - bh - 8.0
	P.place(skip_btn, b_rect.position + Vector2(b_rect.size.x - 92, -16), Vector2(88, 14))


## Word-wrap `text` at `width` and group the wrapped lines `per` to a page.
static func split_pages(text: String, font: Font, fs: int, width: float, per: int) -> Array:
	var wrapped: Array = []
	for para in text.split("\n"):
		var cur := ""
		for wd in para.split(" "):
			var trial: String = wd if cur == "" else cur + " " + wd
			if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
				wrapped.append(cur)
				cur = wd
			else:
				cur = trial
		wrapped.append(cur)
	var out: Array = []
	for k in range(0, wrapped.size(), maxi(1, per)):
		out.append(" ".join(wrapped.slice(k, k + per)))
	return out if not out.is_empty() else [""]


func _process(delta: float) -> void:
	if not visible:
		return
	if spot.size != Vector2.ZERO:
		spot_t += delta
		shade.queue_redraw()
	var before := int(shown)
	if int(shown) >= text_lbl.text.length():
		read_t += delta
	shown += delta * 45.0
	text_lbl.visible_characters = int(shown)
	if guide_mode:
		say_t += delta
		line_t += delta
		bubble.queue_redraw()
		if int(shown) / 4 != before / 4 and int(shown) <= text_lbl.text.length():
			var sfx = get_node_or_null("/root/Sfx")
			if sfx != null:
				sfx.play("click", (1.45 if str(lines[idx].speaker) == Guides.WEI else 1.75) + randf() * 0.15)   # a soft blip as they talk


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap_advance()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_tap_advance()
		get_viewport().set_input_as_handled()


## Is this line one a new player must take in (flagged "key")?
func is_key() -> bool:
	return not lines.is_empty() and idx < lines.size() and bool(lines[idx].get("key", false))


## How long a page must stay up, once fully shown, before a tap moves on: 0.8 s for every line.
## (One tap shows the whole line at once; the next, after that beat, goes on.)
const READ_PAUSE := 0.8


func read_need() -> float:
	return READ_PAUSE


## A player's tap or key: finish the typing, then move on only once the line has had its reading
## pause, so a burst of taps can't race past what matters. (advance() itself stays instant, for
## code and tests.)
func _tap_advance() -> void:
	if shown < text_lbl.text.length():
		advance()
		return
	if read_t < read_need():
		return
	advance()


## SKIP AHEAD: past this step's chatter to its next key line (that line still gets its pause).
## On an unread key line it does nothing; with no key line left, the talk ends.
func _skip_ahead() -> void:
	if is_key() and (shown < text_lbl.text.length() or read_t < read_need()):
		return
	for j in range(idx + 1, lines.size()):
		if bool(lines[j].get("key", false)):
			idx = j
			_show_line()
			return
	idx = lines.size() - 1
	page = pages.size() - 1
	shown = 9999.0
	advance()


func advance() -> void:
	if shown < text_lbl.text.length():
		shown = 9999.0
		text_lbl.visible_characters = -1
		return
	if page + 1 < pages.size():
		page += 1
		_paginate()
		return
	idx += 1
	if idx >= lines.size():
		visible = false
		guide_mode = false
		skip_ahead = false
		spot = Rect2()
		if panel_top:
			panel_top = false
			relayout()
		var cb := on_done
		on_done = Callable()
		if cb.is_valid():
			cb.call()
		return
	_show_line()


## The dimmed room. With a coach target: darker, with a lit hole round the target, a pulsing gold
## frame and an arrow from the box to it.
func _draw_shade() -> void:
	var o := shade.position   # the shade is offset (huge); draw in this box's own coordinates
	if spot.size == Vector2.ZERO:
		shade.draw_rect(Rect2(Vector2.ZERO, shade.size), Color(0, 0, 0, 0.35 if guide_mode else 0.45))
		return
	var a := 0.6 if guide_mode else 0.72
	var big := Rect2(Vector2.ZERO, shade.size)
	var h := Rect2(spot.position - o, spot.size)
	shade.draw_rect(Rect2(big.position, Vector2(big.size.x, h.position.y)), Color(0, 0, 0, a))
	shade.draw_rect(Rect2(Vector2(0, h.end.y), Vector2(big.size.x, big.size.y - h.end.y)), Color(0, 0, 0, a))
	shade.draw_rect(Rect2(Vector2(0, h.position.y), Vector2(h.position.x, h.size.y)), Color(0, 0, 0, a))
	shade.draw_rect(Rect2(Vector2(h.end.x, h.position.y), Vector2(big.size.x - h.end.x, h.size.y)), Color(0, 0, 0, a))
	var pulse := 0.5 + 0.5 * sin(spot_t * 5.0)
	shade.draw_rect(h.grow(1.0 + pulse * 2.0), Color(P.GOLD, 0.6 + 0.4 * pulse), false, 2.0)
	if guide_mode:   # the bubble's tail does the pointing
		return
	# The arrow: from the box's edge to the hole.
	var from := Vector2(clampf(h.get_center().x, panel.position.x + 40.0, panel.position.x + panel.size.x - 40.0) - o.x,
		(panel.position.y + panel.size.y + 2.0 if panel_top else panel.position.y - 2.0) - o.y)
	var to := Vector2(h.get_center().x, h.position.y - 4.0 if panel_top else h.end.y + 4.0)
	if (to - from).length() > 12.0:
		var d := (to - from).normalized()
		to -= d * (4.0 + 3.0 * pulse)
		shade.draw_line(from, to, P.GOLD, 2.0)
		shade.draw_colored_polygon(PackedVector2Array([to + d * 6.0, to + d.orthogonal() * 5.0, to - d.orthogonal() * 5.0]), P.GOLD)


## Pixel portrait of whoever is speaking (scenes/ui/portraits.gd).
func _draw_portrait() -> void:
	if lines.is_empty():
		return
	Portraits.draw(portrait, lines[idx].speaker, Rect2(0, 0, 64, 64))

## The guides and their speech bubble: they slide in from their side (the speaker in front, the
## other half-behind, reacting), the bubble pops in with each line, its tail points at what's being
## explained (or at the speaker), the words type out while the speaker's mouth moves, and a little
## arrow blinks when the line is done. "Wei & Mei" lines: they both talk.
func _draw_bubble() -> void:
	if not guide_mode or lines.is_empty() or not visible:
		return
	var ci := bubble
	var e: float = 1.0 - pow(1.0 - clampf(say_t / 0.28, 0.0, 1.0), 3.0)
	var foot := Vector2((P.W - 56.0 * guide_u + (1.0 - e) * 90.0) if guide_right else (56.0 * guide_u - (1.0 - e) * 90.0), P.H + 6.0)
	var full: String = text_lbl.text
	var talking: bool = int(shown) < full.length()
	var mood: String = str(lines[idx].get("mood", "talk"))
	if talking and mood == "smile":
		mood = "talk"
	var who: String = str(lines[idx].speaker)
	var both: bool = who == Guides.BOTH
	var front: String = Guides.MEI if who == Guides.MEI else Guides.WEI
	var back: String = Guides.WEI if front == Guides.MEI else Guides.MEI
	var back_mood: String = str(lines[idx].get("other", "smile"))
	var bfoot: Vector2 = foot + Vector2((1.0 if guide_right else -1.0) * 24.0 * guide_u, -2.0 * guide_u)   # behind, towards the edge
	Guides.draw(ci, back, bfoot, guide_u * 0.92, mood if both else back_mood, say_t + 0.7, talking and both, not guide_right)
	Guides.draw(ci, front, foot, guide_u, mood, say_t, talking, guide_right)
	# The bubble pops in a little big, then settles.
	var k: float = clampf(line_t / 0.16, 0.0, 1.0)
	var sc: float = lerpf(0.82, 1.0, 1.0 - pow(1.0 - k, 3.0)) + 0.05 * sin(k * PI)
	var c: Vector2 = b_rect.get_center()
	ci.draw_set_transform(c - c * sc, 0.0, Vector2(sc, sc))
	var ink := Color("#1a1410")
	var paper := Color("#f8f0de")
	# The tail: from the bubble's edge towards the target (or the speaker's mouth).
	var aim: Vector2 = spot.get_center() if spot.size != Vector2.ZERO else foot + Vector2(0, -36.0 * guide_u)
	var base: Vector2 = Vector2(clampf(aim.x, b_rect.position.x + 14.0, b_rect.end.x - 14.0), clampf(aim.y, b_rect.position.y + 10.0, b_rect.end.y - 10.0))
	if b_rect.has_point(aim):
		base = c
	var dir: Vector2 = (aim - base).normalized() if aim.distance_to(base) > 1.0 else Vector2.DOWN
	var tip: Vector2 = base + dir * minf(34.0, maxf(10.0, aim.distance_to(base) - 6.0))
	var side: Vector2 = dir.orthogonal() * 6.0
	ci.draw_colored_polygon(PackedVector2Array([base + side * 1.4, tip + dir * 2.0, base - side * 1.4]), ink)
	Art.rbox(ci, b_rect, paper, ink, 6, 2)
	ci.draw_colored_polygon(PackedVector2Array([base + side - dir * 4.0, tip, base - side - dir * 4.0]), paper)
	# Her name tag.
	var font: Font = P.read_font()
	var fs: int = P.read_size()
	var tx: float = b_rect.position.x + 10.0
	for nm in ([Guides.WEI, Guides.MEI] if both else [front]):
		var label: String = str(nm).to_upper()
		var tw: float = P.font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 12.0
		var tag := Rect2(Vector2(tx, b_rect.position.y - 7), Vector2(tw, 12))
		Art.rbox(ci, tag, Guides.tag_col(nm), ink, 3, 1)
		ci.draw_string(P.font(), tag.position + Vector2(6, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)
		tx += tw + 4.0
	if is_key():   # a line that matters: a gold KEY tag beside the names
		var kw: float = P.font().get_string_size("KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10.0
		var kt := Rect2(Vector2(tx, b_rect.position.y - 7), Vector2(kw, 12))
		Art.rbox(ci, kt, P.GOLD, ink, 3, 1)
		ci.draw_string(P.font(), kt.position + Vector2(5, 9), "KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)
	# The words, typing out.
	var left: int = int(shown)
	var lh: float = font.get_height(fs) + 3.0
	var y: float = b_rect.position.y + 12.0 + font.get_ascent(fs)
	for ln in b_wrapped:
		var part: String = str(ln).substr(0, maxi(0, left))
		ci.draw_string(font, Vector2(b_rect.position.x + 12.0, y).round(), part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		left -= str(ln).length() + 1
		y += lh
	# Where you are in this talk ("2/3"), in plain text so it never looks like buttons; a
	# "DO THIS" line says so instead.
	if bool(lines[idx].get("todo", false)):
		ci.draw_string(P.font(), b_rect.position + Vector2(12.0, b_rect.size.y - 4.0), "TAP, THEN DO IT", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(ink, 0.45))
	elif lines.size() > 1:
		ci.draw_string(P.font(), b_rect.position + Vector2(12.0, b_rect.size.y - 4.0), "%d/%d  TAP" % [idx + 1, lines.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(ink, 0.45))
	if not talking and read_t < read_need():   # the reading pause: a small bar fills, then the arrow
		var bp := b_rect.end - Vector2(30, 9)
		ci.draw_rect(Rect2(bp, Vector2(20, 3)), Color(ink, 0.2))
		ci.draw_rect(Rect2(bp, Vector2(20.0 * clampf(read_t / read_need(), 0.0, 1.0), 3)), P.GOLD.darkened(0.2))
	elif not talking and fmod(say_t, 0.8) < 0.55:
		var ap := b_rect.end - Vector2(14, 10)
		ci.draw_colored_polygon(PackedVector2Array([ap, ap + Vector2(8, 0), ap + Vector2(4, 5)]), ink)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
