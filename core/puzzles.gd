extends RefCounted
## Puzzle nights: handcrafted one-table problems. You get a fixed rack of chips and no hand
## chips, and the dealer tells you where every ball will land; the payment is set (by
## tools/make_puzzles.gd, a search over layouts) so that only a clever layout clears it.
## Every puzzle carries a known solution, checked by the tests.

const RunState := preload("res://core/run_state.gd")

## id, name, text, wheel, rack [{kind, value}], pockets (in order), target, solution [[rack index, key]]
const PUZZLES := [
	{"id": "two_calls", "name": "Two Calls", "wheel": "european", "pockets": [17, 20, 17], "target": 800,
		"text": "Three Keepers and a Hinge. Seventeen, twenty, seventeen: cover both, and make the Hinge count twice.",
		"rack": [{"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "hinge", "value": 1}],
		"solution": [[0, "S17"], [1, "SP17_20"], [2, "S20"], [3, "SP17_20"]]},
	{"id": "overlap", "name": "Overlap", "wheel": "european", "pockets": [1, 2, 3, 2], "target": 790,
		"text": "A Hinge and a Street Sign over the same numbers multiply together. Where do they cross?",
		"rack": [{"kind": "hinge", "value": 1}, {"kind": "street_sign", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}],
		"solution": [[0, "SP1_2"], [1, "ST1"], [2, "S2"], [3, "S1"]]},
	{"id": "black_cat", "name": "Nine Lives", "wheel": "european", "pockets": [2, 2, 2], "target": 800,
		"text": "Three balls, all on 2. The Black Cat counts your chips on black, but only chips that cover 2 get paid.",
		"rack": [{"kind": "black_cat", "value": 2}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}],
		"solution": [[0, "S2"], [1, "S2"], [2, "SP1_2"], [3, "SP2_5"]]},
	{"id": "corner_office", "name": "Corner Office", "wheel": "european", "pockets": [22, 26, 23, 25], "target": 730,
		"text": "Four different numbers, three Keepers. Let the cluster chips do the covering.",
		"rack": [{"kind": "corner_post", "value": 1}, {"kind": "street_sign", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}],
		"solution": [[0, "CO22"], [1, "ST22"], [2, "S23"], [3, "S25"], [4, "S22"]]},
	{"id": "spotlight", "name": "In the Spotlight", "wheel": "european", "pockets": [7, 7, 29], "target": 1320,
		"text": "Seven twice, then 29. The Spotlight and the Tall Stack both love a crowded square.",
		"rack": [{"kind": "spotlight", "value": 1}, {"kind": "tower", "value": 1}, {"kind": "perm", "value": 2}, {"kind": "perm", "value": 1}],
		"solution": [[0, "S7"], [1, "S7"], [2, "S7"], [3, "S29"]]},
]


static func get_def(id: String) -> Dictionary:
	for p in PUZZLES:
		if p.id == id:
			return p
	return {}


## Play a layout (rack index -> key, in rack order) through the puzzle's balls: the table's Take.
## Chips placed where they can't go are skipped.
static func play(p: Dictionary, layout: Array) -> float:
	var run := RunState.new()
	run.start_puzzle(p)
	var placed := {}
	var order := []
	for pair in layout:
		order.append(pair)
	# Place from the highest rack index down so earlier indices stay valid.
	order.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for pair in order:
		if run.place_chip(int(pair[0]), str(pair[1])):
			placed[int(pair[0])] = true
	for i in range(p.pockets.size()):
		if run.phase != RunState.Phase.TABLE:
			break
		run.spin()
	return float(run.total_take) if run.phase == RunState.Phase.VICTORY else float(run.table.get("take", 0.0))
