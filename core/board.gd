extends RefCounted
## Felt geometry for one wheel: pockets, the 3xN grid, every bet and adjacency.
## Payouts use one fair-minus-zeros formula: payout = numbers / numbers_covered - 1
## (36 numbers -> 35/17/11/8/5/2/1; 12 numbers -> 11/5/3/2/1/1).
## Grid: number n sits at grid column (n-1)/3 (a "street") and grid row (n-1)%3,
## row 0 being the 1,4,7.. row (drawn at the bottom).

const Wheels := preload("res://core/wheels.gd")

## Inside bets that sit on the lines of the felt (clickable between the number squares).
const LINE_TYPES := ["split", "street", "corner", "line"]
const OUTSIDE_TYPES := ["column", "dozen", "red", "black", "blue", "gold", "odd", "even", "low", "high", "sector"]
## Colour boxes a wheel can have (bet key = the name upper-cased).
const COLOURS := ["red", "black", "blue", "gold"]

var wheel_id: String
var def: Dictionary
var numbers: int        ## count of non-zero numbers (36 or 12)
var cols: int           ## grid columns (12 or 4)
var zeros: Array        ## zero pocket ids: [0], [0,-1], [0,-1,-2]
var pockets: Array      ## every pocket id on the wheel
var order: Array        ## wheel order (for drawing and sector effects)
var red: Array
var colour: Dictionary = {}   ## number -> "red" / "black" / "blue" / "gold" (zeros are green)
var palette: Array = ["red", "black"]
var dozens: int = 3     ## the dozen boxes along the bottom (the Mini has 4: one under each grid column)
var bets: Dictionary = {}


func _init(id: String = "european") -> void:
	wheel_id = id
	def = Wheels.get_def(id)
	numbers = def.numbers
	cols = numbers / 3
	zeros = def.zeros.duplicate()
	order = def.order.duplicate()
	red = def.red.duplicate()
	dozens = int(def.get("dozens", 3))
	_build_colours()
	pockets = zeros.duplicate()
	for n in range(1, numbers + 1):
		pockets.append(n)
	_build_bets()


## Colour each number. Classic wheels use their red list (red / black alternating round the
## wheel). Novel wheels lay their palette along the wheel order in a pattern: "thirds",
## "quarters", "eighths" (contiguous arcs, the palette repeating), "cycle" (one colour after
## another), "pairs" (two of each in turn).
func _build_colours() -> void:
	var pattern: String = def.get("pattern", "classic")
	palette = def.get("palette", ["red", "black"]).duplicate()
	colour = {}
	if pattern == "classic":
		for n in range(1, numbers + 1):
			colour[n] = "red" if n in red else "black"
		return
	var ring: Array = order.filter(func(p): return p > 0)
	var N: int = ring.size()
	var C: int = palette.size()
	var arcs: int = {"thirds": 3, "quarters": 4, "eighths": 8}.get(pattern, 0)
	if arcs > 0:
		# Contiguous arcs, the palette repeating; sized so every colour gets an equal share.
		var reps: int = maxi(1, arcs / C)
		var i := 0
		for a in range(arcs):
			var share: int = N / C
			var size: int = share / reps + (1 if a / C < share % reps else 0)
			for _j in range(size):
				if i < N:
					colour[ring[i]] = palette[a % C]
					i += 1
		while i < N:
			colour[ring[i]] = palette[(arcs - 1) % C]
			i += 1
	else:
		for i in range(N):
			var k: int = i if pattern == "cycle" else i / 2
			colour[ring[i]] = palette[k % C]
	red = []
	for n in colour:
		if colour[n] == "red":
			red.append(n)
	red.sort()


func _build_bets() -> void:
	for p in pockets:
		_add(straight_key(p), "straight", [p])
	for n in range(1, numbers + 1):
		if n + 3 <= numbers:
			_add("SP%d_%d" % [n, n + 3], "split", [n, n + 3])
		if grid_row(n) < 2:
			_add("SP%d_%d" % [n, n + 1], "split", [n, n + 1])
	for z in zeros:
		for n in [1, 2, 3]:
			_add("SP%d_%d" % [z, n], "split", [z, n])
	for c in range(cols):
		var b := c * 3 + 1
		_add("ST%d" % b, "street", [b, b + 1, b + 2])
		if c < cols - 1:
			_add("LN%d" % b, "line", [b, b + 1, b + 2, b + 3, b + 4, b + 5])
			for r in range(2):
				_add("CO%d" % (b + r), "corner", [b + r, b + r + 1, b + r + 3, b + r + 4])
	for r in range(3):
		var nums := []
		for c in range(cols):
			nums.append(c * 3 + 1 + r)
		_add("COL%d" % (r + 1), "column", nums)
	var third := numbers / dozens
	for d in range(dozens):
		var nums := []
		for n in range(d * third + 1, (d + 1) * third + 1):
			nums.append(n)
		_add("DOZ%d" % (d + 1), "dozen", nums)
	var groups := {"ODD": [], "EVEN": [], "LOW": [], "HIGH": []}
	for c in palette:
		groups[c.to_upper()] = []
	for n in range(1, numbers + 1):
		groups[colour[n].to_upper()].append(n)
		groups["ODD" if n % 2 == 1 else "EVEN"].append(n)
		groups["LOW" if n <= numbers / 2 else "HIGH"].append(n)
	for k in groups:
		_add(k, k.to_lower(), groups[k])


func _add(key: String, type: String, nums: Array) -> void:
	bets[key] = {"key": key, "type": type, "numbers": nums, "payout": float(numbers) / nums.size() - 1.0}


func bet(key: String) -> Dictionary:
	return bets[key]


func has_bet(key: String) -> bool:
	return bets.has(key)


func all_bet_keys() -> Array:
	return bets.keys()


func is_line_bet(key: String) -> bool:
	return bets[key].type in LINE_TYPES


func is_outside(key: String) -> bool:
	return bets[key].type in OUTSIDE_TYPES


func is_even_money(key: String) -> bool:
	return bets[key].type in ["red", "black", "blue", "gold", "odd", "even", "low", "high"]


func is_red(n: int) -> bool:
	return colour.get(n, "") == "red"


func is_black(n: int) -> bool:
	return colour.get(n, "") == "black"


## "red", "black", "blue", "gold", or "green" for a zero.
func colour_of(p: int) -> String:
	return "green" if p <= 0 else colour.get(p, "black")


## This wheel's colour boxes ("RED", "BLACK", and "BLUE" / "GOLD" where it has them).
func colour_keys() -> Array:
	return palette.map(func(c): return c.to_upper())


func is_zero(p: int) -> bool:
	return p <= 0


func label(p: int) -> String:
	return Wheels.label(p)


func colour_name(p: int) -> String:
	return colour_of(p)


static func straight_key(p: int) -> String:
	return "S%d" % p


static func is_straight(key: String) -> bool:
	return key.length() > 1 and key.unicode_at(0) == 83 and key.unicode_at(1) != 80 and key.unicode_at(1) != 84   # S, not SP or ST


static func straight_number(key: String) -> int:
	return int(key.substr(1))


static func grid_col(n: int) -> int:
	return (n - 1) / 3


static func grid_row(n: int) -> int:
	return (n - 1) % 3


func dozen_of(n: int) -> int:
	return -1 if n <= 0 else (n - 1) / (numbers / dozens)


## Orthogonal grid neighbours. Every zero borders the first street (1, 2, 3).
## (Worked out once per number: the resolver asks thousands of times a layout. Don't change it.)
var _near := {}
var _at := {}       ## pocket -> its place in the wheel order
var _areas := {}    ## see area()


func neighbours(n: int) -> Array:
	var nb = _near.get(n)
	if nb == null:
		nb = _neighbours(n)
		_near[n] = nb
	return nb


func _neighbours(n: int) -> Array:
	if n <= 0:
		return [1, 2, 3]
	var out := []
	if n - 3 >= 1:
		out.append(n - 3)
	if n + 3 <= numbers:
		out.append(n + 3)
	if grid_row(n) > 0:
		out.append(n - 1)
	if grid_row(n) < 2:
		out.append(n + 1)
	if grid_col(n) == 0:
		out.append_array(zeros)
	return out


## Distance between two pockets around the wheel.
func wheel_distance(a: int, b: int) -> int:
	if _at.is_empty():
		for i in range(order.size()):
			_at[order[i]] = i
	var d := absi(int(_at.get(a, -1)) - int(_at.get(b, -1)))
	return mini(d, order.size() - d)


## The numbers in a named area, worked out once: "red", "black", ... (a colour), or "row<n>" (the
## grid row of number n). Read only.
func area(id: String) -> Array:
	var out = _areas.get(id)
	if out == null:
		out = []
		var row: int = grid_row(int(id.substr(3))) if id.begins_with("row") else -1
		for n in range(1, numbers + 1):
			if (row >= 0 and grid_row(n) == row) or (row < 0 and colour_of(n) == id):
				out.append(n)
		_areas[id] = out
	return out
