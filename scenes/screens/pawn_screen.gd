extends Control
## The Pawn Shop: where Markers are earned and spent, in one place.
##   - the top bar: your Markers, progress to the next unlock you can buy, and the Feats that
##     would get you there
##   - UNLOCKS: chains of wheels, run modes and extras (each needs the one before it). Landscape
##     runs them left to right, portrait top to bottom.
##   - STYLES: a shelf per kind (cloths, wheel finishes, chips, balls, trails, lamps, decor) to
##     buy and wear (looks only)
##   - GOALS: every Feat, grouped, with what each pays and which unlock it would bring in reach

const P := preload("res://scenes/ui/palette.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")
const Art := preload("res://scenes/ui/art.gd")
const Profile := preload("res://core/profile.gd")
const Content := preload("res://core/content.gd")
const Feats := preload("res://core/feats.gd")
const Token := preload("res://scenes/ui/token_button.gd")
const Lounge := preload("res://scenes/ui/lounge.gd")

const TABS := [["unlocks", "UNLOCKS"], ["styles", "STYLES"], ["goals", "GOALS"]]
const LANE_W := 86.0
const TILE := 40.0
const ROW_H := 44.0
const TOP := 70.0
const BAND_H := 80.0      ## landscape: each chain sits in its own band
const LANE_TITLE_W := 92.0
var node := Vector2(30, 30)
var portrait := false
var lane_w := LANE_W
var row_h := ROW_H
var top := TOP
var sub_lbl: Label
var panel: Panel
var back_btn
## Icons for unlocks that aren't items (wheels, the feature, vendors, kits).
const ICON_FOR := {"fence": "hot", "rich": "cash", "big_stack": "stack", "golden_cage": "perk_house_credit",
	"long_nights": "night_owl", "lucky_bag": "ball:lucky", "sandbox": "perk_back_room"}

var main
var tab := "unlocks"
var tab_btns := {}
var bar_view: Control
var detail: RichTextLabel   ## amounts are coloured (P.amount_bbcode); set it with _say()
var unlocks_view: Control
var lines_view: Control
var nodes: Control
var goals_scroll: ScrollContainer
var goals_list: VBoxContainer
var catalogue := {}
var styles_view: Control
var style_preview: Control
var preview_cloth: Dictionary = {}
var preview_finish: Dictionary = {}
var preview_kind := ""   ## a chip skin / trail / lamp being previewed (cloth and finish show as felt + wheel)
var preview_id := ""
var style_kind := "cloth"   ## the STYLES tab's open shelf
const SHELF_SHORT := {"cloth": "CLOTH", "finish": "WHEEL", "chip_skin": "CHIPS", "ball_skin": "BALL", "trail": "TRAIL", "lamp": "LAMP", "decor": "DECOR", "lounge": "LOUNGE"}


func setup() -> void:
	P.place(P.label(self, "PAWN SHOP", P.FONT_BIG, P.GOLD), Vector2(16, 6))
	sub_lbl = P.label(self, "Markers buy what the house won't sell.", P.FONT_SMALL, P.DIM)
	P.place(sub_lbl, Vector2(176, 12))
	for t in TABS:
		var b := P.button(self, t[1], func():
			tab = t[0]
			Sfx.play("click")
			refresh(), Vector2(70, 16), P.FONT_SMALL)
		tab_btns[t[0]] = b
	bar_view = Control.new()
	bar_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(bar_view, Vector2(16, 28), Vector2(608, 22))
	bar_view.draw.connect(_draw_bar)
	add_child(bar_view)
	# UNLOCKS: the tree.
	unlocks_view = Control.new()
	unlocks_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(unlocks_view, Vector2.ZERO, Vector2(640, 296))
	add_child(unlocks_view)
	lines_view = Control.new()
	lines_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(lines_view, Vector2.ZERO, Vector2(640, 296))
	lines_view.draw.connect(_draw_lines)
	unlocks_view.add_child(lines_view)
	nodes = Control.new()
	nodes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(nodes, Vector2.ZERO, Vector2(640, 296))
	unlocks_view.add_child(nodes)
	# GOALS: the Feats, grouped.
	goals_scroll = ScrollContainer.new()
	P.place(goals_scroll, Vector2(16, 56), Vector2(608, 236))
	goals_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(goals_scroll)
	goals_list = VBoxContainer.new()
	goals_list.custom_minimum_size = Vector2(596, 0)
	goals_list.add_theme_constant_override("separation", 2)
	goals_scroll.add_child(goals_list)
	# STYLES: cloth and wheel-finish tiles.
	styles_view = Control.new()
	styles_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(styles_view)
	panel = Panel.new()
	P.place(panel, Vector2(104, 296), Vector2(520, 56))
	add_child(panel)
	style_preview = Control.new()
	style_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_preview.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	style_preview.draw.connect(_draw_preview)
	panel.add_child(style_preview)
	detail = P.rich(panel, P.CREAM)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(detail, Vector2(6, 4), Vector2(508, 48))
	back_btn = P.button(self, "Back", func(): main.show_screen("title"), Vector2(80, 22))
	P.place(back_btn, Vector2(16, 326))
	relayout(P.portrait)


## Portrait: narrower lanes with more room between rows, the Feats list two lines a row, and
## the detail panel above Back.
func relayout(tall: bool) -> void:
	portrait = tall
	node = Vector2(40, 40) if tall else Vector2(44, 44)
	lane_w = floor((P.base().x - 32.0) / 2.0) if tall else 85.0
	row_h = 68.0 if tall else 76.0
	top = 106.0 if tall else 82.0
	for i in range(TABS.size()):   # portrait: the tabs get their own row under the title
		if tall:
			P.place(tab_btns[TABS[i][0]], Vector2(16 + i * 112, 28), Vector2(104, 16))
		else:
			P.place(tab_btns[TABS[i][0]], Vector2(624 - (TABS.size() - i) * 74 + 4, 6), Vector2(70, 16))   # right edge on the bar's
	sub_lbl.visible = not tall
	P.place(sub_lbl, Vector2(176, 12))
	P.place(bar_view, Vector2(16, 48) if tall else Vector2(16, 28), Vector2(328, 36) if tall else Vector2(608, 22))
	for v in [unlocks_view, lines_view, nodes, styles_view]:
		P.place(v, Vector2.ZERO, Vector2(P.base().x, 520 if tall else 296))
	P.place(goals_scroll, Vector2(16, 90) if tall else Vector2(16, 56), Vector2(328, 428) if tall else Vector2(608, 236))
	goals_list.custom_minimum_size.x = 316 if tall else 596
	P.place(panel, Vector2(16, 524) if tall else Vector2(104, 296), Vector2(328, 80) if tall else Vector2(520, 56))
	var pv: float = panel.size.y - 8
	P.place(style_preview, Vector2(panel.size.x - pv - 4, 4), Vector2(pv, pv))
	P.place(detail, Vector2(6, 4), Vector2(panel.size.x - 12, panel.size.y - 8))
	if tall:
		detail.add_theme_font_override("normal_font", P.read_font())
		detail.add_theme_font_size_override("normal_font_size", P.read_size())
	else:
		detail.add_theme_font_size_override("normal_font_size", P.FONT_SMALL)
		detail.add_theme_font_override("normal_font", P.font())
	# BACK's bottom edge lines up with the detail panel's.
	var bk_h: float = back_btn.get_combined_minimum_size().y
	P.place(back_btn, Vector2(16, 612) if tall else Vector2(16, panel.position.y + panel.size.y - bk_h))
	if main != null and visible:
		refresh()


## Landscape: each chain is a row, left to right. Portrait: each chain is a column, top to bottom.
func _node_pos(lane: int, row: int, n: int) -> Vector2:
	if portrait:
		var total: float = n * lane_w
		return Vector2((P.base().x - total) / 2.0 + lane * lane_w + lane_w / 2.0, top + 14 + row * row_h)
	return Vector2(16 + LANE_TITLE_W + lane_w / 2.0 + row * lane_w, 55 + lane * BAND_H + 10 + node.y / 2.0)


## Feats not yet earned whose Markers would cover `need`, easiest first.
func _feats_for(need: int) -> Array:
	var out := []
	var sum := 0
	for id in Feats.FEATS:
		if id in main.profile.feats:
			continue
		out.append(id)
		sum += Feats.FEATS[id].reward
		if sum >= need or out.size() >= 3:
			break
	return out


func _feat_list(ids: Array) -> String:
	return ", ".join(ids.map(func(id): return "%s (+%d)" % [Feats.FEATS[id].name, Feats.FEATS[id].reward]))


func refresh() -> void:
	catalogue = {}
	for e in Profile.catalogue():
		catalogue[e.id] = e
	for k in tab_btns:
		tab_btns[k].accent = P.GOLD if k == tab else P.LINE.darkened(0.4)
		tab_btns[k].pulse = k == tab
	unlocks_view.visible = tab == "unlocks"
	goals_scroll.visible = tab == "goals"
	styles_view.visible = tab == "styles"
	style_preview.visible = tab == "styles"
	detail.size.x = panel.size.x - 12 - (style_preview.size.x + 6 if tab == "styles" else 0)
	if tab == "unlocks":
		_refresh_unlocks()
		_say("Every chip, House Rule and ball is in the Cage from your first run. Markers buy new wheels, run modes and extras here, each after the one before it.")
	elif tab == "styles":
		_refresh_styles()
		_say("Pick a shelf, then a look: cloths, wheels, chips, balls, trails, lamps and decor. Looks only: the game plays the same.")
	else:
		_refresh_goals()
		_say("Feats pay Markers the first time you pull them off. A gold arrow marks a Feat that would bring an unlock within reach.")
	bar_view.queue_redraw()


## Markers, progress to the next unlock, and the Feats that would pay for it.
func _draw_bar() -> void:
	if main == null:
		return
	var c := bar_view
	var prof = main.profile
	var r := Rect2(Vector2.ZERO, bar_view.size)
	c.draw_rect(r, P.PANEL)
	c.draw_rect(r, P.LINE.darkened(0.4), false, 1.0)
	Art.icon(c, "cash", Vector2(12, 11), 1)
	Art.text(c, P.font(), Vector2(24, 15), "MARKERS  %d" % prof.markers, 8, P.GOLD)
	var nu: Dictionary = prof.next_unlock()
	var k := 1.0
	var line := "Everything here is yours."
	if not nu.is_empty():
		k = clampf(float(prof.markers) / nu.cost, 0.0, 1.0)
		if prof.markers >= nu.cost:
			line = "%s is ready to buy (%d M)!" % [nu.name, nu.cost]
		else:
			var need: int = nu.cost - prof.markers
			line = "Next: %s. Earn %d more: %s" % [nu.name, need, _feat_list(_feats_for(need))]
	var bar := Rect2(110, 8, 90, 6)
	c.draw_rect(bar, P.PANEL_HI.darkened(0.1) if P.LIGHT else Color("#0c0705"))
	c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), P.GOLD.lerp(P.GOOD, k))
	c.draw_rect(bar, P.LINE.darkened(0.5), false, 1.0)
	var ls: int = P.label_size()
	var room: int = int((50 if portrait else 72) * 8 / ls)
	var shown := line if line.length() <= room else line.substr(0, room - 2) + ".."
	c.draw_string(P.font(), Vector2(8, 26 + ls / 2) if portrait else Vector2(210, 11 + ls / 2), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, P.CREAM)


func _refresh_unlocks() -> void:
	var prof = main.profile
	for c in nodes.get_children():
		c.queue_free()
	var lanes := Profile.tree()
	if portrait:
		lane_w = floor((P.base().x - 32.0) / maxf(2.0, lanes.size()))
	for li in range(lanes.size()):
		var lane: Dictionary = lanes[li]
		var head := P.label(nodes, lane.title, P.FONT_SMALL, P.DIM)
		if portrait:
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			P.place(head, Vector2(_node_pos(li, 0, lanes.size()).x - lane_w / 2.0, top - 19), Vector2(lane_w, 10))
		else:
			head.add_theme_color_override("font_color", P.GOLD)
			var by: float = 55.0 + li * BAND_H
			P.place(head, Vector2(26, by + 24), Vector2(LANE_TITLE_W - 12, 12))
			var got: int = lane.ids.filter(func(id): return prof.is_unlocked(id)).size()
			P.place(P.label(nodes, "%d / %d" % [got, lane.ids.size()], P.FONT_SMALL, P.GOOD if got == lane.ids.size() else P.DIM), Vector2(26, by + 40))
		head.clip_text = true
		for ri in range(lane.ids.size()):
			var id: String = lane.ids[ri]
			var e: Dictionary = catalogue[id]
			var owned: bool = prof.is_unlocked(id)
			var open: bool = prof.can_unlock(id)
			var tok = Token.new("" if e.category == "wheel" else ICON_FOR.get(id, "ball:" + id if e.category == "ball" else id), node)
			if e.category == "wheel":   # a little copy of the wheel itself: its pockets, colours and count
				tok.art = func(ci, c): board_wheel(ci, c, node.x / 2.0 - 3.0, id)
			tok.selected = owned
			tok.dim = not owned and not open
			tok.badge = "" if owned else "%dM" % e.cost
			tok.wobble = open and not owned and prof.markers >= e.cost   # you can buy this now: it bobs
			var at: Vector2 = _node_pos(li, ri, lanes.size()) - node / 2.0
			P.place(tok, at)
			nodes.add_child(tok)
			var nm := P.label(nodes, e.name, P.FONT_SMALL, P.CREAM if owned else (P.GOLD if open else P.DIM))
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.clip_text = true
			P.place(nm, Vector2(at.x + node.x / 2.0 - lane_w / 2.0 - 1, at.y + node.y + 1), Vector2(lane_w + 2, 9))
			tok.hover_target = func(_s):
				var req := Profile.requires(id)
				detail.size.x = panel.size.x - 12
				var state := "OWNED" if owned else ("%d Markers" % e.cost if open else "Needs %s first" % catalogue[req].name)
				var txt := "%s  [%s]  -  %s\n%s" % [e.name, "RUN MODE" if e.category == "starter" else e.category.to_upper(), state, e.desc]
				if e.category == "starter":
					txt += "\nPick it on the wheel screen before a run."
				if not owned and prof.markers < e.cost:
					txt += "\nEarn %d more Markers: %s" % [e.cost - prof.markers, _feat_list(_feats_for(e.cost - prof.markers))]
				_say(txt)
				var cd: Dictionary = InfoCard.for_id(id, state.to_upper())
				if not cd.is_empty():
					main.card_near(tok, cd)
			tok.hover_exit = main.hide_card
			tok.pressed.connect(_buy.bind(id))
	lines_view.queue_redraw()


func _refresh_goals() -> void:
	var prof = main.profile
	for c in goals_list.get_children():
		c.queue_free()
	var nu: Dictionary = prof.next_unlock()
	var need: int = maxi(0, nu.cost - prof.markers) if not nu.is_empty() else 0
	for g in Feats.GROUPS:
		var ids: Array = Feats.FEATS.keys().filter(func(id): return Feats.group_of(id) == g)
		if ids.is_empty():
			continue
		var got: int = ids.filter(func(id): return id in prof.feats).size()
		var pays := 0
		for id in ids:
			if not id in prof.feats:
				pays += Feats.FEATS[id].reward
		# Group header: name, progress bar, Markers still on offer.
		var head := Control.new()
		var gw: float = 316.0 if portrait else 596.0
		head.custom_minimum_size = Vector2(gw, 18)
		goals_list.add_child(head)
		P.place(P.label(head, g.to_upper(), P.FONT, P.GOLD if got == ids.size() else P.CREAM), Vector2(0, 5))
		P.place(P.label(head, "%d / %d" % [got, ids.size()], P.FONT_SMALL, P.GOOD if got == ids.size() else P.DIM), Vector2(110, 6))
		var bar := Control.new()
		var bw: float = 60.0 if portrait else 200.0
		P.place(bar, Vector2(160, 9), Vector2(bw, 5))
		var k: float = float(got) / ids.size()
		bar.draw.connect(func():
			bar.draw_rect(Rect2(0, 0, bw, 5), P.BLACK)
			bar.draw_rect(Rect2(0, 0, floor(bw * k), 5), P.GOLD if k >= 1.0 else P.GOOD.darkened(0.2)))
		head.add_child(bar)
		var left := P.label(head, ("%d Markers left to earn" % pays) if pays > 0 else "ALL EARNED", P.FONT_SMALL, P.GOLD if pays > 0 else P.GOOD)
		left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		P.place(left, Vector2(gw - 106, 6) if portrait else Vector2(400, 6), Vector2(106, 10) if portrait else Vector2(190, 10))
		left.clip_text = true
		for id in ids:
			var f: Dictionary = Feats.FEATS[id]
			var earned: bool = id in prof.feats
			var row := Panel.new()
			row.custom_minimum_size = Vector2(gw, 30 if portrait else 20)
			row.add_theme_stylebox_override("panel", P.box(P.PANEL_HI if earned else P.PANEL, P.GOLD if earned else P.LINE.darkened(0.6), 1))
			goals_list.add_child(row)
			var mark := Control.new()
			P.place(mark, Vector2(4, 2), Vector2(16, 16))
			mark.draw.connect(func():
				if earned:
					Art.chip(mark, Vector2(8, 8), 6.0, P.GOLD)
				else:
					mark.draw_circle(Vector2(8, 8), 6.0, P.DIM.darkened(0.5), false, 1.0, false))
			row.add_child(mark)
			P.place(P.label(row, f.name.to_upper(), P.FONT_SMALL, P.GOLD if earned else P.CREAM), Vector2(24, 5))
			var d := P.label(row, f.desc, P.FONT_SMALL, P.CREAM if earned else P.DIM)
			d.clip_text = true
			if not portrait and P.font().get_string_size(f.desc, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x > 300.0:
				d.add_theme_font_size_override("font_size", 8)   # a long one: smaller, not cut
			P.place(d, Vector2(24, 17) if portrait else Vector2(176, 5), Vector2(gw - 30, 10) if portrait else Vector2(300, 10))
			var tag := ""
			var tag_col: Color = P.DIM
			if earned:
				tag = "EARNED"
				tag_col = P.GOOD
			elif need > 0 and f.reward >= need:
				tag = "> %s" % nu.name.to_upper()
				tag_col = P.GOLD
			var tl := P.label(row, tag, P.FONT_SMALL, tag_col)
			tl.clip_text = true
			P.place(tl, Vector2(gw - 126, 4) if portrait else Vector2(480, 5), Vector2(80, 10))
			var rw := P.label(row, "+%dM" % f.reward, P.FONT_SMALL, P.GOOD if earned else P.GOLD)
			rw.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			P.place(rw, Vector2(gw - 44, 4) if portrait else Vector2(552, 5), Vector2(38, 10))
			row.mouse_entered.connect(func():
				_say("%s  (+%d Markers)%s\n%s" % [f.name, f.reward, "  -  earned" if earned else "", f.desc]))


func _draw_lines() -> void:
	if main == null:
		return
	var lanes := Profile.tree()
	if not portrait:   # a band per chain, its name on the left
		for li in range(lanes.size()):
			var band := Rect2(16, 55 + li * BAND_H, P.base().x - 32.0, BAND_H - 5)
			Art.rbox(lines_view, band, Color(P.PANEL, 0.82), P.LINE.darkened(0.55), 4)
			lines_view.draw_rect(Rect2(band.position + Vector2(LANE_TITLE_W - 6, 10), Vector2(1, band.size.y - 20)), P.LINE.darkened(0.55))
	for li in range(lanes.size()):
		var ids: Array = lanes[li].ids
		for ri in range(1, ids.size()):
			var a := _node_pos(li, ri - 1, lanes.size()) + (Vector2(0, node.y / 2.0 + 10) if portrait else Vector2(node.x / 2.0 + 2, 0))
			var b := _node_pos(li, ri, lanes.size()) - (Vector2(0, node.y / 2.0) if portrait else Vector2(node.x / 2.0 + 2, 0))
			var lit: bool = main.profile.is_unlocked(ids[ri - 1])
			lines_view.draw_line(a, b, P.GOLD if lit else P.LINE.darkened(0.4), 1.0)


## A small drawing of wheel `wid`: its real pockets in their real colours round a wooden bowl,
## in the equipped wheel finish. Each wheel reads differently (the Mini's 13, the Carousel's
## four-colour eighths, the American's three zeros).
static func board_wheel(ci: CanvasItem, c: Vector2, rad: float, wid: String) -> void:
	var b = preload("res://core/board.gd").new(wid)
	var wood := Color(P.finish.get("wood", P.WOOD.to_html()))
	var dark := Color(P.finish.get("dark", P.WOOD_DARK.to_html()))
	ci.draw_circle(c, rad + 1, dark, true, -1.0, false)
	ci.draw_circle(c, rad, wood, true, -1.0, false)
	var n: int = b.order.size()
	for i in range(n):
		var a0: float = -PI / 2.0 + i * TAU / n
		var a1: float = a0 + TAU / n
		var pts := PackedVector2Array()
		for a in [a0, a1]:
			pts.append(c + Vector2(cos(a), sin(a)) * rad * 0.92)
		for a in [a1, a0]:
			pts.append(c + Vector2(cos(a), sin(a)) * rad * 0.52)
		ci.draw_colored_polygon(pts, P.pocket_of(b, b.order[i]))
	ci.draw_circle(c, rad * 0.5, dark, true, -1.0, false)
	ci.draw_circle(c, rad * 0.38, wood, true, -1.0, false)
	ci.draw_circle(c, 1.5, Color(P.finish.get("turret", P.GOLD.to_html())), true, -1.0, false)


# --- STYLES --------------------------------------------------------------------------------------

func _refresh_styles() -> void:
	for c in styles_view.get_children():
		c.queue_free()
	preview_cloth = P.cloth
	preview_finish = P.finish
	preview_kind = "" if style_kind in ["cloth", "finish"] else style_kind
	preview_id = str(main.profile.settings.get(style_kind, "")) if not Content.MULTI_STYLES.has(style_kind) else ""
	var prof = main.profile
	# The shelves: one button per kind, with how many you own; a pulse where Markers would buy one.
	var kinds: Array = Content.STYLE_KINDS
	var shelf_w: float = 96.0
	for ki in range(kinds.size()):
		var kind: String = kinds[ki][0]
		var table: Dictionary = Content.style_table(kind)
		var have: int = table.keys().filter(func(id): return prof.is_unlocked(id)).size()
		var can_buy: bool = table.keys().any(func(id): return not prof.is_unlocked(id) and table[id].has("unlock") and prof.markers >= int(table[id].unlock))
		var title: String = SHELF_SHORT.get(kind, kinds[ki][1]) if portrait else kinds[ki][1]
		var b := P.button(styles_view, "%s %d/%d" % [title, have, table.size()], _shelf.bind(kind), Vector2(0, 16), P.FONT_SMALL)
		b.clip_text = true
		b.accent = P.GOLD if kind == style_kind else P.LINE.darkened(0.4)
		b.pulse = kind == style_kind or can_buy
		if portrait:   # two rows of shelf buttons over the grid
			var per: int = 4
			var col: int = ki % 4
			var bw: float = (P.base().x - 32.0 - (per - 1) * 4.0) / per
			P.place(b, Vector2(16 + col * (bw + 4.0), top - 14 + (ki / 4) * 20), Vector2(bw, 16))
		else:
			P.place(b, Vector2(16, top - 26 + ki * 29), Vector2(shelf_w + 30, 25))
	# The open shelf: every item as a tile, wrapping onto more lines.
	var table: Dictionary = Content.style_table(style_kind)
	# Collection skins are earned in the Casebook, not sold: they only join the shelf once they're yours.
	var ids: Array = [""] + table.keys().filter(func(id): return not table[id].has("family") or prof.is_unlocked(id))
	var x0: float = 16.0 if portrait else 16.0 + shelf_w + 30 + 12
	var y0: float = top + 32 if portrait else top - 26
	var avail: float = (P.base().x - 16.0) - x0
	var t_: float = TILE
	var gap: float = 10.0
	var per_line: int = maxi(1, int((avail + gap) / (t_ + gap)))
	if not portrait:   # the biggest tiles the whole shelf fits at
		for big in [64.0, 54.0, 46.0]:
			var n: int = maxi(1, int((avail + 14.0) / (big + 14.0)))
			if ceilf(float(ids.size()) / n) * (big + 16.0) <= 286.0 - y0:
				t_ = big
				gap = 14.0
				per_line = n
				break
	for i in range(ids.size()):
		var id: String = ids[i]
		var at := Vector2(x0 + (i % per_line) * (t_ + gap), y0 + (i / per_line) * (t_ + 16.0))
		var b := Button.new()
		b.flat = true
		b.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		b.focus_mode = Control.FOCUS_NONE
		P.place(b, at, Vector2(t_, t_))
		styles_view.add_child(b)
		b.draw.connect(_draw_tile.bind(b, style_kind, id))
		var nm := P.label(styles_view, ("NONE" if Content.MULTI_STYLES.has(style_kind) else "HOUSE") if id == "" else str(table[id].get("short", _short_name(style_kind, str(table[id].name)))), P.FONT_SMALL, P.DIM)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.clip_text = true
		P.place(nm, at + Vector2(-gap / 2.0, t_ + 2), Vector2(t_ + gap, 9))
		b.mouse_entered.connect(_style_hover.bind(style_kind, id))
		b.pressed.connect(_style_click.bind(style_kind, id))
	style_preview.queue_redraw()


## A tile's caption: the word that tells it apart ("Midnight Cloth" -> MIDNIGHT, "Potted Fern" -> FERN).
static func _short_name(kind: String, name: String) -> String:
	var words: PackedStringArray = name.replace("-", " ").split(" ")
	var drop := ["Cloth", "Wheel", "Chips", "Trail", "Lamp", "Ball"]
	var keep: Array = Array(words).filter(func(w): return w not in drop)
	if keep.is_empty():
		keep = Array(words)
	return str(keep[-1] if kind in ["decor", "lounge"] else keep[0]).to_upper()


func _shelf(kind: String) -> void:
	style_kind = kind
	Sfx.play("click")
	refresh()


func _style_hover(kind: String, id: String) -> void:
	var prof = main.profile
	var table: Dictionary = Content.style_table(kind)
	if kind == "cloth":
		preview_cloth = table.get(id, {})
		preview_kind = ""
	elif kind == "finish":
		preview_finish = table.get(id, {})
		preview_kind = ""
	else:
		preview_kind = kind
		preview_id = id
	style_preview.queue_redraw()
	if id == "":
		if kind == "decor":
			_say("Clear the table: every decoration goes back in the box.")
			return
		if kind == "lounge":
			_say("Clear the room: the lounge goes back to bare walls.")
			return
		_say("House look: the game's own %s." % Content.STYLE_KINDS.filter(func(k): return k[0] == kind)[0][1].to_lower())
		return
	var e: Dictionary = table[id]
	var state: String = "WEARING" if str(prof.settings.get(kind, "")) == id else ("OWNED - click to wear" if prof.is_unlocked(id) else ("EARNED IN THE CASEBOOK" if e.has("family") else "%d Markers" % e.unlock))
	if kind == "decor":
		state = ("ON THE TABLE - click to take it off" if id in prof.decor() else ("OWNED - click to set it on the table (up to %d)" % Content.DECOR_MAX if prof.is_unlocked(id) else "%d Markers" % e.unlock))
	elif kind == "lounge":
		state = ("IN THE ROOM - click to take it out" if id in prof.lounge() else ("OWNED - click to put it in the title room" if prof.is_unlocked(id) else "%d Markers" % e.unlock))
	_say("%s  [%s]\n%s" % [e.name, state, e.desc])


func _style_click(kind: String, id: String) -> void:
	var prof = main.profile
	if id != "" and not prof.is_unlocked(id) and Content.style_table(kind)[id].has("family"):
		_say("Not for sale: complete %s in the Casebook's collection to earn it." % Content.style_table(kind)[id].family)
		Sfx.play("click")
		return
	if id != "" and not prof.is_unlocked(id):
		var cost: int = Content.style_table(kind)[id].unlock
		if not prof.buy_unlock(id):
			_say("Not enough Markers yet: %d more." % (cost - prof.markers))
			Sfx.play("click")
			return
		Sfx.play("unlock")
		main.fx.burst(main.fx.get_local_mouse_position(), 24, [P.GOLD, P.CREAM], 120.0)
	else:
		Sfx.play("click")
	prof.equip_style(kind, id)
	main.apply_styles()
	main.save_profile()
	refresh()
	_style_hover(kind, id)


## A tile: cloth (its weave and trim), a wheel in its finish, four chips, a trailing ball or a lamp.
func _draw_tile(b: Button, kind: String, id: String) -> void:
	var prof = main.profile
	var r := Rect2(Vector2.ZERO, b.size)
	var worn: bool = (id in prof.worn(kind) or (id == "" and prof.worn(kind).is_empty())) if Content.MULTI_STYLES.has(kind) else str(prof.settings.get(kind, "")) == id
	var owned: bool = id == "" or prof.is_unlocked(id)
	_style_art(b, r, kind, id)
	if not owned:
		b.draw_rect(r.grow(-2), Color(0, 0, 0, 0.45))
		var cost: int = Content.style_table(kind)[id].unlock
		var t := "%dM" % cost
		var w := P.font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x   # (a price tag: a fixed 8px mark)
		Art.rbox(b, Rect2(r.size.x - w - 4, 0, w + 4, 9), P.RED, Color(0, 0, 0, 0), 2)
		b.draw_string(P.font(), Vector2(r.size.x - w - 2, 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.CREAM)
		if prof.markers >= cost:   # you can buy it now: a breathing gold dot
			var g: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
			b.draw_circle(Vector2(4, 4), 2.0 + g, Color(P.GOLD, 0.5 + 0.5 * g), true, -1.0, false)
	Art.rbox(b, r, Color(0, 0, 0, 0), P.GOLD if worn else (P.LINE.darkened(0.3) if owned else P.LINE.darkened(0.6)), 3, 2 if worn else 1)
	if worn and id != "":   # the one you're wearing
		var tag := "ON" if Content.MULTI_STYLES.has(kind) else "WORN"
		var tw := P.font().get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		Art.rbox(b, Rect2((r.size.x - tw) / 2.0 - 2, r.size.y - 9, tw + 4, 9), P.GOLD, Color(0, 0, 0, 0), 2)
		b.draw_string(P.font(), Vector2((r.size.x - tw) / 2.0, r.size.y - 2), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.BLACK)


## The picture for one style in `r`.
func _style_art(ci: CanvasItem, r: Rect2, kind: String, id: String) -> void:
	var e: Dictionary = Content.style_table(kind).get(id, {})
	match kind:
		"cloth":
			_swatch(ci, r.grow(-2), e if not e.is_empty() else {"felt": "#0f5233", "trim": "#f2c14e"})
		"finish":
			_mini_wheel(ci, r.get_center(), r.size.x / 2.0 - 3.0, e)
		"chip_skin":
			ci.draw_rect(r.grow(-2), Color("#1a120e"))
			var cols: Array = e.get("cols", [P.CREAM.to_html(), P.RED.to_html(), "#1c7ed6", "#2f9e44"])
			var rad: float = r.size.x * 0.17
			for k in range(4):
				var cc := r.position + Vector2(r.size.x * (0.3 + 0.4 * (k % 2)), r.size.y * (0.3 + 0.4 * (k / 2)))
				Art.chip(ci, cc, rad, Color(cols[k]))
		"trail":
			ci.draw_rect(r.grow(-2), Color("#120c08"))
			var tc := str(e.get("col", "#f4ead5"))
			var bp := r.position + Vector2(r.size.x * 0.72, r.size.y * 0.42)
			for k in range(6):
				var col: Color = Color.from_hsv(k / 6.0, 0.7, 1.0) if tc == "rainbow" else Color(tc)
				ci.draw_circle(bp - Vector2(4 + k * r.size.x * 0.09, -k * 1.2), maxf(0.8, 2.6 - k * 0.35), Color(col, 0.85 - k * 0.12), true, -1.0, false)
			Art.ball(ci, bp, r.size.x * 0.12, "ivory")
		"decor":
			_decor_tile(ci, r, id)
		"lounge":   # the piece in a dim corner of the room, scaled to fit
			ci.draw_rect(r.grow(-2), Color("#140c0a"))
			ci.draw_rect(Rect2(r.position + Vector2(2, r.size.y * 0.8), Vector2(r.size.x - 4, r.size.y * 0.2 - 2)), Color("#2a1a12"))
			if id != "":
				var ext: Vector2 = Lounge.SIZE.get(id, Vector2(40, 40))   # the piece's extent, in its units
				var u: float = minf((r.size.x - 6.0) / ext.x, (r.size.y - 8.0) / ext.y)
				var foot := Vector2(r.get_center().x, r.position.y + 3) if id == "chandelier" else Vector2(r.get_center().x, r.end.y - 4)
				Lounge.draw(ci, id, foot.round(), u, Time.get_ticks_msec() / 1000.0)
		"ball_skin":   # the ball sitting in a pocket of a dark wheel
			ci.draw_rect(r.grow(-2), Color("#120c08"))
			var bc: Vector2 = r.get_center()
			ci.draw_arc(bc, r.size.x * 0.36, 0, TAU, 24, Color("#5a3a1e"), maxf(1.0, r.size.x * 0.08), false)
			Art.ball(ci, bc, r.size.x * 0.2, "ivory", "", 0.0, e)
		"lamp":
			ci.draw_rect(r.grow(-2), Color("#0a0606"))
			var shade := Color(e.get("shade", "#1f5a3a"))
			var light := Color(e.get("light", "#ffd180"))
			var cx: float = r.get_center().x
			var ty: float = r.position.y + r.size.y * 0.25
			ci.draw_line(Vector2(cx, r.position.y + 2), Vector2(cx, ty), Color("#2a1a10"), 1.0)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 3, ty), Vector2(cx + 3, ty),
				Vector2(cx + r.size.x * 0.28, ty + r.size.y * 0.22), Vector2(cx - r.size.x * 0.28, ty + r.size.y * 0.22)]), shade)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - r.size.x * 0.26, ty + r.size.y * 0.22), Vector2(cx + r.size.x * 0.26, ty + r.size.y * 0.22),
				Vector2(cx + r.size.x * 0.42, r.end.y - 3), Vector2(cx - r.size.x * 0.42, r.end.y - 3)]), Color(light, 0.25))


func _decor_tile(ci: CanvasItem, r: Rect2, id: String) -> void:
	ci.draw_rect(r.grow(-2), Color("#1a120e"))
	ci.draw_rect(Rect2(r.position + Vector2(2, r.size.y * 0.72), Vector2(r.size.x - 4, r.size.y * 0.28 - 2)), Color("#5a3a1e"))   # a bit of rail
	if id == "":
		return
	Art.decor(ci, id, r.get_center() - Vector2(0, r.size.y * 0.06), maxf(1.0, floor(r.size.x / 14.0)), Time.get_ticks_msec() / 1000.0)


func _swatch(ci: CanvasItem, r: Rect2, cl: Dictionary) -> void:
	var felt := Color(cl.get("felt", "#0f5233"))
	ci.draw_rect(r, felt)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), felt.lightened(0.1))
	var wv: String = cl.get("weave", "plain")
	if wv != "plain":
		ci.draw_texture_rect(preload("res://scenes/ui/felt_view.gd")._weave_tile(wv), r.grow(-2), true, Color(felt.lightened(0.5), 0.25))
	var trim := Color(cl.get("trim", "#f2c14e"), 0.7)
	ci.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.5, 0), Vector2(1, r.size.y)), trim)
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.5), Vector2(r.size.x, 1)), trim)


func _mini_wheel(ci: CanvasItem, c: Vector2, rad: float, fi: Dictionary) -> void:
	var wood := Color(fi.get("wood", P.WOOD.to_html()))
	var dark := Color(fi.get("dark", P.WOOD_DARK.to_html()))
	var tur := Color(fi.get("turret", P.GOLD.to_html()))
	ci.draw_circle(c, rad + 1, dark, true, -1.0, false)
	ci.draw_circle(c, rad, wood, true, -1.0, false)
	for k in range(12):
		var a0: float = k * TAU / 12.0
		var col: Color = P.RED if k % 2 == 0 else P.BLACK
		var pts := PackedVector2Array([c + Vector2(cos(a0), sin(a0)) * rad * 0.55, c + Vector2(cos(a0), sin(a0)) * rad * 0.9,
			c + Vector2(cos(a0 + TAU / 12.0), sin(a0 + TAU / 12.0)) * rad * 0.9, c + Vector2(cos(a0 + TAU / 12.0), sin(a0 + TAU / 12.0)) * rad * 0.55])
		ci.draw_colored_polygon(pts, col)
	ci.draw_circle(c, rad * 0.5, dark, true, -1.0, false)
	ci.draw_circle(c, rad * 0.4, wood, true, -1.0, false)
	for k in range(4):
		var a: float = k * PI / 2.0 + 0.3
		ci.draw_line(c, c + Vector2(cos(a), sin(a)) * rad * 0.38, tur.darkened(0.2), 1.0)
	ci.draw_circle(c, 2.0, tur, true, -1.0, false)


## The detail panel's preview: a corner of felt under a wheel, in the hovered (or worn) styles;
## or, for chips, trails and lamps, the hovered one large.
func _draw_preview() -> void:
	var s: Vector2 = style_preview.size
	if preview_kind != "":
		_style_art(style_preview, Rect2(Vector2.ZERO, s), preview_kind, preview_id)
		return
	_swatch(style_preview, Rect2(Vector2.ZERO, s), preview_cloth if not preview_cloth.is_empty() else {"felt": "#0f5233", "trim": "#f2c14e"})
	_mini_wheel(style_preview, s / 2.0, s.x * 0.36, preview_finish)


func _buy(id: String) -> void:
	var prof = main.profile
	if prof.buy_unlock(id):
		main.save_profile()
		Sfx.play("unlock")
		main.fx.stamp("UNLOCKED", P.GOLD, 1.0)
		main.fx.burst(main.fx.get_local_mouse_position(), 30, [P.GOLD, P.CREAM, P.GOOD], 150.0)
		refresh()
	elif prof.is_unlocked(id):
		_say("Already yours.")
	elif not prof.can_unlock(id):
		_say("Unlock %s first: it's the one above this in the lane." % catalogue[Profile.requires(id)].name)
	else:
		var need: int = catalogue[id].cost - prof.markers
		_say("Not enough Markers yet: %d more. %s" % [need, _feat_list(_feats_for(need))])
		Sfx.play("click")


func _process(_delta: float) -> void:
	# The decorations move (the cat waves, the fish swims): keep their tiles and the preview live.
	if visible and tab == "styles":
		style_preview.queue_redraw()
		for b in styles_view.get_children():
			if b is Button:
				b.queue_redraw()


## Put text in the detail panel, with money, multiplier and Take amounts coloured.
func _say(t: String) -> void:
	detail.text = P.amount_bbcode(t, P.CREAM)
