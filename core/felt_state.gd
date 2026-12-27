extends RefCounted
## Everything on the felt for one run: the board (wheel), chips, felt upgrades, House Rules,
## the current Enforcer twist and streak memory. The resolver reads a copy of this.

const Board := preload("res://core/board.gd")
const Chip := preload("res://core/chip.gd")
const Content := preload("res://core/content.gd")

var board
var chips: Array = []
var square_upgrades: Dictionary = {}   ## pocket id -> upgrade id
var bet_upgrades: Dictionary = {}      ## outside bet key -> upgrade id
var upgrade_levels: Dictionary = {}    ## "s<pocket>" / "b<bet key>" -> an upgrade's level, when above 1
var house_rules: Array = []            ## relics bought in the shop
var rule_levels: Dictionary = {}       ## House Rule id -> its level, when above 1 (Content.LEVELLING_RULES)
var wheel_rules: Array = []            ## rules built into the wheel (French: la_partage)
var boss_rule: String = ""             ## current Enforcer twist
var condition: String = ""             ## current table condition (Content.CONDITIONS)
var frozen_id: int = -1                ## chip frozen by the "frozen" Enforcer
var red_streak: int = 0
var hit_streak: int = 0                ## scoring spins in a row (Momentum)
var struck: Array = []                 ## Lightning Rod: the numbers struck for the next spin
var final_spin := false                ## this spin is the table's last (Last Call)
var hot_square := ""                  ## Hot Square (a Trick): the bet spot paying x3 this spin
var spin_no := 0                       ## which spin of the table this is, 1-based (Double Down, Late Bloomer)
var last_pocket: int = -99
var next_id: int = 1
var weights: Dictionary = {}           ## Crooked Wheel: pocket -> width (missing = 1); payouts follow
var extra_ball := false               ## this spin is past the table's usual count of balls (Encore)
var second_wind_used := false          ## Second Wind already paid out at this table
var ovation_used := false              ## Standing Ovation already paid out at this table
var arc_start: int = -1                ## Carousel: index into the wheel order where the hot arc begins (-1 = none)
var purse: int = 0                     ## the run's cash as the ball is thrown (War Chest)
var hoard: int = 0                     ## the run's betting-chip stack as the ball is thrown (Chip Leader, Whale)
var bought: int = 0                    ## items bought in the Cage this run (Shopaholic)
var flat_scale := 1.0                  ## flat Take bonuses scale with the night's payments (1.0 on night 1)
var nudged: int = 0                    ## pockets the ball was nudged this spin (Thumb on the Rail)
var nudges_left: int = 0               ## nudges still in hand as the spin scores (Cool Head)
var ball: Dictionary = {}              ## the ball about to be thrown (run.next_ball()); {} = a plain ball


func _init(wheel_id: String = "european", shared_board = null) -> void:
	board = shared_board if shared_board != null else Board.new(wheel_id)
	wheel_rules = board.def.rules.duplicate()


func copy():
	var f = get_script().new(board.wheel_id, board)  # geometry is immutable, safe to share
	for c: Chip in chips:   # (chip.copy(), written out: every spin worked out starts here)
		var o := Chip.new(c.id, c.kind, c.bet, c.value)
		o.flaw = c.flaw
		o.mod = c.mod
		o.copies = c.copies
		f.chips.append(o)
	f.square_upgrades = square_upgrades.duplicate()
	f.bet_upgrades = bet_upgrades.duplicate()
	f.upgrade_levels = upgrade_levels.duplicate()
	f.struck = struck.duplicate()
	f.house_rules = house_rules.duplicate()
	f.rule_levels = rule_levels.duplicate()
	f.wheel_rules = wheel_rules.duplicate()
	f.boss_rule = boss_rule
	f.condition = condition
	f.frozen_id = frozen_id
	f.red_streak = red_streak
	f.hit_streak = hit_streak
	f.final_spin = final_spin
	f.spin_no = spin_no
	f.hot_square = hot_square
	f.last_pocket = last_pocket
	f.next_id = next_id
	f.weights = weights.duplicate()
	f.arc_start = arc_start
	f.extra_ball = extra_ball
	f.second_wind_used = second_wind_used
	f.ovation_used = ovation_used
	f.ball = ball.duplicate()
	f.purse = purse
	f.hoard = hoard
	f.bought = bought
	f.flat_scale = flat_scale
	f.nudged = nudged
	f.nudges_left = nudges_left
	f.sets = sets
	return f


## Plain data for run saves (store_var keeps the int/float types).
func to_dict() -> Dictionary:
	var cs := []
	for c in chips:
		cs.append({"id": c.id, "kind": c.kind, "bet": c.bet, "value": c.value, "flaw": c.flaw, "mod": c.mod, "copies": c.copies})
	return {"wheel": board.wheel_id, "chips": cs, "square_upgrades": square_upgrades.duplicate(),
		"bet_upgrades": bet_upgrades.duplicate(), "upgrade_levels": upgrade_levels.duplicate(), "struck": struck.duplicate(), "house_rules": house_rules.duplicate(), "rule_levels": rule_levels.duplicate(),
		"wheel_rules": wheel_rules.duplicate(), "boss_rule": boss_rule, "condition": condition, "frozen_id": frozen_id,
		"red_streak": red_streak, "hit_streak": hit_streak, "last_pocket": last_pocket, "next_id": next_id,
		"weights": weights.duplicate(), "arc_start": arc_start, "second_wind_used": second_wind_used, "ovation_used": ovation_used, "flat_scale": flat_scale}


static func from_dict(d: Dictionary):
	var f = load("res://core/felt_state.gd").new(d.wheel)
	for c in d.chips:
		var chip = Chip.new(c.id, c.kind, c.bet, c.value)
		chip.flaw = c.flaw
		chip.mod = c.get("mod", "")
		chip.copies = int(c.get("copies", 1))
		if f.board.has_bet(chip.bet):   # (chips on the old call bets, removed in 0.3.26, are dropped)
			f.chips.append(chip)
	f.square_upgrades = d.square_upgrades.duplicate()
	for n in f.square_upgrades.keys():   # the Pinned Pocket (call bets only) went with them
		if f.square_upgrades[n] == "pinned":
			f.square_upgrades.erase(n)
	f.bet_upgrades = d.bet_upgrades.duplicate()
	for k in f.bet_upgrades.keys():
		if not f.board.has_bet(k):
			f.bet_upgrades.erase(k)
	f.upgrade_levels = d.get("upgrade_levels", {}).duplicate()
	f.struck = d.get("struck", []).duplicate()
	f.house_rules = d.house_rules.duplicate()
	f.rule_levels = d.get("rule_levels", {}).duplicate()
	f.wheel_rules = d.wheel_rules.duplicate()
	f.boss_rule = d.boss_rule
	f.condition = d.get("condition", "")
	f.frozen_id = d.frozen_id
	f.red_streak = d.red_streak
	f.hit_streak = d.hit_streak
	f.last_pocket = d.last_pocket
	f.next_id = d.next_id
	f.weights = d.get("weights", {}).duplicate()
	f.arc_start = int(d.get("arc_start", -1))
	f.second_wind_used = bool(d.get("second_wind_used", false))
	f.ovation_used = bool(d.get("ovation_used", false))
	f.flat_scale = float(d.get("flat_scale", 1.0))
	return f


## How wide a pocket is (Crooked Wheel); 1 everywhere else.
func weight(p: int) -> int:
	return int(weights.get(p, 1))


func total_weight() -> int:
	if weights.is_empty():
		return board.pockets.size()
	var t := 0
	for p in board.pockets:
		t += weight(p)
	return t


## The chance the ball lands in pocket `p` on one ball.
func pocket_chance(p: int) -> float:
	return float(weight(p)) / total_weight()


## What a bet pays, x:1. Fair minus the zeros: the number pockets' width over the bet's width,
## minus one. With no crooked pockets this is the board's usual payout.
func payout_of(key: String) -> float:
	if boss_is("short_odds"):   # The Bookie: one less to 1, never below evens
		return maxf(1.0, _payout_raw(key) - 1.0)
	return _payout_raw(key)


func _payout_raw(key: String) -> float:
	var b: Dictionary = board.bet(key)
	if weights.is_empty():
		return b.payout
	var num_w := 0
	for n in range(1, board.numbers + 1):
		num_w += weight(n)
	var cw := 0
	for p in b.numbers:
		cw += weight(p)
	return float(num_w) / maxf(1.0, cw) - 1.0


## Carousel: the pockets inside the hot arc (`offset` arcs ahead: 1 = where it goes next).
func arc_pockets(offset: int = 0) -> Array:
	if arc_start < 0:
		return []
	var out := []
	var o: Array = board.order
	var start: int = (arc_start + offset * Content.ARC_STEP) % o.size()
	for i in range(Content.ARC_LEN):
		out.append(o[(start + i) % o.size()])
	return out


## Is this Enforcer twist in force? (The Owner's table combines several.)
func boss_is(rule: String) -> bool:
	return boss_rule == rule or (boss_rule == "owner" and rule in Content.OWNER_RULES)


## A felt upgrade's level on a square (pocket) or an outside box (bet key): 1 unless stacked.
func sq_level(pocket: int) -> int:
	return maxi(1, int(upgrade_levels.get("s%d" % pocket, 1)))


func bet_level(key: String) -> int:
	return maxi(1, int(upgrade_levels.get("b" + key, 1)))


## A rule's level: 0 if it isn't in force, 1 for a plain one, more once it's been levelled.
func rule_level(id: String) -> int:
	if not has_rule(id):
		return 0
	return maxi(1, int(rule_levels.get(id, 1)))


func has_rule(id: String) -> bool:
	if boss_rule == "no_rules":   # The Auditor: House Rules are suspended (the wheel's own still apply)
		return id in wheel_rules
	return id in house_rules or id in wheel_rules


func add_chip(kind: String, bet: String, value: int, flaw: String = ""):
	var c = Chip.new(next_id, kind, bet, value)
	c.flaw = flaw
	next_id += 1
	chips.append(c)
	return c


func find(id: int):
	for c in chips:
		if c.id == id:
			return c
	return null


func remove(id: int) -> void:
	for i in range(chips.size()):
		if chips[i].id == id:
			chips.remove_at(i)
			if _perms != null:
				_perms = _list_perms()   # (a new list: someone may be walking the old one)
			return


func chips_on(key: String) -> Array:
	var out := []
	for c: Chip in chips:
		if c.bet == key:
			out.append(c)
	return out


## Sets: copies of one kind of chip on separate spots level each other up. Two copies give
## each +1 level for the spin, three or more give +2 (SET_MAX). Bet chips never form sets.
const SET_MAX := 2
var sets := true   ## off only in unit tests that measure one chip's own effect in isolation


func set_size(kind: String) -> int:
	if not sets or kind == "bet":
		return 0
	var n := 0
	for c: Chip in chips:
		if c.kind == kind:
			n += 1
	return n


func set_bonus(kind: String) -> int:
	return clampi(set_size(kind) - 1, 0, SET_MAX)


func bet_chips() -> Array:
	return chips.filter(func(c): return c.is_bet())


## The permanent chips. While a spin is being resolved (hold_perms) it's one list kept ready: the
## resolver asks for it hundreds of times on a crowded felt.
func perm_chips() -> Array:
	return _perms if _perms != null else _list_perms()


var _perms = null


## Only the resolver's own working copy may do this, and only while chips leave by remove().
func hold_perms(on: bool) -> void:
	_perms = _list_perms() if on else null


func _list_perms() -> Array:
	var out: Array = []
	for c: Chip in chips:
		if c.kind != "bet":
			out.append(c)
	return out


func bet_stakes() -> int:
	var t := 0
	for c in chips:
		if c.is_bet():
			t += c.value
	return t


func clear_bets() -> void:
	chips = perm_chips()


## Betting chips (not permanent ones) on a spot.
func bet_value_on(key: String) -> int:
	var t := 0
	for c in chips_on(key):
		if c.is_bet():
			t += c.value
	return t


func value_on(key: String) -> int:
	var t := 0
	for c in chips_on(key):
		t += c.value
	return t
