extends SceneTree
## Dev tool: what every chip really does, straight from the resolver, to check chip texts against.
##   godot --headless --path . -s tools/chip_audit.gd -- out=/path/report.md
## For each chip it picks a legal spot, adds a few companions (a 2-chip RED bet that wins or
## loses, two number chips nearby) and resolves a set of pockets at level 1, level 2 and with two
## stacked. Each row shows the spin's Take (net of lost bets), gross, cash, extra balls and the
## chip's level afterwards, with and without the chip, so its own effect is the difference.

const Content := preload("res://core/content.gd")
const Board := preload("res://core/board.gd")
const Resolver := preload("res://core/resolver.gd")
const FeltState := preload("res://core/felt_state.gd")
const RunState := preload("res://core/run_state.gd")


func _initialize() -> void:
	var out_path := "user://chip_audit.md"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_path = a.substr(4)
	var run = RunState.new()
	run.start_run(7, "european")
	var lines := ["# Chip audit (resolver ground truth)", "",
		"Companions: 2-chip bet on RED, number chips (perm L1) on 14 and 20. Take = net (lost bets off).", ""]
	for kind in Content.CHIPS:
		var key := _spot(run, kind)
		if key == "":
			lines.append("## %s: no legal spot found" % kind)
			continue
		var own: int = Board.straight_number(key) if Board.is_straight(key) else -99
		var B = run.felt.board
		var pockets := {}
		if own >= 0:
			pockets["on it"] = own
		elif B.has_bet(key):
			pockets["its bet wins"] = B.bet(key).numbers[0]
		if own > 0:
			var nb: Array = B.neighbours(own)
			if not nb.is_empty():
				pockets["felt neighbour"] = nb[0]
			var idx: int = B.order.find(own)
			pockets["wheel +1"] = B.order[(idx + 1) % B.order.size()]
			pockets["wheel +3"] = B.order[(idx + 3) % B.order.size()]
			pockets["opposite"] = B.order[(idx + B.order.size() / 2) % B.order.size()]
		pockets["zero"] = 0
		pockets["red 3"] = 3
		pockets["black 26"] = 26
		pockets["far 34"] = 34
		lines.append("## %s (%s) on %s  -  \"%s\"" % [kind, Content.CHIPS[kind].name, key, Content.CHIPS[kind].desc])
		lines.append("| pocket | without | L1 | L2 | 2 stacked (L2) |")
		lines.append("|---|---|---|---|---|")
		for label in pockets:
			var p: int = pockets[label]
			var row := ["%s (%d)" % [label, p], _cell(kind, key, p, 0, 0)]
			for vc in [[1, 1], [2, 1], [2, 2]]:
				row.append(_cell(kind, key, p, vc[0], vc[1]))
			lines.append("| " + " | ".join(row) + " |")
		lines.append("")
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("wrote ", out_path)
	quit()


func _spot(run, kind: String) -> String:
	var prefs := ["S17", "S26", "S0", "SP17_20", "ST16", "CO17", "SL16", "RED", "BLACK", "COL2", "DOZ2", "EVEN", "ODD"]
	for k in prefs:
		if run.can_place_chip(kind, k):
			return k
	for k in run.felt.board.all_bet_keys():
		if run.can_place_chip(kind, k):
			return k
	return ""


## One spin: "take/gross $cash +balls Lv" (the chip's level after), "-" when the chip is absent.
func _cell(kind: String, key: String, pocket: int, value: int, copies: int) -> String:
	var f = FeltState.new("european")
	f.add_chip("bet", "RED", 2)
	f.add_chip("perm", "S14", 1)
	f.add_chip("perm", "S20", 1)
	f.purse = 12
	f.hoard = 6
	f.bought = 4
	var me = null
	if value > 0:
		me = f.add_chip(kind, key, value)
		me.copies = copies
	var r: Dictionary = Resolver.resolve_spin(f, pocket)
	var s := "%s/%s" % [_n(r.take), _n(r.gross)]
	if r.cash > 0:
		s += " $%d" % r.cash
	if r.respins > 0:
		s += " +%d ball" % r.respins
	if me != null:
		var after = r.felt_after.find(me.id)
		if after == null:
			s += " (gone)"
		elif after.value != value:
			s += " Lv%d" % after.value
		elif after.bet != key:
			s += " ->%s" % after.bet
	return s


func _n(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, round(x)) else "%.2f" % x
