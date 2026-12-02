extends RefCounted
## The table screen's overlays and quick edits, split out of table_screen.gd:
##   - the free pick-1-of-3 chip panel at the start of every table
##   - the touch long-press bet menu, and the quick edits it shares with Shift/Ctrl/Alt-click
##   - the guides' first-time tips for the table's systems
## `t` is the table screen.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")
const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const RunState := preload("res://core/run_state.gd")
const Token := preload("res://scenes/ui/token_button.gd")
const Preview := preload("res://core/preview.gd")
const Story := preload("res://core/story.gd")

var t   ## the table screen
var offer_panel: Panel = null   ## the free pick-1-of-3 chip at the start of each table
var offer_key := ""
var bet_menu: Control = null     ## touch: the long-press edit menu


func _init(table) -> void:
	t = table


## The guides explain each new system the first time it turns up (one at a time).
func first_time_tips(run) -> void:
	if t.main.dialogue.is_open() or t.spinning or t.main.tutorial_on():
		return
	var td: Dictionary = run.table
	# The guides' lessons, the first time each thing turns up (one at a time).
	for ls in [["free_chip", not run.table_offer.is_empty()], ["enforcer", td.get("boss", false)],
			["jobs", td.get("objective", "") != "" or td.get("condition", "") != ""],
			["call_bets", run.has_feature("call_bets")], ["house_rules", not run.felt.house_rules.is_empty()],
			["clusters", run.felt.perm_chips().any(func(c): return Content.CHIPS.get(c.kind, {}).has("region") or Content.CHIPS.get(c.kind, {}).get("trigger", {}).get("per_chip", false))]]:
		if ls[1] and t.main.lesson(ls[0]):
			return
	for pair in [["free_chip", not run.table_offer.is_empty()], ["job", td.get("objective", "") != ""],
			["condition", td.get("condition", "") != ""], ["odds", run.night == 0 and run.table_offer.is_empty()]]:
		if pair[1] and Story.TIPS[pair[0]].id not in t.main.profile.seen_beats:
			t.main.tip(pair[0], true)
			return


## The free special chip waiting at the start of every table: three to choose from, over the
## score panel so the felt stays visible for hover previews.
## The free-chip panel sits over the score panel, wherever that is.
func relayout() -> void:
	offer_key = ""
	if t.main != null and t.main.run != null:
		refresh_offer(t.main.run)


func refresh_offer(run) -> void:
	var key: String = "" if run.table_offer.is_empty() else "%s|%s" % [t.table_key, str(run.table_offer.map(func(o): return o.id))]
	if key == offer_key:
		return
	offer_key = key
	if offer_panel != null:
		offer_panel.queue_free()
		offer_panel = null
	if key == "":
		return
	offer_panel = Panel.new()
	Art.card_panel(offer_panel, P.GOLD)
	P.place(offer_panel, t.offer_rect().position, t.offer_rect().size)
	t.add_child(offer_panel)
	var title := P.label(offer_panel, "ON THE HOUSE: A FREE CHIP", P.FONT, P.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pw: float = offer_panel.size.x
	var ph: float = offer_panel.size.y
	P.place(title, Vector2(0, 8), Vector2(pw, 12))
	var tall: bool = P.portrait
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10 if tall else 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	# Free chips are taken by dragging one into the TAKE box (a tap only shows its card).
	P.place(row, Vector2(0, 22 if tall else 26), Vector2(pw if tall else pw - 100, 80))
	offer_panel.add_child(row)
	var takes := {}
	var tb := Control.new()
	if tall:
		P.place(tb, Vector2(8, ph - 30), Vector2(pw - 88, 26))
	else:
		P.place(tb, Vector2(pw - 100, 26), Vector2(90, ph - 54))
	tb.draw.connect(func():
		var r := Rect2(Vector2.ZERO, tb.size)
		var glow: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 160.0)
		Art.rbox(tb, r, Color(0.05, 0.04, 0.03, 0.85), Color(P.GOOD, glow), 4, 1)
		var lines := ["DRAG ONE HERE TO TAKE IT"] if tall else ["DRAG ONE", "HERE TO", "TAKE IT"]
		for k in range(lines.size()):
			Art.text(tb, P.font(), Vector2(r.size.x / 2.0, r.size.y / 2.0 + 4 + (k - (lines.size() - 1) / 2.0) * 11), lines[k], 8, P.GOOD.lerp(P.CREAM, 0.4), true))
	tb.set_drag_forwarding(Callable(), func(_at, data): return data is Dictionary and data.has("offer") and takes.has(int(data.offer)),
		func(_at, data): takes[int(data.offer)].call())
	var tick := Timer.new()
	tick.wait_time = 1.0 / 15.0
	tick.autostart = true
	tick.timeout.connect(tb.queue_redraw)
	tb.add_child(tick)
	offer_panel.add_child(tb)
	for i in range(run.table_offer.size()):
		var o: Dictionary = run.table_offer[i]
		var spec: Dictionary = Content.CHIPS[o.id]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.custom_minimum_size = Vector2(90, 0)
		row.add_child(col)
		var h := P.label(col, Content.DIRECTIONS[o.dir].to_upper(), P.FONT_SMALL, P.CYAN)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var tok = Token.new(o.id, Vector2(46, 46))
		tok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tok.rarity = Content.rarity_of(o.id)
		tok.hover_target = func(_s):
			t._status("%s: %s" % [spec.name, spec.desc])
			t.felt_view.preview = {}
			if Preview.absolute_trigger(o.id):
				for p in Preview.pays_on(run.felt, o.id, Preview.rep_key(run.felt, o.id)):
					t.felt_view.preview[Board.straight_key(p)] = P.CYAN
			t.felt_view.queue_redraw()
			t.main.card_near(tok, InfoCard.for_offer(o.id, "FREE CHIP  " + Content.DIRECTIONS[o.dir].to_upper(), "Free: drag it into the TAKE box, then place it on the felt."))
		tok.hover_exit = func():
			t.main.hide_card()
			t.felt_view.preview = {}
			t.felt_view.queue_redraw()
		tok.pressed.connect(func(): tok.hover_target.call(tok))   # a tap reads it; dragging it to TAKE takes it
		tok.drag_data = {"offer": i}
		takes[i] = func():
			t.main.hide_card()
			if run.take_table_offer(i):
				t.main.profile.note_seen(o.id)
				t.main.profile.note_used(o.id)
				t.selected_item = run.inventory.size() - 1
				t.felt_view.preview = {}
				Sfx.play("buy")
				t.main.fx.burst(t.main.fx.local(tok.get_global_transform() * (tok.size / 2.0)), 24, [P.GOLD, P.CREAM, P.CYAN], 120.0)
				t.refresh()
				t._status("%s is in your rack: now put it on the felt." % spec.name)
		col.add_child(tok)
		var n := P.label(col, spec.name, P.FONT_SMALL, P.CREAM)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(90, 0)
	var sub := P.label(offer_panel, "A free chip at every table.", P.FONT_SMALL, P.DIM)
	P.place(sub, Vector2(8, ph - 20))
	sub.visible = false   # (the TAKE box says what to do)
	var sk := P.button(offer_panel, "No thanks", func():
		run.skip_table_offer()
		Sfx.play("click")
		t.refresh(), Vector2(64, 16), P.FONT_SMALL)
	P.place(sk, Vector2(pw - 72, ph - 22))


func edit_take_back(key: String) -> void:
	if t.main.run.take_back(key):
		t.bet_history = t.bet_history.filter(func(h): return h.key != key)
		t._chips_home(key)
		Sfx.play("refund")


func edit_minus(key: String) -> void:
	if t.main.run.unbet(key, t.bet_size) > 0:
		t.bet_history = t.bet_history.filter(func(h): return h.key != key)
		t._chips_home(key)
		Sfx.play("refund")


func edit_clear_area(key: String) -> void:
	var run = t.main.run
	var region: Array = run.felt.board.bet(key).numbers
	var n := 0
	for c in run.felt.chips.duplicate():
		if c.is_bet() and not t.pinned.has(c.bet) and run.felt.board.bet(c.bet).numbers.all(func(x): return x in region):
			t._chips_home(c.bet)
			n += run.take_back(c.bet) as int
	if n > 0:
		Sfx.play("clear_all")
		t._status("Cleared %d bet%s inside %s." % [n, "" if n == 1 else "s", t.felt_view.describe(key).split("  ")[0]])


func edit_pin(key: String) -> void:
	if t.main.run.felt.chips_on(key).any(func(c): return c.is_bet()):
		if t.pinned.has(key):
			t.pinned.erase(key)
		else:
			t.pinned[key] = true
		t.felt_view.pinned = t.pinned
		t.felt_view.queue_redraw()
		Sfx.play("click")
		t._status("Pinned: Clear keeps this bet." if t.pinned.has(key) else "Unpinned.")


## Touch: a long press on a square opens its edits (the mouse uses right-click / Shift / Ctrl / Alt).
## Hold a number (phones have no hover): what the layout as it stands would score if the ball
## landed there, and the spots that would pay light up.
func show_landing(key: String) -> void:
	var felt = t.main.run.felt
	Preview.fill_spins(felt, 60000)
	var f: Dictionary = Preview.fires_at(felt, Board.straight_number(key))
	var at: Vector2 = t.main.fx.local(t.felt_view.key_global(key))
	var txt: String = "LANDS HERE: +%s" % P.num(f.take) if f.take > 0.0 else "LANDS HERE: NOTHING"
	if int(f.get("cash", 0)) > 0:
		txt += "  +$%d" % int(f.cash)
	t.main.fx.pop_text(at - Vector2(0, 16), txt, P.GOLD if f.take > 0.0 else P.DIM, 1.6)
	for k in f.keys:
		t.felt_view.flash(k, 0.7)


## The card for a square: every permanent chip on it (a stack lists them all), or what it is.
func _inspect(key: String) -> void:
	var run = t.main.run
	var perms: Array = run.felt.chips_on(key).filter(func(c): return not c.is_bet())
	var d: Dictionary = InfoCard.for_square(perms, run) if not perms.is_empty() \
		else InfoCard.for_text(run.felt.board.label(Board.straight_number(key)) if Board.is_straight(key) else key, "", t.felt_view.describe(key))
	t.main.card_at_felt(t.felt_view, key, d)


func on_bet_held(key: String) -> void:
	var run = t.main.run
	if t.spinning or run.phase != RunState.Phase.TABLE or t.main.dialogue.is_open():
		return
	close_bet_menu()
	if Board.is_straight(key):
		show_landing(key)
	var has_bet: bool = run.felt.chips_on(key).any(func(c): return c.is_bet())
	var outside: bool = not Board.is_straight(key)
	var has_fresh: bool = run.felt.chips_on(key).any(func(c): return not c.is_bet() and run.is_fresh(c.id))
	# Splits and corners are thin lines on a phone: holding a number lists the ones it's part of.
	var lines := line_bets(key) if Board.is_straight(key) and t.main.touch_mode else []
	if not has_bet and not outside and not has_fresh and lines.is_empty():
		# Nothing to edit: a long press inspects instead (phones have no hover).
		_inspect(key)
		t.main.buzz("tick")
		return
	bet_menu = Control.new()
	bet_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bet_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	bet_menu.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close_bet_menu())
	t.add_child(bet_menu)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var items := []
	if has_bet:
		items.append(["Take back", func(): edit_take_back(key)])
		items.append(["-%d chip%s" % [t.bet_size, "" if t.bet_size == 1 else "s"], func(): edit_minus(key)])
		items.append(["Unpin" if t.pinned.has(key) else "Pin", func(): edit_pin(key)])
	if outside:
		items.append(["Clear inside", func(): edit_clear_area(key)])
	if has_fresh:
		items.append(["Pick up chip", func(): t.unplace_at(key)])
	# Every square can be read on a touch screen: all your chips on it, or what it is.
	items.append(["Inspect", func(): _inspect(key)])
	if not lines.is_empty():
		for lk in lines:
			items.append(["Bet " + line_name(lk), func(): t.felt_view.bet_clicked.emit(lk, MOUSE_BUTTON_LEFT)])
	var bg := Panel.new()
	Art.card_panel(bg, P.GOLD)
	var at: Vector2 = t.felt_view.position + t.felt_view.key_center(key)
	var mw: float = 112.0 if not lines.is_empty() else 84.0
	var sz := Vector2(mw, items.size() * 20 + 6)
	at = Vector2(clampf(at.x - sz.x / 2.0, 4, P.W - 4 - sz.x), clampf(at.y + 10, 4, P.H - 4 - sz.y))
	P.place(bg, at, sz)
	bet_menu.add_child(bg)
	P.place(box, Vector2(3, 3))
	bg.add_child(box)
	for it in items:
		var cb: Callable = it[1]
		P.button(box, it[0], func():
			cb.call()
			close_bet_menu(), Vector2(mw - 6, 18), P.FONT_SMALL)
	Sfx.play("click")


## The splits and corners a number is part of that can take a bet now (for the line picker).
func line_bets(key: String) -> Array:
	var run = t.main.run
	var B = run.felt.board
	var n: int = Board.straight_number(key)
	var out := []
	for k in B.all_bet_keys():
		if B.bet(k).type in ["split", "corner"] and n in B.bet(k).numbers and run.can_bet_on(k):
			out.append(k)
	return out


## "SPLIT 17/20", "CORNER 16/17/19/20".
func line_name(k: String) -> String:
	var B = t.main.run.felt.board
	var names := []
	for n in B.bet(k).numbers:
		names.append(B.label(n))
	return "%s %s" % [B.bet(k).type.to_upper(), "/".join(names)]


func close_bet_menu() -> void:
	if bet_menu != null:
		bet_menu.queue_free()
		bet_menu = null
