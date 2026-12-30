extends RefCounted
## Written by tools/item_pictures.py: what is where in assets/items/<size>.png (16 to a row).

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
	"philosophers_stone", "hall_of_mirrors", "doppelganger", "open_house", "grand_collection", "gilded", "link", "double_felt",
	"diamond", "magnetized", "twin_square", "spoke", "gold_trim", "fat_box", "repeat_box", "lucky_colour",
	"lamp", "silk", "sweet_spot", "cornerstone", "polish", "la_partage", "red_streak", "rent_control",
	"thirteen", "en_prison", "hot_hand", "dealer_signature", "split_decision", "sevens", "satin_gloves", "last_call",
	"comped", "insurance", "high_society", "black_tie", "zero_tolerance", "bankroll", "compound_interest", "double_down",
	"corner_office", "big_spender", "patron", "late_bloomer", "veterans", "soft_touch", "thumb_on_the_rail", "cool_head",
	"momentum", "outside_connection", "inside_track", "colour_coded", "sals_whistle", "oros_coin", "accountants_book", "velvet_rope",
	"klines_watch", "crowd_pleaser", "purist", "high_rise", "encore", "second_wind", "standing_ovation", "house_odds",
	"high_stakes", "rainy_day", "perk_comp_card", "perk_house_credit", "perk_wild_card", "perk_vip_rack", "perk_patience", "perk_loyalty_card",
	"perk_high_roller_pass", "perk_night_cap", "perk_back_room", "cash", "reroll", "stack", "spin", "hot",
	"pinned", "trick_tell", "trick_sleeve", "trick_hot", "trick_double", "trick_second",
]
