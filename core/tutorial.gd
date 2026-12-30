extends RefCounted
## The guided first night. You learn by playing it: Uncle Wei and Auntie Mei sit in a corner of the
## screen (scenes/ui/coach_card.gd) and never stop the game. Every step is one thing to do, with a
## line of why and a line of what; doing it moves on. Nine lessons (GOALS), ticked off as you go.
##
##   Table 1   one chip on a colour (rigged to win); your two felt chips on it; then a number of that
##             colour, and the ball stops one pocket short of it: your own nudge pays the table.
##   Cage 1    buy something; keep a little cash back.
##   Table 2   a chip on a line; load up four spots; a fair spin; finish it yourself.
##   Cage 2    a reroll on the house, which brings a second Keeper chip: a SET.
##   Table 3   the Enforcer.
##   The end   a late-game felt to spin (core/showcase.gd), then what you've learned on one card.
##
## Pure logic (no UI): the table and Cage ask `allows()` before acting, report actions with `did()`
## and read `step()`. A guided table can't be lost (RunState.safety_net). Texts fill in from the run:
## {colour} {number} {target} {need} {left} {inside} {outside} {cash} ... (see fill()).

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Num := preload("res://core/num.gd")
const Showcase := preload("res://core/showcase.gd")

const DONE_ID := "tutorial_done"

## The nine lessons: the card's title, and the line for each on the closing card.
const GOALS := [
	["FIRST BET", "Land on your chip and you win Take"],
	["FELT CHIPS", "They stay all run and pay for free"],
	["THE NUDGE", "3 a table: move the ball along"],
	["THE CAGE", "Spend some cash, keep some to grow"],
	["LINES", "One chip across two numbers or more"],
	["LOAD UP", "One ball can pay everything together"],
	["SETS", "Copies on other spots level each other up"],
	["THE ENFORCER", "Every third table bends a rule"],
	["THE BIG ONE", "Stack things that win together"],
]

## How many different spots "load up" wants bets on.
const SPREAD := 4

## Each step: the screen it happens on, its lesson (GOALS), what finishes it (`want`), who says it,
## `text` (why), `do` (what; empty when there's nothing to do but play) and where the pointer sits.
##   want: bet_one | place_even | place_perm | bet_number | spin | nudge | bet_line | bet_spread
##         | spin_open | spin_free | buy | reroll | leave | demo | talk | diploma
##   back: a spin step goes back to this one if its bet came off
##   board: a demo felt (Showcase.DEMO index) kept on the table for this step
const STEPS := [
	# --- Table 1 --------------------------------------------------------------------------------
	{"screen": "table", "goal": 0, "want": "bet_one", "point": "felt:RED", "who": "Uncle Wei", "mood": "smile",
		"text": "Welcome to the Gilded Ace! Pick a colour. If the ball lands on it, you win.", "do": "Tap RED or BLACK"},
	{"screen": "table", "goal": 0, "want": "spin", "back": "bet_one", "point": "spin", "who": "Auntie Mei", "mood": "point",
		"text": "One chip on {colour}. Now throw the ball.", "do": "Press SPIN"},
	{"screen": "table", "goal": 1, "want": "place_even", "point": "felt:{colour}", "who": "Uncle Wei", "mood": "surprised",
		"text": "You won! That fills your TAKE, up top. Now a FELT CHIP: it stays all run, for free.", "do": "Tap {colour} to put Even Stevens there"},
	{"screen": "table", "goal": 1, "want": "place_perm", "point": "felt:{colour}", "who": "Auntie Mei", "mood": "point",
		"text": "One more. Chips that win together belong together.", "do": "Put the Keeper chip on {colour} too"},
	{"screen": "table", "goal": 2, "want": "bet_number", "point": "felt:{pick}", "who": "Uncle Wei", "mood": "talk",
		"text": "This table wants {target} Take. A colour pays 1 to 1. A single number pays 35!", "do": "Tap any {colour} number"},
	{"screen": "table", "goal": 2, "want": "spin", "back": "bet_number", "point": "spin", "who": "Auntie Mei", "mood": "wink",
		"text": "If {number} comes up, the number, the colour and both felt chips all pay.", "do": "Press SPIN"},
	{"screen": "table", "goal": 2, "want": "nudge", "point": "nudge", "who": "Uncle Wei", "mood": "surprised",
		"text": "One pocket short! You get 3 nudges a table to move the ball along.", "do": "Tap {number} to nudge it there"},
	{"screen": "table", "goal": 2, "want": "spin_free", "point": "", "who": "Auntie Mei", "mood": "talk",
		"text": "{need} more Take pays the table, and you have {left}. Bet how you like.", "do": ""},
	# --- Cage 1 ---------------------------------------------------------------------------------
	{"screen": "shop", "goal": 3, "want": "buy", "point": "pick", "who": "Auntie Mei", "mood": "smile",
		"text": "Table paid! This is the Cage. You have ${cash}, and what you buy works on every spin from now on.", "do": "Drag an item down onto the felt"},
	{"screen": "shop", "goal": 3, "want": "leave", "point": "next", "who": "Uncle Wei", "mood": "wink",
		"text": "Keep a little back: every ${comps_per} you hold earns $1 a table, up to ${comps_max}.", "do": "Press NEXT TABLE"},
	# --- Table 2 --------------------------------------------------------------------------------
	{"screen": "table", "goal": 4, "want": "bet_line", "point": "felt:{line}", "who": "Uncle Wei", "mood": "point",
		"text": "Fresh chips every spin: {inside} for numbers, {outside} for boxes. On a line, one chip covers both numbers.", "do": "Tap the line between two numbers"},
	{"screen": "table", "goal": 5, "want": "bet_spread", "point": "", "who": "Auntie Mei", "mood": "smile",
		"text": "Now load up round your {colour} chips, so one ball pays the lot.", "do": "Bet on {more} more spots"},
	{"screen": "table", "goal": 5, "want": "spin_open", "point": "spin", "who": "Uncle Wei", "mood": "talk",
		"text": "No help from us this time. Each chip that misses takes 1 off the spin, but never below 0.", "do": "Press SPIN"},
	{"screen": "table", "goal": 5, "want": "spin_free", "point": "", "who": "Auntie Mei", "mood": "wink",
		"text": "{need} more Take, {left}. REBET puts your last bets back for you.", "do": ""},
	# --- Cage 2 ---------------------------------------------------------------------------------
	{"screen": "shop", "goal": 6, "want": "reroll", "point": "reroll", "who": "Uncle Wei", "mood": "wink",
		"text": "Nothing you fancy? REROLL swaps the goods for new ones. This one's on me.", "do": "Press REROLL"},
	{"screen": "shop", "goal": 6, "want": "buy", "point": "twin", "who": "Auntie Mei", "mood": "surprised",
		"text": "Another Keeper! On a spot of its own it makes a SET, and both play a level up.", "do": "Drag it onto a number"},
	{"screen": "shop", "goal": 6, "want": "leave", "point": "next", "who": "Uncle Wei", "mood": "surprised",
		"text": "Next is an Enforcer's table. Don't look at me like that.", "do": "Press NEXT TABLE"},
	# --- Table 3 --------------------------------------------------------------------------------
	{"screen": "table", "goal": 7, "want": "spin_free", "point": "boss", "who": "Auntie Mei", "mood": "point",
		"text": "Enforcers bend one rule against you. Read it up there, then play round it. {need} Take to go.", "do": ""},
	# --- Where it's heading ---------------------------------------------------------------------
	{"screen": "table", "goal": 8, "want": "demo", "point": "spin", "board": 0, "who": "Uncle Wei", "mood": "smile",
		"text": "Night one, paid! {goal} Take wins the run. Here's a late felt of ours, to show you how.", "do": "Press SPIN"},
	{"screen": "table", "goal": 8, "want": "talk", "point": "", "board": 0, "who": "Auntie Mei", "mood": "surprised",
		"text": "Every chip on red paid at once. That's the whole game: stack things that win together.", "do": "", "button": "GOT IT"},
	{"screen": "shop", "goal": 8, "want": "diploma", "point": "", "who": "Uncle Wei", "mood": "wink", "text": "", "do": ""},
]

## What the card says instead while the Cage's bonus pick is up.
const BONUS_LINE := "Balls to spare! Pay a table with {early} or more left and you pick a bonus."

const SPOT_LINE := "Short? Not on our first night. Uncle Wei spots you the rest. Just this once!"

const REFUSE := {
	"bet_one": "Just RED or BLACK for now.",
	"place_even": "Not there: on {colour}, with your bet.",
	"place_perm": "Not there: on {colour}, with the other one.",
	"bet_number": "A {colour} number this time: the lit ones.",
	"spin": "All set: press SPIN.",
}

var idx := 0
var active := true
var run_seed := -1       ## the run this tutorial guides (main.tutorial_on checks it still matches)
var wheel_id := ""
var aim := "all_red"     ## the build the guided run leans on: follows the colour you picked
var colour_key := ""     ## RED / BLACK
var number_key := ""     ## the number bet on at table 1 (S<n>)


func step() -> Dictionary:
	return STEPS[idx] if active and idx < STEPS.size() else {}


func want() -> String:
	return step().get("want", "")


func goal() -> int:
	return int(step().get("goal", 0))


## Which screen the current step happens on ("table" or "shop").
func screen() -> String:
	return step().get("screen", "table")


## The demo felt this step keeps on the table (a Showcase.DEMO index), or -1.
func demo_board() -> int:
	return int(step().get("board", -1))


func finish() -> void:
	active = false


func colour() -> String:
	return colour_key if colour_key != "" else "RED"


## Has the nudge been taught? (Till then the table doesn't offer one.)
func nudges_known() -> bool:
	return not active or idx >= index_of("nudge")


static func index_of(w: String) -> int:
	for i in range(STEPS.size()):
		if STEPS[i].want == w:
			return i
	return STEPS.size()


## A spin step whose bet came off goes back to placing it. True if it did.
func check_bets(felt) -> bool:
	var b: String = step().get("back", "")
	if b == "" or felt.bet_value_on(colour() if b == "bet_one" else number_key) > 0:
		return false
	idx = index_of(b)
	return true


## A number of your colour near the middle of the felt, for the pointer.
func _pick(board) -> String:
	for n in range(board.numbers / 2, board.numbers + 1):
		if n > 0 and board.is_red(n) == (colour() == "RED"):
			return "S%d" % n
	return "S1"


## The line the pointer shows: between the number you won with and the one beside it.
func _line(board) -> String:
	var n: int = int(number_key.substr(1)) if number_key != "" else 17
	for k in ["SP%d_%d" % [n, n + 3], "SP%d_%d" % [n - 3, n]]:
		if board.has_bet(k):
			return k
	return "SP17_20"


static func _balls(n: int) -> String:
	return "%d ball%s" % [n, "" if n == 1 else "s"]


## Fill a text's placeholders from the run (null: sample numbers, for the tests).
func fill(text: String, run) -> String:
	if not text.contains("{"):
		return text
	var t: Dictionary = run.table if run != null else {}
	var hand: Dictionary = run.hand_size if run != null else Content.HAND_START
	var spots := 0
	var board = null
	if run != null:
		board = run.felt.board
		spots = bet_spots(run.felt)
	return text.format({"colour": colour(), "number": number_key.substr(1) if number_key != "" else "it",
		"pick": _pick(board) if board != null else "S17", "line": _line(board) if board != null else "SP17_20",
		"target": Num.num(float(t.get("target", 24))), "need": Num.num(maxf(0.0, ceilf(float(t.get("target", 24)) - float(t.get("take", 0))))),
		"left": _balls(int(t.get("spins_left", 6))), "inside": int(hand.get("inside", 4)), "outside": int(hand.get("outside", 4)),
		"more": maxi(1, SPREAD - spots), "cash": int(run.cash) if run != null else 7, "goal": Num.num(Content.GOAL_ACT1),
		"comps_per": Content.COMPS_PER, "comps_max": Content.COMPS_MAX, "early": Content.EARLY_CLEAR_SPINS})


func text(run) -> String:
	if screen() == "shop" and run != null and not run.shop.get("bonus", []).is_empty():
		return fill(BONUS_LINE, run)
	return fill(str(step().get("text", "")), run)


## What to do now, in a few words ("" when it's just play).
func todo(run) -> String:
	if screen() == "shop" and run != null and not run.shop.get("bonus", []).is_empty():
		return "Pick a bonus"
	return fill(str(step().get("do", "")), run)


func point(run) -> String:
	if screen() == "shop" and run != null and not run.shop.get("bonus", []).is_empty():
		return ""
	return fill(str(step().get("point", "")), run)


## How many different spots hold a bet.
static func bet_spots(felt) -> int:
	var spots := {}
	for c in felt.chips:
		if c.is_bet():
			spots[c.bet] = true
	return spots.size()


static func _is_line(key: String) -> bool:
	return key.begins_with("SP") or key.begins_with("ST") or key.begins_with("CO") or key.begins_with("LN")


func _your_number(key: String, board) -> bool:
	return key.begins_with("S") and key.substr(1).is_valid_int() and board != null and int(key.substr(1)) > 0 \
			and board.is_red(int(key.substr(1))) == (colour() == "RED")


## May the player do this now? (Everything goes once the tutorial is over.)
##   action: place | bet | spin | buy | leave | take_back ; key: the felt spot (or "")
func allows(action: String, key: String = "", kind: String = "", board = null) -> bool:
	if action == "leave":   # the Cage: NEXT TABLE waits for this visit's lesson
		return want() in ["", "leave"] or screen() == "table"
	if action == "buy":
		return true
	match want():
		"bet_one":
			return action == "take_back" or (action == "bet" and key in ["RED", "BLACK"])
		"place_even":
			return action == "place" and kind == "even_stevens" and key == colour()
		"place_perm":
			return action == "place" and kind == "perm" and key == colour()
		"bet_number":
			return action == "take_back" or (action == "bet" and _your_number(key, board))
		"spin":
			return action in ["spin", "take_back"]
		"nudge", "talk", "diploma":
			return false
		"demo":
			return action == "spin"
		"bet_line", "bet_spread":
			return action != "spin"
	return true


## Why a move was refused, in a few words.
func refusal(run) -> String:
	return fill(str(REFUSE.get(want(), step().get("do", ""))), run)


## Does this step wait for the player to do something in particular (rather than just play)?
func is_action() -> bool:
	return want() not in ["", "talk", "spin_free", "diploma"]


## The player did something: move on if it was what this step wanted. Returns true on a new step.
##   action: bet | place | spin | nudge | shop | buy | reroll | leave | demo | talk | diploma
##   spots: how many different spots hold a bet now (for bet_spread)
func did(action: String, key: String = "", board = null, spots: int = 0) -> bool:
	var hit := false
	match want():
		"bet_one":
			hit = action == "bet" and key in ["RED", "BLACK"]
			if hit:
				colour_key = key
				aim = "all_red" if key == "RED" else "all_black"
		"place_even", "place_perm":
			hit = action == "place" and key == colour()
		"bet_number":
			hit = action == "bet" and _your_number(key, board)
			if hit:
				number_key = key
		"spin", "spin_open":
			hit = action == "spin"
		"bet_line":
			hit = action == "bet" and _is_line(key)
		"bet_spread":
			hit = action == "bet" and spots >= SPREAD
		"spin_free":
			hit = action == "shop"   # reaching the Cage ends the table part
		var w:
			hit = action == w
	if not hit and action == "shop" and screen() == "table" and want() != "" and demo_board() < 0:
		# The table paid off early (your nudge, or a big spin): on to the Cage's step.
		while idx < STEPS.size() and STEPS[idx].screen == "table" and int(STEPS[idx].get("board", -1)) < 0:
			idx += 1
		hit = true
	elif hit:
		idx += 1
	if idx >= STEPS.size():
		active = false
	return hit


## Every pocket the rigged ball may land in (none: the wheel spins fair). Spin 1: your colour.
## Spin 2: right beside your number, where the other colour is, so nothing pays until you nudge it.
## The demo felt: its big pocket.
func rigged_pockets(board) -> Array:
	if want() == "demo":
		return [int(Showcase.reel(Showcase.DEMO[demo_board()]).pocket)]
	if want() != "spin" or board == null:
		return []
	var red: bool = colour() == "RED"
	if step().get("back", "") == "bet_number" and number_key != "":
		var at: int = board.order.find(int(number_key.substr(1)))
		var out := []
		for d in [1, -1]:
			var q: int = board.order[posmod(at + d, board.order.size())]
			if q <= 0 or board.is_red(q) != red:
				out.append(q)
		return out
	return range(1, board.numbers + 1).filter(func(n): return board.is_red(n) == red)


## Felt spots to light for this step (the same lit/dim look as placing a chip).
func lit_keys(board) -> Array:
	match want():
		"bet_one":
			return ["RED", "BLACK"]
		"place_even", "place_perm":
			return [colour()]
		"bet_number":
			return range(1, board.numbers + 1).map(func(n): return "S%d" % n).filter(func(k): return _your_number(k, board)) if board != null else []
	return []
