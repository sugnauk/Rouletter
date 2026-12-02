extends RefCounted
## Uncle Wei's highlight reel: five late-game felts, one per build archetype (core/builds.gd), each with
## the pocket that makes it pay out huge. Real felts scored by the real Resolver, so what the reel
## shows is what that build can actually do.

const FeltState := preload("res://core/felt_state.gd")
const Resolver := preload("res://core/resolver.gd")

## chips: [kind, key, level]; rules: [id, level]; upgrades: [id, key, level] (S<n> = a number);
## bets: [key, chips]; scale: the flat-bonus scale of a late night; streak: scoring spins in a row.
const REELS := [
	{"id": "all_red", "pocket": 19, "scale": 30.0, "streak": 4, "red_streak": 4,
		"line": "ALL REDS: chips on every red number. When red comes up, they all pay at once.",
		"chips": [["perm", "S19", 9], ["perm", "S21", 7], ["perm", "S23", 7], ["perm", "S25", 7], ["perm", "S27", 7], ["perm", "S30", 7],
			["perm", "S32", 7], ["perm", "S34", 7], ["perm", "S36", 7], ["perm", "S1", 7], ["perm", "S3", 7], ["perm", "S5", 7],
			["red_herring", "S9", 6], ["true_colours", "S12", 6], ["kingmaker", "S19", 6]],
		"rules": [["red_streak", 3], ["crowd_pleaser", 3], ["satin_gloves", 2], ["colour_coded", 3]],
		"upgrades": [["lucky_colour", "RED", 2]], "bets": [["RED", 20], ["S19", 4]]},
	{"id": "all_black", "pocket": 17, "scale": 30.0, "streak": 4,
		"line": "ALL BLACKS: the same on black, with chips that pay more for every black you hold.",
		"chips": [["perm", "S17", 9], ["perm", "S2", 7], ["perm", "S4", 7], ["perm", "S6", 7], ["perm", "S8", 7], ["perm", "S10", 7],
			["perm", "S11", 7], ["perm", "S13", 7], ["perm", "S15", 7], ["perm", "S20", 7], ["perm", "S22", 7], ["perm", "S24", 7],
			["black_cat", "S26", 6], ["true_colours", "S28", 6], ["ace", "S17", 5]],
		"rules": [["black_tie", 3], ["crowd_pleaser", 3], ["satin_gloves", 2], ["colour_coded", 3]],
		"upgrades": [["lucky_colour", "BLACK", 2]], "bets": [["BLACK", 20], ["S17", 4]]},
	{"id": "columns", "pocket": 20, "scale": 30.0, "streak": 4,
		"line": "COLUMN TOWER: chips piled on one column of 12. When it hits, the lot pays.",
		"chips": [["perm", "S2", 7], ["perm", "S5", 7], ["perm", "S8", 7], ["perm", "S11", 7], ["perm", "S14", 7], ["perm", "S17", 7],
			["perm", "S20", 9], ["perm", "S23", 7], ["perm", "S26", 7], ["perm", "S29", 7], ["perm", "S32", 7], ["perm", "S35", 7],
			["pillar", "COL2", 6], ["crown", "COL2", 6], ["odds_maker", "COL2", 5], ["kingmaker", "S20", 8]],
		"rules": [["high_society", 3], ["outside_connection", 3], ["high_rise", 2], ["momentum", 3]],
		"upgrades": [["hot", "COL2", 2]], "bets": [["COL2", 20]]},
	{"id": "dozens", "pocket": 17, "scale": 30.0, "streak": 4,
		"line": "DOZEN BLOCK: own twelve numbers in a row, and upgrade the dozen to pay triple.",
		"chips": [["perm", "S13", 7], ["perm", "S14", 7], ["perm", "S15", 7], ["perm", "S16", 7], ["perm", "S17", 9], ["perm", "S18", 7],
			["perm", "S19", 7], ["perm", "S20", 7], ["perm", "S21", 7], ["perm", "S22", 7], ["perm", "S23", 7], ["perm", "S24", 7],
			["box_office", "DOZ2", 6], ["dozen_watch", "DOZ2", 6], ["odds_maker", "DOZ2", 5], ["block_party", "S16", 6], ["kingmaker", "S17", 8]],
		"rules": [["high_society", 3], ["outside_connection", 3], ["high_rise", 2], ["momentum", 3]],
		"upgrades": [["hot", "DOZ2", 2], ["gold_trim", "DOZ2", 2]], "bets": [["DOZ2", 20]]},
	{"id": "straights", "pocket": 7, "scale": 30.0, "streak": 4, "struck": [7, 18, 29],
		"line": "NUMBER STACK: a few numbers stacked high. They hit rarely, but pay enormously.",
		"chips": [["perm", "S7", 10], ["perm", "S7", 10], ["perm", "S7", 10], ["tower", "S7", 6], ["kingmaker", "S7", 6], ["ace", "S7", 5],
			["lightning_rod", "S7", 5], ["perm", "S28", 8], ["perm", "S29", 8], ["perm", "S12", 8]],
		"rules": [["high_rise", 3], ["momentum", 3], ["sevens", 3]],
		"upgrades": [["double_felt", "S7", 2], ["gilded", "S7", 2]], "bets": [["S7", 10]]},
]


## The three felts the guided run lets a new player spin (one each), in order: a colour build and
## a column build, each mixing many kinds of special chip, then an area build (a block of numbers)
## stacked with legendary and mythic chips for a LEGENDARY hit. Each is thrown with a special
## ball ("ball"; "ball_x" is roughly what it multiplies, for the demo table's target).
const DEMO := ["demo_colours", "demo_column", "demo_area"]
const DEMO_REELS := [
	{"id": "demo_colours", "ball": "gold", "ball_x": 1.5, "pocket": 19, "scale": 30.0, "streak": 4, "red_streak": 4,
	"chips": [["perm", "S19", 7], ["kingmaker", "S19", 5], ["spotlight", "S19", 4], ["keystone", "S19", 4],
		["red_herring", "S1", 5], ["heart_of_gold", "S21", 5], ["golden_goose", "S23", 4], ["true_colours", "S12", 5],
		["crescendo", "S25", 4], ["perm", "S3", 5], ["perm", "S5", 5], ["perm", "S7", 5], ["perm", "S9", 5],
		["even_stevens", "RED", 6], ["streak_rider", "RED", 6], ["odds_maker", "RED", 5], ["amplifier", "RED", 3]],
	"rules": [["red_streak", 3], ["crowd_pleaser", 3], ["satin_gloves", 2], ["colour_coded", 3]],
	"upgrades": [["lucky_colour", "RED", 2], ["gilded", "S19", 2]], "bets": [["RED", 20], ["S19", 4]]},
	{"id": "demo_column", "ball": "comet", "ball_x": 3.2, "pocket": 20, "scale": 30.0, "streak": 4,
	"chips": [["perm", "S20", 7], ["kingmaker", "S20", 6], ["landlord", "S20", 4], ["pillar", "S5", 6], ["tall_stack", "S8", 5],
		["collector", "S11", 5], ["echo", "S14", 4], ["block_captain", "S17", 4], ["perm", "S23", 6], ["perm", "S26", 6],
		["perm", "S29", 6], ["whale", "S32", 4], ["crown", "COL2", 6], ["box_office", "COL2", 6], ["odds_maker", "COL2", 5], ["amplifier", "COL2", 3]],
	"rules": [["high_society", 3], ["outside_connection", 3], ["high_rise", 2], ["momentum", 3]],
	"upgrades": [["hot", "COL2", 2]], "bets": [["COL2", 20]]},
	{"id": "demo_area", "ball": "glass", "ball_x": 3.0, "pocket": 17, "scale": 30.0, "streak": 8, "struck": [17, 4, 29],
	"chips": [["perm", "S17", 12], ["lightning_rod", "S17", 30], ["ace", "S17", 30], ["kingmaker", "S17", 30], ["tower", "S17", 16],
		["conductor", "S16", 16], ["hall_of_mirrors", "S14", 16], ["packed_house", "S18", 16], ["block_party", "S13", 16],
		["fractal", "S15", 10], ["perm", "S14", 10], ["perm", "S16", 10], ["perm", "S18", 10], ["crescendo", "S13", 10], ["gallery", "S15", 10],
		["corner_post", "CO13", 12], ["street_sign", "ST16", 12], ["hinge", "SP17_18", 12], ["six_shooter", "LN13", 12]],
	"rules": [["high_rise", 3], ["momentum", 3], ["split_decision", 3]],
	"upgrades": [["double_felt", "S17", 3], ["gilded", "S17", 3]], "bets": [["S17", 10], ["CO13", 10], ["ST16", 10], ["LN13", 10]]},
]


static func reel(id: String) -> Dictionary:
	for r in REELS + DEMO_REELS:
		if r.id == id:
			return r
	return {}


## The reel's felt, built from scratch on the European wheel.
static func build(r: Dictionary):
	var f = FeltState.new(r.get("wheel", "european"))
	for c in r.chips:
		f.add_chip(c[0], c[1], c[2])
	for b in r.get("bets", []):
		f.add_chip("bet", b[0], b[1])
	for ru in r.get("rules", []):
		f.house_rules.append(ru[0])
		if ru[1] > 1:
			f.rule_levels[ru[0]] = ru[1]
	for u in r.get("upgrades", []):
		var key: String = u[1]
		if key.begins_with("S") and key.substr(1).is_valid_int():
			f.square_upgrades[int(key.substr(1))] = u[0]
			if u[2] > 1:
				f.upgrade_levels["s" + key.substr(1)] = u[2]
		else:
			f.bet_upgrades[key] = u[0]
			if u[2] > 1:
				f.upgrade_levels["b" + key] = u[2]
	f.flat_scale = r.get("scale", 1.0)
	f.hit_streak = r.get("streak", 0)
	f.red_streak = r.get("red_streak", 0)
	f.struck = r.get("struck", []).duplicate()
	f.spin_no = 3
	return f


## The reel's big spin, scored for real.
static func score(r: Dictionary) -> Dictionary:
	return Resolver.resolve_spin(build(r), int(r.pocket))
