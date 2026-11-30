extends Control
## Story overlay: a procedural pixel portrait, the speaker's name and typewriter text.
## `say(lines, on_done)`; click, Space or Enter advances (or completes the current line).

const P := preload("res://scenes/ui/palette.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")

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
var page := 0             ## which page of a long line is showing
var pages: Array = [""]   ## the line, split to fit the box
var page_lines := 3       ## lines that fit in the text box
var shade: Control        ## the dimmed room; with a coach target it leaves a lit hole round it
var spot := Rect2()       ## the coach target (local), or a zero rect for none
var spot_t := 0.0
var panel_top := false    ## the box sits at the top when the target is low on the screen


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
		var cb := on_skip
		on_skip = Callable()
		visible = false
		on_done = Callable()
		if cb.is_valid():
			cb.call())
	panel.add_child(skip_btn)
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
	text_lbl.add_theme_constant_override("line_spacing", 3 if P.text_level == 1 else 0)   # Press Start sits tight
	var top: float = lerpf(22.0, 30.0, k)
	var th: float = ph - top - 16.0
	P.place(name_lbl, Vector2(82, 6))
	P.place(text_lbl, Vector2(82, top), Vector2(panel.size.x - 94, th))
	var lh: float = P.read_font().get_height(fs) + text_lbl.get_theme_constant("line_spacing")
	page_lines = maxi(1, int(th / lh))
	P.place(hint, Vector2(panel.size.x - 160, ph - 14), Vector2(152, 10))
	P.place(skip_btn, Vector2(panel.size.x - 96, 4), Vector2(88, 14))
	if visible and not lines.is_empty():
		_paginate()


func say(new_lines: Array, done: Callable = Callable()) -> void:
	if new_lines.is_empty():
		if done.is_valid():
			done.call()
		return
	lines = new_lines
	idx = 0
	on_done = done
	skip_btn.visible = on_skip.is_valid()
	_show_line()
	visible = true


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
	var top := spot.size != Vector2.ZERO and spot.get_center().y > P.H * 0.5
	if top != panel_top:
		panel_top = top
		relayout()
	shade.queue_redraw()
	_paginate()
	portrait.queue_redraw()


## Split the line into pages that fit the box (one page when it fits) and show the current one.
func _paginate() -> void:
	var font: Font = text_lbl.get_theme_font("font")
	var fs: int = text_lbl.get_theme_font_size("font_size")
	pages = split_pages(str(lines[idx].text), font, fs, text_lbl.size.x - 4.0, page_lines)
	page = mini(page, pages.size() - 1)
	text_lbl.text = pages[page]
	shown = 0.0
	text_lbl.visible_characters = 0
	hint.text = "more  >" if page + 1 < pages.size() else "click / space"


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
	shown += delta * 45.0
	text_lbl.visible_characters = int(shown)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		advance()
		get_viewport().set_input_as_handled()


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
		shade.draw_rect(Rect2(Vector2.ZERO, shade.size), Color(0, 0, 0, 0.45))
		return
	var a := 0.72
	var big := Rect2(Vector2.ZERO, shade.size)
	var h := Rect2(spot.position - o, spot.size)
	shade.draw_rect(Rect2(big.position, Vector2(big.size.x, h.position.y)), Color(0, 0, 0, a))
	shade.draw_rect(Rect2(Vector2(0, h.end.y), Vector2(big.size.x, big.size.y - h.end.y)), Color(0, 0, 0, a))
	shade.draw_rect(Rect2(Vector2(0, h.position.y), Vector2(h.position.x, h.size.y)), Color(0, 0, 0, a))
	shade.draw_rect(Rect2(Vector2(h.end.x, h.position.y), Vector2(big.size.x - h.end.x, h.size.y)), Color(0, 0, 0, a))
	var pulse := 0.5 + 0.5 * sin(spot_t * 5.0)
	shade.draw_rect(h.grow(1.0 + pulse * 2.0), Color(P.GOLD, 0.6 + 0.4 * pulse), false, 2.0)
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