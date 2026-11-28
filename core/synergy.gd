extends RefCounted
## Named combos: groups of items that feed each other, and the way a build scales.
## A combo is ACTIVE when you own at least one item from each of its parts, and FIRES on a spin
## when every part did something in it. A firing combo multiplies the spin's Take (cash combos
## multiply its cash): x1.5, plus +0.1 for every level your chips in it have grown past one, up
## to x2.5. Several combos firing together multiply together. Felt slots keep a build to a few
## chips, so how they work together, not how many you own, is what reaches the late nights.
## The resolver applies them (Resolver._combos); the table banners them; the Cage says which
## item would complete one.

const Content := preload("res://core/content.gd")

static var enabled := true   ## tests that check one chip on its own switch combos off

const BASE_MULT := 2.0
const LEVEL_STEP := 0.15
const MAX_MULT := 3.5

const COMBOS := [
	{"id": "encore_chain", "name": "ENCORE CHAIN", "desc": "Extra balls feed Encore and Wind-Up.",
		"parts": [["respin", "second_wind"], ["encore", "wind_up"]]},
	{"id": "skyscraper", "name": "SKYSCRAPER", "desc": "Tall stacks scored by High Rise or Old Timers.",
		"parts": [["high_rise", "veterans"], ["keystone", "tall_stack", "compounding", "snowball", "seedling", "jar"]]},
	{"id": "long_odds", "name": "LONG ODDS", "desc": "An Odds Maker boosting a box you also build on.",
		"parts": [["odds_maker"], ["even_stevens", "box_office", "streak_rider", "coin_purse"]]},
	{"id": "growth_engine", "name": "GROWTH ENGINE", "desc": "Chips that grow other chips, and chips that love growing.",
		"parts": [["echo", "ledger", "diamond"], ["compounding", "snowball", "seedling", "jar", "keystone", "streak_rider", "green_thumb", "wind_up"]]},
	{"id": "crown_jewels", "name": "CROWN JEWELS", "desc": "Multiplier chips set off together by a Conductor.",
		"parts": [["conductor"], ["kingmaker", "ace", "crown"]]},
	{"id": "house_of_zero", "name": "HOUSE OF ZERO", "desc": "Zero chips paid twice over by zero rules.",
		"parts": [["sentinel", "wildcard_zero", "green_thumb", "spare_key"], ["oros_coin", "zero_tolerance", "la_partage"]]},
	{"id": "black_magic", "name": "BLACK MAGIC", "desc": "A Black Cat purring while the black pays big.",
		"parts": [["black_cat"], ["ace", "black_tie"]]},
	{"id": "seeing_red", "name": "SEEING RED", "desc": "A Red Herring riding a red box or Red Streak.",
		"parts": [["red_herring"], ["red_streak", "even_stevens", "streak_rider", "lucky_colour"]]},
	{"id": "by_the_numbers", "name": "BY THE NUMBERS", "desc": "Two pattern chips that both like the number.",
		"parts": [["odd_fellow", "even_keel", "low_roller", "penthouse"], ["prime_time", "square_deal", "teen_idol", "fibonacci", "nickel", "seventh_heaven", "last_digit"]]},
	{"id": "sector_play", "name": "SECTOR PLAY", "desc": "Wheel-neighbour chips guarding the same arc.",
		"parts": [["porch_light", "wheel_spoke"], ["clover", "far_side", "dealer_signature"]]},
	{"id": "the_block", "name": "THE BLOCK", "desc": "Felt-neighbour chips inside a watched dozen or column.",
		"parts": [["doorbell", "street_light", "magnet", "ledger"], ["dozen_watch", "pillar", "collector"]]},
	{"id": "cash_cow", "name": "CASH COW", "desc": "Two kinds of cash chips paying on one spin: its cash x1.5+.", "cash": true,
		"parts": [["mint", "penny", "signpost", "coin_purse", "tip_jar", "piggy_bank"], ["golden_goose", "spare_key", "accountants_book", "big_spender", "rainy_day", "lamp"]]},
	{"id": "inside_job", "name": "INSIDE JOB", "desc": "Line chips on splits and corners the rules pay up.",
		"parts": [["bridge", "signpost"], ["split_decision", "corner_office", "cornerstone", "inside_track"]]},
	{"id": "outside_money", "name": "OUTSIDE MONEY", "desc": "Box chips on boxes the house pays extra on.",
		"parts": [["box_office", "even_stevens", "coin_purse", "streak_rider"], ["high_society", "hot", "gold_trim", "fat_box", "outside_connection", "house_odds"]]},
	{"id": "silver_lining", "name": "SILVER LINING", "desc": "Chips that pay when you lose, fed by the losses.",
		"parts": [["hedge", "piggy_bank", "seedling", "jar"], ["croupier", "tip_jar", "rainy_day", "insurance"]]},
	{"id": "royal_flush", "name": "ROYAL FLUSH", "desc": "A multiplier on the same number as a big hitter.",
		"parts": [["kingmaker", "ace", "relay"], ["heart_of_gold", "perm", "mirror", "magnet", "keystone", "golden_goose"]]},
	{"id": "looking_glass", "name": "LOOKING GLASS", "desc": "A Mirror on a square that pays its twin.",
		"parts": [["mirror"], ["twin_square", "magnetized", "gilded", "double_felt"]]},
	{"id": "clockwork", "name": "CLOCKWORK", "desc": "Every-spin chips with a rule that times the spin.",
		"parts": [["night_owl", "tall_stack", "mint"], ["late_bloomer", "last_call", "sals_whistle", "double_down", "momentum"]]},
	{"id": "fuse_box", "name": "FUSE BOX", "desc": "A Fuse lit by chips that grow.",
		"parts": [["fuse"], ["compounding", "snowball", "seedling", "echo", "ledger", "streak_rider", "green_thumb", "wind_up"]]},
	{"id": "high_column", "name": "HIGH COLUMN", "desc": "A Column Crown over a column you build on.",
		"parts": [["crown"], ["box_office", "pillar", "high_society"]]},
	{"id": "ivory_keep", "name": "IVORY KEEP", "desc": "An Ivory Tower over a chip that grows tall.",
		"parts": [["ivory_tower"], ["snowball", "compounding", "keystone", "tall_stack", "seedling"]]},
]

## How a House Rule or felt upgrade shows it acted, in the spin's log (lower case). Rules log
## their own names; these are the ones that don't.
const NEEDLES := {
	"hot": ["hot col", "hot doz"], "gilded": ["gilded "], "double_felt": ["double felt"], "magnetized": ["magnetized"],
	"twin_square": ["twin square"], "diamond": ["diamond square"], "cornerstone": ["cornerstone"], "fat_box": ["fat box"],
	"gold_trim": ["gold trim"], "lucky_colour": ["lucky colour"], "lamp": ["lucky lamp"], "veterans": ["old timers"],
	"dealer_signature": ["dealer's signature"], "zero_tolerance": ["zero tolerance"], "la_partage": ["la partage", "half back"],
	"accountants_book": ["accountant's book"], "big_spender": ["big spender"], "rainy_day": ["rainy day"],
	"house_odds": ["house odds"], "insurance": ["insurance"],
}


## Every item id you own: chip kinds on the felt, House Rules (yours and the wheel's), felt upgrades.
static func owned(felt) -> Dictionary:
	var out := {}
	for c in felt.perm_chips():
		out[c.kind] = true
	for r in felt.house_rules + felt.wheel_rules:
		out[r] = true
	for u in felt.square_upgrades.values() + felt.bet_upgrades.values():
		out[u] = true
	return out


static func _active_in(have: Dictionary) -> Array:
	var out := []
	for c in COMBOS:
		if c.parts.all(func(part): return part.any(func(id): return have.has(id))):
			out.append(c)
	return out


## The combos your build has switched on.
static func active(felt) -> Array:
	return _active_in(owned(felt))


## Combos that owning `id` as well would switch on (for the Cage).
static func completes(felt, id: String) -> Array:
	var have := owned(felt)
	var before: Array = _active_in(have).map(func(c): return c.id)
	have[id] = true
	return _active_in(have).filter(func(c): return c.id not in before)


## The items that did something in a spin: chips that scored, paid, grew or moved (from the
## spin's events and effects), and House Rules and upgrades named in its log.
static func acted(felt, res: Dictionary) -> Dictionary:
	var out := {}
	for e in res.get("events", []):
		var k: String = e.get("chip", "")
		if k != "" and k != "bet":
			out[k] = true
		if e.kind == "mult":
			for kind in ["kingmaker", "ace", "crown"]:
				if e.label == Content.CHIPS[kind].name:
					out[kind] = true
	for ef in res.get("effects", []):
		if ef.get("type", "") in ["value", "move"]:
			var c = felt.find(ef.id)
			if c != null:
				out[c.kind] = true
	return out


## Did House Rule / upgrade `id` act in this spin's log?
static func _in_log(id: String, text: String) -> bool:
	for n in NEEDLES.get(id, []):
		if text.contains(n):
			return true
	if NEEDLES.has(id):
		return false
	var nm: String = Content.HOUSE_RULES.get(id, Content.UPGRADES.get(id, {})).get("name", id)
	return text.contains(nm.to_lower())


## Combos that fired in this spin: every part had an item act.
static func fired(felt, res: Dictionary) -> Array:
	if not enabled:
		return []
	var on := active(felt)
	if on.is_empty():
		return []
	var did := acted(felt, res)
	var text := ""
	var out := []
	for c in on:
		var ok := true
		for part in c.parts:
			var hit := false
			for id in part:
				if did.has(id):
					hit = true
					break
				if not Content.CHIPS.has(id):
					if text == "":
						for st in res.get("log", {}).values():
							for line in st:
								text += str(line).to_lower() + "\n"
					if _in_log(id, text):
						hit = true
						break
			if not hit:
				ok = false
				break
		if ok:
			out.append(c)
	return out


## A firing combo's multiplier: x1.5, +0.1 for every level its chips have grown past one.
static func mult_of(felt, c: Dictionary) -> float:
	var ids := {}
	for part in c.parts:
		for id in part:
			ids[id] = true
	var extra := 0
	for ch in felt.perm_chips():
		if ids.has(ch.kind):
			extra += maxi(0, ch.value - 1)
	return minf(MAX_MULT, BASE_MULT + LEVEL_STEP * extra)


## "Respin or Second Wind + Encore or Wind-Up": what a combo is made of, for its card.
static func parts_text(c: Dictionary) -> String:
	return " + ".join(c.parts.map(func(part): return " or ".join(part.map(func(id): return _name(id)))))


static func _name(id: String) -> String:
	for t in [Content.CHIPS, Content.HOUSE_RULES, Content.UPGRADES]:
		if t.has(id):
			return t[id].name
	return id
