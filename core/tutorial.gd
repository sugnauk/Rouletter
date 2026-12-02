extends RefCounted
## The guided first night: Uncle Wei and Auntie Mei (scenes/ui/guides.gd), a pair of high rollers who
## always bet against each other, walk a new player through all three tables of night 1 and the
## Cage after each. Pure logic (no UI): the table and Cage screens ask `allows()` before acting,
## report actions with `did()`, and read `step()` / `lines()` for what to light up and say.
##
## What it teaches, table by table:
##   Table 1  betting chips are a small handful per table that vanish; felt chips stay and are the
##            engine. First bets go on boxes (it insists), the first spin is rigged so both pay.
##   Cage 1   the economy: cash, interest, PICK tags, rerolls.
##   Table 2  focus: put your bets on top of your felt chips, on your build's area.
##   Cage 2   levels (stack twins) and multipliers, the late-game key.
##   Table 3  the Enforcer: read the rule, adapt.
##   Cage 3   graduation: the four rules, the BUILD checklist, and the coach from here on.
## Lines follow the build picked in Wei's reel: {build}, {box} (its column or dozen, as a felt key),
## {box_name}, {area} fill in from it.

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Builds := preload("res://core/builds.gd")
const Coach := preload("res://core/coach.gd")

const DONE_ID := "tutorial_done"

## Box bets the tutorial accepts on table 1 (single numbers and inside bets wait till later).
const BOXES := ["RED", "BLACK", "ODD", "EVEN", "LOW", "HIGH", "DOZ1", "DOZ2", "DOZ3", "COL1", "COL2", "COL3"]

## The build's area in words.
const AREA_TEXT := {"columns": "the middle column", "dozens": "the middle dozen", "all_red": "the red numbers",
	"all_black": "the black numbers", "straights": "a few numbers in the middle column", "even_money": "the odd numbers",
	"areas": "a block of numbers in the middle", "zero": "the zero and its neighbours", "wheel_sector": "one slice of the wheel"}

## Each step: which screen it happens on, what finishes it, the status line while it waits, where
## the pointer sits, and the guides' lines ({who, text, target, mood, other: the listener's mood}).
##   want: talk | reel | bet_even | bet_box | spin | place_kit | spin_free | buy | leave | bet_area
## Text and targets may use {stack} {per} {next} {left} {build} {box} {box_name} {area}.
const STEPS := [
	# --- Table 1, the Floor: betting chips vs felt chips -----------------------------------------
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "A new face at the Gilded Ace! I'm Uncle Wei. I bet black.", "target": "", "mood": "smile"},
		{"who": "Auntie Mei", "text": "I'm Auntie Mei, his wife. I bet red, because I'm right.", "target": "", "mood": "wink"},
		{"who": "Auntie Mei", "text": "Up top: what this table wants paid. Reach it before your balls run out and you move on.", "target": "hud", "mood": "point"},
		{"who": "Uncle Wei", "text": "Three tables a night, the third one nasty. Win enough nights and you've beaten the wheel.", "target": "hud", "mood": "talk"},
		{"who": "Uncle Wei", "text": "First, look where a good run ends up. This is what I built back in my day.", "target": "", "mood": "smile", "other": "no"}]},
	{"screen": "table", "want": "reel", "point": "", "say": []},
	{"screen": "table", "want": "talk", "point": "stack", "say": [
		{"who": "Auntie Mei", "text": "Good, a {build}. Now, two kinds of chip. These are betting chips: {stack} for this table.", "target": "stack", "mood": "point"},
		{"who": "Auntie Mei", "text": "Lose a bet and they're gone. Whatever's left when the table ends is gone too.", "target": "stack", "mood": "no"},
		{"who": "Uncle Wei", "text": "The chips in your rack are felt chips. They stay all run and get stronger. They're the engine.", "target": "rack", "mood": "point"},
		{"who": "Auntie Mei", "text": "Betting chips just get you through the early tables. Felt chips are how runs reach millions.", "target": "rack", "mood": "smile", "other": "wink"}]},
	{"screen": "table", "want": "bet_even", "point": "felt:RED", "status": "Pick a side: bet on RED or BLACK.", "say": [
		{"who": "Auntie Mei", "text": "Start on the boxes. Red covers half the wheel. Bet red, like me.", "target": "felt:RED", "mood": "point"},
		{"who": "Uncle Wei", "text": "Or black, like a sensible person. Pick a side!", "target": "felt:BLACK", "mood": "point", "other": "no"}]},
	{"screen": "table", "want": "bet_box", "point": "felt:{box}", "status": "Now bet on a dozen or a column.", "say": [
		{"who": "Wei & Mei", "text": "Our secret: we bet against each other, so one of us wins every spin.", "target": "", "mood": "wink"},
		{"who": "Auntie Mei", "text": "But that only breaks even. The money's in what you stack on top.", "target": "felt:{box}", "mood": "point"},
		{"who": "Uncle Wei", "text": "A dozen or a column: 12 numbers, pays 2 to 1. Your {build} likes {box_name}.", "target": "felt:{box}", "mood": "smile"}]},
	{"screen": "table", "want": "spin", "point": "spin", "status": "Press SPIN.", "say": [
		{"who": "Uncle Wei", "text": "Two boxes, lots of numbers covered. Go on, press SPIN.", "target": "spin", "mood": "point"}]},
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Wei & Mei", "text": "Both boxes paid!", "target": "hud", "mood": "surprised"},
		{"who": "Auntie Mei", "text": "Every win adds to your Take. Check the list: each line is one thing that paid.", "target": "hud", "mood": "smile"},
		{"who": "Auntie Mei", "text": "{left} betting chips left. Spend them here, they won't follow you.", "target": "stack", "mood": "point"}]},
	{"screen": "table", "want": "place_kit", "point": "rack", "status": "Put your Box Office on {box_name} (the lit box).", "say": [
		{"who": "Uncle Wei", "text": "Now the engine. That ticket in your rack is a Box Office, a felt chip.", "target": "rack", "mood": "point"},
		{"who": "Auntie Mei", "text": "It pays every time its box wins, every spin, all run. Put it on {box_name}, where your {build} lives.", "target": "felt:{box}", "mood": "talk"},
		{"who": "Uncle Wei", "text": "And the Magnet goes on one of your numbers. It pulls near misses in.", "target": "rack", "mood": "wink"}]},
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "There. That chip pays without you betting a thing. That's the whole game: build the felt.", "target": "felt:{box}", "mood": "smile"},
		{"who": "Uncle Wei", "text": "Now finish the table. Bet on {area} so your bets and your felt chips hit together.", "target": "spin", "mood": "wink"}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- Cage 1: the economy ------------------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Paid! This is the Cage. Your winnings buy things that stay: chips, felt upgrades, House Rules.", "target": "counter", "mood": "smile"},
		{"who": "Uncle Wei", "text": "Money you hold earns interest: +$1 for every $5 when you clear a table, up to $5.", "target": "", "mood": "talk"},
		{"who": "Auntie Mei", "text": "See my green PICK tags? Those fit your {build}. BEST is the one I'd buy.", "target": "counter", "mood": "point"}]},
	{"screen": "shop", "want": "buy", "point": "counter", "status": "Drag an item onto the felt (or your rack) to buy it.", "say": [
		{"who": "Uncle Wei", "text": "Drag one onto the felt to buy it and place it in one go. Put it on {area}.", "target": "counter", "mood": "point"}]},
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Don't spend down to nothing. A cushion earns interest, and interest adds up.", "target": "", "mood": "no"},
		{"who": "Uncle Wei", "text": "Nothing good? Reroll for new stock. It costs a bit more each time.", "target": "counter", "mood": "wink"}]},
	{"screen": "shop", "want": "leave", "point": "next", "status": "Press NEXT TABLE when you're ready.", "say": [
		{"who": "Auntie Mei", "text": "Next table you get a fresh {next} betting chips. Off you go.", "target": "next", "mood": "smile"}]},
	# --- Table 2, the High Roller: focus one area --------------------------------------------------
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "The High Roller table wants more. Spreading out won't get you there.", "target": "hud", "mood": "talk"},
		{"who": "Auntie Mei", "text": "Pick one area and pile everything on it. When it hits, it all hits.", "target": "felt:{box}", "mood": "point"},
		{"who": "Auntie Mei", "text": "Your {build} lives on {area}. I've lit it up. Bet there.", "target": "felt:{box}", "mood": "smile", "other": "no"}]},
	{"screen": "table", "want": "bet_area", "point": "felt:{box}", "status": "Bet on your build's area (lit).", "say": []},
	{"screen": "table", "want": "spin_free", "point": "", "say": [
		{"who": "Uncle Wei", "text": "Good. Play it out. And if she's wrong about red, you heard it here.", "target": "spin", "mood": "wink", "other": "no"}]},
	# --- Cage 2: levels and multipliers ---------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Now how runs get big. Buy a chip you already own and drop it on its twin: it levels up.", "target": "counter", "mood": "point"},
		{"who": "Uncle Wei", "text": "A level 3 chip pays three times a level 1. Same spot, triple the money.", "target": "rack", "mood": "talk"},
		{"who": "Auntie Mei", "text": "No twin? A Chip Polish puts one level on any chip of yours. Drop it on the one you love.", "target": "counter", "mood": "wink"},
		{"who": "Auntie Mei", "text": "Then multipliers. Wins add up, multipliers multiply the whole spin. That's the late game.", "target": "counter", "mood": "smile"},
		{"who": "Uncle Wei", "text": "Felt upgrades too: a Hot column pays 3 to 1 forever. Stack it all on one area.", "target": "counter", "mood": "wink"}]},
	{"screen": "shop", "want": "buy", "point": "counter", "status": "Buy something for your build (a twin, an upgrade, a PICK).", "say": []},
	{"screen": "shop", "want": "leave", "point": "next", "status": "Press NEXT TABLE when you're ready.", "say": [
		{"who": "Uncle Wei", "text": "Next is the Enforcer's table. Don't look at me like that.", "target": "next", "mood": "surprised"}]},
	# --- Table 3, the Enforcer: adapting -------------------------------------------------------------
	{"screen": "table", "want": "talk", "point": "boss", "say": [
		{"who": "Auntie Mei", "text": "Every third table belongs to an Enforcer. Each one bends a rule against you.", "target": "boss", "mood": "point"},
		{"who": "Uncle Wei", "text": "Read this panel, then play around it. Beat them and you raid their stash.", "target": "boss", "mood": "talk"}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- Cage 3: graduation -------------------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Wei & Mei", "text": "Night one, done! Here's all of it in four rules.", "target": "", "mood": "surprised"},
		{"who": "Auntie Mei", "text": "One: betting chips are for today. Felt chips are forever. Build the felt.", "target": "rack", "mood": "point"},
		{"who": "Uncle Wei", "text": "Two: one area. Pile your chips and bets on your {build} so it all hits at once.", "target": "", "mood": "talk"},
		{"who": "Auntie Mei", "text": "Three: level your chips up, then find multipliers. That's where the millions are.", "target": "counter", "mood": "smile"},
		{"who": "Uncle Wei", "text": "Four: keep a cushion for interest, and buy what your build needs, not what's shiny.", "target": "", "mood": "wink"},
		{"who": "Auntie Mei", "text": "Your BUILD checklist is in the run info. We'll keep tagging the best buys. Go win.", "target": "", "mood": "smile", "other": "wink"}]},
]

const REFUSE_INSIDE := "Not yet! Boxes first. Single numbers come later."
const REFUSE_AREA := "Not there! Your {build} lives on {area}. Bet where it's lit."
const NUDGE_LOW := "Running low! When your betting chips are gone, only your felt chips can score."
const NUDGE_WHO := "Auntie Mei"

var idx := 0
var active := true
var run_seed := -1       ## the run this tutorial guides (main.tutorial_on checks it still matches)
var wheel_id := ""
var aim := "columns"     ## the build picked in the reel (lines and the lit area follow it)
var colour_key := ""     ## the colour box the player bet on (RED / BLACK)
var box_key := ""        ## the dozen or column they bet on
var col_key := ""        ## where the Box Office went
var nudged := false      ## the low-stack nudge has been given (once per table)


func step() -> Dictionary:
	return STEPS[idx] if active and idx < STEPS.size() else {}


func want() -> String:
	return step().get("want", "")


## Which screen the current step happens on ("table" or "shop").
func screen() -> String:
	return step().get("screen", "table")


func finish() -> void:
	active = false


## Step back to the first step that wants `w` (a bet came off before the first spin).
func back_to(w: String) -> void:
	for i in range(STEPS.size()):
		if STEPS[i].want == w:
			idx = i
			return


## The build's column or dozen on this board (where the Box Office goes).
func box(board) -> String:
	return Coach.best_box(aim, board) if board != null else "COL2"


static func box_name(key: String) -> String:
	if key.begins_with("COL"):
		return ["the bottom column", "the middle column", "the top column"][clampi(int(key.substr(3)) - 1, 0, 2)]
	if key.begins_with("DOZ"):
		return ["the first dozen", "the second dozen", "the third dozen"][clampi(int(key.substr(3)) - 1, 0, 2)]
	return key.to_lower()


## Fill a line's placeholders.
func fill(text: String, board, stack: int = Content.START_STACK, left: int = Content.START_STACK) -> String:
	var per: int = Content.STACK_PER_TABLE
	var bx: String = box(board)
	return text.format({"stack": stack, "per": per, "next": mini(Content.MAX_STACK, stack + per), "left": left,
		"build": Builds.name_of(aim), "box": bx, "box_name": box_name(bx), "area": AREA_TEXT.get(aim, "your numbers")})


## The guides' lines for this step, with the run's numbers and build filled in.
func lines(stack: int, left: int, board = null) -> Array:
	var out := []
	for l in step().get("say", []):
		var d: Dictionary = l.duplicate()
		d.text = fill(str(l.text), board, stack, left)
		d.target = fill(str(l.get("target", "")), board, stack, left)
		out.append(d)
	return out


## The step's status line and pointer, filled in.
func status(board) -> String:
	return fill(str(step().get("status", "")), board)


func point(board) -> String:
	return fill(str(step().get("point", "")), board)


static func is_box(key: String) -> bool:
	return key in BOXES


## May the player do this now? (Everything goes once the tutorial is over.)
##   action: place | bet | spin | buy | leave | take_back ; key: the felt spot (or "")
func allows(action: String, key: String = "", kind: String = "", board = null) -> bool:
	if action == "leave":   # the Cage: NEXT TABLE waits for this visit's lesson
		return want() in ["", "leave"] or screen() == "table"
	if action == "buy":
		return true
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
		"place_kit":
			return (action == "place" and kind == "box_office" and key == box(board)) or (action == "place" and kind == "magnet" and Board.is_straight(key)) \
				or (action == "bet" and is_box(key)) or action == "take_back"
		"bet_area":
			return action == "take_back" or action == "place" or (action == "bet" and board != null and Coach.in_area(aim, board, key))
		"spin_free", "buy", "leave":
			return action in ["place", "bet", "spin", "take_back"]
	return true


## Why a move was refused (Auntie Mei says it).
func refusal(action: String, key: String = "", board = null) -> String:
	if action == "bet" and want() in ["bet_even", "bet_box", "spin", "place_kit"] and not is_box(key):
		return REFUSE_INSIDE
	if action == "bet" and want() == "bet_area":
		return fill(REFUSE_AREA, board)
	return status(board)


## The player did something: move on if it was what this step wanted. Returns true on a new step.
##   action: talk | reel | bet | spin | place | shop | buy | leave
func did(action: String, key: String = "", board = null) -> bool:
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
		"place_kit":
			hit = action == "place" and (key.begins_with("COL") or key.begins_with("DOZ"))
			if hit:
				col_key = key
		"bet_area":
			hit = action == "bet" and board != null and Coach.in_area(aim, board, key)
		"spin_free":
			hit = action == "shop"   # reaching the Cage ends the table part
		"buy":
			hit = action == "buy"
		"leave":
			hit = action == "leave"
	if not hit:
		return false
	idx += 1
	nudged = false if action == "leave" else nudged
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
func lit_keys(board) -> Array:
	match want():
		"bet_even":
			return ["RED", "BLACK"]
		"bet_box":
			return ["DOZ1", "DOZ2", "DOZ3", "COL1", "COL2", "COL3"]
		"place_kit":
			return [box(board)]
		"bet_area":
			return Coach.area_keys(aim, board) if board != null else []
	return []


## A one-off nudge while playing a table out: the stack is nearly spent.
func nudge(stack_left: int) -> String:
	if want() == "spin_free" and not nudged and stack_left <= 5:
		nudged = true
		return NUDGE_LOW
	return ""
