extends RefCounted
## The guided first run: Uncle Wei and Auntie Mei (scenes/ui/guides.gd), a pair of high rollers who
## always bet against each other, walk a brand-new player through one table and the Cage. Pure logic
## (no UI): the table and Cage screens ask `allows()` before acting, report actions with `did()`,
## and read `step()` / `lines()` for what to light up and say.
##
## What it teaches, in order: where runs end up (the highlight reel), that betting chips are a
## small fixed handful per table that doesn't carry over, that first bets go on boxes (it insists),
## and that felt chips are the ones that stay. The first spin is rigged so both box bets pay.

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")

const DONE_ID := "tutorial_done"

## Box bets the tutorial accepts (single numbers and inside bets wait till later).
const BOXES := ["RED", "BLACK", "ODD", "EVEN", "LOW", "HIGH", "DOZ1", "DOZ2", "DOZ3", "COL1", "COL2", "COL3"]

## Each step: what finishes it, the status line while it waits, where the pointer sits, and
## the guides' lines ({who, text, target, mood, other: the listener's mood}). Text may use {stack} (this table's betting chips),
## {per} (more per table cleared), {next} (the next table's stack) and {left} (chips left now).
##   want: talk | reel | bet_even | bet_box | spin | place_col | spin_free | buy | leave
const STEPS := [
	{"want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "Ah, a new face at the Gilded Ace! I'm Uncle Wei. I bet black.", "target": "", "mood": "smile"},
		{"who": "Auntie Mei", "text": "And I'm Auntie Mei, his wife. I bet red, because I'm right.", "target": "", "mood": "wink"},
		{"who": "Auntie Mei", "text": "Up top: what this table wants paid. Reach it before your balls run out.", "target": "hud", "mood": "point"},
		{"who": "Uncle Wei", "text": "Before you touch a chip, let me show you what I built back in my day.", "target": "", "mood": "smile", "other": "no"}]},
	{"want": "reel", "point": "", "say": []},
	{"want": "talk", "point": "stack", "say": [
		{"who": "Auntie Mei", "text": "Now listen. Your betting chips: this table you get {stack}. That's it.", "target": "stack", "mood": "point"},
		{"who": "Auntie Mei", "text": "They're for this table only. Lose a bet and they're gone, and what's left doesn't come with you.", "target": "stack", "mood": "no"},
		{"who": "Uncle Wei", "text": "I saved mine for the next table once. Never again.", "target": "stack", "mood": "surprised", "other": "wink"},
		{"who": "Auntie Mei", "text": "Clear a table and the next one gives you {per} more. Spend them, don't hoard them.", "target": "stack", "mood": "smile"}]},
	{"want": "bet_even", "point": "felt:RED", "status": "Pick a side: bet on RED or BLACK.", "say": [
		{"who": "Auntie Mei", "text": "Start on the boxes. Red covers half the wheel. Bet red, like me.", "target": "felt:RED", "mood": "point"},
		{"who": "Uncle Wei", "text": "Or black, like a sensible person. Pick a side!", "target": "felt:BLACK", "mood": "point", "other": "no"}]},
	{"want": "bet_box", "point": "felt:DOZ2", "status": "Now bet on a dozen or a column.", "say": [
		{"who": "Wei & Mei", "text": "Here's our secret. We always bet against each other, so one of us wins every spin.", "target": "", "mood": "wink"},
		{"who": "Auntie Mei", "text": "But both sides only breaks even. The money's in what you put on top.", "target": "felt:DOZ2", "mood": "point"},
		{"who": "Uncle Wei", "text": "A dozen or a column: 12 numbers, pays 2 to 1. Put some there too.", "target": "felt:DOZ2", "mood": "smile"}]},
	{"want": "spin", "point": "spin", "status": "Press SPIN.", "say": [
		{"who": "Uncle Wei", "text": "Two boxes, lots of numbers covered. Go on, press SPIN.", "target": "spin", "mood": "point"}]},
	{"want": "talk", "point": "", "say": [
		{"who": "Wei & Mei", "text": "Both boxes paid!", "target": "hud", "mood": "surprised"},
		{"who": "Auntie Mei", "text": "That's how the big builds start: boxes first, then you stack them up.", "target": "hud", "mood": "smile"},
		{"who": "Auntie Mei", "text": "Check your stack: {left} left. Use them here, they won't follow you.", "target": "stack", "mood": "point"}]},
	{"want": "place_col", "point": "rack", "status": "Put your Box Office on a column (a lit 2:1 box).", "say": [
		{"who": "Uncle Wei", "text": "Felt chips are different. They stay all run and get stronger. That ticket's a Box Office.", "target": "rack", "mood": "point"},
		{"who": "Auntie Mei", "text": "It pays every time its column wins. Tap it, then a lit 2:1 column.", "target": "rack", "mood": "talk"},
		{"who": "Uncle Wei", "text": "And that Magnet goes on any number. It pulls near misses in.", "target": "rack", "mood": "wink"}]},
	{"want": "spin_free", "point": "", "say": [
		{"who": "Uncle Wei", "text": "Now finish the table. Wins add up, multipliers multiply the lot.", "target": "spin", "mood": "wink"},
		{"who": "Auntie Mei", "text": "And keep to the boxes. Single numbers can wait.", "target": "", "mood": "no", "other": "smile"}]},
	{"want": "buy", "point": "counter", "status": "Drag an item off the counter onto the felt (or your rack) to buy it.", "say": [
		{"who": "Auntie Mei", "text": "The Cage. Spend your winnings on things that stay: chips, felt upgrades, House Rules.", "target": "counter", "mood": "smile"},
		{"who": "Auntie Mei", "text": "See my green PICK tags? Those fit the build you're aiming for.", "target": "counter", "mood": "point"},
		{"who": "Uncle Wei", "text": "Drag one onto the felt to buy and place it, or onto your rack for later.", "target": "rack", "mood": "talk"}]},
	{"want": "leave", "point": "next", "status": "Press NEXT TABLE when you're ready.", "say": [
		{"who": "Auntie Mei", "text": "Next table you get a fresh {next} betting chips. They reset every table.", "target": "next", "mood": "smile"},
		{"who": "Wei & Mei", "text": "We'll be watching. NEXT TABLE when you're ready!", "target": "next", "mood": "wink"}]},
]

const REFUSE_INSIDE := "Not yet! Boxes first. Single numbers come later."
const NUDGE_LOW := "Running low! When your betting chips are gone, only your felt chips can score."
const NUDGE_WHO := "Auntie Mei"

var idx := 0
var active := true
var run_seed := -1       ## the run this tutorial guides (main.tutorial_on checks it still matches)
var wheel_id := ""
var colour_key := ""     ## the colour box the player bet on (RED / BLACK)
var box_key := ""        ## the dozen or column they bet on
var col_key := ""        ## the column the Box Office went on
var nudged := false      ## the low-stack nudge has been given


func step() -> Dictionary:
	return STEPS[idx] if active and idx < STEPS.size() else {}


func want() -> String:
	return step().get("want", "")


func finish() -> void:
	active = false


## Step back to the first step that wants `w` (a bet came off before the first spin).
func back_to(w: String) -> void:
	for i in range(STEPS.size()):
		if STEPS[i].want == w:
			idx = i
			return


## The guides' lines for this step, with the run's numbers filled in.
func lines(stack: int, left: int) -> Array:
	var per: int = Content.STACK_PER_TABLE
	var out := []
	for l in step().get("say", []):
		var d: Dictionary = l.duplicate()
		d.text = str(l.text).format({"stack": stack, "per": per, "next": mini(Content.MAX_STACK, stack + per), "left": left})
		out.append(d)
	return out


static func is_box(key: String) -> bool:
	return key in BOXES


## May the player do this now? (Everything goes once the tutorial is over.)
##   action: place | bet | spin | buy | leave | take_back ; key: the felt spot (or "")
func allows(action: String, key: String = "", kind: String = "") -> bool:
	match want():
		"":
			return true
		"talk", "reel":
			return false
		"bet_even":
			return action == "bet" and key in ["RED", "BLACK"]
		"bet_box":
			return action == "take_back" or (action == "bet" and (key.begins_with("DOZ") or key.begins_with("COL") or key in ["RED", "BLACK"]))
		"spin":
			return action == "spin" or action == "take_back" or (action == "bet" and is_box(key))
		"place_col":
			return (action == "place" and kind == "box_office" and key.begins_with("COL")) or (action == "place" and kind == "magnet" and Board.is_straight(key)) \
				or (action == "bet" and is_box(key)) or action == "take_back"
		"spin_free", "buy":
			return action in ["place", "bet", "spin", "buy", "take_back"]
		"leave":
			return true
	return true


## Why a move was refused (Auntie Mei says it).
func refusal(action: String, key: String = "") -> String:
	if action == "bet" and want() in ["bet_even", "bet_box", "spin", "place_col"] and not is_box(key):
		return REFUSE_INSIDE
	return step().get("status", "")


## The player did something: move on if it was what this step wanted. Returns true on a new step.
func did(action: String, key: String = "") -> bool:
	var hit := false
	match want():
		"talk":
			hit = action == "talk"
		"reel":
			hit = action == "reel"
		"bet_even":
			hit = action == "bet" and key in ["RED", "BLACK"]
			if hit:
				colour_key = key
		"bet_box":
			hit = action == "bet" and (key.begins_with("DOZ") or key.begins_with("COL"))
			if hit:
				box_key = key
		"spin":
			hit = action == "spin"
		"place_col":
			hit = action == "place" and key.begins_with("COL")
			if hit:
				col_key = key
		"spin_free":
			hit = action == "shop"   # reaching the Cage ends the table part
		"buy":
			hit = action == "buy"
		"leave":
			hit = action == "leave"
	if not hit:
		return false
	idx += 1
	if idx >= STEPS.size():
		active = false
	return true


## The rigged first spin: a number of the chosen colour inside the chosen dozen or column, so both
## box bets pay. -99 if there's no such number (then the wheel spins fair).
func rigged_pocket(board) -> int:
	var want_red: bool = colour_key != "BLACK"
	for n in range(1, board.numbers + 1):
		if board.is_red(n) != want_red:
			continue
		if box_key.begins_with("DOZ") and int((n - 1) / 12) != int(box_key.substr(3)) - 1:
			continue
		if box_key.begins_with("COL") and Board.grid_row(n) != int(box_key.substr(3)) - 1:
			continue
		return n
	return -99


## Felt spots to light for this step (the same lit/dim look as placing a chip).
func lit_keys(_board) -> Array:
	match want():
		"bet_even":
			return ["RED", "BLACK"]
		"bet_box":
			return ["DOZ1", "DOZ2", "DOZ3", "COL1", "COL2", "COL3"]
		"place_col":
			return ["COL1", "COL2", "COL3"]
	return []


## A one-off nudge while playing the table out: the stack is nearly spent.
func nudge(stack_left: int) -> String:
	if want() == "spin_free" and not nudged and stack_left <= 5:
		nudged = true
		return NUDGE_LOW
	return ""
