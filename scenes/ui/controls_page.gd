extends Control
## Options > Controls: every remappable action with its key and its pad button. Click a box,
## then press the new key (Esc cancels) or pad button (B cancels). A key or button that was
## already in use swaps over, so nothing is left without one. Saved in the profile at once.

const P := preload("res://scenes/ui/palette.gd")
const Controls := preload("res://core/controls.gd")

var main
var title: Label
var scroll: ScrollContainer
var grid: GridContainer
var hint: Label
var back_btn: Button
var reset_btn: Button
var key_btns := {}    ## action -> Button
var pad_btns := {}
var waiting := ""     ## the action being rebound ("" when none)
var waiting_pad := false
const HINT := "Click a box, then press the new key or pad button. Esc or B cancels. A clicks and B backs out on a pad; Esc always opens the menu; 1-3, Enter and F11 stay as they are."


func setup() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	draw.connect(func(): P.mono_bg(self))
	title = P.label(self, "CONTROLS", P.FONT_BIG, P.GOLD)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 2)
	scroll.add_child(grid)
	for head in ["", "KEYBOARD", "CONTROLLER"]:
		var h := P.label(grid, head, P.FONT_SMALL, P.GOLD)
		h.add_theme_font_override("font", P.title_font())
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for a in Controls.ACTIONS:
		var id: String = a[0]
		var n := P.label(grid, a[1], P.FONT, P.MONO_TEXT)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_btns[id] = P.button(grid, "", _start.bind(id, false), Vector2(0, 18), P.FONT_SMALL)
		pad_btns[id] = P.button(grid, "", _start.bind(id, true), Vector2(0, 18), P.FONT_SMALL)
	hint = P.label(self, HINT, P.FONT_SMALL, P.MONO_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	back_btn = P.button(self, "Back", close, Vector2(80, 22))
	reset_btn = P.button(self, "Reset to defaults", _reset, Vector2(150, 22))
	relayout(P.portrait)


func relayout(tall: bool) -> void:
	var w: float = 328.0 if tall else 608.0
	var bw: float = 96.0 if tall else 150.0
	P.place(title, Vector2(16, 8))
	var h: float = 360.0 if tall else 262.0
	P.place(scroll, Vector2(16, 34), Vector2(w, h))
	grid.custom_minimum_size = Vector2(w - 10.0, 0)
	for id in key_btns:
		key_btns[id].custom_minimum_size = Vector2(bw, 18)
		pad_btns[id].custom_minimum_size = Vector2(bw, 18)
	for c in grid.get_children():
		if c is Label and c.get_index() >= 3:   # the action names (not the column heads)
			P.read_style(c)
	var hy: float = 34.0 + h + 4.0
	P.place(hint, Vector2(16, hy), Vector2(w, (606.0 if tall else 324.0) - hy))
	var by: float = 606.0 if tall else 328.0
	P.place(back_btn, Vector2(16, by))
	P.place(reset_btn, Vector2(16.0 + w - 150.0, by))


func open() -> void:
	relayout(P.portrait)
	refresh()
	visible = true
	back_btn.grab_focus.call_deferred()


func close() -> void:
	_stop()
	visible = false


func refresh() -> void:
	for id in key_btns:
		key_btns[id].text = "PRESS A KEY" if waiting == id and not waiting_pad else Controls.key_label(id).to_upper()
		pad_btns[id].text = "PRESS A BUTTON" if waiting == id and waiting_pad else Controls.pad_label(id)
		for b in [key_btns[id], pad_btns[id]]:
			b.set("accent", P.GOLD if b.text.begins_with("PRESS") else P.MONO_DIM)
			b.add_theme_color_override("font_color", P.GOLD if b.text.begins_with("PRESS") else P.MONO_TEXT)


func _start(id: String, on_pad: bool) -> void:
	Sfx.play("click")
	waiting = id
	waiting_pad = on_pad
	Controls.capturing = true
	Controls.on_pad_capture = _got_pad
	hint.text = ("Press a pad button for %s (B cancels)." if on_pad else "Press a key for %s (Esc cancels).") % Controls.info(id)[1].to_upper()
	refresh()


func _stop() -> void:
	waiting = ""
	Controls.capturing = false
	Controls.on_pad_capture = Callable()
	hint.text = HINT
	refresh()


## While a key box waits, keys go to it and nowhere else.
func _input(e: InputEvent) -> void:
	if not visible or waiting == "" or not (e is InputEventKey and e.pressed and not e.echo):
		return
	get_viewport().set_input_as_handled()
	if waiting_pad:
		if e.keycode == KEY_ESCAPE:
			_stop()
		return
	if e.keycode == KEY_ESCAPE:
		_stop()
		return
	var code: int = e.keycode
	if not Controls.can_bind_key(code):
		hint.text = "%s stays as it is. Pick another key (Esc cancels)." % Controls.key_name(code)
		Sfx.play("lose")
		return
	bind_key(waiting, code)


## A pad button while a box waits ("" is B: cancel). A key box takes no button.
func _got_pad(b: String) -> void:
	if b == "" or not waiting_pad:
		_stop()
		return
	bind_pad(waiting, b)


func bind_key(id: String, code: int) -> void:
	var other := Controls.bind_key(id, code)
	_saved(id, other)


func bind_pad(id: String, b: String) -> void:
	var other := Controls.bind_pad(id, b)
	_saved(id, other)


func _saved(id: String, other: String) -> void:
	Sfx.play("click")
	if main != null:
		main.set_option("controls", Controls.overrides())
	_stop()
	if other != "":
		hint.text = "%s swapped with %s." % [Controls.info(id)[1], Controls.info(other)[1]]


func _reset() -> void:
	Controls.reset()
	if main != null:
		main.set_option("controls", {})
	_stop()
	hint.text = "Every key and button is back to its default."


func _unhandled_input(e: InputEvent) -> void:
	if visible and waiting == "" and ((e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE) or Controls.action_of(e) == "pause"):
		close()
		get_viewport().set_input_as_handled()
