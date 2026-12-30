extends Control
## The Cage between tables: a row of vendor windows, each selling different things for a
## different currency (cash, or betting chips at your next table). The felt on the right is where you
## place, move or sell your permanent chips.

const P := preload("res://scenes/ui/palette.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const DUTY_W := 56.0   ## landscape: the bottom-left corner, where the vendor on duty stands
const Art := preload("res://scenes/ui/art.gd")
const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Builds := preload("res://core/builds.gd")
const Coach := preload("res://core/coach.gd")
const FreePick := preload("res://scenes/ui/free_pick.gd")
const RunState := preload("res://core/run_state.gd")
const FeltView := preload("res://scenes/ui/felt_view.gd")
const Preview := preload("res://core/preview.gd")
const Story := preload("res://core/story.gd")
const Token := preload("res://scenes/ui/token_button.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")
const Placing := preload("res://scenes/ui/placing.gd")
const Balls := preload("res://core/balls.gd")
const CagePlay := preload("res://scenes/ui/cage_play.gd")
const DragGhost := preload("res://scenes/ui/drag_ghost.gd")
const RulesRow := preload("res://scenes/ui/rules_row.gd")

var CAGE := Rect2(8, 28, 470, 100)   ## the vendor windows: a counter across the top
var CHOICE := Rect2(8, 28, 470, 150)  ## the pick-one panel (bonus, refine, events) over the counter
var _jobs: Array = []    ## where the hovered square's chips pay, worked out a few pockets a frame
var _jobs_key := ""
var shop_rules: Label                ## your build, bag and perks in words, under the House Rule slots
var rules_box: Control               ## your House Rule slots, always on show (drop a Pit Boss rule in)
var rules_slots: HBoxContainer
var rule_slot_ctrls: Array = []
var selling_rules := false           ## SELL mode + a tap on your rules: the pick-a-rule-to-sell panel
var sell_rule_pick := ""

var main
var fluid := true   ## fills the whole (possibly longer) frame: see main._fit_screens
var cage_view: Control
var counter: Control          ## holds one token row per vendor window
var play                      ## the Cage in motion, over the counter (scenes/ui/cage_play.gd)
var windows: Array = []       ## [{rect, vendor}] for drawing
var cage_scroll := 0.0        ## portrait: how far a counter too wide for the screen is scrolled
var cage_overflow := 0.0      ## ...and how far it can go
var cage_arrows: Array = []   ## the < > that scroll it
var service_box: HBoxContainer
var desc_title: Label
var desc_body: Label
var next_lbl: Label
var night_track: Control   ## tonight's three tables as pips (the boss a red star); tap for the night card
var felt_view
var mode_box: HFlowContainer   ## PLACE / MOVE / SELL / TRADE / REFINE (wraps in portrait)
var rack: HFlowContainer
var status_lbl: Label
var mode := "place"
var selected_item := -1
var board_id := ""
var t := 0.0


var speed_btn: Button   ## fast-forward: > / >> / >>>
var portrait := false
var dp: Panel           ## the description panel
var nb                  ## NEXT TABLE
var undo_btn            ## UNDO: takes back the last buy, sale, move or placement this visit
var _undo: Array = []         ## run snapshots (RunState.to_dict) to step back to, newest last
var _undo_last: Dictionary = {}   ## the run as the last refresh saw it
var _undo_visit := ""         ## the visit the snapshots belong to
var _cash_warned := ""        ## the visit we already warned about leaving with idle cash
const UNDO_MAX := 12
var swap_btn: Button    ## before the boss: pay to face a different Enforcer tonight
const NB_W := 150.0      ## NEXT TABLE's width in landscape
const BOTTOM := 354.0    ## landscape: where the bottom row stops
var _nb_rect := Rect2()  ## landscape: NEXT TABLE's whole spot (SWAP BOSS takes its foot when shown)
var _leaving := false    ## NEXT TABLE was pressed: its pop is playing before the table loads
var mb                  ## MENU
var chips_lbl: Label
var rack_lbl: Label
var picked := -1        ## the stock item being looked at (click again or BUY to buy it)
var picked_ref = null
var buy_btn             ## BUY in the description panel (a marquee button)
var choice: Panel = null   ## the pick-one overlay (opening pick / early-clear bonus / refine)
var refine_id := -1        ## the chip waiting for a Refine path
var drag_stock := -1       ## the counter item being dragged (drag to buy), or -1
var buy_zones: Array = []
var rack_box: Control    ## the framed rack, beside the counter: drag purchases in here
var reroll_tok: Control = null   ## the reroll button (the guides point at it)
var hand_tok: Control = null     ## the +1 IN button (the guides point at it)
var stock_toks: Array = []         ## [stock index, token] on the counter, for the guides to point at
var bag_box: Control     ## your six balls, beside the rack: drag a new ball onto the one it replaces


func setup() -> void:
	cage_view = Control.new()
	cage_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(cage_view, Vector2.ZERO, Vector2(640, 360))
	cage_view.draw.connect(_draw_cage)
	add_child(cage_view)
	counter = Control.new()
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(counter, Vector2.ZERO, Vector2(640, 360))
	add_child(counter)
	play = CagePlay.new()   # the shutters, the goods sliding out, the reroll's cards, what you buy on its way
	play.shop = self
	P.place(play, Vector2.ZERO, Vector2(640, 360))
	add_child(play)
	service_box = HBoxContainer.new()
	service_box.add_theme_constant_override("separation", 6)
	P.place(service_box, Vector2(8, 184))
	add_child(service_box)
	dp = Panel.new()
	dp.clip_contents = true   # a long vendor list stays inside the panel
	Art.card_panel(dp, P.LINE.darkened(0.2), false)
	P.place(dp, Vector2(8, 234), Vector2(288, 82))
	add_child(dp)
	desc_title = P.label(dp, "", P.FONT_SMALL, P.GOLD)
	P.place(desc_title, Vector2(6, 4))
	buy_btn = P.button(self, "BUY", func():
		if picked >= 0:
			_buy(picked), Vector2(92, 18), P.FONT_SMALL)
	P.place(buy_btn, Vector2(190, 60))
	buy_btn.visible = false
	desc_body = P.label(dp, "", P.FONT_SMALL, P.CREAM)
	desc_body.clip_text = true
	desc_title.clip_text = true
	shop_rules = P.label(self, "", P.FONT_SMALL, P.DIM)
	shop_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_rules.add_theme_constant_override("line_spacing", -2)
	shop_rules.clip_text = true
	shop_rules.mouse_filter = Control.MOUSE_FILTER_STOP   # tap it for the full list (rules, felt, bag)
	shop_rules.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			if mode == "sell" and not main.run.felt.house_rules.is_empty():
				selling_rules = true   # SELL mode: pick a rule to sell
				refresh()
			else:
				main.open_info("build" if main.run.aim != "" else "rules"))
	shop_rules.mouse_entered.connect(func(): _describe("YOUR RUN", "Tap for every House Rule, every chip on the felt and your bag of balls (Tab)."))
	rules_box = Control.new()
	rules_box.mouse_filter = Control.MOUSE_FILTER_PASS
	rules_box.draw.connect(_draw_rules_box)
	rules_box.set_drag_forwarding(Callable(), func(at, data): return _rules_can_drop(at, data), func(at, data): _rules_drop(at, data))
	rules_box.gui_input.connect(func(e):
		if ((e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)) \
				and e.position.y < _rules_top():
			main.open_info("build" if main.run.aim != "" else "rules"))   # the title: every rule, the felt, the bag
	add_child(rules_box)
	rules_slots = HBoxContainer.new()
	rules_slots.add_theme_constant_override("separation", 3)
	rules_slots.mouse_filter = Control.MOUSE_FILTER_PASS
	rules_box.add_child(rules_slots)
	P.place(desc_body, Vector2(6, 18), Vector2(276, 62))
	next_lbl = P.label(self, "", P.FONT_SMALL, P.CREAM)
	next_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next_lbl.clip_text = true
	P.place(next_lbl, Vector2(8, 318), Vector2(200, 40))
	next_lbl.add_theme_constant_override("line_spacing", -2)
	next_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	next_lbl.mouse_entered.connect(func():
		var r = main.run
		var hand := "Your hand: %d inside + %d outside chips every spin%s." % [r.hand_size.inside, r.hand_size.outside, (" + %d wild" % r.hand_size.wild) if int(r.hand_size.wild) > 0 else ""]
		_describe("NEXT TABLE", (hand + "\n" + r.next_table_detail()).strip_edges()))
	next_lbl.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			main.show_night())
	night_track = Control.new()
	night_track.mouse_filter = Control.MOUSE_FILTER_STOP
	night_track.draw.connect(_draw_track)
	night_track.mouse_entered.connect(func(): _describe("TONIGHT", "Three tables a night: the Floor, the High Roller, then the Enforcer (the boss). Tap to see all three."))
	night_track.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			main.show_night())
	add_child(night_track)
	nb = P.button(self, "NEXT TABLE >", _next, Vector2(84, 30), P.FONT_SMALL)
	nb.hero = true
	nb.fit_text = false
	nb.add_theme_font_override("font", P.title_font())
	mb = P.button(self, "MENU", func(): main.open_pause(), Vector2(40, 14), P.FONT_SMALL)
	P.place(mb, Vector2(594, 6))
	speed_btn = P.button(self, ">", func():
		main.cycle_speed()
		speed_btn.text = preload("res://core/profile.gd").SPEEDS[main.speed()].label, Vector2(26, 14), P.FONT_SMALL)
	P.place(speed_btn, Vector2(564, 6))
	undo_btn = P.button(self, "UNDO", undo, Vector2(32, 14), P.FONT_SMALL)
	undo_btn.disabled = true
	undo_btn.mouse_entered.connect(func(): _describe("UNDO", "Take back your last buy, sale, move or placement in this visit (Ctrl+Z). A reroll, or anything left to chance, can't be taken back."))
	P.place(undo_btn, Vector2(530, 6))
	P.gold_faces(nb)
	for s in ["font_color", "font_hover_color", "font_pressed_color"]:
		nb.add_theme_color_override(s, P.K_WOOD_DARK)
	P.place(nb, Vector2(212, 322))
	swap_btn = P.button(self, "SWAP BOSS", _swap_boss, Vector2(92, 30), P.FONT_SMALL)
	swap_btn.visible = false
	swap_btn.add_theme_color_override("font_color", P.DANGER.lightened(0.3))
	swap_btn.mouse_entered.connect(func(): _describe("SWAP THE BOSS", _swap_text()))

	felt_view = FeltView.new()
	P.place(felt_view, Vector2(304, 32))
	felt_view.bet_clicked.connect(_on_felt)
	felt_view.bet_hovered.connect(_on_felt_hover)
	felt_view.rack_dropped.connect(func(i: int, k: String):
		if k == "" or main.run.phase != RunState.Phase.SHOP:
			return
		selected_item = i
		mode = "place"
		_place_selected(k))
	felt_view.stock_dropped.connect(_on_stock_dropped)
	add_child(felt_view)
	chips_lbl = P.label(self, "YOUR CHIPS", P.FONT_SMALL, P.DIM)
	P.place(chips_lbl, Vector2(304, 152))
	mode_box = HFlowContainer.new()
	mode_box.add_theme_constant_override("h_separation", 4)
	mode_box.add_theme_constant_override("v_separation", 4)
	P.place(mode_box, Vector2(304, 164), Vector2(330, 0))
	add_child(mode_box)
	for m in [["place", "PLACE"], ["move", "MOVE $%d" % Content.RELOCATE_PRICE], ["sell", "SELL"]]:
		var b := P.button(mode_box, m[1], _set_mode.bind(m[0]), Vector2(62, 16), P.FONT_SMALL)
		b.toggle_mode = true
		b.set_meta("mode", m[0])
	# The rack and the bag sit beside the counter: framed boxes you drag purchases into.
	rack_box = Control.new()
	rack_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rack_box.draw.connect(_draw_rack_box)
	add_child(rack_box)
	bag_box = Control.new()
	bag_box.mouse_filter = Control.MOUSE_FILTER_STOP
	bag_box.draw.connect(_draw_bag_box)
	bag_box.set_drag_forwarding(func(at): return _bag_drag_data(at), func(at, data): return _bag_can_drop(at, data),
		func(at, data): _bag_drop(at, data))
	bag_box.gui_input.connect(_bag_input)
	bag_box.mouse_exited.connect(func():
		_bag_hover_to = -1
		main.hide_card())
	add_child(bag_box)
	rack_lbl = P.label(self, "RACK", P.FONT_SMALL, P.DIM)
	P.place(rack_lbl, Vector2(304, 188))
	rack = HFlowContainer.new()
	rack.add_theme_constant_override("h_separation", 4)
	rack.add_theme_constant_override("v_separation", 4)
	P.place(rack, Vector2(304, 198), Vector2(330, 0))
	add_child(rack)
	status_lbl = P.label(self, "", P.FONT_SMALL, P.DIM)
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(status_lbl, Vector2(304, 300), Vector2(330, 50))
	for d in [-1, 1]:   # portrait: scroll a counter with more windows than the screen is wide
		var ab := P.button(self, "<" if d < 0 else ">", func():
			cage_scroll = clampf(cage_scroll + d * 140.0, 0.0, cage_overflow)
			Sfx.play("click")
			refresh(), Vector2(16, 40), P.FONT_SMALL)
		ab.visible = false
		ab.z_index = 4
		cage_arrows.append(ab)
	for r in [Rect2(302, 184, 334, 112), Rect2(6, 182, 292, 50)]:
		var z := Control.new()
		P.place(z, r.position, r.size)
		z.visible = false
		z.set_drag_forwarding(Callable(), func(_at, data): return data is Dictionary and data.has("stock"),
			func(_at, data): _on_stock_dropped(int(data.stock), ""))
		z.draw.connect(_draw_buy_zone.bind(z))
		add_child(z)
		buy_zones.append(z)


## Landscape (640x360) or portrait (360x640): in portrait the counter runs the full width, the
## description sits under it, and the felt stands upright with your rack and modes beside it.
## How much taller a row of small text is than at 8px (Options > Text size, phones).
func _dy() -> float:
	return float(P.label_size() - P.FONT)


## The service tokens (reroll, +1 IN, +1 OUT): bigger on a phone held upright.
const SVC_SEP := 4.0   ## between the service tokens
const COL_GAP := 3.0   ## between the service row, the bag and the rack


func _svc_size() -> Vector2:
	if portrait:
		return Vector2(40, 44) * P.ui_k()
	# Landscape: three tokens fill the column beside the counter exactly.
	var col_w: float = P.W - P.MARGIN - (CAGE.end.x + P.GUTTER)
	return Vector2(floor((col_w - 2.0 * SVC_SEP) / 3.0), 40)


## Rack tokens in the Cage's rack box.
func _rack_ts() -> float:
	var ts: float = round(24.0 * (P.ui_k() if portrait else minf(P.ui_k(), 1.0 + _dy() / 16.0)))
	if rack_box != null and rack_box.size.y > 0.0:
		ts = minf(ts, rack_box.size.y - 6.0)   # inside the box, with a little room above and below
	return ts


## Where the rack's tokens start: after the RACK label.
func _rack_label_w() -> float:
	return 12.0 + P.font().get_string_size("RACK", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x


func relayout(tall: bool) -> void:
	portrait = tall
	felt_view.vertical = tall
	# The felt is the star here too: it fills the width under the counter.
	var ex: float = 0.0 if tall else maxf(0.0, P.W - 640.0)
	var ey: float = maxf(0.0, P.H - 640.0) if tall else 0.0
	var dy: float = _dy()
	var uk: float = P.ui_k()
	# Portrait: the counter, then the service row (with the rack beside it), then the bag on its
	# own row when things are bigger; the felt takes what's left.
	var cage_h: float = 100.0 + dy + (62.0 * (uk - 1.0) if tall else 0.0)
	var svc: Vector2 = _svc_size()
	var svc_y: float = 28.0 + dy + cage_h + 6.0
	var bag_row: bool = tall and (uk > 1.0 or dy > 0.0)
	var bag_h: float = 25.0 + 2.0 * dy
	var felt_y: float = (svc_y + svc.y + 4.0 + (bag_h + 2.0 if bag_row else 0.0)) if tall else 134.0 + dy
	# Portrait: the House Rule slots sit under the felt, so the felt leaves them room.
	var rules_h: float = _rules_slots_y() + _rule_slot_size(344.0) + 6.0
	felt_view.fit = Vector2(352, 330 + ey - (felt_y - 184.0) - maxf(0.0, rules_h - 24.0)) if tall else Vector2(624 + ex, 170 - 2.0 * dy)
	# No description panel any more: an item's tooltip card says what it is and does.
	dp.visible = false
	if felt_view.run != null:
		felt_view.layout()
	var fs: Vector2 = felt_view.size
	P.place(cage_view, Vector2.ZERO, Vector2(P.W, P.H))
	P.place(counter, Vector2.ZERO, Vector2(P.W, P.H))
	chips_lbl.visible = false
	if not tall:
		CAGE = Rect2(8, 28 + dy, 470 + ex, cage_h)
		CHOICE = Rect2(8, 28 + dy, 470 + ex, 150)
		# Beside the counter, one column flush with its top and bottom and the screen's margin:
		# the service tokens, your bag of balls, then your rack. Purchases are a short drag away.
		var col_x: float = CAGE.end.x + P.GUTTER
		var col_w: float = P.W - P.MARGIN - col_x
		var sv: Vector2 = _svc_size()
		service_box.add_theme_constant_override("separation", int(SVC_SEP))
		P.place(service_box, Vector2(col_x, CAGE.position.y), Vector2(col_w, sv.y))
		P.place(bag_box, Vector2(col_x, CAGE.position.y + sv.y + COL_GAP), Vector2(col_w, 25 + dy))
		var rack_y: float = bag_box.position.y + bag_box.size.y + COL_GAP
		P.place(rack_box, Vector2(col_x, rack_y), Vector2(col_w, CAGE.end.y - rack_y))
		P.place(dp, Vector2(8, 132), Vector2(624 + ex, 30))
		P.place(desc_title, Vector2(6, 3), Vector2(500, 10))
		P.place(desc_body, Vector2(6, 15), Vector2(500, 10))
		P.place(buy_btn, Vector2(214, 0), Vector2(110, 16))   # set beside the modes below
		_place_header(P.W - P.MARGIN, 276 + ex)
		P.place(felt_view, Vector2(floor(8 + (624 + ex - fs.x) / 2.0), felt_y))
		var by: float = felt_y + fs.y + 4
		# NEXT TABLE: a big hero button in the bottom-right corner, where your eye ends up; its top
		# lines up with the modes and the House Rules beside it, its right edge with the rack's.
		_nb_rect = Rect2(P.W - P.MARGIN - NB_W, by, NB_W, BOTTOM - by)
		P.place(nb, _nb_rect.position, _nb_rect.size)
		# The bottom-left corner is whoever's on duty (they speak from there): the modes and the
		# hint line start beside them.
		P.place(mode_box, Vector2(DUTY_W, by), Vector2(200, 0))
		P.place(buy_btn, Vector2(DUTY_W + 202, by), Vector2(84, 16))
		P.place(status_lbl, Vector2(DUTY_W, by + 20), Vector2(338 - DUTY_W, 358 - by - 20))
		status_lbl.add_theme_font_size_override("font_size", P.FONT_SMALL)
		status_lbl.add_theme_font_override("font", P.font())
		status_lbl.clip_text = false
		status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_lbl.max_lines_visible = -1
		rack_lbl.visible = false
		var rl: float = _rack_label_w()
		var rts: float = _rack_ts()
		P.place(rack, Vector2(rack_box.position.x + rl, round(rack_box.position.y + (rack_box.size.y - rts) / 2.0)), Vector2(rack_box.size.x - rl - 4.0, 0))
		var rbw: float = _nb_rect.position.x - P.GUTTER - 346.0
		var rbh: float = _rules_slots_y() + _rule_slot_size(rbw) + 4.0
		P.place(rules_box, Vector2(346, by), Vector2(rbw, rbh))
		P.place(shop_rules, Vector2(346, by + rbh + 2.0), Vector2(rbw, maxf(0.0, BOTTOM + 2.0 - by - rbh - 2.0)))
		P.place(buy_zones[0], rack_box.position, rack_box.size)
		P.place(buy_zones[1], Vector2(342, by - 2), Vector2(294 + ex - NB_W - 8, 358 - by))
	else:
		CAGE = Rect2(8, 28 + dy, 344, cage_h)
		CHOICE = Rect2(8, 28 + dy, 344, 150 + dy)
		P.place(service_box, Vector2(8, svc_y))
		# Reroll, +1 IN and +1 OUT, then the bag and rack beside them (or, bigger, the rack
		# beside them and the bag across the width under them).
		var sx: float = 8.0 + 3.0 * svc.x + 12.0 + 4.0
		if bag_row:
			P.place(rack_box, Vector2(sx, svc_y), Vector2(352 - sx, svc.y))
			P.place(bag_box, Vector2(8, svc_y + svc.y + 4), Vector2(344, bag_h))
		else:
			P.place(bag_box, Vector2(144, 132), Vector2(208, 25))
			P.place(rack_box, Vector2(144, 158), Vector2(208, 24))
		P.place(dp, Vector2(8, 182), Vector2(344, 30))
		P.place(desc_title, Vector2(6, 3), Vector2(232, 10))
		P.place(desc_body, Vector2(6, 15), Vector2(232, 10))
		P.place(buy_btn, Vector2(214, 580 + ey), Vector2(142, 22))   # the bottom bar, over NEXT TABLE
		_place_header(P.W - P.MARGIN, -1.0)
		P.place(felt_view, Vector2(floor(4 + (352 - fs.x) / 2.0), felt_y))
		var by: float = felt_y + fs.y + 4
		# One-hand bottom bar: the modes and NEXT TABLE sit together under your thumb.
		rack_lbl.visible = false
		var rl: float = _rack_label_w()
		P.place(rack, Vector2(rack_box.position.x + rl, round(rack_box.position.y + (rack_box.size.y - _rack_ts()) / 2.0)), Vector2(rack_box.size.x - rl - 4.0, 0))
		var rbh2: float = _rules_slots_y() + _rule_slot_size(344.0) + 4.0
		P.place(rules_box, Vector2(8, by), Vector2(344, rbh2))
		P.place(shop_rules, Vector2(8, by + rbh2 + 2.0), Vector2(344, maxf(0.0, 540 + ey - by - rbh2 - 2.0)))
		P.place(status_lbl, Vector2(8, 542 + ey), Vector2(344, 40))
		P.read_style(status_lbl)   # the reading size fits here on a phone
		status_lbl.clip_text = false
		status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_lbl.max_lines_visible = 2
		P.place(night_track, Vector2(8, 584 + ey), Vector2(44, 18))
		P.place(next_lbl, Vector2(54, 584 + ey), Vector2(154, 18))
		P.place(mode_box, Vector2(8, 610 + ey), Vector2(200, 0))
		P.place(nb, Vector2(212, 584 + ey), Vector2(144, 52))   # the biggest thing under your thumb
		P.place(buy_zones[0], rack_box.position, rack_box.size)
		P.place(cage_arrows[0], Vector2(0, CAGE.position.y + 44))
		P.place(cage_arrows[1], Vector2(P.W - 16, CAGE.position.y + 44))
		P.place(buy_zones[1], Vector2(4, by - 2), Vector2(352, 542 + ey - by))
	_bag_home = Rect2(bag_box.position, bag_box.size)
	bag_big = false
	bag_pick = -1
	sell_for = -1
	sell_confirm = -1
	if main != null and main.run != null and main.run.phase == RunState.Phase.SHOP:
		refresh()


## The top bar's controls: MENU, speed and UNDO share one height and 4px gaps, right-aligned to
## `right`, centred on the header line; the night track and the NEXT line sit before them (from
## `track_x`; -1: portrait, where they live in the bottom bar).
func _place_header(right: float, track_x: float) -> void:
	var dy: float = _dy()
	var mid: float = P.header_mid(dy)
	var h: float = P.header_btn_h(dy)
	var x: float = right
	for pair in [[mb, 40.0], [speed_btn, 26.0], [undo_btn, 34.0]]:
		var b: Button = pair[0]
		var w: float = maxf(pair[1], P.font().get_string_size("MENU" if b == mb else ("UNDO" if b == undo_btn else ">>>"), HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 10.0)
		b.custom_minimum_size = Vector2(w, h)
		x -= w
		P.place(b, Vector2(x, round(mid - h / 2.0)), Vector2(w, h))
		x -= 4.0
	if track_x < 0.0:
		return
	P.place(night_track, Vector2(track_x, round(mid - 10.0)), Vector2(44, 20))
	var lh: float = float(P.label_size()) + 4.0
	next_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	next_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	next_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var nx: float = track_x + 46.0
	P.place(next_lbl, Vector2(nx, round(mid - lh / 2.0)), Vector2(maxf(0.0, undo_btn.position.x - 6.0 - nx), lh))


## The glowing "DROP TO BUY" target shown while an item is dragged off the counter.
## The rack: a framed box beside the counter. Empty, it says what it's for.
func _draw_rack_box() -> void:
	var c := rack_box
	var r := Rect2(Vector2.ZERO, c.size)
	var held: bool = drag_stock >= 0 and drag_stock < main.run.shop.stock.size() and not _bag_bound(drag_stock)
	var glow: float = 0.55 + 0.45 * sin(t * 7.0) if held else 0.0
	Art.rbox(c, r, Color(P.PANEL, 0.85), P.GOLD.lerp(P.CREAM, glow * 0.4) if held else Color(P.GOLD, 0.55), 4, 1)
	var base: float = Art.baseline_for(P.font(), P.label_size(), r.size.y / 2.0)   # centred on the box
	Art.text(c, P.font(), Vector2(6, base), "RACK", 8, P.GOLD, false)
	if main.run.inventory.is_empty():   # the hint fills the room right of the label
		var rl: float = _rack_label_w()
		var room: float = r.size.x - rl - 6.0
		var tip: String = "DRAG HERE TO BUY" if P.font().get_string_size("DRAG HERE TO BUY", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x <= room else "DRAG HERE"
		Art.text(c, P.font(), Vector2(rl + room / 2.0, base), tip, 8, Color(P.CREAM, 0.55), true)


var bag_big := false      ## a Ballmaker ball is being dragged: the bag spreads out over the felt
var _bag_home := Rect2()  ## where the bag sits normally (beside the rack)
var sell_for := -1        ## a back-room rule waiting for the ball you'll give up (stock index; -1: none)
var sell_confirm := -1    ## a fancy ball tapped once to give up: tap it again to confirm
var bag_pick := -1        ## a bag ball tapped to move: the next tap on a slot puts it there (-1: none)
var drag_bag := -1        ## the bag slot whose ball is being dragged along the bag (-1: none)
var _bag_hover_to := -1   ## where a dragged bag ball would land (for the insertion marker)


## Stock that goes to the bag when dropped: a ball, an engraving, or a back-room rule (paid with a ball).
func _bag_bound(i: int) -> bool:
	var st: Array = main.run.shop.stock
	return i >= 0 and i < st.size() and (st[i].type in ["ball", "engraving"] or st[i].get("currency", "cash") == "ball")


## The bag: one slot per throw, in throw order (slot 1 is thrown first). Drag a ball along it to
## change when it's thrown. While a Ballmaker ball is dragged, the slots glow: drop it on the ball
## it should replace. Slots the next table won't reach (a short table) are dimmed: SITS OUT.
func _draw_bag_box() -> void:
	var c := bag_box
	var r := Rect2(Vector2.ZERO, c.size)
	var run = main.run
	var held: bool = _bag_bound(drag_stock) or sell_for >= 0
	var glow: float = 0.55 + 0.45 * sin(t * 7.0)
	var font := P.font()
	if bag_big:
		_draw_bag_big(c, r, held, glow)
		return
	Art.rbox(c, r, Color(P.PANEL, 0.85), Color(P.GOLD, glow) if held or drag_bag >= 0 else Color(P.GOLD, 0.55), 4, 1)
	var lh: float = float(P.label_size())
	var bk: float = lh / float(P.FONT)
	Art.text(c, font, Vector2(5, lh + 2), "BAG", 8, P.GOLD, false)
	Art.text(c, font, Vector2(5, r.size.y - 3.0), "1ST>", P.FONT_SMALL, P.DIM, false)
	var br: float = minf(5.0 * bk, (r.size.y - lh - 8.0) / 2.0)
	var throws: int = run.throws_next_table()
	for k in range(run.balls.size()):
		var sr: Rect2 = _bag_slot_rect(k)
		var out: bool = k >= throws
		if held:
			c.draw_rect(sr.grow(-1), Color(P.GOLD, 0.12 + 0.12 * glow))
		var b: Dictionary = run.balls[k]
		var p := Vector2(sr.get_center().x, 4.0 + br).floor()
		if k == drag_bag:
			c.draw_circle(p, br, P.DIM.darkened(0.4), false, 1.0, false)
		else:
			Art.ball(c, p, br, b.get("kind", "ivory"), b.get("eng", ""), t)
			if out:
				c.draw_circle(p, br + 0.5, Color(P.PANEL, 0.6))
		Art.text(c, font, Vector2(p.x, r.size.y - 3.0), "OUT" if out else str(k + 1), P.FONT_SMALL, P.DANGER if out else P.CREAM, true)
	# Where the dragged ball would land.
	if drag_bag >= 0 and _bag_hover_to >= 0 and _bag_hover_to != drag_bag:
		var tr: Rect2 = _bag_slot_rect(_bag_hover_to)
		var x: float = tr.position.x + 1.0 if _bag_hover_to < drag_bag else tr.end.x - 1.0
		c.draw_rect(Rect2(x - 1.0, 2.0, 2.0, r.size.y - 4.0), Color(P.GOLD, glow))


## While a new ball (or engraving) is held, the bag opens up over the felt: big slots, easy to hit.
func _bag_grow(on: bool) -> void:
	if bag_box == null or on == bag_big:
		return
	bag_big = on
	if on:
		var fr := Rect2(felt_view.position, felt_view.size)
		var h: float = clampf(fr.size.y * 0.62, 70.0, 120.0)
		P.place(bag_box, Vector2(fr.position.x, fr.position.y + 4.0), Vector2(fr.size.x, h))
		bag_box.move_to_front()
	else:
		P.place(bag_box, _bag_home.position, _bag_home.size)
	_bag_hover_to = -1
	bag_box.queue_redraw()


## The opened-up bag: a slot per throw, each a big target with its ball and throw number.
func _draw_bag_big(c: Control, r: Rect2, held: bool, glow: float) -> void:
	var run = main.run
	var font := P.font()
	Art.rbox(c, r, Color(P.PANEL, 0.96), Color(P.GOLD, glow), 4, 2)
	var src: int = drag_bag if drag_bag >= 0 else bag_pick
	var eng: bool = drag_stock >= 0 and held and run.shop.stock[drag_stock].type == "engraving"
	var sell_i: int = _selling()
	var title: String = "YOUR BAG: DROP ON THE BALL TO ENGRAVE" if eng else "YOUR BAG: DROP ON THE BALL IT REPLACES"
	if sell_i >= 0:
		title = "GIVE UP A BALL FOR %s (GONE FOR GOOD)" % Content.HOUSE_RULES[run.shop.stock[sell_i].id].name.to_upper()
		if sell_confirm >= 0 and sell_confirm < run.balls.size():
			title = "TAP IT AGAIN TO GIVE UP YOUR %s" % Balls.ball_name(run.balls[sell_confirm]).to_upper()
	if src >= 0:
		title = "DROP IT WHERE IT SHOULD BE THROWN" if drag_bag >= 0 else "TAP WHERE IT SHOULD BE THROWN"
	# Moving a ball: show the bag as it will be after the move (the rest shift along).
	var order: Array = range(run.balls.size())
	if src >= 0 and _bag_hover_to >= 0 and _bag_hover_to != src:
		order.remove_at(src)
		order.insert(_bag_hover_to, src)
	var tsz: int = Art.fit_size(font, [title], P.label_size(), r.size.x - 12.0)
	Art.text8(c, font, Vector2(r.size.x / 2.0, float(tsz) + 3.0), title, tsz, P.GOLD, true)
	var throws: int = run.throws_next_table()
	var lh: float = float(P.label_size())
	for k in range(run.balls.size()):
		var sr: Rect2 = _bag_slot_rect(k).grow(-3.0)
		var hot: bool = k == _bag_hover_to or (src >= 0 and _bag_hover_to < 0 and k == src)
		Art.rbox(c, sr, Color(P.GOLD, 0.28 + 0.12 * glow) if hot else Color(P.BLACK, 0.35), P.CREAM if hot else Color(P.GOLD, 0.35 + 0.3 * glow), 3, 2 if hot else 1)
		var br: float = clampf(minf(sr.size.x * 0.28, (sr.size.y - lh - 10.0) / 2.0), 5.0, 22.0)
		var p := Vector2(sr.get_center().x, sr.position.y + (sr.size.y - lh - 6.0) / 2.0 + 1.0).floor()
		var b: Dictionary = run.balls[order[k]]
		Art.ball(c, p, br * (1.12 if hot else 1.0), b.get("kind", "ivory"), b.get("eng", ""), t)
		var out: bool = k >= throws
		if out:
			c.draw_circle(p, br + 0.5, Color(P.PANEL, 0.6))
		if sell_i >= 0 and (hot or k == sell_confirm):   # this one goes: a red cross over it
			var d: float = br * 0.8
			c.draw_line(p - Vector2(d, d), p + Vector2(d, d), P.DANGER, 3.0)
			c.draw_line(p + Vector2(-d, d), p + Vector2(d, -d), P.DANGER, 3.0)
		Art.text(c, font, Vector2(p.x, sr.end.y - 3.0), "OUT" if out else ordinal(k + 1), 8, P.DANGER if out else P.CREAM, true)


## The back-room rule being paid for with a ball right now (dragged or tapped), else -1.
func _selling() -> int:
	if sell_for >= 0:
		return sell_for
	if drag_stock >= 0 and drag_stock < main.run.shop.stock.size() and main.run.shop.stock[drag_stock].get("currency", "cash") == "ball":
		return drag_stock
	return -1


func _bag_slot_rect(k: int) -> Rect2:
	var n: int = maxi(1, main.run.balls.size())
	if bag_big:
		var top: float = float(P.label_size()) + 10.0
		var bw: float = (bag_box.size.x - 12.0) / n
		return Rect2(6.0 + k * bw, top, bw, bag_box.size.y - top - 6.0)
	var x0: float = maxf(28.0, 12.0 + P.font().get_string_size("1ST>", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x)
	var w: float = (bag_box.size.x - x0 - 3.0) / n
	return Rect2(x0 + k * w, 2.0, w, bag_box.size.y - 4.0)


func _bag_slot_at(at: Vector2) -> int:
	for k in range(main.run.balls.size()):
		if _bag_slot_rect(k).has_point(at):
			return k
	return -1


## Pick a ball up off the bag to move it along (only while nothing's waiting to go in).
func _bag_drag_data(at: Vector2):
	var run = main.run
	var k: int = _bag_slot_at(at)
	if k < 0 or run.phase != RunState.Phase.SHOP or not run.shop.get("pending_ball", {}).is_empty():
		return null
	bag_pick = -1
	drag_bag = k
	_bag_grow(true)
	_bag_hover_to = k
	var b: Dictionary = run.balls[k]
	var ghost := Control.new()
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.draw.connect(func():
		ghost.draw_circle(Vector2(1, 2), 7.0, Color(0, 0, 0, 0.35))
		Art.ball(ghost, Vector2.ZERO, 7.0, b.get("kind", "ivory"), b.get("eng", ""), t))
	var holder := Control.new()
	holder.add_child(ghost)
	holder.scale = bag_box.get_global_transform().get_scale()
	if get_viewport().gui_is_dragging():   # (a real drag; the smoke test calls this directly)
		bag_box.set_drag_preview(holder)
	else:
		holder.free()
	Sfx.play("click")
	main.hide_card()
	bag_box.queue_redraw()
	return {"bag": k}


func _bag_can_drop(at: Vector2, data) -> bool:
	if data is Dictionary and data.has("bag"):
		var to: int = _bag_slot_at(at)
		if to != _bag_hover_to:
			_bag_hover_to = to
			bag_box.queue_redraw()
		return to >= 0
	if not (data is Dictionary and data.has("stock")):
		return false
	var i: int = int(data.stock)
	var run = main.run
	if not _bag_bound(i):
		return false
	var slot: int = _bag_slot_at(at)
	if slot != _bag_hover_to:
		_bag_hover_to = slot
		bag_box.queue_redraw()
	return slot >= 0


## "1st", "2nd", "3rd", "4th"...
static func ordinal(n: int) -> String:
	var suf := "th"
	if n % 100 < 11 or n % 100 > 13:
		suf = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return "%d%s" % [n, suf]


## A ball dropped on a bag slot: moved there (from the bag), or bought and put there (from the
## Ballmaker) in one go.
func _bag_drop(at: Vector2, data) -> void:
	var run = main.run
	var slot: int = _bag_slot_at(at)
	if data.has("bag"):
		var from: int = int(data.bag)
		_end_bag_drag()
		_move_bag_ball(from, slot)
		return
	_buy_into_bag(at, data, slot)


## Move the ball in bag slot `from` to `slot` (free, in the Cage), with a word and a puff.
func _move_bag_ball(from: int, slot: int) -> void:
	var run = main.run
	if slot < 0 or slot == from or not run.move_ball(from, slot):
		refresh()
		return
	Sfx.play("chip_place")
	var b: Dictionary = run.balls[slot]
	var throws: int = run.throws_next_table()
	status_lbl.text = ("%s now throws %s." % [Balls.ball_name(b), ordinal(slot + 1)]) if slot < throws \
		else "%s sits out the next table (it only throws %d balls)." % [Balls.ball_name(b), throws]
	var at_g: Vector2 = main.fx.local(bag_box.get_global_transform() * _bag_slot_rect(slot).get_center())
	main.fx.burst(at_g, 8, [P.CREAM], 50.0)
	refresh()


func _buy_into_bag(at: Vector2, data, slot: int) -> void:
	var run = main.run
	var i: int = int(data.stock)
	var item: Dictionary = run.shop.stock[i]
	if item.get("currency", "cash") == "ball":
		_end_stock_drag()
		_sell_ball_for(i, slot)
		return
	var block: String = run.buy_block(i)
	var ok: bool = run.buy_ball_onto(i, slot)
	_end_stock_drag()
	if not ok:
		Sfx.play("click")
		status_lbl.text = block if block != "" else "That can't go there."
		refresh()
		return
	main.profile.note_used(item.id)
	main.tutorial_did("buy")
	Sfx.play("buy")
	var at_g2: Vector2 = main.fx.local(bag_box.get_global_transform() * _bag_slot_rect(slot).get_center())
	main.fx.burst(at_g2, 22, [P.GOLD, P.CREAM], 110.0)
	main.fx.pop_text(at_g2 - Vector2(0, 14), "IN THE BAG!", P.GOLD)
	refresh()


func _end_bag_drag() -> void:
	drag_bag = -1
	_bag_hover_to = -1
	if bag_box != null and bag_pick < 0:
		_bag_grow(false)
		bag_box.queue_redraw()


## The back room: give up the ball in `slot` for stock item `i` (a House Rule), for good.
func _sell_ball_for(i: int, slot: int) -> void:
	var run = main.run
	var item: Dictionary = run.shop.stock[i]
	var block: String = run.buy_block(i)
	var gone: String = Balls.ball_name(run.balls[slot]) if slot >= 0 and slot < run.balls.size() else ""
	var at_g: Vector2 = main.fx.local(bag_box.get_global_transform() * _bag_slot_rect(slot).get_center()) if slot >= 0 else Vector2.ZERO
	sell_for = -1
	sell_confirm = -1
	if not run.buy_with_ball(i, slot):
		Sfx.play("click")
		status_lbl.text = block if block != "" else "That can't go there."
		_bag_grow(false)
		refresh()
		return
	main.profile.note_used(item.id)
	Sfx.play("bust")
	Sfx.play("buy")
	main.fx.burst(at_g, 26, [P.DANGER, P.CREAM, P.GOLD], 120.0)
	main.fx.pop_text(at_g - Vector2(0, 14), "GONE FOR GOOD", P.DANGER)
	main.fx.banner(Content.HOUSE_RULES[item.id].name.to_upper(), P.GOLD, 1.0, 120, 8)
	status_lbl.text = "The Pit Boss takes your %s. Every table throws one ball fewer now; %s is yours." % [gone, Content.HOUSE_RULES[item.id].name]
	_bag_grow(false)
	refresh()


## Stop a tap-to-move (tapped elsewhere, Esc, or the Cage changed): the bag folds back.
func _cancel_bag_pick() -> void:
	if sell_for >= 0:
		sell_for = -1
		sell_confirm = -1
		if drag_bag < 0 and drag_stock < 0:
			_bag_grow(false)
		return
	if bag_pick < 0:
		return
	bag_pick = -1
	if drag_bag < 0 and drag_stock < 0:
		_bag_grow(false)


## Tap a ball in the bag: its card, with when it's thrown at the next table.
func _bag_input(e: InputEvent) -> void:
	# Tap-to-move: tap a ball, then tap the slot it should be thrown from.
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and drag_bag < 0 and drag_stock < 0:
		var at: int = _bag_slot_at(e.position)
		var run = main.run
		if sell_for >= 0:   # the back room: tap the ball you'll give up (a fancy one asks twice)
			if at >= 0:
				var b: Dictionary = run.balls[at]
				var fancy: bool = str(b.get("kind", "ivory")) != "ivory" or str(b.get("eng", "")) != ""
				if fancy and sell_confirm != at:
					sell_confirm = at
					Sfx.play("click")
					bag_box.queue_redraw()
				else:
					_sell_ball_for(sell_for, at)
			bag_box.accept_event()
			return
		if bag_pick >= 0:
			var from: int = bag_pick
			bag_pick = -1
			_bag_grow(false)
			if at >= 0 and at != from:
				_move_bag_ball(from, at)
			else:
				bag_box.queue_redraw()
			bag_box.accept_event()
			return
		if at >= 0 and run.phase == RunState.Phase.SHOP and run.shop.get("pending_ball", {}).is_empty():
			bag_pick = at
			main.hide_card()
			_bag_grow(true)
			_bag_hover_to = -1
			Sfx.play("click")
			status_lbl.text = "Tap where the %s should be thrown (tap it again to leave it)." % Balls.ball_name(run.balls[at])
			bag_box.accept_event()
			return
	if bag_pick >= 0 or sell_for >= 0:   # picking a spot: light the slot under the pointer
		if e is InputEventMouseMotion:
			var h: int = _bag_slot_at(e.position)
			if h != _bag_hover_to:
				_bag_hover_to = h
				bag_box.queue_redraw()
		return
	var slot := -1
	if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed):
		slot = _bag_slot_at(e.position)
	if slot < 0 or drag_bag >= 0:
		return
	var b: Dictionary = main.run.balls[slot]
	var icon: String = "ball:" + str(b.get("kind", "ivory")) + ((":" + str(b.eng)) if str(b.get("eng", "")) != "" else "")
	var throws: int = main.run.throws_next_table()
	var when: String = ("THROWN %s AT THE NEXT TABLE" % ordinal(slot + 1).to_upper()) if slot < throws else "SITS OUT THE NEXT TABLE"
	main.card_near(bag_box, InfoCard.for_text(Balls.ball_name(b), when, Balls.ball_desc(b) + "\nDrag it, or tap it then tap a slot, to change when it's thrown.", icon))


## The House Rule slots box: the title line's height (the slots sit under it).
func _rules_top() -> float:
	return float(P.label_size()) + 6.0


## Where the slots start: just under the title.
func _rules_slots_y() -> float:
	return _rules_top() + 1.0


## A rule slot's size: as big as the box's width allows, up to a rack token.
func _rule_slot_size(w: float) -> float:
	var n: int = maxi(1, main.run.relic_slots() if main != null and main.run != null else Content.RELIC_SLOTS)
	var cap: float = 30.0 * P.ui_k() if portrait else 22.0
	return floor(minf(cap, (w - 8.0) / n - 3.0))


func _drag_rule_item() -> Dictionary:
	if drag_stock < 0 or drag_stock >= main.run.shop.stock.size():
		return {}
	var it: Dictionary = main.run.shop.stock[drag_stock]
	return it if it.type == "rule" and it.get("currency", "cash") != "ball" else {}


func _fill_rules_box(run) -> void:
	var ts: float = _rule_slot_size(rules_box.size.x)
	rule_slot_ctrls = RulesRow.fill(rules_slots, main, run, ts)
	P.place(rules_slots, Vector2(4, _rules_slots_y()), Vector2(rules_box.size.x - 8.0, ts))
	for sc in rule_slot_ctrls:
		if sc is Token:
			var r: String = sc.get_meta("rule")
			sc.pressed.connect(func():
				if mode == "sell":   # SELL mode: a tap on a rule offers it for sale
					selling_rules = true
					refresh()
				else:
					main.card_near(sc, InfoCard.for_rule(r, false)))
			sc.long_pressed = func(): main.open_info("rules")
	rules_box.queue_redraw()


func _draw_rules_box() -> void:
	var c := rules_box
	var run = main.run
	var lit: bool = not _drag_rule_item().is_empty()
	Art.rbox(c, Rect2(Vector2.ZERO, c.size), Color(P.PANEL, 0.7), Color(P.GOLD, 0.25 + (0.5 if lit else 0.0)), 3)
	var full: bool = run.felt.house_rules.size() >= run.relic_slots()
	var head: String = "HOUSE RULES %d/%d" % [run.felt.house_rules.size(), run.relic_slots()]
	var run_w: float = P.font().get_string_size("RUN >", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	if P.font().get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + run_w + 16.0 > c.size.x:
		head = "RULES %d/%d" % [run.felt.house_rules.size(), run.relic_slots()]   # a narrow box: the short title
	if lit:
		head = "DROP ON ONE TO SWAP" if full and not bool(_drag_rule_item().get("level_up", false)) else "DROP IN A SLOT"
	Art.text(c, P.font(), Vector2(5, _rules_top() - 3.0), head, P.FONT_SMALL, P.GOLD if lit else P.DIM)
	if not lit:   # (while a rule is held, the drop prompt takes the whole title line)
		Art.text(c, P.font(), Vector2(c.size.x - 5.0 - run_w, _rules_top() - 3.0), "RUN >", P.FONT_SMALL, Color(P.CREAM, 0.6))
	for sc in rule_slot_ctrls:   # empty slots pulse gold while a rule is held over the box
		if not sc is Token and is_instance_valid(sc) and bool(sc.get_meta("lit", false)) != lit:
			sc.set_meta("lit", lit)
			sc.queue_redraw()
	if lit and full:   # a full box: every rule you own could be the one that goes
		for sc in rule_slot_ctrls:
			if sc is Token and is_instance_valid(sc):
				var rr := Rect2(sc.position + rules_slots.position, sc.size).grow(1.0)
				Art.rbox(c, rr, Color(0, 0, 0, 0), Color(P.DANGER, 0.5 + 0.5 * sin(t * 7.0)), 3, 1)


func _rules_slot_at(at: Vector2) -> Control:
	for sc in rule_slot_ctrls:
		if is_instance_valid(sc) and Rect2(sc.position + rules_slots.position, sc.size).grow(2.0).has_point(at):
			return sc
	return null


func _rules_can_drop(_at: Vector2, data) -> bool:
	return data is Dictionary and data.has("stock") and int(data.stock) == drag_stock and not _drag_rule_item().is_empty()


## A Pit Boss rule dropped in the slots: an empty slot buys it; with the slots full, the rule it
## lands on is the one swapped out (for its sell value, as the chooser does).
func _rules_drop(at: Vector2, data) -> void:
	var run = main.run
	var i: int = int(data.stock)
	var sc: Control = _rules_slot_at(at)
	var target: String = str(sc.get_meta("rule")) if sc != null else ""
	var item: Dictionary = run.shop.stock[i]
	_on_stock_dropped(i, "")
	if target != "" and run.shop.get("pending_rule", "") == item.id:
		var back: int = run.rule_sell_value(target)
		if run.swap_rule(target):
			var at_g: Vector2 = main.fx.local(rules_box.get_global_transform() * at)
			main.fx.burst(at_g, 20, [P.GOLD, P.CREAM, P.CYAN], 110.0)
			main.fx.pop_text(at_g - Vector2(0, 16), "SWAPPED! +$%d" % back, P.GOLD)
			refresh()


func _draw_buy_zone(z: Control) -> void:
	var r := Rect2(Vector2.ZERO, z.size)
	var glow := 0.55 + 0.45 * sin(t * 7.0)
	z.draw_rect(r, P.PANEL)   # opaque: the rack's own words mustn't show through
	z.draw_rect(r, Color(P.GOLD, 0.10 + 0.08 * glow))
	for i in range(0, int(r.size.x), 8):   # marching dashes along the edges
		var o := (i + int(t * 24.0)) % int(r.size.x)
		z.draw_rect(Rect2(o, 0, 4, 2), Color(P.GOLD, glow))
		z.draw_rect(Rect2(r.size.x - o - 4, r.size.y - 2, 4, 2), Color(P.GOLD, glow))
	for i in range(0, int(r.size.y), 8):
		var o := (i + int(t * 24.0)) % int(r.size.y)
		z.draw_rect(Rect2(r.size.x - 2, o, 2, 4), Color(P.GOLD, glow))
		z.draw_rect(Rect2(0, r.size.y - o - 4, 2, 4), Color(P.GOLD, glow))
	var price := ""
	var take := -1   # a Take price: drawn with the Take mark
	if drag_stock >= 0 and drag_stock < main.run.shop.stock.size():
		var it: Dictionary = main.run.shop.stock[drag_stock]
		price = main.run.price_text(it)
		if it.get("currency", "cash") == "take":
			take = main.run.price_of(it)
	var col := P.GOLD.lerp(P.CREAM, glow * 0.5)
	# "DROP HERE TO BUY" over the price, fitted to the zone's width and height.
	var font := P.title_font()
	var head := "DROP HERE TO BUY"
	var price_s: String = str(take) if take >= 0 else price
	var w: float = r.size.x - 12.0
	var sz: int = Art.fit_size(font, [head, price_s + "  "], P.label_size(), w)
	var rows: int = 2 if price_s != "" else 1
	while sz > 8 and font.get_height(sz) * 1.05 * rows > r.size.y - 4.0:
		sz -= 2
	var lh: float = font.get_height(sz) * 1.05
	var top: float = r.size.y / 2.0 - lh * rows / 2.0
	var base: float = top + font.get_ascent(sz) * 0.9
	Art.text8(z, font, Vector2(r.size.x / 2.0, base), head, sz, col, true)
	if take >= 0:
		Art.take_amount(z, font, Vector2(r.size.x / 2.0, base + lh), price_s, sz, P.VIOLET.lerp(P.CREAM, glow * 0.3), true)
	elif price_s != "":
		Art.text8(z, font, Vector2(r.size.x / 2.0, base + lh), price_s, sz, col, true)


func _input(e: InputEvent) -> void:
	if (bag_pick < 0 and sell_for < 0) or not is_visible_in_tree():
		return
	if e.is_action_pressed("ui_cancel"):
		_cancel_bag_pick()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and not bag_box.get_global_rect().has_point(e.global_position):
		_cancel_bag_pick()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and drag_stock >= 0:
		_end_stock_drag()
	if what == NOTIFICATION_DRAG_END and drag_bag >= 0:
		_end_bag_drag()


func _end_stock_drag() -> void:
	drag_stock = -1
	for z in buy_zones:
		z.visible = false
	if rules_box != null:
		rules_box.queue_redraw()
	if bag_box != null:
		_bag_grow(false)
		bag_box.queue_redraw()
	if main.run.phase == RunState.Phase.SHOP:
		_mark_felt()


## Light the felt for whatever you're holding: a felt upgrade to lay, or a rack chip.
func _mark_felt() -> void:
	var run = main.run
	if mode == "place" and selected_item >= 0 and selected_item < run.inventory.size():
		Placing.mark(felt_view, run, selected_item)   # a held rack chip shows where it goes, even with an upgrade waiting
	elif run.shop.get("pending_upgrade", "") != "":
		# Gold: lay it (or replace what's there, refunded). Green: the same upgrade, levelling up.
		var up: String = run.shop.pending_upgrade
		var keys: Array = run.upgrade_targets()
		Placing.mark_keys(felt_view, keys.filter(func(k): return run.upgrade_action(up, k) != "level"))
		for k in keys:
			if run.upgrade_action(up, k) == "level":
				felt_view.twins[k] = true
	else:
		Placing.mark(felt_view, run, selected_item if mode == "place" else -1)


func _start_stock_drag(i: int) -> void:
	var run = main.run
	drag_stock = i
	bag_pick = -1
	picked = -1
	main.hide_card()
	var item: Dictionary = run.shop.stock[i]
	if item.get("currency", "cash") == "ball":   # the back room: drop it on the ball you'll give up
		Placing.clear(felt_view)
		status_lbl.text = "Drop it on the ball you'll give up for good: every table throws one fewer."
		_bag_grow(true)
		return
	match item.type:
		"chip":
			Placing.mark_kind(felt_view, run, item.id, item.get("flaw", ""))
			status_lbl.text = "Drop %s on a lit spot to buy and place it, or on your rack. %s" % [Content.CHIPS[item.id].name, Content.place_hint(item.id)]
		"upgrade":
			Placing.mark_keys(felt_view, run._targets_for(item.id))
			status_lbl.text = "Drop %s on a lit spot to buy and lay it. %s" % [Content.UPGRADES[item.id].name, Content.place_hint(item.id)]
		"ball", "engraving":
			Placing.clear(felt_view)
			status_lbl.text = "Drop it on the ball in your BAG it should %s." % ("replace" if item.type == "ball" else "go on")
			_bag_grow(true)
			return   # balls go in the bag, not the rack
		"rule":
			Placing.clear(felt_view)
			status_lbl.text = "Drop it in one of your HOUSE RULE slots (or your RACK) to buy it." if run.felt.house_rules.size() < run.relic_slots() or item.get("level_up", false) \
				else "Your rule slots are full: drop it on the rule it replaces (that one sells for its value)."
		_:
			Placing.clear(felt_view)
			status_lbl.text = "Drop it in your RACK to buy it."
	for z in buy_zones:
		z.visible = true
		z.queue_redraw()
	if item.type == "rule":   # the slots take the place of the drop zone beside the felt, lit
		buy_zones[1].visible = false
		rules_box.move_to_front()
		rules_box.queue_redraw()


## Drag to buy: an item from the counter dropped on the felt (`key`) or a buy zone ("").
func _on_stock_dropped(i: int, key: String) -> void:
	var run = main.run
	if run.phase != RunState.Phase.SHOP or i < 0 or i >= run.shop.stock.size():
		return
	var item: Dictionary = run.shop.stock[i]
	if item.type in ["ball", "engraving"]:   # balls only go onto a ball in the bag
		_end_stock_drag()
		status_lbl.text = "Drop it on the ball in your BAG it should %s." % ("replace" if item.type == "ball" else "go on")
		return
	var block: String = run.buy_block(i)
	var tp := _token_pos(i)
	var owned_twin: bool = item.type == "chip" and run.felt.perm_chips().any(func(c): return c.kind == item.id and c.flaw == item.get("flaw", ""))
	var got: String = run.buy_onto(i, key)
	_end_stock_drag()
	if got == "":
		Sfx.play("click")
		refresh()
		if block != "":
			status_lbl.text = block
		elif item.type == "upgrade":
			status_lbl.text = "%s can't go there. %s" % [Content.UPGRADES[item.id].name, Content.place_hint(item.id)]
		return
	picked = -1
	main.profile.note_used(item.id)
	main.tutorial_did("buy")
	Sfx.play("buy")
	if got == "placed" and key != "":
		var at: Vector2 = main.fx.local(felt_view.key_global(key))
		felt_view.drop(key)
		main.fx.burst(at, 24, [P.GOLD, P.CREAM, P.chip_color(item.id)], 120.0)
		main.fx.pop_text(at - Vector2(0, 12), "SOLD!", P.GOLD)
		Sfx.play("chip_place")
		main.buzz("place")
		selected_item = 0 if not run.inventory.is_empty() else -1
	else:
		main.fx.burst(tp, 22, [P.GOLD, P.CREAM, P.chip_color(item.id)], 130.0)
		main.fx.pop_text(tp - Vector2(0, 20), "SOLD!", P.GOLD)
		if item.type == "chip":
			selected_item = run.inventory.size() - 1
			mode = "place"
			if owned_twin:
				if not main.lesson("levels"):
					main.tip("level")
		elif item.type == "rule":
			main.fx.banner(Content.HOUSE_RULES[item.id].name.to_upper(), P.GOLD, 1.0, 120, 8)
	refresh()
	if got == "rack" and key != "":
		status_lbl.text = "%s can't go there, so it's in your rack. %s" % [Content.CHIPS[item.id].name, Content.place_hint(item.id)]


## Cage juice: each thing bought on this visit rings up a little higher (x2, x3 SPREE), lands a
## SOLD stamp on its window, and now and then the vendor has a word. Only for feel.
var _spree_visit := ""
var _spree_sold := {}      ## stock index -> true, for what was already sold when last looked
var spree := 0             ## things bought on this visit
var _bark_at := -99.0      ## when a vendor last spoke (seconds of Cage time)


func _check_spree(run) -> void:
	var visit := "%d-%d-%d" % [run.night, run.table_idx, int(run.shop.get("reroll", 0))]
	var fresh := visit != _spree_visit
	if fresh:   # a new visit or a reroll: start counting from what's sold now
		if visit.get_slice("-", 0) + visit.get_slice("-", 1) != _spree_visit.get_slice("-", 0) + _spree_visit.get_slice("-", 1):
			spree = 0
		_spree_visit = visit
		_spree_sold = {}
	var stock: Array = run.shop.get("stock", [])
	for i in range(stock.size()):
		if stock[i].get("sold", false) and not _spree_sold.has(i):
			_spree_sold[i] = true
			if not fresh:
				play.sold(i)
				_rang_up(stock[i])


func _rang_up(item: Dictionary) -> void:
	spree += 1
	var v: String = item.get("vendor", "")
	var at := Vector2(P.W / 2.0, 80.0)
	for win in windows:
		if win.vendor == v and is_instance_valid(counter):
			at = main.fx.local(counter.get_global_transform() * win.rect.get_center())
	_glad[v] = t + 1.4
	play.act(v, "cheer" if spree >= 3 else "nod")
	if main.fast_ui:
		return
	Sfx.play("cash", 1.0 + 0.09 * mini(spree - 1, 8))   # the till rings higher with every buy
	main.fx.pop_text(at + Vector2(0, -6), "SOLD!", P.GOLD, 0.7)
	if spree >= 2:
		main.fx.pop_text(at + Vector2(0, 8), "x%d SPREE" % spree, P.GOOD if spree < 4 else P.VIOLET, 1.0)
		if spree >= 3 and main.profile.settings.get("big_fx", true):
			main.fx.burst(at, 6 + 3 * mini(spree, 6), [P.K_GOLD, P.K_CREAM])
	if Content.VENDOR_BARKS.has(v) and t - _bark_at > 6.0 and (spree == 1 or randf() < 0.45):
		_bark_at = t
		var lines: Array = Content.VENDOR_BARKS[v]
		main.quip(Content.VENDORS[v].name, lines[randi() % lines.size()], 0.15)


func _process(delta: float) -> void:
	if visible:
		t += delta
		status_lbl.visible = portrait or main.fx.quips.is_empty()   # a bubble takes the hint line's place
		if P.ambient():   # the lamps and the next table's ring pulse slowly
			cage_view.queue_redraw()
			night_track.queue_redraw()
		if drag_stock >= 0:
			rack_box.queue_redraw()   # the boxes pulse while you drag
			bag_box.queue_redraw()
			rules_box.queue_redraw()
			for sc in rule_slot_ctrls:
				if is_instance_valid(sc) and not sc is Token:
					sc.queue_redraw()
		elif P.ambient() and main.run.balls.any(func(b): return str(b.get("eng", "")) != ""):
			bag_box.queue_redraw()   # enchanted balls move
		# The hovered square's chips: how often they pay, worked out a few pockets a frame.
		if not _jobs.is_empty():
			if felt_view.hover_key != _jobs_key:
				_jobs = []
			elif Preview.step_jobs(_jobs, Preview.frame_budget()):
				_jobs = []
				_on_felt_hover(_jobs_key)


## The header plaque's width: roomy on a wide screen, snug round "THE CAGE" on a phone, where the
## cash, Spare Take and three buttons share the row.
func _plaque_w() -> float:
	if not portrait:
		return 150.0
	return P.title_font().get_string_size("THE CAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 16.0


## Where the cash figure starts, just past the plaque.
func _cash_x() -> float:
	return P.MARGIN + _plaque_w() + 10.0


func _draw_cage() -> void:
	var c := cage_view
	var run = main.run
	for win in windows:
		_draw_window(c, win.rect, win.vendor)
	if not portrait and not windows.is_empty() and main.fx.quips.is_empty():   # on duty, minding the counter
		Guides.draw(c, "Uncle Wei", main.fx.corner_foot(), 1.15, "smile", Time.get_ticks_msec() / 1000.0)
	var font := P.title_font()
	# The top bar: plaque, cash, Spare Take and the night track all centred on one line.
	var dy: float = _dy()
	var mid: float = P.header_mid(dy)
	var pw: float = _plaque_w()
	Art.plaque(c, Rect2(P.MARGIN, mid - 10.0 - dy / 2.0, pw, 20 + dy))
	Art.text(c, font, Vector2(P.MARGIN + pw / 2.0, Art.baseline_for(font, P.label_size(), mid)), "THE CAGE", 8, P.CREAM, true)
	var cash_s: String = "$%d" % int(round(play.cash_shown if play.cash_shown >= 0.0 else float(run.cash)))   # (it counts down as you spend)
	var cx: float = _cash_x()
	Art.text(c, font, Vector2(cx, Art.baseline_for(font, 16, mid)), cash_s, 16, P.GOLD)
	if run.overflow > 0 or "dealer" in run.shop.get("vendors", []):
		# Spare Take reads like money: its own mark (the violet jar) and a number beside the cash,
		# big when it fits before the night track, smaller when it doesn't, and SPARE if there's room.
		var sx: float = cx + font.get_string_size(cash_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 6.0
		var room: float = (night_track.position.x - 10.0 if not portrait else undo_btn.position.x - 6.0) - sx
		var tsz: int = P.label_size()   # (the smallest: Art.take_amount draws small text at the label size)
		var ts: String = P.num_short(run.overflow)
		for sz in [16, P.label_size()]:   # the biggest size, full or short, that fits before the track
			var hit := false
			for cand in [P.num(run.overflow), P.num_short(run.overflow)]:
				if font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + Art.take_mark_w(font, sz) <= room:
					tsz = sz
					ts = cand
					hit = true
					break
			if hit:
				break
		if font.get_string_size(ts, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x + Art.take_mark_w(font, tsz) > room:
			return   # no room at all (a long cash figure on a phone): the jar's tooltip and NEXT carry it
		var tw: float = Art.take_amount(c, font, Vector2(sx, Art.baseline_for(font, tsz, mid)), ts, tsz, P.VIOLET)
		var lw: float = P.font().get_string_size("SPARE", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
		if tw + 4.0 + lw <= room:
			Art.text(c, P.font(), Vector2(sx + tw + 4.0, Art.baseline_for(P.font(), P.label_size(), mid)), "SPARE", 8, P.DIM)


## One vendor's window: the house card in the vendor's colour, a lamp glow at the top, the name
## and how they take payment, and a clean felt counter for the stock.
func _draw_window(c: Control, w: Rect2, vendor: String) -> void:
	var accent: Color = {"cash": P.GOLD, "stack": P.RED.lightened(0.2), "loan": P.CYAN, "take": P.VIOLET}.get(Content.VENDORS[vendor].currency, P.GOLD)
	if vendor == "ballmaker":
		accent = P.CYAN.lightened(0.2)
	elif vendor == "tailor":   # felt work: felt green
		accent = Color("#5fbf7a")
	Art.card(c, w, accent)
	var wdy: float = _dy()
	var al := _alcove(w)
	_draw_vendor(c, al, vendor, accent)
	var hx: float = (al.end.x + w.end.x - 4.0) / 2.0   # the name over the counter, beside whoever's behind it
	Art.text(c, P.title_font(), Vector2(hx, w.position.y + 14 + wdy * 0.5), Content.VENDORS[vendor].name.to_upper(), 8, accent, true)
	var pays: String = {"cash": "CASH", "loan": "PAY LATER", "take": "PAY IN SPARE TAKE"}.get(Content.VENDORS[vendor].currency, "")
	if P.font().get_string_size(pays, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x > w.end.x - al.end.x - 8.0:
		pays = "TAKE" if portrait else "SPARE TAKE"
	Art.text(c, P.font(), Vector2(hx, w.position.y + 25 + wdy), pays, 8, Color(accent, 0.65), true)
	# The counter: an oxblood baize inset the stock sits on (warm, like the rest of the room).
	var counter_r := _counter_rect(w)
	Art.rbox(c, counter_r, P.PANEL_HI, Color(accent, 0.3), 4)
	c.draw_rect(Rect2(counter_r.position.x + 4, counter_r.position.y + 1, counter_r.size.x - 8, 1), Color(1, 1, 1, 0.06))
	if drag_stock >= 0 and drag_stock < main.run.shop.stock.size() and main.run.shop.stock[drag_stock].vendor == vendor:
		_draw_pull(c, w, accent)


## A vendor window's counter: the inset the stock sits on (drawing and token placement share it).
func _counter_rect(w: Rect2) -> Rect2:
	var top: float = 31.0 + _dy()
	var al := _alcove(w)
	var x: float = al.end.x + 4.0 if al.size.y > top else w.position.x + 5.0
	return Rect2(x, w.position.y + top, w.end.x - 5.0 - x, w.size.y - top - 5.0)


const ALCOVE_W := 56.0   ## a vendor standing full height beside their counter
var _roomy := {}         ## vendor window x -> its stock leaves the alcove room


## Where the vendor stands: tall beside the counter when their stock leaves room, else a head
## and shoulders looking over it from the window's top corner.
func _alcove(w: Rect2) -> Rect2:
	if _roomy.get(int(w.position.x), false):
		return Rect2(w.position + Vector2(5, 5), Vector2(ALCOVE_W, w.size.y - 10.0))
	return Rect2(w.position + Vector2(5, 4), Vector2(30, 27.0 + _dy()))


var _glad := {}   ## vendor -> until when (Cage time) they're pleased with a sale


## The vendor behind the counter: their own little lit room, blinking and breathing, with a word
## and a grin when you buy.
func _draw_vendor(c: Control, al: Rect2, vendor: String, accent: Color) -> void:
	var who: String = Content.VENDORS[vendor].name
	var tall: bool = al.size.y > 50.0
	var glad: bool = float(_glad.get(vendor, -1.0)) > t
	Art.rbox(c, al, Color("#120b0d"), Color(accent, 0.45), 4)
	var inn := al.grow(-1)
	for i in 5:   # lamplight from overhead
		c.draw_circle(Vector2(al.get_center().x, inn.position.y + inn.size.y * 0.36), inn.size.x * (0.5 - i * 0.08), Color(accent.lerp(Color("#ffd9a0"), 0.6), 0.07), true, -1.0, false)
	if tall:   # shelves behind, their wares in shadow
		for s in 3:
			var sy: float = inn.position.y + 22.0 + s * 20.0
			c.draw_rect(Rect2(inn.position.x + 2, sy, inn.size.x - 4, 2), Color(P.K_WOOD, 0.8))
			for i in 8:
				var bh: float = 5.0 + float((i * 5 + s * 3) % 7)
				c.draw_rect(Rect2(inn.position.x + 4 + i * 6, sy - bh, 4, bh), Color(accent.darkened(0.45 + 0.1 * ((i + s) % 3)), 0.9))
	var now: float = Time.get_ticks_msec() / 1000.0
	var tex: Texture2D = Guides.texture(who, "smile", Portraits.blinking(who, now), glad and fmod(t * 7.0, 1.0) < 0.5)
	var rw: float = 36.0 if tall else 26.0
	var px: float = inn.size.x / rw   # one of the figure's pixels, on screen
	var src := Rect2((Guides.W - rw) / 2.0, 1.0 if tall else 4.0, rw, inn.size.y / px)
	# Head and body move apart, as everywhere (Guides.draw), but cropped to the alcove: so each
	# part's window stays put and the picture slides behind it.
	var win_r := al
	for w2 in windows:
		if w2.vendor == vendor:
			win_r = w2.rect
	var ps: Dictionary = play.vendor_pose(vendor, win_r, Vector2(al.get_center().x, inn.position.y + 20.0 * px))
	var neck: float = clampf(Guides.NECK - 2.0 - src.position.y, 0.0, src.size.y)
	var body := Rect2(src.position + Vector2(0, neck) - ps.body, Vector2(rw, src.size.y - neck))
	c.draw_texture_rect_region(tex, Rect2(inn.position.x, inn.position.y + neck * px, inn.size.x, inn.size.y - neck * px), body)
	var head := Rect2(src.position - ps.head - ps.body, Vector2(rw, neck))
	var top: float = maxf(0.0, -head.position.y)   # (don't read above the picture)
	c.draw_texture_rect_region(tex, Rect2(inn.position.x, inn.position.y + top * px, inn.size.x, (neck - top) * px), Rect2(head.position + Vector2(0, top), Vector2(rw, neck - top)))
	if tall:   # the ledge they lean on
		c.draw_rect(Rect2(inn.position.x, inn.end.y - 7, inn.size.x, 7), P.K_WOOD.darkened(0.2))
		c.draw_rect(Rect2(inn.position.x, inn.end.y - 7, inn.size.x, 1), P.K_GOLD.darkened(0.15))


## The window an item is being dragged out of builds with it: the border brightens and thickens,
## its pulse quickens and sparks race round it faster the nearer the item gets to the edge; the
## moment it's out the border flashes and a ring breaks outwards.
func _draw_pull(c: Control, w: Rect2, accent: Color) -> void:
	var L: float = DragGhost.lift
	var out: bool = DragGhost.outside
	var pulse: float = 0.5 + 0.5 * sin(t * (4.0 + 16.0 * L))
	var col: Color = accent.lerp(Color.WHITE, 0.15 + 0.45 * L)
	if out:
		col = P.GOOD.lerp(P.GOLD, 0.35)
	var a: float = 1.0 if out else 0.25 + 0.75 * L * (0.6 + 0.4 * pulse)
	Art.rbox(c, w.grow(1.0 + 2.0 * L), Color(0, 0, 0, 0), Color(col, a), 6, 1 + int(round(2.0 * L)))
	# Sparks chasing round the border: more of them, and faster, as it nears the edge.
	var per: float = 2.0 * (w.size.x + w.size.y)
	var n: int = 3 + int(13.0 * L)
	for k in range(n):
		var d: float = fmod(k * per / n + t * (30.0 + 220.0 * L), per)
		var p: Vector2 = _perimeter(w.grow(1.0 + 2.0 * L), d)
		var ss: float = 1.0 + 2.0 * L
		c.draw_rect(Rect2(p - Vector2(ss, ss) / 2.0, Vector2(ss, ss)), Color(P.CREAM, 0.5 + 0.5 * L))
	if out and DragGhost.out_t < 0.5:   # the break-out flash: a ring that grows and fades
		var f: float = DragGhost.out_t / 0.5
		Art.rbox(c, w.grow(3.0 + 14.0 * f), Color(0, 0, 0, 0), Color(col, 1.0 - f), 8, 2)
		c.draw_rect(w, Color(1, 1, 1, 0.18 * (1.0 - f)))


## A point `d` pixels round the border of `r`, clockwise from the top left.
static func _perimeter(r: Rect2, d: float) -> Vector2:
	if d < r.size.x:
		return r.position + Vector2(d, 0)
	d -= r.size.x
	if d < r.size.y:
		return r.position + Vector2(r.size.x, d)
	d -= r.size.y
	if d < r.size.x:
		return r.end - Vector2(d, 0)
	return r.position + Vector2(0, r.size.y - (d - r.size.x))


## The bag in a line: "Gold Ball, Ivory x5".
func _bag_text(run) -> String:
	var counts := {}
	var order := []
	for b in run.balls:
		var n: String = Balls.ball_name(b)
		if not counts.has(n):
			order.append(n)
		counts[n] = counts.get(n, 0) + 1
	return ", ".join(order.map(func(n): return n + (" x%d" % counts[n] if counts[n] > 1 else "")))


func _hint() -> String:
	var pb: Dictionary = main.run.pending_ball()
	if not pb.is_empty():
		return "Pick the ball it replaces, or JOIN to add it." if pb.type == "ball" else "Pick the ball to engrave."
	if main.run.shop.get("pending_upgrade", "") != "":
		return "Click a glowing spot to lay your %s. On another upgrade it replaces it ($ back); on the same one (green) it levels up." % Content.UPGRADES[main.run.shop.pending_upgrade].name
	if mode == "place" and selected_item >= 0 and selected_item < main.run.inventory.size():
		var kind: String = main.run.inventory[selected_item].kind
		return "Holding %s. %s Click a lit spot; right-click puts it down." % [Content.CHIPS[kind].name, Content.place_hint(kind)]
	match mode:
		"move":
			return "Click one of your chips on the felt to pick it up ($%d; free for chips placed since the last spin), then place it again." % Content.RELOCATE_PRICE
		"sell":
			return "Click one of your chips on the felt to sell it: half its price, +$1 per level above 1 (up to +$6). Tap HOUSE RULES to sell a rule."
		"refine":
			if not "cashier" in main.run.shop.get("vendors", []):
				return "The Cashier handles refines, and the Cashier isn't on."
			return "Click a number chip at level %d+: give it a second act ($%d)." % [Content.REFINE_LEVEL, Content.REFINE_PRICE]
		"trade":
			if not "cashier" in main.run.shop.get("vendors", []):
				return "The Cashier handles trade-ins, and the Cashier isn't on."
			return "Click one of your chips: the Cashier swaps it for a related chip ($%d), same square, same level." % Content.CONVERT_PRICE
	if main.tutorial_on() and main.tutorial.is_action():
		return ""   # (the card says it)
	if main.run.inventory.is_empty():
		return "Drag an item into your RACK to buy it, or onto a lit spot on the felt. Balls go on a ball in your BAG."
	return "Click a chip in your rack, then a lit spot on the felt (or drag it there). Right-click puts it down."


## What the description panel says when nothing is hovered: who's on duty and how they deal.
func _idle_desc(run) -> void:
	var lines := []
	for v in run.shop.vendors:
		lines.append("%s (%s): %s" % [Content.VENDORS[v].name.to_upper(), Content.VENDORS[v].get("job", ""), Content.VENDORS[v].blurb])
	_describe("", "\n".join(lines))


func _describe(title: String, body: String) -> void:
	desc_title.text = title
	desc_body.text = body


func _set_mode(m: String) -> void:
	mode = m
	selected_item = -1
	Sfx.play("click")
	refresh()


func _next() -> void:
	if _leaving:
		return
	_next_try()
	if not _leaving:
		nb.refuse()   # a refused press shakes its head; the status line says why


## Off to the next table: the button punches, sparks and coins burst out, a bell rings, and a
## short beat later the table loads (no beat when the UI runs fast).
func _leave_pop() -> void:
	_leaving = true
	play.close()
	nb.disabled = true
	nb.punch()
	main.fx.hero_pop(nb.get_global_rect())
	main.shake(2.0, 0.15)
	main.buzz("big")
	Sfx.play("bell")
	Sfx.play("whoosh")
	var go := func():
		_leaving = false
		nb.disabled = false
		main.route()
	if main.fast_ui or main.speed() >= 2:
		go.call()
	else:
		get_tree().create_timer(0.4).timeout.connect(go)


func _next_try() -> void:
	if main.tutorial_on() and not main.tutorial.allows("leave"):
		main.tutorial_refuse()
		Sfx.play("click")
		return
	if main.run.has_unplaced_chips():
		status_lbl.text = "Place the chips in your rack before you leave."
		Sfx.play("click")
		if selected_item < 0:
			selected_item = 0
			refresh()
			status_lbl.text = "Place the chips in your rack before you leave."
	elif not main.run.shop.get("routes", []).is_empty():
		status_lbl.text = "Pick your table first."
		Sfx.play("click")
	elif _warn_idle_cash():
		Sfx.play("click")
	elif main.run.leave_shop():
		main.tutorial_did("leave")
		_leave_pop()
		return
	elif main.run.shop.get("pending_upgrade", "") != "":
		status_lbl.text = "Lay your %s first: click a glowing spot on the felt." % Content.UPGRADES[main.run.shop.pending_upgrade].name
		Sfx.play("click")
	elif not main.run.pending_ball().is_empty():
		status_lbl.text = "Put your new ball in the bag first."
		Sfx.play("click")
	elif main.run.shop.get("pending_rule", "") != "":
		status_lbl.text = "Pick a House Rule to swap out first."
		Sfx.play("click")


## Leaving with cash above the comps cap and something on the counter you could buy: say so once
## a visit (true = warned, so this press doesn't leave). Off in the tutorial.
func _warn_idle_cash() -> bool:
	var run = main.run
	var visit := "%d-%d" % [run.night, run.table_idx]
	if _cash_warned == visit or main.tutorial_on() or not main.profile.settings.get("cash_warn", true):
		return false
	var idle: int = run.idle_cash()
	if idle <= 0 or run.shop.get("pending_upgrade", "") != "" or not run.pending_ball().is_empty():
		return false
	var buyable := false
	for it in run.shop.stock:
		if not it.get("sold", false) and it.get("currency", "cash") == "cash" and run.can_afford(it):
			buyable = true
			break
	if not buyable:
		return false
	_cash_warned = visit
	status_lbl.text = "You'd leave with $%d that earns nothing (comps stop at $%d). Spend it, or press NEXT TABLE again to go." % [run.cash, run.cash - idle]
	return true


## Cage undo: every refresh compares the run with the last one seen. A change is a step you can
## take back, unless the dice moved (a reroll, an event, anything random): then the history
## is wiped, so undo can't peek at luck. A new visit starts a new history.
func _track_undo(run) -> void:
	var visit := "%d-%d-%d" % [run.run_seed, run.night, run.table_idx]
	var now: Dictionary = run.to_dict()
	now.message = ""
	if visit != _undo_visit or _undo_last.is_empty():
		_undo_visit = visit
		_undo.clear()
	elif now.rng != _undo_last.rng:
		_undo.clear()
	elif now != _undo_last:
		_undo.append(_undo_last)
		if _undo.size() > UNDO_MAX:
			_undo.pop_front()
	_undo_last = now
	if undo_btn != null:
		undo_btn.disabled = _undo.is_empty() or main.tutorial_on()


func can_undo() -> bool:
	return not _undo.is_empty() and not main.tutorial_on() and main.run.phase == RunState.Phase.SHOP


## Step the run back to before the last change in this visit.
func undo() -> void:
	if not can_undo() or _leaving:
		Sfx.play("click")
		return
	var back: Dictionary = _undo.pop_back()
	var keep_msg = main.run.message
	if not main.run.from_dict(back):
		_undo.clear()
		return
	main.run.message = keep_msg
	_undo_last = back
	picked = -1
	selected_item = -1
	drag_stock = -1
	Sfx.play("undo")
	refresh()
	status_lbl.text = "Taken back."
	main.save_run()


func _unhandled_key_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or main.run == null or main.run.phase != RunState.Phase.SHOP:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_Z and (e.ctrl_pressed or e.meta_pressed):
		undo()
		get_viewport().set_input_as_handled()


func refresh() -> void:
	var run = main.run
	if run.phase != RunState.Phase.SHOP:
		return
	_check_spree(run)
	_track_undo(run)
	# Forget the picked item if the counter changed under it (bought, rerolled, a new visit).
	if picked >= 0 and (picked >= run.shop.stock.size() or run.shop.stock[picked].sold or not is_same(run.shop.stock[picked], picked_ref)):
		picked = -1
	picked_ref = run.shop.stock[picked] if picked >= 0 else null
	felt_view.marks = main.profile.settings.cb_marks
	var bid: String = run.wheel_id
	if felt_view.run != run or board_id != bid:
		felt_view.run = run
		felt_view.layout()
		board_id = bid
		relayout(portrait)   # the felt's size moves what sits around it
		return
	_build_windows(run)
	if desc_title.text == "":
		_idle_desc(run)
	for ch in service_box.get_children():
		ch.queue_free()
	var rr = Token.new("reroll", _svc_size())
	reroll_tok = rr
	var free: int = run.shop.get("free_rerolls", 0)
	rr.price = "FREE" if free > 0 else "$%d" % run.shop.reroll
	rr.badge = "x%d" % free if free > 1 else ""
	rr.dim = run.cash < run.shop.reroll and free == 0
	rr.hover_target = func(_s): _describe("Reroll  " + ("FREE (%d left)" % free if free > 0 else "$%d" % run.shop.reroll), "New stock on the counter. Gets $1 pricier each time. Right-click (or long-press) an item first to hold it through the reroll.")
	rr.pressed.connect(func():
		play.remember()
		_spree_sold = {}   # (a free one doesn't change the price, so say so: this is new stock)
		if not run.reroll():
			play.forget()
			refresh()
		else:
			if main.tutorial_on() and main.tutorial.want() == "reroll":
				run.guide_stock("perm")   # a second Keeper, for the lesson on SETS
				main.tutorial_did("reroll")
			for v in run.shop.vendors:
				play.act(v, "nod")
			for it in run.shop.stock:
				main.profile.note_seen(it.id)
			Sfx.play("buy")
			main.fx.burst(Vector2(152, 110), 14, [P.GOLD, P.CREAM]))
	service_box.add_child(rr)
	# A bigger hand: one more inside or outside chip in every spin's hand, for the rest of the run.
	for kind in ["inside", "outside"]:
		var k: String = kind
		var hb = Token.new("", _svc_size())
		hb.art = func(ci: CanvasItem, c: Vector2):
			# The word sits just above the price strip; the chip fills the room above it.
			var sz: Vector2 = (ci as Control).size
			var ls: float = float(P.label_size())
			var yb: float = sz.y - 5.0 - ls   # just above the price tag, at any text size
			var cr: float = minf(10.0 * sz.x / 40.0, (yb - ls - 4.0) / 2.0)
			var cc := Vector2(c.x, floor((3.0 + yb - ls - 1.0) / 2.0))
			Art.bet_chip(ci, cc, cr, P.HAND_COL[k], 1, 0.72)   # the same chip as in the tray and on the felt
			Art.chip_label(ci, P.font(), cc, "+1", 2.0 * Art.bet_inlay(cr, 0.72), P.HAND_COL[k].darkened(0.45))
			# "IN 4>5": what you play with now, and after buying one.
			var have: int = int(run.hand_size.get(k, 0))
			var word: String = ("IN" if k == "inside" else "OUT") + (" %d" % have if have >= Content.HAND_MAX else " %d>%d" % [have, have + 1])
			Art.text8(ci, P.font(), Vector2(c.x, yb), word, Art.fit_size(P.font(), [word], P.label_size(), sz.x - 4.0), P.CREAM, true)
		var maxed: bool = int(run.hand_size.get(k, 0)) >= Content.HAND_MAX
		hb.price = "MAX" if maxed else "$%d" % run.hand_price(k)
		hb.dim = not run.can_buy_hand(k)
		hb.hover_target = func(_s):
			var have: int = int(run.hand_size.get(k, 0))
			_describe("+1 %s CHIP  %s" % [k.to_upper(), "(maxed)" if maxed else "$%d" % run.hand_price(k)],
				("You already play the most %s chips: %d every spin." % [k, have]) if have >= Content.HAND_MAX else
				("Adds 1 to the %s chips you play every spin, for the rest of the run: %d now, %d after this (up to %d). " % [k, have, have + 1, Content.HAND_MAX]
				+ "It's not a chip for your rack: it's one more chip in every hand.")
				+ " " + ("Inside chips go on numbers, splits, streets, corners and lines." if k == "inside" else "Outside chips go on columns, dozens and the even-money boxes."))
		hb.pressed.connect(func():
			if run.buy_hand(k):
				Sfx.play("buy")
				var at: Vector2 = main.fx.local(hb.get_global_transform() * (hb.size / 2.0))
				main.fx.burst(at, 14, [P.GOLD, P.CREAM])
				main.fx.pop_text(at - Vector2(0, hb.size.y * 0.6), "%d %s CHIPS EVERY SPIN" % [int(run.hand_size[k]), k.to_upper()], P.HAND_COL[k].lightened(0.3), 1.8))
		service_box.add_child(hb)
		if k == "inside":
			hand_tok = hb
	var rules := shop_rules
	rules.text = ""   # the rules themselves sit in their slots above; this is the rest of the run in words
	if run.aim != "":   # the build checklist at a glance (tap: the BUILD tab)
		rules.text = "BUILD %s %s" % [Builds.name_of(run.aim).to_upper(), Coach.progress(run)]
	if run.balls.any(func(b): return not Balls.is_plain(b)):
		rules.text += "\nBAG: " + _bag_text(run)
	if not run.vouchers.is_empty() or not run.favours.is_empty():
		var vn := []
		for v in run.vouchers:
			vn.append(Content.VOUCHERS[v].name)
		for f in run.favours:
			vn.append(Content.FAVOURS[f].name + " (next)")
		rules.text += "\nPERKS: " + ", ".join(vn)
	if not run.tricks.is_empty():
		rules.text += "\nTRICKS %d/%d: %s" % [run.tricks.size(), Content.TRICK_SLOTS, ", ".join(run.tricks.map(func(k): return Content.TRICKS[k].name))]
	rules.text = rules.text.strip_edges()
	_fill_rules_box(run)
	# One line in the top bar; the hand, the table's rules and the rest are in its tooltip.
	# The payment is the part you need, so the words give way to it, never the number.
	var pay: float = run.night_plan()[run.table_idx].target
	for cand in ["NEXT: N%d %s - pay %s" % [run.night + 1, run.table_name(), P.num(pay)], "N%d %s - pay %s" % [run.night + 1, run.table_name(), P.num(pay)],
			"NEXT: pay %s" % P.num(pay), "NEXT: pay %s" % P.num_short(pay)]:
		next_lbl.text = cand
		if portrait or P.font().get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x <= next_lbl.size.x:
			break
	_place_swap(run)
	night_track.queue_redraw()
	next_lbl.add_theme_color_override("font_color", P.DANGER if run.table_idx == 2 else P.CREAM)
	for b in mode_box.get_children():
		b.button_pressed = b.get_meta("mode") == mode
	felt_view.targets = run.upgrade_targets()
	felt_view.queue_redraw()
	_refresh_rack()
	status_lbl.text = _hint()
	speed_btn.text = preload("res://core/profile.gd").SPEEDS[main.speed()].label
	cage_view.queue_redraw()
	_refresh_choice(run)
	_light_next(run)
	_first_time_tips(run)
	main.tutorial_prompt.call_deferred()
	main._tutorial_check_buy.call_deferred()
	_lessons.call_deferred(run)


var _coached := ""   ## the Cage visit (and reroll) the coach last spoke for


## The build coach (core/coach.gd): once a visit, and again after a reroll, Wei or Mei name the
## best buy for your build and why, and one thing to watch. Never blocks: a quip in the corner.
func _coach(run) -> void:
	if not main.tutorial_enabled() or main.dialogue.is_open() or not main.pending_lines.is_empty():
		return
	var key := "%d|%d|%d|%d" % [run.run_seed, run.night, run.table_idx, int(run.shop.get("reroll", 0))]
	if key == _coached:
		return
	_coached = key
	var lines: Array = Coach.cage_advice(run)
	for i in range(lines.size()):
		main.quip(lines[i].who, lines[i].text, 0.6 + i * 3.2)


## The guides' lessons for the Cage, the first time each turns up.
func _lessons(run) -> void:
	if not visible or main.tutorial_on():
		return
	_coach(run)
	if not run.shop.get("offer", []).is_empty() and main.lesson("free_chip"):
		return
	if run.goal_reached() and main.lesson("paid_off"):
		return
	if "ballmaker" in run.shop.get("vendors", []) and main.lesson("ball_bag"):
		return
	var cl := func(it): return it.get("type", "") == "chip" and (Content.CHIPS.get(it.id, {}).has("region") or Content.CHIPS.get(it.id, {}).get("trigger", {}).get("per_chip", false))
	if run.shop.get("stock", []).any(cl) and main.lesson("clusters"):
		return
	if run.shop.get("stock", []).any(func(it): return it.get("type", "") == "rule"):
		main.lesson("house_rules")
	_update_buy_btn()


## Nothing left to do here (every chip placed, nothing on the counter you can afford, no reroll
## or bigger stack in reach): NEXT TABLE lights up like the big buttons, and the hint says so.
func _light_next(run) -> void:
	var done: bool = choice == null and run.shop.get("pending_upgrade", "") == "" and not run.has_unplaced_chips()
	if done:
		for i in range(run.shop.stock.size()):
			var item: Dictionary = run.shop.stock[i]
			if not item.sold and run.can_afford(item) and run.buy_block(i) == "":
				done = false
				break
	if done and (run.shop.get("free_rerolls", 0) > 0 or run.cash >= run.shop.reroll or run.can_buy_hand("inside") or run.can_buy_hand("outside")):
		done = false
	nb.marquee = done   # (read by the smoke: "lit")
	nb.hot_ready = done
	nb.queue_redraw()
	if done and selected_item < 0 and drag_stock < 0:
		status_lbl.text = "All set. NEXT TABLE when you're ready."


func _first_time_tips(run) -> void:
	if main.dialogue.is_open() or main.tutorial_on():
		return
	var timed: bool = run.balls.any(func(b): return b.get("kind", "") == "avalanche" or b.get("eng", "") in ["kiss", "fever", "on_fire"])
	for pair in [["event", run.shop.get("event", "") != ""], ["bag_order", timed]]:
		if pair[1] and Story.TIPS[pair[0]].id not in main.profile.seen_beats:
			main.tip(pair[0])
			return


## The pick-one panels over the Cage: the opening build pick, and the early-clear bonus.
var free_box = null   ## the centred free-pick box (scenes/ui/free_pick.gd), while one is up


func _close_free_pick() -> void:
	if free_box != null and is_instance_valid(free_box):
		free_box.close()
	free_box = null


## The next free extra, in the centred box. Taking one plays its effect and refreshes, which brings
## up the next (if any).
func _open_free_pick(run, stash: Array, bonus: Array, offer: Array) -> void:
	var title := ""
	var opts := []
	var take: Callable
	var skip := Callable()
	var key := ""
	if not stash.is_empty():
		key = "stash|" + str(stash)
		title = "THE ENFORCER'S STASH: TAKE ONE"
		for it in stash:
			var is_rule: bool = it.type == "rule"
			var spec: Dictionary = Content.HOUSE_RULES[it.id] if is_rule else Content.CHIPS[it.id]
			opts.append({"icon": it.id, "head": "TROPHY" if is_rule else Content.rarity_of(it.id).to_upper(), "name": spec.name,
				"line": "A House Rule, sold nowhere else." if is_rule else "A chip for your felt.", "rarity": Content.rarity_of(it.id),
				"card": InfoCard.for_rule(it.id) if is_rule else InfoCard.for_offer(it.id, "ENFORCER'S STASH", "Free. Drag it out of the box to take it.")})
		take = func(i: int):
			var it: Dictionary = stash[i]
			if run.take_stash(i):
				main.profile.note_used(it.id)
				Sfx.play("sting" if it.type == "rule" else "buy")
				if it.type != "rule":
					selected_item = run.inventory.size() - 1
					mode = "place"
			else:
				_describe("No room", "Your House Rule slots are full. Take a chip instead.")
			refresh()
	elif not bonus.is_empty():
		key = "bonus|" + str(bonus)
		title = "PAID WITH BALLS TO SPARE: PICK A BONUS"
		for b in bonus:
			var icon: String = {"cash": "cash", "reroll": "reroll"}.get(b.type, "")
			if b.type == "favour":
				icon = Content.FAVOURS[b.id].icon
			var nm: String = "+$%d" % b.amount if b.type == "cash" else (Content.FAVOURS[b.id].name if b.type == "favour" else "%d free" % b.amount)
			var head: String = {"cash": "CASH", "favour": "FAVOUR", "reroll": "REROLLS"}[b.type]
			opts.append({"icon": icon, "head": head, "name": nm, "line": "", "card": InfoCard.for_text(nm, head, run.bonus_text(b), icon)})
		take = func(i: int):
			var b: Dictionary = bonus[i]
			if run.take_bonus(i):
				Sfx.play("cash" if b.type == "cash" else "buy")
			refresh()
	else:
		key = "offer|" + str(offer)
		title = "ON THE HOUSE: A FREE CHIP"
		for o in offer:
			var spec2: Dictionary = Content.CHIPS[o.id] if o.type == "chip" else Content.HOUSE_RULES[o.id]
			opts.append({"icon": o.id, "head": Content.DIRECTIONS[o.dir].to_upper(), "name": spec2.name, "line": "", "rarity": Content.rarity_of(o.id),
				"card": InfoCard.for_rule(o.id) if o.type == "rule" else InfoCard.for_offer(o.id, "ON THE HOUSE", "Free. Drag it out of the box to take it.")})
		take = func(i: int):
			var o: Dictionary = offer[i]
			if run.take_offer(i):
				main.profile.note_used(o.id)
				Sfx.play("buy")
				if o.type == "chip":
					selected_item = run.inventory.size() - 1
					mode = "place"
			refresh()
			if o.type == "chip":
				status_lbl.text = "%s is in your rack: now put it on the felt." % Content.CHIPS[o.id].name
		skip = func():
			run.skip_offer()
			Sfx.play("click")
			refresh()
	if free_box != null and is_instance_valid(free_box) and free_box.key == key:
		return
	_close_free_pick()
	free_box = FreePick.open(self, main, key, title, opts, take, skip)


func _refresh_choice(run) -> void:
	free_picks = {}
	if choice != null:
		choice.queue_free()
		choice = null
	var offer: Array = run.shop.get("offer", [])
	var bonus: Array = run.shop.get("bonus", [])
	if refine_id >= 0 and not run.can_refine(refine_id):
		refine_id = -1
	var event: String = run.shop.get("event", "")
	var routes: Array = run.shop.get("routes", [])
	var stash: Array = run.shop.get("stash", [])
	var pb: Dictionary = run.pending_ball()
	var pr: String = run.shop.get("pending_rule", "")
	if pr == "" and not run.felt.house_rules.has(sell_rule_pick):
		sell_rule_pick = ""
	# Free extras (the Enforcer's stash, the "balls to spare" bonus, the night's free chip) come up
	# one at a time in a centred box: drag one out of it to take it.
	if pr == "" and not selling_rules and pb.is_empty() and refine_id < 0 and routes.is_empty() \
			and (not stash.is_empty() or not bonus.is_empty() or not offer.is_empty()):
		_open_free_pick(run, stash, bonus, offer)
		return
	_close_free_pick()
	if offer.is_empty() and bonus.is_empty() and refine_id < 0 and event == "" and routes.is_empty() and stash.is_empty() and pb.is_empty() \
			and pr == "" and not selling_rules:
		return
	for ab in cage_arrows:   # the counter's scroll arrows sit under the choice, not on it
		ab.visible = false
	choice = Panel.new()
	Art.card_panel(choice, P.GOLD)
	P.place(choice, CHOICE.position, CHOICE.size)
	add_child(choice)
	var title := P.label(choice, "", P.FONT, P.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	P.place(title, Vector2(0, 6), Vector2(CHOICE.size.x, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	P.place(row, Vector2(0, 26), Vector2(CHOICE.size.x, 90))
	choice.add_child(row)
	if pr != "" or selling_rules:
		# Slots full: the new rule comes in for one of yours. Or SELL mode on your rules.
		title.text = ("HOUSE RULES FULL: PICK ONE TO SWAP FOR %s" % Content.HOUSE_RULES[pr].name.to_upper()) if pr != "" else "SELL A HOUSE RULE"
		row.add_theme_constant_override("separation", 4)
		for r in run.felt.house_rules:
			var lv: int = run.felt.rule_level(r)
			var nm: String = Content.HOUSE_RULES[r].name + (" Lv%d" % lv if lv > 1 else "")
			var back: int = run.rule_sell_value(r)
			var body: String = "%s\n%s for $%d back." % [Content.HOUSE_RULES[r].desc, "Swapped out" if pr != "" else "Sells", back]
			_choice_option(row, r, "+$%d" % back, nm, body, func():
				var ok: bool = run.swap_rule(r) if pr != "" else run.sell_rule(r)
				if ok:
					Sfx.play("buy" if pr != "" else "cash")
					main.fx.burst(CHOICE.get_center(), 24, [P.GOLD, P.CREAM, P.CYAN], 120.0)
					main.fx.pop_text(CHOICE.get_center() - Vector2(0, 30), ("SWAPPED! +$%d" if pr != "" else "SOLD! +$%d") % back, P.GOLD)
					selling_rules = false
					refresh(), InfoCard.for_id(r), 62.0, r)
		if pr == "":
			_choice_option(row, "", "", "Keep them", "Sell nothing.", func():
				selling_rules = false
				refresh(), {}, 46.0)
		var sub2 := P.label(choice, "Rules sell for half their price, again for each level.", P.FONT_SMALL, P.DIM)
		P.place(sub2, Vector2(8, CHOICE.size.y - 20))
	elif not pb.is_empty():
		var is_ball: bool = pb.type == "ball"
		var what: String = Balls.ball_name({"kind": pb.id, "eng": pb.get("eng", ""), "num": pb.get("num", -1)}) if is_ball else Balls.engraving_name(pb.id, int(pb.get("num", -1)))
		title.text = ("YOUR BAG: PICK THE BALL YOUR %s REPLACES" if is_ball else "YOUR BAG: PICK A BALL FOR %s") % what.to_upper()
		row.add_theme_constant_override("separation", 4)
		for slot in run.pending_ball_slots():
			var joins: bool = slot >= run.balls.size()
			var cur: Dictionary = Balls.ivory() if joins else run.balls[slot]
			var icon: String = ("ball:" + pb.id + (":" + str(pb.eng) if str(pb.get("eng", "")) != "" else "")) if joins \
				else ("ball:" + cur.kind + (":" + str(cur.eng) if str(cur.get("eng", "")) != "" else ""))
			var head: String = "JOIN" if joins else ("BALL %d" % (slot + 1))
			var nm: String = "Add to bag" if joins else Balls.ball_name(cur)
			var body: String = ("%s joins the bag (%d of %d)." % [what, run.balls.size() + 1, Content.BAG_MAX]) if joins else Balls.ball_desc(cur)
			if not joins:
				body = ("Replaced by the %s.\n" % what if is_ball else "Gets %s.\n" % what) + body
			_choice_option(row, icon, head, nm, body, func():
				if run.apply_ball(slot):
					Sfx.play("buy")
					if is_ball:
						main.fx.roll(CHOICE.get_center(), main.fx.local(shop_rules.get_global_transform() * (Vector2(20, 6))), pb.id, 0.6)
					main.buzz("place")
					main.fx.burst(CHOICE.get_center(), 24, [P.GOLD, P.CREAM, P.CYAN], 120.0)
					main.fx.pop_text(CHOICE.get_center() - Vector2(0, 30), ("IN THE BAG!" if is_ball else "ENGRAVED!"), P.GOLD)
					refresh(), InfoCard.for_text(nm, head, body, icon), 46.0)
		var sub := P.label(choice, "Your bag is thrown in order, slot 1 first, one ball a spin.", P.FONT_SMALL, P.DIM)
		P.place(sub, Vector2(8, CHOICE.size.y - 20))
	elif refine_id >= 0:
		var rc = run.felt.find(refine_id)
		title.text = "REFINE %s (LV %d): PICK A PATH  $%d" % [Content.CHIPS[rc.kind].name.to_upper(), rc.value, Content.REFINE_PRICE]
		for path in Content.REFINES:
			var rf: Dictionary = Content.REFINES[path]
			_choice_option(row, rc.kind, "PATH", rf.name, rf.desc + "\nOne path per chip. It stays if you move the chip.", func():
				if run.refine(refine_id, path):
					Sfx.play("buy")
					felt_view.pop(rc.bet)
					main.fx.burst(main.fx.local(felt_view.key_global(rc.bet)), 20, [P.CYAN, P.GOLD, P.CREAM])
					main.fx.pop_text(main.fx.local(felt_view.key_global(rc.bet)) - Vector2(0, 12), rf.name.to_upper() + "!", P.CYAN)
				else:
					_describe("Can't refine", "Not enough cash ($%d)." % Content.REFINE_PRICE)
				refine_id = -1
				refresh(), InfoCard.for_text(rf.name, "REFINE PATH  $%d" % Content.REFINE_PRICE, rf.desc, rc.kind, "One path per chip. It stays if you move the chip."))
		var cb := P.button(choice, "Cancel", func():
			refine_id = -1
			refresh(), Vector2(60, 16), P.FONT_SMALL)
		P.place(cb, Vector2(CHOICE.size.x - 68, CHOICE.size.y - 22))
	elif not stash.is_empty():
		title.text = "THE ENFORCER'S STASH: TAKE ONE"
		for i in range(stash.size()):
			var it: Dictionary = stash[i]
			var is_rule: bool = it.type == "rule"
			var nm: String = Content.HOUSE_RULES[it.id].name if is_rule else Content.CHIPS[it.id].name
			var ds: String = Content.HOUSE_RULES[it.id].desc if is_rule else Content.CHIPS[it.id].desc
			_choice_option(row, it.id, "TROPHY" if is_rule else Content.rarity_of(it.id).to_upper(), nm,
				ds + ("\n(A trophy House Rule: sold nowhere else.)" if is_rule else "\n(A chip: place it on the felt.)"), func():
				if run.take_stash(i):
					main.profile.note_used(it.id)
					Sfx.play("sting" if is_rule else "buy")
					main.fx.burst(CHOICE.get_center(), 36, [P.GOLD, P.CREAM, P.VIOLET], 150.0)
					if not is_rule:
						selected_item = run.inventory.size() - 1
						mode = "place"
					refresh()
				else:
					_describe("No room", "Your House Rule slots are full. Take a chip instead."),
				InfoCard.for_rule(it.id) if is_rule else InfoCard.for_offer(it.id, "ENFORCER'S STASH", "Free. Drag it into the TAKE box."), 82.0, it.id, true)
	elif not offer.is_empty():
		title.text = "ON THE HOUSE: PICK ONE"
		for i in range(offer.size()):
			var o: Dictionary = offer[i]
			var nm: String = Content.CHIPS[o.id].name if o.type == "chip" else Content.HOUSE_RULES[o.id].name
			var ds: String = Content.CHIPS[o.id].desc if o.type == "chip" else Content.HOUSE_RULES[o.id].desc
			_choice_option(row, o.id, Content.DIRECTIONS[o.dir].to_upper(), nm, ds + ("\n(A House Rule.)" if o.type == "rule" else "\n(A chip: place it on the felt.)"), func():
				if run.take_offer(i):
					main.profile.note_used(o.id)
					Sfx.play("buy")
					main.fx.burst(CHOICE.get_center(), 30, [P.GOLD, P.CREAM, P.CYAN], 140.0)
					if o.type == "chip":
						selected_item = run.inventory.size() - 1
						mode = "place"
					refresh(),
				InfoCard.for_rule(o.id) if o.type == "rule" else InfoCard.for_offer(o.id, "ON THE HOUSE", "Free. Drag it into the TAKE box."), 82.0, o.id, true)
		var sk := P.button(choice, "No thanks", func():
			run.skip_offer()
			refresh(), Vector2(70, 16), P.FONT_SMALL)
		P.place(sk, Vector2(CHOICE.size.x - 78, CHOICE.size.y - 22))
		var sub := P.label(choice, "Three ways to build: keep one.", P.FONT_SMALL, P.DIM)
		P.place(sub, Vector2(8, CHOICE.size.y - 20))
	elif bonus.is_empty() and event != "":
		var ev: Dictionary = Content.EVENTS[event]
		title.text = ev.who.to_upper()
		row.queue_free()
		var face := Control.new()
		P.place(face, Vector2(12, 26), Vector2(48, 48))
		face.draw.connect(func(): Portraits.draw(face, ev.who, Rect2(Vector2.ZERO, Vector2(48, 48))))
		choice.add_child(face)
		var said := P.label(choice, "", P.FONT_SMALL, P.CREAM)
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		P.place(said, Vector2(70, 26), Vector2(CHOICE.size.x - 80, 64))
		said.text = "\"%s\"" % ev.text
		for i in range(ev.options.size()):
			var o: Array = ev.options[i]
			var b := P.button(choice, o[0], func():
				var got: String = run.answer_event(i)
				if i == 0 and got == "" and event in ["lou_bet", "quick_bet", "tip_dealer", "stranger"]:
					status_lbl.text = "No chip on your felt to trade." if event == "stranger" else "Not enough cash for that."
					Sfx.play("click")
					return
				Sfx.play("buy" if got != "" else "click")
				if got != "":
					_describe(ev.who, got)
				refresh(), Vector2(120, 18), P.FONT_SMALL)
			P.place(b, Vector2(12 + i * 134, CHOICE.size.y - 50))
			b.mouse_entered.connect(func(): _describe(o[0], o[1]))
	elif bonus.is_empty() and not routes.is_empty():
		title.text = "PICK YOUR NEXT TABLE"
		for id in routes:
			var rt: Dictionary = Content.ROUTES[id]
			_choice_option(row, "respin" if id == "back_room" else "spin", "%d BALLS" % rt.spins, rt.name, rt.desc, func():
				run.pick_route(id)
				Sfx.play("click")
				refresh())
		_choice_option(row, "stack", "%d BALLS" % Content.SPINS, "The usual", "The ordinary High Roller table.", func():
			run.pick_route("")
			Sfx.play("click")
			refresh())
	else:
		title.text = "PAID WITH BALLS TO SPARE: PICK A BONUS"
		for i in range(bonus.size()):
			var b: Dictionary = bonus[i]
			var icon: String = {"cash": "cash", "reroll": "reroll"}.get(b.type, "")
			if b.type == "favour":
				icon = Content.FAVOURS[b.id].icon
			var head: String = {"cash": "CASH", "favour": "FAVOUR", "reroll": "REROLLS"}[b.type]
			var nm: String = "+$%d" % b.amount if b.type == "cash" else (Content.FAVOURS[b.id].name if b.type == "favour" else "%d free" % b.amount)
			_choice_option(row, icon, head, nm, run.bonus_text(b), func():
				if run.take_bonus(i):
					Sfx.play("cash" if b.type == "cash" else "buy")
					main.fx.burst(CHOICE.get_center(), 24, [P.GOLD, P.CREAM], 120.0)
					refresh(), {}, 82.0, "", true)


## `rar_id`: the item whose rarity frames the token ("" = no rarity; a favour may borrow a rule's picture).
## Free picks (the bonus, the stash, an on-the-house offer) are taken by dragging one into the
## panel's TAKE box: a tap only shows its card, so nothing is taken by accident.
var free_picks := {}


func _take_box() -> void:
	if choice.has_node("TakeBox"):
		return
	var tb := Control.new()
	tb.name = "TakeBox"
	if portrait:
		P.place(tb, Vector2(8, CHOICE.size.y - 38), Vector2(CHOICE.size.x - 96, 32))
	else:
		P.place(tb, Vector2(CHOICE.size.x - 104, 30), Vector2(94, CHOICE.size.y - 62))
	tb.draw.connect(func():
		var r := Rect2(Vector2.ZERO, tb.size)
		var glow: float = 0.55 + 0.45 * sin(t * 6.0)
		Art.rbox(tb, r, Color(P.PANEL, 0.85), Color(P.GOOD, glow), 4, 1)
		var lines := ["DRAG ONE", "HERE TO", "TAKE IT"] if not portrait else ["DRAG ONE HERE TO TAKE IT"]
		for k in range(lines.size()):
			Art.text(tb, P.font(), Vector2(r.size.x / 2.0, r.size.y / 2.0 + 4 + (k - (lines.size() - 1) / 2.0) * 11), lines[k], 8, P.GOOD.lerp(P.CREAM, 0.4), true))
	tb.set_drag_forwarding(Callable(), func(_at, data): return data is Dictionary and data.has("free") and free_picks.has(data.free),
		func(_at, data):
			var cb: Callable = free_picks.get(data.free, Callable())
			main.hide_card()
			if cb.is_valid():
				cb.call())
	choice.add_child(tb)
	var tick := Timer.new()   # the box pulses
	tick.wait_time = 1.0 / 15.0
	tick.autostart = true
	tick.timeout.connect(tb.queue_redraw)
	tb.add_child(tick)


func _choice_option(row: Control, icon: String, head: String, name: String, body: String, pick: Callable, card: Dictionary = {}, wide: float = 82.0, rar_id: String = "", drag_take: bool = false) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.custom_minimum_size = Vector2(wide, 0)
	row.add_child(col)
	var h := P.label(col, head, P.FONT_SMALL, P.CYAN)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tok = Token.new(icon, Vector2(minf(46.0, wide), minf(46.0, wide)))
	tok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tok.rarity = Content.BALLS.get(icon.substr(5).split(":")[0], {}).get("rarity", "common") if icon.begins_with("ball:") else (Content.rarity_of(rar_id) if rar_id != "" else "common")
	var cd: Dictionary = card if not card.is_empty() else InfoCard.for_text(name, head, body, icon)
	if card.is_empty() and rar_id != "":
		cd.rarity = Content.rarity_of(rar_id)
	tok.hover_target = func(_s):
		_describe(name, body)
		main.card_near(tok, cd)
	tok.hover_exit = main.hide_card
	if drag_take:   # free: drag it into the TAKE box; a tap shows its card
		var key := "%s|%s|%s" % [head, name, icon]
		free_picks[key] = pick
		tok.drag_data = {"free": key}
		tok.pressed.connect(func(): tok.hover_target.call(tok))
		_take_box()
	else:
		tok.pressed.connect(func():
			if not main.confirm_pick("%s|%s|%s" % [head, name, icon], func(): tok.hover_target.call(tok)):
				return
			main.hide_card()
			pick.call())
	col.add_child(tok)
	var n := P.label(col, name, P.FONT_SMALL, P.CREAM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(wide, 0)


## The guides' coach (core/lessons.gd) points at these by name.
## SWAP BOSS: only in the Cage before the Enforcer. Wide: beside NEXT TABLE. Upright: NEXT TABLE
## gives up its lower half to it.
func _place_swap(run) -> void:
	var show: bool = run.can_swap_boss(false)
	swap_btn.visible = show
	if show:
		var price: int = run.boss_swap_price()
		swap_btn.text = "SWAP BOSS $%d" % price
		swap_btn.disabled = run.cash < price
	if portrait:
		var ey: float = maxf(0.0, P.H - 640.0)
		if show:
			P.place(nb, Vector2(212, 584 + ey), Vector2(144, 34))
			P.place(swap_btn, Vector2(212, 620 + ey), Vector2(144, 16))
		else:
			P.place(nb, Vector2(212, 584 + ey), Vector2(144, 52))
	else:   # landscape: SWAP BOSS sits under NEXT TABLE, in the same column (never over the rules)
		if show:
			var sh: float = 16.0 + _dy()
			P.place(nb, _nb_rect.position, Vector2(NB_W, _nb_rect.size.y - sh - 3.0))
			P.place(swap_btn, Vector2(_nb_rect.position.x, _nb_rect.end.y - sh), Vector2(NB_W, sh))
		else:
			P.place(nb, _nb_rect.position, _nb_rect.size)


func _swap_text() -> String:
	var run = main.run
	var e: Dictionary = Content.ENFORCERS[run.night_enforcer()]
	return "Pay $%d to face a different Enforcer tonight (each swap this visit costs double). Tonight's: %s. %s" % [run.boss_swap_price(), e.name, e.desc]


func _swap_boss() -> void:
	var run = main.run
	var id: String = run.swap_boss()
	if id == "":
		status_lbl.text = "You need $%d to swap the boss." % run.boss_swap_price()
		return
	var e: Dictionary = Content.ENFORCERS[id]
	Sfx.play("whoosh")
	main.fx.toast("NEW BOSS: " + str(e.name).to_upper(), "Their twist is under NEXT.")
	if str(e.get("intro", "")) != "":
		main.fx.quip(e.name, e.intro)
	main.save_run()
	refresh()
	_describe("SWAP THE BOSS", _swap_text())


## Where the coach's card goes: along the foot, over the outside boxes' far end (upright: between
## the felt and NEXT TABLE). It fades while you drag.
func coach_dock() -> Dictionary:
	if P.portrait:
		return {"rect": Rect2(4, P.H - 152.0, P.W - 8.0, 90)}
	return {"rect": Rect2(3, P.H - 90.0, 300, 88)}


func coach_target(name: String):
	match name:
		"twin":   # a second Keeper chip on the counter
			for e in stock_toks:
				if is_instance_valid(e[1]) and not e[1].disabled and main.run.shop.stock[e[0]].id == "perm":
					return e[1]
			return _guide_token(true)
		"counter":
			return cage_view
		"rack":
			return rack_box
		"next":
			return nb
		"swap_boss":
			return swap_btn if swap_btn.visible else null
		"rules":
			return shop_rules
		"balls":
			return bag_box
		"reroll":
			return reroll_tok
		"hand":   # the +1 IN button
			return hand_tok if is_instance_valid(hand_tok) else null
		"felt":
			return felt_view
		"cash":   # the money figure in the header
			return cage_view.get_global_transform() * Rect2(_cash_x() - 4.0, 2, 60, 22 + _dy())
		"vendor":   # the first seller's window: its name and how it takes payment
			if windows.is_empty():
				return null
			var w: Rect2 = windows[0].rect
			return cage_view.get_global_transform() * Rect2(w.position, Vector2(w.size.x, 30))
		"price":   # the price tag under the first item for sale
			var tk = _guide_token(false)
			if tk == null:
				return null
			return tk.get_global_transform() * Rect2(0, tk.size.y - 11, tk.size.x, 11)
		"pick":   # the item the guides would buy (BEST, else a PICK, else the first for sale)
			return _guide_token(true)
	return null


## A counter token for the guides to point at: the BEST (or a PICK) one if `tagged`, else the
## first one still for sale.
func _guide_token(tagged: bool):
	var first = null
	var pick = null
	for e in stock_toks:
		var tk = e[1]
		if not is_instance_valid(tk) or not tk.is_visible_in_tree() or tk.disabled:
			continue
		if tk.best:
			return tk
		if tk.pick and pick == null:
			pick = tk
		if first == null:
			first = tk
	return (pick if pick != null else first) if tagged else first


## Lay the vendor windows side by side across the cage area, each sized to its stock.
func _build_windows(run) -> void:
	for ch in counter.get_children():
		ch.queue_free()
	windows = []
	_roomy = {}
	stock_toks = []
	var arrivals := []   # rare and legendary stock, to greet when the counter is new
	var groups := {}
	var best_i: int = Coach.best_index(run)
	for v in run.shop.vendors:
		groups[v] = []
	for i in range(run.shop.stock.size()):
		# (stock from a window that has since closed, and anything you could never buy now, stays hidden)
		if groups.has(run.shop.stock[i].vendor) and not run.item_hidden(i):
			groups[run.shop.stock[i].vendor].append(i)
	const GAP := 8.0
	# Tokens shrink (46 wide down to 36) when a busy counter wouldn't otherwise fit the Cage.
	var n_tok := 0
	for v in run.shop.vendors:
		n_tok += maxi(1, groups[v].size())
	var nv: int = run.shop.vendors.size()
	var SEP := 6.0 if n_tok <= 5 else 4.0
	var tw: float = floor((CAGE.size.x - (n_tok - nv) * SEP - 16.0 * nv - GAP * (nv - 1)) / n_tok)
	# As many vendors as fit stand full height beside their counters (tonight's visitor first).
	var tall_v := {}
	if not portrait:
		for v in ([run.shop.vendors[1]] if nv > 1 else []) + run.shop.vendors:
			if tall_v.has(v):
				continue
			var tw2: float = floor((CAGE.size.x - (tall_v.size() + 1) * (ALCOVE_W + 4.0) - (n_tok - nv) * SEP - 16.0 * nv - GAP * (nv - 1)) / n_tok)
			if tw2 >= 38.0:
				tall_v[v] = true
				tw = tw2
	var tk: float = P.ui_k() if portrait else 1.0   # bigger on an upright phone (the counter scrolls)
	tw = clampf(tw, 36.0 * tk, 46.0 * tk)
	var counter_h: float = CAGE.size.y - 36.0 - _dy()   # (the counter inset: see _counter_rect)
	var TOK := Vector2(tw, minf(round(tw * 62.0 / 46.0), counter_h - 6.0))
	var widths := []
	var total := 0.0
	for v in run.shop.vendors:
		var n: int = maxi(1, groups[v].size())
		var wv: float = maxf(n * TOK.x + (n - 1) * SEP + 16.0, 96.0 if portrait else 0.0) + (ALCOVE_W + 4.0 if tall_v.has(v) else 0.0)
		widths.append(wv)
		total += wv
	var extra: float = maxf(0.0, (CAGE.size.x - total - GAP * (widths.size() - 1)) / widths.size())
	cage_overflow = maxf(0.0, total + GAP * (widths.size() - 1) - CAGE.size.x) if portrait else 0.0
	cage_scroll = clampf(cage_scroll, 0.0, cage_overflow)
	cage_arrows[0].visible = cage_overflow > 0.0 and cage_scroll > 0.0
	cage_arrows[1].visible = cage_overflow > 0.0 and cage_scroll < cage_overflow
	var x := CAGE.position.x - cage_scroll
	for wi in range(run.shop.vendors.size()):
		var v: String = run.shop.vendors[wi]
		var r := Rect2(x, CAGE.position.y, floor(widths[wi] + extra), CAGE.size.y)
		_roomy[int(r.position.x)] = tall_v.has(v)
		windows.append({"rect": r, "vendor": v})
		x = r.end.x + GAP
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(SEP))
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var cr: Rect2 = _counter_rect(r)   # the cards sit centred on the counter inset, inside it
		P.place(row, Vector2(cr.position.x, round(cr.position.y + (cr.size.y - TOK.y) / 2.0)), Vector2(cr.size.x, TOK.y))
		counter.add_child(row)
		if groups[v].is_empty():
			P.label(row, "SOLD OUT", P.FONT_SMALL, P.DIM)
		for i in groups[v]:
			var item: Dictionary = run.shop.stock[i]
			var tok = Token.new(item.get("icon", item.id), TOK)
			tok.price = "SOLD" if item.sold else run.price_text(item)
			if TOK.x < 44.0:   # narrow tokens on a busy counter: shorten the tag so it fits
				tok.price = tok.price.replace(" DUE", "").replace(" CHIPS", " CH").replace(" TAKE", " TK")
			tok.price_kind = {"take": "take", "ball": "ball"}.get(item.get("currency", ""), "")
			if item.get("backroom", false):
				tok.ribbon = "BACK ROOM"
			if item.type in ["chip", "upgrade", "rule"]:
				tok.rarity = Content.rarity_of(item.id)
				tok.pick = run.aim_active() and Builds.wants(run.aim, item.id) and not item.sold
				tok.best = run.aim_active() and i == best_i and not item.sold
			if item.get("level_up", false):
				tok.badge = "LV%d" % (int(run.felt.rule_levels.get(item.id, 1)) + 1)
			elif item.type == "rule" and run.can_swap_rule(item.id):
				tok.badge = "SWAP"
			elif item.type == "ball":
				tok.rarity = InfoCard._ball_rarity(item)
				if item.get("eng", "") != "":
					tok.badge = "ENC"
			if item.get("flaw", "") != "":
				tok.badge = Content.FLAWS[item.flaw].short
			elif item.type == "loan":
				tok.badge = "$%d" % item.price
			tok.dim = item.sold or not run.can_afford(item)
			tok.wobble = not tok.dim and run.buy_block(i) == ""
			tok.disabled = item.sold
			var tag: String = {"chip": "CHIP", "upgrade": "FELT UPGRADE", "rule": "HOUSE RULE", "loan": "LOAN",
				"favour": "FAVOUR (next table)", "voucher": "PERK (whole run)", "ball": "BALL", "engraving": "ENCHANTMENT", "trick": "TRICK (single use)"}[item.type]
			var vname: String = Content.VENDORS[v].name
			tok.hover_target = func(_s):
				_describe_stock(i)
				if drag_stock < 0:
					main.card_near(tok, InfoCard.for_stock(run, i))
			tok.hover_exit = func():
				main.hide_card()
				felt_view.preview = {}
				felt_view.queue_redraw()
				if picked >= 0:
					_describe_stock(picked)
			if run.buy_block(i) == "":
				tok.drag_data = {"stock": i}
				tok.drag_started = _start_stock_drag.bind(i)
				var wr: Rect2 = r
				tok.drag_home = func(): return cage_view.get_global_transform() * wr   # drag it out of its window
				if item.type == "chip":
					tok.drag_morph = {"chip": item.id}
				elif item.type == "upgrade" and item.id != "polish":
					tok.drag_morph = {"upgrade": item.id}
			if i == run.shop.get("reserved", -1) and not item.sold:
				tok.badge = "HOLD"
			tok.selected = i == picked or (i == run.shop.get("reserved", -1) and not item.sold)
			tok.gui_input.connect(func(e):
				if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
					_reserve(i))
			tok.long_pressed = _reserve.bind(i)
			tok.pressed.connect(_pick.bind(i))
			row.add_child(tok)
			stock_toks.append([i, tok])
			if tok.rarity in ["rare", "legendary", "mythic"] and not item.sold:
				arrivals.append([tok, tok.rarity, "%s:%s" % [i, item.id]])

	play.built(run)
	_greet_arrivals(arrivals)


## A rare or legendary item new on the counter gets a sparkle (and a legendary a chime). The same
## counter redrawn (a hover, a purchase elsewhere) doesn't greet it again.
var _greeted := ""


func _greet_arrivals(arrivals: Array) -> void:
	var sig: String = ",".join(arrivals.map(func(a): return a[2])) + "|%d|%d|%d" % [main.run.night, main.run.table_idx, main.run.shop.get("reroll", 0)]
	if arrivals.is_empty() or sig == _greeted:
		_greeted = sig
		if play.pending.is_valid() and not arrivals.is_empty():   # still on their way out: greet the new buttons
			play.pending = _sparkle.bind(arrivals)
		return
	_greeted = sig
	if play.mode != "":   # once they're on the counter
		play.pending = _sparkle.bind(arrivals)
	else:
		get_tree().create_timer(0.25).timeout.connect(_sparkle.bind(arrivals))


func _sparkle(arrivals: Array) -> void:
	var legend: bool = arrivals.any(func(a): return a[1] == "legendary")
	var myth: bool = arrivals.any(func(a): return a[1] == "mythic")
	for a in arrivals:
		if not is_instance_valid(a[0]):   # the counter was rebuilt meanwhile
			continue
		var tok: Control = a[0]
		if not tok.is_visible_in_tree():
			continue
		var at: Vector2 = main.fx.local(tok.get_global_transform() * (tok.size / 2.0))
		if a[1] == "mythic":   # the whole spectrum, twice over
			main.fx.burst(at, 60, [Color("#ff6b6b"), Color("#ffd93d"), Color("#6bcB77"), Color("#4d96ff"), Color("#c77dff"), P.CREAM], 180.0)
			main.fx.flash(0.25)
		elif a[1] == "legendary":
			main.fx.burst(at, 34, [P.GOLD, Color("#fff1b0"), P.CREAM], 140.0)
		else:
			main.fx.burst(at, 16, [P.CYAN, P.CREAM], 90.0)
	Sfx.play("mythic" if myth else ("legendary" if legend else "rare"))


## The description panel for stock item `i`: what it is, what it does with your build, its price.
func _describe_stock(i: int) -> void:
	var run = main.run
	if i < 0 or i >= run.shop.stock.size():
		return
	var item: Dictionary = run.shop.stock[i]
	var v: String = item.vendor
	var tag: String = {"chip": "CHIP", "upgrade": "FELT UPGRADE", "rule": "HOUSE RULE", "loan": "LOAN",
		"favour": "FAVOUR (next table)", "voucher": "PERK (whole run)", "ball": "BALL", "engraving": "ENCHANTMENT", "trick": "TRICK (single use)"}[item.type]
	var vname: String = Content.VENDORS[v].name
	var body: String = run.item_desc(item)
	if v != "cashier" and v != "pit_boss" and item.type != "loan":
		body += "\n" + Content.VENDORS[v].blurb
	if item.currency == "ball":
		body += "\nTHE BACK ROOM: costs one ball from your bag, for good. Every table throws one fewer (never below %d). Drop it on the ball you'll give up." % Content.MIN_THROWS
	var mk: int = run.price_markup(item)
	if mk > 0 and not item.sold:
		var why := []
		if run.night > 0:
			why.append("+$%d night %d" % [run.night * Content.NIGHT_PRICE_STEP, run.night + 1])
		var crowd: int = mk - run.night * Content.NIGHT_PRICE_STEP
		if crowd > 0:
			why.append("+$%d for the %d kinds of chip you own (levelling one never adds)" % [crowd, run.owned_kinds()])
		body += "\nList $%d, %s." % [item.price, ", ".join(why)]
	var rar: String = Content.rarity_of(item.id)
	if item.type in ["chip", "upgrade", "rule"] and rar != "common":
		tag = rar.to_upper() + " " + tag
	if item.type == "ball":
		tag = Content.BALLS[item.id].rarity.to_upper() + " " + tag
		if item.get("eng", "") != "":
			tag = "ENCHANTED " + tag
	if item.type in ["ball", "engraving"]:
		body += "\nYour bag: %s." % _bag_text(run)
	if item.type == "chip" and run.felt.perm_chips().any(func(c): return c.kind == item.id and c.flaw == item.get("flaw", "")):
		body += "\nYou own one: stack this on it to level it up."
	for h in run.item_hints(item):
		body += "\n" + h
	if not item.sold:
		var ch := Preview.cage_hints(run, item)
		for h in ch.lines:
			body += "\n" + h
		felt_view.preview = {}
		for p in ch.pockets:
			felt_view.preview[Board.straight_key(p)] = P.CYAN
		felt_view.queue_redraw()
	_describe("%s  -  %s  %s" % [run.item_name(item), tag, run.price_text(item)], body)
	_update_buy_btn()


## Click a stock item to look at it; click it again (or BUY) to buy it.
func _pick(i: int) -> void:
	var run = main.run
	if i < 0 or i >= run.shop.stock.size() or run.shop.stock[i].sold:
		return
	if picked == i:   # a second tap only shows the card again: buying is by dragging
		_describe_stock(i)
		return
	picked = i
	picked_ref = run.shop.stock[i]
	Sfx.play("click")
	refresh()
	_describe_stock(i)


func _update_buy_btn() -> void:
	var run = main.run
	var ok: bool = false   # no BUY button any more: drag an item into the rack (or onto the felt) to buy it
	buy_btn.visible = ok
	if ok:
		var item: Dictionary = run.shop.stock[picked]
		buy_btn.text = "BUY  %s" % run.price_text(item)
		buy_btn.disabled = not run.can_afford(item)
		buy_btn.pulse = run.can_afford(item)


## Where a stock token sits on screen (for purchase sparkles).
func _token_pos(i: int) -> Vector2:
	for e in stock_toks:
		if e[0] == i and is_instance_valid(e[1]):
			return main.fx.local(e[1].get_global_transform() * (e[1].size / 2.0))
	return CAGE.get_center()


func _refresh_rack() -> void:
	for c in rack.get_children():
		c.queue_free()
	var inv: Array = main.run.inventory
	rack_lbl.text = "RACK"
	if selected_item >= inv.size():
		selected_item = -1
	rack_box.queue_redraw()
	bag_box.queue_redraw()
	for i in range(inv.size()):
		var item: Dictionary = inv[i]
		var ts: float = _rack_ts()   # small, to fit the rack box beside the counter (bigger at Large text)
		var tok = Token.new(item.kind, Vector2(ts, ts))
		tok.rarity = Content.rarity_of(item.kind)
		tok.no_ribbon = true   # (the frame shows the rarity: a ribbon would overhang the rack box)
		tok.badge = "x%d" % item.value if item.value > 1 else ""
		if item.get("flaw", "") != "":
			tok.badge = Content.FLAWS[item.flaw].short
		tok.selected = i == selected_item
		tok.drag_data = {"rack": i}
		tok.drag_morph = {"chip": item.kind}
		tok.drag_started = func():
			selected_item = i
			mode = "place"
			Placing.mark(felt_view, main.run, i)
		tok.hover_target = func(_s):
			status_lbl.text = "%s: click it, then a spot on the felt (or drag it there)." % Content.CHIPS[item.kind].name
			main.card_near(tok, InfoCard.for_item(item))
		tok.hover_exit = main.hide_card
		tok.pressed.connect(_select.bind(i))
		rack.add_child(tok)
	if drag_stock < 0:
		_mark_felt()


func _select(i: int) -> void:
	if mode == "sell":   # SELL mode: a rack chip sells for half, like one on the felt
		if main.run.sell_rack(i):
			Sfx.play("cash")
			selected_item = -1
			refresh()
		return
	selected_item = -1 if selected_item == i else i
	mode = "place"
	Sfx.play("click")
	refresh()


func _reserve(i: int) -> void:
	if main.run.reserve(i):
		Sfx.play("click")
		refresh()


func _buy(i: int) -> void:
	var run = main.run
	var item: Dictionary = run.shop.stock[i]
	if item.get("currency", "cash") == "ball":   # the back room: pick the ball to give up first
		var block: String = run.buy_block(i)
		if block != "":
			_describe("Can't buy that", block)
			Sfx.play("click")
			return
		main.hide_card()
		bag_pick = -1
		sell_for = i
		sell_confirm = -1
		_bag_grow(true)
		_bag_hover_to = -1
		Sfx.play("click")
		status_lbl.text = "Tap the ball you'll give up for %s. It's gone for good: every table throws one fewer." % Content.HOUSE_RULES[item.id].name
		return
	var owned_twin: bool = item.type == "chip" and run.felt.perm_chips().any(func(c): return c.kind == item.id and c.flaw == item.get("flaw", ""))
	if item.type != "ball":   # (a ball rolls: see below)
		play.hand_over(i, item)   # before the counter is rebuilt
	if run.buy(i):
		picked = -1
		main.profile.note_used(item.id)
		main.tutorial_did("buy")
		if owned_twin:
			if not main.lesson("levels"):
				main.tip("level")
		Sfx.play("buy")
		Sfx.play("drawer")
		main.buzz("place")
		var tp := _token_pos(i)
		main.fx.burst(tp, 22, [P.GOLD, P.CREAM, P.chip_color(item.id)], 130.0)
		main.fx.pop_text(tp - Vector2(0, 20), "SOLD!", P.GOLD)
		# The item jumps to where it's going: the rack, the House Rules, or the bag.
		var dest: Vector2 = main.fx.local(shop_rules.get_global_transform() * (Vector2(20, 6)))
		if item.type == "chip" or item.type == "upgrade":
			dest = main.fx.local(felt_view.get_global_transform() * (felt_view.size / 2.0))
		if item.type == "ball":
			main.fx.roll(tp, dest, item.id, 0.7)
		elif not play.on():
			main.fx.fly(tp, dest, P.chip_color(item.id), 3)
		if play.on() and item.get("currency", "cash") == "cash":   # your money goes the other way
			main.fx.fly(main.fx.local(cage_view.get_global_transform() * Vector2(_cash_x() + 10.0, 16.0)), tp, P.GOLD, 3)
		if item.type == "chip":
			selected_item = run.inventory.size() - 1
			mode = "place"
		elif item.type == "rule":
			main.fx.banner(Content.HOUSE_RULES[item.id].name.to_upper(), P.GOLD, 1.0, 120, 8)
		refresh()
	else:
		if item.type != "ball" and play.on():
			play.take_back()
		play.act(item.vendor, "shake")
		if item.type == "loan":
			_describe("Already borrowed", "Each loan once per visit.")
		elif item.get("currency", "cash") == "take":
			_describe("Not enough spare Take", "%s takes what you scored past each payment. You have %s." % [Content.VENDORS[item.vendor].name, P.num(run.overflow)])
		elif item.get("currency", "cash") == "ball":
			_describe("Can't spare a ball", "Every table needs at least %d balls, or your House Rule slots are full." % Content.MIN_THROWS)
		else:
			_describe("Can't buy that", "Not enough cash, or your House Rule slots are full.")


## Hovering the Cage's felt: the spot's odds, and a card for any chips you own there.
func _on_felt_hover(k: String) -> void:
	status_lbl.text = felt_view.describe(k) if k != "" else _hint()
	var perms: Array = Placing.perms_on(main.run, k) if k != "" and main.run.felt.board.has_bet(k) else []
	if perms.is_empty() or selected_item >= 0:
		main.hide_card()
		return
	var d := InfoCard.for_square(perms, main.run)
	main.card_at_felt(felt_view, k, d)
	# Only a lone chip's card shows its odds; a stack shows a short line per chip.
	_jobs = Preview.jobs_for(main.run.felt, [perms[0].id]) if perms.size() == 1 else []
	_jobs_key = k


## Place the selected rack chip; the next one in the rack is picked up straight after.
func _place_selected(key: String) -> void:
	var run = main.run
	if selected_item < 0 or selected_item >= run.inventory.size():
		return
	var kind: String = run.inventory[selected_item].kind
	if run.place_chip(selected_item, key):
		selected_item = 0 if not run.inventory.is_empty() else -1
		felt_view.drop(key)
		main.fx.burst(main.fx.local(felt_view.key_global(key)), 10, [P.GOLD, P.CREAM], 60.0)
		Sfx.play("chip_place")
		main.buzz("place")
		refresh()
	else:
		status_lbl.text = "%s can't go there: try a lit spot." % Content.CHIPS[kind].name
		Sfx.play("click")


func _on_felt(key: String, button: int) -> void:
	var run = main.run
	if button == MOUSE_BUTTON_RIGHT and selected_item >= 0:   # right-click puts the held chip back down
		selected_item = -1
		refresh()
		return
	# A chip placed this visit isn't final: clicking it (or right-clicking) picks it back up, free.
	if selected_item < 0 and (button == MOUSE_BUTTON_RIGHT or (button == MOUSE_BUTTON_LEFT and mode in ["place", "move"])):
		for c in Placing.perms_on(run, key):
			if run.is_fresh(c.id):
				var nm: String = Content.CHIPS[c.kind].name
				if run.unplace(c.id):
					selected_item = run.inventory.size() - 1
					mode = "place"
					main.hide_card()
					Sfx.play("chip_remove")
					refresh()
					status_lbl.text = "Picked up %s (free until the next spin): click a lit spot to put it back down." % nm
					return
	if button != MOUSE_BUTTON_LEFT or main.dialogue.is_open():
		return
	if run.shop.pending_upgrade != "":
		# A felt upgrade is waiting to be laid. A rack chip you're holding still goes down where it
		# can; otherwise the click lays the upgrade, or says plainly what's waiting.
		if selected_item >= 0 and selected_item < run.inventory.size() and run.can_place_chip(run.inventory[selected_item].kind, key):
			_place_selected(key)
			return
		var act: String = run.upgrade_action(run.shop.pending_upgrade, key)
		var was: String = run.upgrade_on(key)
		var cash0: int = run.cash
		if run.apply_upgrade(key):
			felt_view.flash(key)
			if act == "level":
				main.fx.pop_text(main.fx.local(felt_view.key_global(key)) - Vector2(0, 12), "LEVEL %d!" % run.upgrade_level_on(key), P.GOOD)
			elif act == "replace":
				main.fx.pop_text(main.fx.local(felt_view.key_global(key)) - Vector2(0, 12), "+$%d BACK" % (run.cash - cash0), P.GOLD)
				status_lbl.text = "%s replaced: $%d back." % [Content.UPGRADES[was].name, run.cash - cash0]
			main.fx.burst(main.fx.local(felt_view.key_global(key)), 20, [P.CYAN, P.GOLD, P.CREAM])
			Sfx.play("chip_place")
		else:
			status_lbl.text = "Your %s is waiting: click a glowing spot to lay it. %s" % [Content.UPGRADES[run.shop.pending_upgrade].name, Content.place_hint(run.shop.pending_upgrade)]
			Sfx.play("click")
		return
	if selected_item >= 0:
		_place_selected(key)
		return
	var mine: Array = run.felt.chips_on(key).filter(func(c): return not c.is_bet())
	if mine.is_empty():
		return
	if mode == "move" and run.pick_up(mine[0].id):
		selected_item = run.inventory.size() - 1
		mode = "place"
		Sfx.play("chip_remove")
		refresh()
	elif mode == "refine":
		if run.can_refine(mine[0].id):
			refine_id = mine[0].id
			Sfx.play("click")
			refresh()
		else:
			status_lbl.text = "Refine needs a number chip at level %d+ with no refine yet, and the Cashier on." % Content.REFINE_LEVEL
	elif mode == "trade":
		var old: String = Content.CHIPS[mine[0].kind].name
		var nk: String = run.convert_chip(mine[0].id)
		if nk != "":
			felt_view.drop(key)
			main.fx.burst(main.fx.local(felt_view.key_global(key)), 16, [P.CYAN, P.GOLD, P.CREAM])
			Sfx.play("buy")
			main.profile.note_used(nk)
			refresh()
			_describe("Traded: %s -> %s" % [old, Content.CHIPS[nk].name], Content.CHIPS[nk].desc)
		else:
			status_lbl.text = "No trade: need $%d, and a related chip that fits that square." % Content.CONVERT_PRICE
	elif mode == "sell" and run.sell_chip(mine[0].id):
		main.fx.burst(main.fx.local(felt_view.key_global(key)), 12, [P.GOLD])
		Sfx.play("cash")


## Tonight's three tables as pips: paid ones filled gold, the next one ringed and pulsing, the
## boss a red star at the end.
func _draw_track() -> void:
	var c := night_track
	if main == null or main.run == null:
		return
	var plan: Array = main.run.night_plan()
	var cy: float = c.size.y / 2.0
	for i in range(plan.size()):
		var e: Dictionary = plan[i]
		var p := Vector2(7 + i * 14, cy)
		if i > 0:
			c.draw_rect(Rect2(p + Vector2(-9, 0), Vector2(4, 1)), Color(P.LINE, 0.6))
		var col: Color = P.DANGER if e.boss else P.GOLD
		if e.state == "cleared":
			c.draw_circle(p, 4.5, col, true, -1.0, false)
		else:
			c.draw_circle(p, 4.5, Color(col, 0.25), true, -1.0, false)
			c.draw_arc(p, 4.5, 0, TAU, 12, col, 1.0, false)
		if e.boss:   # the boss: a little star
			for k in range(5):
				var a: float = -PI / 2.0 + k * TAU / 5.0
				c.draw_line(p, p + Vector2(cos(a), sin(a)) * 3.5, P.CREAM, 1.0)
		if e.state == "next" or e.state == "now":
			var g: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
			c.draw_arc(p, 6.5, 0, TAU, 14, Color(P.GOLD, 0.5 + 0.5 * g), 1.0, false)

