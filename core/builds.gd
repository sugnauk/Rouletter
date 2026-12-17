extends RefCounted
## Build archetypes: the themes a run can grow into. Shared by the sim's themed bots (where their
## betting chips go, which numbers their chips go on, what they buy) and the player-facing hints
## (Uncle Wei's highlight reel, Auntie Mei's PICK tags in the Cage). Number lists are filtered per wheel.

const Content := preload("res://core/content.gd")

const BUILDS := {
	"columns": {"name": "Column Tower", "pitch": "Stack one column and chips that pay when it wins.", "bets": ["COL2"], "nums": "col2", "want": ["pillar", "crown", "tall_stack", "hot", "high_society", "outside_connection",
		"perm", "odds_maker", "gold_trim", "box_office", "collector", "kingmaker"]},
	"dozens": {"name": "Dozen Block", "pitch": "Own a dozen: twelve numbers, boxes that pay 3 to 1.", "bets": ["DOZ2"], "nums": "doz2", "want": ["dozen_watch", "box_office", "gold_trim", "hot", "high_society", "outside_connection",
		"perm", "odds_maker", "collector", "teen_idol", "kingmaker"]},
	"all_red": {"name": "All Reds", "pitch": "Every red number, and chips that pay for each one.", "bets": ["RED"], "nums": "red", "want": ["red_herring", "true_colours", "lucky_colour", "red_streak", "crowd_pleaser",
		"perm", "colour_coded", "satin_gloves", "even_stevens", "odds_maker", "fat_box", "kingmaker"]},
	"all_black": {"name": "All Blacks", "pitch": "Black numbers, Black Cat and Black Tie stacking up.", "bets": ["BLACK"], "nums": "black", "want": ["black_cat", "black_tie", "true_colours", "lucky_colour", "crowd_pleaser",
		"perm", "colour_coded", "satin_gloves", "even_stevens", "odds_maker", "fat_box", "kingmaker"]},
	"even_money": {"name": "Even Money", "pitch": "Safe boxes made to pay double, spin after spin.", "bets": ["ODD", "LOW"], "nums": "odd", "want": ["even_stevens", "odd_fellow", "low_roller", "streak_rider", "satin_gloves",
		"la_partage", "en_prison", "odds_maker", "fat_box", "silk", "amplifier", "coin_purse", "perm"]},
	"straights": {"name": "Number Stack", "pitch": "A few numbers stacked sky-high. Rare hits, huge pay.", "bets": "nums2", "nums": "few", "want": ["perm", "kingmaker", "ace", "tower", "landlord", "gilded", "double_felt",
		"heart_of_gold", "keystone", "spotlight", "snowball", "landslide", "sweet_spot", "diamond", "high_rise", "veterans"]},
	"areas": {"name": "Block Party", "pitch": "A cluster of neighbours that lift each other.", "bets": "nums2", "nums": "cluster", "want": ["block_party", "block_captain", "corner_post", "street_sign", "hinge",
		"packed_house", "cornerstone", "perm", "ledger", "street_light", "doorbell", "six_shooter", "split_decision", "corner_office", "magnetized"]},
	"zero": {"name": "Green Zero", "pitch": "The zero pockets, where the house edge lives.", "bets": "zero", "nums": "zero", "want": ["wildcard_zero", "sentinel", "green_thumb", "spare_key", "zero_tolerance",
		"perm", "porch_light", "wheel_spoke", "la_partage", "kingmaker"]},
	"wheel_sector": {"name": "Wheel Slice", "pitch": "A slice of the wheel, not the felt.", "bets": "nums2", "nums": "sector", "want": ["porch_light", "wheel_spoke", "clover", "far_side", "spoke", "perm",
		"block_party", "dealer_signature", "magnet", "mirror"]},
}


## The archetypes the highlight reel and aims offer, in order.
const AIMS := ["all_red", "all_black", "columns", "dozens", "straights"]


static func name_of(id: String) -> String:
	return BUILDS.get(id, {}).get("name", "")


## Does this item fit the aim's build?
static func wants(aim: String, item_id: String) -> bool:
	return item_id in BUILDS.get(aim, {}).get("want", [])


## The Casebook's BUILDS page: a build is found once a run ends with FOUND_AT of its signature
## chips (its wanted chips that few other builds share) on the felt or in the rack.
const FOUND_AT := 3


## A build's signature chips: its wanted chips (not rules or upgrades) that appear in fewer than three builds.
static func signature(id: String) -> Array:
	var out := []
	for k in BUILDS.get(id, {}).get("want", []):
		var n := 0
		for b in BUILDS:
			if k in BUILDS[b].want:
				n += 1
		if n < 3 and Content.CHIPS.has(k):
			out.append(k)
	return out


## How many signature chips find this build: FOUND_AT, or all of them if it has fewer.
static func need(id: String) -> int:
	return mini(FOUND_AT, signature(id).size())


## The builds these chip kinds make (each found with need() or more signature chips).
static func found_in(kinds: Array) -> Array:
	var out := []
	for id in BUILDS:
		var have := 0
		for k in signature(id):
			if k in kinds:
				have += 1
		if have >= need(id):
			out.append(id)
	return out
