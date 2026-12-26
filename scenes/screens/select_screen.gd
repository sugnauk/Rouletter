extends Control
## Wheel select: one wheel at a time, shown in full, with < > to browse (or the arrow keys).
## The wheels are the starting "gamblers"; locked ones can be browsed but not dealt.

const P := preload("res://scenes/ui/palette.gd")
const Puzzles := preload("res://core/puzzles.gd")
const Board := preload("res://core/board.gd")
const Wheels := preload("res://core/wheels.gd")
const Content := preload("res://core/content.gd")
const WheelView := preload("res://scenes/ui/wheel_view.gd")
const Art := preload("res://scenes/ui/art.gd")
const RunState := preload("res://core/run_state.gd")

var main
var selected := "french"
var wheel_view
var lock_lbl: Label
var index_lbl: Label
var mastery_view: Control   ## MASTERY: one star per marker grade, lit up to the best grade won on this wheel
var dots: Control
var name_lbl: Label
var desc_lbl: Label
var style_lbl: Label
var stat_lbl: Label
var go_btn   ## a pulsing marquee (scenes/ui/marquee_button.gd)
var act_btn: Button
var acts := 1
var grade := 0
var grade_box: HBoxContainer   ## (kept for layout code; the difficulty panel replaces it)
var grade_lbl: Button
var diff_panel: Panel           ## DIFFICULTY: the grade ladder, its name and what it adds
var diff_ladder: Control
var diff_name: Label
var diff_info: Label
var diff_arrows: Array = []
var mode := ""             ## "" standard, "weekly", "daily", or a Content.CHALLENGES id
var kit := ""              ## the run mode: "" standard, or a Content.STARTERS id
var mode_btn: Button
var kit_btn: Button
var seed_edit: LineEdit
var seed_lbl: Label
var browse: Array = []
var puzzle_i := 0           ## PUZZLE NIGHTS: which puzzle
var ch_level := 0          ## challenge level (0 = I); each adds two marker grades
var level_btn: Button     ## the < > buttons (hidden when a mode fixes the wheel)
var panel: Panel
var back_btn


func setup() -> void:
	P.place(P.label(self, "CHOOSE YOUR WHEEL", P.FONT_BIG, P.GOLD), Vector2(16, 10))
	P.place(P.label(self, "Every wheel is honest. They just aren't the same wheel.", P.FONT_SMALL, P.DIM), Vector2(16, 30))
	# The wheel, big, between the browse arrows.
	wheel_view = WheelView.new()
	wheel_view.idle_spin = true
	wheel_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(wheel_view, Vector2(58, 48), Vector2(232, 232))
	add_child(wheel_view)
	var prev := P.button(self, "<", func(): _step(-1), Vector2(34, 64), P.FONT_BIG)
	P.place(prev, Vector2(16, 132))
	var next := P.button(self, ">", func(): _step(1), Vector2(34, 64), P.FONT_BIG)
	P.place(next, Vector2(298, 132))
	browse = [prev, next]
	# Run mode (standard / weekly / named challenges), starting kit, and an optional seed.
	mode_btn = P.button(self, "", func(): _cycle_mode(1), Vector2(138, 16), P.FONT_SMALL)
	P.place(mode_btn, Vector2(344, 4))
	kit_btn = P.button(self, "", func(): _cycle_kit(1), Vector2(138, 16), P.FONT_SMALL)
	P.place(kit_btn, Vector2(486, 4))
	seed_lbl = P.label(self, "SEED", P.FONT_SMALL, P.DIM)
	P.place(seed_lbl, Vector2(344, 28))
	seed_edit = LineEdit.new()
	seed_edit.placeholder_text = "random"
	seed_edit.max_length = 24
	seed_edit.add_theme_font_override("font", P.font())
	seed_edit.add_theme_font_size_override("font_size", P.FONT_SMALL)
	for st in ["normal", "focus", "read_only"]:
		var sb: StyleBoxFlat = P.box(P.PANEL, P.GOLD if st == "focus" else P.LINE, 1)
		sb.content_margin_top = 1
		sb.content_margin_bottom = 1
		sb.content_margin_left = 4
		seed_edit.add_theme_stylebox_override(st, sb)
	seed_edit.add_theme_color_override("font_color", P.CREAM)
	seed_edit.add_theme_color_override("font_placeholder_color", P.DIM)
	seed_edit.text_changed.connect(func(t):
		if _apply_run_code(t) or mode in ["weekly", "daily"]:
			refresh())
	P.place(seed_edit, Vector2(374, 23), Vector2(110, 14))
	add_child(seed_edit)
	lock_lbl = P.label(self, "", P.FONT, P.DANGER)
	lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	P.place(lock_lbl, Vector2(16, 286), Vector2(316, 14))
	dots = Control.new()
	P.place(dots, Vector2(16, 304), Vector2(316, 8))
	dots.draw.connect(_draw_dots)
	add_child(dots)
	# Details on the right.
	panel = Panel.new()
	P.place(panel, Vector2(344, 50), Vector2(280, 262))
	add_child(panel)
	index_lbl = P.label(panel, "", P.FONT_SMALL, P.DIM)
	P.place(index_lbl, Vector2(8, 6))
	mastery_view = Control.new()   # a star for every grade won on this wheel, top right of the panel
	mastery_view.mouse_filter = Control.MOUSE_FILTER_PASS
	mastery_view.draw.connect(_draw_mastery)
	panel.add_child(mastery_view)
	name_lbl = P.label(panel, "", P.FONT_BIG, P.GOLD)
	P.place(name_lbl, Vector2(8, 18))
	style_lbl = P.label(panel, "", P.FONT_SMALL, P.CYAN)
	style_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(style_lbl, Vector2(8, 42), Vector2(264, 12))
	desc_lbl = P.label(panel, "", P.FONT, P.CREAM)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(desc_lbl, Vector2(8, 56), Vector2(264, 100))
	stat_lbl = P.label(panel, "", P.FONT_SMALL, P.DIM)
	stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(stat_lbl, Vector2(8, 160), Vector2(264, 100))
	go_btn = P.button(self, "DEAL ME IN", _deal, Vector2(120, 24))
	P.gold_button(go_btn, true)
	go_btn.pulse = true
	act_btn = P.button(self, "", _toggle_act, Vector2(166, 24))
	P.place(act_btn, Vector2(334, 322))
	level_btn = P.button(self, "", func():
		if mode == "puzzle":
			puzzle_i = (puzzle_i + 1) % Puzzles.PUZZLES.size()
			Sfx.play("click")
			refresh()
			return
		var top: int = mini(int(main.profile.challenge_level.get(mode, 0)), Content.CHALLENGE_LEVELS - 1)
		ch_level = (ch_level + 1) % (top + 1)
		Sfx.play("click")
		refresh(), Vector2(180, 24), P.FONT_SMALL)
	P.place(level_btn, Vector2(126, 322))
	# Marker grade (difficulty): its own panel, always on show, so the choice is front and centre.
	grade_box = HBoxContainer.new()
	grade_box.visible = false
	add_child(grade_box)
	grade_lbl = P.button(grade_box, "", func(): pass, Vector2(10, 10), P.FONT_SMALL)
	diff_panel = Panel.new()
	add_child(diff_panel)
	var dh := P.label(diff_panel, "DIFFICULTY", P.FONT_SMALL, P.GOLD)
	P.place(dh, Vector2(8, 5))
	diff_ladder = Control.new()
	diff_ladder.draw.connect(_draw_ladder)
	diff_ladder.gui_input.connect(_ladder_input)
	diff_panel.add_child(diff_ladder)
	diff_name = P.label(diff_panel, "", P.FONT_BIG)
	diff_info = P.label(diff_panel, "", P.FONT_SMALL, P.CREAM)
	diff_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diff_info.add_theme_constant_override("line_spacing", -1)   # three lines have to fit
	for d in [-1, 1]:
		var b := P.button(diff_panel, "<" if d < 0 else ">", func(): _grade(d), Vector2(22, 22))
		diff_arrows.append(b)
	P.place(go_btn, Vector2(504, 322))
	back_btn = P.button(self, "Back", func(): main.show_screen("title"), Vector2(80, 24))
	P.place(back_btn, Vector2(16, 322))
	relayout(P.portrait)


## Portrait: the same selector, stacked: modes, the wheel between its arrows, the details,
## then grade / act / DEAL ME IN at the bottom.
func relayout(tall: bool) -> void:
	if tall:
		P.place(mode_btn, Vector2(16, 44))
		P.place(kit_btn, Vector2(206, 44))
		P.place(seed_lbl, Vector2(16, 66))
		P.place(seed_edit, Vector2(46, 62), Vector2(110, 14))
		P.place(wheel_view, Vector2(85, 80), Vector2(190, 190))
		P.place(browse[0], Vector2(16, 143))
		P.place(browse[1], Vector2(310, 143))
		P.place(lock_lbl, Vector2(16, 272), Vector2(328, 14))
		P.place(dots, Vector2(16, 286), Vector2(328, 8))
		P.place(panel, Vector2(16, 298), Vector2(328, 206))
		for l in [style_lbl, desc_lbl, stat_lbl]:
			l.size.x = 312
			l.custom_minimum_size.x = 312
		P.place(desc_lbl, Vector2(8, 56), Vector2(312, 74))
		P.place(stat_lbl, Vector2(8, 132), Vector2(312, 72))
		_place_diff(Rect2(16, 510, 328, 70))
		P.place(level_btn, Vector2(16, 586))
		P.place(act_btn, Vector2(16, 586))
		P.place(go_btn, Vector2(224, 586))
		P.place(back_btn, Vector2(16, 614))
	else:
		P.place(mode_btn, Vector2(344, 4))
		P.place(kit_btn, Vector2(486, 4))
		# The seed row sits under the mode/kit buttons, spanning the same width as the wheel panel,
		# with its label centred on the field.
		var sy: float = mode_btn.position.y + maxf(mode_btn.size.y, mode_btn.get_combined_minimum_size().y) + 3.0
		var lh: float = seed_lbl.get_combined_minimum_size().y
		P.place(seed_edit, Vector2(374, sy), Vector2(250, 14))
		P.place(seed_lbl, Vector2(344, sy + round((14.0 - lh) / 2.0)))
		P.place(wheel_view, Vector2(58, 48), Vector2(232, 232))
		P.place(browse[0], Vector2(16, 132))
		P.place(browse[1], Vector2(298, 132))
		P.place(lock_lbl, Vector2(16, 286), Vector2(316, 14))
		P.place(dots, Vector2(16, 304), Vector2(316, 8))
		P.place(panel, Vector2(344, 46), Vector2(280, 184))
		P.place(style_lbl, Vector2(8, 42), Vector2(264, 12))
		P.place(desc_lbl, Vector2(8, 56), Vector2(264, 74))
		P.place(stat_lbl, Vector2(8, 132), Vector2(264, 72))
		_place_diff(Rect2(344, 234, 280, 84))
		P.place(level_btn, Vector2(126, 322))
		P.place(act_btn, Vector2(334, 322))
		P.place(go_btn, Vector2(504, 322))
		P.place(back_btn, Vector2(16, 322))
	dots.queue_redraw()
	_flow()


## The wheel panel's words, stacked to their real heights: the style line, the story, then the
## facts. When they'd run past the panel, the story and facts shrink together (down to 8px).
func _flow() -> void:
	if panel == null:
		return
	var w: float = panel.size.x - 16.0
	for l in [style_lbl, desc_lbl, stat_lbl]:
		l.custom_minimum_size = Vector2(w, 0)
		l.size = Vector2(w, l.size.y)
	var top: float = 42.0
	var room: float = panel.size.y - top - 6.0
	var big: int = P.label_size()
	var small: int = maxi(P.FONT_SMALL, mini(big, 10))
	var hs: float = 0.0 if style_lbl.text == "" else P.label_h(style_lbl)
	while true:
		desc_lbl.add_theme_font_size_override("font_size", big)
		stat_lbl.add_theme_font_size_override("font_size", small)
		if hs + 2.0 + P.label_h(desc_lbl) + 6.0 + P.label_h(stat_lbl) <= room or (big <= 8 and small <= 8):
			break
		big = maxi(8, big - 1)
		small = maxi(8, small - 1)
	var y: float = top
	P.place(style_lbl, Vector2(8, y), Vector2(w, maxf(hs, 1.0)))
	y += hs + (2.0 if hs > 0.0 else 0.0)
	var hd: float = P.label_h(desc_lbl)
	P.place(desc_lbl, Vector2(8, y), Vector2(w, hd))
	y += hd + 6.0
	P.place(stat_lbl, Vector2(8, y), Vector2(w, maxf(1.0, panel.size.y - y - 4.0)))
	if diff_info != null:
		P.fit_label(diff_info)


## A run code pasted into the SEED box (EU-G2-48213) sets the wheel, grade, length and kit to
## match, as far as this profile has them; what's missing is said in the lock line.
var code_note := ""


func _apply_run_code(text: String) -> bool:
	var rc: Dictionary = RunState.read_run_code(text)
	code_note = ""
	if rc.is_empty():
		return false
	mode = ""
	selected = rc.wheel
	acts = rc.acts
	var top: int = main.profile.max_grade()
	grade = mini(rc.grade, top)
	if rc.grade > top:
		code_note = "That code is grade %d: you can play up to grade %d so far." % [rc.grade + 1, top + 1]
	kit = rc.kit if rc.kit == "" or main.profile.is_unlocked(rc.kit) else ""
	if rc.kit != "" and kit == "":
		code_note = "That code uses %s, which you haven't unlocked yet." % Content.STARTERS[rc.kit].name
	return true


func _deal() -> void:
	var rc: Dictionary = RunState.read_run_code(seed_edit.text)
	var opts := {"seed": rc.seed if not rc.is_empty() else RunState.parse_seed(seed_edit.text), "starter": kit if mode == "" else ""}
	if mode in ["weekly", "daily"]:
		var w: Dictionary = _preset()
		opts = {"seed": w.seed, "weekly": w.id}
		if w.has("mod"):   # the Daily's twist
			opts.starter = w.mod
		main.start_run(w.wheel, 1, w.grade, opts)
	elif mode == "puzzle":
		var pz: Dictionary = Puzzles.PUZZLES[puzzle_i]
		main.start_run(pz.wheel, 1, 0, {"puzzle": pz.id})
	elif mode != "":
		opts.challenge = mode
		main.start_run(selected, 1, ch_level * 2, opts)
	else:
		main.start_run(selected, acts, grade, opts)


func _modes() -> Array:
	return [""] + ["daily", "weekly"] + Content.CHALLENGES.keys() + ["puzzle"]


## The Weekly's or the Daily's fixed run (same wheel, seed and grade for everyone).
func _preset() -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	return RunState.daily_preset(now) if mode == "daily" else RunState.weekly_preset(now)


func _cycle_mode(d: int) -> void:
	var ms := _modes()
	mode = ms[(ms.find(mode) + d + ms.size()) % ms.size()]
	if mode in ["weekly", "daily"]:
		selected = _preset().wheel
	elif mode == "puzzle":
		selected = str(Puzzles.PUZZLES[puzzle_i].wheel)
	elif mode != "":
		selected = Content.CHALLENGES[mode].wheel
	Sfx.play("click")
	refresh()


func _cycle_kit(d: int) -> void:
	var ks := [""]
	for k in Content.STARTERS:
		if main.profile.is_unlocked(k):
			ks.append(k)
	kit = ks[(ks.find(kit) + d + ks.size()) % ks.size()]
	Sfx.play("click")
	refresh()


func _grade(d: int) -> void:
	grade = clampi(grade + d, 0, main.profile.max_grade())
	Sfx.play("click")
	refresh()


func _toggle_act() -> void:
	acts = acts % 2 + 1   # every run plays on once its marker is paid, so there's no separate Endless
	Sfx.play("click")
	refresh()


## Browse to the previous/next wheel.
func _step(d: int) -> void:
	if mode != "":
		return
	var i: int = Wheels.ORDER.find(selected)
	selected = Wheels.ORDER[(i + d + Wheels.ORDER.size()) % Wheels.ORDER.size()]
	Sfx.play("click")
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or main.dialogue.is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT:
			_step(-1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT:
			_step(1)
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and not go_btn.disabled and not seed_edit.has_focus():
			_deal()
			get_viewport().set_input_as_handled()


## The difficulty panel inside `r`: title, the ladder of grades between two arrows, the grade's
## name in its heat colour, and what it adds (the goal's size and every twist so far).
func _place_diff(r: Rect2) -> void:
	P.place(diff_panel, r.position, r.size)
	var n: int = Content.GRADES.size()
	var lw: float = n * 14.0
	# The arrows grow with the text size; the ladder centres on them and the grade's name starts
	# below them, so the three never overlap.
	var ah: float = maxf(18.0, diff_arrows[0].get_combined_minimum_size().y)
	P.place(diff_arrows[0], Vector2(r.size.x - lw - 58, 2), Vector2(22, ah))
	P.place(diff_ladder, Vector2(r.size.x - lw - 32, 2 + round((ah - 14.0) / 2.0)), Vector2(lw, 14))
	P.place(diff_arrows[1], Vector2(r.size.x - 30, 2), Vector2(22, ah))
	P.place(diff_name, Vector2(8, ah + 2), Vector2(r.size.x - 16, 12))
	var iy: float = ah + 18.0   # the name's glyphs end ~14px below its top
	P.place(diff_info, Vector2(8, iy), Vector2(r.size.x - 16, r.size.y - iy - 2))
	P.fit_label(diff_info)


## Heat for a grade: green at the House Marker, through gold, to red at Vance's own.
static func grade_colour(g: int) -> Color:
	var k: float = float(g) / maxf(1.0, Content.GRADES.size() - 1)
	return P.GOOD.lerp(P.GOLD, k * 2.0) if k < 0.5 else P.GOLD.lerp(P.DANGER, (k - 0.5) * 2.0)


func _draw_ladder() -> void:
	if main == null:
		return
	var top: int = main.profile.max_grade()
	var fixed: bool = mode != ""
	var cur: int = _shown_grade()
	for g in range(Content.GRADES.size()):
		var r := Rect2(g * 14.0 + 1, 1, 12, 12)
		var col := grade_colour(g)
		if g > top and not (fixed and g == cur):   # not earned yet: a dark tile with a lock pip
			Art.rbox(diff_ladder, r, P.PANEL.darkened(0.3) if not P.LIGHT else P.PANEL_HI, P.LINE.darkened(0.6), 2)
			diff_ladder.draw_rect(Rect2(r.position + Vector2(5, 5), Vector2(2, 3)), P.DIM.darkened(0.3))
			continue
		Art.rbox(diff_ladder, r, col.darkened(0.55 if g > cur else 0.1), col if g <= cur else col.darkened(0.3), 2)
		if g == cur:
			Art.rbox(diff_ladder, r.grow(1), Color(0, 0, 0, 0), P.CREAM, 3)
		var t := str(g + 1)
		diff_ladder.draw_string(P.font(), r.position + Vector2(4, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.BLACK if g <= cur else P.DIM)


func _ladder_input(e: InputEvent) -> void:
	if mode != "":
		return
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		var g: int = int(e.position.x / 14.0)
		if g >= 0 and g <= main.profile.max_grade() and g != grade:
			grade = g
			Sfx.play("click")
			refresh()


## The grade this run will be played at (challenges, the Daily and the Weekly fix their own).
func _shown_grade() -> int:
	if mode in ["weekly", "daily"]:
		return int(_preset().grade)
	if mode != "":
		return ch_level * 2
	return grade


func _refresh_diff() -> void:
	var prof = main.profile
	var g: int = _shown_grade()
	var col := grade_colour(g)
	diff_name.text = "GRADE %d  %s" % [g + 1, Content.GRADES[g].name.to_upper()]
	diff_name.add_theme_color_override("font_color", col)
	diff_name.add_theme_font_size_override("font_size", 8 if P.portrait else 8)
	diff_name.add_theme_font_override("font", P.title_font())
	var face: float = Content.big_round(Content.GOAL_ACT1 * (1.0 + Content.GOAL_GRADE_STEP * g) * float(Wheels.get_def(selected).get("goal", 1.0)))
	var tw := []
	for k in range(1, g + 1):
		tw.append(Content.GRADES[k].name)
	var info := "Goal: %s Take." % P.num(face)
	if g > 0:
		info += "  " + Content.GRADES[g].desc
	if g > 1:
		info += "  Also: " + ", ".join(tw.slice(0, tw.size() - 1)) + "."
	if mode == "" and g == prof.max_grade() and g < Content.GRADES.size() - 1:
		info += "  Win at this grade to open Grade %d." % (g + 2)
	diff_info.text = info
	P.fit_label(diff_info)
	for b in diff_arrows:
		b.visible = mode == ""
	diff_arrows[0].disabled = grade <= 0
	diff_arrows[1].disabled = grade >= prof.max_grade()
	diff_ladder.queue_redraw()


## One dot per wheel; the current one is gold, locked ones are dim.
const STAR_STEP := 9.0


## A 7px pixel star (a plus with filled corners) at `c`.
static func draw_star(ci: CanvasItem, c: Vector2, col: Color, lit: bool = true) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a: float = -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (4.2 if i % 2 == 0 else 1.8))
	if lit:
		ci.draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		ci.draw_polyline(pts, col, 1.0)


func _draw_mastery() -> void:
	if main == null:
		return
	var best: int = main.profile.wheel_mastery(selected)
	var n: int = Content.GRADES.size()
	for g in range(n):
		var c := Vector2(mastery_view.size.x - 4.0 - (n - 1 - g) * STAR_STEP, mastery_view.size.y / 2.0)
		if g <= best:
			draw_star(mastery_view, c + Vector2(0, 1), Color(0, 0, 0, 0.5))
			draw_star(mastery_view, c, grade_colour(g))
		else:
			draw_star(mastery_view, c, Color(P.DIM, 0.6), false)


func _place_mastery() -> void:
	var n: int = Content.GRADES.size()
	var w: float = n * STAR_STEP + 2.0
	var h: float = maxf(10.0, index_lbl.get_combined_minimum_size().y)
	P.place(mastery_view, Vector2(panel.size.x - 8.0 - w, 6), Vector2(w, h))
	var best: int = main.profile.wheel_mastery(selected) if main != null else -1
	mastery_view.tooltip_text = ("Mastery: you've won here at every grade up to %d (%s)." % [best + 1, Content.GRADES[best].name] if best >= 0 \
		else "Mastery: win a run on this wheel to light its first star; each harder grade won lights another.")
	mastery_view.queue_redraw()


func _draw_dots() -> void:
	var n: int = Wheels.ORDER.size()
	var x0: float = dots.size.x / 2.0 - (n - 1) * 6.0
	for i in range(n):
		var id: String = Wheels.ORDER[i]
		var col: Color = P.GOLD if id == selected else (P.CREAM if main.profile.is_unlocked(id) else P.DIM.darkened(0.4))
		dots.draw_circle(Vector2(x0 + i * 12.0, 4), 3.0 if id == selected else 2.0, col, true, -1.0, false)
		if main.profile.wheel_mastery(id) >= 0:   # a wheel you've beaten wears a ring
			dots.draw_arc(Vector2(x0 + i * 12.0, 4), 4.5, 0.0, TAU, 16, Color(P.GOLD, 0.8), 1.0, false)


func refresh() -> void:
	var prof = main.profile
	grade = clampi(grade, 0, prof.max_grade())
	grade_lbl.text = "GRADE %d: %s" % [grade + 1, Content.GRADES[grade].name.to_upper()]
	if not prof.act2_unlocked():
		acts = 1
	act_btn.visible = prof.act2_unlocked()
	if acts == 3:
		acts = 1
	act_btn.text = ["ACT I: THE FLOOR", "ACT II: FLOOR ABOVE"][acts - 1]
	var fixed: bool = mode != ""
	if not main.profile.is_unlocked(kit):
		kit = ""
	mode_btn.text = "MODE: " + ("STANDARD" if mode == "" else (mode.to_upper() if mode in ["weekly", "daily"] else ("PUZZLES" if mode == "puzzle" else Content.CHALLENGES[mode].name.to_upper())))
	if mode == "puzzle":
		puzzle_i = clampi(puzzle_i, 0, Puzzles.PUZZLES.size() - 1)
		selected = str(Puzzles.PUZZLES[puzzle_i].wheel)
	kit_btn.text = "RUN MODE: " + ("STANDARD" if kit == "" else Content.STARTERS[kit].name.to_upper())
	kit_btn.visible = mode == "" and Content.STARTERS.keys().any(func(k): return prof.is_unlocked(k))
	if not P.portrait:   # alone, MODE spans the panel's width like the seed row under it
		mode_btn.custom_minimum_size.x = 138.0 if kit_btn.visible else 280.0
		mode_btn.size.x = mode_btn.custom_minimum_size.x
	var shared: bool = mode in ["weekly", "daily"]
	seed_lbl.text = "CODE" if shared else "SEED"
	seed_edit.placeholder_text = "a friend's code" if shared else "random"
	var is_ch: bool = mode != "" and not shared and mode != "puzzle"
	if is_ch:
		ch_level = clampi(ch_level, 0, mini(int(prof.challenge_level.get(mode, 0)), Content.CHALLENGE_LEVELS - 1))
	else:
		ch_level = 0
	level_btn.visible = is_ch or mode == "puzzle"
	level_btn.text = "LEVEL %s%s" % [["I", "II", "III"][ch_level], ("  (grade %d)" % (ch_level * 2 + 1)) if ch_level > 0 else ""]
	if mode == "puzzle":
		level_btn.text = "PUZZLE %d OF %d  >" % [puzzle_i + 1, Puzzles.PUZZLES.size()]
	for b in browse:
		b.visible = not fixed
	grade_box.visible = false
	_refresh_diff()
	act_btn.visible = act_btn.visible and not fixed
	var unlocked: bool = prof.is_unlocked(selected) or fixed
	wheel_view.board = Board.new(selected)
	wheel_view.modulate = Color.WHITE if unlocked else Color(0.35, 0.35, 0.35)
	wheel_view.queue_redraw()
	var need_runs: int = Wheels.get_def(selected).get("unlock_runs", 0)
	if unlocked:
		lock_lbl.text = code_note if RunState.read_run_code(seed_edit.text) != {} else ""
	elif need_runs > 0:
		lock_lbl.text = "LOCKED  -  unlocks after your %s game" % ["", "1st", "2nd", "3rd"][mini(need_runs, 3)]
	else:
		lock_lbl.text = "LOCKED  -  %d Markers at the Pawn Shop" % Wheels.get_def(selected).unlock
	index_lbl.text = "WHEEL %d OF %d" % [Wheels.ORDER.find(selected) + 1, Wheels.ORDER.size()]
	_place_mastery()
	dots.queue_redraw()
	var d: Dictionary = Wheels.get_def(selected)
	var b = Board.new(selected)
	name_lbl.text = d.name
	style_lbl.text = d.get("style", "")
	desc_lbl.text = d.desc
	var kit_names := []
	for k in d.kit:
		kit_names.append("%s x%d" % [Content.CHIPS[k.kind].name, k.value])
	if mode == "fence_run":
		kit_names = ["Magnet x1", "Permanent x1", "+$%d" % Content.FENCE_RUN_CASH]
	var edge: float = float(b.zeros.size()) / b.pockets.size() * 100.0
	if acts == 2:
		desc_lbl.text = d.desc + "  ACT II: a bigger marker over eight nights, to the Owner's table. Then play on."
	if mode in ["weekly", "daily"]:
		var w: Dictionary = _preset()
		var wb: Dictionary = prof.shared_best(w.id)
		if mode == "daily":
			desc_lbl.text = "DAILY, %s. A new wheel, seed and twist every day, the same for everyone, on the House Marker." % w.monday
			if Content.DAILY_MODS.has(w.get("mod", "")):
				var dm: Dictionary = Content.DAILY_MODS[w.mod]
				desc_lbl.text += "  TODAY'S TWIST, %s: %s" % [dm.name.to_upper(), dm.desc]
		else:
			desc_lbl.text = "WEEKLY CHALLENGE, week of %s. Same wheel, same seed, same Grade 2 marker for everyone this week." % w.monday
		var mine: Array = prof.shared_runs(w.id).filter(func(r): return r.id == w.id)
		if not mine.is_empty():
			var bits := []
			for r in mine.slice(0, 3):
				bits.append("WON" if r.won else "%dN %s" % [r.nights, P.num(r.take)])
			desc_lbl.text += "  Your runs: " + ", ".join(bits) + "."
		elif wb.get("id", "") == w.id:
			desc_lbl.text += "  Your best: %s." % ("MADE IT" if wb.won else "%d night%s" % [wb.nights, "" if wb.nights == 1 else "s"])
		var friend: Dictionary = RunState.read_share_code(seed_edit.text) if seed_edit.text.strip_edges() != "" else {}
		if not friend.is_empty():
			desc_lbl.text += "  Friend's code: %s, %d nights, %s Take%s." % ["won" if friend.won else "lost", friend.nights, P.num(friend.take), "" if friend.week == w.id else (" (a different day)" if mode == "daily" else " (a different week)")]
		elif seed_edit.text.strip_edges() != "":
			desc_lbl.text += "  That code doesn't check out."
	elif mode == "puzzle":
		var pz: Dictionary = Puzzles.PUZZLES[puzzle_i]
		var rack := {}
		for it in pz.rack:
			var nm: String = "%s x%d" % [Content.CHIPS[it.kind].name, it.value]
			rack[nm] = int(rack.get(nm, 0)) + 1
		desc_lbl.text = "%s%s  %s  The balls land on %s. Pay %s. Your rack: %s. No hand chips." % [pz.name.to_upper(),
			"  (SOLVED)" if pz.id in prof.puzzles_solved else "", pz.text, ", ".join(pz.pockets.map(func(x): return str(b.label(int(x))))),
			P.num(float(pz.target)), ", ".join(rack.keys().map(func(k): return k if rack[k] == 1 else "%s (%d of them)" % [k, rack[k]]))]
	elif mode != "":
		var beaten: int = int(prof.challenge_level.get(mode, 0))
		desc_lbl.text = "CHALLENGE: %s  Levels beaten: %d/%d. Each level adds two marker grades." % [Content.CHALLENGES[mode].desc, beaten, Content.CHALLENGE_LEVELS]
	var edge_txt := "%.1f%%" % edge + (" (%.1f%% even-money)" % (edge / 2.0) if "la_partage" in d.rules else "")
	var zeros := []
	for z in b.zeros:
		zeros.append(b.label(z))
	var rules := []
	for r in d.rules + d.get("house", []):
		rules.append(Content.HOUSE_RULES[r].name)
	stat_lbl.text = "\n".join([
		"POCKETS  %d  (%d numbers%s)" % [b.pockets.size(), b.numbers, (" + zeros " + ", ".join(zeros)) if not zeros.is_empty() else ", no zero"],
		"HOUSE EDGE  " + edge_txt,
		"PAYMENTS  x%.2f     STARTING CASH  $%d" % [d.get("target", 1.0), Content.START_CASH + d.cash],
		"STARTING KIT  " + (", ".join(kit_names) if not kit_names.is_empty() else "none"),
		"BUILT-IN RULES  " + (", ".join(rules) if not rules.is_empty() else "none"),
	])
	if mode == "puzzle":   # the wheel's run stats don't apply: one table, the rack above
		var pz: Dictionary = Puzzles.PUZZLES[puzzle_i]
		stat_lbl.text = "\n".join(["ONE TABLE, %d BALLS" % pz.pockets.size(), "PAYMENT  %s" % P.num(float(pz.target)),
			"SOLVED  %d OF %d" % [prof.puzzles_solved.size(), Puzzles.PUZZLES.size()], "No Markers, Feats or records: just the satisfaction."])
	diff_panel.visible = mode != "puzzle"
	if kit != "" and mode == "":   # the run mode, under the wheel's own story
		desc_lbl.text += "\n%s: %s." % [Content.STARTERS[kit].name.to_upper(), Content.mode_line(kit)]
	go_btn.disabled = not unlocked
	_flow()
