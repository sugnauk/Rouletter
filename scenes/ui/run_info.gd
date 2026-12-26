extends Control
## The run at a glance, on every platform (the "i" button or Tab, at the table and in the Cage):
##   NIGHT  tonight's three tables: the Floor, the High Roller, the Enforcer (the boss)
##   RULES  wheel rules, House Rules and Dealer vouchers, each with its full text
##   FELT   every permanent chip and felt upgrade, square by square (tap one to find it)
##   BAG    every ball in your bag with its enchant, and the order still to come at this table
##   SPIN   every line of the last spin's count, from the bet to the last multiplier
## A modal panel like the pause menu; it scrolls with the wheel, a drag or a swipe.

const P := preload("res://scenes/ui/palette.gd")
const Controls := preload("res://core/controls.gd")
const Art := preload("res://scenes/ui/art.gd")
const Content := preload("res://core/content.gd")
const Board := preload("res://core/board.gd")
const Balls := preload("res://core/balls.gd")

const Coach := preload("res://core/coach.gd")
const Builds := preload("res://core/builds.gd")
const TABS := [["night", "NIGHT"], ["build", "BUILD"], ["rules", "RULES"], ["felt", "FELT"], ["bag", "BAG"], ["spin", "LAST SPIN"]]

const PIC := 36.0   ## a row's picture

var main
var tab := "night"
var panel: Panel
var title: Label
var tab_btns := {}
var scroll: ScrollContainer
var list: VBoxContainer
var close_btn
var _drag_y := -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(P.BG, 0.82)
	shade.position = Vector2(-4000, -4000)
	shade.size = Vector2(8640, 8360)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", P.box(P.PANEL, P.GOLD, 2))
	add_child(panel)
	title = P.label(panel, "YOUR RUN", P.FONT_BIG, P.GOLD)
	for t in TABS:
		var id: String = t[0]
		tab_btns[id] = P.button(panel, t[1], func():
			tab = id
			Sfx.play("click")
			refresh(), Vector2(70, 18), P.FONT_SMALL)
	close_btn = P.button(panel, "Close", close, Vector2(70, 18), P.FONT_SMALL)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	relayout()


## Centred in the play area; tall and narrow when the phone is upright.
func relayout() -> void:
	if panel == null:
		return
	var sz := Vector2(340, 600) if P.portrait else Vector2(600, 330)
	panel.size = sz
	panel.position = (Vector2(P.W, P.H) / 2.0 - sz / 2.0).floor()
	P.place(title, Vector2(10, 6))
	var x := 10.0 if P.portrait else 140.0
	var y := 28.0 if P.portrait else 8.0
	for t in TABS:
		var bw: float = 51.0 if P.portrait else (92.0 if t[0] == "spin" else 51.0)   # LAST SPIN is the long one
		P.place(tab_btns[t[0]], Vector2(x, y), Vector2(bw, 18))
		x += bw + (3.0 if P.portrait else 4.0)
	P.place(close_btn, Vector2(sz.x - 80, 6.0 if P.portrait else y), Vector2(70, 18))
	var top: float = y + 26.0
	P.place(scroll, Vector2(10, top), Vector2(sz.x - 20, sz.y - top - 8))
	list.custom_minimum_size.x = sz.x - 34


func open(which: String = "") -> void:
	if which != "":
		tab = which
	relayout()
	refresh()
	visible = true
	Sfx.play("click")
	main.hide_card()


func close() -> void:
	visible = false


func refresh() -> void:
	for c in list.get_children():
		c.queue_free()
	for t in TABS:
		tab_btns[t[0]].set("selected", t[0] == tab)
		tab_btns[t[0]].modulate = Color(1, 1, 1) if t[0] == tab else Color(0.7, 0.7, 0.7)
	scroll.scroll_vertical = 0
	var run = main.run
	if run == null:
		return
	match tab:
		"night":
			_night(run)
		"build":
			_build(run)
		"rules":
			_rules(run)
		"felt":
			_felt(run)
		"bag":
			_bag(run)
		"spin":
			_spin()


func rows_for(run, which: String) -> Array:
	match which:
		"night":
			return night_rows(run)
		"build":
			return build_rows(run)
		"rules":
			return rules_rows(run)
		"felt":
			return felt_rows(run)
		"bag":
			return bag_rows(run)
	return []


# --- Rows (pure data, so tests can read them) -----------------------------------------------

## The build checklist (core/coach.gd), as rows: a tick or a cross, what it is, and the next step.
static func build_rows(run) -> Array:
	var out := []
	for c in Coach.checklist(run):
		out.append({"title": ("[OK]  " if c.done else "[  ]  ") + c.label, "body": c.note, "col": P.GOOD if c.done else P.GOLD})
	return out


static func night_rows(run) -> Array:
	var out := []
	for e in run.night_plan():
		var tag: String = {"cleared": "PAID", "now": "PLAYING NOW", "next": "NEXT", "later": "LATER"}[e.state]
		var lines := []
		var title: String = e.name
		var icon := ""
		if e.boss and e.enforcer != "":
			var en: Dictionary = Content.ENFORCERS[e.enforcer]
			title = "BOSS: " + en.name
			lines.append(en.desc)
		if e.condition != "" and Content.CONDITIONS.has(e.condition):
			lines.append("Twist: %s. %s" % [Content.CONDITIONS[e.condition].name, Content.CONDITIONS[e.condition].desc])
		if e.job != "" and Content.OBJECTIVES.has(e.job):
			lines.append("Side job: %s. %s (+$%d)" % [Content.OBJECTIVES[e.job].name, Content.OBJECTIVES[e.job].desc, Content.OBJECTIVES[e.job].cash])
		if lines.is_empty():
			lines.append("Its twist and side job show in the Cage before it." if e.state == "later" else "No twist, no side job.")
		out.append({"icon": icon, "title": "%s  -  PAY %s" % [title, P.num(e.target)], "sub": tag, "body": "\n".join(lines),
			"col": P.DANGER if e.boss else (P.DIM if e.state == "cleared" else P.GOLD)})
	return out


static func rules_rows(run) -> Array:
	var out := []
	for r in run.felt.wheel_rules:
		out.append({"icon": r, "title": Content.HOUSE_RULES[r].name, "sub": "BUILT INTO THE WHEEL", "body": Content.HOUSE_RULES[r].desc, "col": P.CYAN})
	for r in run.felt.house_rules:
		var d: Dictionary = Content.HOUSE_RULES[r]
		var lv: int = run.felt.rule_level(r)
		var tag: String = "TROPHY HOUSE RULE" if d.get("trophy", false) else "HOUSE RULE"
		if lv > 1:
			tag += "  LV %d" % lv
		out.append({"icon": r, "title": d.name, "sub": tag, "body": d.desc + (" (Level %d: counts %d times.)" % [lv, lv] if lv > 1 else ""), "col": P.GOLD})
	for v in run.vouchers:
		var vd: Dictionary = Content.VOUCHERS[v]
		out.append({"icon": vd.icon, "title": vd.name, "sub": "PERK (WHOLE RUN)", "body": vd.desc, "col": P.VIOLET})
	if run.felt.boss_rule != "" and not run.table.is_empty() and run.table.get("enforcer", "") != "":
		var e: Dictionary = Content.ENFORCERS[run.table.enforcer]
		out.append({"icon": "", "title": e.name, "sub": "ENFORCER AT THIS TABLE", "body": e.desc, "col": P.DANGER})
	if run.felt.condition != "" and Content.CONDITIONS.has(run.felt.condition):
		var cd: Dictionary = Content.CONDITIONS[run.felt.condition]
		out.append({"icon": "", "title": cd.name, "sub": "TABLE CONDITION", "body": cd.desc, "col": P.DIM})
	return out


## One header per square, then a row for its upgrade and each chip on it.
static func felt_rows(run) -> Array:
	var f = run.felt
	var keys := {}
	for c in f.perm_chips():
		keys[c.bet] = true
	for k in f.square_upgrades:
		keys[Board.straight_key(k) if typeof(k) == TYPE_INT else k] = true
	for k in f.bet_upgrades:
		keys[k] = true
	var order: Array = keys.keys()
	order.sort_custom(func(a, b): return _key_rank(f, a) < _key_rank(f, b))
	var out := []
	for k in order:
		var chips: Array = f.chips_on(k).filter(func(c): return c.kind != "bet")
		chips = chips.filter(func(c): return c in f.perm_chips())
		var up: String = _upgrade_on(f, k)
		var cnt: String = "%d chip%s" % [chips.size(), "" if chips.size() == 1 else "s"] if not chips.is_empty() else "felt upgrade"
		out.append({"header": true, "title": square_name(f, k), "sub": cnt, "key": k})
		if up != "":
			out.append({"icon": up, "title": Content.UPGRADES[up].name, "sub": "FELT UPGRADE", "body": Content.UPGRADES[up].desc, "col": P.CYAN, "key": k})
		for c in chips:
			var spec: Dictionary = Content.CHIPS[c.kind]
			var tags := ["LV %d" % c.value]
			if c.copies > 1:
				tags.append("x%d STACKED" % c.copies)
			if c.mod != "":
				tags.append(Content.REFINES[c.mod].name.to_upper())
			if c.flaw != "":
				tags.append(Content.FLAWS[c.flaw].name.to_upper())
			out.append({"icon": c.kind, "title": spec.name, "sub": "  ".join(tags), "body": spec.desc,
				"col": P.rarity_col(Content.rarity_of(c.kind)), "key": k})
	return out


static func bag_rows(run) -> Array:
	var out := []
	var left := {}
	if not run.table.is_empty() and run.has_method("upcoming_balls"):
		var up: Array = run.upcoming_balls()
		for i in range(up.size()):
			left[i] = up[i]
	for i in range(run.balls.size()):
		var b: Dictionary = run.balls[i]
		var spec: Dictionary = Balls.spec(b.get("kind", "ivory"))
		var sub: String = str(spec.get("rarity", "common")).to_upper() + "  BALL"
		if b.get("eng", "") != "":
			sub += "  -  %s ENCHANT" % Art.ELEMENT_NAME.get(Art.ELEMENT.get(b.eng, ""), "")
		out.append({"ball": b, "title": Balls.ball_name(b), "sub": sub, "body": Balls.ball_desc(b),
			"col": P.GOLD if b.get("eng", "") != "" else P.CREAM})
	return out


static func square_name(f, key: String) -> String:
	if Board.is_straight(key):
		var n := Board.straight_number(key)
		return "NUMBER %s  %s" % [f.board.label(n), f.board.colour_name(n).to_upper()]
	var b: Dictionary = f.board.bet(key)
	if b.is_empty():
		return key
	match b.type:
		"split", "street", "line", "corner":
			return "%s  %s" % [b.type.to_upper(), "/".join(b.numbers.map(func(n): return f.board.label(n)))]
		"dozen":
			return "DOZEN %s  (%s-%s)" % [key.substr(3), f.board.label(b.numbers[0]), f.board.label(b.numbers[-1])]
		"column":
			return "COLUMN %s" % key.substr(3)
	return key.replace("_", " ")


static func _upgrade_on(f, key: String) -> String:
	if Board.is_straight(key):
		var n := Board.straight_number(key)
		return str(f.square_upgrades.get(n, f.square_upgrades.get(key, "")))
	return str(f.bet_upgrades.get(key, ""))


static func _key_rank(f, key: String) -> float:
	if Board.is_straight(key):
		return Board.straight_number(key)
	var b: Dictionary = f.board.bet(key)
	if b.is_empty():
		return 9999.0
	var nums: Array = b.numbers
	return (100.0 if f.board.is_outside(key) else 50.0) + (nums[0] if not nums.is_empty() else 0)


# --- Drawing ---------------------------------------------------------------------------------

func _night(run) -> void:
	_note("NIGHT %d: three tables, each asking more, the boss last. %s of %s Take to win." % [run.night + 1, P.num(run.goal_progress()), P.num(run.goal_total())])
	for r in night_rows(run):
		_row(r)


func _build(run) -> void:
	if run.aim == "":
		_note("No build picked yet. Watch Uncle Wei's reel and pick one to aim for: Auntie Mei will tag the pieces it needs in the Cage.")
		var b := P.button(list, "WATCH WEI'S REEL", func():
			close()
			main.show_reel(false, func(): open("build")), Vector2(160, 18), P.FONT_SMALL)
		return
	var B: Dictionary = Builds.BUILDS.get(run.aim, {})
	_note("%s: %s  (%s done)" % [Builds.name_of(run.aim).to_upper(), B.get("pitch", ""), Coach.progress(run)])
	for r in build_rows(run):
		_row(r)


func _rules(run) -> void:
	var rows := rules_rows(run)
	if rows.is_empty():
		_note("No House Rules yet. The Pit Boss sells them in the Cage.")
	for r in rows:
		_row(r)


func _felt(run) -> void:
	var rows := felt_rows(run)
	if rows.is_empty():
		_note("No permanent chips on the felt yet. Buy them from the Cashier and place them.")
	for r in rows:
		if r.get("header", false):
			_header(r)
		else:
			_row(r)


func _bag(run) -> void:
	var rows := bag_rows(run)
	if not run.table.is_empty() and run.has_method("upcoming_balls"):
		var up: Array = run.upcoming_balls()
		if not up.is_empty():
			var hidden: bool = run.felt.boss_is("juggler")
			_note("Still to throw at this table: %s" % ("hidden by the Juggler" if hidden else ", ".join(up.map(func(b): return Balls.ball_name(b)))))
	for r in rows:
		_row(r)


## The last spin's count, line by line (the table keeps it in score_rows).
func _spin() -> void:
	var tbl = main.screens.get("table")
	var rows: Array = tbl.score_rows if tbl != null else []
	if rows.is_empty():
		_note("No spin counted at this table yet.")
		return
	var total: float = tbl.spin_score if tbl != null else 0.0
	_note("%d lines. Take this spin: +%s" % [rows.size(), P.num(total)])
	for r in rows:
		var col: Color = {"win": P.GOOD, "bonus": P.CYAN, "loss": P.DANGER, "mult": P.VIOLET, "cash": P.GOLD, "push": P.DIM, "grow": P.CYAN, "mod": P.VIOLET}.get(r.kind, P.CREAM)
		var line := HBoxContainer.new()
		list.add_child(line)
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(14.0 if r.get("sub", false) else 0.0, 12)
		line.add_child(pad)
		var pic := Control.new()
		pic.custom_minimum_size = Vector2(14, 12)
		var ic: String = r.get("icon", "")
		pic.draw.connect(func():
			if ic != "":
				Art.icon(pic, ic, Vector2(7, 6), 1, true))
		line.add_child(pic)
		var t := P.label(line, r.get("text", ""), P.FONT_SMALL, P.CREAM)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		var a := P.label(line, r.amount, P.FONT_SMALL, col)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _note(text: String) -> void:
	var l := P.label(list, text, P.FONT_SMALL, P.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = list.custom_minimum_size.x


func _header(r: Dictionary) -> void:
	var b := P.button(list, "%s   %s" % [r.title, r.sub], func():
		close()
		var scr = main.screens.get(main.current)
		var fv = scr.get("felt_view") if scr != null else null
		if fv != null and fv.has_method("flash"):
			fv.flash(r.key, 1.6), Vector2(list.custom_minimum_size.x, 16), P.FONT_SMALL)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _row(r: Dictionary) -> void:
	# Each line is a card: a picture you can read, then the name and what it does.
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBox = P.box(P.PANEL_HI.darkened(0.15), Color(r.get("col", P.GOLD), 0.35), 1).duplicate()
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		sb.set_content_margin(side, 6)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		sb.set_content_margin(side, 5)
	card.add_theme_stylebox_override("panel", sb)
	list.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(PIC, PIC) if (r.has("ball") or str(r.get("icon", "")) != "") else Vector2(4, 26)
	pic.draw.connect(func():
		if pic.size.x < 10:   # no picture: a thin coloured edge instead
			pic.draw_rect(Rect2(Vector2.ZERO, pic.size), Color(r.get("col", P.GOLD), 0.6))
			return
		pic.draw_rect(Rect2(Vector2.ZERO, pic.size), Color(0, 0, 0, 0.3))
		if r.has("ball"):
			Art.ball(pic, pic.size / 2.0, 12.0, r.ball.get("kind", "ivory"), r.ball.get("eng", ""))
		elif str(r.get("icon", "")) != "":
			Art.icon(pic, r.icon, pic.size / 2.0, 2))
	row.add_child(pic)
	if r.has("ball") and r.ball.get("eng", "") != "":   # an enchanted ball keeps its element moving
		var tick := Timer.new()
		tick.wait_time = 1.0 / 20.0
		tick.autostart = true
		tick.timeout.connect(pic.queue_redraw)
		pic.add_child(tick)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var w: float = list.custom_minimum_size.x - PIC - 22.0
	var t := P.label(col, r.title + ("   " + r.sub if r.get("sub", "") != "" else ""), P.FONT_SMALL, r.get("col", P.GOLD))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = w
	var body := P.label(col, r.get("body", ""), P.FONT_SMALL, P.CREAM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = w


func _gui_input(event: InputEvent) -> void:
	# Tapping the shade outside the panel closes it.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not Rect2(panel.position, panel.size).has_point(event.position):
			close()
			accept_event()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# A drag or swipe on the list scrolls it (touch screens get no scroll wheel).
	if event is InputEventScreenDrag:
		scroll.scroll_vertical -= int(event.relative.y)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and scroll.get_global_rect().has_point(event.global_position):
		scroll.scroll_vertical -= int(event.relative.y)


func _unhandled_input(event: InputEvent) -> void:
	if visible and ((event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE, KEY_TAB]) or Controls.action_of(event) in ["pause", "run_info"]):
		close()
		get_viewport().set_input_as_handled()
