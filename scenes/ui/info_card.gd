extends Control
## A small card that pops up beside whatever you're pointing at (a chip on the felt, a chip in
## the rack, a House Rule, a voucher): its icon, name, a line of facts (level, stacked chips,
## refine, flaw, rarity) and what it does. One lives in Main, above the screens.
## Builders (for_chip, for_item, for_rule...) turn game objects into card data.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Content := preload("res://core/content.gd")
const Preview := preload("res://core/preview.gd")

const W := 190.0
const ODDS := Color("#9fd8c0")   ## how often a chip pays: its own colour, kept when the card is trimmed
const PAD := 6.0

var data: Dictionary = {}
var _lines: Array = []  ## [text, colour]
var _h := 0.0
var _d: Dictionary = {"fs": 8, "w": W, "lh": 10.0, "head": 26.0, "row": 18.0, "icon": 1}   ## this card's sizes (dims())
var shown_at := 0   ## when this card last opened (main closes a tapped card on the next press)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 50


## Card sizes follow Options > Text size: SMALL is the classic 8px card, MEDIUM the title font at
## 8px on a wider card, LARGE 16px wider still. [font size, width, line height, header height, stacked-chip row height]
static func dims() -> Dictionary:
	match P.text_level:
		2:
			return {"fs": 16, "w": minf(P.W - 16.0, 320.0), "lh": 20.0, "head": 44.0, "row": 24.0, "icon": 2}
		1:
			return {"fs": 8, "w": minf(P.W - 16.0, 256.0), "lh": 12.0, "head": 34.0, "row": 20.0, "icon": 2}
	return {"fs": 8, "w": W, "lh": 10.0, "head": 26.0, "row": 18.0, "icon": 1}


## Show `d` ({icon, title, sub, body, col}) next to `at` (frame coordinates), kept on screen.
func show_at(at: Vector2, d: Dictionary) -> void:
	if not visible or data != d:
		shown_at = Time.get_ticks_msec()
	data = d
	_d = dims()
	var font := P.read_font()
	_lines = []
	if str(d.get("body", "")) != "":
		for para in str(d.body).split("\n"):
			_wrap(para, font, P.CREAM)
	if str(d.get("odds", "")) != "":
		_wrap(str(d.odds), font, ODDS)
	for para in str(d.get("detail", "")).split("\n"):
		if para != "":
			_wrap(para, font, P.DIM)
	if str(d.get("foot", "")) != "" and d.get("others", []).is_empty():
		_wrap(str(d.foot), font, d.get("foot_col", P.GOLD))
	# A stack of chips on one square: a row each (icon, name, level), then what it does.
	for o in d.get("others", []):
		_lines.append(["", P.CREAM, o])
		for para in str(o.body).split("\n"):
			_wrap(para, font, P.CREAM)
		if str(o.get("odds", "")) != "":
			_wrap(str(o.odds), font, ODDS)
		for para in str(o.get("detail", "")).split("\n"):
			if para != "":
				_wrap(para, font, P.DIM)
		if str(o.get("foot", "")) != "":
			_wrap(str(o.foot), font, o.get("foot_col", P.GOLD))
	if str(d.get("foot", "")) != "" and not d.get("others", []).is_empty():
		_wrap(str(d.foot), font, d.get("foot_col", P.GOLD))
	if d.get("pinned", false):
		_wrap("PINNED: press P (or middle-click) to unpin.", font, P.DIM)
	_h = _measure()
	# Too tall for the screen (a crowded square): drop the fine print, keeping every chip's
	# name, facts, description and odds; at Large text, drop the odds next if it's still too tall.
	for drop in [P.DIM, ODDS]:
		if _h > P.H - 8:
			var keep := []
			for l in _lines:
				if (l.size() > 2 and l[2] is Dictionary) or l[1] != drop:
					keep.append(l)
			_lines = keep
			_h = _measure()
	var w: float = _d.w
	size = Vector2(w, _h)
	var pos := at + Vector2(14, 10)
	if P.text_level >= 1 and P.portrait:
		# A wide card on a phone: centred, above or below the finger, whichever has room.
		pos.x = (P.W - w) / 2.0
		pos.y = at.y + 18 if at.y + 18 + _h <= P.H - 4 else at.y - 18 - _h
		pos.y = clampf(pos.y, 4.0, maxf(4.0, P.H - 4 - _h))
	else:
		if pos.x + w > P.W - 4:
			pos.x = at.x - w - 14
		pos.x = clampf(pos.x, 4.0, maxf(4.0, P.W - 4 - w))
		if pos.y + _h > P.H - 4:
			pos.y = maxf(4.0, P.H - 4 - _h)
	position = pos.floor()
	visible = true
	queue_redraw()


func _measure() -> float:
	var h: float = PAD * 2 + _d.head
	for l in _lines:
		h += _d.row if l.size() > 2 and l[2] is Dictionary else _d.lh
	return h


func hide_card() -> void:
	visible = false


## Word-wrap a paragraph into lines of [text, colour, words]: `words` holds each word's own
## colour, so the amounts (money, multipliers, Take) stand out in every description.
func _wrap(text: String, font: Font, col: Color) -> void:
	# Measured the way _draw lays it out: word by word, a space's width between.
	var sp: float = font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, _d.fs).x
	var room: float = _d.w - PAD * 2
	var line := ""
	var lw := 0.0
	var words := []
	for pr in P.amount_words(text, col):
		var word: String = pr[0]
		var ww: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _d.fs).x
		if line != "" and lw + sp + ww > room:
			_lines.append([line, col, words])
			line = word
			lw = ww
			words = [pr]
		else:
			lw = ww if line == "" else lw + sp + ww
			line = word if line == "" else line + " " + word
			words.append(pr)
	_lines.append([line, col, words])


func _draw() -> void:
	if data.is_empty():
		return
	var fs: int = _d.fs
	var w: float = _d.w
	var kz: float = P.text_k()   # 0 SMALL, 0.5 MEDIUM, 1 LARGE
	var r := Rect2(Vector2.ZERO, size)
	var col: Color = data.get("col", P.GOLD)
	var rar: String = rarity_of_data(data)
	Art.rbox(self, r.grow(2), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 6)
	Art.card(self, r, col, 1.0, 5, false)
	if rar == "legendary" or rar == "mythic":   # the frame shimmers while the card is open
		var tt := Time.get_ticks_msec() / 1000.0
		Art.rbox(self, r.grow(1), Color(0, 0, 0, 0), P.GOLD.lerp(P.CREAM, 0.5 + 0.5 * sin(tt * 4.0)) if rar == "legendary" else P.mythic(), 6, 1)
		var per: float = 2.0 * (size.x + size.y)
		var dd: float = fmod(tt * 120.0, per)
		var sp := Vector2(dd, -1) if dd < size.x else (Vector2(size.x, dd - size.x) if dd < size.x + size.y else (Vector2(size.x - (dd - size.x - size.y), size.y) if dd < 2 * size.x + size.y else Vector2(-1, per - dd)))
		draw_rect(Rect2(sp - Vector2(1.5, 1.5), Vector2(3, 3)), Color.WHITE)
	if data.get("pinned", false):   # a red map pin in the top corner
		var pc := Vector2(size.x - 8, 6)
		draw_line(pc, pc + Vector2(-3, 6), P.CREAM, 1.0)
		draw_circle(pc, 3.0, P.DANGER)
		draw_circle(pc + Vector2(-0.8, -0.8), 1.0, Color(1, 1, 1, 0.7))
	# The header: a soft band in the card's colour behind the icon, name and facts.
	var hb: float = _d.head + 2
	Art.rbox(self, Rect2(3, 3, size.x - 6, hb), Color(col, 0.16 if rar in ["rare", "legendary", "mythic"] else 0.08), Color(0, 0, 0, 0), 3)
	draw_rect(Rect2(PAD, hb + 4, size.x - PAD * 2, 1), Color(col, 0.35))
	var icon: String = data.get("icon", "")
	var tx := PAD
	var it: float = lerpf(22.0, 40.0, kz)
	if icon != "":
		Art.rbox(self, Rect2(PAD, PAD, it, it), Color("#1a120e"), Color(col, 0.5), 3)
		Art.icon(self, icon, Vector2(PAD + it / 2.0, PAD + it / 2.0), _d.icon)
		tx = PAD + it + 6
	var font := P.read_font()
	var bw := 0.0
	if rar in ["rare", "legendary", "mythic"]:   # a RARE / LEGENDARY / MYTHIC badge at the header's right
		var bt: String = rar.to_upper()
		bw = font.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 6
		var bc: Color = P.rarity_col(rar)
		var bls: int = P.label_size()
		Art.rbox(self, Rect2(w - PAD - bw, PAD, bw, bls + 2), bc, bc.lightened(0.4), 2)
		draw_string(font, Vector2(w - PAD - bw + 3, PAD + bls), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, bls, Color("#120a06"))
		bw += 4
	draw_string(font, Vector2(tx, PAD + lerpf(9.0, 17.0, kz)), str(data.get("title", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - tx - PAD - bw, fs, col)
	draw_string(font, Vector2(tx, PAD + lerpf(20.0, 37.0, kz)), str(data.get("sub", "")), HORIZONTAL_ALIGNMENT_LEFT, w - tx - PAD, fs, P.CYAN)
	var y: float = PAD + _d.head + lerpf(9.0, 16.0, kz)
	for l in _lines:
		if l.size() > 2 and l[2] is Dictionary:   # another chip on this square
			var o: Dictionary = l[2]
			draw_rect(Rect2(PAD, y - lerpf(6.0, 12.0, kz), w - PAD * 2, 1), Color(col, 0.35))
			Art.icon(self, o.icon, Vector2(PAD + 6, y + lerpf(4.0, 2.0, kz)), 1)
			var sw: float = font.get_string_size(str(o.sub), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2(PAD + 16, y + 7), str(o.title).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - PAD * 2 - 20 - sw, fs, o.get("col", col))
			draw_string(font, Vector2(w - PAD - sw, y + 7), str(o.sub), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, P.CYAN)
			y += _d.row
			continue
		var x: float = PAD
		var sp: float = font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		for pr in l[2]:   # word by word, each in its own colour
			draw_string(font, Vector2(x, y), pr[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, pr[1])
			x += font.get_string_size(pr[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + sp
		y += _d.lh


## The rarity of what a card shows (its icon's item), "" when it isn't an item with one.
static func rarity_of_data(d: Dictionary) -> String:
	if d.has("rarity"):   # set by the card's maker when the picture is borrowed (a favour drawn with a rule's icon)
		return str(d.rarity)
	var id: String = str(d.get("icon", ""))
	if d.has("others"):
		return ""
	if id.begins_with("ball:"):
		return Content.BALLS.get(id.substr(5).split(":")[0], {}).get("rarity", "")
	if Content.CHIPS.has(id) or Content.UPGRADES.has(id) or Content.HOUSE_RULES.has(id):
		return Content.rarity_of(id)
	return ""


func _process(_delta: float) -> void:
	if visible and (rarity_of_data(data) in ["legendary", "mythic"] or Art.is_live_icon(str(data.get("icon", "")))):
		queue_redraw()


# --- Builders -------------------------------------------------------------------------------

## The dim rules lines under a chip's one-line description: where it goes, how it scales, the fine print.
static func chip_detail(kind: String) -> String:
	var spec: Dictionary = Content.CHIPS.get(kind, Content.UPGRADES.get(kind, {}))
	var out := []
	for t in [Content.place_hint(kind), Content.scale_hint(kind), str(spec.get("more", ""))]:
		if t != "":
			out.append(t)
	if Content.arrival_level(kind) > 1:
		out.append("%s: arrives at level %d." % [Content.rarity_of(kind).capitalize(), Content.arrival_level(kind)])
	# Every chip is also a bet worth its level on its own spot (unless it never pays odds).
	if Content.CHIPS.has(kind) and kind != "perm":
		var hint: String = Content.place_hint(kind)
		if not spec.get("pays_odds", true):
			out.append("It isn't a bet: it never pays odds itself.")
		elif hint.contains("number") or hint.contains("zero"):
			var on: String = spec.get("trigger", {}).get("on", "")
			if on in ["dozen", "column", "grid", "wheel", "digit", "opposite"]:
				out.append("Its bonus fires on other numbers. Its own number pays 35 to 1 x its level.")
			else:
				out.append("Its own number also pays 35 to 1 x its level.")
		elif hint != "":
			out.append("When its bet wins, it also pays that bet's odds x its level.")
	var pals := works_with(kind)
	if not pals.is_empty():
		out.append("Works well with: %s." % ", ".join(pals))
	return "\n".join(out)


## The player's profile (main sets it): hints only name items it has seen, so they never spoil.
static var profile_ref = null


## The chips `kind` pairs well with that the player has already come across (names).
static func works_with(kind: String) -> Array:
	var out := []
	for k in Content.PAIRS.get(kind, []):
		if profile_ref != null and k in profile_ref.seen_items and Content.CHIPS.has(k):
			out.append(Content.CHIPS[k].name)
	return out


## A permanent chip on the felt.
## `live`: on a hover, don't stop to work out how often it pays; use it once it's known
## (the screen works it out a few pockets a frame and shows the card again).
static func for_chip(c, run = null, live: bool = false) -> Dictionary:
	var spec: Dictionary = Content.CHIPS[c.kind]
	var facts := ["LEVEL %d" % c.value]
	if c.copies > 1:
		facts.append("%d STACKED" % c.copies)
	var set_n: int = run.felt.set_size(c.kind) if run != null else 0
	if set_n > 1:
		facts.append("SET x%d" % set_n)
	if c.mod != "":
		facts.append(Content.REFINES[c.mod].name.to_upper())
	if c.flaw != "":
		facts.append(Content.FLAWS[c.flaw].name.to_upper())
	var body: String = spec.desc
	if set_n > 1:
		body += "\nSet of %d: each copy plays %d level%s higher." % [set_n, run.felt.set_bonus(c.kind), "" if run.felt.set_bonus(c.kind) == 1 else "s"]
	if c.mod != "":
		body += "\n%s: %s" % [Content.REFINES[c.mod].name, Content.REFINES[c.mod].desc]
	if c.flaw != "":
		body += "\n%s: %s" % [Content.FLAWS[c.flaw].name, Content.FLAWS[c.flaw].desc]
	var d := {"icon": c.kind, "title": spec.name, "sub": "  ".join(facts), "body": body, "col": _rar_col(c.kind),
		"detail": chip_detail(c.kind)}
	if run != null:
		var hc := hit_chance(run.felt, c, not live)
		if hc == "" and live and Preview.chip_pays_cached(run.felt, c.id) == null:
			hc = "Working out how often it pays..."
		d.odds = hc
	if run != null and c.id == run.felt.frozen_id:
		d.foot = "Frozen by the Enforcer: pays nothing this table."
		d.foot_col = P.DANGER
	elif run != null and run.is_fresh(c.id):
		d.foot = "Placed this turn: free to pick up until the spin."
		d.foot_col = P.CYAN
		facts.append("NEW")
		d.sub = "  ".join(facts)
	return d


## The chips you own on one square. A single chip gets its full card; a stack gets a short
## list, one row per chip: its name, level and one-line summary.
static func for_square(perms: Array, run = null, live: bool = true) -> Dictionary:
	if perms.size() == 1:
		return for_chip(perms[0], run, live)
	var rows := []
	var notes := []
	for c in perms:
		var tags := ["LV %d" % c.value]
		if c.copies > 1:
			tags.append("x%d" % c.copies)
		if c.mod != "":
			tags.append(Content.REFINES[c.mod].name.to_upper())
		if c.flaw != "":
			tags.append(Content.FLAWS[c.flaw].short)
		rows.append({"icon": c.kind, "title": Content.CHIPS[c.kind].name, "sub": "  ".join(tags),
			"body": Content.CHIPS[c.kind].desc, "col": _rar_col(c.kind)})
		if run != null and c.id == run.felt.frozen_id:
			notes.append("Frozen: %s pays nothing this table." % Content.CHIPS[c.kind].name)
	var d := {"icon": perms[0].kind, "title": "%d chips here" % perms.size(), "sub": "", "body": "", "col": P.GOLD, "others": rows}
	if not notes.is_empty():
		d.foot = " ".join(notes)
		d.foot_col = P.DANGER
	elif run != null and perms.any(func(c): return run.is_fresh(c.id)):
		d.foot = "Chips placed this turn are free to pick up until the spin."
		d.foot_col = P.CYAN
	return d


## "Pays on 18 of 37 spins (49%)": how often a chip on the felt scores anything.
static func hit_chance(felt, c, wait: bool = true) -> String:
	var known = Preview.chip_pays_cached(felt, c.id)
	if known == null and not wait:
		return ""
	var ps: Array = known if known != null else Preview.chip_pays_on(felt, c.id)
	if ps.is_empty():
		return ""
	var q := 0.0
	for p in ps:
		q += felt.pocket_chance(p)
	if felt.board.def.get("twin", false):   # either of two balls
		return "Pays on %d of %d pockets: %d%% of spins (2 balls)." % [ps.size(), felt.board.pockets.size(), int(round(100.0 * (1.0 - pow(1.0 - q, 2))))]
	if not felt.weights.is_empty():
		return "Pays on %d of %d pockets (%d%% with the crooked ones)." % [ps.size(), felt.board.pockets.size(), int(round(100.0 * q))]
	return "Pays on %d of %d spins (%d%%)." % [ps.size(), felt.board.pockets.size(), int(round(100.0 * q))]


## A chip waiting in the rack ({kind, value, flaw?, mod?, copies?}).
static func for_item(item: Dictionary) -> Dictionary:
	var spec: Dictionary = Content.CHIPS[item.kind]
	var facts := ["IN YOUR RACK"]
	if item.value > 1:
		facts.append("LEVEL %d" % item.value)
	if item.get("flaw", "") != "":
		facts.append(Content.FLAWS[item.flaw].name.to_upper())
	var body: String = spec.desc
	if item.get("flaw", "") != "":
		body += "\n%s: %s" % [Content.FLAWS[item.flaw].name, Content.FLAWS[item.flaw].desc]
	return {"icon": item.kind, "title": spec.name, "sub": "  ".join(facts), "body": body, "col": _rar_col(item.kind),
		"detail": chip_detail(item.kind), "foot": "Click, then a lit spot (or drag it). Copies on other spots make a SET.", "foot_col": P.CYAN}


## A chip on offer somewhere that isn't the counter: a free chip, the stash, an opening pick.
static func for_offer(kind: String, label: String, foot: String = "") -> Dictionary:
	var spec: Dictionary = Content.CHIPS[kind]
	return {"icon": kind, "title": spec.name, "sub": label, "body": spec.desc, "col": _rar_col(kind),
		"detail": chip_detail(kind), "foot": foot, "foot_col": P.CYAN}


## Anything on the Cage counter (chip, felt upgrade, House Rule, favour, voucher, loan).
static func for_stock(run, i: int) -> Dictionary:
	var item: Dictionary = run.shop.stock[i]
	var icon: String = item.id
	var sub := Content.rarity_of(item.id).to_upper() if item.type in ["chip", "rule", "upgrade"] else ""
	var detail := ""
	match item.type:
		"chip":
			detail = chip_detail(item.id)
			sub += "  CHIP"
		"upgrade":
			detail = chip_detail(item.id)
			sub += "  FELT UPGRADE"
		"rule":
			detail = str(Content.HOUSE_RULES[item.id].get("more", ""))
			sub += "  HOUSE RULE"
			if item.get("level_up", false):
				sub += "  -  LEVEL UP"
				detail = "You own it: this levels it up (no slot needed). Its bonus counts once more per level; multipliers multiply again.\n" + detail
		"favour":
			icon = Content.FAVOURS[item.id].icon
			sub = "FAVOUR (NEXT TABLE)"
		"voucher":
			icon = Content.VOUCHERS[item.id].icon
			detail = str(Content.VOUCHERS[item.id].get("more", ""))
			sub = "PERK (WHOLE RUN)"
		"trick":
			icon = item.icon
			detail = str(Content.TRICKS[item.id].get("more", "")) + ("\n" if Content.TRICKS[item.id].has("more") else "") \
				+ "You hold %d at most; play them at the table before a spin." % Content.TRICK_SLOTS
			sub = "TRICK (SINGLE USE)"
		"loan":
			icon = "loan"
			sub = "LOAN"
		"ball":
			icon = item.icon
			sub = Content.BALLS[item.id].rarity.to_upper() + "  BALL"
			var ench: String = item.get("eng", "")
			if ench != "":
				sub += "  -  %s ENCHANT" % Content.ENCHANTS[ench].rarity.to_upper()
			detail = "Your bag holds a ball for each throw. Drag this onto the ball it should replace."
			if ench != "":
				detail = "Arrived enchanted: the enchant stays on this ball for good.\n" + detail
		"engraving":
			icon = item.icon
			sub = "ENGRAVING"
			detail = "Goes on a ball in your bag (one enchantment per ball)."
	var hints: Array = run.item_hints(item) if item.type not in ["ball", "engraving"] else []
	if item.type in ["chip", "rule", "upgrade"] and not item.get("sold", false):
		hints += Preview.cage_hints(run, item).lines   # what it adds to your build, per spin
	if not hints.is_empty():
		detail += ("\n" if detail != "" else "") + "\n".join(hints)
	var mk: int = run.price_markup(item)
	if mk > 0 and not item.get("sold", false):
		detail += ("\n" if detail != "" else "") + "List $%d, +$%d Cage markup (later nights%s)." % [item.price, mk, ", kinds of chip you own" if item.type == "chip" and run.owned_kinds() >= Content.CHIP_CROWD else ""]
	var block: String = run.buy_block(i)
	var foot := ""
	var fcol := P.GOLD
	if block != "":
		foot = block
		fcol = P.DANGER if block != "Sold." else P.DIM
	elif item.type == "chip" or item.type == "upgrade":
		foot = "%s  Drag it into your RACK (or onto the felt) to buy." % run.price_text(item)
	elif item.type in ["ball", "engraving"]:
		foot = "%s  Drag it onto the ball in your BAG it should %s." % [run.price_text(item), "replace" if item.type == "ball" else "go on"]
	else:
		foot = "%s  Drag it into your RACK to buy." % run.price_text(item)
	return {"icon": icon, "title": run.item_name(item), "sub": sub.strip_edges(), "body": run.item_desc(item),
		"col": _rar_col(item.id) if item.type in ["chip", "rule", "upgrade"] else (P.CYAN if item.type in ["ball", "engraving"] else P.VIOLET),
		"detail": detail, "foot": foot, "foot_col": fcol,
		"rarity": Content.rarity_of(item.id) if item.type in ["chip", "rule", "upgrade"] else ("" if item.type != "ball" else _ball_rarity(item))}


## A plain titled card for choices that aren't items (routes, refine paths, bonuses).
static func for_text(title: String, sub: String, body: String, icon: String = "", detail: String = "") -> Dictionary:
	return {"icon": icon, "title": title, "sub": sub, "body": body, "col": P.GOLD, "detail": detail, "rarity": ""}


## Any item by id (chip, House Rule, felt upgrade, voucher), for the Pawn Shop and the Casebook.
static func for_id(id: String, sub: String = "") -> Dictionary:
	if Content.CHIPS.has(id):
		return for_offer(id, sub if sub != "" else Content.rarity_of(id).to_upper() + "  CHIP")
	if Content.HOUSE_RULES.has(id):
		var d := for_rule(id)
		if sub != "":
			d.sub = sub
		return d
	if Content.UPGRADES.has(id):
		return {"icon": id, "title": Content.UPGRADES[id].name, "sub": sub if sub != "" else "FELT UPGRADE",
			"body": Content.UPGRADES[id].desc, "col": _rar_col(id), "detail": chip_detail(id)}
	if Content.VOUCHERS.has(id):
		return for_voucher(id)
	if Content.BALLS.has(id):
		var b: Dictionary = Content.BALLS[id]
		return {"icon": "ball:" + id, "title": b.name, "sub": sub if sub != "" else b.rarity.to_upper() + "  BALL",
			"body": b.desc, "col": P.CYAN, "detail": "Goes in your bag at the Ballmaker's window."}
	return {}


static func for_rule(id: String, built_in: bool = false) -> Dictionary:
	var r: Dictionary = Content.HOUSE_RULES[id]
	var sub := "BUILT INTO THE WHEEL" if built_in else ("TROPHY HOUSE RULE" if r.get("trophy", false) else "HOUSE RULE")
	var detail := str(r.get("more", ""))
	if not built_in and id in Content.LEVELLING_RULES:
		detail = (detail + "\n" if detail != "" else "") + "Buy it again to level it: a bonus counts once more per level; a x multiplies again."
	return {"icon": id, "title": r.name, "sub": sub, "body": r.desc, "col": _rar_col(id), "detail": detail}


static func for_voucher(id: String) -> Dictionary:
	var v: Dictionary = Content.VOUCHERS[id]
	return {"icon": v.icon, "title": v.name, "sub": "PERK (WHOLE RUN)", "body": v.desc, "col": P.VIOLET, "detail": str(v.get("more", ""))}


## An enchanted ball shows the rarer of its ball and its enchant.
static func _ball_rarity(item: Dictionary) -> String:
	var r: String = Content.BALLS[item.id].rarity
	var e: String = item.get("eng", "")
	if e != "":
		var er: String = Content.ENCHANTS[e].rarity
		if ["common", "rare", "legendary", "mythic"].find(er) > ["common", "rare", "legendary", "mythic"].find(r):
			r = er
	return r


static func _rar_col(id: String) -> Color:
	match Content.rarity_of(id):
		"rare":
			return P.CYAN
		"legendary":
			return P.GOLD
		"mythic":
			return P.mythic()
	return P.LINE


## A Trick held at the table (slot `i`), for its hover card.
static func for_trick(id: String) -> Dictionary:
	var t: Dictionary = Content.TRICKS[id]
	var d := for_text(t.name, "TRICK (SINGLE USE)", t.desc, "trick:" + id)
	if t.has("more"):
		d.detail = str(t.more)
	return d
