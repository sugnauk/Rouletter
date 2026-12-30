extends RefCounted
## Written by tools/chip_pictures.py: what is where in assets/chips/<size>.png (16 to a row).

const SIZES := [12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 42, 44, 48, 52, 56, 60, 72, 84, 96, 112, 144]
const ORDER := [
	"perm", "magnet", "compounding", "croupier", "wildcard_zero", "mint", "respin", "ledger",
	"collector", "bridge", "mirror", "porch_light", "black_cat", "penny", "snowball", "street_light",
	"red_herring", "jar", "hedge", "wheel_spoke", "echo", "ace", "tip_jar", "green_thumb",
	"signpost", "sentinel", "crown", "even_stevens", "box_office", "coin_purse", "streak_rider", "odds_maker",
	"keystone", "tall_stack", "wind_up", "ivory_tower", "odd_fellow", "even_keel", "low_roller", "penthouse",
	"dozen_watch", "pillar", "night_owl", "piggy_bank", "clover", "doorbell", "prime_time", "square_deal",
	"teen_idol", "fibonacci", "nickel", "seventh_heaven", "last_digit", "far_side", "seedling", "golden_goose",
	"heart_of_gold", "spare_key", "conductor", "relay", "fuse", "spotlight", "crescendo", "block_party",
	"true_colours", "amplifier", "compound", "landslide", "jackpot_bell", "war_chest", "fractal", "hinge",
	"street_sign", "corner_post", "six_shooter", "tower", "block_captain", "landlord", "packed_house", "kingmaker",
	"deep_pockets", "chip_leader", "whale", "full_felt", "gallery", "shopaholic", "lightning_rod", "gravity_well",
	"philosophers_stone", "hall_of_mirrors", "doppelganger", "open_house", "grand_collection",
]
