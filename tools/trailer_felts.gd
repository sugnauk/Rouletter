extends RefCounted
## The felts the trailer films (`-- reel part=<id>` in tools/ui_smoke.gd, recorded by
## tools/trailer.sh): one built around each item it shows off, each paying more than the last.
## Same format as core/showcase.gd, and scored by the real Resolver like any other spin.
##   item, at: the item the clip dwells on, and the square it sits on ("" for a ball)
##   share: the spin's total against the table's payment (which title it climbs to)

const ORDER := ["opener", "ace", "glass", "rod", "mirrors", "finale"]
const FELTS := {
	"opener": {"night": 3, "ball": "gold", "ball_x": 1.5, "share": 5.4, "pocket": 19, "scale": 30.0, "streak": 4, "red_streak": 4,
		"chips": [["perm", "S19", 7], ["kingmaker", "S19", 5], ["perm", "S21", 6], ["perm", "S23", 6], ["perm", "S1", 6], ["perm", "S3", 6],
			["perm", "S5", 6], ["perm", "S7", 6], ["perm", "S9", 6], ["perm", "S12", 6], ["true_colours", "S14", 5], ["crescendo", "S25", 4],
			["even_stevens", "RED", 6]],
		"rules": [["red_streak", 3], ["crowd_pleaser", 3], ["satin_gloves", 2]],
		"upgrades": [["lucky_colour", "RED", 2], ["gilded", "S19", 2]], "bets": [["RED", 8], ["S19", 4]]},
	"ace": {"night": 1, "item": "ace", "at": "S17", "share": 1.1, "pocket": 17, "scale": 1.0, "streak": 1,
		"chips": [["ace", "S17", 1], ["perm", "S17", 5], ["perm", "BLACK", 2], ["keystone", "S20", 2], ["magnet", "S14", 2]],
		"rules": [["black_tie", 1]], "upgrades": [["gilded", "S17", 1]], "bets": [["S17", 2], ["BLACK", 3]]},
	"glass": {"night": 2, "item": "ball:glass", "at": "", "ball": "glass", "ball_x": 3.0, "share": 2.2, "pocket": 20, "scale": 4.0, "streak": 2,
		"chips": [["perm", "S20", 5], ["pillar", "S5", 4], ["perm", "S17", 4], ["perm", "S23", 4], ["crown", "COL2", 4], ["odds_maker", "COL2", 4], ["perm", "S8", 4]],
		"rules": [["high_society", 2], ["momentum", 2]], "upgrades": [["hot", "COL2", 1], ["double_felt", "S20", 1]], "bets": [["COL2", 8], ["S20", 3]]},
	"rod": {"night": 5, "item": "lightning_rod", "at": "S7", "share": 4.2, "pocket": 7, "scale": 15.0, "streak": 3, "struck": [7, 18, 29],
		"chips": [["lightning_rod", "S7", 9], ["perm", "S7", 8], ["tower", "S7", 4], ["perm", "S28", 6], ["perm", "S29", 6], ["perm", "S12", 6], ["kingmaker", "S18", 3]],
		"rules": [["high_rise", 2], ["sevens", 2], ["momentum", 2]], "upgrades": [["double_felt", "S7", 2]], "bets": [["S7", 6]]},
	"mirrors": {"night": 7, "item": "hall_of_mirrors", "at": "S25", "share": 4.6, "pocket": 26, "scale": 30.0, "streak": 4,
		"chips": [["hall_of_mirrors", "S25", 6], ["ace", "S26", 6], ["kingmaker", "S26", 8], ["crown", "COL2", 8], ["perm", "S26", 9], ["perm", "S23", 7],
			["perm", "S29", 7], ["perm", "S27", 7]],
		"rules": [["high_rise", 2], ["black_tie", 2], ["momentum", 3]], "upgrades": [["gilded", "S26", 2]], "bets": [["S26", 8], ["COL2", 8]]},
	"finale": {"night": 8, "ball": "glass", "ball_x": 3.0, "share": 6.0, "pocket": 17, "scale": 30.0, "streak": 5, "struck": [17, 4, 29],
		"chips": [["perm", "S17", 10], ["lightning_rod", "S17", 9], ["ace", "S17", 7], ["kingmaker", "S17", 8], ["tower", "S17", 6],
			["hall_of_mirrors", "S14", 6], ["perm", "S13", 8], ["perm", "S16", 8], ["perm", "S20", 8], ["crown", "COL2", 6],
			["corner_post", "CO13", 5], ["street_sign", "ST16", 5], ["hinge", "SP17_18", 5]],
		"rules": [["high_rise", 3], ["black_tie", 3], ["momentum", 3]],
		"upgrades": [["double_felt", "S17", 2]], "bets": [["S17", 8], ["CO13", 6], ["ST16", 6]]},
}
