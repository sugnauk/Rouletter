extends RefCounted
## Uncle Wei and Auntie Mei as coaches: pure logic (no UI) for steering a run towards the late game.
##   area_*      which part of the felt a build lives on (its numbers, its boxes)
##   cage_advice the one or two buys in the Cage that most help your build, and why; plus warnings
##   debrief     after each table: what scored, what didn't, and the one thing to fix
##   checklist   the build's progress, row by row (the BUILD tab in the run info)
## Everything reads the run's aim (core/builds.gd); with no aim it falls back to general advice.

const Board := preload("res://core/board.gd")
const Builds := preload("res://core/builds.gd")
const Content := preload("res://core/content.gd")

const FOCUS_GOOD := 0.6          ## the share of felt chips that should sit on the build's area
const INTEREST_STEP := 5         ## +$1 interest per this much cash held at a clear
const BOXES := ["RED", "BLACK", "ODD", "EVEN", "LOW", "HIGH", "DOZ1", "DOZ2", "DOZ3", "COL1", "COL2", "COL3"]


# --- The build's area ----------------------------------------------------------------------------

## The numbers a build plays on this board.
static func area_nums(aim: String, board) -> Array:
	var nums: Array = range(1, board.numbers + 1)
	match Builds.BUILDS.get(aim, {}).get("nums", ""):
		"col2":
			return nums.filter(func(n): return Board.grid_row(n) == 1)
		"doz2":
			return nums.filter(func(n): return board.dozen_of(n) == 1)
		"red":
			return nums.filter(func(n): return board.is_red(n))
		"black":
			return nums.filter(func(n): return board.is_black(n))
		"odd":
			return nums.filter(func(n): return n % 2 == 1)
		"few":
			return [17, 20, 14, 11].filter(func(n): return n <= board.numbers)
		"cluster":
			return [17, 14, 20, 16, 18, 13, 15, 19, 21].filter(func(n): return n <= board.numbers)
		"zero":
			var out: Array = board.zeros.duplicate()
			var i: int = board.order.find(0) if 0 in board.order else 0
			for d in [-2, -1, 1, 2]:
				out.append(board.order[posmod(i + d, board.order.size())])
			return out
		"sector":
			var j: int = (board.order.find(0) if 0 in board.order else 0) + board.order.size() / 2
			var sl := []
			for d in range(-3, 4):
				sl.append(board.order[posmod(j + d, board.order.size())])
			return sl
	return []


## The build's own boxes (the ones its betting chips belong on), e.g. COL2 for a Column Tower.
static func area_boxes(aim: String, board) -> Array:
	var spec = Builds.BUILDS.get(aim, {}).get("bets", [])
	if spec is Array:
		return spec.filter(func(k): return board.has_bet(k))
	return [best_box(aim, board)] if aim != "" else []


## The column or dozen sharing the most of the build's numbers (where its Box Office goes).
static func best_box(aim: String, board) -> String:
	var nums: Array = area_nums(aim, board)
	var best := "COL2"
	var most := -1
	for k in ["COL1", "COL2", "COL3", "DOZ1", "DOZ2", "DOZ3"]:
		if not board.has_bet(k):
			continue
		var n: int = board.bet(k).numbers.filter(func(x): return x in nums).size()
		if n > most:
			most = n
			best = k
	return best


## Is a felt spot on the build's area? Its numbers, its boxes, and any inside bet (split, corner...)
## whose numbers are all the build's.
static func in_area(aim: String, board, key: String) -> bool:
	if aim == "" or not board.has_bet(key):
		return false
	if key in area_boxes(aim, board):
		return true
	var nums: Array = area_nums(aim, board)
	if Board.is_straight(key):
		return Board.straight_number(key) in nums
	if key in BOXES:   # another box counts if it's mostly the build's numbers
		var bn: Array = board.bet(key).numbers
		return bn.filter(func(x): return x in nums).size() * 3 >= bn.size() * 2
	var ln: Array = board.bet(key).numbers
	return not ln.is_empty() and ln.all(func(x): return x in nums)


## Every felt spot on the build's area (the tutorial lights these).
static func area_keys(aim: String, board) -> Array:
	return board.all_bet_keys().filter(func(k): return in_area(aim, board, k))


## [felt chips on the area, felt chips in all] (betting chips don't count).
static func focus(run) -> Array:
	var perm: Array = run.felt.perm_chips()
	var on := 0
	for c in perm:
		if in_area(run.aim, run.felt.board, c.bet):
			on += 1
	return [on, perm.size()]


# --- Names and kinds ------------------------------------------------------------------------------

static func name_of(id: String) -> String:
	for d in [Content.CHIPS, Content.UPGRADES, Content.HOUSE_RULES, Content.BALLS, Content.VOUCHERS, Content.FAVOURS]:
		if d.has(id):
			return str(d[id].get("name", id))
	return id.capitalize()


static func is_multiplier(id: String) -> bool:
	return "multiplier" in Content.tags_of(id)


# --- The Cage coach -------------------------------------------------------------------------------

## Score each unsold stock item for the run's build: [index, score, reason]. Higher is better.
##   a chip that stacks onto one you own (it levels up) > a multiplier or upgrade for the build >
##   a core piece of the build > anything else it can afford.
static func rank_stock(run) -> Array:
	var out := []
	var stock: Array = run.shop.get("stock", [])
	var bname: String = Builds.name_of(run.aim)
	for i in range(stock.size()):
		var it: Dictionary = stock[i]
		if it.get("sold", false) or not it.type in ["chip", "upgrade", "rule"]:
			continue
		var id: String = it.id
		var wanted: bool = run.aim != "" and Builds.wants(run.aim, id)
		var score := 0.0
		var why := ""
		if it.type == "chip" and run.owns_kind(id, it.get("flaw", "")):
			var have: int = run.felt.set_size(id)
			if have <= run.felt.SET_MAX:
				score = 90.0
				why = "Another %s makes a SET of %d: it goes on a second spot and every copy plays a level higher." % [name_of(id), have + 1]
			else:
				score = 65.0
				why = "Another %s pays from a second spot, but your set is already full (+%d levels)." % [name_of(id), run.felt.SET_MAX]
		elif it.type == "upgrade" and Content.UPGRADES.get(id, {}).get("target", "") == "chip":
			if run.felt.perm_chips().is_empty():
				continue
			score = 85.0
			why = "Chip Polish puts a level on your best chip: more pay from the same spot."
		elif it.type == "upgrade" and wanted:
			score = 80.0
			why = "%s turns up your %s's boxes. Upgrades never leave the felt." % [name_of(id), bname]
		elif is_multiplier(id) and (wanted or run.aim == ""):
			score = 75.0
			why = "%s multiplies the whole spin. Late game, multipliers are everything." % name_of(id)
		elif it.type == "rule" and wanted:
			score = 70.0
			why = "%s is a House Rule your %s feeds, every spin, all run." % [name_of(id), bname]
		elif wanted:
			score = 60.0
			why = "%s is a core %s piece. Put it on your area." % [name_of(id), bname]
		else:
			continue
		if int(it.get("price", 0)) > run.cash:
			score -= 30.0
			why += " Save up for it."
		out.append([i, score, why])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out


## The best stock item for the build (-1 when nothing fits), for the BEST tag.
static func best_index(run) -> int:
	var r: Array = rank_stock(run)
	return r[0][0] if not r.is_empty() and r[0][1] >= 50.0 else -1


## Up to two coach lines for this Cage visit: the best buy and why, then one warning if any.
static func cage_advice(run) -> Array:
	var lines := []
	var r: Array = rank_stock(run)
	var bname: String = Builds.name_of(run.aim)
	if run.aim == "":
		lines.append({"who": "Auntie Mei", "text": "Pick a build to aim for (run info, BUILD) and I'll tag what fits it.", "target": "counter"})
	elif not r.is_empty() and r[0][1] >= 50.0:
		lines.append({"who": "Uncle Wei" if run.aim in ["all_black", "straights", "columns"] else "Auntie Mei", "text": str(r[0][2]), "target": "counter"})
	else:
		lines.append({"who": "Auntie Mei", "text": "Nothing here for your %s. Reroll, or save it: interest is +$1 per $%d, up to $%d." % [bname, INTEREST_STEP, Content.COMPS_MAX], "target": "counter"})
	var w: String = warning(run)
	if w != "":
		lines.append({"who": "Uncle Wei", "text": w, "target": "rack"})
	return lines


## One thing to watch: chips spread thin, chips left on the rack, or cash just under an interest step.
static func warning(run) -> String:
	if not run.inventory.is_empty():
		return "You've chips on the rack. They only score once they're on the felt."
	var f: Array = focus(run)
	if run.aim != "" and f[1] >= 3 and float(f[0]) / f[1] < FOCUS_GOOD:
		return "You're spread thin: only %d of %d felt chips are on your %s. Keep them together." % [f[0], f[1], Builds.name_of(run.aim)]
	var held: int = run.cash
	if held >= INTEREST_STEP and held < INTEREST_STEP * 5 and held % INTEREST_STEP >= INTEREST_STEP - 1:
		return "You're $%d off another dollar of interest. Worth keeping in mind." % (INTEREST_STEP - held % INTEREST_STEP)
	return ""


# --- The debrief after each table -----------------------------------------------------------------

## 2-3 lines on the table just cleared: what scored most, what scored nothing, and one fix.
## `info` is the table_cleared dict (scored, aim_bets, mult_peak, take).
static func debrief(run, info: Dictionary) -> Array:
	var lines := []
	var scored: Dictionary = info.get("scored", {})
	var take: float = maxf(1.0, float(info.get("take", 0.0)))
	var top := ""
	var top_amt := 0.0
	for k in scored:
		if float(scored[k]) > top_amt:
			top_amt = float(scored[k])
			top = k
	if top != "":
		var who: String = "your betting chips" if top == "bet" else "your " + name_of(top)
		lines.append({"who": "Auntie Mei", "text": "Your best earner was %s: %s Take, before multipliers." % [who, preload("res://core/num.gd").num(top_amt)], "target": "hud"})
	# Dead weight: a felt chip that never paid at this table.
	for c in run.felt.perm_chips():
		if not scored.has(c.kind) and c.kind != "perm":
			lines.append({"who": "Uncle Wei", "text": "Your %s never paid here. Is it on the right spot for your build?" % name_of(c.kind), "target": "felt:" + c.bet})
			break
	var fix: String = fix_line(run, info)
	if fix != "":
		lines.append({"who": "Auntie Mei", "text": fix, "target": ""})
	return lines.slice(0, 3)


## The single most useful thing to change, from the table's numbers.
static func fix_line(run, info: Dictionary) -> String:
	var ab: Array = info.get("aim_bets", [0, 0])
	if run.aim != "" and ab[1] >= 4 and float(ab[0]) / ab[1] < 0.5:
		return "Half your bets missed your %s. Bet on top of your felt chips so they hit together." % Builds.name_of(run.aim)
	if not run.inventory.is_empty():
		return "Get those rack chips onto the felt. A chip on the rack earns nothing."
	if float(info.get("mult_peak", 1.0)) <= 1.0 and run.night >= 1:
		return "No multipliers yet. Wins add, multipliers multiply the lot: that's how runs reach millions."
	if not run.felt.perm_chips().any(func(c): return c.value >= 3):
		return "Polish your best chip, or grow one. A level 3 chip pays three times a level 1."
	return "Good table. Keep feeding the build: more chips on the same area, then multipliers."


# --- The build checklist --------------------------------------------------------------------------

## The build's progress: rows of {done, label, note}. Empty with no aim.
static func checklist(run) -> Array:
	if run.aim == "":
		return []
	var rows := []
	var B: Dictionary = Builds.BUILDS[run.aim]
	var want: Array = B.want
	var owned := {}
	for c in run.felt.perm_chips():
		owned[c.kind] = true
	for r in run.felt.house_rules:
		owned[r] = true
	for u in run.felt.square_upgrades.values() + run.felt.bet_upgrades.values():
		owned[u] = true
	# Core pieces: the build's first five wants (skipping the plain Permanent).
	var core: Array = want.filter(func(id): return id != "perm").slice(0, 5)
	var have: Array = core.filter(func(id): return owned.has(id))
	rows.append({"done": have.size() >= 2, "label": "Core pieces  %d/%d" % [have.size(), core.size()],
		"note": "Own: " + ", ".join(have.map(func(id): return name_of(id))) if not have.is_empty() else "Look for: " + ", ".join(core.slice(0, 3).map(func(id): return name_of(id)))})
	var f: Array = focus(run)
	var share: float = float(f[0]) / maxf(1.0, float(f[1]))
	rows.append({"done": f[1] >= 2 and share >= FOCUS_GOOD, "label": "Focus  %d/%d chips on your area" % [f[0], f[1]],
		"note": "Keep %d%%+ of your felt chips on %s." % [int(FOCUS_GOOD * 100), ", ".join(area_boxes(run.aim, run.felt.board)) if not area_boxes(run.aim, run.felt.board).is_empty() else "your numbers"]})
	var top_lv := 0
	for c in run.felt.perm_chips():
		top_lv = maxi(top_lv, c.value)
	rows.append({"done": top_lv >= 3, "label": "A chip at level 3+  (best: L%d)" % top_lv, "note": "Chip Polish, or chips that grow, raise levels."})
	var mult: bool = owned.keys().any(func(id): return is_multiplier(id)) or not run.felt.square_upgrades.is_empty() or not run.felt.bet_upgrades.is_empty()
	rows.append({"done": mult, "label": "A multiplier or felt upgrade", "note": "Wins add; multipliers multiply the lot."})
	var rule: bool = run.felt.house_rules.any(func(id): return id in want)
	rows.append({"done": rule, "label": "A House Rule for the build", "note": "The Pit Boss sells them from night 2."})
	rows.append({"done": run.cash >= INTEREST_STEP, "label": "Interest cushion  $%d" % run.cash, "note": "Hold $%d+ at a clear: +$1 each, up to $5." % INTEREST_STEP})
	return rows


## "3/6": checklist rows done, for the Cage bar's BUILD chip.
static func progress(run) -> String:
	var rows: Array = checklist(run)
	return "%d/%d" % [rows.filter(func(r): return r.done).size(), rows.size()] if not rows.is_empty() else ""
