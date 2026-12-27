extends Control
## Options: display and comfort settings, saved in the profile. Grouped into cards (Display,
## Gameplay, Effects, Sound); every choice is on show (a segmented row: the lit one is set).
## Landscape: two columns of cards with the explanation along the bottom. Portrait: one
## scrolling column, the explanation under it.

const P := preload("res://scenes/ui/palette.gd")
const Profile := preload("res://core/profile.gd")

## [key, name, explanation, choices] - choices: labels for an int setting, ["ON","OFF"] for a
## toggle (bool), "vol" for a volume, "fit" for Screen fit. "touch" rows only show on touch screens.
const SECTIONS := [
	["DISPLAY", [
		["lang", "Language", "The language of the menus and buttons. Chip, rule and story text is still in English for now.", ["EN", "FR", "DE", "ES", "IT"], "lang"],
		["theme", "Theme", "The colours of the menus, panels and buttons. SHOWTIME is bright and bold; NOIR is black and ivory with a touch of gold; BAIZE is club green; VELVET is oxblood and brass; CLASSIC is the old mahogany; IVORY is light. Picked at home it changes straight away; mid-run it switches once you're back home.", ["SHOWTIME", "NOIR", "BAIZE", "VELVET", "CLASSIC", "IVORY"]],
		["text_size", "Text size", "How big the text and buttons are everywhere: labels, prices, your rack and the Cage. MEDIUM is the default; SMALL fits the most, LARGE is easiest to read. On phones nothing goes below a readable size.", ["SMALL", "MEDIUM", "LARGE"]],
		["orientation", "Orientation", "AUTO turns with your phone. LANDSCAPE or PORTRAIT keeps that layout however you hold it: the game turns to stay upright in your hand.", ["AUTO", "LANDSCAPE", "PORTRAIT"], "touch"],
		["fit", "Screen fit", "Shrinks the game and pins it to the top of the screen. Use it if a phone browser cuts off the bottom (try 90%). On iPhone, Share > Add to Home Screen plays full screen.", "fit", "web"],
		["fullscreen", "Full screen", "ON fills the screen; OFF plays in a window you can resize. F11 or Alt+Enter switches it anywhere.", ["ON", "OFF"], "desktop"],
		["crt", "CRT filter", "Scanlines and a soft vignette over the whole screen (F2 toggles it anywhere).", ["ON", "OFF"]],
		["readable_font", "Readable font", "Swaps the pixel lettering of menus, labels and card text for Atkinson Hyperlegible, a typeface drawn so letters that look alike (b d p q, I l 1, O 0) stay apart. Easier for dyslexia and low vision. Titles and scores keep their pixel style.", ["ON", "OFF"]],
		["cb_marks", "Colour-blind aid", "A small cross on every red square of the felt, so red and black don't rely on colour alone.", ["ON", "OFF"]],
	]],
	["GAMEPLAY", [
		["speed", "Game speed", "NORMAL takes its time. FAST is brisk. FASTEST also cuts the wheel spin and the count short. The >> button at the table (or F) switches it.", ["NORMAL", "FAST", "FASTEST"]],
		["slot", "Save slot", "Three separate saves, each with its own Markers, unlocks, Feats, Casebook and run in progress (handy for sharing a computer). Switch at the home screen; your options travel with each slot.", ["1", "2", "3"], "home"],
		["tutorial", "Tutorial", "Uncle Wei and Auntie Mei point out each part of the game the first time you meet it. Turning it back ON replays every lesson from the start.", ["ON", "OFF"]],
		["instant_count", "Count", "ANIMATED counts a spin line by line. INSTANT shows the whole count at once and moves straight on (the tutorial still takes its time).", ["INSTANT", "ANIMATED"]],
		["cash_warn", "Cash warning", "Warns once a visit if you leave the Cage holding cash above the comps cap ($25) while something on the counter is affordable.", ["ON", "OFF"]],
		["comics", "Enforcer intros", "The first time you meet each Enforcer, a three-panel comic introduces them. Click or press any key to turn the page, or SKIP.", ["ON", "OFF"]],
		["hot_cold", "Hot & cold", "Marks the numbers that have landed most (HOT) and gone longest unseen (COLD) next to LAST NUMBERS. For show, like the boards in a real casino: every spin is independent, so it predicts nothing.", ["ON", "OFF"]],
		["zoom_felt", "Tap-to-zoom", "Clicking the felt first zooms it in, so splits and corners are easy to hit. Always on for touch screens.", ["ON", "OFF"]],
	]],
	["EFFECTS", [
		["big_fx", "Big moments", "FULL: a spin worth half the table's payment slows the wheel; one worth the whole payment leans in (the wheel grows, the room dims, a heartbeat), and chips rain. REDUCED keeps the count and the sounds, without the lean, the dimming or the slow motion.", ["FULL", "REDUCED"]],
		["spin_stage", "Spin view", "ROOM: every throw fills the screen with tonight's room and a big wheel, your scoring numbers ticked in gold. TABLE keeps the wheel beside the felt. FASTEST and INSTANT counts always stay at the table.", ["ROOM", "TABLE"]],
		["shake", "Screen shake", "Shake on big wins and busts.", ["ON", "OFF"]],
		["particles", "Particles", "How many coins, sparks and chips fly on a win. AUTO is MEDIUM on phones and the web, HIGH elsewhere. Drop it to LOW if a big spin stutters.", ["AUTO", "LOW", "MED", "HIGH"]],
		["motion", "Room motion", "The casino around you: drifting lights, people passing. ON keeps it lively on the home screen and calm behind play; CALM keeps it calm everywhere; OFF holds it still.", ["ON", "CALM", "OFF"]],
		["crowd", "Crowd", "A few onlookers stand behind the table: they lean in while a big spin is counted and jump when it pays the table. OFF clears them away.", ["ON", "OFF"]],
		["seasonal", "Seasonal", "Dresses the casino for the time of year: festive lights and snow in December, autumn leaves around Halloween, pink lights for Valentine's week.", ["ON", "OFF"]],
		["cards", "Loading cards", "The themed cards between screens. OFF switches screens instantly.", ["ON", "OFF"]],
		["vibrate", "Vibration", "A little buzz on hits, big wins and placing chips: Android vibrates; iPhones (iOS 18+) give a light haptic tick instead.", ["ON", "OFF"], "touch"],
	]],
	["SOUND", [
		["music", "Music", "The lounge band (and its darker cousin at Enforcer tables).", "vol"],
		["music_builds", "Music builds", "ON: at the table the band comes in layer by layer as your Take nears the payment (drums, then bass, then the tune), and drops back to the chords after a miss. OFF: the whole band plays all the time.", ["ON", "OFF"]],
		["sfx", "Sound", "Chips, the wheel, coins and fanfares.", "vol"],
		["voice", "Dealer voice", "The dealer calls the bets and the numbers, where the recorded lines are installed.", ["ON", "OFF"]],
	]],
]
const ControlsPage := preload("res://scenes/ui/controls_page.gd")
const Controls := preload("res://core/controls.gd")
## The default keys (the label under Gameplay shows what's bound now: keys_text()).
const KEYS_TEXT := "F11 full screen. F9 saves a picture. ? or F1 lists every key. At the table: Z undo, R rebet on/off, C clear, Space spin, O odds, 1-3 lay a saved layout (Ctrl+1-3 saves).\nController: stick moves the cursor, A click (hold to drag), B take back, X spin, Y rebet on/off, LB undo, RB clear, LT undo, RT speed, right stick scroll, L3 shortcuts, START menu."

var main
var show_touch := false   ## the touch-only rows (orientation, vibration); the smoke run can force them
var cards: Array = []     ## the section cards (PanelContainers), in order
var rows: Dictionary = {} ## key -> {box, name, segs: [Button], minus, plus, bar, val, def}
var col_a: ScrollContainer
var col_b: ScrollContainer
var list_a: VBoxContainer
var list_b: VBoxContainer
var detail: Label
var panel: Panel
var keys_lbl: Label
var controls_btn: Button
var controls_page
var reset_btn: Button
var reset_confirm := false
var back_btn
var credits_btn
var feedback_btn
## Where "Feedback" goes: a support page, a form or a mailto: link. Hidden while it's blank.
const FEEDBACK_URL := ""   # TODO(launch): your support URL (also on the Steam page)
var _tall := false


func setup() -> void:
	theme = P.mono_theme()   # monochrome: near-black, grey lines, white text, gold headings
	draw.connect(func(): P.mono_bg(self))
	show_touch = DisplayServer.is_touchscreen_available()
	P.place(P.label(self, "OPTIONS", P.FONT_BIG, P.GOLD), Vector2(16, 8))
	col_a = _column()
	list_a = col_a.get_child(0)
	col_b = _column()
	list_b = col_b.get_child(0)
	for sec in SECTIONS:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", P.box(P.MONO_PANEL, P.MONO_LINE, 1, 5))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		card.add_child(v)
		var head := P.label(v, sec[0], P.FONT_SMALL, P.GOLD)
		head.add_theme_font_override("font", P.title_font())
		for d in sec[1]:
			_row(v, d)
		if sec[0] == "GAMEPLAY":
			keys_lbl = P.label(v, KEYS_TEXT, P.FONT_SMALL, P.MONO_DIM)
			keys_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			controls_btn = P.button(v, "Remap controls", open_controls, Vector2(0, 20), P.FONT_SMALL)
			controls_btn.mouse_entered.connect(func(): _explain("Change the key or pad button for each action: spin, undo, clear, rebet, odds, the menu and more."))
		cards.append(card)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", P.box(P.MONO_PANEL, P.MONO_LINE, 1, 3))
	add_child(panel)
	var dscroll := ScrollContainer.new()
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dscroll.name = "dscroll"
	panel.add_child(dscroll)
	detail = P.label(dscroll, "Tap or hover an option to see what it does.", P.FONT_SMALL, P.MONO_TEXT)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	back_btn = P.button(self, "Back", func(): main.close_options(), Vector2(80, 22))
	credits_btn = P.button(self, "Credits", func(): main.show_screen("credits"), Vector2(80, 22))
	feedback_btn = P.button(self, "Feedback", func(): OS.shell_open(FEEDBACK_URL), Vector2(88, 22))
	feedback_btn.visible = FEEDBACK_URL != ""
	reset_btn = P.button(self, "Reset progress", _reset, Vector2(140, 22))
	controls_page = ControlsPage.new()
	controls_page.main = main
	controls_page.z_index = 5
	add_child(controls_page)
	controls_page.setup()
	relayout(P.portrait)


## Options > Controls: rebind each action for the keyboard and the pad.
func open_controls() -> void:
	Sfx.play("click")
	controls_page.main = main
	controls_page.open()





func _column() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var l := VBoxContainer.new()
	l.add_theme_constant_override("separation", 6)
	sc.add_child(l)
	return sc


## One setting: its name on the left (tap it to read what it does), its choices on the right.
func _row(parent: Control, d: Array) -> void:
	var box := BoxContainer.new()   # a row; Large text stands it on end (relayout)
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.mouse_entered.connect(func(): _explain(d[2]))
	parent.add_child(box)
	var name_lbl := P.label(box, d[1], P.FONT, P.MONO_TEXT)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	name_lbl.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			_explain(d[2]))
	var ctl := HBoxContainer.new()
	ctl.add_theme_constant_override("separation", 2)
	ctl.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(ctl)
	var r := {"box": box, "name": name_lbl, "ctl": ctl, "segs": [], "def": d}
	var kind = d[3]
	if kind is Array:
		for i in range(kind.size()):
			var b := P.button(ctl, kind[i], _choose.bind(d[0], i), Vector2(0, 20), P.FONT_SMALL)
			b.mouse_entered.connect(func(): _explain(d[2]))
			r.segs.append(b)
	else:
		r.minus = P.button(ctl, "-", (_nudge_fit.bind(-1) if kind == "fit" else _nudge.bind(d[0], -0.1)), Vector2(22, 20), P.FONT_SMALL)
		if kind == "vol":
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.max_value = 1.0
			bar.step = 0.0
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ctl.add_child(bar)
			r.bar = bar
		else:
			var val := P.label(ctl, "", P.FONT_SMALL, P.GOLD)
			val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			r.val = val
		r.plus = P.button(ctl, "+", (_nudge_fit.bind(1) if kind == "fit" else _nudge.bind(d[0], 0.1)), Vector2(22, 20), P.FONT_SMALL)
		for c in [r.minus, r.plus]:
			c.mouse_entered.connect(func(): _explain(d[2]))
	rows[d[0]] = r


func _explain(t: String) -> void:
	detail.text = t


## Landscape: Display and Gameplay on the left, Effects and Sound on the right, the explanation
## along the bottom. Portrait: all four cards in one scrolling column. Large text puts each
## setting's choices under its name.
func relayout(tall: bool) -> void:
	_tall = tall
	var large: bool = P.text_level >= 2
	var rh: float = [16.0, 17.0, 26.0][clampi(P.text_level, 0, 2)]
	var seg_font: int = 16 if large else P.FONT_SMALL
	for k in rows:
		var r: Dictionary = rows[k]
		P.read_style(r.name)
		r.box.vertical = large
		r.name.custom_minimum_size.y = rh if not large else 0.0
		for b in r.segs:
			b.add_theme_font_size_override("font_size", seg_font)
			b.custom_minimum_size = Vector2(0, rh)
		if r.has("minus"):
			for b in [r.minus, r.plus]:
				b.add_theme_font_size_override("font_size", seg_font)
				b.custom_minimum_size = Vector2(rh + 2.0, rh)
			if r.has("bar"):
				r.bar.custom_minimum_size = Vector2(96.0 if large else 72.0, 8.0)
			else:
				r.val.add_theme_font_size_override("font_size", seg_font)
				r.val.custom_minimum_size = Vector2(110.0 if large else 72.0, rh)
	keys_lbl.add_theme_font_size_override("font_size", P.FONT_SMALL)
	P.read_style(detail)
	# Put the cards in their columns.
	for c in cards:
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
	if tall:
		for c in cards:
			list_a.add_child(c)
		col_b.visible = false
		P.place(col_a, Vector2(16, 36), Vector2(328, 470))
		list_a.custom_minimum_size = Vector2(318, 0)
		P.place(panel, Vector2(16, 512), Vector2(328, 86))
		P.place(back_btn, Vector2(16, 606))
		P.place(credits_btn, Vector2(104, 606))
		P.place(feedback_btn, Vector2(192, 606))
		P.place(reset_btn, Vector2(204, 606))
	else:
		list_a.add_child(cards[0])
		list_a.add_child(cards[1])
		list_b.add_child(cards[2])
		list_b.add_child(cards[3])
		col_b.visible = true
		var ch: float = 250.0
		P.place(col_a, Vector2(16, 32), Vector2(300, ch))
		P.place(col_b, Vector2(324, 32), Vector2(300, ch))
		for l in [list_a, list_b]:
			l.custom_minimum_size = Vector2(290, 0)
		var dy: float = 32.0 + ch + 4.0
		P.place(panel, Vector2(16, dy), Vector2(608, 322.0 - dy))
		P.place(back_btn, Vector2(16, 328))
		P.place(credits_btn, Vector2(104, 328))
		P.place(feedback_btn, Vector2(192, 328))
		P.place(reset_btn, Vector2(484, 328))
	var ds: ScrollContainer = panel.get_node("dscroll")
	P.place(ds, Vector2(6, 4), panel.custom_minimum_size - Vector2(12, 8))
	detail.custom_minimum_size = Vector2(panel.custom_minimum_size.x - 24, 0)
	if controls_page != null:
		controls_page.relayout(tall)
	if main != null and visible:
		refresh()


func refresh() -> void:
	reset_confirm = false
	reset_btn.text = "Reset progress"
	reset_btn.visible = main.options_return == "" or main.options_return == "title"
	keys_lbl.text = Controls.keys_text(KEYS_TEXT)
	if controls_page.visible:
		controls_page.refresh()
	var s: Dictionary = main.profile.settings
	for k in rows:
		var r: Dictionary = rows[k]
		r.box.visible = r.def.size() < 5 or _row_shown(str(r.def[4]), k, s)
		var kind = r.def[3]
		if kind is Array:
			var on := _current(k, s)
			for i in range(r.segs.size()):
				_seg_style(r.segs[i], i == on)
		elif kind == "vol":
			r.bar.value = float(s.get(k, 0.5))
		else:
			var fit: float = float(s.get("fit", 1.0))
			r.val.text = "FULL" if fit >= 0.999 else "%d%%  TOP" % int(round(fit * 100.0))


## Rows for one kind of device: "touch" (phones), "desktop" (a window to manage), "web" (a
## phone browser's cut-off page; also shown wherever it's already been changed).
func _row_shown(tag: String, k: String, s: Dictionary) -> bool:
	var browser_or_phone := OS.has_feature("web") or OS.has_feature("mobile")
	match tag:
		"touch":
			return show_touch
		"desktop":
			return not browser_or_phone
		"web":
			return browser_or_phone or show_touch or float(s.get(k, 1.0)) < 0.999
		"lang":
			return preload("res://core/lang.gd").row_visible()
		"home":   # only away from a run
			return main == null or main.options_return in ["", "title"]
	return true


## Which choice is lit for a setting: the index into its labels (ON is 0, OFF is 1 for toggles).
func _current(k: String, s: Dictionary) -> int:
	if k == "slot":
		return main.save_slot() - 1
	if k == "speed":
		return main.speed()
	if k == "particles":   # -1 AUTO, 0 LOW .. 2 HIGH: shown from AUTO
		return clampi(int(s.get(k, -1)) + 1, 0, 3)
	if k == "theme":
		return maxi(0, P.THEME_ORDER.find(str(s.get(k, P.DEFAULT_THEME))))
	if k == "lang":
		return maxi(0, preload("res://core/lang.gd").CODES.find(preload("res://core/lang.gd").current()))
	if k == "fullscreen":   # what the window is now (F11, or a --windowed launch), not just the setting
		var m := get_window().mode
		return 0 if m == Window.MODE_FULLSCREEN or m == Window.MODE_EXCLUSIVE_FULLSCREEN else 1
	var v = s.get(k, Profile.DEFAULT_SETTINGS.get(k, 0))
	if v is bool:
		return 0 if v else 1
	return clampi(int(v), 0, 2)


## The lit choice: a solid gold face with dark letters; the others sit back.
func _seg_style(b: Button, on: bool) -> void:
	if on:
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, P.Chunk.make(Color("#ffb52e"), 2.0, 3))
		b.add_theme_color_override("font_color", P.K_WOOD_DARK)
		b.add_theme_color_override("font_hover_color", P.K_WOOD_DARK)
	else:
		for st in ["normal", "hover", "pressed"]:
			b.remove_theme_stylebox_override(st)
		b.add_theme_color_override("font_color", P.MONO_DIM)
		b.remove_theme_color_override("font_hover_color")
	b.set("accent", P.GOLD if on else P.MONO_DIM)


func _choose(key: String, i: int) -> void:
	for sec in SECTIONS:   # a tap shows what it does (touch screens can't hover)
		for d in sec[1]:
			if d[0] == key:
				_explain(d[2])
	Sfx.play("click")
	var cur = main.profile.settings.get(key, Profile.DEFAULT_SETTINGS.get(key, 0))
	if key == "slot":
		if i + 1 != main.save_slot():
			main.switch_slot(i + 1)
		return
	if key == "speed":
		while main.speed() != i:
			main.cycle_speed()
		refresh()
		return
	if key == "theme":
		if str(cur) != P.THEME_ORDER[i]:
			main.set_option(key, P.THEME_ORDER[i])
			if main.options_return in ["table", "shop"]:
				detail.text = "%s it is. It takes over when you're back at the home screen." % ["Showtime", "Noir", "Green Baize", "Velvet", "Classic", "Ivory"][i]
				refresh()
		return
	if key == "lang":
		main.set_option(key, preload("res://core/lang.gd").CODES[i])
		refresh()
		return
	if key == "particles":
		main.set_option(key, i - 1)
	elif cur is bool:
		main.set_option(key, i == 0)
	else:
		main.set_option(key, i)


## Wipe Markers, unlocks, Feats, story and stats (options are kept). Two clicks.
func _reset() -> void:
	if not reset_confirm:
		reset_confirm = true
		reset_btn.text = "Really? Click again"
		detail.text = "This wipes your Markers, unlocks, Feats and stats, and any saved run. Your options are kept."
		Sfx.play("lose")
		return
	main.reset_progress()
	reset_confirm = false
	reset_btn.text = "Progress reset"
	detail.text = "A clean slate. Mr. Vance doesn't remember you. Yet."


func _nudge(key: String, d: float) -> void:
	main.set_option(key, clampf(snappedf(main.profile.settings.get(key, 0.5) + d, 0.1), 0.0, 1.0))
	Sfx.play("click")


func _nudge_fit(d: int) -> void:
	var cur: float = float(main.profile.settings.get("fit", 1.0))
	main.set_option("fit", clampf(snappedf(cur + d * Profile.FIT_STEP, Profile.FIT_STEP), Profile.FIT_MIN, 1.0))
	Sfx.play("click")
