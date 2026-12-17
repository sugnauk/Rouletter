extends RefCounted
## The guided first night: Uncle Wei and Auntie Mei (scenes/ui/guides.gd), a pair of high rollers who
## always bet against each other, walk a new player through all three tables of night 1 and the
## Cage after each. Pure logic (no UI): the table and Cage screens ask `allows()` before acting,
## report actions with `did()`, and read `step()` / `lines()` for what to light up and say.
##
## One new idea at a time, each when you can see it, never more than two lines before you act:
##   Table 1   spin 1: one chip on RED or BLACK, a rigged win, the Take. The HUD: target, balls,
##             chips. Spin 2: the two felt chips on your colour, rigged to hit. Spin 3: four or
##             more bets, a fair spin; losers go, winners stay, REBET. Then cash, and play it out.
##   Cage 1    the shop in three lines, then a buy (never a dead end: nothing affordable moves on).
##   Table 2   a few numbers of your colour, so one ball pays them all.
##   Cage 2    copies go on their own spots; Chip Polish levels.
##   Table 3   the Enforcer.
##   The end   one rigged late-game felt (core/showcase.gd) to show where it's heading, then four
##             rules. Steps with a "board" keep that demo felt on the table.
## Every action step says what to do ("DO THIS"); main adds the idle hint and SKIP TUTORIAL, and a
## guided table can't be lost (RunState.safety_net). Lines fill in {stack} {inside} {outside} {colour} {area} {build}.

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Num := preload("res://core/num.gd")
const Builds := preload("res://core/builds.gd")
const Coach := preload("res://core/coach.gd")
const Showcase := preload("res://core/showcase.gd")

const DONE_ID := "tutorial_done"

## Outside bets (the coach and older callers use this list).
const BOXES := ["RED", "BLACK", "ODD", "EVEN", "LOW", "HIGH", "DOZ1", "DOZ2", "DOZ3", "COL1", "COL2", "COL3"]

## How many different spots spin 3 wants bets on.
const SPREAD := 4

## The build's area in words (after "some of").
const AREA_TEXT := {"columns": "the middle column", "dozens": "the middle dozen", "all_red": "the red numbers",
	"all_black": "the black numbers", "straights": "the middle column", "even_money": "the odd numbers",
	"areas": "the numbers in the middle", "zero": "the zero and its neighbours", "wheel_sector": "one slice of the wheel"}

## Each step: which screen it happens on, what finishes it, the "DO THIS" line while it waits, where
## the pointer sits, and the guides' lines ({who, text, target, mood, other: the listener's mood}).
##   want: talk | demo | bet_one | place_even | place_perm | spin | bet_spread | spin_open
##         | spin_free | buy | leave | bet_area
##   board: a demo felt (Showcase.DEMO index) kept on the table for this step
##   back: a spin step that needs bets goes back to this step if they all came off
const STEPS := [
	# --- Table 1, spin 1: one chip, one win ---------------------------------------------------------
	{"screen": "table", "want": "bet_one", "point": "felt:RED", "status": "Tap RED or BLACK to bet one chip.", "say": [
		{"who": "Uncle Wei", "text": "Welcome to the Gilded Ace! I'm Uncle Wei. Let's play one spin.", "target": "wheel", "mood": "smile"},
		{"who": "Auntie Mei", "text": "I'm Auntie Mei. Pick a colour: if the ball lands on it, your chip wins.", "target": "felt:RED", "mood": "point", "key": true}]},
	{"screen": "table", "want": "spin", "back": "bet_one", "point": "spin", "status": "Press SPIN.", "say": []},
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "{colour}! Your chip won. What it won goes in your TAKE: your score.", "target": "hud", "mood": "surprised", "key": true}]},
	# --- The HUD, one thing each --------------------------------------------------------------------
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Get your Take up to this TARGET before your balls run out. One ball is one spin.", "target": "hud", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Every table's Take adds up to the GOAL. Reach {goal} to win the run.", "target": "gauges", "mood": "talk", "key": true},
		{"who": "Uncle Wei", "text": "Each spin: {inside} inside chips for numbers, {outside} outside for boxes. Use them or lose them.", "target": "stack", "mood": "talk", "key": true}]},
	# --- Spin 2: the felt chips ---------------------------------------------------------------------
	{"screen": "table", "want": "place_even", "point": "felt:{colour}", "status": "Put Even Stevens on {colour}.", "say": [
		{"who": "Uncle Wei", "text": "Felt chips, like Even Stevens, aren't bets. They stay all run and pay for free.", "target": "rack", "mood": "point", "key": true}]},
	{"screen": "table", "want": "place_perm", "point": "felt:{colour}", "status": "Stack your Keeper chip on {colour} too.", "say": []},
	{"screen": "table", "want": "spin", "point": "spin", "status": "Press SPIN.", "say": []},
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Your bet and both felt chips paid at once. Stack things that pay together!", "target": "felt:{colour}", "mood": "smile", "key": true}]},
	# --- Spin 3: spread out, a fair spin --------------------------------------------------------------
	{"screen": "table", "want": "bet_spread", "point": "felt", "status": "Bet on 4 or more different spots.", "say": [
		{"who": "Uncle Wei", "text": "No more help from us. Bet on four or more spots, any mix.", "target": "felt", "mood": "wink", "key": true}]},
	{"screen": "table", "want": "spin_open", "point": "spin", "status": "Press SPIN.", "say": []},
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Each chip that loses takes 1 off that spin's Take. A spin never goes below 0.", "target": "hud", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "Fresh hand each spin. REBET is ON, so your bets went back down. Tap it to stop.", "target": "rebet", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "That's CASH, for the Cage, and you keep it. Your Take starts at 0 each table.", "target": "cash", "mood": "talk", "key": true}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- Cage 1: the shop ---------------------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Table paid! Clearing pays cash: base pay, +${per} a ball left, and interest.", "target": "cash", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "This is the Cage. The seller's goods are up top, each with its price.", "target": "vendor", "mood": "point", "key": true},
		{"who": "Auntie Mei", "text": "Green PICK suits your colour. Tap any item to read what it does.", "target": "pick", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Nothing good? REROLL swaps the goods for new ones, for a little cash.", "target": "reroll", "mood": "talk"}]},
	{"screen": "shop", "want": "buy", "point": "pick", "status": "Drag an item onto a lit felt spot, or into your RACK.", "say": []},
	{"screen": "shop", "want": "leave", "point": "next", "status": "Press NEXT TABLE.", "say": [
		{"who": "Uncle Wei", "text": "Chips in the RACK wait there. Drag one onto the felt whenever you like.", "target": "rack", "mood": "talk"},
		{"who": "Uncle Wei", "text": "Interest: +$1 per ${comps_per} you hold when you clear, up to +${comps_max}. Save some!", "target": "cash", "mood": "wink", "key": true}]},
	# --- Table 2: numbers of your colour -----------------------------------------------------------
	{"screen": "table", "want": "talk", "point": "", "say": [
		{"who": "Uncle Wei", "text": "Bigger target now. Single numbers pay 35 to 1.", "target": "hud", "mood": "talk", "key": true}]},
	{"screen": "table", "want": "bet_area", "point": "felt", "status": "Bet on some of {area} (lit).", "say": [
		{"who": "Auntie Mei", "text": "Bet on some of {area}: one ball pays them and your felt chips together.", "target": "felt", "mood": "point", "key": true}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- Cage 2: making chips stronger --------------------------------------------------------------
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "A second copy goes on a spot of its own and makes a SET: both play a level up.", "target": "rack", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Chip Polish adds a level, and level 2 pays double. Same spot, more money.", "target": "rack", "mood": "talk"},
		{"who": "Auntie Mei", "text": "+1 IN or +1 OUT puts one more chip in every hand, all run.", "target": "hand", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "SPARE is Take past the target. The Dealer trades favours for it.", "target": "cash", "mood": "talk", "key": true}]},
	{"screen": "shop", "want": "buy", "point": "pick", "status": "Buy something for your build.", "say": []},
	{"screen": "shop", "want": "leave", "point": "next", "status": "Press NEXT TABLE.", "say": [
		{"who": "Auntie Mei", "text": "Clear with {early}+ balls left and you pick a bonus instead of ball cash.", "target": "next", "mood": "wink"},
		{"who": "Uncle Wei", "text": "Next is the Enforcer's table. Don't look at me like that.", "target": "next", "mood": "surprised"}]},
	# --- Table 3: the Enforcer ---------------------------------------------------------------------
	{"screen": "table", "want": "talk", "point": "boss", "say": [
		{"who": "Auntie Mei", "text": "Every third table has an Enforcer, who bends a rule against you. Play round it.", "target": "boss", "mood": "point", "key": true}]},
	{"screen": "table", "want": "spin_free", "point": "", "say": []},
	# --- The end of the night: where it's heading, then four rules ---------------------------------
	{"screen": "table", "want": "demo", "point": "spin", "board": 0, "status": "Press SPIN.", "say": [
		{"who": "Uncle Wei", "text": "Night one, done! Here's where you're heading: a felt from late in a run.", "target": "felt", "mood": "smile", "key": true},
		{"who": "Auntie Mei", "text": "Rigged, just to show you. SPIN!", "target": "spin", "mood": "wink"}]},
	{"screen": "table", "want": "talk", "point": "", "board": 0, "say": [
		{"who": "Auntie Mei", "text": "Red came up, and every chip on red joined in. Build toward that.", "target": "felt", "mood": "surprised", "key": true}]},
	{"screen": "shop", "want": "talk", "point": "", "say": [
		{"who": "Auntie Mei", "text": "Four rules. One: buy felt chips and put them down.", "target": "rack", "mood": "point", "key": true},
		{"who": "Uncle Wei", "text": "Two: keep them together, so one ball pays them all.", "target": "", "mood": "talk", "key": true},
		{"who": "Auntie Mei", "text": "Three: level them up, then find x2 chips.", "target": "counter", "mood": "smile", "key": true},
		{"who": "Uncle Wei", "text": "Four: keep a little cash back. It grows. Go win!", "target": "cash", "mood": "wink", "key": true}]},
]

const REFUSE_ONE := "Just one chip on RED or BLACK for now."
const REFUSE_EVEN := "Even Stevens goes on {colour}, with your bet."
const REFUSE_PERM := "Stack the Keeper chip on {colour}, with Even Stevens."
const REFUSE_SPIN := "Press SPIN first."
const REFUSE_AREA := "Not there! Bet on some of {area}, the lit spots."
const NUDGE_WHO := "Auntie Mei"
const SPOT_LINE := "Short? Not on our first night. Uncle Wei spots you the rest. Just this once!"

var idx := 0
var active := true
var run_seed := -1       ## the run this tutorial guides (main.tutorial_on checks it still matches)
var wheel_id := ""
var aim := "all_red"     ## follows the colour Even Stevens went on (lines and the lit area follow it)
var colour_key := ""     ## RED / BLACK: where Even Stevens (and the Keeper chip) went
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
func fill(text: String, board, stack: int = 6, left: int = 6, hand: Dictionary = Content.HAND_START) -> String:
	var hk: String = hedge(board)
	return text.format({"stack": stack, "left": left, "inside": hand.get("inside", 3), "outside": hand.get("outside", 3),
		"build": Builds.name_of(aim), "colour": colour(), "hedge": hk, "hedge_name": box_name(hk), "box": hk,
		"box_name": box_name(hk), "area": AREA_TEXT.get(aim, "your numbers"), "goal": Num.num(Content.GOAL_ACT1),
		"per": Content.CASH_PER_SPIN_LEFT, "comps_per": Content.COMPS_PER, "comps_max": Content.COMPS_MAX, "early": Content.EARLY_CLEAR_SPINS})


## The guides' lines for this step, with the run's numbers and build filled in.
func lines(stack: int, left: int, board = null, hand: Dictionary = Content.HAND_START) -> Array:
	var out := []
	for l in step().get("say", []):
		var d: Dictionary = l.duplicate()
		d.text = fill(str(l.text), board, stack, left, hand)
		d.target = fill(str(l.get("target", "")), board, stack, left, hand)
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
		"bet_one":
			return action == "take_back" or (action == "bet" and key in ["RED", "BLACK"])
		"place_even":
			return action == "place" and kind == "even_stevens" and key == colour()
		"place_perm":
			return action == "place" and kind == "perm" and key == colour()
		"spin":
			return action in ["spin", "take_back"]
		"bet_area":
			return action == "take_back" or action == "place" or (action == "bet" and board != null and (Coach.in_area(aim, board, key) or is_box(key)))
		"bet_spread", "spin_open", "spin_free", "buy", "leave":
			return action in ["place", "bet", "spin", "take_back"] and not (action == "spin" and want() == "bet_spread")
	return true


## Why a move was refused (Auntie Mei says it).
func refusal(action: String, key: String = "", board = null) -> String:
	match want():
		"bet_one":
			return REFUSE_ONE
		"place_even":
			return fill(REFUSE_EVEN, board)
		"place_perm":
			return fill(REFUSE_PERM, board)
		"spin":
			return REFUSE_SPIN
		"bet_area":
			if action == "bet":
				return fill(REFUSE_AREA, board)
	return status(board)


## Does this step wait for the player to do something (rather than talk)?
func is_action() -> bool:
	return want() not in ["", "talk", "spin_free"]


## The player did something: move on if it was what this step wanted. Returns true on a new step.
##   action: talk | demo | bet | spin | place | shop | buy | leave
##   spots: how many different spots hold a bet now (for bet_spread)
func did(action: String, key: String = "", board = null, spots: int = 0) -> bool:
	var hit := false
	match want():
		"talk":
			hit = action == "talk"
		"demo":
			hit = action == "demo"
		"bet_one":
			hit = action == "bet" and key in ["RED", "BLACK"]
			if hit:
				colour_key = key
				aim = "all_red" if key == "RED" else "all_black"
		"place_even":
			hit = action == "place" and key == colour()
		"place_perm":
			hit = action == "place" and key == colour()
		"spin", "spin_open":
			hit = action == "spin"
		"bet_spread":
			hit = action == "bet" and spots >= SPREAD
		"bet_area":
			hit = action == "bet" and board != null and Coach.in_area(aim, board, key) and not is_box(key)
		"spin_free":
			hit = action == "shop"   # reaching the Cage ends the table part
		"buy":
			hit = action == "buy"
		"leave":
			hit = action == "leave"
	if not hit and action == "shop" and screen() == "table" and want() != "demo":
		# The table paid off early (a big spin): skip what's left of it, on to the Cage.
		while idx < STEPS.size() and STEPS[idx].screen == "table" and int(STEPS[idx].get("board", -1)) < 0:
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


## The rigged spins (1 and 2): a number of your colour, so everything on it pays. -99 if there's
## none (then the wheel spins fair). On a demo step: the demo felt's big pocket.
func rigged_pocket(board) -> int:
	var ps: Array = rigged_pockets(board)
	return ps[0] if not ps.is_empty() else -99


## Every pocket the rigged spin may use. (The table picks the first that doesn't pay the whole
## table off in one go.)
func rigged_pockets(board) -> Array:
	if want() == "demo" and demo_board() >= 0:
		return [int(Showcase.reel(Showcase.DEMO[demo_board()]).pocket)]
	if want() != "spin" or board == null:
		return []
	var want_red: bool = colour() != "BLACK"
	var out := []
	for n in range(1, board.numbers + 1):
		if board.is_red(n) == want_red:
			out.append(n)
	return out


## Felt spots to light for this step (the same lit/dim look as placing a chip).
func lit_keys(board) -> Array:
	match want():
		"bet_one":
			return ["RED", "BLACK"]
		"place_even", "place_perm":
			return [colour()]
		"bet_area":
			return Coach.area_keys(aim, board) if board != null else []
	return []


## Where the guided night stops putting your winning chip back for you (the spread-out spin,
## where REBET is taught).
static func spread_idx() -> int:
	for i in range(STEPS.size()):
		if STEPS[i].want == "bet_spread":
			return i
	return STEPS.size()
