extends SceneTree
## Find the best layout for each draft puzzle by search, and print it with a fair payment.
##   godot --headless --path . --script res://tools/make_puzzles.gd
## Paste the printed entries into core/puzzles.gd PUZZLES.

const Puzzles := preload("res://core/puzzles.gd")
const RunState := preload("res://core/run_state.gd")
const Board := preload("res://core/board.gd")

const DRAFTS := [
	{"id": "two_calls", "name": "Two Calls", "wheel": "european", "pockets": [17, 20, 17],
		"rack": [{"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "hinge", "value": 1}]},
	{"id": "overlap", "name": "Overlap", "wheel": "european", "pockets": [1, 2, 3, 2],
		"rack": [{"kind": "hinge", "value": 1}, {"kind": "street_sign", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}]},
	{"id": "black_cat", "name": "Nine Lives", "wheel": "european", "pockets": [2, 2, 2],
		"rack": [{"kind": "black_cat", "value": 2}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}]},
	{"id": "corner_office", "name": "Corner Office", "wheel": "european", "pockets": [22, 26, 23, 25],
		"rack": [{"kind": "corner_post", "value": 1}, {"kind": "street_sign", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}, {"kind": "perm", "value": 1}]},
	{"id": "spotlight", "name": "In the Spotlight", "wheel": "european", "pockets": [7, 7, 29],
		"rack": [{"kind": "spotlight", "value": 1}, {"kind": "tower", "value": 1}, {"kind": "perm", "value": 2}, {"kind": "perm", "value": 1}]},
]


func _initialize() -> void:
	for d in DRAFTS:
		var p: Dictionary = d.duplicate(true)
		p.target = 1.0e18
		var keys: Array = Board.new(p.wheel).all_bet_keys()
		var rng := RandomNumberGenerator.new()
		rng.seed = 12345
		var n: int = p.rack.size()
		var board := Board.new(p.wheel)
		var near := {}
		for pk in p.pockets:
			near[pk] = keys.filter(func(k): return board.bet(k).numbers.has(pk))
		var best_layout := []
		var best := -1.0
		for restart in range(12):
			var lay := []
			for i in range(n):
				lay.append([i, keys[rng.randi() % keys.size()]])
			var cur: float = Puzzles.play(p, lay)
			for step in range(500):
				var trial: Array = lay.duplicate(true)
				var i: int = rng.randi() % n
				if rng.randf() < 0.5:   # a nearby move: a key that covers one of the balls
					var pk: int = p.pockets[rng.randi() % p.pockets.size()]
					var cand: Array = near[pk]
					trial[i][1] = cand[rng.randi() % cand.size()] if not cand.is_empty() else keys[rng.randi() % keys.size()]
				else:
					trial[i][1] = keys[rng.randi() % keys.size()]
				var v: float = Puzzles.play(p, trial)
				if v >= cur:
					cur = v
					lay = trial
			if cur > best:
				best = cur
				best_layout = lay
		# The lazy layout: every chip straight on the balls' numbers, in turn.
		var lazy := []
		for i in range(n):
			lazy.append([i, "S%d" % p.pockets[i % p.pockets.size()]])
		var lazy_v: float = Puzzles.play(p, lazy)
		print("%s  best %s  lazy %s  layout %s" % [p.id, best, lazy_v, best_layout])
	quit()
