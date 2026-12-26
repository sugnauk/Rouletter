extends Control
## The Casebook: everything you've found, read and played, in one place.
##   COLLECTION  every chip, felt upgrade, House Rule and Dealer perk, grouped by family, with
##               bars for seen / bought / unlocked. Locked items point at the Pawn Shop.
##   STORY       every story scene you've seen, by chapter, ready to replay.
##   HOW TO PLAY short guide pages; Uncle Wei and Auntie Mei can talk you through each one again.
##   TITLES      every win title a spin can earn, NICE! to LEGENDARY!!!!, and the ones you've reached.
##   RUNS        your recent runs and this week's weekly-challenge results.
## (Feats live in the Pawn Shop, next to the unlocks they pay for.)

const P := preload("res://scenes/ui/palette.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")
const Art := preload("res://scenes/ui/art.gd")
const Story := preload("res://core/story.gd")
const Content := preload("res://core/content.gd")
const Wheels := preload("res://core/wheels.gd")
const Board := preload("res://core/board.gd")
const Token := preload("res://scenes/ui/token_button.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")
const Moments := preload("res://scenes/ui/moments.gd")
const Lore := preload("res://core/lore.gd")
const RunState := preload("res://core/run_state.gd")
const Builds := preload("res://core/builds.gd")

const TABS := [["collection", "COLLECTION"], ["faces", "FACES"], ["titles", "TITLES"], ["guide", "HOW TO PLAY"], ["runs", "RUNS"]]
const LIST_W := 372.0

## How to Play pages: [title, text, story keys the guides can replay (TUTORIAL.<k> or TIPS.<k>),
## or "reel" for Wei's highlight reel]. {inside}, {outside} and {max} are the betting-chip numbers.
const GUIDE := [
	["Roulette in a minute", "The wheel has 37 pockets: 1 to 36, each red or black, and a green 0. A ball lands in one: that's the winning number. The felt has the same numbers; put chips where you think it'll land. One number pays 35 to 1; outside bets cover more and pay less: RED or BLACK 1 to 1, a dozen or a column 2 to 1. Wins add to your Take, lost bets come off it, and each table wants a set Take before its balls (usually 6) run out.", ["tut_table"]],
	["Betting chips", "Every spin deals a fresh hand: {inside} inside chips for numbers, splits, streets, corners and lines, {outside} outside chips for the boxes (columns, dozens, colours, odd/even, high/low). Wild chips go anywhere. Unplaced chips are lost when the ball drops, and the felt clears every spin: with REBET on (R, on to start) your last bets go back down by themselves. The Cage sells +1 INSIDE and +1 OUTSIDE, up to {max} of each.", []],
	["How a spin scores", "Each spin adds up in order. 1: everything the ball hits pays its odds x its level (a betting pile pays per chip). 2: + Take bonuses from chips, rules and your ball add on. 3: x multipliers (Kingmaker, Ace, rules, balls) multiply all of that, one after another. 4: lost bets come off; a spin never scores below 0. Extra pockets from a special ball add their share first, then the multipliers hit the lot.", []],
	["Take, cash and levels", "Take is your score at this table: it starts at 0 each table. Each losing betting chip takes 1 off that spin (a spin never goes below 0). Take past the payment is banked as SPARE Take for the Dealer, and every table's Take adds up toward the run's GOAL. Chip levels last the rest of the run. Each card says when a chip fires (every spin, or only when the ball lands on it) and what a level adds.", []],
	["Cash", "$ is cash for the Cage. Clearing a table pays base pay, +${per} for each ball left (or, with {early}+ left, a bonus pick instead) and interest: +$1 for each ${comps_per} you hold, up to +${comps_max}. + $ bonuses from chips are paid at once and never touch your Take. Spend it on felt chips, rerolls and +1 IN / +1 OUT, or keep some back to grow.", []],
	["Boxes first", "Red or black, odd or even and high or low win about half the time; dozens and columns a third. A single number pays 35 to 1 but lands once in 37. Uncle Wei and Auntie Mei always bet against each other, so one of them wins every spin, but that only breaks even. The money is in what you put on top.", ["odds"]],
	["Felt chips and levels", "Chips you buy stay on the felt all run and score every time their spot hits. Drop one on its twin and it levels up: a level 3 chip pays three times a level 1, and past level 3 its odds pay x1.1 more per level. Levels last the rest of the run. Rare chips arrive at level 2, legendary at 3, mythic at 4. No twin? The Cashier's Chip Polish puts one level on any chip of yours.", ["level"]],
	["Builds that win", "Runs that win commit to a build. All Reds and All Blacks stack one colour; a Column Tower or Dozen Block stacks one box; a Number Stack piles chips on a few numbers for rare, huge hits. Pick a style after Wei's reel and Auntie Mei tags the pieces that fit it in the Cage (PICK, and BEST for the one to buy).", ["reel"]],
	["Building for the late game", "Four rules. One: betting chips are for today, felt chips are forever. Build the felt. Two: one area. Pile chips and bets on your build so it all hits at once. Three: level chips up (Polish, growth chips), then find multipliers: wins add, multipliers multiply. Four: keep a cushion: +$1 interest per $5 held at a clear, up to $5. The BUILD tab (i) tracks your build, and after each table Wei and Mei say what to fix.", []],
	["The Cage", "Between tables you visit the Cage. Each window takes its own money: the Cashier cash, the Pit Boss betting chips off your next table's hands, the Dealer spare Take, the Fence cheap flawed goods. Frames show rarity: blue rare, gold legendary, prismatic mythic (from night 3). SELL hands back half.", ["tut_shop", "rarity", "flaw"]],
	["Felt upgrades and House Rules", "Felt upgrades sit on a number or a box and change how it pays. Lay the same one again and it levels; lay a different one over it to swap (you get money back). House Rules change how every spin scores; buy one again to level it, and with your slots full you can swap one out.", []],
	["The Ball Bag", "Your bag holds six balls, plain Ivory to start, thrown left to right (slot 1 first) at every table. In the Cage, drag a ball along the bag to set its turn: Kissed for Luck first, Avalanche last. Short tables never reach the last slots. The Ballmaker sells special balls and enchantments: drag one onto the ball it should replace. Each enchantment has an element its ball wears, animated.", []],
	["Nudging the ball", "You get 3 nudges at each table. When the ball lands and a better pocket is in reach, you're asked: each box is a pocket and what it would score, and each nudge moves the ball one pocket along the wheel. Tap the box you want, or use Left, Right and Space. Pick the pocket the ball is in to leave it. Save nudges for the spin that pays the table off. House Rules like Soft Touch and Cool Head build on them.", []],
	["Pressing your luck", "Meet the payment with balls left and you choose. CASH OUT (Space) and keep it all. Or PRESS (E): one more ball, which must score what the button says, a quarter of the payment, then a half, and up. Make it and choose again. Miss, and you lose your balls and all the Take over the payment. The payment itself is always safe: a press can't end your run.", ["press"]],
	["Nights and skipping", "Each night is a room with three tables: the Floor, the High Roller, then the boss. Before the Floor or High Roller's first ball you can SKIP it for the small reward on its tag. A skip gives up that table's Take, its pay and the Cage after it (skipping the Floor: its free chip too). The boss can't be skipped, but in the Cage before them you can pay to SWAP BOSS (each swap costs double). Mr. Vance can't be swapped.", []],
	["Free chips, jobs and twists", "Every night, the Cage after the first table offers a free chip: one of three (drag it out of the box to take it), or pass. Tables can carry a side job (an optional goal that pays cash when you clear) and, from night 2, a condition that twists the rules. Both show over the felt.", ["free_chip", "job", "condition"]],
	["Enforcers and stashes", "The third table each night belongs to an Enforcer, who bends one rule against you. Beat their payment anyway and raid their stash: a trophy House Rule sold nowhere else, or a rare chip.", []],
	["Perks", "Perks are one-off services from the Cage that last the run: an extra reroll, a cheaper High Roller table, a bigger Cashier, cash for unused balls and more. They don't take a felt slot.", ["event"]],
	["The goal and playing on", "Every run chases 1,000,000 Take (5,000,000 in Act II), usually around night 7. Reach it and you've won. The run goes on until a table beats you, each asking more than the last, and still counts as a win.", ["spare"]],
	["Reading a hit", "When the ball lands, the words stack up on a steady beat: the pocket, streaks, each multiplier slamming in on top, then the titles, stacking up as the score climbs (GOOD, HOT, HUGE, MONSTER and on up to LEGENDARY). The list beside the wheel shows every line of the count.", []],
	["Speed, controls and saving", "The > button by MENU (or F) cycles the speed. Right-click takes a bet back, Shift takes one chip, Ctrl clears an area, R flips REBET; on a phone, hold a bet. With a controller, the stick moves a cursor: A clicks (hold to drag), B takes a bet back, X spins, Y flips REBET, LB undoes, RB clears your bets, START opens the menu. The run saves every spin: close the app and it picks straight back up.", []],
]

var main
var tab := "collection"
var tab_btns := {}
var summary_lbl: Label
var list: VBoxContainer
var scroll: ScrollContainer
var detail_title: Label
var detail: RichTextLabel   ## amounts in item text are coloured (P.amount_bbcode)
var dscroll: ScrollContainer   ## long pages scroll (Large text especially)
var action_btn
var list_w := LIST_W
var panel: Panel
var back_btn
var _action: Callable


func setup() -> void:
	theme = P.mono_theme()   # monochrome: near-black, grey lines, white text, gold headings
	draw.connect(func(): P.mono_bg(self))
	P.place(P.label(self, "CASEBOOK", P.FONT_BIG, P.GOLD), Vector2(16, 6))
	var x := 196.0
	for t in TABS:
		var w: float = 80.0 if t[0] != "guide" else 96.0
		var b := P.button(self, t[1], func():
			tab = t[0]
			Sfx.play("click")
			refresh(), Vector2(w, 16), P.FONT_SMALL)
		P.place(b, Vector2(x, 6))
		tab_btns[t[0]] = b
		x += w + 4
	summary_lbl = P.label(self, "", P.FONT_SMALL, P.MONO_TEXT)
	P.place(summary_lbl, Vector2(16, 30))
	scroll = ScrollContainer.new()
	P.place(scroll, Vector2(16, 46), Vector2(list_w, 272))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(list_w - 12, 0)
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	panel = Panel.new()
	P.place(panel, Vector2(396, 46), Vector2(228, 272))
	add_child(panel)
	panel.draw.connect(func():
		if detail_title.text != "":
			var ty: float = detail_title.position.y + detail_title.get_line_height() * detail_title.get_line_count() + 2.0
			panel.draw_rect(Rect2(8, ty, panel.size.x - 16, 1), Color(P.GOLD, 0.55)))
	detail_title = P.label(panel, "", P.FONT, P.GOLD)
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(detail_title, Vector2(8, 6), Vector2(212, 24))
	dscroll = ScrollContainer.new()
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	P.place(dscroll, Vector2(8, 30), Vector2(212, 206))
	panel.add_child(dscroll)
	detail = RichTextLabel.new()
	detail.bbcode_enabled = true
	detail.fit_content = true
	detail.scroll_active = false
	detail.selection_enabled = false
	detail.mouse_filter = Control.MOUSE_FILTER_PASS
	detail.add_theme_color_override("default_color", P.MONO_TEXT)
	dscroll.add_child(detail)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(200, 0)
	action_btn = P.button(panel, "", func():
		if _action.is_valid():
			_action.call(), Vector2(212, 20), P.FONT_SMALL)
	P.place(action_btn, Vector2(8, 244))
	back_btn = P.button(self, "Back", func(): main.show_screen("title"), Vector2(80, 22))
	P.place(back_btn, Vector2(16, 326))
	relayout(P.portrait)


## Portrait: the tabs under the title, the list on top and the detail panel under it.
func relayout(tall: bool) -> void:
	var k: float = P.text_k()
	# How to Play is for reading: a narrow list of pages, the page itself wide.
	list_w = 328.0 if tall else (lerpf(236.0, 260.0, k) if tab == "guide" else (296.0 if tab == "faces" else lerpf(LIST_W, 272.0, k)))
	_laid_tab = tab
	var x := 16.0
	if not tall:   # right-aligned to the detail panel's edge
		x = 624.0 + 4.0
		for t in TABS:
			x -= (80.0 if t[0] != "guide" else 96.0) + 4.0
	for t in TABS:
		var w: float = (60.0 if t[0] != "guide" else 76.0) if tall else (80.0 if t[0] != "guide" else 96.0)
		P.place(tab_btns[t[0]], Vector2(x, 28 if tall else 6), Vector2(w, 16))
		x += w + 4
	P.place(summary_lbl, Vector2(16, 50) if tall else Vector2(16, 30))
	var lh: float = lerpf(290.0, 220.0, k) if tall else 272.0
	P.place(scroll, Vector2(16, 64) if tall else Vector2(16, 46), Vector2(list_w, lh))
	list.custom_minimum_size.x = list_w - 12
	var px: float = 16.0 + list_w + 8.0
	if tall:
		P.place(panel, Vector2(16, 64 + lh + 6), Vector2(328, 604 - (64 + lh + 6)))
	else:
		P.place(panel, Vector2(px, 46), Vector2(640 - 16 - px, 272))
	var iw: float = panel.size.x - 16
	P.read_style(detail_title)
	detail.add_theme_font_override("normal_font", P.read_font())
	detail.add_theme_font_size_override("normal_font_size", P.read_size())
	var tt: float = lerpf(24.0, 40.0, k)
	P.place(detail_title, Vector2(8, 6), Vector2(iw, tt))
	var ab: float = panel.size.y - 28.0
	P.place(dscroll, Vector2(8, 6 + tt), Vector2(iw, ab - 4 - (6 + tt)))
	detail.custom_minimum_size = Vector2(iw - 12, 0)
	P.place(action_btn, Vector2(8, ab), Vector2(iw, 20))
	P.place(back_btn, Vector2(16, 612) if tall else Vector2(16, 326))
	if main != null and visible:
		refresh()


## Rows on the reading tabs (Story, How to Play): the read size, taller at Large text.
func _read_row(b: Button) -> void:
	P.read_style(b)
	b.clip_text = true   # a long title stays inside the list
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, [18.0, 24.0, 28.0][P.text_level])


## FACES: a big portrait at the top of the page, the words under it.
func _face(who: String) -> void:
	if face_pic == null:
		face_pic = Control.new()
		face_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face_pic.draw.connect(func():
			var r := Rect2(Vector2.ZERO, face_pic.size)
			Portraits.draw(face_pic, _face_who, r)
			face_pic.draw_rect(r, P.GOLD, false, 1.0))
		panel.add_child(face_pic)
	_face_who = who
	var px: float = 66.0 if P.portrait else 88.0   # whole steps of the portrait's 22px grid
	P.place(face_pic, Vector2(8, detail_title.position.y + detail_title.size.y + 4), Vector2(px, px))
	face_pic.visible = true
	face_pic.queue_redraw()
	var top: float = face_pic.position.y + px + 8.0
	P.place(dscroll, Vector2(8, top), Vector2(panel.size.x - 16, panel.size.y - 8 - top))


var face_pic: Control = null
var _face_who := ""


func _show(title: String, body: String, action_text: String = "", action: Callable = Callable()) -> void:
	if mini_felt != null:   # only a run's details show its felt
		mini_felt.visible = false
		dscroll.size.y = action_btn.position.y - 4 - dscroll.position.y
	if face_pic != null and face_pic.visible:
		face_pic.visible = false
		dscroll.position.y = detail_title.position.y + detail_title.size.y
		dscroll.size.y = action_btn.position.y - 4 - dscroll.position.y
	detail_title.text = title
	detail.text = P.amount_bbcode(body, P.MONO_TEXT)
	dscroll.scroll_vertical = 0
	_action = action
	action_btn.text = action_text
	action_btn.visible = action_text != ""


var _laid_tab := ""   ## the tab the columns were last laid out for


func refresh() -> void:
	if _laid_tab != tab:
		relayout(P.portrait)   # (it refreshes when the screen is up)
		if visible:
			return
	for k in tab_btns:
		tab_btns[k].accent = P.GOLD if k == tab else P.MONO_LINE.darkened(0.4)
		tab_btns[k].pulse = k == tab
	for c in list.get_children():
		c.queue_free()
	scroll.scroll_vertical = 0
	match tab:
		"collection":
			_collection()
		"faces":
			_faces()
		"guide":
			_guide()
		"runs":
			_runs()
		"titles":
			_titles()


## A section header with a label, a count and a thin progress bar.
func _header(title: String, count: String, k: float, col: Color = P.GOOD, parent: Node = null) -> void:
	var head := Control.new()
	var ls: int = P.label_size()
	var two_rows: bool = ls > P.FONT   # bigger text: the counts go under the family name
	head.custom_minimum_size = Vector2(list_w - 12, 16 + (ls + 2 if two_rows else 0))
	(parent if parent != null else list).add_child(head)
	P.place(P.label(head, title, P.FONT, P.GOLD if k >= 1.0 else P.MONO_TEXT), Vector2(0, 4))
	var cnt := P.label(head, count, P.FONT_SMALL, P.GOOD if k >= 1.0 else P.MONO_DIM)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if two_rows:
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		P.place(cnt, Vector2(0, 6 + ls), Vector2(list_w - 12, ls + 2))
	else:
		P.place(cnt, Vector2(list_w - 12 - 300, 5), Vector2(200, 10))
	var bar := Control.new()
	P.place(bar, Vector2(list_w - 12 - 92, 8), Vector2(92, 4))
	bar.draw.connect(func():
		bar.draw_rect(Rect2(0, 0, 92, 4), P.BLACK)
		bar.draw_rect(Rect2(0, 0, floor(92 * k), 4), P.GOLD if k >= 1.0 else col))
	head.add_child(bar)


# --- COLLECTION ---------------------------------------------------------------------------

## Filters on the COLLECTION page: text (names of things you've seen), rarity, family, and "works
## with my build" (shares a tag with the chips of your run in progress, or your last run).
var coll_search := ""
var coll_rarity := "all"
var coll_family := "all"
var coll_build := false
var coll_box: VBoxContainer     ## the families, rebuilt as the filters change (the bar above stays put)
var search_edit: LineEdit
var coll_buttons: Array = []   ## RARITY, FAMILY, MY BUILD
const RARITIES := ["all", "common", "rare", "legendary", "mythic"]


func _collection() -> void:
	# The filter bar: a search box, then RARITY, FAMILY and MY BUILD buttons that cycle.
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	bar.custom_minimum_size = Vector2(list_w - 12, 18)
	list.add_child(bar)
	search_edit = LineEdit.new()
	search_edit.placeholder_text = "Search..."
	search_edit.text = coll_search
	search_edit.custom_minimum_size = Vector2(maxf(80.0, list_w - 12 - 3 * 76.0), 16)
	search_edit.add_theme_font_size_override("font_size", P.label_size())
	search_edit.clear_button_enabled = true
	search_edit.text_changed.connect(func(t):
		coll_search = t
		_fill_collection())
	bar.add_child(search_edit)
	var rb = P.button(bar, "", func():
		coll_rarity = RARITIES[(RARITIES.find(coll_rarity) + 1) % RARITIES.size()]
		Sfx.play("click")
		_fill_collection(), Vector2(72, 16), P.FONT_SMALL)
	rb.clip_text = true
	var fb = P.button(bar, "", func():
		var fams: Array = ["all"] + Content.ALMANAC.map(func(g): return g[0])
		coll_family = fams[(fams.find(coll_family) + 1) % fams.size()]
		Sfx.play("click")
		_fill_collection(), Vector2(72, 16), P.FONT_SMALL)
	fb.clip_text = true
	var bb = P.button(bar, "", func():
		coll_build = not coll_build
		Sfx.play("click")
		_fill_collection(), Vector2(72, 16), P.FONT_SMALL)
	bb.clip_text = true
	bb.tooltip_text = "Only things that work with your build: the chips of your run in progress, or your last run."
	coll_buttons = [rb, fb, bb]
	coll_box = VBoxContainer.new()
	coll_box.add_theme_constant_override("separation", 3)
	list.add_child(coll_box)
	_fill_collection()
	_show("YOUR COLLECTION", "Everything the Cage can sell, by family. Bright tiles you've seen; gold frames you've bought. Everything here can turn up in the Cage from your first run. Hover or tap a tile.\n\nSee every item in a family and it earns a set of betting chips you can't buy (wear them from Pawn Shop > STYLES). Complete every family and a new Mythic chip joins the Cage.\n\nSearch finds things you've seen. RARITY, FAMILY and MY BUILD narrow the list.")


## The tags of your build: the chips on the felt of the run in progress, else of your last run.
func build_tags() -> Array:
	var kinds := []
	if main.run != null and main.run.phase in [RunState.Phase.TABLE, RunState.Phase.SHOP] and main.has_saved_run():
		kinds = main.run.kind_list()
	elif not main.profile.history.is_empty():
		kinds = main.profile.history[0].get("build", []).map(func(c): return str(c[1]))
	var tags := []
	for k in kinds:
		for t in Content.tags_of(k):
			if t not in tags:
				tags.append(t)
	return tags


## Does an item pass the filters?
func coll_match(id: String, table: Dictionary, known: bool, tags: Array) -> bool:
	if coll_rarity != "all" and Content.rarity_of(id) != coll_rarity:
		return false
	var q := coll_search.strip_edges().to_lower()
	if q != "":
		if not known:
			return false   # search never names something you haven't seen
		var e: Dictionary = table[id]
		if not (q in str(e.name).to_lower() or q in str(e.get("desc", "")).to_lower()):
			return false
	if coll_build:
		if not known or tags.is_empty() or not Content.tags_of(id).any(func(t): return t in tags):
			return false
	return true


func _fill_collection() -> void:
	if coll_box == null or not is_instance_valid(coll_box):
		return
	for c in coll_box.get_children():
		c.queue_free()
	if coll_buttons.size() == 3 and coll_buttons.all(func(b): return is_instance_valid(b)):
		var bs: Array = coll_buttons
		bs[0].text = "RARITY: %s" % coll_rarity.to_upper()
		bs[1].text = "FAMILY: %s" % ("ALL" if coll_family == "all" else coll_family.replace(" CHIPS", "").replace(" RULES", ""))
		bs[2].text = "MY BUILD: %s" % ("ON" if coll_build else "OFF")
		bs[2].accent = P.CYAN if coll_build else P.MONO_LINE.darkened(0.4)
	var prof = main.profile
	var seen_all := 0
	var bought_all := 0
	var total := 0
	var done := 0
	var shown := 0
	var tags: Array = build_tags() if coll_build else []
	for group in Content.ALMANAC:
		var table: Dictionary = Content.almanac_table(group[1])
		var ids: Array = group[2]
		var need: Array = prof.family_ids(group)
		var seen: int = need.filter(func(i): return i in prof.seen_items).size()
		var bought: int = ids.filter(func(i): return i in prof.used_items).size()
		var locked: int = ids.filter(func(i): return table[i].get("unlock", 0) > 0 and not prof.is_unlocked(i)).size()
		var complete: bool = prof.family_done(group)
		seen_all += seen
		bought_all += bought
		total += need.size()
		if complete:
			done += 1
		if coll_family != "all" and group[0] != coll_family:
			continue
		var visible_ids: Array = ids.filter(func(i): return coll_match(i, table, i in prof.seen_items or i in prof.used_items, tags))
		if visible_ids.is_empty():
			continue
		shown += visible_ids.size()
		var skin: String = prof.family_skin(group[0])
		var reward: String = ("  SKIN EARNED" if complete else "") if skin != "" else ""
		_header(group[0], "%d/%d seen  %d bought%s%s" % [seen, need.size(), bought, ("  %d locked" % locked) if locked > 0 else "", reward], float(seen) / maxf(1.0, need.size()), P.GOOD, coll_box)
		var flow := HFlowContainer.new()
		flow.custom_minimum_size = Vector2(list_w - 12, 0)
		flow.add_theme_constant_override("h_separation", 4)
		flow.add_theme_constant_override("v_separation", 4)
		coll_box.add_child(flow)
		for id in visible_ids:
			var known: bool = id in prof.seen_items
			var used: bool = id in prof.used_items
			var reward_chip: bool = table[id].has("reward")
			var is_locked: bool = (table[id].get("unlock", 0) > 0 or reward_chip) and not prof.is_unlocked(id)
			var tok = Token.new(table[id].get("icon", id) if known or used else "", Vector2(26, 26))
			tok.mono = true
			tok.rarity = Content.rarity_of(id)
			tok.no_ribbon = true   # the frame shows rarity; tags would overlap their neighbours here
			tok.selected = used
			tok.dim = not known and not used
			tok.badge = ("%dM" % table[id].unlock) if is_locked and not reward_chip else ("" if known or used else "?")
			tok.hover_target = func(_s):
				_item_detail(id, table, known, used, is_locked)
				if known or used:
					var cd: Dictionary = InfoCard.for_id(id)
					if not cd.is_empty():
						main.card_near(tok, cd)
			tok.hover_exit = main.hide_card
			tok.pressed.connect(func(): _item_detail(id, table, known, used, is_locked))
			flow.add_child(tok)
	if shown == 0:
		P.label(coll_box, "Nothing matches. Search only finds things you've seen in the Cage.", P.FONT_SMALL, P.MONO_DIM)
	summary_lbl.text = "COLLECTION  %d / %d seen  -  %d bought  -  %d / %d families complete" % [seen_all, total, bought_all, done, Content.ALMANAC.size()]


func _item_detail(id: String, table: Dictionary, known: bool, used: bool, is_locked: bool) -> void:
	var e: Dictionary = table[id]
	if not known and not used:
		if e.has("reward"):
			_show("? ? ?", "Earned, not found: complete every family in the collection and this Mythic chip joins the Cage for good.")
			return
		if is_locked:
			_show("? ? ?", "Locked. Unlock it at the Pawn Shop for %d Markers, then look for it in the Cage." % e.unlock,
				"Go to the Pawn Shop", func(): main.show_screen("pawn"))
		else:
			_show("? ? ?", "Not seen in the Cage yet. Keep playing: it turns up in the Cage when you least expect it.")
		return
	var rar: String = Content.rarity_of(id)
	var tags: Array = Content.tags_of(id).map(func(t): return Content.TAG_NAMES.get(t, t))
	var lines := [e.desc]
	var fine: String = InfoCard.chip_detail(id) if Content.CHIPS.has(id) or Content.UPGRADES.has(id) else str(e.get("more", ""))
	if fine != "":
		lines.append(fine)
	if tags.size() > 0:
		lines.append("Works with: " + ", ".join(tags) + ".")
	lines.append(("%s.  " % rar.capitalize()) + ("Bought at least once." if used else "Seen, never bought."))
	if e.get("note", "") != "":
		lines.append("\n" + e.note)
	_show(e.name.to_upper(), "\n".join(lines))


# --- STORY ------------------------------------------------------------------------------------

## The people of the Gilded Ace: Uncle Wei and Auntie Mei, the Cage vendors and the Enforcers. Faces you've met show
## their portrait and a line; the rest stay in shadow until you meet them.
func _faces() -> void:
	var seen: Array = main.profile.seen_beats
	var groups := [["AT YOUR TABLE", [["Uncle Wei", "A high roller who's played every wheel in the house. Always bets black.", "Black. Trust me.", true, "wei"],
		["Auntie Mei", "His wife, also a high roller, and the brains. Always bets red, and keeps the score.", "Red. Obviously.", true, "mei"]]]]
	var cage := []
	for v in Content.VENDORS:
		var q: Array = Content.VENDOR_QUIPS.get(v, [""])
		cage.append([Content.VENDORS[v].name, Content.VENDORS[v].blurb, q[0], "met_" + v in seen, v])
	groups.append(["IN THE CAGE", cage])
	var enf := []
	for k in Content.ENFORCERS:
		var e: Dictionary = Content.ENFORCERS[k]
		enf.append([e.name, e.desc, e.intro, "met_" + k in seen, k])
	groups.append(["AT THE TABLES", enf])
	var met_all := 0
	var total := 0
	for g in groups:
		var met: int = g[1].filter(func(f): return f[3]).size()
		met_all += met
		total += g[1].size()
		_header(g[0], "%d / %d met" % [met, g[1].size()], float(met) / maxf(1.0, g[1].size()), P.VIOLET)
		var flow := HFlowContainer.new()
		flow.custom_minimum_size = Vector2(list_w - 12, 0)
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		list.add_child(flow)
		for f in g[1]:
			var cell := Control.new()
			cell.custom_minimum_size = Vector2(52, 62)
			cell.mouse_filter = Control.MOUSE_FILTER_STOP
			var face: Array = f
			cell.draw.connect(func():
				var r := Rect2(4, 0, 44, 44)
				if face[3]:
					Portraits.draw(cell, face[0], r)
				else:
					cell.draw_rect(r, Color(0.04, 0.03, 0.03))
					cell.draw_circle(r.get_center() + Vector2(0, -4), 9.0, Color(0.14, 0.11, 0.1))
					cell.draw_rect(Rect2(r.position + Vector2(10, 30), Vector2(24, 14)), Color(0.14, 0.11, 0.1))
				cell.draw_rect(r, P.GOLD if face[3] else P.MONO_LINE.darkened(0.3), false, 1.0)
				var nm: String = face[0] if face[3] else "? ? ?"
				var fnt := P.font()
				var w: float = fnt.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
				if w > 52.0:
					nm = nm.split(" ")[nm.split(" ").size() - 1]
					w = fnt.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
				Art.text(cell, fnt, Vector2(26 - w / 2.0, 56), nm, 8, P.MONO_TEXT if face[3] else P.MONO_DIM)
				if face[3]:   # lore pieces known: four pips along the portrait's foot
					var got: int = Lore.unlocked(main.profile.meetings(face[4]))
					for q in range(Lore.MEETINGS.size()):
						var pc := Vector2(26 - 9 + q * 6, 41)
						cell.draw_circle(pc, 2.0, Color(0, 0, 0, 0.7))
						cell.draw_circle(pc, 1.4, P.VIOLET.lightened(0.3) if q < got else Color(P.MONO_DIM, 0.5)))
			cell.mouse_entered.connect(func():
				if face[3]:
					_show(face[0].to_upper(), "%s\n\n\"%s\"%s" % [face[1], face[2], lore_text(main.profile.meetings(face[4]), face[4])])
					_face(face[0])
				else:
					_show("? ? ?", "You haven't met them yet."))
			cell.gui_input.connect(func(ev):
				if ev is InputEventMouseButton and ev.pressed:
					cell.mouse_entered.emit())
			flow.add_child(cell)
	summary_lbl.text = "FACES  %d / %d met. Everyone you meet at the Gilded Ace ends up here." % [met_all, total]
	_show("UNCLE WEI", "%s\n\n\"%s\"%s" % [groups[0][1][0][1], groups[0][1][0][2], lore_text(main.profile.meetings("wei"), "wei")])   # opens on a face, not an empty page
	_face("Uncle Wei")


## What `who` has told you after `n` meetings, and when the next piece comes.
static func lore_text(n: int, who: String) -> String:
	if not Lore.PEOPLE.has(who):
		return ""
	var got: int = Lore.unlocked(n)
	var out := "\n\nLORE %d/%d  (met %d time%s)" % [got, Lore.MEETINGS.size(), n, "" if n == 1 else "s"]
	for i in range(got):
		out += "\n- " + str(Lore.PEOPLE[who].lines[i])
	var nx: int = Lore.next_at(n)
	if nx > 0:
		out += "\nMore when you've met them %d times." % nx
	return out


# --- HOW TO PLAY --------------------------------------------------------------------------------

func _guide() -> void:
	for i in range(GUIDE.size()):
		var g: Array = GUIDE[i]
		var b := P.button(list, "%d.  %s" % [i + 1, g[0].to_upper()], func(): _guide_page(g), Vector2(list_w - 12, 20), P.FONT_SMALL)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_read_row(b)
		b.mouse_entered.connect(func(): _guide_page(g))
	var rb := P.button(list, "PLAY THE GUIDED FIRST RUN AGAIN", func():
		Sfx.play("click")
		if main.has_saved_run():   # don't throw away a run in progress without asking
			_show("GUIDED FIRST RUN", "Wei and Mei walk you through the whole first night again on the European wheel: all three tables and the Cage after each, with every lesson and tip from the start. This ends the run you have in progress.", "Start the guided run", func(): main.replay_tutorial())
		else:
			main.replay_tutorial(),
		Vector2(list_w - 12, 20), P.FONT_SMALL)
	rb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_read_row(rb)
	summary_lbl.text = "HOW TO PLAY  -  short pages on every part of the game. Wei and Mei can talk you through any of them again."
	_guide_page(GUIDE[0])


## A page's text with the run's numbers filled in.
static func guide_text(g: Array) -> String:
	return str(g[1]).format({"inside": Content.HAND_START.inside, "outside": Content.HAND_START.outside, "max": Content.HAND_MAX,
		"per": Content.CASH_PER_SPIN_LEFT, "early": Content.EARLY_CLEAR_SPINS, "comps_per": Content.COMPS_PER, "comps_max": Content.COMPS_MAX})


func _guide_page(g: Array) -> void:
	if "reel" in g[2]:   # the highlight reel, from any point (it can set the run's aim)
		_show(g[0].to_upper(), guide_text(g), "Watch Wei's highlight reel", func(): main.show_reel(false))
		return
	var lines := []
	for k in g[2]:
		var sc: Dictionary = {}
		if k.begins_with("tut_"):
			sc = Story.TUTORIAL.get(k.trim_prefix("tut_"), {})
		else:
			sc = Story.TIPS.get(k, {})
		if not sc.is_empty():
			lines.append_array(sc.lines)
	_show(g[0].to_upper(), guide_text(g), "Hear it from Wei & Mei" if not lines.is_empty() else "", func(): _play(lines))


# --- RUNS ---------------------------------------------------------------------------------------

## The win titles, bottom to top: the ones you've reached in their own colours, the rest locked.
func _titles() -> void:
	var got: Dictionary = main.profile.titles
	var n: int = Moments.TITLES.size()
	var have: int = 0
	for T in Moments.TITLES:
		if T[0] == "haha" or got.has(T[0]):
			have += 1
	_header("WIN TITLES", "%d / %d" % [have, n], float(have) / n, P.GOLD)
	summary_lbl.text = "TITLES  every spin earns one, by its Take against the table's payment"
	for i in range(n):
		var T: Array = Moments.TITLES[i]
		var id: String = T[0]
		var reached: bool = id == "haha" or got.has(id)
		var row := Control.new()
		row.custom_minimum_size = Vector2(list_w - 12, 26)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		list.add_child(row)
		var from: String = "any win" if T[2] <= 0.0 else ("one spin pays the table" if is_equal_approx(T[2], 1.0) else "%d%% of the payment" % int(round(T[2] * 100.0)))
		row.draw.connect(func():
			var r := Rect2(Vector2.ZERO, row.size)
			Art.rbox(row, r, Color(0, 0, 0, 0.25), T[3].darkened(0.5) if reached else P.MONO_LINE.darkened(0.6), 3)
			var tf := P.title_font()
			var txt: String = T[1] if reached else "? ? ?"
			var col: Color = T[3] if reached else P.MONO_DIM.darkened(0.3)
			if reached and id == "legendary":
				col = Color.from_hsv(fmod(Time.get_ticks_msec() / 1500.0, 1.0), 0.7, 1.0)
			Art.text(row, tf, Vector2(8, 20), txt, 16, col)
			Art.text(row, P.font(), Vector2(row.size.x - 8 - P.font().get_string_size(from, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x, 11), from, 8, P.MONO_DIM)
			if reached and got.has(id):
				var best := "best +" + P.num(float(got[id].get("take", 0.0)))
				Art.text(row, P.font(), Vector2(row.size.x - 8 - P.font().get_string_size(best, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x, 21), best, 8, P.GOLD))
		if id == "legendary" and reached:
			row.set_process(true)
			var tick := Timer.new()
			tick.wait_time = 0.1
			tick.autostart = true
			tick.timeout.connect(row.queue_redraw)
			row.add_child(tick)
		row.gui_input.connect(func(e):
			if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
				var body: String
				if reached:
					body = "A spin of %s or more.\n\n" % P.num(T[2]) if T[2] > 0.0 else "Any winning spin.\n\n"
					if got.has(id):
						body += "Your best: +%s (%s)." % [P.num(float(got[id].get("take", 0.0))), str(got[id].get("date", ""))]
				else:
					body = "Locked. Score %s or more Take in a single spin to earn it." % P.num(T[2])
				_show(T[1] if reached else "? ? ?", body))
	_builds()
	_show("WIN TITLES", "Every spin earns a title, measured against the table's payment and stacked over the felt as the count climbs: GOOD at 5%, HUGE at half, JACKPOT when one spin pays the whole table, and on up to LEGENDARY at five times it. Reach one and it's yours for good.")


## BUILDS (under the titles): the archetypes you've ended a run holding, and silhouettes of the rest.
func _builds() -> void:
	var got: Dictionary = main.profile.builds_found
	var ids: Array = Builds.BUILDS.keys()
	var have: int = ids.filter(func(i): return got.has(i)).size()
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(list_w - 12, 6)
	list.add_child(gap)
	_header("BUILDS FOUND", "%d / %d" % [have, ids.size()], float(have) / ids.size(), P.GOOD)
	for id in ids:
		var B: Dictionary = Builds.BUILDS[id]
		var found: bool = got.has(id)
		var row := Control.new()
		row.custom_minimum_size = Vector2(list_w - 12, 26)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		list.add_child(row)
		row.draw.connect(func():
			Art.rbox(row, Rect2(Vector2.ZERO, row.size), Color(0, 0, 0, 0.25), P.GOOD.darkened(0.5) if found else P.MONO_LINE.darkened(0.6), 3)
			Art.text(row, P.title_font(), Vector2(8, 20), str(B.name).to_upper() if found else "? ? ?", 16, P.GOOD if found else P.MONO_DIM.darkened(0.3))
			var right: String = ("best +" + P.num(float(got[id].get("take", 0.0)))) if found else "%d signature chips" % Builds.need(id)
			Art.text(row, P.font(), Vector2(row.size.x - 8 - P.font().get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x, 16), right, 8, P.GOLD if found else P.MONO_DIM))
		row.gui_input.connect(func(e):
			if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
				var sig: Array = Builds.signature(id).map(func(k): return str(Content.CHIPS.get(k, {}).get("name", k)) if main.profile.seen_items.has(k) or found else "?")
				var body: String = str(B.pitch) + "\n\n"
				if found:
					body += "Found %s on the %s wheel. Best run with it: +%s.\n\n" % [str(got[id].get("date", "")), Wheels.get_def(str(got[id].get("wheel", ""))).get("name", "?"), P.num(float(got[id].get("take", 0.0)))]
				else:
					body += "Not found yet. End a run holding %d of its signature chips.\n\n" % Builds.need(id)
				body += "Signature chips: " + ", ".join(sig) + "."
				_show(str(B.name) if found else "? ? ?", body))


var run_filter := "all"   ## RUNS: "all", "won", "lost", or a wheel id


## The filters the RUNS page cycles through: all, won, lost, then each wheel you've played.
func run_filters() -> Array:
	var out := ["all", "won", "lost"]
	for e in main.profile.history:
		if not e.wheel in out:
			out.append(e.wheel)
	return out


func _filter_name(f: String) -> String:
	if f in ["all", "won", "lost"]:
		return f.to_upper()
	return (Wheels.get_def(f).name if Wheels.WHEELS.has(f) else f).to_upper()


func _runs() -> void:
	var prof = main.profile
	if not run_filter in run_filters():
		run_filter = "all"
	_hall()
	var h: Array = RunState.filter_history(prof.history, run_filter)
	var wins := h.filter(func(e): return e.won).size()
	_header("RECENT RUNS", "%d won of %d" % [wins, h.size()], float(wins) / maxf(1.0, h.size()))
	if not prof.history.is_empty():
		var fb = P.button(list, "SHOW: %s  (click to change)" % _filter_name(run_filter), func():
			var fs: Array = run_filters()
			run_filter = fs[(fs.find(run_filter) + 1) % fs.size()]
			Sfx.play("click")
			refresh(), Vector2(list_w - 12, 16), P.FONT_SMALL)
		fb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		fb.accent = P.CYAN
	if h.is_empty():
		P.label(list, "No runs yet. Your last %d runs will be listed here." % prof.HISTORY_MAX if prof.history.is_empty() else "No runs match this filter.", P.FONT_SMALL, P.MONO_DIM)
	for e in h:
		var b = P.button(list, _run_line(e), func(): _run_detail(e), Vector2(list_w - 12, 18), P.FONT_SMALL)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.accent = P.GOOD if e.won else P.MONO_LINE.darkened(0.4)
		b.mouse_entered.connect(func(): _run_detail(e))
	for sec in [["TODAY'S DAILY", prof.daily_runs, "Daily"], ["THIS WEEK'S CHALLENGE", prof.weekly_runs, "Weekly"]]:
		var shared: Array = sec[1]
		if shared.is_empty():
			continue
		_header(sec[0], "%d run%s" % [shared.size(), "" if shared.size() == 1 else "s"], 1.0, P.CYAN)
		for r in shared:
			var mode_name: String = sec[2]
			var b := P.button(list, "%s  %d nights, Take %s   %s" % ["WON " if r.won else "LOST", r.nights, P.num(r.take), r.code], func():
				DisplayServer.clipboard_set(r.code)
				_show("SHARE CODE COPIED", "%s\n\nPaste it to a friend; they can compare it in %s mode on the wheel screen." % [r.code, mode_name]), Vector2(list_w - 12, 18), P.FONT_SMALL)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	summary_lbl.text = "RUNS  %d runs played  -  %d won  -  best night %d  -  best Take %s" % [prof.runs, prof.wins, prof.best_night, P.num(prof.best_take)]
	if not prof.hall.is_empty() and not P.portrait:   # opens on your best run
		_run_detail(prof.hall[0], 0)
		return
	_show("YOUR RUNS", "The HALL OF FAME keeps your %d best runs by Take for good. Under it, your last %d runs, newest first. Hover or click one for its details; PLAY AGAIN deals the same run. SHOW filters the list. Weekly results can be clicked to copy their share code." % [prof.HALL_MAX, prof.HISTORY_MAX])


## The hall of fame: your HALL_MAX best runs by Take, kept for good, each with its final felt.
func _hall() -> void:
	var hall: Array = main.profile.hall
	if hall.is_empty():
		return
	_header("HALL OF FAME", "your %d best runs by Take" % main.profile.HALL_MAX, 1.0, P.GOLD)
	for i in hall.size():
		var e: Dictionary = hall[i]
		var b = P.button(list, "#%d  %s" % [i + 1, _run_line(e)], func(): _run_detail(e, i), Vector2(list_w - 12, 18), P.FONT_SMALL)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.accent = P.GOLD
		b.mouse_entered.connect(func(): _run_detail(e, i))


func _wheel_name(e: Dictionary) -> String:
	return Wheels.get_def(e.wheel).name if Wheels.WHEELS.has(e.wheel) else str(e.wheel)


func _mode_name(e: Dictionary) -> String:
	if e.get("challenge", "") != "" and Content.CHALLENGES.has(e.challenge):
		return " - " + Content.CHALLENGES[e.challenge].name
	if e.get("weekly", "") != "":
		return " - daily" if str(e.weekly).begins_with("D") else " - weekly"
	return ["", "", " (Act II)", " (endless)"][clampi(int(e.get("acts", 1)), 0, 3)]


## A run's row: WON/LOST, the wheel and mode, nights and Take.
func _run_line(e: Dictionary) -> String:
	return "%s  %s%s  -  %d night%s, Take %s" % ["WON " if e.won else "LOST", _wheel_name(e), _mode_name(e), e.nights, "" if e.nights == 1 else "s", P.num(e.take)]


## A run's details in the side panel (with its felt, and PLAY AGAIN when it has a run code).
## `rank` is its place in the hall of fame, or -1.
func _run_detail(e: Dictionary, rank: int = -1) -> void:
	var lines := ["%s on the %s%s, Grade %d." % ["Won" if e.won else "Lost", _wheel_name(e), _mode_name(e), int(e.get("grade", 0)) + 1],
		"Nights cleared: %d.  Total Take: %s.  Best spin: +%s." % [e.nights, P.num(e.take), P.num(e.get("best_spin", 0))]]
	if str(e.get("build_name", "")) != "":
		lines.append("Build: %s." % e.build_name)
	if e.get("kit", []).size() > 0:
		lines.append("Key chips: " + ", ".join(e.kit) + ".")
	if str(e.get("date", "")) != "":
		lines.append("Played %s." % e.date)
	var title := "HALL OF FAME #%d" % (rank + 1) if rank >= 0 else "RUN"
	var code: String = RunState.replay_code_for(e)
	if code != "":
		lines.append("Run code %s: PLAY AGAIN deals the same run (same wheel, grade and luck)." % code)
		_show(title, "\n".join(lines), "PLAY AGAIN", func(): main.replay_code(code))
	else:
		if e.get("seed", 0) != 0:
			lines.append("Seed %d." % e.seed)
		_show(title, "\n".join(lines))
	_show_build(e)


## The run's final felt as a little picture under its details: every number square, with a gold
## dot (bigger for higher levels) where a chip sat. Chips on outside boxes are counted beside it.
var mini_felt: Control
var _build_run: Dictionary = {}


func _show_build(e: Dictionary) -> void:
	if mini_felt == null:
		mini_felt = Control.new()
		mini_felt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mini_felt.draw.connect(_draw_build)
		panel.add_child(mini_felt)
	_build_run = e
	var w: float = panel.size.x - 16
	var fh: float = 46.0 if P.portrait else 82.0
	P.place(mini_felt, Vector2(8, action_btn.position.y - fh - 4), Vector2(w, fh))
	mini_felt.visible = not e.get("build", []).is_empty()
	if mini_felt.visible:
		dscroll.size.y = mini_felt.position.y - 2 - dscroll.position.y
	mini_felt.queue_redraw()


func _draw_build() -> void:
	var e := _build_run
	if e.is_empty() or not Wheels.WHEELS.has(e.get("wheel", "")):
		return
	var B = Board.new(e.wheel)
	var cols: int = B.cols
	var cw: float = floor((mini_felt.size.x - 40) / cols)
	var ch: float = floorf((mini_felt.size.y - 1.0) / 3.0 * 0.75)
	var on := {}
	var outside := 0
	for c in e.get("build", []):
		if Board.is_straight(c[0]):
			on[Board.straight_number(c[0])] = maxi(int(on.get(Board.straight_number(c[0]), 0)), int(c[2]))
		else:
			outside += 1
	for n in range(1, B.numbers + 1):
		var r := Rect2(Board.grid_col(n) * cw, (2 - Board.grid_row(n)) * ch, cw - 1, ch - 1)
		mini_felt.draw_rect(r, P.pocket_of(B, n).darkened(0.25))
		if on.has(n):
			mini_felt.draw_circle(r.get_center(), minf(4.5, 1.5 + on[n] * 0.6), P.GOLD, true, -1.0, false)
	if outside > 0:
		mini_felt.draw_string(P.font(), Vector2(cols * cw + 4, 20), "+%d" % outside, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.GOLD)
		mini_felt.draw_string(P.font(), Vector2(cols * cw + 4, 30), "OUT", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.MONO_DIM)


func _play(lines: Array) -> void:
	if lines.is_empty():
		return
	Sfx.play("click")
	main.say(lines)
