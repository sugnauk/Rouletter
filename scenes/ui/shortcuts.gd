extends Control
## The shortcuts card (? or F1, or the left stick's click on a pad): every key and pad button
## for the screen you're on, then the ones that work anywhere. Any key, click or button closes it.

const P := preload("res://scenes/ui/palette.gd")
const Controls := preload("res://core/controls.gd")

var main
var panel: Panel
var title: Label
var body: RichTextLabel

## Per screen: [keyboard, pad, what it does(, action)] lines. "*" is everywhere. A row with an
## action shows what Options > Controls has bound to it (the first two are the defaults).
const SECTIONS := {
	"table": ["AT THE TABLE", [
		["Space", "X", "Spin (CONTINUE when the table is over)", "spin"],
		["E", "R3", "PRESS your luck, on a paid table (Space cashes out)", "press"],
		["Click a square", "A", "Bet a chip there (Shift: inside, Ctrl: outside)"],
		["Right-click", "B", "Pick the chips on a square back up"],
		["Z / Backspace", "LB / LT", "Undo the last bet", "undo"],
		["C", "RB", "Clear every bet", "clear"],
		["R", "Y", "REBET on or off", "rebet"],
		["1 2 3", "", "Lay a saved bet layout"],
		["Ctrl+1 2 3", "", "Save the bets on the felt as a layout"],
		["O", "", "Odds view: each bet's chance and payout", "odds"],
		["L", "", "The spin log", "log"],
		["Click a Trick", "A on a Trick", "Play it (from Night 3; single use)"],
	]],
	"shop": ["IN THE CAGE", [
		["Drag", "Hold A", "Buy: drop it in your rack, the bag or a lit spot on the felt"],
		["Ctrl+Z", "LB", "Undo the last buy, sale, move or placement"],
		["Right-click", "B", "Put back what you're holding"],
	]],
	"*": ["ANYWHERE", [
		["Esc", "START", "Menu (in a run) / back", "pause"],
		["Tab", "SELECT", "Your run: House Rules, felt and bag", "run_info"],
		["F", "RT", "Game speed", "speed"],
		["P", "", "Pin the card you're looking at", "pin"],
		["? / F1", "L3", "This card", "shortcuts"],
		["F2", "", "CRT filter on or off", "crt"],
		["F9", "", "Save a picture", "picture"],
		["F11 / Alt+Enter", "", "Full screen"],
		["", "Left stick", "Move the cursor (right stick scrolls)"],
	]],
}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(P.BG, 0.85)
	shade.position = Vector2(-4000, -4000)
	shade.size = Vector2(8640, 8360)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", P.box(P.PANEL, P.GOLD, 2))
	add_child(panel)
	title = P.label(panel, "SHORTCUTS", P.FONT_BIG, P.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.scroll_active = true
	body.fit_content = false
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_theme_font_override("normal_font", P.font())
	body.add_theme_font_override("bold_font", P.font())
	body.add_theme_color_override("default_color", P.CREAM)
	body.add_theme_constant_override("table_h_separation", 10)
	panel.add_child(body)
	relayout()


func relayout() -> void:
	var sz := Vector2(minf(P.W - 32.0, 440.0), minf(P.H - 32.0, 300.0))
	P.place(panel, ((Vector2(P.W, P.H) - sz) / 2.0).floor(), sz)
	P.place(title, Vector2(0, 8), Vector2(sz.x, 20))
	P.place(body, Vector2(12, 34), sz - Vector2(24, 46))
	body.add_theme_font_size_override("normal_font_size", P.label_size())
	body.add_theme_font_size_override("bold_font_size", P.label_size())


## The card's text for `screen` ("table", "shop", or anything else: just ANYWHERE).
static func text_for(screen: String, pad: bool) -> String:
	var out := ""
	for k in [screen, "*"]:
		if not SECTIONS.has(k):
			continue
		var sec: Array = SECTIONS[k]
		var rows := ""
		for row in sec[1]:
			var key: String = row[1] if pad else row[0]
			if row.size() > 3 and not Controls.keys.is_empty():
				key = Controls.pad_label(row[3]) if pad else Controls.key_label(row[3])
				if key == "-":
					key = ""
				elif row[3] == "shortcuts" and not pad:
					key = "? / " + key
			if key == "":
				continue
			rows += "[cell][color=#%s]%s[/color][/cell][cell]%s[/cell]" % [P.GOLD.to_html(false), key.to_upper(), row[2]]
		if rows == "":
			continue
		out += "[color=#%s]%s[/color]\n[table=2]%s[/table]\n\n" % [P.DIM.to_html(false), sec[0], rows]
	out += "[color=#%s]Any key or click closes this.[/color]" % P.DIM.to_html(false)
	return out


func open(screen: String, pad: bool) -> void:
	relayout()
	body.text = text_for(screen, pad)
	title.text = "CONTROLLER" if pad else "SHORTCUTS"
	visible = true


func close() -> void:
	visible = false


func _gui_input(e: InputEvent) -> void:
	if visible and ((e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)):
		close()
		accept_event()


func _input(e: InputEvent) -> void:
	if visible and ((e is InputEventKey and e.pressed and not e.echo) or (e is InputEventAction and e.pressed)):
		close()
		get_viewport().set_input_as_handled()
