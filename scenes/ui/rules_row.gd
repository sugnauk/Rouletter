extends RefCounted
## Your House Rule slots, the same in the Cage and at the table: one token per rule you own, then
## a dashed empty slot for each one still free (like the ball bag). The table adds the wheel's own
## rules in front and your perks after a divider.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Content := preload("res://core/content.gd")
const Token := preload("res://scenes/ui/token_button.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")


## Fill `box` with the slots. `main` shows the cards; `ts` is a slot's size. Returns the slot
## controls in order, each with meta "rule" (the rule's id, or "" for an empty slot) and
## "built_in" (a wheel's own rule: not in a slot, can't be sold or swapped).
static func fill(box: Container, main, run, ts: float, with_wheel: bool = false) -> Array:
	for c in box.get_children():
		c.queue_free()
	var out: Array = []
	var rules: Array = (run.felt.wheel_rules if with_wheel else []) + run.felt.house_rules
	for r in rules:
		var tok = Token.new(r, Vector2(ts, ts))
		tok.level = run.felt.rule_level(r)
		var built_in: bool = r in run.felt.wheel_rules
		tok.rarity = Content.rarity_of(r)
		tok.no_ribbon = true   # side by side, ribbons would cover each other: the frame shows the rarity
		tok.hover_target = func(_s): main.card_near(tok, InfoCard.for_rule(r, built_in))
		tok.hover_exit = main.hide_card
		tok.set_meta("rule", r)
		tok.set_meta("built_in", built_in)
		box.add_child(tok)
		out.append(tok)
	for k in range(maxi(0, run.relic_slots() - run.felt.house_rules.size())):
		var e := Control.new()
		e.custom_minimum_size = Vector2(ts, ts)
		e.mouse_filter = Control.MOUSE_FILTER_PASS
		e.set_meta("rule", "")
		e.set_meta("built_in", false)
		e.set_meta("lit", false)
		e.draw.connect(func(): empty_slot(e, Rect2(Vector2.ZERO, e.size), bool(e.get_meta("lit", false))))
		e.mouse_entered.connect(func(): main.card_near(e, InfoCard.for_text("EMPTY SLOT", "HOUSE RULE",
			"A House Rule you buy from the Pit Boss goes here. You have %d slots." % run.relic_slots(), "")))
		e.mouse_exited.connect(main.hide_card)
		box.add_child(e)
		out.append(e)
	return out


## An empty slot: a dark well with a dashed edge (gold and pulsing when a rule could drop in).
static func empty_slot(ci: CanvasItem, r: Rect2, lit: bool = false) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var g: float = 0.55 + 0.45 * sin(t * 7.0) if lit else 0.0
	Art.rbox(ci, r.grow(-1.0), Color(0, 0, 0, 0.35) if not lit else Color(P.GOLD, 0.12 + 0.1 * g), Color(0, 0, 0, 0), 3)
	var col: Color = Color(P.GOLD, 0.5 + 0.5 * g) if lit else Color(P.DIM, 0.55)
	var x := 2.0
	while x < r.size.x - 3.0:   # dashes along the edges
		ci.draw_rect(Rect2(r.position.x + x, r.position.y + 1, 2, 1), col)
		ci.draw_rect(Rect2(r.position.x + x, r.end.y - 2, 2, 1), col)
		x += 4.0
	var y := 2.0
	while y < r.size.y - 3.0:
		ci.draw_rect(Rect2(r.position.x + 1, r.position.y + y, 1, 2), col)
		ci.draw_rect(Rect2(r.end.x - 2, r.position.y + y, 1, 2), col)
		y += 4.0
	if lit:
		Art.text(ci, P.font(), r.get_center() + Vector2(0, 3), "+", P.FONT_SMALL, col, true)
