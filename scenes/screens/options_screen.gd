extends Control
## Options: display and comfort settings, saved in the profile.

const P := preload("res://scenes/ui/palette.gd")

const ITEMS := [
	["crt", "CRT filter", "Scanlines and a soft vignette over the whole screen (F2 toggles it anywhere)."],
	["cb_marks", "Colour-blind aid", "A small cross on every red square of the felt, so red and black don't rely on colour alone."],
	["cards", "Loading cards", "The themed cards between screens. Off switches screens instantly."],
	["shake", "Screen shake", "Shake on big wins and busts."],
	["big_fx", "Big moments", "FULL: a throw that could pay the table leans in (the wheel grows, the room dims, a heartbeat), chips rain and rakes sweep, streaks warm the room. REDUCED keeps the count and the sounds, without the lean, the dimming or the slow motion."],
	["speed", "Game speed", "Normal takes its time. Fast is brisk. Fastest also cuts the wheel spin and the count short. The >> button at the table (or F) switches it."],
	["vibrate", "Vibration", "A little buzz on hits, big wins and placing chips, on phones: Android vibrates; iPhones (iOS 18+) give a light haptic tick instead."],
	["particles", "Particles", "How many coins, sparks and chips fly on a win. AUTO is MEDIUM on phones and the web, HIGH elsewhere. Drop it to LOW if a big spin stutters."],
	["motion", "Background motion", "The casino around you: drifting lights, people passing, smoke. On keeps it lively on the home screen and calm behind play; Calm keeps it calm everywhere; Off holds it still."],
	["tutorial", "Tutorial", "Rosa points out each part of the game the first time you meet it. Turning it back ON replays every lesson from the start."],
	["zoom_felt", "Tap-to-zoom felt", "Clicking the felt first zooms it in, so splits and corners are easy to hit. Always on for touch screens."],
]

const TEXT_ITEM := ["text_size", "Text size", "How big the reading text is: the story, Options, the Casebook, item cards and hints. MEDIUM is the default; SMALL fits the most, LARGE is easiest to read."]

var main
var buttons: Dictionary = {}
var rows: Array = []          ## each row's buttons, resized by relayout
var scroll: ScrollContainer
var list: VBoxContainer
var detail: Label
var reset_btn: Button
var reset_confirm := false
var fit_lbl: Button
var panel: Panel
var keys_lbl: Label
var back_btn
var credits_btn


func setup() -> void:
	P.place(P.label(self, "OPTIONS", P.FONT_BIG, P.GOLD), Vector2(16, 8))
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)
	for it in [TEXT_ITEM] + ITEMS:
		var b := P.button(list, "", _toggle.bind(it[0]), Vector2(260, 22))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.mouse_entered.connect(func(): _explain(it[2]))
		buttons[it[0]] = [b, it[1]]
		rows.append({"main": b})
	panel = Panel.new()
	add_child(panel)
	var dscroll := ScrollContainer.new()
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dscroll.name = "dscroll"
	panel.add_child(dscroll)
	detail = P.label(dscroll, "Tap or hover an option to see what it does.", P.FONT_SMALL, P.CREAM)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for v in [["music", "Music volume", "The lounge band (and its darker cousin at Enforcer tables)."], ["sfx", "Sound volume", "Chips, the wheel, coins and fanfares."]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		list.add_child(row)
		var minus := P.button(row, "-", _nudge.bind(v[0], -0.1), Vector2(24, 22))
		var lbl := P.button(row, "", func(): _explain(v[2]), Vector2(204, 22))
		lbl.mouse_entered.connect(func(): _explain(v[2]))
		minus.mouse_entered.connect(func(): _explain(v[2]))
		var plus := P.button(row, "+", _nudge.bind(v[0], 0.1), Vector2(24, 22))
		buttons[v[0]] = [lbl, v[1]]
		rows.append({"minus": minus, "main": lbl, "plus": plus})
	# Screen fit: for phone browsers that hide part of the page under their bars.
	var fit_tip := "Shrinks the game and pins it to the top of the screen. Use it if a phone browser cuts off the bottom (try 90%). On iPhone, Share > Add to Home Screen plays full screen."
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 4)
	list.add_child(frow)
	var fminus := P.button(frow, "-", _nudge_fit.bind(-1), Vector2(24, 22))
	fit_lbl = P.button(frow, "", func(): _explain(fit_tip), Vector2(204, 22))
	var fplus := P.button(frow, "+", _nudge_fit.bind(1), Vector2(24, 22))
	for c in [fminus, fit_lbl]:
		c.mouse_entered.connect(func(): _explain(fit_tip))
	rows.append({"minus": fminus, "main": fit_lbl, "plus": fplus})
	keys_lbl = P.label(self, "F11: fullscreen    Keys at the table: 1/2/3 chip size, Z undo, C clear, Space spin", P.FONT_SMALL, P.DIM)
	keys_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	back_btn = P.button(self, "Back", func(): main.close_options(), Vector2(80, 22))
	credits_btn = P.button(self, "Credits", func(): main.show_screen("credits"), Vector2(80, 22))
	reset_btn = P.button(self, "Reset progress", _reset, Vector2(140, 22))
	relayout(P.portrait)


func _explain(t: String) -> void:
	detail.text = t


## Landscape: the list on the left, the explanation on the right. Portrait: the explanation
## under the list, the buttons at the bottom. Large text (Options > Text size) makes the rows
## taller and the words 16px; the list scrolls when it runs out of room.
func relayout(tall: bool) -> void:
	var rh: float = lerpf(22.0, 30.0, P.text_k())
	var lw: float = 328.0 if tall else 268.0
	P.place(scroll, Vector2(16, 40), Vector2(lw, 330.0 if tall else 270.0))
	var bw: float = lw - 12.0
	var sb: float = lerpf(24.0, 30.0, P.text_k())
	for r in rows:
		for k in r:
			P.read_style(r[k])
			r[k].clip_text = k == "main"   # long labels stay inside the list
		if r.has("minus"):
			r.minus.custom_minimum_size = Vector2(sb, rh)
			r.plus.custom_minimum_size = Vector2(sb, rh)
			r.main.custom_minimum_size = Vector2(bw - 2.0 * (sb + 4.0), rh)
		else:
			r.main.custom_minimum_size = Vector2(bw, rh)
	P.read_style(detail)
	if tall:
		P.place(keys_lbl, Vector2(16, 376), Vector2(328, 30))
		P.place(panel, Vector2(16, 410), Vector2(328, 186))
		P.place(back_btn, Vector2(16, 606))
		P.place(credits_btn, Vector2(104, 606))
		P.place(reset_btn, Vector2(204, 606))
	else:
		P.place(panel, Vector2(292, 40), Vector2(332, 252))
		P.place(keys_lbl, Vector2(292, 298), Vector2(332, 24))
		P.place(back_btn, Vector2(16, 326))
		P.place(credits_btn, Vector2(104, 326))
		P.place(reset_btn, Vector2(484, 326))
	var ds: ScrollContainer = panel.get_node("dscroll")
	P.place(ds, Vector2(8, 8), panel.size - Vector2(16, 16))
	detail.custom_minimum_size = Vector2(panel.size.x - 28, 0)
	if main != null and visible:
		refresh()


func refresh() -> void:
	reset_confirm = false
	reset_btn.text = "Reset progress"
	reset_btn.visible = main.options_return == "" or main.options_return == "title"
	for k in buttons:
		var val = main.profile.settings.get(k, false)
		if k == "particles":
			buttons[k][0].text = "%s:  %s" % [buttons[k][1], ["AUTO", "LOW", "MEDIUM", "HIGH"][clampi(int(val) + 1, 0, 3)]]
		elif k == "motion":
			buttons[k][0].text = "%s:  %s" % [buttons[k][1], ["ON", "CALM", "OFF"][clampi(int(val), 0, 2)]]
		elif k == "speed":
			var sp: Dictionary = preload("res://core/profile.gd").SPEEDS[main.speed()]
			buttons[k][0].text = "%s:  %s  %s" % [buttons[k][1], sp.name.to_upper(), sp.label]
		elif k == "text_size":
			buttons[k][0].text = "%s:  %s" % [buttons[k][1], ["SMALL", "MEDIUM", "LARGE"][clampi(int(val), 0, 2)]]
		elif k == "big_fx":
			buttons[k][0].text = "%s:  %s" % [buttons[k][1], "FULL" if val else "REDUCED"]
		elif val is bool:
			buttons[k][0].text = "%s:  %s" % [buttons[k][1], "ON" if val else "OFF"]
		else:
			var bars := int(round(val * 10.0))
			buttons[k][0].text = "%s  %s" % [buttons[k][1], "|".repeat(bars) + ".".repeat(10 - bars)]
	var fit: float = float(main.profile.settings.get("fit", 1.0))
	fit_lbl.text = "Screen fit:  %s" % ("FULL" if fit >= 0.999 else "%d%%  (top)" % int(round(fit * 100.0)))


## Wipe Markers, unlocks, Feats, story and stats (options are kept). Two clicks.
func _reset() -> void:
	if not reset_confirm:
		reset_confirm = true
		reset_btn.text = "Really? Click again"
		detail.text = "This wipes your Markers, unlocks, Feats, story pages and stats, and any saved run. Your options are kept."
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
	var Profile := preload("res://core/profile.gd")
	var cur: float = float(main.profile.settings.get("fit", 1.0))
	main.set_option("fit", clampf(snappedf(cur + d * Profile.FIT_STEP, Profile.FIT_STEP), Profile.FIT_MIN, 1.0))
	Sfx.play("click")


func _toggle(key: String) -> void:
	for it in [TEXT_ITEM] + ITEMS:   # a tap shows what it does (touch screens can't hover)
		if it[0] == key:
			_explain(it[2])
	if key == "speed":
		main.cycle_speed()
		return
	if key == "particles":   # AUTO -> LOW -> MEDIUM -> HIGH -> AUTO
		Sfx.play("click")
		main.set_option("particles", (int(main.profile.settings.get("particles", -1)) + 2) % 4 - 1)
		return
	if key == "motion":
		Sfx.play("click")
		main.set_option("motion", (int(main.profile.settings.get("motion", 0)) + 1) % 3)
		return
	if key == "text_size":   # SMALL -> MEDIUM -> LARGE -> SMALL
		Sfx.play("click")
		main.set_option("text_size", (int(main.profile.settings.get("text_size", 1)) + 1) % 3)
		return
	Sfx.play("click")
	main.set_option(key, not main.profile.settings.get(key, false))
