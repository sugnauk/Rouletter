extends RefCounted
## The run, part 1: its state, saves, tables and spins. The Cage (shop) lives in run_state.gd,
## which extends this, so everything outside uses RunState as one object.
##
## Run state machine.
##   Night 1..4, each: Floor -> High Roller -> Enforcer. Each table: reach the Take target
##   within the spins. Clear -> SHOP -> next table. Reach the run's Take goal -> won (and play on).
##   Miss a target, or run out of chips with nothing on the felt -> GAME_OVER.
## Take (score) and cash (shop money) are separate. Scene-independent; UI and tests drive it.

signal changed
signal table_cleared(info: Dictionary)
signal run_ended(won: bool)
signal table_skipped(info: Dictionary)

const SafeFile := preload("res://core/safe_file.gd")
const Board := preload("res://core/board.gd")
const Coach := preload("res://core/coach.gd")
const Content := preload("res://core/content.gd")
const Wheels := preload("res://core/wheels.gd")
const FeltState := preload("res://core/felt_state.gd")
const Resolver := preload("res://core/resolver.gd")
const Profile := preload("res://core/profile.gd")
const GameRng := preload("res://core/rng.gd")
const Balls := preload("res://core/balls.gd")
const Preview := preload("res://core/preview.gd")
const Num := preload("res://core/num.gd")

enum Phase { TABLE, SHOP, GAME_OVER, VICTORY }

var rng = GameRng.new()
var wheel_id: String = "european"
var felt = FeltState.new()
var phase: int = Phase.TABLE
var safety_net := false   ## the guided night: a table that would be lost clears at its target instead (never saved)
var press_offers := false   ## a table paid with balls left stays open: cash out, or press your luck (never saved; the game turns it on)
var demo := false   ## a tutorial demo felt: its table never clears or ends, whatever the ball does
var unlocked: Array = []
var cash: int = 0
var inventory: Array = []        ## unplaced permanent chips: {kind, value}
var balls: Array = []            ## the Ball Bag: {kind, eng, num, hits, piggy} (core/balls.gd)
var balls_sold: int = 0          ## balls given up in the Pit Boss's back room: every table throws this many fewer
var cash_log: Dictionary = {}    ## run summary: where the money came from (source -> dollars)
var fresh: Dictionary = {}       ## chips placed since the last spin (provisional, free to pick up): str(id) -> {value, copies, whole}
var report: Array = []           ## playtest report: one readable line per table, free pick and Cage buy
var contrib: Dictionary = {}     ## run summary: Take scored per chip kind ("bet" for betting chips)
var best_spin_info: Dictionary = {}   ## run summary: the biggest spin's breakdown
var vendor_cycle: Array = []   ## merchants still to take their turn in the Cage (see _pick_vendors)
var last_vendor := ""          ## ...and who worked the last visit
var table_offer: Array = []      ## the free pick-1-of-3 special chip waiting at this table
## Betting chips: a fresh hand every spin, of inside chips (numbers, splits, streets, corners,
## lines), outside chips (columns, dozens, colours, odd/even, high/low) and wild chips (either).
## Chips left unplaced when the ball drops are gone; nothing carries over.
var hand_size: Dictionary = Content.HAND_START.duplicate()   ## the hand dealt each spin
var hand_buys: Dictionary = {"inside": 0, "outside": 0}       ## Cage buys of each (they get dearer)
var hand_owed: int = 0         ## chips owed to the Pit Boss: off every spin's hand at the next table
var loan_pct: float = 0.0      ## Loan Shark: the next table's payment grows by this much
var last_bets: Dictionary = {}   ## bet layout at the last real spin: key -> chips (for rebet)
var last_won: Array = []         ## bet keys that won (or pushed) on the last spin: they go back where they were
var night: int = 0
var skips := 0                    ## tables skipped this run
var boss_swaps_total := 0         ## Enforcers swapped out in the Cage this run
var skip_rerolls := 0             ## free rerolls owed to the next Cage (a skip reward)
var free_chip_owed := false       ## (retired 0.3.60: skipping the Floor forfeits the free chip) kept for old saves
var skipped_tables: Array = []    ## table indexes skipped tonight
var table_idx: int = 0
var table: Dictionary = {}
var shop: Dictionary = {}
var enforcer_order: Array = []
var goal_night: int = -1      ## the night the run's Take goal was reached (-1: not yet); the run plays on after it
var just_reached := false      ## set for the Cage visit straight after reaching the goal (not saved)
var acts: int = 1               ## 1: the Floor (4 nights). 2: on upstairs to the Owner (8 nights). 3: endless.
var overflow: float = 0.0            ## spare Take (scored past each payment): the Dealer's currency
var favours: Array = []          ## Dealer favours waiting for the next table
var vouchers: Array = []         ## run-wide perks from the Dealer
var items_bought := 0            ## everything bought in the Cage this run (Shopaholic)
var aim := ""                    ## the build the guides are steering you towards (core/builds.gd), or ""
var aim_until := 0               ## ...up to and including this night (1-based); 99 = the whole run


## The guides' pick is showing (an aim is set and its nights haven't run out).
func aim_active() -> bool:
	return aim != "" and night < aim_until
var best_spin: float = 0.0       ## run summary: the biggest single spin
var beaten: Array = []           ## run summary: Enforcers beaten this run
var new_player := false
var used_outside := false        ## any outside bet placed this run (the "no outside bets" Feat)
var run_seed: int = 0           ## the run's seed (shareable: the same seed deals the same run)
var challenge: String = ""       ## a named challenge (Content.CHALLENGES), or ""
var starter: String = ""         ## an alternative starting kit (Content.STARTERS), or "" for the wheel's
var puzzle: String = ""          ## a puzzle night (core/puzzles.gd), or ""
var puzzle_pockets: Array = []   ## where its balls land, in order (the dealer tells you)
var weekly: String = ""          ## the weekly challenge's id ("W2917"), or ""
var grade: int = 0               ## marker grade (difficulty), see Content.GRADES          ## first runs: vendors open up one at a time (see _vendor_open)
var total_take: float = 0.0
var take_marks: Array = []   ## total Take after each table cleared (the Daily ghost races these)
var landings: Array = []
var table_log: Array = []   ## the run graph: one [night, table, take, target, result] per table played ("cleared", "LOST", "solved")
var tricks: Array = []   ## Tricks held (ids, Content.TRICKS), at most Content.TRICK_SLOTS     ## where the balls landed this run, oldest first (the hot/cold strip; LANDINGS_MAX kept)
const LANDINGS_MAX := 60
var nudges_used := 0           ## run summary: pockets nudged
var nights_cleared: int = 0
var message: String = ""
var last_result: Dictionary = {}


func start_run(seed_in: int, wheel: String = "european", unlocked_ids: Array = [], acts_in: int = 1, grade_in: int = 0, opts: Dictionary = {}) -> void:
	run_seed = seed_in
	challenge = opts.get("challenge", "")
	puzzle = ""
	puzzle_pockets = []
	nudges_used = 0
	starter = opts.get("starter", "")
	new_player = opts.get("new_player", false)
	weekly = opts.get("weekly", "")
	if challenge != "":
		acts_in = 1
		grade_in = clampi(grade_in, 0, (Content.CHALLENGE_LEVELS - 1) * 2)
	acts = acts_in
	skips = 0
	boss_swaps_total = 0
	skip_rerolls = 0
	free_chip_owed = false
	skipped_tables = []
	goal_night = -1
	just_reached = false
	grade = clampi(grade_in, 0, Content.GRADES.size() - 1)
	rng = GameRng.new(seed_in)
	wheel_id = wheel
	unlocked = unlocked_ids.duplicate() if not unlocked_ids.is_empty() else Profile.default_unlocks()
	for k in Profile.content_ids():   # chips, upgrades, rules and balls are never locked
		if k not in unlocked:
			unlocked.append(k)
	felt = FeltState.new(wheel)
	balls = []
	for i in range(Content.BAG_SIZE):
		balls.append(Balls.ivory())
	var def: Dictionary = Wheels.get_def(wheel)
	cash = Content.START_CASH + def.cash
	inventory = []
	for k in def.kit:   # the wheel's own kit, always
		inventory.append(k.duplicate())
	cash += int(mode().get("cash", 0))
	if mode().has("rare_balls"):   # Lucky Bag: rare balls in the first slots
		var rares := []
		for b in Content.BALLS:
			if Content.BALLS[b].get("rarity", "") == "rare":
				rares.append(b)
		for i in range(mini(int(mode().rare_balls), balls.size())):
			balls[i] = Balls.make(rng.pick(rares))
	if challenge == "fence_run":
		inventory = [{"kind": "magnet", "value": 1}, {"kind": "perm", "value": 1}]
		cash += Content.FENCE_RUN_CASH
	cash_log = {"Starting cash": cash}
	report = []
	fresh = {}
	for r in def.get("house", []):
		felt.house_rules.append(r)
	hand_size = Content.HAND_START.duplicate()
	if graded(1):
		hand_size.outside -= 1   # Short Stack
	if challenge == "shoestring":
		hand_size.inside = Content.SHOESTRING_HAND
		hand_size.outside = Content.SHOESTRING_HAND
	var mh: int = int(mode().get("hand", 0))
	hand_size.inside += mh
	hand_size.outside += mh
	hand_buys = {"inside": 0, "outside": 0}
	hand_owed = 0
	loan_pct = 0.0
	overflow = 0
	favours = []
	vouchers = []
	best_spin = 0.0
	beaten = []
	used_outside = false
	contrib = {}
	best_spin_info = {}
	vendor_cycle = []
	last_vendor = ""
	night = 0
	table_idx = 0
	total_take = 0.0
	take_marks = []
	table_log = []
	nights_cleared = 0
	# Act I Enforcers in a random order, then Act II's, then the Owner last.
	var act1 := []
	var act2 := []
	var finale := []
	var mine := ""   # this wheel's own Enforcer, if it has one
	for k in Content.ENFORCERS:
		var e: Dictionary = Content.ENFORCERS[k]
		if e.has("wheel"):
			if e.wheel == wheel_id:
				mine = k
			continue
		if e.get("final", false):
			finale.append(k)
		elif e.get("act", 1) == 2:
			act2.append(k)
		else:
			act1.append(k)
	act1 = rng.shuffle(act1).slice(0, 4)
	if mine != "":
		act1[rng.range_i(0, act1.size() - 1)] = mine
	enforcer_order = act1 + rng.shuffle(act2).slice(0, 3) + finale
	if challenge == "gauntlet":
		enforcer_order = rng.shuffle(act1) + rng.shuffle(act1)
	shop = {}
	_start_table()


## A puzzle night (core/puzzles.gd `p`): one table, a fixed rack and no hand chips; the dealer
## tells you where every ball will land, and the payment is set so only a clever layout clears it.
func start_puzzle(p: Dictionary) -> void:
	start_run(int(p.get("seed", 7)), str(p.get("wheel", "european")), [], 1, 0, {})
	puzzle = str(p.id)
	puzzle_pockets = p.pockets.duplicate()
	inventory = []
	for it in p.rack:
		inventory.append(it.duplicate())
	cash = 0
	table_offer = []
	felt.boss_rule = ""
	felt.condition = ""
	felt.clear_bets()
	var n: int = puzzle_pockets.size()
	table.target = float(p.target)
	table.base_target = table.target
	table.spins_left = n
	table.base_spins = n
	table.boss = false
	table.enforcer = ""
	table.condition = ""
	table.objective = ""
	table.hand_base = p.get("hand", {"inside": 0, "outside": 0}).duplicate()
	deal_hand()
	message = "The dealer's tells: " + ", ".join(puzzle_pockets.map(func(x): return str(felt.board.label(int(x)))))


# --- Run saves ------------------------------------------------------------------------------

## The weekly challenge for the week containing `unix` (UTC): the same wheel, seed and grade
## for everyone, worked out from the date alone (no server).
static func weekly_preset(unix: int) -> Dictionary:
	var week: int = int(floor((unix / 86400.0 + 3.0) / 7.0))   # Monday-based weeks since 1970
	var monday: int = (week * 7 - 3) * 86400
	var wheels: Array = Wheels.ORDER
	return {"id": "W%d" % week, "seed": week * 7919 + 104729, "wheel": wheels[week % wheels.size()],
		"grade": 1, "monday": Time.get_date_string_from_unix_time(monday)}


## Today's Daily: a fresh seed and wheel every day (UTC), at the House Marker (grade 1).
static func daily_preset(unix: int) -> Dictionary:
	var day: int = int(floor(unix / 86400.0))
	var wheels: Array = Wheels.ORDER
	return {"id": "D%d" % day, "seed": day * 104729 + 7919, "wheel": wheels[(day * 3) % wheels.size()],
		"grade": 0, "monday": Time.get_date_string_from_unix_time(day * 86400),
		"mod": Content.DAILY_ORDER[posmod(day * 5 + 3, Content.DAILY_ORDER.size())]}


## A short code for a weekly result, so friends can compare: RLT-W2917-N4-T1234-W-<check>.
## The check stops casual typos and edits; it isn't meant to be tamper-proof.
static func share_code(week: String, nights: int, take: int, won: bool) -> String:
	var body := "%s-N%d-T%d-%s" % [week, nights, take, "W" if won else "L"]
	return "RLT-%s-%s" % [body, ("%x" % (absi((body + "gilded-ace").hash()) % 0xFFFF)).to_upper()]


## Read a share code back: {week, nights, take, won} or {} if it doesn't check out.
static func read_share_code(code: String) -> Dictionary:
	var parts := code.strip_edges().to_upper().split("-")
	if parts.size() != 6 or parts[0] != "RLT":
		return {}
	var body := "-".join(parts.slice(1, 5))
	if share_code(parts[1], parts[2].substr(1).to_int(), parts[3].substr(1).to_int(), parts[4] == "W") != code.strip_edges().to_upper():
		return {}
	return {"week": parts[1], "nights": parts[2].substr(1).to_int(), "take": parts[3].substr(1).to_int(), "won": parts[4] == "W", "body": body}


## Short wheel tags for run codes.
const WHEEL_TAGS := {"french": "FR", "european": "EU", "american": "US", "mini": "MI", "twin": "TW",
	"crooked": "CR", "carousel": "CA", "no_zero": "NZ"}


## A run code: everything needed to deal the same run again, e.g. EU-G2-48213 (European, grade 2,
## seed 48213), EU-G3-A2-RICH-48213 (on upstairs, Rich Mode). Typed into the select screen's SEED
## box, it sets the wheel, grade, length and kit as well as the seed.
static func run_code(wheel: String, grade: int, acts: int, kit: String, seed_v: int) -> String:
	var parts := [WHEEL_TAGS.get(wheel, "EU"), "G%d" % (grade + 1)]
	if acts > 1:
		parts.append("A%d" % acts)
	if kit != "":
		parts.append(kit.to_upper())
	parts.append(str(seed_v))
	return "-".join(parts)


## Past runs (Profile.history) by a Casebook filter: "all", "won", "lost" or a wheel id.
static func filter_history(h: Array, f: String) -> Array:
	match f:
		"all":
			return h
		"won":
			return h.filter(func(e): return e.won)
		"lost":
			return h.filter(func(e): return not e.won)
	return h.filter(func(e): return e.wheel == f)


## The run code that plays a past run again: standard runs only (not the Daily, Weekly or challenges).
static func replay_code_for(e: Dictionary) -> String:
	if int(e.get("seed", 0)) == 0 or str(e.get("challenge", "")) != "" or str(e.get("weekly", "")) != "":
		return ""
	return run_code(e.wheel, int(e.get("grade", 0)), int(e.get("acts", 1)), str(e.get("mode", "")), int(e.seed))


## Read a run code: {wheel, grade, acts, kit, seed}, or {} if it isn't one (a plain seed, say).
static func read_run_code(text: String) -> Dictionary:
	var parts := text.strip_edges().to_upper().replace(" ", "").split("-")
	if parts.size() < 3 or parts.size() > 5:
		return {}
	var wheel := ""
	for w in WHEEL_TAGS:
		if WHEEL_TAGS[w] == parts[0]:
			wheel = w
	if wheel == "" or not parts[1].begins_with("G") or not parts[1].substr(1).is_valid_int() or not parts[-1].is_valid_int():
		return {}
	var out := {"wheel": wheel, "grade": clampi(parts[1].substr(1).to_int() - 1, 0, Content.GRADES.size() - 1), "acts": 1, "kit": "", "seed": absi(parts[-1].to_int())}
	for p in parts.slice(2, parts.size() - 1):
		if p.begins_with("A") and p.substr(1).is_valid_int():
			out.acts = clampi(p.substr(1).to_int(), 1, 2)
		elif Content.STARTERS.has(p.to_lower()):
			out.kit = p.to_lower()
		else:
			return {}
	return out


## This run's code (see run_code).
func my_run_code() -> String:
	return run_code(wheel_id, grade, acts, starter, run_seed)


## A seed typed by a player: digits are used as-is, anything else is hashed.
static func parse_seed(text: String) -> int:
	var t := text.strip_edges()
	if t == "":
		return 0
	if t.is_valid_int():
		return absi(t.to_int())
	return absi(t.hash())


const SAVE_VERSION := 5   ## run save format (see migrate())

## Saved too, but optional, so saves from before they existed still load.
const OPTIONAL_FIELDS := {"nudges_used": 0, "puzzle": "", "puzzle_pockets": [], "run_seed": 0, "challenge": "", "starter": "", "weekly": "", "table_offer": [], "report": [], "fresh": {},
	"contrib": {}, "best_spin_info": {}, "cash_log": {}, "balls": [], "goal_night": -1, "items_bought": 0,
	"vendor_cycle": [], "last_vendor": "", "aim": "", "aim_until": 0,
	"skips": 0, "boss_swaps_total": 0, "skip_rerolls": 0, "free_chip_owed": false, "skipped_tables": [], "balls_sold": 0, "take_marks": [], "landings": [], "tricks": [], "table_log": []}
const SAVE_FIELDS := ["wheel_id", "phase", "unlocked", "cash", "inventory", "hand_size", "hand_buys",
	"hand_owed", "loan_pct", "last_bets", "night", "table_idx", "table", "shop", "enforcer_order", "acts",
	"total_take", "nights_cleared", "message", "overflow", "favours", "vouchers", "best_spin", "beaten", "new_player", "grade", "used_outside"]


## Everything needed to pick the run up again later (only meaningful mid-run).
func to_dict() -> Dictionary:
	var d := {"version": SAVE_VERSION, "rng": rng.get_state(), "felt": felt.to_dict()}
	for k in SAVE_FIELDS:
		var v = get(k)
		d[k] = v.duplicate(true) if (v is Dictionary or v is Array) else v
	for k in OPTIONAL_FIELDS:
		var ov = get(k)
		d[k] = ov.duplicate(true) if (ov is Array or ov is Dictionary) else ov
	return d


## Bring an older save up to SAVE_VERSION, one step at a time; {} if it can't be read.
## Each new save change adds a step here instead of breaking old saves.
static func migrate(d_in: Dictionary) -> Dictionary:
	var v := int(d_in.get("version", 0))
	if v < 1 or v > SAVE_VERSION:
		return {}
	var d := d_in.duplicate(true)
	if v == 1:
		# 1 -> 2: the fields added in 0.0.20-0.0.30 (seed, mode, offers, summaries) get their
		# defaults, and chips get their stacked-chip count and refine path.
		for k in OPTIONAL_FIELDS:
			if not d.has(k):
				var dv = OPTIONAL_FIELDS[k]
				d[k] = dv.duplicate(true) if (dv is Array or dv is Dictionary) else dv
		for c in d.get("felt", {}).get("chips", []):
			if not c.has("copies"):
				c["copies"] = 1
			if not c.has("mod"):
				c["mod"] = ""
		v = 2
	if v == 2:
		# 2 -> 3 (0.0.44): retired wheels map onto their replacements (same boards).
		var wid: String = Wheels.RETIRED.get(d.get("wheel_id", ""), d.get("wheel_id", ""))
		d["wheel_id"] = wid
		if d.has("felt"):
			d.felt["wheel"] = wid
		v = 3
	if v == 3:
		# 3 -> 4 (0.0.68): the Ball Bag. Older runs get a bag of plain Ivory balls.
		if d.get("balls", []).is_empty():
			var bag := []
			for i in range(Content.BAG_SIZE):
				bag.append(Balls.ivory())
			d["balls"] = bag
		v = 4
	if v == 4:
		# 4 -> 5 (0.3.44): the stack became a hand dealt every spin. Every Bigger Stack bought
		# becomes one more chip in the hand (outside, inside, outside...); the Pit Boss's debt
		# becomes 1 chip off each hand; a table in play gets its hand dealt fresh.
		var hs: Dictionary = Content.HAND_START.duplicate()
		var hb := {"inside": 0, "outside": 0}
		for i in range(int(d.get("stack_buys", 0))):
			var k: String = "outside" if i % 2 == 0 else "inside"
			if hs[k] < Content.HAND_MAX:
				hs[k] += 1
				hb[k] += 1
		d["hand_size"] = hs
		d["hand_buys"] = hb
		d["hand_owed"] = 1 if int(d.get("stack_owed", 0)) > 0 else 0
		for k in ["stack_size", "stack_buys", "stack_owed"]:
			d.erase(k)
		var t: Dictionary = d.get("table", {})
		if not t.is_empty():
			t["hand_base"] = hs.duplicate()
			t["hand"] = hs.duplicate()
			t["bonus"] = 0
			t["spent"] = {}
			t["stack"] = int(hs.inside) + int(hs.outside) + int(hs.wild)
			t["docked"] = 0
		v = 5
	d["version"] = v
	return d


func from_dict(d_in: Dictionary) -> bool:
	var d := migrate(d_in)
	if d.is_empty():
		return false
	for k in SAVE_FIELDS:
		if not d.has(k):
			return false
	for k in SAVE_FIELDS:
		var v = d[k]
		set(k, v.duplicate(true) if (v is Dictionary or v is Array) else v)
	for k in OPTIONAL_FIELDS:
		var ov = d.get(k, OPTIONAL_FIELDS[k])
		set(k, ov.duplicate(true) if (ov is Array or ov is Dictionary) else ov)
	rng.set_state(d.rng)
	# Saves from the marker days (before 0.2): a paid-off marker is a reached goal.
	if int(d.get("paid_off_night", -1)) >= 0 and goal_night < 0:
		goal_night = int(d.paid_off_night)
	# Retired vouchers (Wide Felt, 0.0.82) drop out of older saves, and off the Cage counter.
	vouchers = vouchers.filter(func(v): return Content.VOUCHERS.has(v))
	# Safety Pin (rc13-rc17) became Hot Square: a held one comes back as one, a waiting one is dropped.
	tricks = tricks.map(func(t): return "hot" if t == "pin" else t).filter(func(t): return Content.TRICKS.has(t))
	if table is Dictionary and table.has("armed"):
		table.armed = (table.armed as Array).filter(func(t): return Content.TRICKS.has(t))
	if shop is Dictionary and shop.has("stock"):
		shop.stock = shop.stock.filter(func(it): return (it.get("type", "") != "voucher" or Content.VOUCHERS.has(it.get("id", ""))) and it.get("type", "") != "loan")
		for it in shop.stock:   # (0.3.65) the Pit Boss takes spare Take now, not chips off the next hands
			if it.get("currency", "") == "stack":
				it.currency = "take"
	# The Loan Shark is retired (0.0.95): his window closes in older saves too.
	if shop is Dictionary and shop.has("vendors"):
		shop.vendors = shop.vendors.filter(func(v): return Content.VENDORS.has(v))
	felt = FeltState.from_dict(d.felt)
	if table is Dictionary:
		if table.has("drawn"):   # closed mid-throw: that throw never happened (its nudges come back)
			table.nudges = int(table.get("nudges", 0)) + int(table.get("nudged", 0))
			table.erase("drawn")
			table.erase("nudged")
		felt.hot_square = str(table.get("hot", ""))
	table_offer = []   # free chips are given in the Cage now (0.3.22), never at a table
	if balls.is_empty():
		for i in range(Content.BAG_SIZE):
			balls.append(Balls.ivory())
	_ready_ball()
	last_result = {}
	changed.emit()
	return true


func save_to(path: String) -> bool:
	if phase != Phase.TABLE and phase != Phase.SHOP:
		return false
	return SafeFile.write(path, to_dict())


func load_from(path: String) -> bool:
	var d = SafeFile.read_var(path)   # the save, or its backup if the save is damaged
	return d is Dictionary and from_dict(d)


func has_feature(id: String) -> bool:
	return id in unlocked


# --- Tables -----------------------------------------------------------------------------

## Payment due at the current night/table (also used by the shop to preview the next table).
func current_target(idx: int = -1) -> float:
	if idx < 0:
		idx = table_idx
	var target: float = Content.big_round(Content.targets_for(night)[idx] * Wheels.get_def(wheel_id).get("target", 1.0))
	if felt.has_rule("rent_control"):
		target = Content.big_round(target * (1.0 - minf(0.3, Content.RENT_CONTROL_CUT * felt.rule_level("rent_control"))))
	var gm := 1.0
	if graded(3):
		gm *= 1.1
	if graded(6) and idx == 2:
		gm *= 1.1
	if graded(8):
		gm *= 1.1
	gm *= float(mode().get("target_x", 1.0))   # a run mode's help comes with bigger payments
	if gm > 1.0:
		target = Content.big_ceil(target * gm)
	return target


## This run's mode (Content.STARTERS), or {} for the standard rules.
func mode() -> Dictionary:
	return Content.STARTERS.get(starter, Content.DAILY_MODS.get(starter, {}))


## A practice run (Sandbox): it earns no Markers, Feats, titles or records.
func is_practice() -> bool:
	return mode().get("practice", false) or puzzle != ""


## Is grade `n`'s twist in force? (Grades are cumulative.)
func graded(n: int) -> bool:
	return grade >= n


## The Enforcer waiting at this night's boss table.
## Runs have no last night: the Take goal is the win, and every run plays on until a table beats
## it (endless ones never stop for the goal either).
func nights_total() -> int:
	return 1 << 30


# --- The run's goal: Take to score across the whole run ----------------------------------

func goal_total() -> float:
	var base: float = Content.GOAL_ACT1 if acts == 1 else Content.GOAL_ACT2
	# A wheel whose Take runs thin (the American's double zero) asks a smaller goal ("goal" in wheels.gd).
	return Content.big_round(base * (1.0 + Content.GOAL_GRADE_STEP * grade) * float(Wheels.get_def(wheel_id).get("goal", 1.0)))


## Take banked towards the goal: every table cleared, plus what this table has scored so far.
func goal_progress() -> float:
	if phase == Phase.VICTORY or goal_reached():
		return maxf(goal_total(), total_take)
	var now: float = float(table.get("take", 0.0)) if phase == Phase.TABLE and not table.is_empty() else 0.0
	return total_take + now


func goal_left() -> float:
	return maxf(0.0, goal_total() - goal_progress())


## Has this run reached its goal? (It then plays on until a table is lost.)
func goal_reached() -> bool:
	return goal_night >= 0


## Nights played past the night the goal was reached.
func nights_past_goal() -> int:
	return maxi(0, nights_cleared - goal_night - 1) if goal_reached() else 0


func endless() -> bool:
	return acts >= 3


func relic_slots() -> int:
	return Content.RELIC_SLOTS + (1 if "vip_rack" in vouchers else 0)


## Is there a chip of `kind` on `key` that a new one would stack onto (level up)?
func twin_on(kind: String, key: String, flaw: String = "") -> bool:
	return felt.chips_on(key).any(func(c): return not c.is_bet() and c.kind == kind and c.flaw == flaw)


## Do you own a chip of `kind` anywhere on the felt (so a new one could level it)?
func owns_kind(kind: String, flaw: String = "") -> bool:
	return felt.perm_chips().any(func(c): return c.kind == kind and c.flaw == flaw)


## Act II nights (5-8) are upstairs.
func upstairs() -> bool:
	return night >= Content.NIGHTS


## This night's room (Content.NIGHT_ROOMS): its name and light.
func room(n: int = -1) -> Dictionary:
	var i: int = night if n < 0 else n
	return Content.NIGHT_ROOMS[i % Content.NIGHT_ROOMS.size()]


func night_enforcer() -> String:
	return enforcer_order[night % enforcer_order.size()]


## Is table `idx` of this night an Enforcer table? (Every table is, in the Gauntlet.)
func table_is_boss(idx: int) -> bool:
	return idx == 2 or challenge == "gauntlet"


## Who runs the Enforcer table on the next night (shown a night ahead on the night card).
func next_enforcer() -> String:
	if enforcer_order.is_empty():
		return ""
	return enforcer_order[(night + 1) % enforcer_order.size()]


## Cash that earns nothing if you leave the Cage holding it: what's above the comps cap
## (Compound Interest pays on every $10, so then nothing is idle).
func idle_cash() -> int:
	if felt.has_rule("compound_interest"):
		return 0
	var cap: int = Content.COMPS_PER * (Content.COMPS_MAX + int(mode().get("interest", 0)))
	return maxi(0, cash - cap)


func table_enforcer(idx: int) -> String:
	if challenge == "gauntlet":
		return enforcer_order[(night * 3 + idx) % enforcer_order.size()]
	return night_enforcer()


func _start_table() -> void:
	var target: float = current_target()
	var loan := 0.0
	loan_pct = 0.0   # the Loan Shark is retired (0.0.95); the field stays for older saves
	var boss := table_is_boss(table_idx)
	var enforcer: String = table_enforcer(table_idx) if boss else ""
	felt.clear_bets()
	felt.boss_rule = Content.ENFORCERS[enforcer].rule if boss and not mode().get("no_twists", false) else ""
	felt.frozen_id = -1
	if felt.boss_is("frozen"):
		var best = null
		for c in felt.perm_chips():
			if best == null or c.value > best.value:
				best = c
		if best != null:
			felt.frozen_id = best.id
	felt.red_streak = 0
	felt.hit_streak = 0
	# Flat bonuses grow with the night, but only as the square root of the payments: they help,
	# they don't keep pace on their own.
	felt.flat_scale = sqrt(Content.night_first(night) / Content.FIRST_TARGET)
	felt.last_pocket = -99
	felt.second_wind_used = false
	felt.ovation_used = false
	_wheel_twists()
	if table_idx == 1 and "high_roller_pass" in vouchers:
		target = Content.big_ceil(target * Content.HIGH_ROLLER_PASS)
	var route: Dictionary = Content.ROUTES.get(shop.get("route", ""), {}) if not boss else {}
	if not route.is_empty():
		target = Content.big_ceil(target * route.target)
	var spins: int = table_spins()
	table = {"target": target, "take": 0.0, "spins_left": spins, "spins_used": 0, "base_spins": spins,
		"stack": 0, "hand": {}, "hand_base": hand_size.duplicate(), "bonus": 0, "spent": {},
		"boss": boss, "enforcer": enforcer, "docked": hand_owed, "loan": loan,
		"favours": favours.duplicate(), "base_target": target, "route": shop.get("route", ""),
		"lou_bet": shop.get("lou_bet", false), "quick_bet": shop.get("quick_bet", false), "rigged": shop.get("rigged", false), "condition": "", "objective": "", "obj_ok": true, "obj_hits": 0, "obj_spins": 0,
		"prev_keys": [], "nudges": table_nudges()}
	felt.nudged = 0
	felt.nudges_left = table.nudges
	# Table conditions (ordinary tables from night 2) and a side objective (every table).
	var cond: String = route.get("condition", "")
	if cond == "" and not boss:
		cond = shop.get("next_condition", _roll_condition())
	table.condition = cond
	felt.condition = cond
	_strike()
	if cond == "short_stack":   # Thin Stack: one chip fewer of each
		table.hand_base.inside = maxi(1, table.hand_base.inside - 1)
		table.hand_base.outside = maxi(1, table.hand_base.outside - 1)
	table.objective = shop.get("next_objective", _roll_objective())
	if table.rigged:   # the Pit Boss's special table asks more
		table.target = Content.big_ceil(table.target * Content.RIGGED_TARGET)
		table.base_target = table.target
		target = table.target
	for f in favours:
		match f:
			"extra_spin":
				table.spins_left += 1
			"fat_stack":   # Wild Hand
				table.hand_base.wild += Content.FAT_STACK
			"head_start":
				table.take = floor(target * Content.HEAD_START)
	favours = []
	_settle_hand_base()
	hand_owed = 0
	deal_hand()
	last_result = {}
	last_bets = {}
	last_won = []
	phase = Phase.TABLE
	if boss:
		message = "%s: %s" % [Content.ENFORCERS[enforcer].name, Content.ENFORCERS[enforcer].desc]
	else:
		message = "Night %d, %s table. Payment due: %s." % [night + 1, table_name(), Num.num(target)]
	if table.docked > 0:
		message += " The Pit Boss takes %d chip%s off every spin's hand." % [table.docked, "" if table.docked == 1 else "s"]
	# Cracked Luck (grade 5): from night 2, each night one permanent chip cracks.
	if graded(4) and night >= 1 and table_idx == 0:
		var whole: Array = felt.perm_chips().filter(func(c): return c.flaw == "")
		if not whole.is_empty():
			var cc = rng.pick(whole)
			cc.flaw = "cracked"
			message += " Cracked Luck: your %s chip cracks." % Content.CHIPS[cc.kind].name
	_deal_balls(boss, enforcer)
	# Each night's first table opens with a free pick (not in the Fence's Run).
	table_offer = [] if challenge == "fence_run" or not table_idx in Content.FREE_PICK_TABLES else _opening_offer(true)
	changed.emit()


## How many balls a table throws (before Dealer favours): the wheel's count, an extra ball late
## in the act, Mr. Kline's four, Fast Tables, Patron, Patience, the run mode and Kline's Watch.
func table_spins(idx: int = -1) -> int:
	var i: int = table_idx if idx < 0 else idx
	var boss := table_is_boss(i)
	var enforcer: String = table_enforcer(i) if boss else ""
	var short: bool = boss and Content.ENFORCERS[enforcer].rule == "short" and not mode().get("no_twists", false)
	var route: Dictionary = Content.ROUTES.get(shop.get("route", ""), {}) if not boss else {}
	# The last night of the run's first act, and every table upstairs, run an extra ball.
	var late: bool = night >= Content.NIGHTS - 1
	var base_spins: int = felt.board.def.get("spins", Content.SPINS) + (Content.UPSTAIRS_SPINS - Content.SPINS if late else 0)
	var spins: int = Content.SHORT_SPINS if short else route.get("spins", base_spins)
	if graded(5) and i >= 1:
		spins -= 1
	if boss and felt.has_rule("patron"):
		spins += felt.rule_level("patron")
	if "patience" in vouchers:
		spins += 1
	var ms: int = int(mode().get("spins", 0))
	spins = spins + ms if ms >= 0 else maxi(mini(spins, 3), spins + ms)   # a mode that takes a ball never goes below 3
	if felt.has_rule("klines_watch"):
		spins += felt.rule_level("klines_watch")
	if balls_sold > 0:   # the back room's price: never below MIN_THROWS (or the table's own count, if lower)
		spins = maxi(mini(spins, Content.MIN_THROWS), spins - balls_sold)
	return spins


## Balls the next table will throw (from the Cage): its count plus any Extra Spin favour.
func throws_next_table() -> int:
	return table_spins() + favours.count("extra_spin")


## The bag holds a ball for every throw: when you get more throws, it grows (with Ivory balls you
## can then replace or engrave). It never shrinks by itself; extra slots sit out short tables.
func _fit_bag() -> void:
	while balls.size() < throws_next_table():
		balls.append(Balls.ivory())


func table_name(idx: int = -1) -> String:
	return (Content.TABLE_NAMES_ACT2 if upstairs() else Content.TABLE_NAMES)[table_idx if idx < 0 else idx]


# --- Skipping a table ---------------------------------------------------------------------

## The reward for skipping table `idx` tonight: rolled from the seed, so it's known ahead.
func skip_reward(idx: int = -1) -> String:
	var i: int = table_idx if idx < 0 else idx
	var keys: Array = Content.SKIP_REWARDS.keys()
	return keys[absi(hash([run_seed, night, i, "skip"])) % keys.size()]


## Can the table you're at be skipped? Only a Floor or High Roller table, before its first spin,
## and not on the guided night (new players get it from night 2).
func can_skip() -> bool:
	return puzzle == "" and phase == Phase.TABLE and not table.is_empty() and not table.get("boss", false) \
		and int(table.get("spins_used", 0)) == 0 and not safety_net and not demo and feature_on("skip")


## What a skip reward gives, in words ("+$5 cash, right now."), naming the table it helps.
func skip_text(id: String, idx: int = -1) -> String:
	var r: Dictionary = Content.SKIP_REWARDS[id]
	match id:
		"cash":
			return r.desc % _skip_cash()
		"spare":
			return r.desc % Num.num(_skip_spare(idx))
		"extra_spin", "fat_stack":
			return r.desc % _after_skip(idx)
		"head_start":
			var t: String = _after_skip(idx)
			return r.desc % (t.substr(0, 1).to_upper() + t.substr(1))
	return r.desc


## The table you'd play instead after skipping table `idx`: "the High Roller", "the boss table".
func _after_skip(idx: int = -1) -> String:
	var n: int = (table_idx if idx < 0 else idx) + 1
	if n > 2:
		return "the next table"
	if table_is_boss(n):
		return "the boss table"
	return "the " + table_name(n)


## Its short label for a tag ("+$5 CASH", "+2 WILD CHIPS").
func skip_short(id: String, idx: int = -1) -> String:
	var r: Dictionary = Content.SKIP_REWARDS[id]
	match id:
		"cash":
			return r.short % _skip_cash()
		"spare":
			return r.short % Num.short(_skip_spare(idx))
	return r.short


func _skip_cash() -> int:
	return Content.SKIP_CASH + night * Content.CLEAR_CASH_STEP


func _skip_spare(idx: int = -1) -> float:
	var target: float = float(table.target) if idx < 0 and not table.is_empty() else current_target(table_idx if idx < 0 else idx)
	return Content.big_round(target * Content.SKIP_SPARE)


## Skip the table you're at: take its reward, then go straight to the next table (no Cage).
## Favours and the Pit Boss's docked chips wait for the table you do play.
## What skipping the table you're at costs you, in a sentence.
func skip_cost_text() -> String:
	if table_idx == 0 and challenge != "fence_run":
		return "You give up its Take, its pay, its Cage and the night's free chip."
	return "You give up its Take, its pay and its Cage."


func skip_table() -> Dictionary:
	if not can_skip():
		return {}
	var id: String = skip_reward()
	var info := {"night": night, "table": table_idx, "reward": id, "text": skip_text(id), "name": table_name()}
	clear_bets()
	favours = table.get("favours", []).duplicate()
	hand_owed = int(table.get("docked", 0))
	match id:
		"cash":
			cash += _skip_cash()
			log_cash("Skips", _skip_cash())
		"extra_spin", "fat_stack", "head_start":
			favours.append(id)
		"free_rerolls":
			skip_rerolls += Content.SKIP_REROLLS
		"spare":
			overflow += _skip_spare()
	skips += 1
	skipped_tables.append(table_idx)
	# Skipping the Floor gives up the night's free chip too (it comes in the Floor's Cage): the
	# skip reward is instead of it, not as well as it.
	report.append("N%d %s: skipped for %s" % [night + 1, table_name(), Content.SKIP_REWARDS[id].name])
	table_idx += 1
	_start_table()
	table_skipped.emit(info)
	return info


## Tonight's three tables, Floor to Enforcer, for the night card, the Cage's track and the run
## panel: [{idx, name, target, boss, enforcer, condition, job, state}]. A twist or side job is
## only known for the table being played and the next one (the Cage rolls it); later ones are "".
## state: "cleared", "now" (at it), "next" (the Cage's next table) or "later".
func night_plan() -> Array:
	var out := []
	var at_table: bool = phase == Phase.TABLE and not table.is_empty()
	for i in range(3):
		var e := {"idx": i, "name": table_name(i), "boss": table_is_boss(i), "enforcer": table_enforcer(i) if table_is_boss(i) else "",
			"condition": "", "job": "", "state": "later"}
		e.skip = skip_reward(i) if not e.boss else ""
		if i < table_idx:
			e.state = "skipped" if i in skipped_tables else "cleared"
		elif i == table_idx:
			e.state = "now" if at_table else "next"
		if at_table and i == table_idx:
			e.target = float(table.target)
			e.condition = str(table.get("condition", ""))
			e.job = str(table.get("objective", ""))
		else:
			e.target = current_target(i)
			if e.state == "next":
				var route: Dictionary = Content.ROUTES.get(shop.get("route", ""), {}) if not e.boss else {}
				e.condition = str(route.get("condition", shop.get("next_condition", "")))
				e.job = str(shop.get("next_objective", ""))
				if not route.is_empty():
					e.target = Content.big_ceil(e.target * route.target)
				if shop.get("rigged", false):
					e.target = Content.big_ceil(e.target * Content.RIGGED_TARGET)
		out.append(e)
	return out


## Enforcer "Big Sal": every 3rd spin is called and new bets can't be placed.
func is_called_spin() -> bool:
	return phase == Phase.TABLE and felt.boss_is("called") and table.spins_used % 3 == 2


func can_bet_on(key: String) -> bool:
	if not felt.board.has_bet(key):
		return false
	var b: Dictionary = felt.board.bet(key)
	if (felt.boss_is("no_outside") or challenge == "no_outside") and felt.board.is_outside(key):
		return false
	if felt.boss_is("no_inside") and felt.board.is_line_bet(key):
		return false
	if phase == Phase.TABLE and not table.is_empty():
		if felt.boss_is("no_repeat") and key in table.get("prev_keys", []):
			return false
		if felt.condition == "scarce" and not felt.chips_on(key).any(func(c): return c.is_bet()):
			var spots := {}
			for c in felt.chips:
				if c.is_bet():
					spots[c.bet] = true
			if spots.size() >= Content.SCARCE_SPOTS:
				return false
	return true


## Why a spot can't take a bet right now ("" if it can), for the status line.
func bet_block_reason(key: String) -> String:
	if can_bet_on(key):
		return ""
	if felt.boss_is("no_repeat") and key in table.get("prev_keys", []):
		return "Countess Ilsa: no encores. You bet there last spin."
	if felt.condition == "scarce":
		return "Tight Felt: %d spots at most." % Content.SCARCE_SPOTS
	return ""


## Which of the hand's chips a spot takes: "outside" for columns, dozens and the even-money boxes,
## "inside" for numbers and line bets.
func bet_type(key: String) -> String:
	return "outside" if felt.board.has_bet(key) and felt.board.is_outside(key) else "inside"


## Chips in the hand right now that could go on `key` (its own type, then wild).
func hand_for(key: String) -> int:
	if table.is_empty():
		return 0
	var h: Dictionary = table.get("hand", {})
	return int(h.get(bet_type(key), 0)) + int(h.get("wild", 0))


## How many chips the hand holds (all types).
static func hand_count(h: Dictionary) -> int:
	return int(h.get("inside", 0)) + int(h.get("outside", 0)) + int(h.get("wild", 0))


## This table's hand, once: the run's hand less the Pit Boss's cut (outside first), never under
## 2 chips; a closed bet type (the Accountant, the Inspector, the No Outside challenge) turns wild.
func _settle_hand_base() -> void:
	var hb: Dictionary = table.hand_base
	var owed: int = hand_owed
	while owed > 0 and hand_count(hb) > 2:
		if hb.outside > 0 and hb.outside >= hb.inside:
			hb.outside -= 1
		elif hb.inside > 0:
			hb.inside -= 1
		else:
			hb.wild -= 1
		owed -= 1
	if "wild_card" in vouchers:
		hb.wild += 1
	if felt.boss_is("no_outside") or challenge == "no_outside":
		hb.wild += hb.outside
		hb.outside = 0
	if felt.boss_is("no_inside"):
		hb.wild += hb.inside
		hb.inside = 0
	if felt.boss_is("drain"):   # Velvet's minimum: a chip of each kind off every hand
		hb.inside = maxi(1, hb.inside - Content.DRAIN_PER_SPIN / 2) if hb.inside > 0 else 0
		hb.outside = maxi(1, hb.outside - Content.DRAIN_PER_SPIN / 2) if hb.outside > 0 else 0
	table.hand_base = hb


## Deal the next spin's hand: this table's hand plus any bonus chips (as wild ones).
func deal_hand() -> void:
	var h: Dictionary = table.hand_base.duplicate()
	h.wild = int(h.get("wild", 0)) + int(table.get("bonus", 0))
	table.bonus = 0
	table.hand = h
	table.spent = {}
	table.stack = hand_count(h)


func place_bet(key: String, amount: int) -> bool:
	if not _put_bet(key, amount):
		return false
	changed.emit()
	return true


## place_bet without telling the screens: whoever lays several at once tells them once, at the end
## (each telling is a full refresh of the table).
func _put_bet(key: String, amount: int) -> bool:
	if phase != Phase.TABLE or is_called_spin() or amount <= 0 or hand_for(key) < amount or not can_bet_on(key):
		return false
	var ty := bet_type(key)
	var own: int = mini(amount, int(table.hand.get(ty, 0)))
	table.hand[ty] -= own
	table.hand.wild -= amount - own
	var sp: Dictionary = table.spent.get(key, {})
	sp[ty] = int(sp.get(ty, 0)) + own
	sp.wild = int(sp.get("wild", 0)) + amount - own
	table.spent[key] = sp
	table.stack = hand_count(table.hand)
	if ty == "outside":
		used_outside = true
	for c in felt.chips_on(key):
		if c.is_bet():
			c.value += amount
			return true
	felt.add_chip("bet", key, amount)
	return true


## Put up to `n` of the chips placed on `key` back in the hand (wild ones first, so the hand keeps
## its flexible chips). Chips that weren't from this hand (an En Prison bet) just leave.
func _return_chips(key: String, n: int) -> void:
	var sp: Dictionary = table.get("spent", {}).get(key, {})
	for ty in ["wild", "inside", "outside"]:
		var b: int = mini(n, int(sp.get(ty, 0)))
		if b > 0:
			sp[ty] -= b
			table.hand[ty] = int(table.hand.get(ty, 0)) + b
			n -= b
	table.stack = hand_count(table.hand)


## Take `amount` betting chips back off one bet (for Undo). Returns how many came back.
func unbet(key: String, amount: int) -> int:
	if phase != Phase.TABLE or amount <= 0:
		return 0
	for c in felt.chips_on(key):
		if c.is_bet():
			var back: int = mini(amount, c.value)
			c.value -= back
			_return_chips(key, back)
			if c.value <= 0:
				felt.remove(c.id)
			changed.emit()
			return back
	return 0


## The betting chips on the felt now, as a layout: {bet key: chips}.
func current_layout() -> Dictionary:
	var l := {}
	for c in felt.chips:
		if c.is_bet():
			l[c.bet] = int(l.get(c.bet, 0)) + c.value
	return l


## Lay a saved layout: the bets on the felt are picked up, then each bet goes down as far as the
## hand (and the table's rules) allow. {"placed": chips laid, "short": chips that didn't fit}.
func apply_layout(layout: Dictionary) -> Dictionary:
	if phase != Phase.TABLE or is_called_spin():
		return {"placed": 0, "short": 0}
	clear_bets()
	var placed := 0
	var short := 0
	for key in layout:
		var want: int = int(layout[key])
		if not felt.board.has_bet(key) or not can_bet_on(key):
			short += want
			continue
		var amt: int = mini(want, hand_for(key))
		if amt > 0 and _put_bet(key, amt):
			placed += amt
			short += want - amt
		else:
			short += want
	if placed > 0:
		changed.emit()
	return {"placed": placed, "short": short}


## Pick up every betting chip on the felt (permanent chips stay put).
func clear_bets(keep: Array = []) -> bool:
	if phase != Phase.TABLE or is_called_spin():
		return false
	var got := false
	for c in felt.chips.duplicate():
		if c.is_bet() and not c.bet in keep:
			_return_chips(c.bet, c.value)
			felt.remove(c.id)
			got = true
	if got:
		changed.emit()
	return got


## Lay the previous spin's bets again, as far as the hand allows (bets already out count).
## `only` limits it to some keys. Returns the chips placed. Does nothing on a called spin.
func rebet(only: Array = []) -> int:
	if phase != Phase.TABLE or is_called_spin():
		return 0
	var placed := 0
	for key in last_bets:
		if not only.is_empty() and not key in only:
			continue
		var have := 0
		for c in felt.chips_on(key):
			if c.is_bet():
				have += c.value
		var amt: int = mini(last_bets[key] - have, hand_for(key))
		if amt > 0 and _put_bet(key, amt):
			placed += amt
	if placed > 0:
		changed.emit()
	return placed


## Pick your betting chips back up from a square before spinning.
func take_back(key: String) -> bool:
	if phase != Phase.TABLE:
		return false
	var got := false
	for c in felt.chips_on(key):
		if c.is_bet():
			_return_chips(key, c.value)
			felt.remove(c.id)
			got = true
	if got:
		changed.emit()
	return got


func can_place_chip(kind: String, key: String) -> bool:
	if not felt.board.has_bet(key):
		return false
	if felt.chips_on(key).any(func(c): return not c.is_bet() and c.kind == kind):
		return false   # copies of a chip go on separate spots: twins never share one
	var straight := Board.is_straight(key)
	if Content.CHIPS.get(kind, {}).get("zero_only", false):
		return straight and Board.straight_number(key) <= 0
	if Content.CHIPS.get(kind, {}).get("even_only", false):
		return key in Content.even_keys(felt.board) and can_bet_on(key)
	if Content.CHIPS.get(kind, {}).get("black_only", false):
		return straight and felt.board.is_black(Board.straight_number(key))
	if Content.CHIPS.get(kind, {}).get("column_only", false):
		return key.begins_with("COL") and can_bet_on(key)
	if Content.CHIPS.get(kind, {}).get("coldoz_only", false):
		return (key.begins_with("COL") or key.begins_with("DOZ")) and can_bet_on(key)
	if Content.CHIPS.get(kind, {}).get("box_only", false):
		return (key.begins_with("COL") or key.begins_with("DOZ") or key in Content.even_keys(felt.board)) and can_bet_on(key)
	if kind == "perm":
		return can_bet_on(key) or (straight and not felt.boss_is("no_outside"))
	if Content.CHIPS.get(kind, {}).get("line_only", false):
		return felt.board.is_line_bet(key)
	for lt in Content.LINE_FLAGS:   # cluster chips: one kind of line bet each
		if Content.CHIPS.get(kind, {}).get(lt, false):
			return felt.board.has_bet(key) and felt.board.bet(key).type == Content.LINE_FLAGS[lt] and can_bet_on(key)
	if straight:
		var targets := Content.target_numbers(kind, felt.board)
		if not targets.is_empty():
			return Board.straight_number(key) in targets
	return straight


## Place an inventory chip onto the felt (at a table or in the shop).
func place_chip(index: int, key: String) -> bool:
	if phase != Phase.TABLE and phase != Phase.SHOP:
		return false
	if index < 0 or index >= inventory.size():
		return false
	var item: Dictionary = inventory[index]
	if not can_place_chip(item.kind, key):
		return false
	inventory.remove_at(index)
	var nc = felt.add_chip(item.kind, key, item.value, item.get("flaw", ""))
	if item.kind == "lightning_rod" and felt.struck.is_empty():
		_strike()
	nc.mod = item.get("mod", "")
	nc.copies = int(item.get("copies", 1))
	fresh[str(nc.id)] = {"value": item.value, "copies": nc.copies, "whole": true}
	changed.emit()
	return true


## Placed since the last spin? Those placements aren't final: they can be picked back up free.
func is_fresh(chip_id: int) -> bool:
	return fresh.has(str(chip_id))


## Pick a provisional chip back up into the rack, free. (A chip stacked onto its twin by an old
## save comes back off the stack by the part added this turn.)
func unplace(chip_id: int) -> bool:
	var c = felt.find(chip_id)
	if (phase != Phase.TABLE and phase != Phase.SHOP) or c == null or c.is_bet() or not is_fresh(chip_id):
		return false
	var f: Dictionary = fresh[str(chip_id)]
	fresh.erase(str(chip_id))
	var inv := {"kind": c.kind}
	if c.flaw != "":
		inv.flaw = c.flaw
	if f.whole or f.value >= c.value:
		inv.value = c.value
		if c.mod != "":
			inv.mod = c.mod
		if c.copies > 1:
			inv.copies = c.copies
		felt.remove(chip_id)
	else:
		inv.value = f.value
		if f.copies > 1:
			inv.copies = f.copies
		c.value -= f.value
		c.copies = maxi(1, c.copies - f.copies)
	inventory.append(inv)
	changed.emit()
	return true


func expected_value() -> Dictionary:
	var ev: Dictionary = Preview.expected_value(felt)
	if not felt.ball.is_empty() and not Balls.is_plain(felt.ball):
		var plain = felt.copy()
		plain.ball = {}
		ev.take = Balls.expected_take(felt, Preview.spins(plain), Preview.spins(felt))
	return ev


# --- The Ball Bag ---------------------------------------------------------------------------

## Would a throw landing in `pocket` pay the table off? (The landing pocket alone, with the next
## ball's payout effects; a multi ball's extra pockets can only add to it.) For the table's
## big-moment lean: the outcome is already decided when the ball is thrown.
func would_clear(pocket: int) -> bool:
	if phase != Phase.TABLE or table.is_empty() or table.take >= table.target:
		return false
	return Resolver.resolve_spin(felt, pocket).take >= table.target - table.take


## What a throw landing in `pocket` is worth on its own against the whole target (1.0 = the full
## payment in one spin). Stages the throw: half slows the wheel, the whole target leans in.
func spin_ratio(pocket: int) -> float:
	if phase != Phase.TABLE or table.is_empty():
		return 0.0
	return Resolver.resolve_spin(felt, pocket).take / maxf(1.0, float(table.target))


## A random source for this table's balls, apart from the wheel's own (so the bag never changes
## where the wheel's balls land). `salt` picks a stream: 0 for the deal, then one per throw.
func _ball_rng(salt: int):
	return GameRng.new(hash([run_seed, night, table_idx, salt]))


## Deal the bag for a new table: thrown in bag order, slot 1 first (the player sets it in the
## Cage). Enforcers who mind your balls bench the fanciest ones (they throw as Ivory); Weighted
## balls can't be touched.
func _deal_balls(boss: bool, enforcer: String) -> void:
	_fit_bag()
	table.ball_order = range(balls.size())
	table.thrown = 0
	table.chalk = -99
	table.once = {}
	var bench := 0
	if boss:
		if Content.ENFORCERS[enforcer].get("bag", "") == "check":
			bench = 1
		if felt.boss_is("deposit"):
			bench = Content.COLLECTOR_TAKES
	var benched := []
	if bench > 0:
		var cands := []
		for i in range(balls.size()):
			if balls[i].get("eng", "") != "weighted" and Balls.fanciness(balls[i]) > 0:
				cands.append(i)
		cands.sort_custom(func(a, b): return Balls.fanciness(balls[a]) > Balls.fanciness(balls[b]) or (Balls.fanciness(balls[a]) == Balls.fanciness(balls[b]) and a < b))
		benched = cands.slice(0, bench)
		if not benched.is_empty():
			message += " %s holds your %s." % [Content.ENFORCERS[enforcer].name, ", ".join(benched.map(func(i): return Balls.spec(balls[i].kind).name))]
	table.benched = benched
	_ready_ball()


## The ball the next throw uses (a copy, with `slot` = its place in the bag, or -1).
## Past the end of the bag (respins, extra balls), and for benched balls: a plain Ivory ball.
func next_ball() -> Dictionary:
	return ball_at(int(table.get("thrown", 0)))


func ball_at(i: int) -> Dictionary:
	var order: Array = table.get("ball_order", [])
	if i < 0 or i >= order.size():
		var iv := Balls.ivory()
		iv.slot = -1
		return iv
	var idx: int = order[i]
	if idx >= balls.size():
		var iv2 := Balls.ivory()
		iv2.slot = -1
		return iv2
	var b: Dictionary = balls[idx].duplicate()
	b.slot = idx
	if idx in table.get("benched", []):
		b = Balls.ivory()
		b.slot = -1
		b.benched = idx
	return b


## The balls still to come at this table, in order (as many as there are spins left).
func upcoming_balls() -> Array:
	var out := []
	var t0: int = int(table.get("thrown", 0))
	for i in range(maxi(0, int(table.get("spins_left", 0)))):
		out.append(ball_at(t0 + i))
	return out


## Put the next ball on the felt, so odds and previews read it.
func _ready_ball() -> void:
	if table.is_empty():
		felt.ball = {}
		return
	var b := next_ball()
	b.chalk_at = int(table.get("chalk", -99))
	_fire_state(b)
	felt.ball = b if not Balls.is_plain(b) or b.chalk_at != -99 else {}


## Where in the bag a new ball can go: any slot to replace, plus a new slot while there's room.
func bag_slots(_kind: String) -> Array:
	# One ball per throw: a new ball (or an engraving) goes onto a ball already in the bag.
	return range(balls.size())


## A new table on a novel wheel: the Crooked Wheel's fat pockets move, the Carousel's arc
## starts somewhere new.
func _wheel_twists() -> void:
	var def: Dictionary = felt.board.def
	felt.weights = {}
	if def.get("crooked", false):
		var nums := range(1, felt.board.numbers + 1)
		for n in rng.shuffle(nums).slice(0, Content.CROOKED_FAT):
			felt.weights[n] = Content.CROOKED_WIDTH
	felt.arc_start = rng.range_i(0, felt.board.order.size() - 1) if def.get("carousel", false) else -1


## Where the ball lands: every pocket equally likely, unless the wheel is crooked.
func _draw_pocket() -> int:
	var pockets: Array = felt.board.pockets
	if felt.weights.is_empty():
		return pockets[rng.range_i(0, pockets.size() - 1)]
	return rng.pick_weighted(pockets, pockets.map(func(p): return felt.weight(p)))


func _note_landing(p: int) -> void:
	landings.append(p)
	if landings.size() > LANDINGS_MAX:
		landings = landings.slice(landings.size() - LANDINGS_MAX)


## Why trick slot `i` can't be played right now ("" when it can).
func trick_block(i: int) -> String:
	if i < 0 or i >= tricks.size():
		return "No trick there."
	if phase != Phase.TABLE or demo or puzzle != "":
		return "Tricks are played at the table, before a spin."
	if is_called_spin():
		return "Not on a called spin."
	var id: String = tricks[i]
	if id in table.get("armed", []) or (id == "hot" and str(table.get("hot", "")) != ""):
		return "%s is already waiting on this spin." % Content.TRICKS[id].name
	if id == "tell" and int(table.get("peek", -99)) != -99:
		return "You already know where this one's going."
	return ""


## Play trick slot `i`: it's used up. The Tell and Ace Up the Sleeve work now; the rest wait for
## the spin. Hot Square needs `key`, the bet spot it heats (any spot you could bet on).
func play_trick(i: int, key: String = "") -> bool:
	if trick_block(i) != "":
		return false
	var id: String = tricks[i]
	if Content.TRICKS[id].get("aim", false) and not hot_ok(key):
		return false
	tricks.remove_at(i)
	match id:
		"hot":
			table.hot = key
			felt.hot_square = key   # (previews and the pay-off chance count it from now)
		"tell":
			table.peek = _draw_pocket()
		"sleeve":
			table.hand.wild = int(table.hand.get("wild", 0)) + 2
			table.stack = hand_count(table.hand)
		_:
			var a: Array = table.get("armed", [])
			a.append(id)
			table.armed = a
	note("Trick: played %s" % Content.TRICKS[id].name)
	changed.emit()
	return true


## A spot Hot Square can heat: any bet spot on this wheel.
func hot_ok(key: String) -> bool:
	return key != "" and felt.board.has_bet(key)


## The spot Hot Square heated for this spin ("" if none).
func hot_square() -> String:
	return str(table.get("hot", "")) if phase == Phase.TABLE else ""


## The pockets The Tell lit (the ball lands in one of them), or [] if it isn't in play.
func tell_pockets() -> Array:
	var p: int = int(table.get("peek", -99)) if phase == Phase.TABLE else -99
	if p == -99:
		return []
	var order: Array = felt.board.order
	var at: int = order.find(p)
	if at < 0:
		return [p]
	var out := []
	for d in range(-Content.TELL_SPREAD, Content.TELL_SPREAD + 1):
		out.append(order[posmod(at + d, order.size())])
	return out


## The hot/cold strip, for show only (every spin is independent): over the last `window` landings,
## the most frequent numbers (seen at least twice) and the numbers that have gone longest unseen.
## {"hot": [[pocket, count], ...], "cold": [[pocket, spins_since], ...], "n": landings looked at}
func hot_cold(window: int = 37, top: int = 2) -> Dictionary:
	var recent: Array = landings.slice(maxi(0, landings.size() - window))
	var counts := {}
	for p in recent:
		counts[p] = int(counts.get(p, 0)) + 1
	var hot: Array = []
	for p in counts:
		if counts[p] >= 2:
			hot.append([p, counts[p]])
	hot.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and _last_seen(a[0]) < _last_seen(b[0])))
	var cold: Array = []
	if landings.size() >= 12:   # too few spins and "cold" means nothing
		for p in felt.board.pockets:
			cold.append([p, _last_seen(p)])
		cold.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	return {"hot": hot.slice(0, top), "cold": cold.slice(0, top), "n": recent.size()}


## Spins since `p` last landed (landings.size() + 1 if never in the record).
func _last_seen(p: int) -> int:
	for i in range(landings.size() - 1, -1, -1):
		if int(landings[i]) == p:
			return landings.size() - 1 - i
	return landings.size() + 1


## Nudges a table starts with: after the ball lands you may shift it a pocket or more along the
## wheel, a nudge a pocket. (None on puzzle nights and demo felts: their balls are the point.)
func table_nudges() -> int:
	if puzzle != "" or demo:
		return 0
	return Content.NUDGES + (felt.rule_level("soft_touch") if felt.has_rule("soft_touch") else 0)


func nudges_left() -> int:
	return int(table.get("nudges", 0)) if phase == Phase.TABLE and puzzle == "" and not demo else 0


## Throw the ball: where it lands, [pocket, second pocket (Twin Ball) or -99]. Kept with the table
## until the spin is scored, so asking again (or reloading the run) gives the same ball. Puzzle
## nights and The Tell have already said where it goes.
func draw_ball() -> Array:
	var d: Array = table.get("drawn", [])
	if d.size() == 2:
		return [int(d[0]), int(d[1])]
	var p: int = int(table.get("peek", -99))
	if puzzle != "" and not puzzle_pockets.is_empty():
		p = int(puzzle_pockets[mini(int(table.spins_used), puzzle_pockets.size() - 1)])
	elif p == -99:
		p = _draw_pocket()
	table.drawn = [p, _draw_pocket() if felt.board.def.get("twin", false) else -99]
	return table.drawn.duplicate()


## What the thrown ball would score where it lies and wherever a nudge can take it, in wheel order:
## [{"d": pockets moved (minus is anticlockwise), "pocket", "take", "cash", "grown", "pays"}].
## Worked out by the spin itself (balls, Tricks and rules included), so it's what you'd get.
func nudge_options() -> Array:
	var from: Array = draw_ball()
	var order: Array = felt.board.order
	var at: int = order.find(from[0])
	var reach: int = mini(nudges_left(), (order.size() - 1) / 2)
	var out := []
	_ready_throw()
	for d in range(-reach, reach + 1):
		var p: int = order[posmod(at + d, order.size())]
		_set_nudged(absi(d))
		var res := _resolve_throw(p, from[1], table.get("armed", []))
		var grown := 0
		for e in res.effects:
			if e.get("type", "") == "value" and int(e.get("delta", 0)) > 0:
				grown += int(e.delta)
		out.append({"d": d, "pocket": p, "take": res.take, "cash": res.cash, "grown": grown,
			"pays": float(table.take) + res.take >= float(table.target)})
	_set_nudged(0)
	return out


## Is there anything to nudge for: a pocket in reach that scores more (or as much, with more cash)?
static func nudge_worth(options: Array) -> bool:
	var here := {}
	for o in options:
		if o.d == 0:
			here = o
	return not here.is_empty() and options.any(func(o): return o.take > here.take + 0.5 or (o.take >= here.take and o.cash > here.cash))


## The nudge a sensible player would make: pay the table off as cheaply as possible; otherwise only
## for a gain worth the nudges (all of them on the last ball). Auto-spin and the sim bot use it.
func best_nudge(options: Array) -> int:
	var need: float = maxf(1.0, float(table.target) - float(table.take))
	var last: bool = int(table.spins_left) <= 1
	var best := 0
	var top := -INF
	for o in options:
		var v: float = minf(o.take, need) / need + 0.02 * minf(o.take / need, 5.0) + 0.002 * o.cash + 0.002 * o.grown
		v -= absi(o.d) * (0.0001 if last else Content.NUDGE_WORTH)
		if v > top + 1e-9 or (absf(v - top) <= 1e-9 and absi(o.d) < absi(best)):
			top = v
			best = o.d
	return best


## Shift the thrown ball `d` pockets along the wheel (minus is anticlockwise). False if you can't.
func nudge(d: int) -> bool:
	var cost: int = absi(d)
	if d == 0 or cost > nudges_left():
		return false
	var from: Array = draw_ball()
	var order: Array = felt.board.order
	table.drawn = [order[posmod(order.find(from[0]) + d, order.size())], from[1]]
	table.nudges = nudges_left() - cost
	table.nudged = int(table.get("nudged", 0)) + cost
	nudges_used += cost
	note("Nudged %d pocket%s, %s to %s" % [cost, "" if cost == 1 else "s", felt.board.label(from[0]), felt.board.label(table.drawn[0])])
	return true


## The felt reads how far the ball was nudged this spin and the nudges still in hand.
func _set_nudged(more: int) -> void:
	felt.nudged = int(table.get("nudged", 0)) + more
	felt.nudges_left = maxi(0, nudges_left() - more)


## What the felt needs to know about the throw that's about to be scored.
func _ready_throw() -> void:
	felt.hot_square = str(table.get("hot", ""))   # Hot Square: this spin only
	felt.final_spin = table.spins_left <= 1
	felt.spin_no = table.spins_used + 1
	felt.purse = cash
	felt.hoard = hand_count(table.get("hand_base", hand_size))
	felt.bought = items_bought
	felt.extra_ball = table.spins_used >= table.get("base_spins", 99)
	var ball := next_ball()
	ball.chalk_at = int(table.get("chalk", -99))
	_fire_state(ball)
	felt.ball = ball
	_set_nudged(0)


## Score one landing without moving the run on: the whole of a spin's result (the ball's extra
## pockets and Double Down included), the same every time it's asked.
func _resolve_throw(pocket: int, pocket2: int, armed: Array) -> Dictionary:
	var twin: bool = pocket2 != -99
	var ball: Dictionary = felt.ball
	var boss_rule: String = felt.boss_rule
	var thief: bool = (ball.kind == "thief" or ball.get("eng", "") == "hex") and boss_rule != ""
	if thief:   # the Thief Ball slips past the Enforcer's twist
		felt.boss_rule = ""
	var res := Resolver.resolve_twin(felt, pocket, pocket2) if twin else Resolver.resolve_spin(felt, pocket)
	if thief:
		felt.boss_rule = boss_rule
		res.felt_after.boss_rule = boss_rule
		res.log.rules.append("%s: slips past %s" % ["Thief Ball" if ball.kind == "thief" else "Hex", Content.ENFORCERS.get(table.get("enforcer", ""), {}).get("name", "the Enforcer")])
	var brng = _ball_rng(100 + int(table.get("thrown", 0)))
	var before = felt
	var draw := func() -> int:
		var ps: Array = before.board.pockets
		if before.weights.is_empty():
			return ps[brng.range_i(0, ps.size() - 1)]
		return brng.pick_weighted(ps, ps.map(func(q): return before.weight(q)))
	var rnd := func(n: int) -> int: return brng.range_i(0, n - 1)
	res.once = table.get("once", {}).duplicate(true)
	Balls.apply(res, before, ball, draw, rnd, res.once)
	res.ball = ball
	if "double" in armed and res.take > 0.0:   # Double Down
		res.take *= 2.0
		res.events.append({"kind": "mult", "key": "", "amount": 2.0, "label": "Double Down"})
		res.log.rules.append("Double Down: x2")
	return res


func spin(forced_pocket: int = -99, forced_second: int = -99) -> Dictionary:
	if phase != Phase.TABLE:
		return {}
	fresh = {}   # the spin makes every placement final
	if not table_offer.is_empty():   # spinning passes on the free pick (the table screen asks first)
		note("Free chip: passed by spinning (offered %s)" % ", ".join(table_offer.map(func(o): return Content.CHIPS[o.id].name)))
	table_offer = []
	var pressing: bool = is_paid()   # past the payment: a win counts, a miss gives back everything over it
	var over: float = press_over()
	var press_ask: float = press_need()
	var armed: Array = table.get("armed", [])
	if forced_pocket == -99:   # the ball as thrown (and nudged)
		var d: Array = draw_ball()
		forced_pocket = d[0]
		if forced_second == -99:
			forced_second = d[1]
	var pocket: int = forced_pocket
	var twin: bool = felt.board.def.get("twin", false)
	var pocket2: int = (forced_second if forced_second != -99 else _draw_pocket()) if twin else -99
	if not is_called_spin():
		last_bets = {}
		for c in felt.chips:
			if c.is_bet():
				last_bets[c.bet] = last_bets.get(c.bet, 0) + c.value
	_ready_throw()
	var keys := {}
	for c in felt.chips:
		if c.is_bet():
			keys[c.bet] = true
	var res := _resolve_throw(pocket, pocket2, armed)
	if "second" in armed and res.take <= 0.0 and not twin and not keys.is_empty():   # Second Chance
		var first: int = pocket
		pocket = _draw_pocket()
		res = _resolve_throw(pocket, pocket2, armed)
		res.log.rules.append("Second Chance: %d missed, thrown again" % first)
		res.second_from = first
	var ball: Dictionary = res.ball
	table.once = res.once
	res.nudged = int(table.get("nudged", 0))
	for k in ["armed", "drawn", "nudged", "hot", "peek"]:   # used up
		table.erase(k)
	if not demo:
		_note_landing(int(res.get("pocket", pocket)))
		if twin:
			_note_landing(pocket2)
	felt = res.felt_after
	res.tricks = armed
	felt.hot_square = ""
	_set_nudged(0)
	_strike()
	_after_throw(ball, res)
	if felt.arc_start >= 0:   # the Carousel's arc moves on (backwards, at the Ringmaster's table)
		var step: int = -2 if felt.boss_is("reverse_arc") else Content.ARC_STEP
		felt.arc_start = posmod(felt.arc_start + step, felt.board.order.size())
	if felt.boss_is("shifty") and (table.spins_used + 1) % 2 == 0:   # the Mechanic moves the fat pockets
		var arc: int = felt.arc_start
		_wheel_twists()
		felt.arc_start = arc
	if res.zero_tax:
		table.take *= 1.0 - Content.ZERO_TAX
	if res.get("zero_sweep", false):   # The Sweeper: a zero sweeps a fifth of what you'd built
		table.take = floor(table.take * (1.0 - Content.ZERO_SWEEP))
	if felt.boss_is("tempo") and res.take <= 0.0 and table.take > 0.0:
		var cut: float = floor(table.take * Content.TEMPO_CUT)
		table.take -= cut
		res.log.rules.append("Miss Tempo: a missed beat costs %s Take" % Num.num(cut))
		res.tempo_cut = cut
	table.take += res.take
	# Streaks: scoring throws in a row (hot), and misses in a row (cold), for the table's juice.
	res.cold_before = int(table.get("cold", 0))
	if res.take > 0.0:
		table.streak = int(table.get("streak", 0)) + 1
		table.cold = 0
	else:
		table.streak = 0
		table.cold = int(table.get("cold", 0)) + 1
	res.streak = table.streak
	var tl: Array = table.get("throw_log", [])
	tl.append(res.take > 0.0)   # the balls row ticks or crosses each throw
	table.throw_log = tl
	# Side objective bookkeeping.
	if not keys.is_empty():
		table.obj_spins = table.get("obj_spins", 0) + 1
		match table.get("objective", ""):
			"outside_only":
				if keys.keys().any(func(k): return not felt.board.is_outside(k)):
					table.obj_ok = false
			"few":
				if keys.size() > 3:
					table.obj_ok = false
	if res.take > 0.0:
		table.obj_hits = table.get("obj_hits", 0) + 1
	if res.events.any(func(e): return e.kind == "win" and e.label == "straight"):
		table.obj_straight = true
	table.prev_keys = keys.keys()
	var mix: Dictionary = table.get("mix", {})
	for k in keys:
		var kind := "straight" if Board.is_straight(k) else ("inside" if felt.board.is_line_bet(k) else "outside")
		mix[kind] = mix.get(kind, 0) + 1
	table.mix = mix
	if res.take > best_spin:
		best_spin_info = spin_breakdown(res)
	best_spin = maxf(best_spin, res.take)
	# The table's own record, for the coach's debrief: what scored, how hard the spin multiplied,
	# and how many of the betting chips went on the build's area.
	var scored: Dictionary = table.get("scored", {})
	var mult := 1.0
	for e in res.events:
		if e.kind in ["win", "bonus"] and e.get("chip", "") != "":
			var ck: String = e.chip if e.chip != "ball" else str(res.get("ball", {}).get("kind", "ivory"))
			contrib[ck] = contrib.get(ck, 0.0) + e.amount
			scored[ck] = scored.get(ck, 0.0) + e.amount
		elif e.kind == "mult":
			mult *= float(e.amount)
	table.scored = scored
	table.mult_peak = maxf(float(table.get("mult_peak", 1.0)), mult)
	if aim != "":
		var ab: Array = table.get("aim_bets", [0, 0])
		for k in keys:
			ab = [ab[0] + (1 if Coach.in_area(aim, felt.board, k) else 0), ab[1] + 1]
		table.aim_bets = ab
	table.bonus = int(table.get("bonus", 0)) + int(res.get("bonus", 0))
	if not is_called_spin():
		var won := {}
		for e in res.events:
			if e.get("kind", "") in ["win", "push"] and last_bets.has(str(e.get("key", ""))):
				won[str(e.key)] = true
		last_won = won.keys()
	cash += res.cash
	if res.cash > 0:
		var from_events := 0
		for e in res.events:
			if e.kind == "cash":
				var src: String = Content.CHIPS[e.chip].name if Content.CHIPS.has(e.get("chip", "")) else e.label.capitalize()
				log_cash(src, int(e.amount))
				from_events += int(e.amount)
		if res.cash > from_events:
			log_cash("Felt upgrades", res.cash - from_events)
	table.spins_used += 1
	table.spins_left += res.respins - 1
	table.thrown = int(table.get("thrown", 0)) + 1
	if felt.boss_is("juggle"):   # the Juggler reshuffles what's left
		var order: Array = table.get("ball_order", [])
		var t0: int = table.thrown
		if t0 < order.size():
			var rest: Array = _ball_rng(200 + t0).shuffle(order.slice(t0))
			table.ball_order = order.slice(0, t0) + rest
	_ready_ball()
	deal_hand()   # unplaced chips are gone: a fresh hand for the next spin
	last_result = res
	if felt.boss_is("clock") and table.take < table.target:
		var grow: float = Content.big_ceil(table.get("base_target", table.target) * Content.CLOCK_STEP)
		table.target += grow
		res.log.rules.append("The Timekeeper: the payment grows by %s" % Num.num(grow))
	if demo:
		pass   # a demo felt only shows off: no clear, no bust
	elif pressing:
		table.presses = int(table.get("presses", 0)) + 1
		res.pressed = true
		res.press_need = press_ask
		if res.take < press_ask:   # the house takes back what was over the payment, and the balls
			res.press_lost = over
			table.press_lost = over
			table.press_missed = true
			table.take = table.target
			table.spins_left = 0
			res.log.rules.append("Pressed and missed (needed %s): %s spare Take goes back to the house" % [Num.num(press_ask), Num.num(over)])
			_clear_table()
		else:
			table.take = maxf(table.take, table.target)
			if table.spins_left <= 0:
				_clear_table()
	elif table.take >= table.target and press_offers and puzzle == "" and not safety_net and table.spins_left > 0:
		table.paid = true   # paid, with balls left: cash out or press on
		table.paid_used = table.spins_used   # side bets are settled now: pressing can't spoil them
		table.paid_left = table.spins_left
		table.paid_job = objective_met()
	elif table.take >= table.target:
		_clear_table()
	elif safety_net and table.spins_left <= 0:
		res.spotted = true   # the guided night: Uncle Wei covers the rest (main says so)
		table.take = table.target
		_clear_table()
	elif table.spins_left <= 0:
		_lose("Payment missed: %s of %s. Mr. Vance's men walk you out back." % [Num.num(table.take), Num.num(table.target)])
	changed.emit()
	return res


## The payment is met and the table is still open: cash out, or press your luck with the next ball.
func is_paid() -> bool:
	return phase == Phase.TABLE and bool(table.get("paid", false))


## The Take over the payment: what a missed press gives back.
func press_over() -> float:
	return maxf(0.0, float(table.take) - float(table.target)) if is_paid() else 0.0


## What the next press must score to win: a quarter of the payment, then a half, and so on up.
func press_need() -> float:
	return maxf(1.0, ceilf(float(table.target) * Content.PRESS_STEP * (int(table.get("presses", 0)) + 1))) if is_paid() else 0.0


## Leave a paid table with everything on it.
func cash_out() -> bool:
	if not is_paid():
		return false
	_clear_table()
	changed.emit()
	return true


## On Fire's state at this table: how many throws it has scored, and whether a miss put it out.
func _fire_state(b: Dictionary) -> void:
	if b.get("eng", "") != "on_fire":
		return
	var fk := "fire%d" % int(b.get("slot", -1))
	b.heat = int(table.get("once", {}).get(fk, 0))
	b.doused = table.get("once", {}).get(fk + "_out", false)


## The bag remembers: Glass cracks and shatters, Piggy saves up, Chalk marks the wheel, the
## Horseshoe earns a ball.
func _after_throw(ball: Dictionary, res: Dictionary) -> void:
	var slot: int = int(ball.get("slot", -1))
	var scored: bool = res.take > 0.0
	if res.get("chalk_hit", false):
		table.chalk = -99
	if ball.get("eng", "") == "chalk":
		table.chalk = res.pocket
		res.log.rules.append("Chalk Mark: the croupier chalks %s" % felt.board.label(res.pocket))
	if ball.get("eng", "") == "on_fire":   # On Fire: heats up with each hit, a miss puts it out
		var fk := "fire%d" % slot
		if not table.once.get(fk + "_out", false):
			if scored:
				table.once[fk] = int(table.once.get(fk, 0)) + 1
			else:
				table.once[fk + "_out"] = true
				res.log.rules.append("On Fire: the ball goes out")
	if ball.get("eng", "") == "horseshoe" and not scored and not table.once.get("horse%d" % slot, false):
		table.once["horse%d" % slot] = true
		res.respins += 1
		res.log.rules.append("Horseshoe: +1 ball")
	if slot < 0 or slot >= balls.size():
		return
	if scored:   # Compound and Infinity remember every win
		balls[slot].wins = int(balls[slot].get("wins", 0)) + 1
	match ball.kind:
		"glass":
			if scored:
				balls[slot].hits = int(balls[slot].get("hits", 0)) + 1
				if balls[slot].hits >= Content.GLASS_HITS:
					balls[slot] = Balls.ivory()
					res.cash += Content.GLASS_SHARDS
					res.glass_broke = true
					res.log.rules.append("The Glass Ball shatters: +$%d for the shards" % Content.GLASS_SHARDS)
					res.events.append({"kind": "cash", "key": "", "amount": Content.GLASS_SHARDS, "label": "glass shards", "chip": ""})
		"piggy":
			if res.get("piggy_paid", 0) > 0:
				balls[slot].piggy = 0
			elif not scored:
				balls[slot].piggy = int(balls[slot].get("piggy", 0)) + Content.PIGGY_SAVE
				res.log.rules.append("Piggy Ball: +$%d saved inside ($%d)" % [Content.PIGGY_SAVE, balls[slot].piggy])


func _clear_table() -> void:
	if puzzle != "":   # a puzzle is one table: clearing it solves it
		note_table("solved", table.take)
		total_take += table.take
		take_marks.append(total_take)
		nights_cleared = 1
		phase = Phase.VICTORY
		message = "Solved!"
		run_ended.emit(true)
		return
	var t: float = table.take
	var comps := mini(cash / Content.COMPS_PER, Content.COMPS_MAX + int(mode().get("interest", 0)))
	# Cleared with balls to spare: the balls-left cash becomes one option of a bonus pick.
	var pick: bool = table.spins_left >= Content.EARLY_CLEAR_SPINS
	var base_pay: int = Content.CLEAR_CASH[table_idx] + night * Content.CLEAR_CASH_STEP   # pay keeps pace with prices
	var per_left: int = Content.CASH_PER_SPIN_LEFT * (2 if "night_cap" in vouchers else 1)
	var reward: int = base_pay + (0 if pick else table.spins_left * per_left) + comps
	log_cash("Base pay", base_pay)
	if not pick:
		log_cash("Balls left", table.spins_left * per_left)
	log_cash("Interest", comps)   # +$1 per $5 held, up to $5: a reason to save
	if "comp_card" in vouchers:
		reward += Content.COMP_CARD_CASH
		log_cash("Comp Card", Content.COMP_CARD_CASH)
	if felt.has_rule("comped"):
		reward += Content.COMPED_CASH * felt.rule_level("comped")
		log_cash("Comped", Content.COMPED_CASH * felt.rule_level("comped"))
	if felt.has_rule("compound_interest"):
		reward += cash / 10 * felt.rule_level("compound_interest")
		log_cash("Compound Interest", cash / 10 * felt.rule_level("compound_interest"))
	var extras := []   # [label, cash]: conditions, routes, objectives and side bets
	match table.get("condition", ""):
		"early":
			if int(table.get("paid_used", table.spins_used)) <= 3:
				extras.append(["EARLY BIRD", 2])
		"short_stack":
			extras.append(["THIN STACK", 2])
	var route: Dictionary = Content.ROUTES.get(table.get("route", ""), {})
	if not route.is_empty() and not table.boss:
		extras.append([route.name.to_upper(), route.cash])
	if bool(table.get("paid_job", objective_met())):
		extras.append([Content.OBJECTIVES[table.objective].name.to_upper(), Content.OBJECTIVES[table.objective].cash])
	if table.get("lou_bet", false) and int(table.get("paid_left", table.spins_left)) >= 2:
		extras.append(["LOU'S SIDE BET", Content.LOU_PAYOUT])
	if table.get("quick_bet", false) and int(table.get("paid_used", table.spins_used)) <= Content.QUICK_BET_BALLS:
		extras.append(["LOU'S QUICK BET", Content.QUICK_BET_PAY])
	if table.get("rigged", false):   # the Pit Boss's special table: double the cash
		extras.append(["RIGGED TABLE", reward])
	for x in extras:
		reward += x[1]
		log_cash("Side jobs" if x[0] in Content.OBJECTIVES.values().map(func(o): return o.name.to_upper()) else x[0].capitalize(), x[1])
	cash += reward
	note_table("cleared", t)
	if table_idx == 2:
		for ci in felt.perm_chips():   # Compound Interest: a level for every night cleared
			if ci.kind == "compound":
				ci.value += ci.copies
	overflow += maxf(0.0, floor(t - table.target))
	total_take += t
	take_marks.append(total_take)
	felt.clear_bets()
	felt.frozen_id = -1
	var info := {"night": night, "table": table_idx, "take": t, "target": table.target,
		"reward": reward, "spins_left": table.spins_left, "spins_used": table.spins_used, "comps": comps, "boss": table.boss, "bonus_pick": pick, "extras": extras,
		"enforcer": table.enforcer, "scored": table.get("scored", {}), "mult_peak": table.get("mult_peak", 1.0),
		"aim_bets": table.get("aim_bets", [0, 0]), "presses": int(table.get("presses", 0)), "paid_used": int(table.get("paid_used", table.spins_used)), "paid_left": int(table.get("paid_left", table.spins_left)), "press_missed": bool(table.get("press_missed", false)), "press_lost": float(table.get("press_lost", 0.0))}
	if table.boss:
		beaten.append(table.enforcer)
	if not goal_reached() and total_take >= goal_total():
		# The goal's reached: the run is won, but the house lets you play on until a table beats you.
		goal_night = night
		just_reached = true
		info["goal_reached"] = true
	if table_idx == 2:
		nights_cleared += 1
		night += 1
		table_idx = 0
		skipped_tables = []
	else:
		table_idx += 1
	message = "Paid! +$%d (%d base, %d spins left, %d interest)." % [reward, Content.CLEAR_CASH[info.table] + info.night * Content.CLEAR_CASH_STEP, info.spins_left, comps]
	_open_shop(info)
	table_cleared.emit(info)


## One report line for the table just finished ("cleared" or "lost").
func note_table(result: String, take_now: float) -> void:
	table_log.append([night, table_idx, take_now, float(table.get("target", 0.0)), result])
	var mix: Dictionary = table.get("mix", {})
	var bits := ["N%d %s%s: pay %s, %s with %s in %d spin%s" % [night + 1, table_name(),
		(" vs " + Content.ENFORCERS[table.enforcer].name) if table.get("boss", false) and table.get("enforcer", "") != "" else "",
		Num.num(table.get("target", 0)), result, Num.num(take_now), table.get("spins_used", 0), "" if table.get("spins_used", 0) == 1 else "s"]]
	bits.append("bets %d straight / %d inside / %d outside" % [mix.get("straight", 0), mix.get("inside", 0), mix.get("outside", 0)])
	if table.get("condition", "") != "":
		bits.append("condition " + Content.CONDITIONS[table.condition].name)
	if table.get("route", "") != "":
		bits.append("route " + Content.ROUTES[table.route].name)
	if table.get("objective", "") != "":
		bits.append("job %s %s" % [Content.OBJECTIVES[table.objective].name, "done" if objective_met() else "missed"])
	report.append(". ".join(bits))


## Note something for the report (free picks, Cage buys and the like).
func note(line: String) -> void:
	report.append("  " + line)


## The whole run as text for a playtester to paste: who, what, how it went, where the money and
## the Take came from.
func run_report() -> String:
	var lines := ["ROULETTER RUN REPORT  v%s" % preload("res://core/version.gd").VERSION,
		"%s, %s%s, seed %d" % [Wheels.get_def(wheel_id).name, ["", "Act I", "Act II", "endless"][clampi(acts, 0, 3)],
			(", " + Content.CHALLENGES[challenge].name) if challenge != "" else (", weekly" if weekly != "" else (", grade %d" % (grade + 1) if grade > 0 else "")), run_seed],
		"Result: %s. Nights cleared %d. Total Take %s. Best spin +%s." % [
			"WON" if phase == Phase.VICTORY else ("lost" if phase == Phase.GAME_OVER else "in progress"), nights_cleared, Num.num(total_take), Num.num(best_spin)], ""]
	lines.append_array(report)
	lines.append("")
	lines.append("Money: " + ", ".join(cash_sources().slice(0, 6).map(func(x): return "%s $%d" % [x[0], x[1]])))
	lines.append("Top chips: " + ", ".join(top_contributors(5).map(func(x): return "%s +%d" % [item_title(x[0]), x[1]])))
	lines.append("Felt at the end: " + ", ".join(felt.perm_chips().map(func(c): return "%s x%d on %s" % [Content.CHIPS[c.kind].name, c.value, c.bet])))
	lines.append("House Rules: " + (", ".join(felt.house_rules.map(func(r): return Content.HOUSE_RULES[r].name)) if not felt.house_rules.is_empty() else "none"))
	return "\n".join(lines)


func log_cash(source: String, amount: int) -> void:
	if amount > 0:
		cash_log[source] = cash_log.get(source, 0) + amount


## Where the run's money came from, biggest first: [[source, dollars], ...].
func cash_sources() -> Array:
	var ks: Array = cash_log.keys()
	ks.sort_custom(func(a, b): return cash_log[a] > cash_log[b])
	return ks.map(func(k): return [k, cash_log[k]])


## The biggest parts of a spin, for the run summary: {take, pocket, parts: [[label, text]]}.
func spin_breakdown(res: Dictionary) -> Dictionary:
	var by := {}
	for e in res.events:
		if e.kind in ["win", "bonus"]:
			var k: String = "Bets" if e.get("chip", "") == "bet" else (Content.CHIPS[e.chip].name if Content.CHIPS.has(e.get("chip", "")) else (Balls.spec(res.get("ball", {}).get("kind", "ivory")).name if e.get("chip", "") == "ball" else e.label.capitalize()))
			by[k] = by.get(k, 0.0) + e.amount
	var parts := []
	var keys: Array = by.keys()
	keys.sort_custom(func(a, b): return by[a] > by[b])
	for k in keys.slice(0, 4):
		parts.append([k, "+%d" % int(by[k])])
	for e in res.events:
		if e.kind == "mult":
			parts.append([e.label, "x%s" % (str(snappedf(e.amount, 0.01)))])
	return {"take": res.take, "pocket": felt.board.label(res.pocket), "parts": parts.slice(0, 7)}


## A chip's or a ball's name, for summaries.
static func item_title(id: String) -> String:
	if Content.CHIPS.has(id):
		return Content.CHIPS[id].name
	return Content.BALLS.get(id, {}).get("name", id)


## Chip kinds (and balls) that scored the most this run: [[kind, take], ...], biggest first.
func top_contributors(n: int = 3) -> Array:
	var ks: Array = contrib.keys().filter(func(k): return k != "bet" and (Content.CHIPS.has(k) or Content.BALLS.has(k)))
	ks.sort_custom(func(a, b): return contrib[a] > contrib[b])
	var out := []
	for k in ks.slice(0, n):
		out.append([k, int(contrib[k])])
	return out


## Has this table's side objective been done (checked at the clear)?
func objective_met() -> bool:
	match table.get("objective", ""):
		"outside_only", "few":
			return table.obj_ok and table.get("obj_spins", 0) > 0
		"straight":
			return table.get("obj_straight", false)
		"three_hits":
			return table.get("obj_hits", 0) >= 3
	return false


## Progress text for the HUD.
func objective_text() -> String:
	var o: String = table.get("objective", "")
	if o == "":
		return ""
	var d: Dictionary = Content.OBJECTIVES[o]
	var state := ""
	match o:
		"outside_only", "few":
			state = "" if table.obj_ok else "  (blown)"
		"straight":
			state = "  DONE" if table.get("obj_straight", false) else ""
		"three_hits":
			state = "  %d/3" % mini(3, table.get("obj_hits", 0))
	return "%s: %s +$%d%s" % [d.name, d.desc, d.cash, state]


## Walk away mid-run: counts as a loss (Markers for nights already cleared are kept).
func abandon() -> bool:
	if phase != Phase.TABLE and phase != Phase.SHOP:
		return false
	if table.is_empty():
		table = {"take": 0.0}
	_lose("You walk away from the table.")
	return true


func _lose(why: String) -> void:
	if not table.is_empty():
		note_table("LOST", table.get("take", 0.0))
	total_take += table.take
	phase = Phase.GAME_OVER
	message = why
	run_ended.emit(false)


## Against a ghost's take_marks: how far ahead (+) or behind (-) this run is after the same number
## of cleared tables, or null when the ghost never got that far (or there's nothing to compare).
static func ghost_gap(mine: Array, ghost: Array):
	if mine.is_empty() or ghost.is_empty():
		return null
	var i: int = mine.size() - 1
	if i >= ghost.size():
		return null
	return float(mine[i]) - float(ghost[i])


## New players meet the extra systems one night at a time: side jobs from night 2, table
## conditions and the route pick from night 3, Cage events from night 4. Veterans get them all.
const ONBOARD_NIGHT := {"objective": 1, "condition": 2, "route": 2, "event": 3, "skip": 1}


func feature_on(f: String) -> bool:
	return not new_player or night >= ONBOARD_NIGHT.get(f, 0)


func _roll_condition() -> String:
	return rng.pick(Content.CONDITIONS.keys()) if night >= 1 and feature_on("condition") and not table_is_boss(table_idx) else ""


func _roll_objective() -> String:
	return rng.pick(Content.OBJECTIVES.keys()) if feature_on("objective") else ""


## chips_only: just special chips (the per-table pick), never the plain Permanent.
func _opening_offer(chips_only: bool = false) -> Array:
	var out := []
	var dirs: Array = rng.shuffle(Content.DIRECTIONS.keys())
	if not chips_only:
		# The run's opening pick always has one reliable option: something for the outside boxes.
		var safe: String = rng.pick(["outside", "even"])
		dirs.erase(safe)
		dirs.push_front(safe)
	for d in dirs:
		if out.size() >= 3:
			break
		var pool := []
		for k in Content.CHIPS:
			if chips_only and (k == "perm" or (Content.CHIPS[k].get("zero_only", false) and felt.board.zeros.is_empty())):
				continue
			if (k in unlocked or k == "perm") and d in Content.tags_of(k):
				pool.append(k)
		if not chips_only:
			for k in Content.HOUSE_RULES:
				if k in unlocked and d in Content.tags_of(k) and not felt.has_rule(k) and not Content.HOUSE_RULES[k].get("trophy", false):
					pool.append(k)
		pool = pool.filter(func(k): return not out.any(func(o): return o.id == k))
		if pool.is_empty():
			continue
		var id: String = _pick_rare(pool)
		out.append({"type": "chip" if Content.CHIPS.has(id) else "rule", "id": id, "dir": d, "price": 0,
			"vendor": "gift", "currency": "cash", "sold": false})
	return out


## Pick by rarity: common items show up more often than rare and legendary ones.
func _pick_rare(ids: Array):
	var w := []
	for id in ids:
		w.append(Content.RARITY_WEIGHT[Content.rarity_of(id)] * Content.tier_weight(Content.tier_of(id), night))
	return rng.pick_weighted(ids, w)


## Lightning Rod: strike fresh numbers for the next spin (none without a Rod on the felt).
func _strike() -> void:
	felt.struck = []
	if not felt.perm_chips().any(func(c): return c.kind == "lightning_rod"):
		return
	var nums: Array = felt.board.pockets.filter(func(p): return p > 0)
	for i in range(Content.LIGHTNING_STRIKES):
		var p: int = rng.pick(nums)
		nums.erase(p)
		felt.struck.append(p)


## The Cage opens after a table is paid (run_state.gd fills this in).
func _open_shop(_info: Dictionary = {}) -> void:
	pass
