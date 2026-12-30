extends Control
## The table. Bet from your stack, place rack chips, spin, then watch the count:
## every paying chip pops in order, multipliers stamp, losses tick off, and the spin's Take
## slams into the meter.

const P := preload("res://scenes/ui/palette.gd")
const Lang := preload("res://core/lang.gd")
const Controls := preload("res://core/controls.gd")
const Art := preload("res://scenes/ui/art.gd")
const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")
const Resolver := preload("res://core/resolver.gd")
const Odds := preload("res://core/odds.gd")
const RunState := preload("res://core/run_state.gd")
const FeltView := preload("res://scenes/ui/felt_view.gd")
const NudgeBar := preload("res://scenes/ui/nudge_bar.gd")
const SpinStage := preload("res://scenes/ui/spin_stage.gd")
const WheelView := preload("res://scenes/ui/wheel_view.gd")
const TableRoom := preload("res://scenes/ui/table_room.gd")
const Token := preload("res://scenes/ui/token_button.gd")
const Tutorial := preload("res://core/tutorial.gd")
const TableCount := preload("res://scenes/screens/table_count.gd")
const TableOverlays := preload("res://scenes/screens/table_overlays.gd")
const Preview := preload("res://core/preview.gd")
const Story := preload("res://core/story.gd")
const Profile := preload("res://core/profile.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")
const RulesRow := preload("res://scenes/ui/rules_row.gd")
const Placing := preload("res://scenes/ui/placing.gd")
const Balls := preload("res://core/balls.gd")

const LEFT_W := 180
const MID_X := 188
const RIGHT_X := 524
const RIGHT_W := 112
## The hand's three kinds of betting chip, as the tray shows them.
const HAND_KINDS := ["inside", "outside", "wild"]
const HAND_COL := P.HAND_COL
const HAND_TAG := {"inside": "IN", "outside": "OUT", "wild": "ANY"}
const HAND_HELP := {"inside": "Inside chips: numbers, splits, streets, corners and lines.",
	"outside": "Outside chips: columns, dozens, red/black, odd/even, high/low.",
	"wild": "Wild chips: any bet. They fill in when a kind runs out."}

var main
var fluid := true   ## fills the whole (possibly longer) frame: see main._fit_screens
var felt_view
var wheel_view
var hud: Control
var history_view: Control
var score_view: Control
var gauge_view: Control
var side_view: Control     ## the panel under SPIN and the gauges (landscape)
var balls_view: Control   ## "BALLS 4/6" under the wheel
var stage                 ## the full-screen spin (scenes/ui/spin_stage.gd): the painted room behind a big wheel
var stage_test := false    ## the smoke run shows it even in fast mode
var lean_dim: ColorRect   ## the room dims while a decisive throw leans in
var lean_active := false  ## a decisive throw is leaning in right now (the smoke run checks it)
var spot_cone: Control    ## the spotlight moment: a cone of light down onto the wheel
var room: TableRoom       ## the lamp over the wheel and the onlookers behind it (scenes/ui/table_room.gd)
var spot_col: Color = Color(1.0, 0.9, 0.6)
var moment := ""          ## which staged moment the current decisive throw is playing
var last_moment := ""
const Moments := preload("res://scenes/ui/moments.gd")
var _tick_at := 0         ## last fret tick (ms), so fast spins don't machine-gun
var guide_k := 0.0        ## a guide watching from the corner on the last ball (0 hidden .. 1 shown)
var shown_score := 0.0    ## the spin's Take as the counter shows it, rolling up to spin_score
var last_rake := 0        ## how many losing spots the rake swept last spin (the smoke run checks it)
var force_pocket := -99   ## screenshot runs only: where the next ball lands
var force_moment := ""    ## screenshot runs only: which staged moment a decisive throw plays
var _jobs: Array = []     ## where the hovered square's chips pay, worked out a few pockets a frame
var _analysis_dirty := false   ## the HUD odds / rings for this layout still need working out
var _pay_job: Dictionary = {}   ## a rack chip held over a square: where it pays, still being worked out
var _jobs_key := ""
var portrait := false     ## laid out for a phone held upright (see relayout)
var felt_home := Vector2(MID_X, 32)
var bet_lbl: Label
var rack_lbl: Label
var rules_lbl: Label
var menu_btn
var info_btn   ## opens the run at a glance: rules, felt, bag
var odds_btn   ## % : the odds view (each bet's chance and payout on the felt)
var trick_view: Control       ## the Trick holder (the rack's bay, under any chips waiting there): two cards, tap to play
var _mid_bay := Rect2()       ## the tray's middle bay (rack + Tricks), in screen coordinates; empty when it isn't needed
var _rules_bay := Rect2()     ## the House Rules bay: everything the other two leave
var _rule_px := 24.0          ## a House Rule slot's size, as big as its bay allows (_fit_bays)
var _rule_names := false      ## one row with room to spare: each rule's name goes under it
var rules_names: Control      ## draws those names
var _trick_tapped := -1       ## touch: the slot tapped once (its card shows); a second tap plays it
var _aim_trick := -1          ## Hot Square: the slot waiting for a spot on the felt (right-click / Esc cancels)
var layout_btns: Array = []   ## the BET bay's 1 2 3: saved bet layouts (click: lay it; right-click or hold: save)
var zoom_lbl: Label
var stack_view: Control   ## your betting-chip stack, lying under the felt
var spin_btn: Button
const SPIN_H := 36.0   ## the SPIN button's height: big, the loudest thing on the table
var auto_btn: Button        ## AUTO spin (from night 8): keeps spinning the same bets until you stop it
var auto_spin := false
var _spin_full := Rect2()   ## where SPIN sits at full width (AUTO takes its right end when it shows)
var clear_btn: Button
var undo_btn: Button
var skip_btn: Button    ## before a skippable table's first spin: opens the night map to skip it
var rebet_btn: Button   ## lays the last spin's whole layout again (winners stay by themselves)
var bet_history: Array = []   ## [{key, amount}] of bets placed since the last spin, for Undo
var status_lbl: Label
var meter_rect := Rect2()   ## the Take meter, in the HUD (for effects that start from it)
var press_btn: Button   ## a paid table with balls left: throw again (SPIN reads CASH OUT)
var press_test := false ## scripted runs (fast_ui) skip the press offer unless they test it
var await_continue := false   ## the table is over: SPIN reads CONTINUE until pressed
var denom_box: HBoxContainer
var rack_grid: GridContainer
var rules_flow: GridContainer   ## House Rules and vouchers, as icons in the tray
var tray_view: Control           ## the wooden tray under the felt: bet chips, rack, rules
var last_pocket := -99
var last_pocket2 := -99
var score_hold := 0.0            ## seconds the spin result stays over the tray after a spin
var boss_card: Dictionary = {}   ## the boss / table strip's full text, for its card
var boss_panel: Panel
var boss_lbl: Label
var job_panel: Panel
var job_lbl: Label
var boss_face: Control
var boss_who := ""
var boss_name: Label
var log_box: RichTextLabel

var selected_item := -1
var spinning := false
var shown_take := 0.0
## While a spin is counted the run already knows how it ends (the table paid, the next one up, the
## cash handed over): the panels keep showing the table being counted till the count gets there.
var _counting := {}
var _spun_at := {}   ## the table last spun: its name stays up until you leave it


## A cash line in the count: that much of the held cash is yours now.
func held_cash(n: int) -> void:
	if not _counting.is_empty():
		_counting.cash += n


var meter_pulse := 0.0
var meter_paid_flash := 0.0     ## the gold flash when the meter crosses the payment line
var board_id := ""
var announced := ""
var table_key := ""
var history: Array = []
var score_rows: Array = []      ## {kind, text, amount, icon, sub}: one line per scoring step
var score_scroll := 0.0         ## how far the spin's lines are scrolled
var score_follow := true        ## while counting, the list keeps the newest line in view
var _score_dragged := 0.0
const SCORE_LIST_Y := 45.0
const SCORE_ROW_H := 12.0
var spin_score := 0.0
var spin_score_vis := false
var score_pop := 0.0
var spin_base := 0.0        ## the spin's Take added up (bets and chips), before multipliers: the TAKE box
var spin_mult := 1.0        ## the multipliers stacked: the MULT box
var base_pop := 0.0
var mult_pop := 0.0
var score_totalled := false ## the count is done: "= TOTAL" shows after TAKE x MULT
var climb_t := -1.0         ## the total's climb (Moments.climb_value): seconds in, or -1 when not climbing
var climb_dur := 1.0
var climb_tier := 0         ## the highest title the climb has passed
var title_payment := 1.0    ## the payment this spin's titles measure against (Moments.win_tier)
var rung_passed: Callable   ## called with each title tier the climb passes, in order (table_count.gd)
var score_jitter := 0.0     ## the words shake instead of the screen (decays)
var score_slam := 0.0      ## the counter just rolled over to another digit on a big win (1 -> 0)
var _score_digits := 0     ## digits the counter shows (a new one slams in)
var _score_spark := 0.0    ## time to the counter's next shower of sparks
var hits := 0                    ## scoring events this spin (the combo counter)
var shown_cash := -1.0           ## HUD cash, counted up toward run.cash
var zoom_bg: ColorRect            ## dims the table while the felt is zoomed for touch betting
var zoomed := false
var overlays   ## the free-chip panel, touch bet menu, quick edits and tips (table_overlays.gd)
var speed_btn: Button   ## fast-forward: > / >> / >>>
var pinned: Dictionary = {}      ## bet keys that survive Clear (Alt-click to pin)
const ZOOM := 1.8
var count                        ## the spin count-up (table_count.gd)
var receipt := ""                ## one-line "where the Take came from" under the score
var chance := 0.0
var take_per_spin := 0.0


## Fastest speed (the >> button): a short wheel spin and a brisk count.
## Count the spin's total up its title ladder (Moments.climb_value): every rung passed calls
## `rung_passed`, the beat quickening towards the top.
func start_climb(total: float, payment: float) -> void:
	title_payment = maxf(1.0, payment)
	spin_score = total
	shown_score = 0.0
	climb_tier = 0
	climb_dur = Moments.climb_duration(total, title_payment, fast(), main.fx.call_beat)
	climb_t = 0.0 if total > 0.0 else -1.0
	if total <= 0.0:
		shown_score = total


func climbing() -> bool:
	return climb_t >= 0.0


func fast() -> bool:
	return main.short_spins() or instant()


## Options > Count: INSTANT skips the count's pauses (the lines still show, all at once).
func instant() -> bool:
	return bool(main.profile.settings.get("instant_count", false)) and not main.tutorial_on()


func setup() -> void:
	count = TableCount.new(self)
	overlays = TableOverlays.new(self)
	hud = _canvas(Vector2(0, 0), Vector2(640, 24), _draw_hud)
	tray_view = _canvas(Vector2(186, 248), Vector2(450, 108), _draw_tray)

	wheel_view = WheelView.new()
	P.place(wheel_view, Vector2(4, 24), Vector2(176, 166))
	balls_view = _canvas(Vector2(4, 190), Vector2(176, 13), _draw_balls)
	wheel_view.fret.connect(_on_fret)
	wheel_view.bounce.connect(_on_bounce)
	wheel_view.hop.connect(_on_hop)
	wheel_view.dropped.connect(func(): Sfx.play("whoosh", 0.75))
	stage = SpinStage.new()
	stage.wheel = wheel_view
	add_child(stage)
	lean_dim = ColorRect.new()
	lean_dim.color = Color(0.02, 0.01, 0.03, 0.0)
	lean_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lean_dim.z_index = 5
	P.place(lean_dim, Vector2(-400, -400), Vector2(1600, 1400))
	add_child(lean_dim)
	spot_cone = Control.new()
	spot_cone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot_cone.z_index = 5
	spot_cone.modulate.a = 0.0
	P.place(spot_cone, Vector2(-400, -400), Vector2(1600, 1400))
	spot_cone.draw.connect(_draw_cone)
	add_child(spot_cone)
	balls_view.mouse_filter = Control.MOUSE_FILTER_PASS
	balls_view.mouse_entered.connect(func(): main.card_near(balls_view, _bag_card()))
	balls_view.mouse_exited.connect(func():
		_ball_hover = -2
		main.hide_card())
	balls_view.gui_input.connect(func(e):
		# Each ball in the row has its own card; anywhere else on the row, the next ball's.
		if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			var i: int = _ball_index_at(e.position)
			if i != _ball_hover or not e is InputEventMouseMotion:
				_ball_hover = i
				main.card_near(balls_view, _bag_card(i)))
	room = TableRoom.new()
	room.wheel = wheel_view
	P.place(room, Vector2(-400, -400), Vector2(1600, 1400))
	add_child(room)
	move_child(room, 0)   # behind everything on the table screen
	add_child(wheel_view)
	room.front = Control.new()   # the lamp's sheen across the wheel
	room.front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	room.front.material = add_mat
	P.place(room.front, Vector2(-400, -400), Vector2(1600, 1400))
	room.front.draw.connect(func(): room.draw_front(room.front))
	add_child(room.front)
	spin_btn = P.button(self, "SPIN", _on_spin, Vector2(168, 22), P.FONT)
	spin_btn.add_theme_font_override("font", P.title_font())
	spin_btn.set("hero", true)
	spin_btn.set("fit_text", false)
	P.gold_faces(spin_btn)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]:
		spin_btn.add_theme_color_override(s, P.K_WOOD_DARK)
	P.place(spin_btn, Vector2(8, 204))
	auto_btn = P.button(self, "AUTO", _toggle_auto, Vector2(40, 22), P.FONT_SMALL)
	auto_btn.visible = false
	skip_btn = P.button(self, "SKIP", func(): main.show_night(), Vector2(40, 22), P.FONT_SMALL)
	skip_btn.visible = false
	press_btn = P.button(self, "PRESS", _on_press, Vector2(60, 22), P.FONT_SMALL)
	press_btn.visible = false
	press_btn.accent = P.DANGER
	press_btn.mouse_entered.connect(func(): _status(_press_text()))
	skip_btn.mouse_entered.connect(func(): _status("SKIP this table for: %s %s" % [main.run.skip_text(main.run.skip_reward()), main.run.skip_cost_text()]))
	auto_btn.mouse_entered.connect(func(): _status("AUTO spin: throws again with the same bets after every count, until you tap it off, run out of chips or the table ends."))
	# Undo / Clear sit just under the felt, at its right-hand end.
	undo_btn = P.button(self, "UNDO", _on_undo, Vector2(44, 14), P.FONT_SMALL)
	P.place(undo_btn, Vector2(MID_X + 236, 134))
	clear_btn = P.button(self, "CLEAR", _on_clear, Vector2(44, 14), P.FONT_SMALL)
	rebet_btn = P.button(self, "REBET", _on_rebet, Vector2(44, 14), P.FONT_SMALL)
	P.place(clear_btn, Vector2(MID_X + 284, 134))
	side_view = _canvas(Vector2(2, 190), Vector2(180, 166), func(c: Control):   # the panel SPIN and the gauges stand on
		P.Chunk.block(c.get_canvas_item(), Rect2(Vector2.ZERO, c.size), P.PANEL, P.PANEL.darkened(0.4), Color("#120b20"), 3.0, 6))
	side_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	move_child(side_view, room.get_index() + 1)   # over the onlookers, under everything else
	gauge_view = _canvas(Vector2(4, 232), Vector2(176, 124), _draw_gauges)
	gauge_view.mouse_filter = Control.MOUSE_FILTER_PASS
	gauge_view.mouse_entered.connect(func(): _status("PAY-OFF CHANCE: how likely you pay this table off if you bet like this every spin left, with your bag's balls in their order. TAKE/SPIN: the average Take of the next throw."))
	stack_view = _canvas(Vector2(MID_X, 134), Vector2(232, 14), _draw_stack)

	felt_view = FeltView.new()
	P.place(felt_view, Vector2(MID_X, 32))
	felt_view.bet_clicked.connect(_on_bet_clicked)
	felt_view.bet_held.connect(func(k): overlays.on_bet_held(k))
	felt_view.rack_dropped.connect(func(i: int, k: String):
		if spinning or k == "" or main.run.phase != RunState.Phase.TABLE:
			return
		selected_item = i
		_place_selected(k))
	felt_view.bet_hovered.connect(_on_hover)
	add_child(felt_view)
	status_lbl = P.label(self, "", P.FONT_SMALL, P.DIM)
	status_lbl.clip_text = true
	P.place(status_lbl, Vector2(MID_X, 150), Vector2(330, 10))
	history_view = _canvas(Vector2(MID_X, 162), Vector2(330, 18), _draw_history)
	history_view.mouse_filter = Control.MOUSE_FILTER_PASS
	history_view.tooltip_text = "LAST: where the balls landed, newest first. HOT: landed most lately. COLD: gone longest unseen.\nFor show only, like a casino's board: every spin is independent. (Options > Hot & cold)"
	score_view = _canvas(Vector2(MID_X, 184), Vector2(330, 170), _draw_score)
	score_view.mouse_filter = Control.MOUSE_FILTER_STOP
	score_view.clip_contents = true
	score_view.gui_input.connect(_on_score_input)
	# The spin's result shows over the tray while it counts, then fades back to the tray.
	score_view.visible = false
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.visible = false
	log_box.add_theme_stylebox_override("normal", P.box(Color(P.PANEL, 0.96), P.LINE.darkened(0.4)))
	P.place(log_box, Vector2(MID_X, 184), Vector2(330, 170))
	add_child(log_box)

	bet_lbl = P.label(self, "BET", P.FONT_SMALL, P.DIM)
	for i in range(3):
		var lb = P.button(self, str(i + 1), _layout_slot.bind(i, false), Vector2(14, 10), P.FONT_SMALL)
		lb.gui_input.connect(_layout_input.bind(i))
		for st in ["normal", "hover", "pressed", "disabled"]:   # tight: they share the BET heading row
			var sb = lb.get_theme_stylebox(st)
			if sb != null:
				sb = sb.duplicate()
				sb.set_content_margin_all(0)
				lb.add_theme_stylebox_override(st, sb)
		lb.mouse_entered.connect(_layout_hint.bind(i))
		layout_btns.append(lb)
	P.place(bet_lbl, Vector2(RIGHT_X, 26))
	menu_btn = P.button(self, "MENU", func(): main.open_pause(), Vector2(40, 12), P.FONT_SMALL)
	P.place(menu_btn, Vector2(RIGHT_X + 72, 6))
	info_btn = P.button(self, "i", func(): main.open_info(), Vector2(18, 12), P.FONT_SMALL)
	info_btn.mouse_entered.connect(func(): _status("Your run: House Rules, every chip on the felt and your bag of balls (Tab)."))
	odds_btn = P.button(self, "%", _toggle_odds, Vector2(20, 12), P.FONT_SMALL)
	odds_btn.mouse_entered.connect(func(): _status("Odds view (O): every bet on the felt shows its chance of hitting this spin and what it pays."))
	# Fast-forward: Normal > Fast >> Fastest >>> (F on the keyboard).
	speed_btn = P.button(self, ">", func():
		main.cycle_speed()
		speed_btn.text = Profile.SPEEDS[main.speed()].label, Vector2(26, 12), P.FONT_SMALL)
	speed_btn.tooltip_text = ""
	speed_btn.mouse_entered.connect(func(): _status("Game speed: %s. Click (or press F) to change." % Profile.SPEEDS[main.speed()].name))
	P.place(speed_btn, Vector2(RIGHT_X + 44, 6))
	denom_box = HBoxContainer.new()
	denom_box.add_theme_constant_override("separation", 4)
	P.place(denom_box, Vector2(RIGHT_X, 36))
	add_child(denom_box)
	for kind in HAND_KINDS:   # this spin's hand: a pile of each kind, with how many are left
		var t = Token.new("", Vector2(34, 28))
		var k: String = kind
		t.art = func(ci: CanvasItem, c: Vector2):
			var cr: float = 11.0 * (ci as Control).size.y / 28.0
			Art.bet_chip(ci, c, cr, HAND_COL[k], 1, 0.72)   # the same chip as on the felt
			Art.chip_label(ci, P.font(), c, HAND_TAG[k], 2.0 * Art.bet_inlay(cr, 0.72), HAND_COL[k].darkened(0.45))
		t.hover_text = HAND_HELP[kind] + " A fresh hand every spin: unplaced chips are lost."
		t.hover_target = _status
		t.pressed.connect(func(): _status(HAND_HELP[k]))
		denom_box.add_child(t)
	rack_lbl = P.label(self, "RACK", P.FONT_SMALL, P.DIM)
	P.place(rack_lbl, Vector2(RIGHT_X, 70))
	rack_grid = GridContainer.new()
	rack_grid.columns = 4
	rack_grid.add_theme_constant_override("h_separation", 4)
	rack_grid.add_theme_constant_override("v_separation", 4)
	P.place(rack_grid, Vector2(RIGHT_X, 80))
	add_child(rack_grid)
	rules_lbl = P.label(self, "HOUSE RULES  +", P.FONT_SMALL, P.DIM)
	rules_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	rules_lbl.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			main.open_info("rules"))
	P.place(rules_lbl, Vector2(RIGHT_X, 146))
	trick_view = Control.new()
	trick_view.mouse_filter = Control.MOUSE_FILTER_STOP
	trick_view.draw.connect(_draw_tricks)
	trick_view.gui_input.connect(_trick_input)
	trick_view.mouse_exited.connect(func():
		main.hide_card()
		trick_view.set_meta("hover", -1)
		trick_view.queue_redraw())
	add_child(trick_view)
	rules_flow = GridContainer.new()
	rules_flow.columns = 6
	rules_flow.add_theme_constant_override("h_separation", 4)
	rules_flow.add_theme_constant_override("v_separation", 4)
	P.place(rules_flow, Vector2(RIGHT_X, 156))
	add_child(rules_flow)
	rules_names = _canvas(Vector2(RIGHT_X, 200), Vector2(150, 24), _draw_rule_names)
	# The strip over the felt: the Enforcer (portrait, name, twist) or the table's condition and
	# side job. One line each; hover (or tap) it for the full text.
	boss_panel = Panel.new()
	boss_panel.add_theme_stylebox_override("panel", P.box(Color("#f3d6d0") if P.LIGHT else Color("#2a0f12"), P.DANGER, 1))
	P.place(boss_panel, Vector2(186, 27), Vector2(450, 20))
	add_child(boss_panel)
	boss_face = Control.new()
	P.place(boss_face, Vector2(2, 1), Vector2(18, 18))
	boss_name = P.label(boss_panel, "", P.FONT_SMALL, P.DANGER)
	P.place(boss_name, Vector2(24, 5), Vector2(120, 10))
	boss_face.draw.connect(func():
		if boss_who != "":
			Portraits.draw(boss_face, boss_who, Rect2(0, 0, 18, 18)))
	boss_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.add_child(boss_face)
	boss_lbl = P.label(boss_panel, "", P.FONT_SMALL, P.CREAM)
	boss_lbl.clip_text = true
	P.place(boss_lbl, Vector2(146, 5), Vector2(300, 10))
	# Ordinary tables: the condition and side job, in the same spot.
	job_panel = Panel.new()
	job_panel.add_theme_stylebox_override("panel", P.box(P.PANEL, P.LINE, 1))
	P.place(job_panel, Vector2(186, 27), Vector2(450, 20))
	add_child(job_panel)
	job_lbl = P.label(job_panel, "", P.FONT_SMALL, P.CREAM)
	job_lbl.clip_text = true
	P.place(job_lbl, Vector2(6, 5), Vector2(438, 10))
	for pnl in [boss_panel, job_panel]:
		pnl.mouse_filter = Control.MOUSE_FILTER_STOP
		pnl.mouse_entered.connect(func():
			if not boss_card.is_empty():
				main.card_near(pnl, boss_card))
		pnl.mouse_exited.connect(main.hide_card)
	# Tap-to-zoom felt (touch screens, or the Options toggle): a dim layer under a big felt.
	zoom_bg = ColorRect.new()
	zoom_bg.color = Color(P.BG, 0.82)
	zoom_bg.position = Vector2(-4000, -4000)
	zoom_bg.size = Vector2(8640, 8360)
	zoom_bg.visible = false
	zoom_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	zoom_bg.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_unzoom())
	var zl := P.label(zoom_bg, "TAP TO BET   -   HOLD TO TAKE BACK   -   TAP OUTSIDE TO CLOSE", P.FONT_SMALL, P.CREAM)
	zl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	P.place(zl, Vector2(4000, 4000 + 30), Vector2(640, 10))
	zoom_lbl = zl
	add_child(zoom_bg)
	move_child(score_view, -1)   # the spin result covers the tray's chips and labels
	move_child(felt_view, -1)


## Landscape (640x360) or portrait (360x640). Portrait stacks the table up the phone: the
## payment bar on top, the wheel beside SPIN, the felt standing upright with the rack and rules
## beside it, and the count underneath.
func relayout(tall: bool) -> void:
	_phone_zoom_reset()
	portrait = tall
	felt_view.vertical = tall
	var ex: float = _ex()
	var ey: float = _ey()
	# Rows of small text and the tray's chips grow with Options > Text size (and on a phone);
	# at 8px everything sits where it always has. The felt takes whatever height is left.
	var dy: float = _dy()
	var uk: float = P.ui_k()
	var bh: float = _bar_h()
	var tok := Vector2(34, 28) * uk
	for t in denom_box.get_children():
		t.custom_minimum_size = tok
		t.size = tok
	if not tall:
		var top0: float = 26.0 + dy
		var ws: float = 164.0 - 7.0 * dy
		P.place(hud, Vector2.ZERO, Vector2(P.W, 8 + bh))
		P.place(wheel_view, Vector2(floor(4 + (176 - ws) / 2.0), top0), Vector2(ws, ws))
		var by: float = top0 + ws + 2
		P.place(balls_view, Vector2(4, by), Vector2(176, 25 + 2 * dy))
		by += 27 + 2 * dy
		P.place(side_view, Vector2(1, by - 28 - 2 * dy), Vector2(182, 356 - by + 28 + 2 * dy))
		P.place(spin_btn, Vector2(8, by), Vector2(168, SPIN_H))
		_spin_full = Rect2(spin_btn.position, spin_btn.size)
		by += SPIN_H + 7
		P.place(gauge_view, Vector2(4, by), Vector2(176, 56 + 3 * dy))
		by += 60 + 3 * dy
		P.place(history_view, Vector2(4, by), Vector2(176, maxf(20 + dy, 350 - by)))
		P.place(boss_panel, Vector2(186, 27 + dy), Vector2(450 + ex, 20 + dy))
		P.place(job_panel, Vector2(186, 27 + dy), Vector2(450 + ex, 20 + dy))
		P.place(boss_lbl, Vector2(146 + ex, 5), Vector2(300, 10 + dy))
		P.place(job_lbl, Vector2(6, 5), Vector2(438 + ex, 10 + dy))
		# The tray: bet chips, then the stack and the buttons under them.
		var ty0: float = 20 + dy                      # chips start under the bay headings
		var sy: float = ty0 + tok.y + 5               # the stack readout
		var bty: float = sy + 14 + dy + 6             # UNDO / REBET / CLEAR
		var th: float = maxf(108.0, bty + _btn_rows_h(18.0) + 10)
		var tr := Rect2(186, 356 - th, 450 + ex, th)
		# With no Enforcer or side-job strip the felt slides up into its room, and the hint line
		# gets the space that opens under it.
		_panel_room = boss_panel.visible or job_panel.visible
		var felt_top: float = (50.0 + 2.0 * dy) if _panel_room else 35.0 + dy
		felt_view.fit = Vector2(450 + ex, 194 - 4.0 * dy - (th - 108.0))   # the same size with or without the strip
		if felt_view.run != null:
			felt_view.layout()
		var fs: Vector2 = felt_view.size
		felt_home = Vector2(floor(186 + (450 + ex - fs.x) / 2.0), felt_top)
		var st_h: float = P.label_size() + 2.0   # one line, kept clear of the tray's top edge
		# Below the felt's rail (it reaches 8px past the cloth) and above the tray; with no room
		# there the line hides (refusals still pop up where you tapped, or over SPIN).
		var st_y: float = felt_home.y + fs.y + 9.0
		status_lbl.visible = st_y + st_h <= tr.position.y
		P.place(status_lbl, Vector2(186, st_y), Vector2(450 + ex, st_h))
		status_lbl.add_theme_font_size_override("font_size", P.label_size())
		status_lbl.add_theme_font_override("font", P.font())
		status_lbl.set_meta("fit_base", P.label_size())
		_fit_status()
		P.place(tray_view, tr.position, tr.size)
		P.place(score_view, tr.position, tr.size)
		P.place(log_box, tr.position, tr.size)
		P.place(bet_lbl, Vector2(196, tr.position.y + 7))
		P.place(denom_box, Vector2(192, tr.position.y + ty0))
		P.place(stack_view, Vector2(192, tr.position.y + sy), Vector2(112, 14 + dy))
		_place_tray_btns(Vector2(192, tr.position.y + bty), 112.0, 18.0)
		_place_layout_btns(Vector2(304, tr.position.y + 8))
		_fit_bays()
		_place_hud_btns()
	else:
		var top0: float = 8.0 + 2.0 * bh
		P.place(hud, Vector2.ZERO, Vector2(360, top0))
		# The wheel as big as the column allows, so its numbers read on a phone.
		P.place(wheel_view, Vector2(2, top0), Vector2(142, 142))
		var y: float = top0 + 2
		P.place(balls_view, Vector2(148, y), Vector2(208, 25 + 2 * dy))
		y += 26 + 2 * dy
		P.place(spin_btn, Vector2(150, y), Vector2(204, SPIN_H))
		_spin_full = Rect2(spin_btn.position, spin_btn.size)
		y += SPIN_H + 3
		P.place(gauge_view, Vector2(148, y), Vector2(208, _gauge_h()))
		y += _gauge_h() + 1
		P.place(history_view, Vector2(148, y), Vector2(208, 20 + dy))
		P.place(side_view, Vector2(145, top0 - 1), Vector2(214, y + 21 + dy - top0))
		y = maxf(y + 20 + dy, top0 + 142) + 2
		P.place(boss_panel, Vector2(4, y), Vector2(352, 20 + dy))
		P.place(job_panel, Vector2(4, y), Vector2(352, 20 + dy))
		P.place(boss_lbl, Vector2(146, 5), Vector2(202, 10 + dy))
		P.place(job_lbl, Vector2(6, 5), Vector2(340, 10 + dy))
		_panel_room = dy <= 0.0 or boss_panel.visible or job_panel.visible
		var felt_top: float = y + (24 + dy if _panel_room else 2.0)
		# The tray grows to fit bigger chips: two rows of rack chips, or the bet chips, stack and buttons.
		var ty0: float = 18 + dy
		var sy: float = ty0 + tok.y + 6
		var bty: float = sy + 14 + dy + 6
		var th: float = maxf(maxf(134.0, bty + _btn_rows_h(20.0) + 10), ty0 + 2.0 * (_rack_ts() + 4.0) + 8.0)
		var tr := Rect2(0, 640 + ey - th, 360, th)
		var st_h: float = [10.0, 14.0, 18.0][P.text_level]
		felt_view.fit = Vector2(352, 276 + ey - (felt_top - 212.0) - (th - 134.0))
		if felt_view.run != null:
			felt_view.layout()
		var fs: Vector2 = felt_view.size
		felt_home = Vector2(floor(4 + (352 - fs.x) / 2.0), felt_top)
		# Portrait has room for the hint at Large text (Options > Text size).
		P.read_style(status_lbl)
		status_lbl.visible = true
		P.place(status_lbl, Vector2(4, felt_home.y + fs.y + 9), Vector2(352, st_h))
		status_lbl.set_meta("fit_base", P.read_size())
		_fit_status()
		P.place(tray_view, tr.position, tr.size)
		P.place(score_view, tr.position, tr.size)
		P.place(log_box, tr.position, tr.size)
		P.place(bet_lbl, Vector2(10, tr.position.y + 8))
		P.place(denom_box, Vector2(6, tr.position.y + ty0))
		P.place(stack_view, Vector2(6, tr.position.y + sy), Vector2(112, 14 + dy))
		_place_tray_btns(Vector2(6, tr.position.y + bty), 112.0, 20.0)
		_place_layout_btns(Vector2(118, tr.position.y + 8))
		_fit_bays()
		_place_hud_btns()
	_fit_strip()
	_tray_top = tray_view.position.y
	if not zoomed:
		felt_view.position = felt_home
	zoom_lbl.size.x = P.W
	if overlays != null:
		overlays.relayout()
	queue_redraw()
	for c in [hud, balls_view, stack_view, gauge_view, history_view, score_view, tray_view]:
		c.queue_redraw()


## --- Tricks -----------------------------------------------------------------------------------

## A Trick card is 9 x 12 at scale 1; the holder draws them as big as its room allows.
const TRICK_MIN_S := 2.0
const TRICK_MAX_S := 4.5
const RULE_MAX := 58.0   ## a House Rule slot's biggest size in the tray


func _tricks_shown() -> bool:
	var run = main.run
	if run == null or main.in_demo() or main.tutorial_on() or run.puzzle != "":
		return false
	return not run.tricks.is_empty() or run.night >= Content.TRICKS_FROM_NIGHT or not run.table.get("armed", []).is_empty()


## Share the tray out. The BET bay is fixed; the rack and Tricks get a middle bay only while there
## is something to put in it; House Rules take all the rest, drawn as big as they fit, with their
## names under them when one row leaves the room.
func _fit_bays() -> void:
	if tray_view == null or rules_flow == null:
		return
	var tr := Rect2(tray_view.position, tray_view.size)
	if tr.size == Vector2.ZERO:
		return
	var run = main.run
	var top: float = tr.position.y + 6.0
	var bh: float = tr.size.y - 10.0
	var row: float = tr.position.y + (18.0 if portrait else 22.0) + _dy()   # where every bay's contents start
	var x: float = tr.position.x + 126.0
	var right: float = tr.end.x - 4.0
	var waiting: bool = run != null and not run.inventory.is_empty()
	if waiting or _tricks_shown():
		_mid_bay = Rect2(x, top, 120.0 if portrait else 162.0 + floorf(_ex() / 2.0), bh)
		x = _mid_bay.end.x + 4.0
	else:
		_mid_bay = Rect2()
	_rules_bay = Rect2(x, top, right - x, bh)
	P.place(rack_lbl, Vector2(_mid_bay.position.x + 6, top + 1))
	P.place(rack_grid, Vector2(_mid_bay.position.x + 5, row))
	rack_grid.columns = maxi(2, int((_mid_bay.size.x - 6.0) / (_rack_ts() + 4.0)))
	P.place(rules_lbl, Vector2(_rules_bay.position.x + 6, top + 1))
	# The biggest slot that fits every rule, voucher and empty place, in as many rows as that takes.
	var n: int = 5
	if run != null:
		n = maxi(run.relic_slots(), run.felt.house_rules.size()) + run.felt.wheel_rules.size() + run.vouchers.size()
	n = maxi(1, n)
	var w: float = _rules_bay.size.x - 12.0
	var h: float = _rules_bay.end.y - row - 4.0
	var best := 0.0
	var cols := n
	for rows in range(1, 5):
		var c: int = ceili(n / float(rows))
		var px: float = floorf(minf(minf((w + 4.0) / c, (h + 4.0) / rows) - 4.0, RULE_MAX))
		if px > best + 1.0:   # fewer rows win a tie
			best = px
			cols = c
	_rule_px = maxf(best, 18.0)
	var pitch: float = (w + 4.0) / cols
	_rule_names = cols >= n and pitch >= 54.0 and h - _rule_px >= 2.0 * P.label_size() + 4.0
	rules_flow.columns = cols
	rules_flow.add_theme_constant_override("h_separation", int(pitch - _rule_px) if _rule_names else 4)
	var inset: float = floorf((pitch - _rule_px) / 2.0) if _rule_names else 0.0
	P.place(rules_flow, Vector2(_rules_bay.position.x + 6 + inset, row))
	for c in rules_flow.get_children():
		c.custom_minimum_size = Vector2(_rule_px, _rule_px)
	P.place(rules_names, Vector2(_rules_bay.position.x + 6, row + _rule_px + 2), Vector2(w, 2.0 * P.label_size() + 4.0))
	rules_names.visible = _rule_names
	rules_names.queue_redraw()
	tray_view.queue_redraw()
	_fit_tricks()


## Each House Rule's name, centred under its slot, on up to two lines.
func _draw_rule_names(c: Control) -> void:
	var run = main.run
	if run == null or not _rule_names:
		return
	var names: Array = (run.felt.wheel_rules + run.felt.house_rules).map(func(id): return Content.HOUSE_RULES[id].name)
	for _i in range(maxi(0, run.relic_slots() - run.felt.house_rules.size())):
		names.append("")
	names += run.vouchers.map(func(v): return Content.VOUCHERS[v].name)
	var pitch: float = (c.size.x + 4.0) / rules_flow.columns
	var font := P.font()
	var fs: int = P.label_size()
	for i in range(names.size()):
		var lines: Array = [""]
		for word in preload("res://core/lang.gd").tr_text(str(names[i])).to_upper().split(" ", false):
			var joined: String = (lines[-1] + " " + word).strip_edges()
			if lines[-1] == "" or lines.size() == 2 or font.get_string_size(joined, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= pitch - 4.0:
				lines[-1] = joined
			else:
				lines.append(word)
		for k in range(lines.size()):
			Art.text(c, font, Vector2((i + 0.5) * pitch - 2.0, fs + k * (fs + 1)), _fit(font, lines[k], pitch - 3.0), P.FONT, P.CREAM, true)


## The rack's bay holds the Tricks. At the table every chip has to be placed, so the rack is
## usually empty: then the cards take the whole bay. Chips waiting to be placed keep their row at
## the top and the cards sit under it, smaller.
func _fit_tricks() -> void:
	if trick_view == null:
		return
	var run = main.run
	var shown: bool = _tricks_shown() and _mid_bay.size != Vector2.ZERO
	var waiting: bool = run != null and not run.inventory.is_empty()
	rack_lbl.visible = waiting
	rack_grid.visible = waiting
	var top: float = _mid_bay.position.y + 2.0
	if waiting and shown:
		top = rack_grid.position.y + _rack_ts() + 4.0
	P.place(trick_view, Vector2(_mid_bay.position.x + 4, top), Vector2(_mid_bay.size.x - 8, _mid_bay.end.y - top - 2))
	trick_view.visible = shown
	trick_view.queue_redraw()


## How big the cards draw: two side by side under the heading, filling the holder.
func _trick_s() -> float:
	var sz: Vector2 = trick_view.size
	var fs: float = P.label_size()
	var by_h: float = (sz.y - fs - 6.0) / 12.0
	var by_w: float = (sz.x * (0.62 if not portrait else 0.9) / Content.TRICK_SLOTS - 6.0) / 9.0
	return clampf(floorf(minf(by_h, by_w) * 2.0) / 2.0, TRICK_MIN_S, TRICK_MAX_S)


func _trick_slot_rect(i: int) -> Rect2:
	var s: float = _trick_s()
	var card := Vector2(9.0, 12.0) * s
	return Rect2(Vector2(2 + i * (card.x + 6), P.label_size() + 4), card)


func _draw_tricks() -> void:
	var run = main.run
	if run == null:
		return
	var v := trick_view
	var fs: int = P.label_size()
	Art.text(v, P.font(), Vector2(2, fs), "TRICKS %d/%d" % [run.tricks.size(), Content.TRICK_SLOTS], fs, P.DIM)
	var hover: int = int(v.get_meta("hover", -1))
	for i in range(Content.TRICK_SLOTS):
		var r := _trick_slot_rect(i)
		if i < run.tricks.size():
			var ok: bool = run.trick_block(i) == "" and not spinning
			if i == hover or i == _trick_tapped or i == _aim_trick:
				v.draw_rect(r.grow(1), Color(P.GOLD, 0.8), false, 1.0)
			Art.trick_card(v, run.tricks[i], r.get_center(), _trick_s())
			if not ok:
				v.draw_rect(r, Color(0, 0, 0, 0.45))
		else:
			Art.rbox(v, r, Color(P.PANEL, 0.6), Color(P.LINE, 0.25), 2, 1)
	# What's waiting on this spin, beside the cards.
	var armed: Array = run.table.get("armed", [])
	var short := {"double": "TAKE x2", "second": "2ND CHANCE"}
	var bits: Array = armed.map(func(a): return short.get(a, Content.TRICKS[a].name.to_upper()))
	if run.hot_square() != "":
		bits.push_front("HOT %s x%d" % [_bet_name(run.hot_square()), int(Content.HOT_SQUARE_MULT)])
	if not run.tell_pockets().is_empty():
		bits.push_front("TELL %d" % int(run.table.peek))
	if not bits.is_empty():   # beside the cards if there's room, else under them
		var last := _trick_slot_rect(Content.TRICK_SLOTS - 1)
		var x0: float = last.end.x + 6
		var y0: float = last.position.y
		if v.size.x - x0 < 56.0:
			x0 = 2.0
			y0 = last.end.y + 2.0
		for k in range(bits.size()):
			Art.text(v, P.font(), Vector2(x0, y0 + (k + 1) * (fs + 1)), bits[k], fs, P.GOLD)


func _trick_at(at: Vector2) -> int:
	for i in range(mini(main.run.tricks.size(), Content.TRICK_SLOTS)):
		if _trick_slot_rect(i).grow(1).has_point(at):
			return i
	return -1


func _trick_input(e: InputEvent) -> void:
	var run = main.run
	if e is InputEventMouseMotion:
		var i := _trick_at(e.position)
		if i != int(trick_view.get_meta("hover", -1)):
			trick_view.set_meta("hover", i)
			trick_view.queue_redraw()
			if i >= 0:
				main.card_near(trick_view, InfoCard.for_trick(run.tricks[i]))
				var why: String = run.trick_block(i)
				_status("Click to play %s. %s" % [Content.TRICKS[run.tricks[i]].name, why] if why != "" else "Click to play %s: %s" % [Content.TRICKS[run.tricks[i]].name, Content.TRICKS[run.tricks[i]].desc])
			else:
				main.hide_card()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _trick_at(e.position)
		if i < 0:
			return
		if main.touch_mode and _trick_tapped != i:   # touch: the first tap shows its card
			_trick_tapped = i
			main.card_near(trick_view, InfoCard.for_trick(run.tricks[i]))
			_status("Tap again to play %s." % Content.TRICKS[run.tricks[i]].name, true)
			trick_view.queue_redraw()
			return
		play_trick(i)
		accept_event()


## Stop waiting for Hot Square's spot (the card stays in its slot).
func _cancel_aim() -> void:
	if _aim_trick < 0:
		return
	_aim_trick = -1
	_status("Hot Square put away.", true)
	trick_view.queue_redraw()


## Play trick slot `i` (a click, a second tap, or the smoke test). Hot Square first waits for a
## spot: the next click on the felt (`key`) heats it.
func play_trick(i: int, key: String = "") -> bool:
	var run = main.run
	_trick_tapped = -1
	if spinning:
		return false
	var why: String = run.trick_block(i)
	if why != "":
		_status(why, true)
		Sfx.play("deny")
		return false
	var id: String = run.tricks[i]
	if Content.TRICKS[id].get("aim", false):
		if key == "":
			_aim_trick = i
			Sfx.play("click")
			_status("%s: click a spot on the felt (right-click or Esc to cancel)." % Content.TRICKS[id].name, true)
			trick_view.queue_redraw()
			return false
		if not run.hot_ok(key):
			_refuse(key, "Not a spot you can bet on.")
			return false
		_aim_trick = -1
	var at: Vector2 = main.fx.local(trick_view.get_global_transform() * _trick_slot_rect(i).get_center())
	if not run.play_trick(i, key):
		return false
	main.hide_card(true)
	Sfx.play("buy")
	main.fx.burst(at, 16, [P.VIOLET, P.GOLD, P.CREAM])
	main.fx.pop_text(at - Vector2(0, 34), Content.TRICKS[id].name.to_upper(), P.VIOLET.lightened(0.35), 1.4)
	var msg: String = {"tell": "The Tell: the ball will land in one of the lit numbers.",
		"sleeve": "+2 wild chips in your hand, this spin.",
		"hot": "Hot Square: everything on %s pays x%d this spin." % [_bet_name(key), int(Content.HOT_SQUARE_MULT)],
		"double": "Double Down: this spin's Take x2.",
		"second": "Second Chance: if this ball misses every bet, it's thrown again."}.get(id, "")
	refresh()
	_status(msg, true)
	return true


## The top bar's buttons: MENU, speed and i share the plaque's height and centre line, with 4px
## gaps, right-aligned to the screen's margin.
func _place_hud_btns() -> void:
	var bh: float = _bar_h()
	var x: float = P.W - P.MARGIN
	for pair in [[menu_btn, 40.0, "MENU"], [speed_btn, 26.0, ">>>"], [info_btn, 20.0, "i"], [odds_btn, 20.0, "%"]]:
		var b: Button = pair[0]
		var w: float = maxf(pair[1], P.font().get_string_size(pair[2], HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 10.0)
		b.custom_minimum_size = Vector2(w, bh)
		x -= w
		P.place(b, Vector2(x, 3), Vector2(w, bh))
		x -= 4.0


## Landscape: the Take meter runs from the plaque to the cash, which sits right-aligned before
## the buttons (room kept for a four-digit sum).
func _meter_rect() -> Rect2:
	var bh: float = _bar_h()
	if portrait:
		return Rect2(P.MARGIN, 5 + bh, P.W - 2.0 * P.MARGIN, bh)
	var cash_room: float = P.title_font().get_string_size("$8,888", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	return Rect2(MID_X, 3, maxf(120.0, _hud_left() - 8.0 - cash_room - 8.0 - MID_X), bh).grow_individual(0, 2, 0, 2)


## The left edge of the top bar's buttons (the cash sits just before them).
func _hud_left() -> float:
	return odds_btn.position.x


## Portrait: the night plaque runs from the margin to the cash (room kept for a four-digit sum).
func _plaque_w_portrait() -> float:
	var cash_room: float = P.title_font().get_string_size("$8,888", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	return maxf(120.0, _hud_left() - 8.0 - cash_room - 8.0 - P.MARGIN)


## How much taller a row of small text is than at 8px (0, 4 or 8: Options > Text size, phones).
func _dy() -> float:
	return float(P.label_size() - P.FONT)


func _gauge_compact() -> bool:
	return portrait and _dy() > 0.0


func _gauge_h() -> float:
	var lh: float = float(P.label_size())
	return (2.0 * lh + 20.0) if _gauge_compact() else 56.0 + 3.0 * _dy()


## Does the twist / side-job panel take room over the felt? (Portrait with bigger text only
## gives it room when one is up; otherwise the felt moves up into it.)
var _panel_room := true


## The top bars' height (the night plaque, the payment meter).
func _bar_h() -> float:
	return 18.0 + _dy()


## A text baseline that centres small text in a row `h` tall starting at `top`.
static func _base(top: float, h: float) -> float:
	return top + round((h + P.label_size() * 0.75) / 2.0) + 1.0


## The extra width (landscape) or height (portrait) a long phone's play area has over 640.
func _ex() -> float:
	return 0.0 if portrait else maxf(0.0, P.W - 640.0)


func _ey() -> float:
	return maxf(0.0, P.H - 640.0) if portrait else 0.0


## Where the free-chip offer sits: over the tray, leaving the whole felt in view for its previews.
func offer_rect() -> Rect2:
	return Rect2(4, _tray_top - 6, 352, 646 + _ey() - _tray_top - 4) if portrait else Rect2(186, _tray_top - 12, 450 + _ex(), 368 - _tray_top)


## UNDO / REBET / CLEAR under the bet chips: one row of three at 8px text; with bigger text,
## UNDO and CLEAR on one row and the REBET switch under them, so the words still fit the bay.
func _place_tray_btns(at: Vector2, w: float, h0: float) -> void:
	var h: float = h0 + _dy()
	for b in [undo_btn, rebet_btn, clear_btn]:
		b.add_theme_font_size_override("font_size", P.label_size())
	if _dy() <= 0.0:
		P.place(undo_btn, at, Vector2(31, h))
		_rebet_w = 46.0
		_style_rebet()
		P.place(rebet_btn, at + Vector2(33, 0), Vector2(46, h))
		P.place(clear_btn, at + Vector2(81, 0), Vector2(31, h))
		return
	var bw: float = floor((w - 2.0) * 0.47)   # CLEAR is a letter longer than UNDO
	P.place(undo_btn, at, Vector2(bw, h))
	P.place(clear_btn, at + Vector2(bw + 2, 0), Vector2(w - bw - 2, h))
	_rebet_w = w   # REBET ON/OFF is the longest word: it gets the whole second row
	_style_rebet()
	P.place(rebet_btn, at + Vector2(0, h + 2), Vector2(w, h))


## The 1 2 3 layout slots, right-aligned to `top_right` on the BET heading's row.
func _place_layout_btns(top_right: Vector2) -> void:
	var h: float = 10.0 + _dy()
	var w: float = 14.0 + _dy()
	for i in range(layout_btns.size()):
		var b = layout_btns[layout_btns.size() - 1 - i]
		b.add_theme_font_size_override("font_size", P.label_size())
		P.place(b, Vector2(top_right.x - (i + 1) * w - i * 2.0, top_right.y), Vector2(w, h))
	_style_layouts()


## Filled slots read gold, empty ones dim.
func _style_layouts() -> void:
	if main == null or main.run == null:
		return
	for i in range(layout_btns.size()):
		var full: bool = not main.profile.layout(main.run.wheel_id, i).is_empty()
		layout_btns[i].add_theme_color_override("font_color", P.GOLD if full else P.DIM)


func _layout_hint(i: int) -> void:
	var l: Dictionary = main.profile.layout(main.run.wheel_id, i)
	if l.is_empty():
		_status("Layout %d is empty: lay some bets, then click it (or press Ctrl+%d) to save them here." % [i + 1, i + 1])
	else:
		var n := 0
		for k in l:
			n += int(l[k])
		_status("Layout %d: %d chip%s on %d spot%s. Click (or %d) to lay it; right-click (Ctrl+%d) saves over it." % [i + 1, n, "" if n == 1 else "s", l.size(), "" if l.size() == 1 else "s", i + 1, i + 1])


## Right-click, or a long press on a touch screen, saves.
var _layout_press := -1.0
func _layout_input(e: InputEvent, i: int) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		_layout_slot(i, true)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenTouch:
		if e.pressed:
			_layout_press = Time.get_ticks_msec() / 1000.0
		elif _layout_press > 0.0 and Time.get_ticks_msec() / 1000.0 - _layout_press > 0.5:
			_layout_press = -1.0
			_layout_slot(i, true)
			get_viewport().set_input_as_handled()


## A layout slot: `save` stores the bets on the felt; otherwise an empty slot saves (when there
## are bets to save) and a full one is laid down.
func _layout_slot(i: int, save: bool) -> void:
	var run = main.run
	if run == null or spinning or run.phase != RunState.Phase.TABLE or main.dialogue.is_open():
		return
	var mine: Dictionary = run.current_layout()
	var have: Dictionary = main.profile.layout(run.wheel_id, i)
	if save or have.is_empty():
		if mine.is_empty():
			_status("Lay some bets first, then save them to layout %d." % (i + 1), true)
			Sfx.play("click")
			return
		main.profile.save_layout(run.wheel_id, i, mine)
		main.save_profile()
		_style_layouts()
		layout_btns[i].call("punch")
		Sfx.play("chip_place", 1.3)
		_status("Saved to layout %d. Click it on any spin of this wheel to lay it again." % (i + 1), true)
		return
	if run.is_called_spin():
		return
	var got: Dictionary = run.apply_layout(have)
	bet_history.clear()
	Sfx.play("chip_place")
	_status("Layout %d down: %d chip%s.%s" % [i + 1, got.placed, "" if got.placed == 1 else "s",
		(" %d didn't fit your hand or this table." % got.short) if got.short > 0 else ""], true)
	refresh()


func _auto_rebet() -> bool:
	return main != null and main.profile != null and bool(main.profile.settings.get("auto_rebet", true))


## REBET is a switch: ON lays your last bets again by itself after every spin. Gold when on.
var _rebet_w := 46.0   ## the REBET switch's slot in the tray


func _style_rebet() -> void:
	if rebet_btn == null:
		return
	var on: bool = _auto_rebet()
	var t: String = "REBET ON" if on else "REBET OFF"
	var f: Font = rebet_btn.get_theme_font("font")
	var fs: int = P.label_size()
	if f != null and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > _rebet_w - 8.0:
		t = "REBET" if on else "NO REB"
	rebet_btn.clip_text = true
	rebet_btn.text = t
	rebet_btn.add_theme_color_override("font_color", P.GOLD if on else P.DIM)


func _btn_rows_h(h0: float) -> float:
	var h: float = h0 + _dy()
	return h if _dy() <= 0.0 else 2.0 * h + 2.0


var _tray_top := 506.0   ## where the tray starts (relayout), for the free-chip box over it


## Rack chip size in the tray: bigger at Large text and on a phone, capped so three still fit
## across a bay beside the Tricks.
func _rack_ts() -> float:
	if not _tricks_shown() and main.run != null and main.run.inventory.size() <= (3 if portrait else 6):
		return 34.0 if portrait else 46.0   # the bay to themselves: big enough to read and grab
	return minf((30.0 if portrait else 25.0) * P.ui_k(), 36.0 if portrait else 34.0)


## Where betting chips fly from and back to: the stack.
func stack_at() -> Vector2:
	return stack_view.position + Vector2(60, 7)


## The middle of the payment bar (for coins flying into it).
func meter_center() -> Vector2:
	return Vector2(180, 31) if portrait else Vector2(MID_X + 150, 12)


func _canvas(pos: Vector2, sz: Vector2, fn: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(c, pos, sz)
	c.draw.connect(fn.bind(c))
	add_child(c)
	return c


## The guided first run lights only the spots this step wants (the rest dims).
func _tutorial_light(run) -> void:
	if not main.tutorial_on():
		return
	var lit: Array = main.tutorial.lit_keys(run.felt.board)
	if lit.is_empty():
		return
	if felt_view.legal.is_empty() and felt_view.twins.is_empty():
		Placing.mark_keys(felt_view, lit)
	else:
		for k in felt_view.legal.keys():
			if k not in lit:
				felt_view.legal.erase(k)
		felt_view.queue_redraw()


func _hint() -> String:
	if main.tutorial_on() and main.tutorial.is_action():
		return ""   # (the card says it)
	if selected_item >= 0 and selected_item < main.run.inventory.size():
		var kind: String = main.run.inventory[selected_item].kind
		return "Holding %s. %s" % [Content.CHIPS[kind].name, Content.place_hint(kind)]
	return ""   # nothing to say: the line stays empty (the controls are in How to Play)


func _has_bets() -> bool:
	for c in main.run.felt.chips:
		if c.is_bet():
			return true
	return false


func _on_undo() -> void:
	if main.in_demo():   # the demo felts are look, don't touch
		return
	var run = main.run
	if spinning or main.dialogue.is_open() or bet_history.is_empty():
		return
	var last: Dictionary = bet_history.pop_back()
	if run.unbet(last.key, last.amount) > 0:
		_chips_home(last.key)
		Sfx.play("undo")
	refresh()


## Is there anything REBET would put back: a spot from the last layout that's short, with
## chips in the stack to cover it?
func _can_rebet() -> bool:
	var run = main.run
	if run.table.stack <= 0:
		return false
	for key in run.last_bets:
		var have := 0
		for c in run.felt.chips_on(key):
			if c.is_bet():
				have += c.value
		if have < int(run.last_bets[key]):
			return true
	return false


## The REBET switch: flips auto-rebet. Turning it on also lays the last bets again right now.
func _on_rebet() -> void:
	if main.in_demo() or spinning or main.dialogue.is_open():
		return
	var on: bool = not _auto_rebet()
	main.profile.settings["auto_rebet"] = on
	main.save_profile()
	Sfx.play("click")
	_style_rebet()
	_status("REBET on: your last bets go down again after every spin." if on else "REBET off: the felt starts clear after every spin.")
	if on:
		_lay_last_bets()
	else:
		refresh()


## Lay the last spin's whole layout again, as far as the hand goes. Each spot it fills is
## one step for UNDO.
func _lay_last_bets() -> void:
	var run = main.run
	var before := {}
	for key in run.last_bets:
		before[key] = run.felt.bet_value_on(key)
	if main.tutorial_on() and main.tutorial.want() != "spin_free":   # guided steps place their own bets
		return
	if run.rebet() <= 0:
		return
	for key in before:
		var got: int = run.felt.bet_value_on(key) - int(before[key])
		if got > 0:
			bet_history.append({"key": key, "amount": got})
	Sfx.play("chip_place")
	refresh()


func _on_clear() -> void:
	if main.in_demo():   # the demo felts are look, don't touch
		return
	var run = main.run
	if spinning or main.dialogue.is_open():
		return
	bet_history.clear()
	var keys: Array = run.felt.chips.filter(func(c): return c.is_bet() and not pinned.has(c.bet)).map(func(c): return c.bet)
	if run.clear_bets(pinned.keys()):
		for k in keys:
			_chips_home(k)
		Sfx.play("clear_all")
		refresh()


## Hover previews on the felt:
##  - placing a rack chip: cyan on every pocket it would pay on from this square
##  - a number: gold on every bet and chip that would score if it hit, and the Take it would make
##  - a square with your permanent chips: cyan on the pockets those chips pay on
func _on_hover(k: String) -> void:
	felt_view.preview = {}
	# Chips you own on this spot: show what they do.
	var perms: Array = Placing.perms_on(main.run, k) if k != "" and main.run.felt.board.has_bet(k) else []
	if perms.is_empty() or spinning or selected_item >= 0:
		main.hide_card()
	else:
		var d := InfoCard.for_square(perms, main.run)
		main.card_at_felt(felt_view, k, d)
	if k == "" or spinning:
		_status(felt_view.describe(k) if k != "" else _hint())
		felt_view.queue_redraw()
		return
	var run = main.run
	var B = run.felt.board
	var txt: String = felt_view.describe(k)
	if selected_item >= 0 and selected_item < run.inventory.size():
		var item: Dictionary = run.inventory[selected_item]
		if run.can_place_chip(item.kind, k):
			var ps = Preview.pays_on_try(run.felt, item.kind, k, item.value, item.get("flaw", ""), 2000)
			if ps == null:   # still working: step it a few ms a frame, then show it
				_pay_job = {"key": k, "kind": item.kind, "value": item.value, "flaw": item.get("flaw", "")}
				txt = "%s here: working out where it pays..." % Content.CHIPS[item.kind].name
			else:
				_pay_job = {}
				for p in ps:
					felt_view.preview[Board.straight_key(p)] = P.CYAN
				txt = "%s here pays on %d of %d pockets" % [Content.CHIPS[item.kind].name, ps.size(), B.pockets.size()]
		else:
			txt = "%s can't go here" % Content.CHIPS[item.kind].name
	else:
		var need := []
		for c in run.felt.chips_on(k):
			if not c.is_bet():
				var ps = Preview.chip_pays_cached(run.felt, c.id)
				if ps == null:
					need.append(c.id)
					continue
				for p in ps:
					felt_view.preview[Board.straight_key(p)] = P.CYAN
		_jobs = Preview.jobs_for(run.felt, need)
		_jobs_key = k
		if Board.is_straight(k) and Preview.spins_ready(run.felt):
			var f := Preview.fires_at(run.felt, Board.straight_number(k))
			for fk in f.keys:
				felt_view.preview[fk] = P.GOLD
			if f.take > 0.0 or f.cash > 0:
				txt += "   |   if %s hits: +%s Take%s" % [B.label(Board.straight_number(k)), P.num(f.take), ("  +$%d" % f.cash) if f.cash > 0 else ""]
	_status(txt)
	felt_view.queue_redraw()


## The guides' coach (core/lessons.gd) points at these by name.
## Where the coach's card goes: over the House Rules bay (over the room, up top, for the nudge).
func coach_dock() -> Dictionary:
	if nudge_bar != null:
		if portrait:
			return {"rect": Rect2(4, 24, P.W - 8.0, 80), "top": true}
		return {"rect": Rect2(P.W + _ex() - 236.0, 26, 230, 80), "top": true}
	var tr := Rect2(tray_view.position, tray_view.size)
	var x: float = tr.position.x + 126.0
	if score_view.visible:   # under the total just counted, over its lines
		x = tr.position.x + 4.0
	return {"rect": Rect2(x, tr.position.y + 4.0, tr.end.x - 4.0 - x, tr.size.y - 6.0)}


func coach_target(name: String):
	match name:
		"nudge":
			return nudge_bar.best_cell() if nudge_bar != null else null
		"wheel":
			return wheel_view
		"hud":
			return hud
		"balls":
			return balls_view
		"felt":
			return felt_view
		"rack":
			return rack_grid
		"bet":
			return denom_box
		"gauges":
			return gauge_view
		"spin":
			return spin_btn
		"offer":
			return overlays.offer_panel
		"boss":
			return boss_panel
		"job":
			return job_panel
		"rules":
			return rules_flow
		"stack":
			return stack_view
		"rebet":
			return rebet_btn
		"cash":   # the $ figure in the HUD (drawn there, so a rect round it)
			var cash_room: float = P.title_font().get_string_size("$8,888", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
			var at := Vector2(_hud_left() - 8.0 - cash_room, 0)
			return hud.get_global_transform() * Rect2(at + Vector2(-3, 2), Vector2(cash_room + 6.0, _bar_h()))
	return null


## Work out the HUD's odds, Take per spin and rings for this layout within `budget_usec`.
func _run_analysis(budget_usec: int) -> void:
	var run = main.run
	if spinning or run.phase != RunState.Phase.TABLE or run.table.is_empty():
		_analysis_dirty = false
		_analysis_stage = 0
		_odds_job = null
		return
	# In steps, one per frame, so a crowded late-game felt never stalls a frame: the pockets a
	# few at a time (one budget for the felt and its plain-ball copy together), then the odds,
	# then the rings.
	var t0 := Time.get_ticks_usec()
	if _analysis_stage == 0:
		if not Preview.fill_spins(run.felt, budget_usec):
			return
		if not run.felt.ball.is_empty() and not Balls.is_plain(run.felt.ball):
			if _plain_felt == null:
				_plain_felt = run.felt.copy()
				_plain_felt.ball = {}
			if not Preview.fill_spins(_plain_felt, maxi(0, budget_usec - (Time.get_ticks_usec() - t0))):
				return
		_plain_felt = null
		_analysis_stage = 1
		return
	if _analysis_stage == 1:
		var t: Dictionary = run.table
		take_per_spin = run.expected_value().take
		var need: float = run.press_need() if run.is_paid() else float(t.target - t.take)
		var throws: int = 1 if run.is_paid() else int(t.spins_left)
		if run.nudges_left() > 0 and need > 0.0 and throws > 0 and not run.felt.board.def.get("twin", false) and not main.in_demo():
			if _odds_job == null:   # the best use of the nudges counts too: a few ms a frame
				_odds_job = Odds.Nudged.new()
				_odds_job.begin(run.felt, need, throws, run.upcoming_balls(), run.nudges_left())
				return
			if not _odds_job.step(budget_usec):
				return
			chance = _odds_job.result
			_odds_job = null
		else:
			chance = Odds.hit_chance(run.felt, need, throws, run.upcoming_balls())
		if run.is_paid():
			_status(_press_text())
			gauge_view.queue_redraw()
		_analysis_stage = 2
		hud.queue_redraw()
		return
	_analysis_dirty = false
	_analysis_stage = 0
	_odds_job = null
	_mark_clearing()
	hud.queue_redraw()
	felt_view.queue_redraw()


var _click_frame := -1     ## the frame a click was answered in: it repaints the felt, so the odds wait for the next
var _odds_job = null       ## the pay-off chance being worked out
var _analysis_stage := 0   ## 0 pockets, 1 odds, 2 rings
var _plain_felt = null     ## the felt with a plain ball, while its pockets are worked out


## Gold rings on the bets that could pay the rest of the table in one hit.
func _mark_clearing() -> void:
	var run = main.run
	felt_view.ring_keys = {}
	for k in pinned.keys():
		if not run.felt.chips_on(k).any(func(c): return c.is_bet()):
			pinned.erase(k)
	felt_view.pinned = pinned
	if spinning or run.phase != RunState.Phase.TABLE or run.table.is_empty():
		return
	var need: float = run.press_need() if run.is_paid() else run.table.target - run.table.take
	var ps := Preview.clearing_pockets(run.felt, need)
	if ps.is_empty():
		return
	var B = run.felt.board
	for c in run.felt.chips:
		if B.bet(c.bet).numbers.any(func(n): return n in ps):
			felt_view.ring_keys[c.bet] = true


## Where the betting stack sits (the chip towers in the left column), for chips flying to/from it.


## Chips going back from a square to the stack.
func _chips_home(key: String) -> void:
	main.fx.fly(main.fx.local(felt_view.key_global(key)), stack_at(), P.CREAM, 2)


## The novel wheels' state on the wheel drawing: crooked widths, the Carousel's arc.
func _sync_wheel(run) -> void:
	wheel_view.weights = run.felt.weights
	wheel_view.arc = run.felt.arc_pockets()
	wheel_view.next_arc = run.felt.arc_pockets(1)
	wheel_view.twin = run.felt.board.def.get("twin", false)
	if not spinning and not run.table.is_empty():
		var nb: Dictionary = run.next_ball()
		wheel_view.ball_kind = "ivory" if run.felt.boss_is("juggle") else nb.kind
		wheel_view.ball_eng = "" if run.felt.boss_is("juggle") else nb.get("eng", "")
	wheel_view.queue_redraw()


var status_pin := 0.0   ## seconds a refusal stays on the status line before hovering can replace it


func _status(s: String, force: bool = false) -> void:
	if status_pin > 0.0 and not force:
		return
	status_lbl.text = s if s != "" else _hint()
	_fit_status()


## The Enforcer / side-job strip: the twist starts right after the name, and long lines shrink
## to fit rather than lose their end (the card has the full text either way).
func _fit_strip() -> void:
	var f: Font = boss_name.get_theme_font("font")
	var x: float = 32.0 + f.get_string_size(boss_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	boss_lbl.position.x = x
	boss_lbl.size.x = boss_panel.size.x - x - 4.0
	if f.get_string_size(job_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > job_lbl.size.x - 2.0 and boss_card.has("short"):
		job_lbl.text = boss_card.short   # a condition and a side job at once: just their names
	for l in [boss_lbl, job_lbl]:
		l.add_theme_font_size_override("font_size", Art.fit_size(f, [l.text], P.label_size(), l.size.x - 2.0))


## One line under the felt: long hover lines shrink to fit its width instead of running off.
func _fit_status() -> void:
	if not status_lbl.has_meta("fit_base") or status_lbl.size.x <= 0.0:
		return
	var f: Font = status_lbl.get_theme_font("font")
	var t: String = status_lbl.text.to_upper() if status_lbl.uppercase else status_lbl.text
	status_lbl.add_theme_font_size_override("font_size", Art.fit_size(f, [t], int(status_lbl.get_meta("fit_base")), status_lbl.size.x - 2.0))


func _process(delta: float) -> void:
	if not visible:
		return
	meter_pulse = maxf(0.0, meter_pulse - delta * 2.5)
	status_pin = maxf(0.0, status_pin - delta)
	meter_paid_flash = maxf(0.0, meter_paid_flash - delta * 1.2)
	score_pop = maxf(0.0, score_pop - delta * 5.0)
	if base_pop > 0.0 or mult_pop > 0.0 or score_jitter > 0.0:
		base_pop = maxf(0.0, base_pop - delta * 4.0)
		mult_pop = maxf(0.0, mult_pop - delta * 3.0)
		score_jitter = maxf(0.0, score_jitter - delta * 8.0)
		score_view.queue_redraw()
	if climb_t >= 0.0:   # the total, climbing its ladder rung by rung
		var was_c: float = floor(shown_score)
		climb_t += delta
		shown_score = Moments.climb_value(spin_score, title_payment, climb_t / climb_dur)
		if floor(shown_score) != was_c:
			score_pop = maxf(score_pop, 0.32)
		var tier_now: int = Moments.win_tier(shown_score, title_payment)
		while climb_tier < tier_now:
			climb_tier += 1
			if rung_passed.is_valid():
				rung_passed.call(climb_tier)
		if climb_t >= climb_dur:
			climb_t = -1.0
			shown_score = spin_score
		count.on_climb(shown_score)
		_score_escalate(delta)
		score_view.queue_redraw()
	elif not is_equal_approx(shown_score, spin_score):
		var gap: float = absf(spin_score - shown_score)
		var was: float = floor(shown_score)
		# Fast while it's far off, slowing for the last few digits: the big numbers land with weight.
		shown_score = move_toward(shown_score, spin_score, maxf(2.0, gap * (9.0 if gap > 12.0 else 4.0)) * delta)
		if floor(shown_score) != was and spin_score > shown_score:
			score_pop = maxf(score_pop, 0.32)
		_score_escalate(delta)
		score_view.queue_redraw()
	elif spin_score_vis and Moments.win_tier(shown_score, title_payment) >= 1:
		score_view.queue_redraw()   # a big number keeps dancing while it's up
	score_slam = maxf(0.0, score_slam - delta * 3.0)
	var cash: int = _counting.get("cash", main.run.cash)
	if shown_cash < 0.0:
		shown_cash = cash
	elif not is_equal_approx(shown_cash, cash):
		var next := move_toward(shown_cash, cash, maxf(4.0, absf(cash - shown_cash) * 3.0) * delta)
		if cash > shown_cash and int(next) != int(shown_cash):
			Sfx.play("cash", 1.4)  # a coin tick for every dollar counted up
		shown_cash = next
	# Music tension: rises on the last two balls and when the payment is within reach.
	var tb: Dictionary = main.run.table
	if main.run.phase == RunState.Phase.TABLE and not tb.is_empty():
		var need: float = tb.target - tb.take
		var lvl := 0.0
		if tb.spins_left <= 1:
			lvl = 1.0
		elif tb.spins_left == 2:
			lvl = 0.6
		if need > 0.0 and need <= tb.target * 0.3:
			lvl = maxf(lvl, 0.5)
		Sfx.set_tension(lvl)
		# The band builds as the counted Take climbs toward the payment; a miss sends it back to the chords.
		Sfx.set_build(Sfx.build_for(shown_take, float(tb.target), int(tb.get("cold", 0)) > 0) if main.profile.settings.get("music_builds", true) else 3)
	else:
		Sfx.set_tension(0.0)
		Sfx.set_build(3)
	# The SPIN button breathes while it's ready and bets are down.
	# The SPIN button glows hot (chasing bulbs, a hop now and then) while it's ready and bets are down.
	spin_btn.set("hot_ready", not spin_btn.disabled and _has_bets())
	# The HUD counts every frame while a number moves; otherwise its glows only breathe.
	var counting: bool = spinning or not is_equal_approx(shown_cash, cash) or meter_pulse > 0.0 or meter_paid_flash > 0.0
	if counting or P.ambient():
		hud.queue_redraw()
		stack_view.queue_redraw()
		balls_view.queue_redraw()   # the next ball's ring breathes; special balls shimmer
		if not _counting.is_empty():
			gauge_view.queue_redraw()   # the goal counts down with the total
	# Background sums, all out of one slice of the frame (Preview.frame_left), what you're pointing at first.
	# A rack chip held over a square: where it would pay, a few pockets a frame.
	if not _pay_job.is_empty():
		if felt_view.hover_key != _pay_job.key or spinning or selected_item < 0:
			_pay_job = {}
		else:
			var pt := Time.get_ticks_usec()
			var pays = Preview.pays_on_try(main.run.felt, _pay_job.kind, _pay_job.key, _pay_job.value, _pay_job.flaw, Preview.frame_left())
			Preview.spend(pt)
			if pays != null:
				var hk: String = _pay_job.key
				_pay_job = {}
				_on_hover(hk)
	# The hovered square's chips: where they pay, a few pockets a frame; then the card fills in.
	if not _jobs.is_empty():
		if felt_view.hover_key != _jobs_key or spinning:
			_jobs = []
		elif Preview.frame_left() > 0:
			var jt := Time.get_ticks_usec()
			var ready: bool = Preview.step_jobs(_jobs, Preview.frame_left())
			Preview.spend(jt)
			if ready:
				_jobs = []
				_on_hover(_jobs_key)
	# The HUD's odds and rings for a new layout, a few milliseconds a frame.
	if _analysis_dirty and Preview.frame_left() > 0 and Engine.get_process_frames() != _click_frame:
		var at := Time.get_ticks_usec()
		_run_analysis(Preview.frame_left())
		Preview.spend(at)
	# Streaks warm the room; a cold run cools it.
	if main.run.phase == RunState.Phase.TABLE and not tb.is_empty() and main.backdrop != null and main.big_fx():
		main.backdrop.tint(clampf(int(tb.get("streak", 0)) / 5.0, 0.0, 1.0), clampf((int(tb.get("cold", 0)) - 1) / 4.0, 0.0, 1.0))
	# The last ball: the edge of the screen breathes, and one of the guides watches from the corner.
	var last: bool = main.run.phase == RunState.Phase.TABLE and not tb.is_empty() and tb.spins_left == 1 and tb.take < tb.target
	if last and main.big_fx():
		main.fx.edge_pulse(P.DANGER, 0.25 + 0.2 * sin(Time.get_ticks_msec() / 260.0))
	guide_k = move_toward(guide_k, 1.0 if last else 0.0, delta * 3.0)
	if main.big_fx() or guide_k < main.fx.corner_k:
		main.fx.corner_k = guide_k
		var mei: bool = int(main.run.night + main.run.table_idx) % 2 == 1
		main.fx.corner_who = "Auntie Mei" if mei else "Uncle Wei"
		main.fx.corner_text = "Last ball. Come on, red!" if mei else "Last ball. Come on, black!"
	if counting or P.ambient():
		balls_view.queue_redraw()
		tray_view.queue_redraw()
	score_view.mouse_filter = Control.MOUSE_FILTER_STOP if spin_score_vis and score_view.visible else Control.MOUSE_FILTER_IGNORE
	if spin_score_vis and score_follow:
		var most: float = maxf(0.0, score_rows.size() * SCORE_ROW_H - (score_view.size.y - SCORE_LIST_Y - 3.0))
		if absf(score_scroll - most) > 0.5:
			score_scroll = move_toward(score_scroll, most, maxf(60.0, (most - score_scroll) * 10.0) * delta)
			score_view.queue_redraw()
	if spinning:
		score_view.queue_redraw()
	elif score_hold > 0.0:
		score_hold -= delta
		if score_hold <= 0.0:
			score_view.visible = false
			spin_score_vis = false


# --- Refresh ----------------------------------------------------------------------

func refresh() -> void:
	var run = main.run
	if run.phase != RunState.Phase.TABLE and not spinning:
		return
	felt_view.marks = main.profile.settings.cb_marks
	room.crowd_on = bool(main.profile.settings.get("crowd", true))
	room.still = int(main.profile.settings.get("motion", 0)) == 2
	if run.phase == RunState.Phase.TABLE and int(run.table.get("spins_used", 0)) == 0 and not spinning:
		room.reset()   # a new table: the lamp comes back up
	var odds_on: bool = bool(main.profile.settings.get("odds_view", false))
	if felt_view.odds_on != odds_on:
		felt_view.set_odds(odds_on)
	odds_btn.add_theme_color_override("font_color", P.GOLD if odds_on else P.CREAM)
	_fit_bays()
	felt_view.tell = run.tell_pockets()
	felt_view.hot = run.hot_square()
	if _aim_trick >= run.tricks.size() or run.phase != RunState.Phase.TABLE:
		_aim_trick = -1
	for lb in layout_btns:   # saved layouts wait until the guided night is over
		lb.visible = not main.tutorial_on() and not main.in_demo() and run.puzzle == ""
	_style_layouts()
	var bid: String = run.wheel_id
	if board_id != bid or felt_view.run != run:
		felt_view.run = run
		felt_view.layout()
		wheel_view.board = run.felt.board
		board_id = bid
		relayout(portrait)   # the felt's size moves what sits around it
	var tk := "%d-%s-%d-%d" % [run.run_seed, run.wheel_id, run.night, run.table_idx]
	# A table nobody has spun yet is always a fresh start, even if its key matches the last one.
	var fresh: bool = not spinning and int(run.table.get("spins_used", 0)) == 0 and (not history.is_empty() or last_pocket != -99)
	if tk != table_key or fresh:
		table_key = tk
		_counting = {}
		history = []
		score_rows = []
		spin_score_vis = false
		spin_score = 0.0
		shown_score = 0.0
		spin_base = 0.0
		spin_mult = 1.0
		score_totalled = false
		climb_t = -1.0
		score_hold = 0.0
		last_pocket = -99
		last_pocket2 = -99
		wheel_view.result = -99
		wheel_view.result2 = -99
		# A new table starts clean: the last table's numbers and spin result must not linger
		# (these panels only redraw when asked).
		for v in [history_view, score_view, gauge_view, hud, wheel_view]:
			if v:
				v.queue_redraw()
		log_box.clear()
		log_box.append_text("[color=#f2c14e]%s[/color]\n" % run.message)
	felt_view.targets = []
	# Guided run: a spin that needs a bet goes back to the betting step if they all came off.
	if main.tutorial_on() and not spinning and main.tutorial.check_bets(run.felt):
		pass
	# Guided run: the chip this step wants placed is already in your hand.
	if main.tutorial_on() and main.tutorial.want() in ["place_even", "place_perm"] and not spinning:
		var want_kind: String = "even_stevens" if main.tutorial.want() == "place_even" else "perm"
		for i in range(run.inventory.size()):
			if run.inventory[i].kind == want_kind:
				selected_item = i
				break
	_sync_wheel(run)
	main.tutorial_prompt.call_deferred()
	felt_view.queue_redraw()
	var t: Dictionary = run.table
	if not spinning:
		shown_take = t.take
		# The odds, Take per spin and "could clear" rings need every pocket resolved: worked
		# out a few milliseconds a frame (in _process) so a crowded felt never stalls a click.
		_analysis_dirty = true
		_analysis_stage = 0
		_odds_job = null
		_plain_felt = null
		_click_frame = Engine.get_process_frames()
		if Preview.frame_left() > 0:   # (a short start only: this frame also repaints for the click)
			var at := Time.get_ticks_usec()
			_run_analysis(mini(2000, Preview.frame_left()))
			Preview.spend(at)
	if run.phase == RunState.Phase.TABLE:
		await_continue = false
	spin_btn.disabled = spinning or (run.phase != RunState.Phase.TABLE and not await_continue)
	clear_btn.disabled = spinning or run.phase != RunState.Phase.TABLE or run.is_called_spin() or not _has_bets()
	undo_btn.disabled = spinning or run.phase != RunState.Phase.TABLE or bet_history.is_empty()
	rebet_btn.disabled = spinning or run.phase != RunState.Phase.TABLE or run.is_called_spin()
	_style_rebet()
	_layout_auto(run)
	spin_btn.text = "PICK A CHIP" if not run.table_offer.is_empty() else ("CALLED SPIN" if run.is_called_spin() else ("PLACE CHIPS" if run.has_unplaced_chips() and not main.tutorial_on() else "SPIN"))
	if spin_btn.text == "PLACE CHIPS" and spin_btn.size.x < 160.0:   # SKIP and AUTO share the row
		spin_btn.text = "PLACE"
	if run.is_paid():
		spin_btn.text = "CASH OUT"
	if await_continue:
		spin_btn.text = "CONTINUE"
	_refresh_tokens()
	speed_btn.text = Profile.SPEEDS[main.speed()].label
	overlays.refresh_offer(run)
	overlays.first_time_tips(run)
	if t.boss:
		var e: Dictionary = Content.ENFORCERS[t.enforcer]
		boss_panel.visible = true
		job_panel.visible = false
		boss_lbl.text = e.desc
		var body: String = e.desc
		if t.get("objective", "") != "":
			var o: Dictionary = Content.OBJECTIVES[t.objective]
			body += "\nJOB: %s +$%d%s" % [o.name, o.cash, " (done)" if run.objective_met() else ""]
		boss_card = InfoCard.for_text(e.name, "ENFORCER", body, "", "")
		boss_card.col = P.DANGER
		boss_who = e.name
		boss_face.queue_redraw()
		boss_name.text = e.name.to_upper()
		var key := "%d-%d" % [run.night, run.table_idx]
		if announced != key and t.spins_used == 0:
			announced = key
			if main.wants_comic(t.enforcer):
				main.comic.open(t.enforcer)
			else:
				main.quip(e.name, e.intro, 0.6)
			if "met_" + t.enforcer not in main.profile.seen_beats:   # for the Casebook's Faces
				main.profile.seen_beats.append("met_" + t.enforcer)
			main.meet(t.enforcer)
	else:
		boss_panel.visible = false
		var lines := []
		if t.get("route", "") != "":
			lines.append(Content.ROUTES[t.route].name.to_upper())
		if t.get("condition", "") != "":
			var c: Dictionary = Content.CONDITIONS[t.condition]
			lines.append("%s\n%s" % [c.name.to_upper(), c.desc])
		if t.get("objective", "") != "":
			var o: Dictionary = Content.OBJECTIVES[t.objective]
			var st := ""
			if run.objective_met():
				st = " DONE"
			elif t.objective in ["outside_only", "few"] and not t.obj_ok:
				st = " BLOWN"
			elif t.objective == "three_hits":
				st = " %d/3" % mini(3, t.get("obj_hits", 0))
			lines.append("SIDE JOB +$%d%s\n%s: %s" % [o.cash, st, o.name, o.desc])
		job_panel.visible = not lines.is_empty()
		job_lbl.text = "   ".join(lines.map(func(l): return l.replace("\n", ": ")))
		boss_card = InfoCard.for_text("THIS TABLE", "", "\n".join(lines), "", "") if not lines.is_empty() else {}
		if not lines.is_empty():
			boss_card.short = "   +   ".join(lines.map(func(l):
				var ps: PackedStringArray = l.split("\n")
				return ps[0] + (": " + ps[1].get_slice(":", 0) if ps.size() > 1 and ps[0].begins_with("SIDE JOB") else "")))
	_fit_strip()
	if (not portrait or _dy() > 0.0) and not spinning and _panel_room != (boss_panel.visible or job_panel.visible):
		relayout(portrait)   # a twist panel came or went: give the felt its room back (or take it)
	if status_lbl.text == "":
		_status("")
	hud.queue_redraw()
	gauge_view.queue_redraw()
	score_view.queue_redraw()
	history_view.queue_redraw()


func _refresh_tokens() -> void:
	var run = main.run
	var hand: Dictionary = run.table.get("hand", {}) if not run.table.is_empty() else {}
	var base: Dictionary = run.table.get("hand_base", run.hand_size) if not run.table.is_empty() else run.hand_size
	for i in range(denom_box.get_child_count()):
		var t = denom_box.get_child(i)
		var kind: String = HAND_KINDS[i]
		var left: int = int(hand.get(kind, 0))
		# Wild chips only show when you have some (this spin or every spin).
		t.visible = kind != "wild" or left > 0 or int(base.get("wild", 0)) > 0
		t.selected = false
		t.badge = "x%d" % left
		t.dim = left <= 0
		t.wobble = left > 0 and _has_bets() and not spinning   # some placed, some still in hand
		t.queue_redraw()
	for c in rack_grid.get_children():
		c.queue_free()
	var inv: Array = run.inventory
	if selected_item >= inv.size():
		selected_item = -1
	for i in range(inv.size()):
		var item: Dictionary = inv[i]
		var ts: float = _rack_ts()   # bigger for thumbs on an upright phone, and at Large text
		var tok = Token.new(item.kind, Vector2(ts, ts))
		tok.rarity = Content.rarity_of(item.kind)
		tok.badge = "x%d" % item.value if item.value > 1 else ""
		if item.get("flaw", "") != "":
			tok.badge = Content.FLAWS[item.flaw].short
		tok.selected = i == selected_item
		tok.hover_text = "%s: %s" % [Content.CHIPS[item.kind].name, Content.CHIPS[item.kind].desc]
		tok.drag_data = {"rack": i}
		tok.drag_morph = {"chip": item.kind}
		tok.drag_started = func():
			selected_item = i
			Placing.mark(felt_view, run, i)
		tok.hover_target = func(txt: String):
			_status("%s: click it, then a spot on the felt (or drag it there)." % Content.CHIPS[item.kind].name)
			main.card_near(tok, InfoCard.for_item(item))
			if Preview.absolute_trigger(item.kind):
				felt_view.preview = {}
				for p in Preview.pays_on(run.felt, item.kind, Preview.rep_key(run.felt, item.kind), item.value):
					felt_view.preview[Board.straight_key(p)] = P.CYAN
				felt_view.queue_redraw()
		tok.hover_exit = func():
			main.hide_card()
			felt_view.preview = {}
			felt_view.queue_redraw()
		tok.no_ribbon = true   # the tag would cover the RACK heading above the row
		tok.pressed.connect(_select_item.bind(i))
		rack_grid.add_child(tok)
	Placing.mark(felt_view, run, selected_item)
	_tutorial_light(run)
	_fit_bays()   # what's owned or waiting decides the bays, and so the slot size
	var rs: float = _rule_px
	# Your House Rule slots, filled and empty, as in the Cage (the wheel's own rules lead the row).
	for tok in RulesRow.fill(rules_flow, main, run, rs, true):
		if tok is Token:
			var r: String = tok.get_meta("rule")
			var bi: bool = tok.get_meta("built_in")
			tok.pressed.connect(func(): main.card_near(tok, InfoCard.for_rule(r, bi)))   # a tap on a phone
			tok.long_pressed = func(): main.open_info("rules")
	# Dealer vouchers last the whole run: they sit with the rules.
	for v in run.vouchers:
		var vt = Token.new(Content.VOUCHERS[v].icon, Vector2(rs, rs))
		var vid: String = v
		vt.hover_target = func(_s): main.card_near(vt, InfoCard.for_voucher(vid))
		vt.hover_exit = main.hide_card
		vt.pressed.connect(func(): main.card_near(vt, InfoCard.for_voucher(vid)))
		vt.long_pressed = func(): main.open_info("rules")
		rules_flow.add_child(vt)
	rack_lbl.text = "RACK"
	rules_lbl.text = "HOUSE RULES %d/%d  +" % [run.felt.house_rules.size(), run.relic_slots()]
	rules_names.queue_redraw()


## Back to betting: the spin result over the tray gives way to the tray.
func _dismiss_score() -> void:
	if score_view.visible and not spinning:
		score_hold = 0.0
		score_view.visible = false
		spin_score_vis = false


func _select_item(i: int) -> void:
	_dismiss_score()
	selected_item = -1 if selected_item == i else i
	Sfx.play("click")
	if selected_item >= 0:
		_status("Placing %s: click a lit spot. Right-click to cancel." % Content.CHIPS[main.run.inventory[i].kind].name)
	_refresh_tokens()


## Pick a chip placed this turn back up off `key` (free until the next spin) and hold it.
func unplace_at(key: String) -> bool:
	var run = main.run
	for c in Placing.perms_on(run, key):
		if run.is_fresh(c.id):
			var nm: String = Content.CHIPS[c.kind].name
			if run.unplace(c.id):
				selected_item = run.inventory.size() - 1
				main.hide_card()
				Sfx.play("chip_remove")
				_status("Picked up %s: click a lit spot to put it somewhere else." % nm)
				refresh()
				return true
	return false


## Place the selected rack chip on `key`; the next chip in the rack is picked up straight after.
func _place_selected(key: String) -> void:
	var run = main.run
	if selected_item < 0 or selected_item >= run.inventory.size():
		return
	var kind: String = run.inventory[selected_item].kind
	if main.tutorial_on() and not main.tutorial.allows("place", key, kind, run.felt.board):
		_refuse(key, "")
		main.tutorial_refuse()
		return
	if run.place_chip(selected_item, key):
		main.tutorial_did("place", key)
		selected_item = 0 if not run.inventory.is_empty() else -1
		felt_view.drop(key)
		main.fx.burst(main.fx.local(felt_view.key_global(key)), 8, [P.GOLD, P.CREAM], 60.0)
		main.fx.clatter(main.fx.local(felt_view.key_global(key)), P.GOLD, 10)
		main.fx.glint(main.fx.local(felt_view.key_global(key)), 6)
		Sfx.play("chip_place")
		main.buzz("place")
		_status("Placed. Next: %s." % Content.CHIPS[run.inventory[0].kind].name if selected_item >= 0 else "Placed.", true)
		_refresh_tokens()
	else:
		_refuse(key, "%s can't go there: try a lit spot." % Content.CHIPS[kind].name)


## The felt said no: say why right where you clicked, and keep the reason on the status line a
## moment (hovering would otherwise replace it straight away).
func _refuse(key: String, why: String) -> void:
	Sfx.play("click")
	if why == "":   # (the coach's card says why)
		return
	_status(why, true)
	status_pin = 2.5
	var short: String = why if why.length() <= 34 else why.substr(0, 32) + "..."
	if key != "" and (felt_view.rects.has(key) or felt_view.line_rects.has(key)):
		main.fx.pop_text(main.fx.local(felt_view.key_global(key)) - Vector2(0, 10), short, P.CREAM, 1.2)
	elif not status_lbl.visible:   # no status line on this layout: say it over SPIN
		main.fx.pop_text(main.fx.local(spin_btn.get_global_rect().get_center()) - Vector2(0, spin_btn.size.y * 0.5 + 6.0), short, P.CREAM, 1.6)


# --- Drawing ------------------------------------------------------------------------

func _draw_hud(c: Control) -> void:
	var run = main.run
	if run.table.is_empty():
		return
	var t: Dictionary = run.table
	var font := P.title_font()
	# Portrait: the night plaque and cash on one row, the payment bar full width under them.
	var bh: float = _bar_h()
	var plaque := Rect2(P.MARGIN, 3, _plaque_w_portrait(), bh) if portrait else Rect2(P.MARGIN, 3, MID_X - 8.0 - P.MARGIN, bh)
	Art.plaque(c, plaque)
	var here: Dictionary = _spun_at if spinning or run.phase != RunState.Phase.TABLE else {}
	var night: int = here.get("night", run.night + 1)
	var tname: String = here.get("name", run.table_name().to_upper())
	var where: Array = ["NIGHT %d  %s" % [night, tname], "N%d  %s" % [night, tname]]
	if run.puzzle != "":
		var pname: String = str(preload("res://core/puzzles.gd").get_def(run.puzzle).get("name", "")).to_upper()
		where = ["PUZZLE  " + pname, pname]
	var wt: String = where[0]
	if font.get_string_size(wt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x > plaque.size.x - 12.0:
		wt = where[1]   # a long room name on a late night: the short form stays inside the plaque
	Art.text(c, font, Vector2(plaque.get_center().x, _base(3, bh)), wt, 8, P.CREAM, true)
	# Take meter.
	var mr := _meter_rect()
	meter_rect = mr
	Art.plaque(c, mr, true)
	var inner := Rect2(mr.position + Vector2(3, 3), mr.size - Vector2(6, 6))
	c.draw_rect(inner, P.BLACK)
	var k := clampf(shown_take / maxf(1.0, t.target), 0.0, 1.0)
	var fill := Color("#e0a82e").lerp(P.CREAM, meter_pulse * 0.6)
	var now_s := Time.get_ticks_msec() / 1000.0
	var fw: float = floor(inner.size.x * k)
	if fw > 0.0:
		# Liquid gold: the body, slow light bands drifting through it, and a leading edge that
		# laps like a poured surface.
		c.draw_rect(Rect2(inner.position, Vector2(maxf(0.0, fw - 2.0), inner.size.y)), fill)
		for b in range(3):
			var bx: float = fmod(now_s * 26.0 + b * 61.0, maxf(1.0, fw + 20.0)) - 10.0
			if bx > 0.0 and bx < fw - 3.0:
				c.draw_rect(Rect2(inner.position.x + bx, inner.position.y + 2, 3, inner.size.y - 2), Color(1, 1, 1, 0.12))
		for row in range(int(inner.size.y)):
			var lap: float = 1.5 + 1.5 * sin(now_s * 7.0 + row * 0.9)
			c.draw_rect(Rect2(inner.position.x + maxf(0.0, fw - 2.0), inner.position.y + row, minf(lap, inner.size.x - fw + 2.0), 1), fill.lightened(0.15))
		c.draw_rect(Rect2(inner.position, Vector2(fw, 2)), fill.lightened(0.4))
		c.draw_rect(Rect2(inner.position.x + fw - 1, inner.position.y, 1, inner.size.y), Color(1, 0.97, 0.8, 0.55))
	# A hot streak: a flame dancing on the meter's leading edge, taller with every hit.
	var streak: int = int(t.get("streak", 0))
	if streak >= 2 and main.big_fx():
		var fx0: float = inner.position.x + clampf(fw, 4.0, inner.size.x - 4.0)
		var hgt: float = minf(14.0, 4.0 + streak * 2.0)
		for i in range(7):
			var ph: float = now_s * 11.0 + i * 1.7
			var fxp: float = fx0 - 3.0 + i
			var fh: float = hgt * (0.55 + 0.45 * absf(sin(ph))) * (1.0 - absf(i - 3.0) / 4.0)
			c.draw_rect(Rect2(fxp, inner.position.y - fh + 2.0, 1, fh), Color("#ff6b1a"))
			c.draw_rect(Rect2(fxp, inner.position.y - fh * 0.6 + 2.0, 1, fh * 0.6), Color("#ffd24a"))
		var stx: float = fx0 + 6 if fx0 < inner.end.x - 24 else fx0 - 22
		Art.text(c, P.font(), Vector2(stx, inner.position.y + 1), "x%d" % streak, P.FONT_SMALL, Color("#ffd24a"))
	if meter_pulse > 0.05 and k > 0.0 and k < 1.0:   # the bright leading edge, sparkling as it fills
		var ex: float = inner.position.x + floor(inner.size.x * k)
		c.draw_rect(Rect2(ex - 2, inner.position.y, 2, inner.size.y), Color(1, 1, 1, meter_pulse))
		var ms := Time.get_ticks_msec() / 60
		for i in range(4):
			var sx: float = ex - 1 + ((ms * 7 + i * 13) % 7) - 3
			var sy: float = inner.position.y - 3 + ((ms * 5 + i * 11) % (int(inner.size.y) + 6))
			c.draw_rect(Rect2(sx, sy, 1, 1), Color(P.CREAM, meter_pulse))
	if meter_paid_flash > 0.0:
		c.draw_rect(inner, Color(P.CREAM, meter_paid_flash * 0.7))
	for i in range(1, 10):
		var x: float = inner.position.x + floor(inner.size.x * i / 10.0)
		c.draw_rect(Rect2(x, inner.position.y, 1, inner.size.y), Color(0, 0, 0, 0.35))
	if shown_take >= t.target:
		var g := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
		c.draw_rect(mr.grow(1), Color(P.GOLD, 0.5 + 0.5 * g), false, 2.0)
		c.draw_rect(mr.grow(3), Color(P.GOLD, 0.25 * g), false, 1.0)
	# The number that matters most, as big as the bar takes.
	var ms: int = _meter_size()
	var mtxt: String = _meter_text(font, shown_take, t.target, mr.size.x - 14.0, ms)
	var open_paid: bool = run.is_paid() and not spinning
	if open_paid:   # what a press puts at risk is the number that matters now
		mtxt = "PAID!  +%s" % P.num_fit(run.press_over(), mr.size.x * 0.4)
	var mbase: float = Art.baseline_for(font, ms, mr.get_center().y)
	# Past the payment: the spare Take spills into a little jar at the meter's end.
	var spare: float = shown_take - t.target
	if spare > 0.0:
		var jar := Rect2(mr.end.x - 15, mr.position.y + 9, 11, 13)
		c.draw_rect(jar.grow(1), P.WOOD_DARK)
		c.draw_rect(jar, Color(0.75, 0.9, 1.0, 0.25))
		var jk: float = clampf(spare / maxf(1.0, t.target), 0.08, 1.0)
		c.draw_rect(Rect2(jar.position.x, jar.end.y - jar.size.y * jk, jar.size.x, jar.size.y * jk), Color(P.VIOLET.lightened(0.2), 0.95))
		c.draw_rect(Rect2(jar.position.x - 1, jar.position.y - 2, jar.size.x + 2, 2), P.GOLD)
		c.draw_rect(Rect2(jar.position.x + 1, jar.position.y + 1, 1, jar.size.y - 2), Color(1, 1, 1, 0.5))
		var sp_txt: String = "" if open_paid else P.num_fit(spare, mr.size.x * 0.3, -1, "+")
		Art.text(c, P.font(), Vector2(jar.position.x - 2 - P.font().get_string_size(sp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x, jar.end.y - 1), sp_txt, P.FONT_SMALL, P.VIOLET.lightened(0.4))
	var mcol: Color = P.K_CREAM if k < 0.55 else P.K_WOOD_DARK
	if mtxt.begins_with("TAKE "):   # the Take's own mark stands in for the word, like a $ for cash
		Art.take_amount(c, font, Vector2(mr.get_center().x, mbase), mtxt.substr(5), ms, mcol, true, P.VIOLET.lightened(0.15))
	else:
		Art.text8(c, font, Vector2(mr.get_center().x, mbase), mtxt, ms, mcol, true)
	# Cash.
	var cash_s: String = "$%d" % int(round(shown_cash if shown_cash >= 0.0 else run.cash))
	var cash_x: float = _hud_left() - 8.0 - font.get_string_size(cash_s, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	Art.text(c, font, Vector2(cash_x, _base(3, bh)), cash_s, 8, P.CREAM if shown_cash >= 0.0 and int(shown_cash) != int(_counting.get("cash", run.cash)) else P.GOLD)


## The payment line's type size: bigger than everything else in the top bar.
func _meter_size() -> int:
	return 14 if P.label_size() <= 10 else 16


## The meter line in full digits (TAKE 1,250 / 8,000   NEED 6,750), dropping NEED and then
## going to the short form (1.25M) only when it won't fit the meter.
func _meter_text(font: Font, take: float, target: float, w: float, size: int) -> String:
	var fits := func(s: String) -> bool: return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= w
	for f in [P.num, P.num_short]:
		if take >= target:
			var paid := "PAID!  %s / %s" % [f.call(take), f.call(target)]
			if fits.call(paid):
				return paid
		else:
			var full := "TAKE %s / %s   NEED %s" % [f.call(floor(take)), f.call(target), f.call(ceil(target - take))]
			if fits.call(full):
				return full
			var part := "TAKE %s / %s" % [f.call(floor(take)), f.call(target)]
			if fits.call(part):
				return part
	return ("PAID!  %s" % P.num_short(take)) if take >= target else ("TAKE %s / %s" % [P.num_short(floor(take)), P.num_short(target)])


## The balls left at this table, as a row under the wheel: each one from your bag in its own
## look, next ball first (ringed). Used balls are empty rings. The Juggler hides the order.
var _ball_xs: Array = []   ## where each throw's ball sits in the BALLS row (for its card)
var _ball_hover := -2


## The BALLS row: the table's throws in order, left to right (the bag's order, set in the Cage).
## Thrown balls are dimmed and ticked (scored) or crossed (missed); the next one is bigger and
## breathes. Under it, the next ball's name and what it does.
func _draw_balls(c: Control) -> void:
	var run = main.run
	_ball_xs = []
	if run.table.is_empty():
		return
	var td: Dictionary = run.table
	var used: int = int(td.get("thrown", td.spins_used))
	var total: int = used + int(td.spins_left)
	var font := P.font()
	var label := "BALLS %d/%d" % [td.spins_left, total]
	var dy: float = _dy()
	var k: float = P.label_size() / float(P.FONT)   # balls grow with the text
	Art.text(c, font, Vector2(4, 10 + dy), label, 8, P.DANGER if td.spins_left <= 1 else P.CREAM)
	var x0: float = 8.0 + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	var step: float = minf(12.0 * k, (c.size.x - x0 - 6.0 * k) / maxf(1.0, total))
	var hidden: bool = run.felt.boss_is("juggle")
	var log: Array = td.get("throw_log", [])
	var t := Time.get_ticks_msec() / 1000.0
	# Balls past the table's usual count (respins, Second Wind) are gold-ringed: Encore doubles them.
	var extra_from: int = maxi(int(td.get("base_spins", total)), used)
	for i in range(total):
		var p := Vector2(x0 + 5 * k + i * step, 6 + dy * 0.6).floor()
		_ball_xs.append(p.x)
		var b: Dictionary = run.ball_at(i)
		if i < used:   # thrown
			Art.ball(c, p, 3.0 * k, "ivory" if hidden else b.kind, "" if hidden else b.get("eng", ""), 0.0)
			c.draw_circle(p, 3.6 * k, Color(P.BG, 0.6))
			c.draw_set_transform(p, 0.0, Vector2(k, k))   # the tick or cross, at the ball's size
			var ok: bool = log[i] if i < log.size() else false
			if ok:
				c.draw_line(Vector2(-2, 0), Vector2(-0.5, 1.5), P.GOOD, 1.0)
				c.draw_line(Vector2(-0.5, 1.5), Vector2(2.5, -2), P.GOOD, 1.0)
			else:
				c.draw_line(Vector2(-2, -2), Vector2(2, 2), P.DANGER.darkened(0.1), 1.0)
				c.draw_line(Vector2(2, -2), Vector2(-2, 2), P.DANGER.darkened(0.1), 1.0)
			c.draw_set_transform(Vector2.ZERO)
			continue
		var nxt: bool = i == used
		var r: float = (4.5 if nxt else 3.5) * k
		if nxt and not spinning:
			c.draw_circle(p, r + 1.5, Color(P.GOLD, 0.35 + 0.25 * sin(t * 4.0)), false, 1.0, false)
		if hidden:
			Art.ball(c, p, r, "ivory")
			Art.text(c, font, p + Vector2(0, 3 * k), "?", P.FONT_SMALL, P.WOOD_DARK, true)
		else:
			Art.ball(c, p, r, b.kind, b.get("eng", ""), t)
			if b.has("benched"):   # held by the Enforcer: a little lock bar
				c.draw_rect(Rect2(p + Vector2(-3, -1) * k, Vector2(6, 2) * k), P.DANGER)
		if i >= extra_from:
			c.draw_circle(p, r + 0.5, P.GOLD, false, 1.0, false)
	# The next ball, in words.
	if c.size.y >= 20.0 + 2.0 * dy and int(td.spins_left) > 0:
		var nb: Dictionary = run.ball_at(used)
		var name: String = "?" if hidden else Balls.ball_name(nb)
		var what: String = "the Juggler has your bag" if hidden else ("held by the Enforcer: throws plain" if nb.has("benched") else ("plain ball" if Balls.is_plain(nb) else Balls.spec(nb.kind).desc))
		if not hidden and nb.kind == "ivory" and nb.get("eng", "") != "":
			what = str(Content.ENGRAVINGS.get(nb.eng, {}).get("desc", ""))
		var head := "NEXT "
		Art.text(c, font, Vector2(4, 21 + 2.0 * dy), head, P.FONT_SMALL, P.GOLD)
		var x: float = 4.0 + font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
		var nw := 0.0
		if run.table_nudges() > 0:   # the nudges in hand, at the end of the row
			var ns := "NUDGE %d" % run.nudges_left()
			nw = font.get_string_size(ns, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 6.0
			Art.text(c, font, Vector2(c.size.x - nw + 4.0, 21 + 2.0 * dy), ns, P.FONT_SMALL, P.GOLD if run.nudges_left() > 0 else P.K_DIM)
		var line: String = _fit(font, (name + ": " + what).to_upper(), c.size.x - x - 2.0 - nw)
		Art.text(c, font, Vector2(x, 21 + 2.0 * dy), line, P.FONT_SMALL, P.CREAM)


## `s` cut to fit `w` pixels at the small size, with "..." when it doesn't.
func _fit(font: Font, s: String, w: float) -> String:
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x <= w:
		return s
	var out := s
	while out.length() > 1 and font.get_string_size(out + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x > w:
		out = out.substr(0, out.length() - 1)
	return out.strip_edges() + "..."


## Which throw's ball is under `at` in the BALLS row (-1: none).
func _ball_index_at(at: Vector2) -> int:
	if at.y > 13.0 + _dy():
		return -1
	var k: float = P.label_size() / float(P.FONT)
	for i in range(_ball_xs.size()):
		if absf(at.x - float(_ball_xs[i])) <= 5.0 * k:
			return i
	return -1


## The card for the BALLS row: the ball under the pointer (throw `idx`), else the next ball and
## what's coming.
func _bag_card(idx: int = -1) -> Dictionary:
	var run = main.run
	if run.table.is_empty():
		return {}
	var up: Array = run.upcoming_balls()
	if run.felt.boss_is("juggle"):
		return InfoCard.for_text("Your bag", "JUGGLED", "The Juggler has your balls: the order is hidden and reshuffled every throw.", "ball:ivory")
	var used: int = int(run.table.get("thrown", run.table.spins_used))
	if idx >= 0 and idx != used:
		var b: Dictionary = run.ball_at(idx)
		var log: Array = run.table.get("throw_log", [])
		var state: String = ("THROWN - " + ("SCORED" if idx < log.size() and log[idx] else "MISSED")) if idx < used else "COMING UP"
		var body: String = Balls.ball_desc(b)
		if b.has("benched"):
			body = "Your %s is held by the Enforcer: it throws as Ivory." % Balls.ball_name(run.balls[b.benched])
		var dc := InfoCard.for_text(Balls.ball_name(b), "BALL %d OF %d  -  %s" % [idx + 1, used + int(run.table.spins_left), state], body, "ball:" + str(b.kind))
		dc.col = P.CYAN
		return dc
	var nb: Dictionary = up[0] if not up.is_empty() else Balls.ivory()
	var body: String = Balls.ball_desc(nb)
	if nb.has("benched"):
		body = "Your %s is held by the Enforcer: it throws as Ivory." % Balls.ball_name(run.balls[nb.benched])
	var rest := []
	for b in up.slice(1):
		rest.append(Balls.spec(b.kind).name.replace(" Ball", "").replace(" Balls", ""))
	var d := InfoCard.for_text("Next: " + Balls.ball_name(nb), "BALL %d OF %d" % [int(run.table.get("thrown", 0)) + 1, run.table.spins_used + run.table.spins_left], body, "ball:" + nb.kind,
		("Then: " + ", ".join(rest)) if not rest.is_empty() else "")
	d.col = P.CYAN
	return d


## This spin's hand, lying on its side under the felt: one sliver per chip still to place (red
## inside, blue outside, gold wild), an empty slot for each one already on the felt.
func _draw_stack(c: Control) -> void:
	var run = main.run
	if run.table.is_empty():
		return
	var hand: Dictionary = run.table.get("hand", {})
	var base: Dictionary = run.table.get("hand_base", {})
	var left: int = int(run.table.stack)
	var font := P.font()
	var sdy: float = _dy()
	Art.text(c, P.title_font(), Vector2(0, 11 + sdy), "%d" % left, 8, P.CREAM if left > 0 else P.GOOD)
	var lx: float = 4 + P.title_font().get_string_size("%d" % left, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	Art.text(c, font, Vector2(lx, 10 + sdy), "LEFT", 8, P.DIM)
	var x := maxf(44.0, lx + font.get_string_size("LEFT", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 6.0)
	for kind in HAND_KINDS:
		var have: int = int(hand.get(kind, 0))
		var slots: int = maxi(have, int(base.get(kind, 0)))
		for j in range(slots):
			if x > c.size.x - 3:
				break
			var col: Color = HAND_COL[kind]
			if j < have:
				c.draw_rect(Rect2(x, 1, 3, 12), col.darkened(0.5))
				c.draw_rect(Rect2(x, 2, 3, 10), col)
				c.draw_rect(Rect2(x, 6, 3, 2), Color(1, 1, 1, 0.3))
			else:
				c.draw_rect(Rect2(x, 2, 3, 10), Color(col, 0.25), false, 1.0)
			x += 4.0
		if slots > 0:
			x += 4.0


func _draw_gauges(c: Control) -> void:
	var run = main.run
	if run.table.is_empty():
		return
	var font := P.font()
	# Rows stack down from the text size: at 8px they sit at 8, 32 and 46 as they always have.
	var lh: float = float(P.label_size())
	var bw: float = minf(168.0, c.size.x - 8.0)
	var b1: float = lh
	var pct: String = "%d%%" % int(round(chance * 100))
	var fits := func(a: String, b: String) -> bool:
		return font.get_string_size(a + "  " + b, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x <= bw
	var what: String = "PRESS WINS" if run.is_paid() else "PAY-OFF CHANCE"
	Art.text(c, font, Vector2(4, b1), what if fits.call(what, pct) else "CHANCE", 8, P.DIM)
	var col := P.GOOD if chance >= 0.66 else (P.GOLD if chance >= 0.33 else P.DANGER)
	c.draw_rect(Rect2(4, b1 + 4, bw, 8), P.BLACK)
	c.draw_rect(Rect2(5, b1 + 5, floor((bw - 2) * chance), 6), col)
	Art.text(c, font, Vector2(4 + bw - font.get_string_size("%d%%" % int(round(chance * 100)), HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x, b1), "%d%%" % int(round(chance * 100)), 8, col)
	var b2: float = b1 + 16.0 + lh
	if _gauge_compact():   # big text on an upright phone: two rows, so the felt keeps its room
		b2 = b1 + 10.0
	else:
		Art.text(c, font, Vector2(4, b2), "TAKE/SPIN", 8, P.DIM)
		var tx: float = maxf(84.0, 12.0 + font.get_string_size("TAKE/SPIN", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x)
		Art.text(c, font, Vector2(tx, b2), ("%.1f" % take_per_spin) if take_per_spin < 100.0 else P.num_fit(take_per_spin, bw + 4.0 - tx), 8, P.CREAM)
	# The run's goal: Take scored across every table, against what wins the run. The bar fills on a
	# log scale, so the early nights still move it.
	var b3: float = b2 + 6.0 + lh
	if run.puzzle != "":   # a puzzle: the dealer's calls, the next one lit
		Art.text(c, font, Vector2(4, b3), "BALLS", 8, P.DIM)
		var x: float = 4.0 + bw
		var used: int = int(run.table.get("spins_used", 0))
		for i in range(run.puzzle_pockets.size() - 1, -1, -1):
			var lab: String = str(run.felt.board.label(int(run.puzzle_pockets[i])))
			x -= font.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
			Art.text(c, font, Vector2(x, b3), lab, 8, P.GOLD if i == used else (P.DIM if i < used else P.CREAM))
			x -= 8.0
		return
	var mt: float = run.goal_total()
	var mp: float = run.goal_progress() if _counting.is_empty() else _counting.goal + maxf(0.0, shown_take - _counting.take)
	var gk: float = clampf(log(1.0 + mp) / log(1.0 + mt), 0.0, 1.0)
	var owed := "%s TO GO" % P.num(mt - mp) if mp < mt else ("MADE IT +%d" % run.nights_past_goal() if run.goal_reached() else "MADE IT")
	var glabel: String = "GOAL " + P.num(mt)
	if not fits.call(glabel, owed):
		glabel = "GOAL"
		if not fits.call(glabel, owed) and mp < mt:
			owed = P.num(mt - mp) + " LEFT" if fits.call(glabel, P.num(mt - mp) + " LEFT") else P.num(mt - mp)
			if not fits.call(glabel, owed):   # full digits too wide: the short form
				owed = "%s TO GO" % P.num_short(mt - mp) if fits.call(glabel, "%s TO GO" % P.num_short(mt - mp)) else P.num_short(mt - mp)
	Art.text(c, font, Vector2(4, b3), glabel, 8, P.DIM)
	Art.text(c, font, Vector2(4 + bw - font.get_string_size(owed, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x, b3), owed, 8, P.DANGER.lerp(P.GOLD, gk) if mp < mt else P.GOOD)
	c.draw_rect(Rect2(4, b3 + 3, bw, 4), P.BLACK)
	c.draw_rect(Rect2(5, b3 + 4, floor((bw - 2) * gk), 2), P.GOLD if mp < mt else P.GOOD)


## The last numbers, newest first, as felt-coloured pills (wrapping onto a second row).
func _draw_history(c: Control) -> void:
	var run = main.run
	var font := P.font()
	var dy: float = _dy()
	var hc: Dictionary = run.hot_cold() if bool(main.profile.settings.get("hot_cold", true)) else {}
	var has_hc: bool = not hc.is_empty() and not (hc.hot.is_empty() and hc.cold.is_empty())
	if not history.is_empty() or has_hc:
		Art.text(c, font, Vector2(4, 9 + dy), "LAST" if has_hc else "LAST NUMBERS", 8, P.DIM)
	if has_hc:   # HOT 17 23  COLD 4 9, right-aligned on the label row (for show: the tooltip says so)
		var bits: Array = []   # [text, colour]
		if not hc.hot.is_empty():
			bits.append(["HOT ", P.DIM])
			bits.append([" ".join(hc.hot.map(func(h): return run.felt.board.label(h[0]))), P.DANGER.lightened(0.2)])
		if not hc.cold.is_empty():
			bits.append(["  COLD " if not hc.hot.is_empty() else "COLD ", P.DIM])
			bits.append([" ".join(hc.cold.map(func(h): return run.felt.board.label(h[0]))), P.CYAN])
		var tw := 0.0
		for b in bits:
			tw += font.get_string_size(b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
		var hx: float = c.size.x - 4.0 - tw
		for b in bits:
			Art.text(c, font, Vector2(hx, 9 + dy), b[0], 8, b[1])
			hx += font.get_string_size(b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	var x := 4.0
	var y := 13.0 + dy
	var pw: float = 20.0 + dy * 1.5
	var ph: float = 12.0 + dy
	for i in range(history.size() - 1, -1, -1):
		var p: int = history[i]
		var col: Color = P.pocket_of(run.felt.board, p)
		var r := Rect2(x, y, pw, ph)
		Art.rbox(c, r, col, P.GOLD if i == history.size() - 1 else P.LINE.darkened(0.5), 2)
		Art.text(c, font, Vector2(r.get_center().x, _base(y, ph)), run.felt.board.label(p), 8, P.CREAM, true)
		x += pw + 3.0
		if x > c.size.x - pw:
			x = 4.0
			y += ph + 2.0
			if y + ph > c.size.y:
				break


## The wooden tray under the felt: three bays (bet chips, the rack, House Rules).
func _draw_tray(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	# Dark leather with a brass lip along the top.
	P.Chunk.block(c.get_canvas_item(), r, P.PANEL, P.PANEL.darkened(0.4), Color("#120b20"), 3.0, 6)
	# Bays: sunk oxblood baize pockets in the wood (the felt itself stays green).
	var bays: Array = [Rect2(4, 6, 118, r.size.y - 10)]
	if _mid_bay.size != Vector2.ZERO:
		bays.append(Rect2(_mid_bay.position - tray_view.position, _mid_bay.size))
	bays.append(Rect2(_rules_bay.position - tray_view.position, _rules_bay.size))
	for i in range(bays.size()):
		var b: Rect2 = bays[i]
		var lit: bool = i == 1 and bays.size() == 3 and main.run != null and not main.run.inventory.is_empty()
		Art.rbox(c, b, P.PANEL.darkened(0.32) if not P.LIGHT else P.PANEL_HI, Color(0, 0, 0, 0), 5)   # sunk into the tray
		var edge := Color(0, 0, 0, 0)
		if lit:   # chips waiting in the rack: the bay glows until they're placed
			edge = P.GOLD.lerp(P.CREAM, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0))
		Art.rbox(c, b, Color(0, 0, 0, 0), edge, 3)
	if _rule_names:   # each rule you own is a card: its picture above, its name on the card's foot
		var pitch: float = (rules_names.size.x + 4.0) / rules_flow.columns
		var o: Vector2 = rules_names.position - tray_view.position
		var n: int = main.run.felt.wheel_rules.size() + main.run.felt.house_rules.size()
		for i in range(n + maxi(0, main.run.relic_slots() - main.run.felt.house_rules.size()) + main.run.vouchers.size()):
			var cr := Rect2(o + Vector2(i * pitch - 1.0, -_rule_px - 5.0), Vector2(pitch - 2.0, _rule_px + 2.0 * P.label_size() + 11.0))
			if i < n or i >= n + main.run.relic_slots() - main.run.felt.house_rules.size():
				P.Chunk.block(c.get_canvas_item(), cr, P.LINE.darkened(0.42), P.LINE.darkened(0.7), Color("#120b20"), 2.0, 5)


## As the counter climbs into big numbers: every new digit slams in (a flash, a clack, a shake),
## and from MONSTER up it sheds sparks as it counts.
func _score_escalate(delta: float) -> void:
	var tier: int = Moments.win_tier(shown_score, title_payment)
	var digits: int = str(int(round(shown_score))).length()
	if digits > _score_digits:
		if tier >= 3 and _score_digits > 0:
			score_slam = 1.0
			Sfx.play("mult", 0.9 + 0.08 * digits)
			main.shake(1.0 + 0.4 * tier, 0.1)
			main.buzz("tick")
			main.fx.burst(main.fx.local(score_view.get_global_transform() * score_num_at()), 10 + 4 * tier, [P.GOLD, P.CREAM, Moments.TITLES[tier][3]], 90.0 + 12.0 * tier)
		_score_digits = digits
	if tier >= 6:
		_score_spark -= delta
		if _score_spark <= 0.0:
			_score_spark = 0.12
			main.fx.burst(main.fx.local(score_view.get_global_transform() * score_num_at()), 6, [Moments.TITLES[tier][3], P.GOLD, P.CREAM], 120.0)


## Roughly where the big number sits in the score panel (for sparks).
func score_num_at() -> Vector2:
	var x := 22.0 + (34.0 if last_pocket != -99 else 0.0) + (34.0 if last_pocket2 != -99 else 0.0)
	return Vector2(x + 40.0, 24.0)


## The counter, wild: drawn letter by letter. By title tier (Moments.TITLES):
##   1+ (GOOD)        a warm glow and a jitter
##   2+ (ON FIRE)     each digit waves and burns gold to orange
##   3+ (HOT)         bigger, and each new digit slams in with a flash
##   5+ (HUGE)        rainbow digits and an afterimage trail
##   6+ (MASSIVE)     sparks pour off it, the shake grows
## Returns its width.
## The header's sum: [TAKE] x [MULT], then = TOTAL. Boxes pop as they change; the words shake.
var _sum_end := 0.0   ## where the header's sum stops: the note on its right keeps clear


func _draw_take_x_mult(c: Control, font: Font, tfont: Font, x0: float, room: float) -> void:
	_sum_end = x0
	var tnum: String = _fmt(snappedf(spin_base, 0.1)) if spin_base < 100.0 else P.num(round(spin_base))
	var mnum: String = "x" + _fmt(snappedf(spin_mult, 0.1))
	var total: String = P.num(round(shown_score))
	var labels := true
	var nsz := 16
	var tsz := 24 if score_pop > 0.3 else 16
	var tier: int = Moments.win_tier(shown_score, title_payment) if score_totalled and spin_score > 0 else 0
	if tier >= 3:
		tsz = 24
	var widths := func(ns: int, ts: int, ta: String, ma: String, to: String) -> float:
		var bw1: float = maxf(tfont.get_string_size(ta, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x, 22.0) + 10.0
		var bw2: float = maxf(tfont.get_string_size(ma, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x, 22.0) + 10.0
		var w: float = bw1 + 14.0 + bw2
		if score_totalled:
			w += 14.0 + tfont.get_string_size(to, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
		return w
	# Fit: smaller total first, then short numbers, then smaller boxes.
	while widths.call(nsz, tsz, tnum, mnum, total) > room and tsz > 16:
		tsz -= 4
	if widths.call(nsz, tsz, tnum, mnum, total) > room:
		tnum = P.num_short(round(spin_base))
		total = P.num_short(round(shown_score))
	while widths.call(nsz, tsz, tnum, mnum, total) > room and nsz > 8:
		nsz -= 2
		tsz = maxi(nsz, tsz - 2)
	labels = nsz >= 12
	var t := Time.get_ticks_msec() / 1000.0
	var jit := func(seed: float, amt: float) -> Vector2:
		return Vector2(sin(t * 47.0 + seed), cos(t * 53.0 + seed * 1.3)) * amt
	var lsz: float = float(P.label_size())
	var bh: float = Art.digit_h(tfont, nsz) + (lsz + 6.0 if labels else 6.0)
	var by: float = 24.0 - bh / 2.0
	# TAKE: blue box.
	var bw1: float = maxf(tfont.get_string_size(tnum, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x, 22.0) + 10.0
	var j1: Vector2 = jit.call(1.0, score_jitter * 0.6 + base_pop * 1.2)
	var r1 := Rect2(Vector2(x0, by) + j1, Vector2(bw1, bh)).grow(base_pop * 2.0)
	Art.rbox(c, r1, Color("#1d4f8a").lerp(Color("#3b8fe0"), base_pop), Color("#7cc4ff"), 3, 1)
	if labels:
		Art.take_amount(c, font, Vector2(r1.get_center().x, r1.position.y + lsz), "TAKE", 8, Color(P.CREAM, 0.75), true, P.VIOLET.lightened(0.3))
	Art.text8(c, tfont, Vector2(r1.get_center().x, r1.end.y - 3.0), tnum, nsz, P.CREAM, true)
	var x: float = x0 + bw1 + 2.0
	Art.text8(c, tfont, Vector2(x + 5.0, 24.0 + nsz * 0.35) + jit.call(3.0, score_jitter * 0.3), "x", nsz, P.CREAM, true)
	x += 12.0
	# MULT: red box, hotter as it climbs.
	var heat: float = clampf((spin_mult - 1.0) / 9.0, 0.0, 1.0)
	var bw2: float = maxf(tfont.get_string_size(mnum, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x, 22.0) + 10.0
	var j2: Vector2 = jit.call(5.0, score_jitter + mult_pop * (1.5 + 2.0 * heat))
	var r2 := Rect2(Vector2(x, by) + j2, Vector2(bw2, bh)).grow(mult_pop * 3.0)
	Art.rbox(c, r2, Color("#7a1f24").lerp(Color("#e0453a"), maxf(mult_pop, heat * 0.6)), Color("#ff9a8a"), 3, 1)
	if labels:
		Art.text(c, font, Vector2(r2.get_center().x, r2.position.y + lsz), "MULT", 8, Color(P.CREAM, 0.75), true)
	Art.text8(c, tfont, Vector2(r2.get_center().x, r2.end.y - 3.0), mnum, nsz, P.CREAM, true)
	x += bw2 + 2.0
	if not score_totalled:
		return
	# = TOTAL
	Art.text8(c, tfont, Vector2(x + 6.0, 24.0 + nsz * 0.35), "=", nsz, P.CREAM, true)
	x += 14.0
	_sum_end = x + tfont.get_string_size(total, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x + 6.0
	var ty: float = 33.0 if tsz == 24 else 24.0 + tsz * 0.35
	var tp: Vector2 = Vector2(x, ty) + jit.call(9.0, score_jitter * 1.2)
	if tier >= 1:
		_draw_wild_score(c, tfont, tp, total, tsz, tier)
	else:
		Art.text8(c, tfont, tp, total, tsz, P.GOLD if spin_score > 0 else P.DIM, false)


func _draw_wild_score(c: Control, font: Font, pos: Vector2, s: String, sz: int, tier: int) -> float:
	var t := Time.get_ticks_msec() / 1000.0
	var slam: float = score_slam
	var scale: float = 1.0 + 0.45 * slam * slam
	var total: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var tcol: Color = Moments.TITLES[tier][3]
	# A glow behind it, pulsing faster up the ladder (bloom: the word drawn soft, several times over).
	var pulse: float = 0.5 + 0.5 * sin(t * (4.0 + tier * 1.5))
	for k in range(1 + mini(tier, 4)):
		var g: float = 1.0 + k
		var gc := Color(tcol, (0.10 + 0.05 * pulse) * (1.0 - k * 0.18))
		for d in [Vector2(-g, 0), Vector2(g, 0), Vector2(0, -g), Vector2(0, g)]:
			c.draw_string(font, pos + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, gc)
	var x: float = pos.x
	var n := s.length()
	for i in range(n):
		var ch := s[i]
		var w: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var off := Vector2.ZERO
		# The jitter: every digit shakes on its own, harder up the ladder.
		var j: float = 0.4 + 0.35 * tier
		off += Vector2(sin(t * 37.0 + i * 2.1), cos(t * 41.0 + i * 1.7)) * j * 0.5
		if tier >= 2:   # the wave rolling through the digits
			off.y += sin(t * 9.0 - i * 0.7) * (1.0 + 0.4 * tier)
		var col: Color = P.GOLD
		if tier >= 2:
			col = P.GOLD.lerp(Color("#ff8a2a"), 0.5 + 0.5 * sin(t * 6.0 - i * 0.9))
		if tier >= 5:
			col = Color.from_hsv(fposmod(t * 0.6 + i * 0.08, 1.0), 0.55, 1.0)
		if slam > 0.0:   # the slam: it flashes white and punches out from the middle
			col = col.lerp(Color.WHITE, slam)
			off += Vector2(x + w / 2.0 - (pos.x + total / 2.0), 0) * (scale - 1.0)
		var at: Vector2 = Vector2(x, pos.y) + off
		if tier >= 5:   # the afterimage: two fading copies trailing behind the wave
			for a in range(1, 3):
				var ghost: Vector2 = Vector2(x - a * 2.0, pos.y + sin(t * 9.0 - i * 0.7 - a * 0.5) * (1.0 + 0.4 * tier))
				c.draw_string(font, ghost, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(col, 0.25 / a))
		c.draw_set_transform(at + Vector2(w / 2.0, -sz * 0.35), 0.0, Vector2(scale, scale))
		var o := Vector2(-w / 2.0, sz * 0.35)
		c.draw_string(font, o + Vector2(1, 1), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.8))
		c.draw_string(font, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		x += w
	return total


## The spin's result, over the tray while it counts: the pocket, the Take it made (big), and a
## pill for every bet and chip that paid. Fades back to the tray a few seconds after the spin.
func _draw_score(c: Control) -> void:
	if not spin_score_vis:
		return
	var r := Rect2(Vector2.ZERO, c.size)
	Art.rbox(c, r, P.PANEL, P.GOLD if spin_score > 0 else P.LINE.darkened(0.5), 4)
	var font := P.font()
	var tfont := P.title_font()
	var B = main.run.felt.board
	# The pocket, as a ball-coloured disc with its number.
	var x := 22.0
	for pk in [last_pocket, last_pocket2]:
		if pk == -99:
			continue
		var col: Color = P.GREEN if pk <= 0 else (Color("#1a1a1a") if B.is_black(pk) else P.pocket_of(B, pk))
		c.draw_circle(Vector2(x, 24), 15, P.GOLD, true, -1.0, false)
		c.draw_circle(Vector2(x, 24), 13, col, true, -1.0, false)
		Art.text(c, tfont, Vector2(x, 29), B.label(pk), 8, P.CREAM, true)
		x += 34.0
	# TAKE x MULT while it counts (Balatro-style: the Take added up, the multipliers stacked);
	# then "= TOTAL", big, rolling up once the count is done.
	var hroom: float = c.size.x - x - 8.0
	if spin_score <= 0.0 and spin_base <= 0.0 and not spinning and score_totalled and score_rows.size() <= 1:   # nothing on the ball at all
		Art.text(c, font, Vector2(x + 4, 28), "NOTHING ON IT", 8, P.DIM)
	else:
		_draw_take_x_mult(c, font, tfont, x + 2.0, hroom)
	# One line per scoring step: the bet or chip, each modifier under it, multipliers, losses.
	# The list follows the newest line while it counts; afterwards it scrolls (wheel, drag, swipe).
	var top := SCORE_LIST_Y
	var rh := SCORE_ROW_H
	var view_h: float = c.size.y - top - 3.0
	var y0: float = top - score_scroll
	var tw: float = c.size.x - 12.0
	for i in range(score_rows.size()):
		var y: float = y0 + i * rh
		if y + rh < top or y > c.size.y - 3.0:
			continue
		var row: Dictionary = score_rows[i]
		var sub: bool = row.get("sub", false)
		var col: Color = {"win": P.GOOD, "bonus": P.CYAN, "loss": P.DANGER, "mult": P.VIOLET, "cash": P.GOLD, "push": P.DIM, "grow": P.CYAN, "mod": P.VIOLET.lightened(0.25)}.get(row.kind, P.CREAM)
		if row.get("neg", false):
			col = P.DANGER
		var x0: float = 6.0 + (12.0 if sub else 0.0)
		if i % 2 == 0:
			c.draw_rect(Rect2(4, y, c.size.x - 8, rh), Color(1, 1, 1, 0.035))
		if i == score_rows.size() - 1 and spinning:
			c.draw_rect(Rect2(4, y, c.size.x - 8, rh), Color(col, 0.12 + 0.08 * score_pop))
		var ic: String = row.get("icon", "")
		if ic == "" and not sub:
			ic = {"win": "bet", "loss": "bet", "mult": "red_streak", "cash": "cash", "push": "bet"}.get(row.kind, "")
		if sub:
			c.draw_rect(Rect2(x0 - 7, y + rh / 2.0, 5, 1), Color(col, 0.6))
		if ic != "":
			Art.icon(c, ic, Vector2(x0 + 5, y + rh / 2.0), 1, true)
		var amt: String = row.amount
		var aw: float = font.get_string_size(amt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
		Art.text(c, font, Vector2(c.size.x - 8 - aw, y + rh - 3), amt, 8, col)
		var txt: String = row.get("text", "")
		var room: float = tw - aw - (x0 + 14) - 6
		Art.text(c, font, Vector2(x0 + 13, y + rh - 3), _clip(font, txt, room), 8, P.CREAM if not sub else Color(P.CREAM, 0.8))
	var full: float = score_rows.size() * rh
	if full > view_h:
		# A thin scroll bar, and how many lines are off-screen.
		var bar_h: float = maxf(8.0, view_h * view_h / full)
		var bar_y: float = top + (view_h - bar_h) * clampf(score_scroll / (full - view_h), 0.0, 1.0)
		c.draw_rect(Rect2(c.size.x - 3, bar_y, 2, bar_h), Color(P.GOLD, 0.6))
		if not spinning:
			var hidden: int = score_rows.size() - int(view_h / rh)
			var tag := "%d LINES  -  SCROLL  -  ALL >" % score_rows.size()
			for short in ["%d LINES  -  ALL >" % score_rows.size(), "%d LINES >" % score_rows.size(), "ALL >"]:
				if c.size.x - 8.0 - font.get_string_size(Lang.tr_text(tag), HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x >= _sum_end:
					break
				tag = short   # a long total: say less
			var gw: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
			Art.text(c, font, Vector2(c.size.x - gw - 8, 12), tag, 8, P.DIM if hidden <= 0 else P.GOLD)


## `s` cut to fit `w` pixels, with ".." when it doesn't.
func _clip(font: Font, s: String, w: float) -> String:
	if w <= 8.0:
		return ""
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x <= w:
		return s
	var lo := 0
	var hi := s.length()
	while lo < hi:
		var mid := (lo + hi + 1) / 2
		if font.get_string_size(s.substr(0, mid) + "..", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x <= w:
			lo = mid
		else:
			hi = mid - 1
	return s.substr(0, lo) + ".."


## The spin's lines scroll: the wheel or a drag on the result. A tap with no drag hands the tray
## back (or, on "ALL >", opens every line in the run panel).
func _on_score_input(e: InputEvent) -> void:
	if not spin_score_vis:
		return
	var full: float = score_rows.size() * SCORE_ROW_H
	var view_h: float = score_view.size.y - SCORE_LIST_Y - 3.0
	var most: float = maxf(0.0, full - view_h)
	if e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP):
		score_scroll = clampf(score_scroll + (SCORE_ROW_H * 2.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -SCORE_ROW_H * 2.0), 0.0, most)
		score_follow = false
		score_hold = maxf(score_hold, 30.0)
		score_view.queue_redraw()
		score_view.accept_event()
	elif e is InputEventScreenDrag or (e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0):
		score_scroll = clampf(score_scroll - e.relative.y, 0.0, most)
		_score_dragged += absf(e.relative.y)
		score_follow = false
		score_hold = maxf(score_hold, 30.0)
		score_view.queue_redraw()
		score_view.accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_score_dragged = 0.0
		elif _score_dragged < 4.0 and not spinning:
			if e.position.y < SCORE_LIST_Y and e.position.x > score_view.size.x * 0.55 and full > view_h:
				main.open_info("spin")
			else:
				_dismiss_score()
		score_view.accept_event()


# --- Input ------------------------------------------------------------------------

## Zoom the felt so small targets (splits, corners) are big enough for a finger.
func _zoom_enabled() -> bool:
	if felt_view.size.x * ZOOM > P.W:   # the felt already fills the screen
		return false
	if portrait:   # the upright felt is already big enough to tap
		return main.profile.settings.get("zoom_felt", false)
	return main.profile.settings.get("zoom_felt", false) or DisplayServer.is_touchscreen_available()


func _zoom() -> void:
	zoomed = true
	zoom_bg.visible = true
	felt_view.scale = Vector2(ZOOM, ZOOM)
	felt_view.position = ((Vector2(P.W, P.H) - felt_view.size * ZOOM) / 2.0 + Vector2(0, 12)).floor()
	Sfx.play("click")


func _unzoom() -> void:
	if not zoomed:
		return
	zoomed = false
	zoom_bg.visible = false
	felt_view.scale = Vector2.ONE
	felt_view.position = felt_home


func _on_bet_clicked(key: String, button: int) -> void:
	_dismiss_score()
	var run = main.run
	if main.in_demo():   # the demo felts are look, don't touch: just SPIN
		_refuse(key, "Just watch this one. Press SPIN!")
		return
	if spinning:
		_refuse(key, "Wait for the ball to land.")
		return
	if run.phase != RunState.Phase.TABLE:
		return
	if main.dialogue.is_open():
		_refuse(key, "Finish reading first (click the box).")
		return
	# A rack selection pointing past the end of the rack is stale: drop it, so the click bets.
	if selected_item >= run.inventory.size():
		selected_item = -1
		_refresh_tokens()
	if button == MOUSE_BUTTON_LEFT and not zoomed and _zoom_enabled():
		_zoom()
		return
	if _aim_trick >= 0:   # Hot Square: this click picks the spot
		if button == MOUSE_BUTTON_LEFT:
			play_trick(_aim_trick, key)
		else:
			_cancel_aim()
		return
	# Quick layout edits: Shift-click takes back one chip size, Ctrl-click an outside box (or a
	# street/line) clears every bet inside that region, Alt-click pins a bet so Clear keeps it.
	# On touch screens a long press opens the same edits as a menu (_on_bet_held).
	if button == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SHIFT) and selected_item < 0:
		overlays.edit_minus(key)
		return
	if button == MOUSE_BUTTON_LEFT and (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)) and selected_item < 0:
		overlays.edit_clear_area(key)
		return
	if button == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_ALT) and selected_item < 0:
		overlays.edit_pin(key)
		return
	if button == MOUSE_BUTTON_RIGHT:
		if selected_item >= 0:   # right-click while holding a rack chip just puts it down
			selected_item = -1
			_status("")
			_refresh_tokens()
			return
		if not run.felt.chips_on(key).any(func(c): return c.is_bet()) and unplace_at(key):
			return
		overlays.edit_take_back(key)
		return
	if button != MOUSE_BUTTON_LEFT:
		return
	if selected_item >= 0:
		_place_selected(key)
		return
	if main.tutorial_on() and not main.tutorial.allows("bet", key, "", main.run.felt.board):
		_refuse(key, "")
		main.tutorial_refuse()
		return
	var amt: int = mini(1, run.hand_for(key))
	if run.place_bet(key, amt):
		main.tutorial_did("bet", key)
		bet_history.append({"key": key, "amount": amt})
		undo_btn.disabled = false   # placing the bet refreshed the screen before it was in the history
		felt_view.drop(key, true)
		main.fx.fly(stack_at(), main.fx.local(felt_view.key_global(key)), HAND_COL[run.bet_type(key)], 1)
		# Each chip on a pile clinks a little higher.
		Sfx.play("chip_place", 1.0 + 0.06 * mini(10, run.felt.bet_value_on(key) / maxi(1, amt) - 1))
	elif run.is_called_spin():
		_refuse(key, "Big Sal calls this spin. No new bets.")
	elif run.can_bet_on(key) and run.hand_for(key) <= 0:
		_refuse(key, "No %s chips left this spin." % run.bet_type(key) if run.table.stack > 0 else "Your hand is all on the felt. SPIN!")
	else:
		var why: String = run.bet_block_reason(key)
		_refuse(key, why if why != "" else "Closed tonight.")


func _unhandled_input(event: InputEvent) -> void:
	if not visible or main.dialogue.is_open() or nudge_bar != null:
		return
	if _aim_trick >= 0 and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_cancel_aim()
		get_viewport().set_input_as_handled()
		return
	match Controls.action_of(event):   # Options > Controls remaps these
		"spin":
			_on_spin()
			get_viewport().set_input_as_handled()
		"press":
			_on_press()
		"clear":
			_on_clear()
		"rebet":
			_on_rebet()
		"undo":
			_on_undo()
		"log":
			log_box.visible = not log_box.visible
		"odds":
			_toggle_odds()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_1, KEY_2, KEY_3]:
			_layout_slot(event.keycode - KEY_1, event.ctrl_pressed or event.meta_pressed)


# --- The spin and the count ------------------------------------------------------------

## The SPIN press: the button punches, sparks and coins burst out of it, the screen jolts, and
## every bet on the felt flashes so the table answers back.
func _spin_pop(run) -> void:
	spin_btn.call("punch")
	main.fx.hero_pop(spin_btn.get_global_rect())
	main.shake(2.0, 0.15)
	main.buzz("big")
	Sfx.play("whoosh")
	for i in range(3):
		get_tree().create_timer(0.04 * i).timeout.connect(func(): Sfx.play("chip_place", 1.2 + 0.25 * i))
	var seen := {}
	for c in run.felt.chips:
		if c.is_bet() and not seen.has(c.bet):
			seen[c.bet] = true
			var gp: Vector2 = main.fx.local(felt_view.key_global(c.bet))
			main.fx.glint(gp, 6, Color(1, 0.95, 0.7), 6.0)
			main.fx.ring(gp, P.K_GOLD)


## PRESS: throw again on a paid table. A win adds its Take; a miss gives back everything over the
## payment and ends the table. The payment itself is always safe.
func _on_press() -> void:
	if spinning or await_continue or not main.run.is_paid() or main.dialogue.is_open():
		return
	_pressing = true
	_on_spin()
	_pressing = false


var _pressing := false


func _press_text() -> String:
	var over: float = main.run.press_over()
	var left: int = int(main.run.table.get("spins_left", 0))
	var balls := "%d ball%s" % [left, "" if left == 1 else "s"]
	return "PRESS: score %s+ to win (%d%%). A miss loses %s. The payment is safe." % [P.num_short(main.run.press_need()), int(round(chance * 100)),
		("+%s and %s" % [P.num_short(over), balls]) if over > 0.0 else balls]


## CASH OUT: leave a paid table with all of it.
func _cash_out() -> void:
	var run = main.run
	if not run.cash_out():
		return
	main.save_run()
	bet_history.clear()
	felt_view.queue_redraw()
	_finale("paid", "CASHED OUT", 1.0)
	main.fx.coin_rain(60)
	Sfx.play("clear")
	_spare_saved()
	_offer_continue(run)
	if main.fx.finale.kind != "":
		await get_tree().create_timer(main.fx.finale.clear_after()).timeout
	if await_continue and main.current == "table":   # (they may have pressed on already)
		count.show_tally()


## How a table ends (scenes/ui/finale.gd): the big one, or with Big moments REDUCED (or Room motion
## OFF) the plain stamp. A beaten Enforcer takes it badly, in person.
func _finale(kind: String, word: String, power: float = 1.0) -> void:
	if not visible:   # you've left for the menu
		return
	if not main.big_fx() or int(main.profile.settings.get("motion", 0)) == 2 or (main.fast_ui and not stage_test):
		main.fx.stamp(word, P.GOLD if kind == "paid" else P.DANGER, 1.2)
		return
	var tb: Dictionary = main.run.table
	var who := ""
	if kind == "paid" and tb.get("boss", false) and Content.ENFORCERS.has(tb.get("enforcer", "")):
		who = Content.ENFORCERS[tb.enforcer].name
	main.fx.callouts_done(0.0)   # the win's words make way
	main.fx.clear_callouts()   # the last word goes up on a clear screen
	main.fx.clear_stamps()
	main.fx.finale.play(kind, word, power, who, Color(str(main.run.room().get("lamp", "#ffd27a"))))


## The table is over: SPIN becomes CONTINUE, and you go on when you're ready.
func _offer_continue(run) -> void:
	spinning = false
	await_continue = true
	auto_spin = false
	_layout_auto(run)
	spin_btn.disabled = false
	spin_btn.text = "CONTINUE"
	spin_btn.set("hot_ready", true)
	spin_btn.call("punch")
	_status("Table over. Press CONTINUE when you're ready.", true)


## The payment's met with balls to spare: PAID, and the choice.
func _paid_moment(run) -> void:
	auto_spin = false
	_finale("paid", "PAID", clampf(_land_ratio, 0.2, 2.0))
	main.fx.coin_rain(40)
	Sfx.play("clear")
	main.tip("press")
	_layout_auto(run)


func _on_spin() -> void:
	var run = main.run
	if await_continue:
		if main.dialogue.is_open():
			return
		await_continue = false
		Sfx.play("click")
		main.route()
		return
	if spinning or run.phase != RunState.Phase.TABLE or main.dialogue.is_open():
		return
	if run.is_paid() and not _pressing:   # SPIN is CASH OUT here: the safe choice is the easy one
		_unzoom()
		_cash_out()
		return
	_unzoom()
	if not run.table_offer.is_empty():
		_status("Pick your free chip first (or No thanks).")
		Sfx.play("click")
		return
	var first_spin: bool = main.tutorial_on() and main.tutorial.want() == "spin"   # the guided first spin: felt chips come after
	if run.has_unplaced_chips() and not first_spin:
		_status("Place the chips in your rack before you spin.")
		if selected_item < 0:
			selected_item = 0
			_refresh_tokens()
		return
	if main.tutorial_on() and main.tutorial.want() == "talk":   # SPIN answers the card too
		main._coach_ok()
		return
	if main.tutorial_on() and not main.tutorial.allows("spin"):
		main.tutorial_refuse()
		Sfx.play("click")
		return
	var rigged := -99
	if main.tutorial_on() and main.tutorial.want() in ["spin", "demo"]:
		# The guided spin pays, but (outside the demo) not the whole table at once: there's a
		# table to play out yet.
		var ps: Array = main.tutorial.rigged_pockets(run.felt.board)
		for q in ps:
			if main.tutorial.want() == "demo" or not run.would_clear(q):
				rigged = q
				break
		if rigged == -99 and not ps.is_empty():
			rigged = ps[0]
	main.note_done()
	main.tutorial_did("spin")
	run.safety_net = main.tutorial_on() and not main.in_demo()   # the guided night can't be lost
	run.press_offers = (not main.fast_ui or press_test) and not main.tutorial_on()
	var was_paid: bool = run.is_paid()
	spinning = true
	_spun_at = {}
	main.hide_card(true)
	_spin_pop(run)
	bet_history.clear()
	spin_btn.disabled = true
	selected_item = -1
	score_rows = []
	score_scroll = 0.0
	score_follow = true
	spin_base = 0.0
	spin_mult = 1.0
	score_totalled = false
	climb_t = -1.0
	spin_score = 0.0
	shown_score = 0.0
	_score_digits = 0
	score_slam = 0.0
	spin_score_vis = false
	receipt = ""
	# The ball for this throw (The Tell and puzzle nights have already called it).
	var called: int = rigged if rigged != -99 else force_pocket
	force_pocket = -99
	if called != -99:
		run.table.drawn = [called, run._draw_pocket() if run.felt.board.def.get("twin", false) else -99]
	var ball_in: Array = run.draw_ball()
	var pocket: int = ball_in[0]
	var pocket2: int = ball_in[1]
	# The outcome is decided now; how it's shown can build to it. A throw that would pay the
	# table off leans in; it and a near miss teeter on the fret before they drop.
	var dur: float = 0.7 if fast() else 1.9
	var decisive: bool = run.would_clear(pocket)
	var finish := ""
	if not fast() and (decisive or _near_bet(pocket)):
		finish = Moments.FINISHES[randi() % Moments.FINISHES.size()]   # how the ball settles: never the same twice in a row feels canned
	# What each pocket would pay this spin (worked out for the HUD already), so the ball's hops
	# over your pockets can light them as it skitters, and the landing can punch by its size.
	_hop_takes = {}
	if Preview.spins_ready(run.felt):
		var sp: Dictionary = Preview.spins(run.felt)
		for q in sp:
			_hop_takes[q] = float(sp[q].take)
	_land_ratio = run.spin_ratio(pocket)
	wheel_view.spin_to(pocket, dur, pocket2, finish)
	if dur >= 1.5:
		Sfx.voice("no_more_bets")
	# On a phone the wheel is small in its corner: while the ball runs it comes out big over the felt.
	# With Options > Spin view on ROOM the whole screen becomes tonight's room, on any screen.
	var staged: bool = _stage_on()
	if staged:
		_stage_in(run)
	if portrait or staged:
		_phone_zoom_in()
	# Every throw, the wheel leans in a little (bigger, above the felt) so you can follow the ball.
	if main.profile.settings.shake and not (staged and not portrait):
		wheel_view.z_index = 6
		create_tween().tween_property(wheel_view, "zoom", SPIN_ZOOM, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Staging by what this one spin is worth: the whole target or more leans in with a heartbeat;
	# half of it slows the wheel; less plays straight (even when it happens to clear the table).
	var staging: String = "moment" if force_moment != "" else Moments.staging(_land_ratio)
	if staging != "" and main.big_fx() and main.profile.settings.shake:
		var kind: String = force_moment if force_moment != "" else ("slow" if staging == "slow" else Moments.pick(run.table.boss, last_moment))
		_moment_at(kind, maxf(0.1, dur - 0.8))
	elif dur >= 2.0:
		_roll_hold(dur - 1.5)
	force_moment = ""
	await wheel_view.spin_done
	var held := _held
	_held = false
	_lean_out()
	if not staged:
		_spin_zoom_out()
	Sfx.wheel("ball_drop")
	if staged:
		var B0 = run.felt.board
		stage.landed(B0.label(pocket), B0.colour_name(pocket), P.pocket_of(B0, pocket), ("angry" if run.table.boss else "surprised") if decisive else "smile",
			2 if _land_ratio >= 0.5 or decisive else (1 if float(_hop_takes.get(pocket, 0.0)) > 0.0 else 0))
	_call_pocket(pocket)
	if held:   # the band lets go of its held chord: a hit on a winner, a fall on a miss
		Sfx.duck(1.0, 0.0)
		Sfx.play("land_hit" if _land_ratio > 0.0 else "land_miss")
	main.buzz("place")
	main.shake(1.2, 0.1)
	_land_punch(pocket)
	var moved: int = 0 if called != -99 and not nudge_test else await _offer_nudge(run, staged)
	if moved != 0:
		pocket = run.draw_ball()[0]
		_land_ratio = run.spin_ratio(pocket)
		_land_punch(pocket)
	if staged:   # the number has been seen: back to the felt for the count
		await _stage_out()
	main.fx.beam(main.fx.local(wheel_view.pocket_global(pocket)), main.fx.local(felt_view.key_global(Board.straight_key(pocket))))
	var ctx := {"before": run.table.take, "target": run.table.target, "spins_before": run.table.spins_left,
		"stakes": run.felt.bet_stakes(), "layout": run.felt.chips.filter(func(c): return c.is_bet()).map(func(c): return [c.bet, c.value])}
	felt_view.held_bets = run.felt.bet_chips().map(func(c): return c.copy())   # they stay in view through the count
	felt_view.win_glow = {}
	_counting = {"night": run.night + 1, "name": run.table_name().to_upper(), "goal": run.goal_progress(), "take": run.table.take, "cash": run.cash}
	_spun_at = _counting
	var res: Dictionary = run.spin(pocket, pocket2)
	main.save_run()   # the spin is decided: keep it, even if the app is closed mid-count
	# A multi ball: extra balls split off on the wheel; every pocket it lit rings on the felt.
	var lit: Array = res.get("lit", [])
	if lit.size() > 1:
		wheel_view.split_to(lit.slice(1).map(func(l): return l.pocket), 0.35 if fast() else 0.6)
		felt_view.show_lit(lit)
		Sfx.wheel("ball_drop")
		main.buzz("tick")
		await get_tree().create_timer((0.25 if fast() else 0.5) + 0.12 * (lit.size() - 1)).timeout
	if res.get("glass_broke", false):
		if visible:
			main.fx.stamp("SHATTERED!", P.CYAN, 0.9)
		main.shake(2.0, 0.2)
	main.check_feats("spin", {"res": res, "staked": ctx.stakes, "target": ctx.target, "before": ctx.before,
		"spins_before": ctx.spins_before, "cleared": run.phase == RunState.Phase.SHOP or run.phase == RunState.Phase.VICTORY})
	history.append(pocket)
	if pocket2 != -99:
		history.append(pocket2)
	history_view.queue_redraw()
	last_pocket = pocket
	last_pocket2 = pocket2
	room.lean_in(_land_ratio >= 0.2)   # a count worth watching: the onlookers lean in
	await count.play(res, ctx)
	_counting = {}
	gauge_view.queue_redraw()
	room.lean_in(false)
	room.big_win(_land_ratio)
	# The winning bets go home to your stack now the count is done.
	for hc in felt_view.held_bets:
		_chips_home(hc.bet)
	felt_view.held_bets = []
	for gk in felt_view.win_glow.keys():   # the winning spot glows on a few seconds, then fades
		felt_view.win_glow[gk] = 4.0
	felt_view.queue_redraw()
	_log(res)
	# The result stays over the tray a moment, then the tray comes back; a long list stays up
	# until you're done reading it (tap it, or bet).
	score_hold = 3.5 if score_rows.size() * SCORE_ROW_H <= score_view.size.y - SCORE_LIST_Y - 3.0 else 30.0
	var cleared: bool = run.phase == RunState.Phase.SHOP or run.phase == RunState.Phase.VICTORY
	if cleared and ctx.spins_before <= 1 and not was_paid:
		log_box.append_text("[color=#f2c14e][b]*** PAID ON THE LAST BALL ***[/b][/color]\n")
		main.pending_lines.append({"speaker": "Dealer", "text": ["Last ball. Paid in full. I've seen grown men faint for less.", "The house hates a finish like that. I love it.", "On the very last ball. Somebody upstairs just spilled his drink."][randi() % 3]})
	if run.phase == RunState.Phase.GAME_OVER:
		main.last_layout = {"layout": ctx.layout, "short": maxf(0.0, ceil(run.table.target - run.table.take)), "target": run.table.target, "take": run.table.take}
	if res.get("spotted", false):
		main.fx.quip("Uncle Wei", Tutorial.SPOT_LINE)
	if run.phase != RunState.Phase.TABLE:
		if run.phase == RunState.Phase.GAME_OVER:
			_finale("bust", "BUSTED")
			main.shake(5.0, 0.5)
			room.bust()
			Sfx.play("bust")
			Sfx.play("groan")
		else:
			if res.has("press_lost"):
				_finale("bust", "PUSHED IT")
				if res.press_lost > 0.0:
					main.fx.callout("-%s SPARE TAKE" % P.num_short(res.press_lost), P.DANGER, 8)
				main.shake(3.0, 0.3)
				Sfx.play("groan")
			else:
				_finale("paid", "PAID", clampf(_land_ratio, 0.2, 2.0))
				main.fx.coin_rain(90)
				Sfx.play("clear")
				_spare_saved()
			if not main.fast_ui:
				await get_tree().create_timer(main.fx.finale.clear_after() if main.fx.finale.kind != "" else 0.9).timeout
				count.show_tally()
		if main.fast_ui:   # test runs: straight on
			await get_tree().create_timer(1.5).timeout
			spinning = false
			main.route()
			return
		await get_tree().create_timer(0.3).timeout
		_offer_continue(run)
	else:
		if run.is_paid():
			if was_paid:
				main.fx.callout("PRESS %d WON" % int(run.table.get("presses", 0)), P.GOOD, 8)
			else:
				_paid_moment(run)
			if not main.fast_ui:   # a double tap on SPIN mustn't cash you out
				await get_tree().create_timer(0.5).timeout
		spinning = false
		if main.in_demo():   # a demo felt: one spin each, then the guides move on
			refresh()
			main.tutorial_did("demo")
			return
		# A fresh hand every spin: the felt starts clear. AUTO lays the same layout again, and the
		# guided night's first spins put the winning chip back for you (REBET is taught later).
		var again: Array = []
		var guided: bool = main.tutorial_on() and main.tutorial.want() != "spin_free"
		if auto_spin or (_auto_rebet() and not guided):
			again = run.last_bets.keys()
		elif guided and main.tutorial.want() == "place_even":
			again = run.last_won
		if not again.is_empty() and run.rebet(again) > 0:
			Sfx.play("chip_place")
		main.save_run()
		refresh()
		_auto_next()


## Take past the payment is banked as spare Take for the Dealer: say so, loudly, from the meter.
func _spare_saved() -> void:
	var info: Dictionary = main.last_clear
	var spare: float = maxf(0.0, floor(float(info.get("take", 0.0)) - float(info.get("target", 0.0))))
	if spare <= 0.0:
		return
	var at: Vector2 = main.fx.local(hud.get_global_transform() * meter_rect.get_center())
	main.fx.burst(at + Vector2(meter_rect.size.x * 0.35, 0), 26, [P.VIOLET, P.VIOLET.lightened(0.4), P.CREAM], 130.0)
	main.fx.ring(at + Vector2(meter_rect.size.x * 0.35, 0), P.VIOLET.lightened(0.3))
	main.fx.toast("+%s SPARE TAKE SAVED" % P.num_short(spare), "Banked: %s. The Dealer takes it for favours." % P.num_short(main.run.overflow), P.VIOLET)


## The odds view: on or off (the % button, O). It stays as you left it, between tables and runs.
func _toggle_odds() -> void:
	var on: bool = not felt_view.odds_on
	felt_view.set_odds(on)
	main.profile.settings["odds_view"] = on
	odds_btn.add_theme_color_override("font_color", P.GOLD if on else P.CREAM)
	Sfx.play("click")
	_status("Odds view on: each bet shows its chance of hitting this spin, then what it pays." if on else "Odds view off.", true)


## AUTO spin: a toggle beside SPIN (once the guided night is over). On, it throws again after
## every count with the same bets, and stops when you tap it, the bets are gone or the table ends.
func _auto_available(run) -> bool:
	return run.phase == RunState.Phase.TABLE and run.night >= Content.AUTOSPIN_NIGHT and not main.tutorial_on() \
		and not main.in_demo() and run.puzzle == ""


func _layout_auto(run) -> void:
	if _spin_full.size == Vector2.ZERO:
		_spin_full = Rect2(spin_btn.position, spin_btn.size)
	press_btn.visible = run.is_paid()
	if run.is_paid():   # two buttons only: CASH OUT and PRESS
		auto_btn.visible = false
		skip_btn.visible = false
		var pw: float = floor(_spin_full.size.x * 0.4)
		P.place(spin_btn, _spin_full.position, Vector2(_spin_full.size.x - pw - 4.0, _spin_full.size.y))
		P.place(press_btn, _spin_full.position + Vector2(_spin_full.size.x - pw, 0), Vector2(pw, _spin_full.size.y))
		press_btn.disabled = spinning
		press_btn.text = "%s\n%s+" % [Lang.tr_text("PRESS"), P.num_short(run.press_need())]
		return
	var on: bool = _auto_available(run)
	var skip: bool = run.can_skip() and not spinning and not main.tutorial_on()
	auto_btn.visible = on
	skip_btn.visible = skip
	if not on:
		auto_spin = false
	var aw := 46.0
	var side: float = (aw + 4.0) * (int(on) + int(skip))
	P.place(spin_btn, _spin_full.position, Vector2(_spin_full.size.x - side, _spin_full.size.y))
	var x: float = _spin_full.position.x + _spin_full.size.x - side + 4.0
	if skip:   # SKIP shares SPIN's spot until the first ball
		P.place(skip_btn, Vector2(x, _spin_full.position.y), Vector2(aw, _spin_full.size.y))
		skip_btn.add_theme_color_override("font_color", Color("#cfe0f8"))
		x += aw + 4.0
	if not on:
		return
	P.place(auto_btn, Vector2(x, _spin_full.position.y), Vector2(aw, _spin_full.size.y))
	auto_btn.text = "AUTO\nON" if auto_spin else "AUTO"
	auto_btn.add_theme_color_override("font_color", P.GOLD if auto_spin else P.CREAM)


func _toggle_auto() -> void:
	auto_spin = not auto_spin
	Sfx.play("click")
	_layout_auto(main.run)
	if auto_spin:
		_status("AUTO spin on: the same bets go down and spin until you tap AUTO again.")
		if not spinning:
			_on_spin()


func _auto_next() -> void:
	if not auto_spin:
		return
	var run = main.run
	if run.phase != RunState.Phase.TABLE or not _has_bets() or not run.table_offer.is_empty() or run.has_unplaced_chips():
		auto_spin = false   # nothing to throw with: hand it back to the player
		_layout_auto(run)
		return
	await get_tree().create_timer(0.15 if fast() else 0.45).timeout
	if auto_spin and not spinning and run.phase == RunState.Phase.TABLE and not main.dialogue.is_open() \
			and not main.pause.visible and not main.info_panel.visible:
		_on_spin()


## The ball clicking over a fret: higher and brighter while it's fast.
func _on_fret(speed: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _tick_at < 38:
		return
	_tick_at = now
	Sfx.wheel("tick", 0.75 + 0.6 * speed)


var _hop_takes := {}   ## this spin: what each pocket would pay (for the hops and the landing)
var _land_ratio := 0.0  ## this spin's Take against the table's target


## Mid-skitter the ball touches down on a pocket: if that pocket would pay you, it lights on the
## wheel and the felt with a bright, rising tick ("it's on my number!"), bigger for a big one.
func _on_hop(pocket: int, n: int) -> void:
	var take: float = _hop_takes.get(pocket, 0.0)
	if take <= 0.0:
		return
	var big: bool = take >= maxf(1.0, main.run.table.target - main.run.table.take)
	felt_view.flash(Board.straight_key(pocket), 0.35 if not big else 0.6)
	wheel_view.highlight = [pocket]
	wheel_view.queue_redraw()
	get_tree().create_timer(0.16).timeout.connect(func():
		if wheel_view.highlight == [pocket]:
			wheel_view.highlight = []
			wheel_view.queue_redraw())
	Sfx.play("win", 1.5 + 0.12 * n)
	if big:
		Sfx.play("ooh", 1.1)
	main.buzz("tick")


## The landing, sized to what it pays before the count even starts: a win bursts gold out of the
## pocket and kicks the wheel; a big one more so. A blank lands with just the thud.
var _held := false   ## the band is holding its chord for this throw (see _roll_hold)


## Every throw that isn't a big moment: as the ball slows the band drops back and holds a chord,
## and the landing answers it (land_hit / land_miss). Big moments have their own staging.
func _roll_hold(after: float) -> void:
	await get_tree().create_timer(after).timeout
	if not spinning or not wheel_view.animating or lean_active:
		return
	_held = true
	Sfx.duck(0.55, 2.0)
	Sfx.play("roll_hold")


## The dealer calls the number ("Seventeen, black"), if the voice lines are installed.
func _call_pocket(pocket: int) -> void:
	var line: String = str(main.run.felt.board.label(pocket)).to_lower().replace(" ", "_")
	if Sfx.voice("n_" + line):
		return
	Sfx.voice(str(main.run.felt.board.colour_name(pocket)).to_lower())


func _land_punch(pocket: int) -> void:
	if _land_ratio <= 0.0 or not main.big_fx():
		return
	var at: Vector2 = main.fx.local(wheel_view.pocket_global(pocket))
	var k: float = clampf(_land_ratio, 0.05, 1.5)
	main.fx.burst(at, int(10 + 30 * k), [P.GOLD, P.CREAM, P.pocket_of(main.run.felt.board, pocket)], 70.0 + 80.0 * k)
	main.fx.glint(at, int(4 + 8 * k))
	Sfx.play("win", 1.0 + 0.3 * minf(k, 1.0))
	main.buzz("win" if k < 0.5 else "big")
	if main.profile.settings.shake:
		var z0: float = wheel_view.zoom
		var tw := create_tween()
		tw.tween_property(wheel_view, "zoom", z0 + 0.04 + 0.06 * minf(k, 1.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(wheel_view, "zoom", z0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The ball bouncing into the pockets: a clatter that climbs, and a tap on phones.
func _on_bounce(n: int) -> void:
	Sfx.wheel("tick", 1.3 + 0.2 * n)
	Sfx.play("chip_place", 0.7 + 0.1 * n)
	main.buzz("tick")


## Is one of your straight-up numbers right beside `pocket` on the wheel? (a near miss)
func _near_bet(pocket: int) -> bool:
	var B = main.run.felt.board
	for c in main.run.felt.chips:
		if Board.is_straight(c.bet):
			var n := Board.straight_number(c.bet)
			if n != pocket and B.wheel_distance(n, pocket) == 1:
				return true
	return false


## The decisive throw: for its last moments time slows, the band drops out and the room leans in.
## How it leans in varies (`kind`):
##   lean       the wheel grows towards you, the room dims, a heartbeat
##   spotlight  the room goes black but for a cone of light on the wheel; the ball trails fire
##              (spotlight_red: an Enforcer's table, in red)
##   cutin      the felt lights up beside the wheel: every square that would pay the table pulses
##   freeze     a split-second full stop just before the drop, a flash and a chime
##   wobble     the wheel sways as it slows, under a drumroll
##   slow       (a spin worth half the target) time slows and the wheel leans in a touch, nothing more
func _moment_at(kind: String, after: float) -> void:
	await get_tree().create_timer(after).timeout
	if not spinning or not wheel_view.animating:
		return
	moment = kind
	if kind != "slow":
		last_moment = kind
	lean_active = true
	wheel_view.z_index = 6
	Engine.time_scale = 0.55 * main.base_time_scale()
	Sfx.duck(0.12 if kind != "slow" else 0.4, 2.5)
	if kind != "slow":   # the tension layer carries a heartbeat: only for a spin worth the whole target
		Sfx.set_tension(1.0)
	main.buzz("tick")
	var tw := create_tween().set_parallel(true)
	match kind:
		"slow":
			# Worth half the target: time slows and the wheel leans in a touch. No heartbeat, no dimming.
			tw.tween_property(wheel_view, "zoom", 1.05, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		"lean":
			tw.tween_property(wheel_view, "zoom", 1.15, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(lean_dim, "color:a", 0.55, 0.4)
			Sfx.play("heartbeat")
			main.fx.edge_pulse(P.GOLD, 0.6)
		"spotlight", "spotlight_red":
			spot_col = Color(1.0, 0.3, 0.25) if kind == "spotlight_red" else Color(1.0, 0.9, 0.6)
			spot_cone.queue_redraw()
			if kind == "spotlight_red":   # an Enforcer's room goes blood-dark
				lean_dim.color = Color(0.09, 0.0, 0.01, lean_dim.color.a)
			tw.tween_property(lean_dim, "color:a", 0.85, 0.3)
			tw.tween_property(spot_cone, "modulate:a", 1.0, 0.3)
			tw.tween_property(wheel_view, "zoom", 1.08, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(wheel_view, "spot", 1.0, 0.3)
			Sfx.play("heartbeat")
			main.fx.edge_pulse(P.DANGER if kind == "spotlight_red" else P.GOLD, 0.7)
		"cutin":
			# The felt joins the wheel above the dimmed room; the squares that would pay it all off pulse.
			# (On the full-screen spin the wheel's gold ticks say it instead: the felt stays away.)
			if stage.k <= 0.0:
				felt_view.z_index = 6
			tw.tween_property(lean_dim, "color:a", 0.5, 0.35)
			tw.tween_property(wheel_view, "zoom", 1.06, 0.4)
			var winners: Array = main.run.felt.board.pockets.filter(func(p): return main.run.would_clear(p))
			for k in range(3):
				get_tree().create_timer(0.05 + k * 0.32).timeout.connect(func():
					if lean_active:
						for p in winners:
							felt_view.flash(Board.straight_key(p), 0.6)
						Sfx.play("tick", 1.6))
			Sfx.play("heartbeat")
		"freeze":
			tw.tween_property(wheel_view, "zoom", 1.1, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(lean_dim, "color:a", 0.45, 0.35)
			Sfx.play("heartbeat")
			# Just before the drop: everything stops dead for a breath.
			get_tree().create_timer(0.3).timeout.connect(func():
				if not lean_active:
					return
				Engine.time_scale = 0.02 * main.base_time_scale()
				main.fx.flash(0.45)
				Sfx.play("rare")
				get_tree().create_timer(0.32, true, false, true).timeout.connect(func():
					if lean_active:
						Engine.time_scale = 0.55 * main.base_time_scale()))
		"closeup":
			# The camera follows the ball down: the wheel grows and slides so the ball stays centred
			# while it skitters over the frets; every hop clacks.
			tw.tween_property(lean_dim, "color:a", 0.6, 0.35)
			tw.tween_property(wheel_view, "zoom", 1.75, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(wheel_view, "focus_k", 0.85, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			Sfx.play("heartbeat")
			main.fx.edge_pulse(P.CREAM, 0.6)
		"wobble":
			tw.tween_property(lean_dim, "color:a", 0.4, 0.4)
			tw.tween_property(wheel_view, "zoom", 1.08, 0.4)
			tw.tween_method(func(v: float): wheel_view.tilt = sin(v * TAU * 3.0) * 0.07 * (1.0 - v), 0.0, 1.0, 0.95)
			Sfx.play("drumroll")
	await get_tree().create_timer(0.45).timeout
	if lean_active and kind in ["lean", "spotlight", "spotlight_red"]:
		Sfx.play("heartbeat")
		main.buzz("tick")


const SPIN_ZOOM := 1.12   ## how far the wheel leans in on every throw


## After the landing: hold the zoom a beat so the pocket reads big, then ease back.
func _spin_zoom_out() -> void:
	if wheel_view.zoom == 1.0 and wheel_view.z_index == 0:
		return
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(wheel_view, "zoom", 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		if not lean_active and not _phone_zoomed:
			wheel_view.z_index = 0)
	_phone_zoom_out()


const PHONE_SPIN_SCALE := 2.3   ## how big the phone wheel comes out while the ball runs
var _phone_zoomed := false
var _phone_home := Rect2()       ## the wheel's own slot, to go back to
var _phone_tw: Tween
var phone_dim: ColorRect


## Phone only: lift the wheel out of its corner, big and centred over the felt, with the room
## dimmed behind it, so the ball can be followed. Control scale, so the art and the pocket
## positions (global transform) stay true.
func _phone_zoom_in() -> void:
	if _phone_zoomed:
		_phone_zoom_reset(false)   # still on its way home from the last ball
	_phone_zoomed = true
	_phone_home = Rect2(wheel_view.position, wheel_view.size)
	if phone_dim == null:
		phone_dim = ColorRect.new()
		phone_dim.color = Color(0.02, 0.01, 0.03, 0.0)
		phone_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		phone_dim.z_index = 5
		P.place(phone_dim, Vector2(-400, -400), Vector2(1600, 2000))
		add_child(phone_dim)
	var k: float = minf(PHONE_SPIN_SCALE, 344.0 / maxf(1.0, wheel_view.size.x))
	var half: Vector2 = wheel_view.size / 2.0
	var at := Vector2(180.0, maxf(half.y * k + 40.0, 300.0 + _ey() * 0.5))
	var staged: bool = stage.k > 0.0
	if not portrait:   # twice the pixels on a 720p screen: the wheel's art stays crisp
		k = STAGE_SCALE
		at = Vector2(P.W / 2.0, P.H - half.y * k - 14.0)
	if staged:
		stage.wheel_at = at
		stage.wheel_r = half.x * k
	wheel_view.pivot_offset = half
	wheel_view.z_index = 6
	var t: float = 0.2 if fast() else 0.35
	if _phone_tw != null:
		_phone_tw.kill()
	_phone_tw = create_tween().set_parallel(true)
	_phone_tw.tween_property(wheel_view, "scale", Vector2(k, k), t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_phone_tw.tween_property(wheel_view, "position", at - half, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not staged:
		_phone_tw.tween_property(phone_dim, "color:a", 0.6, t)


## Back to its corner once the landing has been seen.
func _phone_zoom_out(hold: float = -1.0) -> void:
	if not _phone_zoomed:
		return
	var t: float = 0.2 if fast() else 0.35
	if _phone_tw != null:
		_phone_tw.kill()
	_phone_tw = create_tween()
	_phone_tw.tween_interval(hold if hold >= 0.0 else (0.3 if fast() else 0.8))
	_phone_tw.tween_property(wheel_view, "scale", Vector2.ONE, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_phone_tw.parallel().tween_property(wheel_view, "position", _phone_home.position, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_phone_tw.parallel().tween_property(phone_dim, "color:a", 0.0, t)
	_phone_tw.tween_callback(func():
		_phone_zoomed = false
		if not lean_active:
			wheel_view.z_index = 0)


## Snap the phone zoom off at once (a relayout, leaving the table).
func _phone_zoom_reset(stage_too: bool = true) -> void:
	if stage_too and stage != null:
		if _stage_tw != null:
			_stage_tw.kill()
		stage.k = 0.0
		wheel_view.marks = {}
	if _phone_tw != null:
		_phone_tw.kill()
	if _phone_zoomed:
		wheel_view.scale = Vector2.ONE
		wheel_view.position = _phone_home.position
	_phone_zoomed = false
	if phone_dim != null:
		phone_dim.color.a = 0.0


## Options > Spin view: ROOM (the default) gives every throw the whole screen. The quick speeds
## and INSTANT counts stay at the table.
func _stage_on() -> bool:
	return bool(main.profile.settings.get("spin_stage", true)) and not fast() and (not main.fast_ui or stage_test)


const STAGE_SCALE := 1.5   ## how big the wheel comes out on a wide screen
var _stage_tw: Tween


func _stage_in(run) -> void:
	var boss: bool = run.table.boss
	var who: String = Content.ENFORCERS[run.table.enforcer].name if boss and Content.ENFORCERS.has(run.table.get("enforcer", "")) else "Dealer"
	var left: float = maxf(0.0, ceil(run.table.target - run.table.take))
	if run.is_paid():
		stage.open(run.room(), who, boss, P.num(run.press_need()), "TO WIN THE PRESS")
	else:
		stage.open(run.room(), who, boss, P.num(left) if left < 1e10 else P.num_short(left))   # (the sign is small)
	stage.level = 0.0 if int(main.profile.settings.get("motion", 0)) == 2 else 1.0
	# The pockets that score are ticked in gold; the ones that would pay the table off shine.
	var marks := {}
	for q in _hop_takes:
		if _hop_takes[q] > 0.0:
			marks[q] = 2 if run.would_clear(q) else 1
	wheel_view.marks = marks
	if _stage_tw != null:
		_stage_tw.kill()
	stage.k = 0.01
	_stage_tw = create_tween()
	_stage_tw.tween_property(stage, "k", 1.0, 0.28).set_trans(Tween.TRANS_SINE)


func _stage_out() -> void:
	await get_tree().create_timer(0.7).timeout
	_phone_zoom_out(0.0)
	if _stage_tw != null:
		_stage_tw.kill()
	_stage_tw = create_tween()
	_stage_tw.tween_property(stage, "k", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	_stage_tw.tween_callback(func(): wheel_view.marks = {})
	await get_tree().create_timer(0.36).timeout


## The ball has landed. If a nudge or two would do better, ask (auto-spin decides for itself), and
## move it. Returns how many pockets it moved (minus is anticlockwise).
var nudge_bar = null
var nudge_test := false   ## scripted runs (fast_ui) are only asked when they test it


func _offer_nudge(run, staged: bool) -> int:
	if run.nudges_left() <= 0 or main.in_demo() or (main.tutorial_on() and not main.tutorial.nudges_known()) or (main.fast_ui and not nudge_test):
		if main.tutorial_on() and main.tutorial.want() == "nudge":
			main.tutorial_did("nudge")
		return 0
	var opts: Array = run.nudge_options()
	if not run.nudge_worth(opts):
		if main.tutorial_on() and main.tutorial.want() == "nudge":
			main.tutorial_did("nudge")
		return 0
	var d := 0
	if auto_spin:
		d = run.best_nudge(opts)
	else:
		if not fast():
			await get_tree().create_timer(0.35).timeout   # the number first, then the question
		main.lesson("nudges")
		nudge_bar = NudgeBar.new()
		var bar = nudge_bar
		bar.on_show = func(q: int):
			wheel_view.highlight = [q]
			wheel_view.queue_redraw()
			felt_view.flash(Board.straight_key(q), 0.5)
		var rise: float = 34.0 if staged and not portrait else 0.0   # the bar covers the wheel's foot: slide it up into view
		if rise > 0.0:
			var up := create_tween().set_parallel(true)
			up.tween_property(wheel_view, "position:y", wheel_view.position.y - rise, 0.2).set_trans(Tween.TRANS_SINE)
			up.tween_property(stage, "wheel_at:y", stage.wheel_at.y - rise, 0.2).set_trans(Tween.TRANS_SINE)
		add_child(bar)
		bar.open(main, run.felt.board, opts, run.nudges_left(), _nudge_rect(staged))
		main.tutorial_prompt()   # the guided night's lesson on this very moment
		Sfx.play("ooh", 1.0)
		main.buzz("tick")
		d = await bar.picked
		main.note_done("nudges")
		if main.tutorial_on() and main.tutorial.want() == "nudge":
			main.tutorial_did("nudge")
		nudge_bar = null
		bar.queue_free()
		wheel_view.highlight = []
	if d == 0 or not run.nudge(d):
		return 0
	balls_view.queue_redraw()
	main.buzz("place")
	await wheel_view.nudge_to(d, fast() or main.fast_ui or int(main.profile.settings.get("motion", 0)) == 2)
	var B = run.felt.board
	var q: int = run.draw_ball()[0]
	if staged:
		var got: Dictionary = opts.filter(func(o): return o.pocket == q and o.d == d)[0]
		stage.landed(B.label(q), B.colour_name(q), P.pocket_of(B, q), "surprised" if got.pays else "smile", 2 if got.pays else (1 if got.take > 0.0 else 0))
	_call_pocket(q)
	return d


## Where the choice opens: along the foot of the room, or over the tray with the felt in view.
func _nudge_rect(staged: bool) -> Rect2:
	var h: float = 66.0 + 3.0 * _dy()
	if portrait:
		return Rect2(4, tray_view.position.y - 2.0, 352, h + 6.0) if not staged else Rect2(4, minf(size.y, 640.0) - h - 90.0, 352, h + 6.0)
	if staged:
		return Rect2(floor((P.W + _ex()) / 2.0 - 200.0), 354.0 - h, 400, h)
	return Rect2(tray_view.position + Vector2(8, 4), Vector2(minf(tray_view.size.x - 16.0, 470.0), h))


func _lean_out() -> void:
	if not lean_active:
		return
	lean_active = false
	main.apply_speed()
	Sfx.duck(1.0, 0.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(wheel_view, "zoom", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lean_dim, "color:a", 0.0, 0.3)
	tw.tween_property(spot_cone, "modulate:a", 0.0, 0.3)
	tw.tween_property(wheel_view, "spot", 0.0, 0.4)
	tw.tween_property(wheel_view, "tilt", 0.0, 0.2)
	tw.tween_property(wheel_view, "focus_k", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func():
		if not _phone_zoomed:
			wheel_view.z_index = 0
		felt_view.z_index = 0
		lean_dim.color = Color(0.02, 0.01, 0.03, 0.0)
		moment = "")


## The spotlight: a soft cone of light from above onto the wheel (drawn over the dimmed room).
func _draw_cone() -> void:
	var c: Vector2 = wheel_view.position + wheel_view.size / 2.0 - spot_cone.position
	var r: float = minf(wheel_view.size.x, wheel_view.size.y) / 2.0 * wheel_view.scale.x
	var top: float = -spot_cone.position.y
	var src := Vector2(c.x + r * 0.9, top)   # the lamp: up and to the side, so the beam shows beside the wheel
	for k in range(5):
		var w: float = 6.0 + k * 6.0
		spot_cone.draw_colored_polygon(PackedVector2Array([src - Vector2(w, 0), src + Vector2(w, 0),
			c + Vector2(r + 6 + k * 5, r * 0.3), c + Vector2(-r - 6 - k * 5, r * 0.3)]), Color(spot_col, 0.07))
	for k in range(3):
		spot_cone.draw_circle(c, r + 4.0 + k * 7.0, Color(spot_col, 0.10), true, -1.0, false)


func _bet_name(key: String) -> String:
	if key == "":
		return ""
	if Board.is_straight(key):
		return main.run.felt.board.label(Board.straight_number(key))
	return felt_view._outside_name(key).to_upper()


func _chip_icon(key: String) -> String:
	for c in main.run.felt.chips_on(key):
		if not c.is_bet():
			return c.kind
	return "bet"


func _fmt(x: float) -> String:
	if absf(x) >= 1000.0:
		return P.num(x)
	return str(int(x)) if is_equal_approx(x, round(x)) else "%.1f" % x   # |x| < 1000 here


func _log(res: Dictionary) -> void:
	var B = main.run.felt.board
	log_box.append_text("[color=#f2c14e]Ball: %s %s   Take +%s (paid %s, lost %d)[/color]\n" % [
		B.label(res.pocket), B.colour_name(res.pocket), P.num(res.take), P.num(res.gross), res.lost])
	for l in Resolver.log_lines(res):
		log_box.append_text("  " + l + "\n")
