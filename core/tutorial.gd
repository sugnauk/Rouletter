extends RefCounted
## The guided first night: Uncle Wei and Auntie Mei (scenes/ui/guides.gd), a pair of high rollers who
## always bet against each other, walk a new player through all three tables of night 1 and the
## Cage after each. Pure logic (no UI): the table and Cage screens ask `allows()` before acting,
## report actions with `did()`, and read `step()` / `lines()` for what to light up and say.
##
## What it teaches:
##   The demo  three late-game felts (core/showcase.gd), one spin each, counted for real: what a
##             build full of combos does. Steps with a "board" keep that demo felt on the table.
##   Table 1   roulette in plain words; Even Stevens on RED or BLACK, the Number Chip stacked on
##             it, then outside bets with a hedge (your colour + the column full of the other
##             colour). The first spin is rigged so all of it pays.
##   Cage 1    the shop, one area at a time: money, interest, sellers, prices, tags, the rack, rerolls.
##   Table 2   with felt chips down, the first inside bets: single numbers of your colour.
##   Cage 2    making chips stronger (twins, Polish) and x2 chips.
##   Table 3   the Enforcer.
##   Cage 3    graduation: four rules.
## Game words (Take, felt chip, Cage, interest, reroll) are said once, where they're explained;
## after that the guides use plain ones. Lines fill in {stack} {left} {next} {colour} {hedge}
## {hedge_name} {build} {area}.

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Builds := preload("res://core/builds.gd")
const Coach := preload("res://core/coach.gd")
const Showcase := preload("res://core/showcase.gd")

const DONE_ID := "tutorial_done"

## Outside bets: the only bets table 1 takes.
const BOXES := ["RED", "BLACK", "ODD", "EVEN", "LOW", "HIGH", "DOZ1", "DOZ2", "DOZ3", "COL1", "COL2", "COL3"]

## The build's area in words.
const AREA_TEXT := {"columns": "the middle column", "dozens": "the middle dozen", "all_red": "the red numbers",
	"all_black": "the black numbers", "straights": "a few numbers in the middle column", "even_money": "the odd numbers",
	"areas": "a block of numbers in the middle", "zero": "the zero and its neighbours", "wheel_sector": "one slice of the wheel"}

## Each step: which screen it happens on, what finishes it, the status line while it waits, where
## the pointer sits, and the guides' lines ({who, text, target, mood, other: the listener's mood}).
##   want: talk | demo | place_even | place_perm | bet_outside | spin | spin_free | buy | leave | bet_area
##   board: a demo felt (Showcase.DEMO index) kept on the table for this step
const STEPS := [
	# --- The demo: three big felts, one spin each ------------------------------------------------
	{"screen": "table", "want": "talk", "point": "", "board": 0, "say": [
		{"who": "Uncle Wei", "text": "Welcome to the Gilded Ace! I'm Uncle Wei. First, feel a big night.", "target": "", "mood": "smile"},
		{"who": "Auntie Mei", "text": "I'm Auntie Mei. These three tables are rigged to show you. Just watch.", "target": "felt", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "They're the only rigged spins you'll ever get. Well, those and your first ball.", "target": "", "mood": "wink", "key": true}]},
	{"screen": "table", "want": "demo", "point": "spin", "board": 0, "status": "Press SPIN.", "say": [
		{"who": "Auntie Mei", "text": "My red build: all kinds of chips on red, and a Gold ball. SPIN!", "target": "spin", "mood": "point"}]},
	{"screen": "table", "want": "talk", "point": "", "board": 0, "say": [
		{"who": "Auntie Mei", "text": "Red came up, and every chip on red joined in. That's a combo.", "target": "felt", "mood": "smile", "key": true}]},
	{"screen": "table", "want": "demo", "point": "spin", "board": 1, "status": "Press SPIN.", "say": [
		{"who": "Uncle Wei", "text": "My way: one column, packed with chips that feed each other. Spin it!", "target": "spin", "mood": "point"}]},
	{"screen": "table", "want": "talk", "point": "", "board": 1, "say": [
		{"who": "Uncle Wei", "text": "The column hit, and every chip in it paid. The Comet ball added more.", "target": "felt", "mood": "smile", "key": true}]},
	{"screen": "table", "want": "demo", "point": "spin", "board": 2, "status": "Press SPIN.", "say": [
		{"who": "Auntie Mei", "text": "Last one: one block of numbers, full of legendary chips. Spin!", "target": "spin", "mood": "point"}]},
	{"screen": "table", "want": "talk", "point": "", "board": 2, "say": [
		{"who": "Auntie Mei", "text": "LEGENDARY! Every multiplier in that block went off at once.", "target": "felt", "mood": "surprised", "key": true},
		{"who": "Uncle Wei", "text": "Rigged, remember. After your first ball the wheel's fair. Your run now!", "target": "", "mood": "wink", "key": true}]},
	# --- Table 1: roulette in plain words, then your first chips and bets -------------------------
	{"screen": "table", "want": "talk", "point": "wheel", "say": [
		{"who": "Auntie Mei", "text": "Roulette in a minute. The wheel has 37 pockets: 1 to 36 and a green 0.", "target": "wheel", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Each number is red or black. The ball lands in one pocket: that number wins.", "target": "wheel", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "The felt has the same numbers. Put chips where you think it'll land.", "target": "felt", "mood": "point", "key": true}]},
	{"screen": "table", "want": "talk", "point": "felt:RED", "say": [
		{"who": "Uncle Wei", "text": "The big boxes round the edge are outside bets. They win often, pay less.", "target": "felt:RED", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "One number is an inside bet. It rarely wins, but pays 35 to 1.", "target": "felt:S17", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Your score here is the Take. Hit this target before your balls run out.", "target": "hud", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "You get {stack} chips to bet with each table. They don't carry over, so use them.", "target": "stack", "mood": "no", "key": true},
		{"who": "Uncle Wei", "text": "Here's the twist: you never win more chips. Winnings go straight into your Take.", "target": "hud", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "A winning bet comes back to your stack. A losing bet, the house keeps.", "target": "stack", "mood": "point", "key": true}]},
	{"screen": "table", "want": "place_even", "point": "rack", "status": "Put Even Stevens on RED or BLACK.", "say": [
		{"who": "Uncle Wei", "text": "These two are felt chips. They stay all run and pay for free.", "target": "rack", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "Even Stevens pays when its colour wins. Put it on RED or BLACK.", "target": "felt:RED", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "BLACK, obviously.", "target": "felt:BLACK", "mood": "wink", "other": "no"}]},
	{"screen": "table", "want": "place_perm", "point": "felt:{colour}", "status": "Stack your Number Chip on {colour} too.", "say": [
		{"who": "Auntie Mei", "text": "Now stack your Number Chip on {colour} too. That box pays twice.", "target": "felt:{colour}", "mood": "point", "key": true}]},
	{"screen": "table", "want": "bet_outside", "point": "felt:{hedge}", "status": "Bet on {colour} and the lit column.", "say": [
		{"who": "Uncle Wei", "text": "Now bet. Early on, outside bets keep you alive.", "target": "stack", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "Bet on {colour}, and on {hedge_name}: it's full of the other colour.", "target": "felt:{hedge}", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Between them most numbers win. That's a hedge.", "target": "felt:{hedge}", "mood": "smile"}]},
	{"screen": "table", "want": "spin", "point": "spin", "status": "Press SPIN.", "say": [
		{"who": "Uncle Wei", "text": "Good spread. Press SPIN.", "target": "spin", "mood": "point"}]},
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "{colour} came up! Both felt chips paid, and your {colour} bet.", "target": "hud", "mood": "surprised", "key": true},
		{"who": "Uncle Wei", "text": "See? Your winning chips came back, and what they won went into your Take.", "target": "stack", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "Any bet that lost is gone. The house keeps losing chips.", "target": "stack", "mood": "no", "key": true},
		{"who": "Uncle Wei", "text": "Spread your bets and something nearly always pays. Play it out.", "target": "spin", "mood": "wink"}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- Cage 1: the shop, one area at a time ------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Table paid! This is the Cage: the shop between tables.", "target": "counter", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "This is your money. Whatever you don't spend, you keep.", "target": "cash", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "Every $5 you keep earns $1 after each table, up to $5. That's interest.", "target": "cash", "mood": "talk", "key": true},
		{"who": "Uncle Wei", "text": "Each window is a different seller. Some want cash, some want chips.", "target": "vendor", "mood": "point"},
		{"who": "Auntie Mei", "text": "The price is under each item.", "target": "price", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "Green PICK suits your colour. Gold BEST is the one I'd buy.", "target": "pick", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "To buy, drag it into your rack. A tap just shows what it does.", "target": "rack", "mood": "point", "key": true}]},
	{"screen": "shop", "want": "buy", "point": "pick", "status": "Drag an item into your RACK to buy it.", "say": []},
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "Nothing you like? Reroll for new items. It costs more each time.", "target": "reroll", "mood": "wink"},
		{"who": "Auntie Mei", "text": "Keep a little money back: it grows.", "target": "cash", "mood": "no"}]},
	{"screen": "shop", "want": "leave", "point": "next", "status": "Press NEXT TABLE when you're ready.", "say": [
		{"who": "Auntie Mei", "text": "Ready? You get {next} fresh chips to bet with next table.", "target": "next", "mood": "smile"}]},
	# --- Table 2: the first inside bets ------------------------------------------------------------
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "This table wants a bigger score. Spread-out bets won't get there.", "target": "hud", "mood": "talk"},
		{"who": "Auntie Mei", "text": "You've got chips that stay now. Bet on a few {area} too.", "target": "felt", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Then one ball pays your box, your chips and your numbers together.", "target": "felt", "mood": "smile", "key": true}]},
	{"screen": "table", "want": "bet_area", "point": "felt", "status": "Bet on a few {area} (the lit spots).", "say": []},
	{"screen": "table", "want": "spin_free", "point": "", "say": [
		{"who": "Uncle Wei", "text": "Good. Play it out.", "target": "spin", "mood": "wink", "other": "no"}]},
	# --- Cage 2: making chips stronger --------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Buy a chip you already own and drop it on its twin. It levels up.", "target": "rack", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Level 2 pays double, level 3 triple. Same spot, more money.", "target": "rack", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "A Chip Polish makes any chip one level stronger.", "target": "counter", "mood": "wink"},
		{"who": "Uncle Wei", "text": "x2 chips double a whole spin. Collect a few and it explodes.", "target": "counter", "mood": "smile", "key": true},
		{"who": "Auntie Mei", "text": "House Rules change the table in your favour, all run.", "target": "rules", "mood": "point"}]},
	{"screen": "shop", "want": "buy", "point": "pick", "status": "Buy something for your build (a twin, a PICK).", "say": []},
	{"screen": "shop", "want": "leave", "point": "next", "status": "Press NEXT TABLE when you're ready.", "say": [
		{"who": "Uncle Wei", "text": "Next is the Enforcer's table. Don't look at me like that.", "target": "next", "mood": "surprised"}]},
	# --- Table 3: the Enforcer ---------------------------------------------------------------------
	{"screen": "table", "want": "talk", "point": "boss", "say": [
		{"who": "Auntie Mei", "text": "Every third table has an Enforcer. Each one bends a rule against you.", "target": "boss", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Read this, then play around it. Win, and you raid their stash.", "target": "boss", "mood": "talk"}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- Cage 3: graduation ------------------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Wei & Mei", "text": "Night one, done! Four rules to remember.", "target": "", "mood": "surprised"},
		{"who": "Auntie Mei", "text": "One: chips that stay are what win. Buy them and put them down.", "target": "rack", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Two: keep them together, so one ball pays them all.", "target": "felt", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "Three: make them stronger, then find x2 chips.", "target": "counter", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "Four: keep a little money back. It grows.", "target": "cash", "mood": "wink", "key": true},
		{"who": "Auntie Mei", "text": "We'll keep tagging the best buys. Go win.", "target": "", "mood": "smile", "other": "wink"}]},
]

const REFUSE_INSIDE := "Outside bets first! Single numbers come once your felt is stronger."
const REFUSE_EVEN := "Even Stevens goes on RED or BLACK."
const REFUSE_PERM := "Stack the Number Chip on {colour}, with Even Stevens."
const REFUSE_AREA := "Not there! Bet on {area}, the lit spots, so it all pays together."
const NUDGE_LOW := "Running low! When your bets are gone, only your felt chips can score."
const NUDGE_WHO := "Auntie Mei"

var idx := 0
var active := true
var run_seed := -1       ## the run this tutorial guides (main.tutorial_on checks it still matches)
var wheel_id := ""
var aim := "all_red"     ## follows the colour Even Stevens went on (lines and the lit area follow it)
var colour_key := ""     ## RED / BLACK: where Even Stevens (and the Number Chip) went
var box_key := ""        ## the column, dozen or other outside box bet on (the first spin lands in it)
var bet_keys: Array = [] ## the outside boxes bet on at the bet_outside step
var nudged := false      ## the low-stack nudge has been given (once per table)


func step() -> Dictionary:
	return STEPS[idx] if active and idx < STEPS.size() else {}


func want() -> String:
	return step().get("want", "")


## Which screen the current step happens on ("table" or "shop").
func screen() -> String:
	return step().get("screen", "table")


## The demo felt this step keeps on the table (a Showcase.DEMO index), or -1.
func demo_board() -> int:
	return int(step().get("board", -1))


func finish() -> void:
	active = false


## Step back to the first step that wants `w` (a bet came off before the first spin).
func back_to(w: String) -> void:
	for i in range(STEPS.size()):
		if STEPS[i].want == w:
			idx = i
			return


## The colour the felt chips went on (RED until one is placed).
func colour() -> String:
	return colour_key if colour_key != "" else "RED"


## The hedge: the column holding the most numbers of the other colour.
func hedge(board) -> String:
	if board == null:
		return "COL2"
	var want_red: bool = colour() == "BLACK"
	var best := "COL2"
	var most := -1
	for c in range(3):
		var n := 0
		for x in range(1, board.numbers + 1):
			if Board.grid_row(x) == c and board.is_red(x) == want_red:
				n += 1
		if n > most:
			most = n
			best = "COL%d" % (c + 1)
	return best


## Kept for the coach and older callers: the box the build leans on.
func box(board) -> String:
	return hedge(board)


static func box_name(key: String) -> String:
	if key.begins_with("COL"):
		return ["the bottom column", "the middle column", "the top column"][clampi(int(key.substr(3)) - 1, 0, 2)]
	if key.begins_with("DOZ"):
		return ["the first dozen", "the second dozen", "the third dozen"][clampi(int(key.substr(3)) - 1, 0, 2)]
	return key.to_lower()


## Fill a line's placeholders.
func fill(text: String, board, stack: int = Content.START_STACK, left: int = Content.START_STACK) -> String:
	var per: int = Content.STACK_PER_TABLE
	var hk: String = hedge(board)
	return text.format({"stack": stack, "per": per, "next": mini(Content.MAX_STACK, stack + per), "left": left,
		"build": Builds.name_of(aim), "colour": colour(), "hedge": hk, "hedge_name": box_name(hk), "box": hk,
		"box_name": box_name(hk), "area": AREA_TEXT.get(aim, "your numbers")})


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
		"talk":
			return false
		"demo":
			return action == "spin"
		"place_even":
			return action == "place" and kind == "even_stevens" and key in ["RED", "BLACK"]
		"place_perm":
			return action == "place" and kind == "perm" and key == colour()
		"bet_outside", "spin":
			return action == "take_back" or (action == "bet" and is_box(key)) or (action == "spin" and want() == "spin")
		"bet_area":
			return action == "take_back" or action == "place" or (action == "bet" and board != null and (Coach.in_area(aim, board, key) or is_box(key)))
		"spin_free", "buy", "leave":
			return action in ["place", "bet", "spin", "take_back"]
	return true


## Why a move was refused (Auntie Mei says it).
func refusal(action: String, key: String = "", board = null) -> String:
	match want():
		"place_even":
			return REFUSE_EVEN
		"place_perm":
			return fill(REFUSE_PERM, board)
		"bet_outside", "spin":
			if action == "bet" and not is_box(key):
				return REFUSE_INSIDE
		"bet_area":
			if action == "bet":
				return fill(REFUSE_AREA, board)
	return status(board)


## The player did something: move on if it was what this step wanted. Returns true on a new step.
##   action: talk | demo | bet | spin | place | shop | buy | leave
func did(action: String, key: String = "", board = null) -> bool:
	var hit := false
	match want():
		"talk":
			hit = action == "talk"
		"demo":
			hit = action == "demo"
		"place_even":
			hit = action == "place" and key in ["RED", "BLACK"]
			if hit:
				colour_key = key
				aim = "all_red" if key == "RED" else "all_black"
		"place_perm":
			hit = action == "place" and key == colour()
		"bet_outside":
			if action == "bet" and is_box(key):
				if key not in bet_keys:
					bet_keys.append(key)
				if box_key == "" and key not in ["RED", "BLACK"]:
					box_key = key
			hit = bet_keys.size() >= 2 and box_key != ""
		"spin":
			hit = action == "spin"
		"bet_area":
			hit = action == "bet" and board != null and Coach.in_area(aim, board, key) and not is_box(key)
		"spin_free":
			hit = action == "shop"   # reaching the Cage ends the table part
		"buy":
			hit = action == "buy"
		"leave":
			hit = action == "leave"
	if not hit and action == "shop" and screen() == "table" and want() != "demo":
		# The table paid off early (a big first spin): skip what's left of it, on to the Cage.
		while idx < STEPS.size() and STEPS[idx].screen == "table":
			idx += 1
		if idx >= STEPS.size():
			active = false
		return true
	if not hit:
		return false
	idx += 1
	nudged = false if action == "leave" else nudged
	if idx >= STEPS.size():
		active = false
	return true


## The rigged first spin: a number of the felt chips' colour that also wins the outside box bet
## on, so everything pays. -99 if there's no such number (then the wheel spins fair). On a demo
## step: the demo felt's big pocket.
func rigged_pocket(board) -> int:
	var ps: Array = rigged_pockets(board)
	return ps[0] if not ps.is_empty() else -99


## Every pocket the rigged spin may use, best first: the colour and the box bet both win, then
## the colour alone. (The table picks the first that doesn't pay the whole table off in one go.)
func rigged_pockets(board) -> Array:
	if want() == "demo" and demo_board() >= 0:
		return [int(Showcase.reel(Showcase.DEMO[demo_board()]).pocket)]
	var want_red: bool = colour() != "BLACK"
	var both := []
	var colour_only := []
	for n in range(1, board.numbers + 1):
		if board.is_red(n) != want_red:
			continue
		var in_box := true
		if box_key.begins_with("DOZ") and int((n - 1) / 12) != int(box_key.substr(3)) - 1:
			in_box = false
		if box_key.begins_with("COL") and Board.grid_row(n) != int(box_key.substr(3)) - 1:
			in_box = false
		if box_key in ["ODD", "EVEN"] and (n % 2 == 1) != (box_key == "ODD"):
			in_box = false
		if box_key in ["LOW", "HIGH"] and (n <= board.numbers / 2) != (box_key == "LOW"):
			in_box = false
		(both if in_box else colour_only).append(n)
	return both + colour_only


## Felt spots to light for this step (the same lit/dim look as placing a chip).
func lit_keys(board) -> Array:
	match want():
		"place_even":
			return ["RED", "BLACK"]
		"place_perm":
			return [colour()]
		"bet_outside", "spin":
			return [colour(), hedge(board)] if want() == "bet_outside" else []
		"bet_area":
			return Coach.area_keys(aim, board) if board != null else []
	return []


## A one-off nudge while playing a table out: the stack is nearly spent.
func nudge(stack_left: int) -> String:
	if want() == "spin_free" and not nudged and stack_left <= 5:
		nudged = true
		return NUDGE_LOW
	return ""
