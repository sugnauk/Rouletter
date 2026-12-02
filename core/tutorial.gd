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
	# --- Table 1, the Floor: the highlight reel, roulette from zero, then the game's twist -------------
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "Welcome to the Gilded Ace! I'm Uncle Wei. Before the boring bits, watch what a good night looks like.", "target": "", "mood": "smile"}]},
	{"screen": "table", "want": "reel", "point": "", "say": []},
	{"screen": "table", "want": "talk", "point": "wheel", "say": [
		{"who": "Auntie Mei", "text": "And I'm Auntie Mei, his wife. Never played roulette? Easy. This is the wheel.", "target": "wheel", "mood": "smile"},
		{"who": "Auntie Mei", "text": "It has 37 pockets: the numbers 1 to 36, each red or black, and one green 0.", "target": "wheel", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "We throw a ball. It lands in one pocket, and that's the winning number.", "target": "wheel", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "This table is the felt. It has the same numbers. You put chips where you think the ball will land.", "target": "felt", "mood": "point", "key": true}]},
	{"screen": "table", "want": "talk", "point": "felt:RED", "say": [
		{"who": "Uncle Wei", "text": "Bet on one number and it rarely wins, but it pays 35 times your chip.", "target": "felt:S17", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "The big boxes round the edge are outside bets. RED is half the numbers: it wins often, pays 1 for 1.", "target": "felt:RED", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Safer bets pay less, long shots pay more. That's all of roulette.", "target": "felt", "mood": "smile"}]},
	{"screen": "table", "want": "talk", "point": "hud", "say": [
		{"who": "Auntie Mei", "text": "Every win adds to your score, the Take. Up here: the Take this table wants from you.", "target": "hud", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "You get a few balls per table. Reach that Take before they run out and you move on.", "target": "balls", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "You get {stack} chips to bet with here. Lost bets are gone, and leftovers don't come with you.", "target": "stack", "mood": "no", "key": true},
		{"who": "Uncle Wei", "text": "So spend them! I saved mine for the next table once. Never again.", "target": "stack", "mood": "surprised", "other": "wink"}]},
	{"screen": "table", "want": "bet_even", "point": "felt:RED", "status": "Tap RED or BLACK to bet on it.", "say": [
		{"who": "Auntie Mei", "text": "Start safe, on the outside. Tap RED, like me: half the numbers win for you.", "target": "felt:RED", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Or BLACK, like a sensible person. Pick a side!", "target": "felt:BLACK", "mood": "point", "other": "no"}]},
	{"screen": "table", "want": "bet_box", "point": "felt:{box}", "status": "Now bet on a dozen or a column.", "say": [
		{"who": "Auntie Mei", "text": "Another outside bet. A dozen is 12 numbers in a row: 1 to 12, 13 to 24 or 25 to 36.", "target": "felt:DOZ2", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "A column is one line of 12 across the felt. Dozens and columns pay 2 for 1.", "target": "felt:{box}", "mood": "point", "key": true},
		{"who": "Wei & Mei", "text": "Covering lots of numbers is how you start. Put a chip on one!", "target": "felt:{box}", "mood": "wink"}]},
	{"screen": "table", "want": "spin", "point": "spin", "status": "Press SPIN.", "say": [
		{"who": "Uncle Wei", "text": "Two bets down, lots of numbers covered. Press SPIN and watch the ball.", "target": "spin", "mood": "point"}]},
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Wei & Mei", "text": "Both bets won!", "target": "hud", "mood": "surprised"},
		{"who": "Auntie Mei", "text": "The ball landed on your colour and in your dozen or column. Both wins went into your Take.", "target": "hud", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "Your bets stay down for the next ball. {left} chips left to bet with.", "target": "stack", "mood": "talk"}]},
	{"screen": "table", "want": "place_kit", "point": "rack", "status": "Put your Box Office on {box_name} (the lit box).", "say": [
		{"who": "Uncle Wei", "text": "Now what real roulette doesn't have: felt chips. These two in your rack.", "target": "rack", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "A felt chip stays on the table all run and pays every time its spot wins, with no bet needed.", "target": "rack", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "Tap the Box Office, then tap {box_name}. It pays whenever that box wins.", "target": "felt:{box}", "mood": "point"},
		{"who": "Uncle Wei", "text": "And put the Magnet on one of your numbers. It pulls near misses in.", "target": "rack", "mood": "wink"}]},
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "That chip pays all night for free. Building up felt chips is the whole game.", "target": "felt:{box}", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "Now play the table out. Bet on {area} too, so your bets and your felt chip win together.", "target": "spin", "mood": "wink"}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- Cage 1: the shop and money ------------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Table paid! This is the Cage, the shop. Your cash buys felt chips and things that last all run.", "target": "counter", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "Cash you keep earns interest: +$1 for every $5 you hold when you clear a table, up to $5.", "target": "", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "My green PICK tags fit your {build}. The gold BEST tag is the one I'd buy.", "target": "counter", "mood": "point"}]},
	{"screen": "shop", "want": "buy", "point": "counter", "status": "Drag an item into your RACK (or onto the felt) to buy it.", "say": [
		{"who": "Uncle Wei", "text": "To buy, drag it into your RACK, or straight onto the felt. Tapping only shows what it does.", "target": "rack", "mood": "point", "key": true}]},
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Don't spend down to nothing: a cushion earns interest.", "target": "", "mood": "no"},
		{"who": "Uncle Wei", "text": "Nothing good? Reroll for new stock. It costs a bit more each time.", "target": "counter", "mood": "wink"}]},
	{"screen": "shop", "want": "leave", "point": "next", "status": "Press NEXT TABLE when you're ready.", "say": [
		{"who": "Auntie Mei", "text": "Next table you get a fresh {next} chips to bet with. Off you go.", "target": "next", "mood": "smile"}]},
	# --- Table 2, the High Roller: one area, so everything wins together ------------------------------------
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "The High Roller table wants a bigger Take. Bets scattered everywhere won't get you there.", "target": "hud", "mood": "talk"},
		{"who": "Auntie Mei", "text": "The trick: pick one area and put everything there. Felt chips, bets, the lot.", "target": "felt:{box}", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Then one ball pays all of them at once, and chips that pay for each other start adding up.", "target": "felt:{box}", "mood": "smile", "key": true},
		{"who": "Auntie Mei", "text": "Your {build} lives on {area}. I've lit it up. Bet there.", "target": "felt:{box}", "mood": "smile", "other": "no"}]},
	{"screen": "table", "want": "bet_area", "point": "felt:{box}", "status": "Bet on your build's area (the lit spots).", "say": []},
	{"screen": "table", "want": "spin_free", "point": "", "say": [
		{"who": "Uncle Wei", "text": "Good. Play it out. And if she's wrong about red, you heard it here.", "target": "spin", "mood": "wink", "other": "no"}]},
	# --- Cage 2: levels and multipliers ---------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "How runs get huge, part one: buy a chip you already have and drop it on its twin. It levels up.", "target": "counter", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "A level 2 chip pays double, level 3 triple. Same spot, more money.", "target": "rack", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "No twin? A Chip Polish puts one level on any chip of yours.", "target": "counter", "mood": "wink"},
		{"who": "Uncle Wei", "text": "Part two: multipliers. x2 doubles the whole spin's Take. Stack a few and it explodes.", "target": "counter", "mood": "smile", "key": true},
		{"who": "Auntie Mei", "text": "Upgrades for the felt too: a Hot column pays 3 for 1 forever. Keep it all on your area.", "target": "counter", "mood": "wink"}]},
	{"screen": "shop", "want": "buy", "point": "counter", "status": "Buy something for your build (a twin, an upgrade, a PICK).", "say": []},
	{"screen": "shop", "want": "leave", "point": "next", "status": "Press NEXT TABLE when you're ready.", "say": [
		{"who": "Uncle Wei", "text": "Next is the Enforcer's table. Don't look at me like that.", "target": "next", "mood": "surprised"}]},
	# --- Table 3, the Enforcer: adapting -------------------------------------------------------------
	{"screen": "table", "want": "talk", "point": "boss", "say": [
		{"who": "Auntie Mei", "text": "Every third table belongs to an Enforcer. Each one changes a rule against you.", "target": "boss", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Read this panel, then play around it. Beat them and you raid their stash.", "target": "boss", "mood": "talk"}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- Cage 3: graduation -------------------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Wei & Mei", "text": "Night one, done! Here's all of it in four rules.", "target": "", "mood": "surprised"},
		{"who": "Auntie Mei", "text": "One: chips to bet with are for this table. Felt chips stay all run. Build the felt.", "target": "rack", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Two: one area. Put your chips and bets on your {build} so one ball pays them all.", "target": "", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "Three: level your chips up, then find multipliers. That's where the millions are.", "target": "counter", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "Four: keep a cushion for interest, and buy what your build needs, not what's shiny.", "target": "", "mood": "wink", "key": true},
		{"who": "Auntie Mei", "text": "Your BUILD checklist is in the run info (i). We'll keep tagging the best buys. Go win.", "target": "", "mood": "smile", "other": "wink"}]},
]

const REFUSE_INSIDE := "Not yet! Start on the outside bets: RED, BLACK, a dozen or a column. Numbers come later."
const REFUSE_AREA := "Not there! Your {build} lives on {area}. Bet on the lit spots so it all wins together."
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
