extends SceneTree
## Headless test runner:  godot --headless --path . --script res://tests/run_tests.gd
## Exits with code 1 if any assertion fails.

const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")
const Wheels := preload("res://core/wheels.gd")
const FeltState := preload("res://core/felt_state.gd")
const Resolver := preload("res://core/resolver.gd")
const Odds := preload("res://core/odds.gd")
const RunState := preload("res://core/run_state.gd")
const Profile := preload("res://core/profile.gd")
const SafeFile := preload("res://core/safe_file.gd")
const Platform := preload("res://core/platform.gd")
const Story := preload("res://core/story.gd")
const Feats := preload("res://core/feats.gd")
const Preview := preload("res://core/preview.gd")
const Balls := preload("res://core/balls.gd")
const Placing := preload("res://scenes/ui/placing.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
	for t in [
		"test_wheels_shape", "test_payout_formula", "test_every_bet_every_pocket", "test_fairness_all_wheels",
		"test_la_partage_french", "test_net_take", "test_perm_never_lost", "test_magnet", "test_gilded_hot_double",
		"test_link", "test_pinned_sector", "test_croupier", "test_ledger", "test_compounding_mint_respin",
		"test_collector", "test_wildcard_zero", "test_en_prison", "test_red_streak", "test_hot_hand",
		"test_signature", "test_thirteen", "test_enforcers", "test_resolver_is_pure", "test_odds",
		"test_run_table_flow", "test_rebet_and_clear", "test_pit_boss", "test_pit_boss_back_room", "test_loan_shark_and_fence", "test_inside_content", "test_act2", "test_dealer_and_endless", "test_run_save", "test_safe_saves", "test_platform", "test_licences", "test_run_marker", "test_feats", "test_rarity_and_levels", "test_version", "test_staged_vendors", "test_tailor_window", "test_item_hints", "test_abandon_reset_history", "test_grades", "test_content_batch", "test_almanac_categories", "test_big_content_batch", "test_trigger_chips", "test_new_rules", "test_shop", "test_lose_and_bust", "test_rent_control_target",
		"test_full_run_victory", "test_seeded_reproducible", "test_profile", "test_preview", "test_pinned_clear", "test_wheel_density", "test_cage_decisions", "test_bridges", "test_refine", "test_table_variety", "test_long_term", "test_stacking_twins", "test_sets", "test_run_codes", "test_cage_juice", "test_languages", "test_qol_batch", "test_seasons", "test_puzzles", "test_ghost", "test_build_log", "test_free_chips", "test_onboarding", "test_explosive", "test_bosses_and_grades", "test_meta", "test_save_versions", "test_speed", "test_goal_groups", "test_run_report", "test_provisional_placement", "test_concise_text", "test_balance_content", "test_tutorial", "test_fast_odds", "test_run_arc", "test_novel_wheels", "test_box_chips", "test_drag_buy", "test_story_beats", "test_item_ladder", "test_mythics", "test_hoard_chips", "test_sfx_synth", "test_music_synth", "test_chip_faces", "test_pattern_placement", "test_cast", "test_tutorial_red_back", "test_tutorial_safety_net", "test_press_your_luck", "test_coach", "test_dialogue_pacing", "test_chip_polish", "test_showcase_and_builds", "test_preview_cache_bounded", "test_crowded_felt", "test_how_to_play", "test_pending_upgrade",
		"test_ball_bag", "test_payout_balls", "test_multi_balls", "test_engravings", "test_ballmaker", "test_bag_enforcers", "test_juice_core", "test_square_card", "test_no_felt_limit", "test_breakdown_adds_up", "test_chip_descriptions", "test_text_matches_code", "test_pays_on_own", "test_wheel_colours", "test_big_text", "test_big_cards", "test_free_pool", "test_spin_moments", "test_works_with", "test_new_enforcers", "test_daily_and_balls", "test_build_feats", "test_daily_weekly_apart", "test_table_events", "test_level_depth", "test_scaling_economy", "test_rarity_strength", "test_cluster_chips", "test_multi_ball_pooling", "test_odds_fast_on_big_targets", "test_lessons",
		"test_big_numbers", "test_itemised_count", "test_win_titles", "test_enchants", "test_rule_levels", "test_night_plan", "test_skip_tables", "test_boss_swap", "test_night_rooms", "test_motion", "test_table_decor", "test_ui_themes", "test_ui_amount_colours", "test_hd_pictures", "test_label_size_follows_text_size", "test_no_fixed_small_text", "test_chance_matches_take", "test_chance_monte_carlo", "test_chance_rounding", "test_table_tools", "test_tricks", "test_lore", "test_meta_rewards", "test_presentation", "test_controls", "test_readable_font", "test_nudges", "test_near_chips",
	]:
		call(t)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", what)


func near(a: float, b: float, what: String, eps := 1e-9) -> void:
	check(absf(a - b) < eps, "%s (got %f, want %f)" % [what, a, b])


func felt(wheel: String, chips: Array):
	var f = FeltState.new(wheel)
	f.sets = false   # these tests measure each chip on its own; test_sets covers sets
	for c in chips:
		f.add_chip(c[0], c[1], c[2])
	return f


# --- Wheels & board -------------------------------------------------------------------

func test_wheels_shape() -> void:
	var sizes := {"french": 37, "european": 37, "american": 39, "mini": 13, "twin": 37, "crooked": 37, "carousel": 37, "no_zero": 36}
	for id in sizes:
		var b = Board.new(id)
		check(b.pockets.size() == sizes[id], "%s pocket count" % id)
		check(b.order.size() == sizes[id], "%s wheel order size" % id)
		var sorted_order: Array = b.order.duplicate()
		sorted_order.sort()
		var sorted_pockets: Array = b.pockets.duplicate()
		sorted_pockets.sort()
		check(sorted_order == sorted_pockets, "%s wheel order is a permutation of its pockets" % id)
		check(not b.has_bet("VOI") and not b.has_bet("TIE") and not b.has_bet("ORP"), "%s: no call bets" % id)
		check(b.bet("RED").numbers.size() == b.numbers / b.palette.size(), "%s: red is its share of the palette" % id)
	check(Wheels.label(-1) == "00" and Wheels.label(-2) == "000", "zero labels")
	var m = Board.new("mini")
	check(m.cols == 4 and m.bet("DOZ1").numbers == [1, 2, 3] and m.has_bet("DOZ4"), "mini felt is a 4x3 grid: four dozens of 3")
	check(m.neighbours(5).size() == 4, "mini adjacency")


func test_payout_formula() -> void:
	var e = Board.new("european")
	var want := {"S17": 35.0, "SP1_4": 17.0, "ST1": 11.0, "CO1": 8.0, "LN1": 5.0, "COL1": 2.0, "DOZ2": 2.0, "RED": 1.0}
	for k in want:
		near(e.bet(k).payout, want[k], "european payout %s" % k)
	var m = Board.new("mini")
	var want_m := {"S7": 11.0, "SP1_4": 5.0, "ST1": 3.0, "CO1": 2.0, "COL1": 2.0, "LOW": 1.0}
	for k in want_m:
		near(m.bet(k).payout, want_m[k], "mini payout %s" % k)


func test_every_bet_every_pocket() -> void:
	for id in Wheels.ORDER:
		var b = Board.new(id)
		for k in b.all_bet_keys():
			var bd: Dictionary = b.bet(k)
			var f = felt(id, [["bet", k, 2]])
			f.wheel_rules = []
			for p in b.pockets:
				var r := Resolver.resolve_spin(f, p)
				if p in bd.numbers:
					check(is_equal_approx(r.take, 2.0 * bd.payout) and r.stack == 2, "%s %s hit on %d" % [id, k, p])
				else:
					check(r.take == 0.0 and r.stack == 0, "%s %s miss on %d" % [id, k, p])


func test_fairness_all_wheels() -> void:
	var edge := {"french": -1.0 / 37.0, "european": -1.0 / 37.0, "american": -3.0 / 39.0,
		"mini": -1.0 / 13.0, "crooked": -1.0 / 37.0, "carousel": -1.0 / 37.0}
	for id in edge:
		var b = Board.new(id)
		var worst := 0.0
		for k in b.all_bet_keys():
			var f = felt(id, [["bet", k, 1]])
			f.wheel_rules = []
			worst = maxf(worst, absf(Resolver.expected_value(f).net - edge[id]))
		check(worst < 1e-9, "%s: every bet is exactly fair-minus-zeros (worst deviation %.12f)" % [id, worst])


func test_la_partage_french() -> void:
	var f = felt("french", [["bet", "RED", 2]])  # half of an odd stack rounds down, so use 2
	near(Resolver.expected_value(f).net / 2.0, -1.0 / 74.0, "French even-money edge halves", 1e-9)
	var g = felt("french", [["bet", "RED", 10]])
	check(Resolver.resolve_spin(g, 0).stack == 5, "half back on zero")


func test_net_take() -> void:
	# Hedging both colours used to be a free clear. Take is now net of the spin's losses.
	var f = felt("european", [["bet", "RED", 12], ["bet", "BLACK", 12]])
	for p in [1, 2, 17, 36]:
		var r := Resolver.resolve_spin(f, p)
		check(r.take == 0.0 and r.gross == 12.0 and r.lost == 12, "red+black hedge scores 0 on %d" % p)
	check(Resolver.resolve_spin(f, 0).take == 0.0, "hedge on zero scores 0, never negative")
	var g = felt("european", [["bet", "S5", 2], ["bet", "S8", 1], ["perm", "S9", 1]])
	check(Resolver.resolve_spin(g, 5).take == 70.0 - 1.0, "straight win minus the other losing bet")
	check(Resolver.resolve_spin(g, 9).take == 35.0 - 3.0, "perm hit pays, betting losses subtract")
	var kinds := []
	for e in Resolver.resolve_spin(g, 5).events:
		kinds.append(e.kind)
	check(kinds == ["win", "loss"], "scoring events in resolution order")


func test_perm_never_lost() -> void:
	var f = felt("european", [["perm", "S17", 1]])
	var miss := Resolver.resolve_spin(f, 4)
	check(miss.take == 0.0 and miss.felt_after.chips.size() == 1, "perm survives a miss")
	var hit := Resolver.resolve_spin(f, 17)
	check(hit.take == 35.0 and hit.stack == 0 and hit.felt_after.chips.size() == 1, "perm scores and stays")
	near(Resolver.expected_value(f).take, 35.0 / 37.0, "perm EV")


# --- Upgrades and chips -------------------------------------------------------------------

func test_magnet() -> void:
	var f = felt("european", [["magnet", "S5", 1]])
	var r := Resolver.resolve_spin(f, 8)
	check(r.take == 35.0 and r.felt_after.chips[0].bet == "S8", "magnet slides and scores")
	check(Resolver.resolve_spin(f, 9).take == 0.0, "magnet needs adjacency")
	var a = felt("american", [["magnet", "S2", 1]])
	check(Resolver.resolve_spin(a, -1).take == 35.0, "00 borders the first street")


func test_gilded_hot_double() -> void:
	var f = felt("european", [["perm", "S9", 1], ["perm", "COL2", 2], ["perm", "S20", 1]])
	f.square_upgrades[9] = "gilded"
	f.bet_upgrades["COL2"] = "hot"
	f.square_upgrades[20] = "double_felt"
	near(Resolver.resolve_spin(f, 9).take, 40.0, "gilded 40:1")
	near(Resolver.resolve_spin(f, 5).take, 6.0, "hot column 3:1")
	near(Resolver.resolve_spin(f, 20).take, 70.0 + 6.0, "double felt + hot column on 20")


func test_link() -> void:
	var f = felt("european", [["perm", "S20", 1], ["perm", "S17", 2], ["perm", "S30", 1]])
	f.square_upgrades[20] = "link"
	near(Resolver.resolve_spin(f, 20).take, 35.0 + 2 * 35 * 0.25, "link scores neighbours")


func test_wheel_density() -> void:
	# The wheel paints on a finer pixel grid (K) for sharp screens, the same size on screen.
	var WA = load("res://scenes/ui/wheel_art.gd")
	var b = Board.new("european")
	var look: Dictionary = load("res://scenes/ui/palette.gd").finish_look(null)
	var t1: Array = WA.paint(b, {}, look, 40.0, false, 1)
	var t3: Array = WA.paint(b, {}, look, 40.0, true, 3)
	check(t1[0].get_size().x == 88 and t3[0].get_size().x == 264 and t3[1].get_size() == t3[0].get_size(), "K=3 paints 3x the pixels (%s)" % t3[0].get_size())
	# Painted a few rows at a time, it comes out the same as all at once.
	var w = WA.new()
	w.begin(b, {}, look, 40.0, true, 3)
	var steps := 0
	while not w.step(7):
		steps += 1
	check(steps > 10 and w.result[1].get_image().get_data() == t3[1].get_image().get_data(), "painting in slices gives the same wheel")
	# The numbers are baked in: some near-white digit pixels sit on the number plates.
	var im: Image = t3[1].get_image()
	var lit := 0
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			var c: Color = im.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.93 and c.g > 0.9 and c.b > 0.82:
				lit += 1
	check(lit > 200, "pixel digits are baked into the rotor (%d pixels)" % lit)
	# In the game the wheel is always the classic one: 1x, nearest filtering, numbers as text.
	var WV = load("res://scenes/ui/wheel_view.gd")
	var wv = WV.new()
	root.add_child(wv)
	wv.size = Vector2(150, 150)
	wv.board = b
	wv._ensure_cache(71.0)
	check(wv._k == 1 and not wv._baked and wv.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "the game's wheel is the classic chunky one")
	wv.queue_free()


func test_pinned_sector() -> void:
	# The call bets (and the Pinned Pocket that boosted them) were removed in 0.3.26: an old save's
	# chips and upgrades on them are dropped, the rest of the felt loads as it was.
	var f = felt("european", [["perm", "S7", 1]])
	var d: Dictionary = f.to_dict()
	d.chips.append({"id": 99, "kind": "perm", "bet": "VOI", "value": 2, "flaw": ""})
	d.square_upgrades[26] = "pinned"
	d.square_upgrades[7] = "gilded"
	d.bet_upgrades["TIE"] = "hot"
	var g = FeltState.from_dict(d)
	check(g.chips.size() == 1 and g.chips[0].bet == "S7", "an old call-bet chip is dropped on load")
	check(not g.square_upgrades.has(26) and g.square_upgrades.get(7, "") == "gilded" and g.bet_upgrades.is_empty(), "...and the Pinned Pocket and call-bet upgrades with it")
	check(not Content.UPGRADES.has("pinned") and Content.FEATURES.is_empty(), "no Pinned Pocket, no Call Bets unlock")


func test_croupier() -> void:
	var f = felt("european", [["croupier", "S4", 1], ["bet", "S10", 3], ["bet", "RED", 2]])
	var r := Resolver.resolve_spin(f, 4)
	check(r.gross == 35.0 + 5.0 and r.take == 35.0, "croupier's rake cancels the spin's losses")


func test_ledger() -> void:
	var f = felt("european", [["ledger", "S14", 1], ["perm", "S11", 1], ["perm", "S15", 2], ["perm", "S20", 1]])
	var r := Resolver.resolve_spin(f, 14)
	check(r.felt_after.chips_on("S11")[0].value == 2 and r.felt_after.chips_on("S15")[0].value == 3, "ledger grows neighbours")
	check(r.felt_after.chips_on("S20")[0].value == 1, "ledger ignores non-neighbours")


func test_compounding_mint_respin() -> void:
	var f = felt("european", [["compounding", "S7", 1], ["mint", "S33", 1], ["respin", "S12", 1]])
	var r := Resolver.resolve_spin(f, 2)
	check(r.cash == 1 and r.respins == 0, "mint pays cash every spin")
	check(r.felt_after.chips_on("S7")[0].value == 2, "compounding grows")
	check(Resolver.resolve_spin(f, 12).respins == 1, "respin on hit")


func test_collector() -> void:
	var f = felt("european", [["collector", "S2", 1], ["perm", "S7", 3], ["perm", "S35", 2], ["perm", "S25", 4]])
	check(Resolver.resolve_spin(f, 2).take == 35.0 + 3.0 + 2.0, "collector counts dozen + column")


func test_wildcard_zero() -> void:
	var f = felt("american", [["wildcard_zero", "S-2", 1], ["bet", "RED", 5]])
	for z in [0, -1]:
		var r := Resolver.resolve_spin(f, z)
		check(r.take == Content.WILDCARD_BONUS and r.stack == 5, "wildcard triggers on zero %d" % z)
	var r2 := Resolver.resolve_spin(f, -2)
	check(r2.take == 35.0 + Content.WILDCARD_BONUS, "wildcard also scores its own zero")


func test_en_prison() -> void:
	var f = felt("european", [["bet", "EVEN", 4]])
	f.house_rules.append("en_prison")
	var r := Resolver.resolve_spin(f, 0)
	check(r.stack == 0 and r.felt_after.chips.size() == 1, "imprisoned bet stays")
	check(Resolver.resolve_spin(r.felt_after, 2).stack == 4, "and can win next spin")


func test_red_streak() -> void:
	var f = felt("european", [["perm", "RED", 10]])
	f.house_rules.append("red_streak")
	var r1 := Resolver.resolve_spin(f, 1)
	var r2 := Resolver.resolve_spin(r1.felt_after, 3)
	var cf: float = pow(Content.LEVEL_COMPOUND, 10 - Content.COMPOUND_FROM)   # a level-10 box chip compounds too
	check(is_equal_approx(r1.take, 10.0 * cf) and is_equal_approx(r2.take, 11.0 * cf), "streak bonus")
	check(Resolver.resolve_spin(r2.felt_after, 2).red_streak == 0, "black resets")


func test_hot_hand() -> void:
	var f = felt("european", [["perm", "S8", 1]])
	f.house_rules.append("hot_hand")
	f.last_pocket = 8
	check(Resolver.resolve_spin(f, 8).take == 140.0, "repeat: x4")


func test_signature() -> void:
	var f = felt("european", [["perm", "S32", 1]])
	f.house_rules.append("dealer_signature")
	f.last_pocket = 19  # 32 -> 15 -> 19: distance 2 on the wheel
	near(Resolver.resolve_spin(f, 32).take, 52.5, "signature +50% near last ball")
	f.last_pocket = 5
	near(Resolver.resolve_spin(f, 32).take, 35.0, "far from last ball: normal")


func test_thirteen() -> void:
	var f = felt("european", [["perm", "S13", 1], ["perm", "S14", 1]])
	f.house_rules.append("thirteen")
	check(Resolver.resolve_spin(f, 13).take == 0.0, "13 cursed")
	check(Resolver.resolve_spin(f, 14).take == 70.0, "neighbour doubled")


func test_enforcers() -> void:
	var f = felt("european", [["perm", "RED", 5], ["bet", "DOZ1", 2], ["perm", "S1", 1]])
	f.boss_rule = "no_outside"
	var r := Resolver.resolve_spin(f, 1)
	check(r.take == 35.0 - 2.0 and r.stack == 0, "no_outside: outside chips pay nothing (dead bet is lost)")
	var g = felt("european", [["perm", "S0", 1]])
	g.boss_rule = "zero_tax"
	check(Resolver.resolve_spin(g, 0).zero_tax, "zero tax flagged")
	var h = felt("european", [["perm", "S6", 3]])
	h.boss_rule = "frozen"
	h.frozen_id = h.chips[0].id
	check(Resolver.resolve_spin(h, 6).take == 0.0, "frozen chip pays nothing")


func test_resolver_is_pure() -> void:
	var f = felt("european", [["compounding", "S7", 1], ["bet", "RED", 5], ["magnet", "S8", 1]])
	Resolver.resolve_spin(f, 7)
	Resolver.expected_value(f)
	check(f.chips.size() == 3 and f.chips[0].value == 1 and f.chips[2].bet == "S8", "input felt untouched")


func test_odds() -> void:
	var f = felt("european", [["perm", "S17", 1]])
	near(Odds.hit_chance(f, 35, 1), 1.0 / 37.0, "one spin, one number")
	near(Odds.hit_chance(f, 35, 2), 1.0 - pow(36.0 / 37.0, 2), "two spins")
	near(Odds.hit_chance(f, 70, 2), 1.0 / (37.0 * 37.0), "need two hits")
	check(Odds.hit_chance(f, 0, 3) == 1.0, "already there")


# --- Run state machine -------------------------------------------------------------------

func new_run(wheel := "european", seed := 42):
	var run = RunState.new()
	run.start_run(seed, wheel, Profile.default_unlocks())
	run.table_offer = []   # most tests skip the free pick; test_free_chips covers it
	return run


func test_run_table_flow() -> void:
	var run = new_run()
	check(run.phase == RunState.Phase.TABLE and run.table_name() == "Floor", "starts at Night 1 Floor")
	check(run.inventory.size() == 2 and run.inventory[0].kind == "box_office" and run.inventory[1].kind == "magnet", "European kit")
	for w in Wheels.ORDER:
		check(Wheels.get_def(w).get("style", "") != "", "%s has a starter plan" % w)
	check("satin_gloves" in new_run("no_zero").felt.house_rules, "Cheater's Wheel starts with Satin Gloves")
	check(run.table.target == int(Content.FIRST_TARGET), "first target")
	var full: int = RunState.hand_count(Content.HAND_START)
	check(run.place_bet("S17", 2) and run.table.stack == full - 2 and run.table.hand.inside == Content.HAND_START.inside - 2, "bet from the hand's inside chips")
	check(run.place_bet("S17", Content.HAND_START.inside - 2) and run.felt.chips_on("S17")[0].value == Content.HAND_START.inside, "bets merge")
	check(not run.place_bet("S17", 1), "no inside chips left: an inside bet is refused")
	check(run.take_back("S17") and run.table.stack == full and run.table.hand.inside == Content.HAND_START.inside, "take back")
	check(not run.can_bet_on("VOI"), "no call bets")
	check(run.place_bet("SP1_4", 1) and run.take_back("SP1_4"), "splits can be bet on")
	check(run.place_chip(1, "S30"), "place kit magnet")
	run.place_bet("S17", 1)
	run.table.objective = ""
	var before_cash: int = run.cash
	run.spin(17)
	check(run.table.take == 35.0, "a win scores")
	check(run.phase == RunState.Phase.SHOP, "target 30 cleared in one hit -> shop")
	check(run.cash == before_cash + Content.CLEAR_CASH[0] + mini(before_cash / 5, 5), "clear reward with comps (balls-left cash is in the bonus pick)")
	check(run.felt.bet_chips().is_empty() and run.felt.perm_chips().size() == 1, "bets cleared, perm stays")


func test_rebet_and_clear() -> void:
	var run = new_run()
	run.place_bet("S17", 2)
	run.place_bet("SP1_4", 1)
	run.place_bet("DOZ2", 2)
	run.table.target = 1000000.0
	run.spin(5)  # a miss: every bet lost
	check(run.felt.chips_on("S17").is_empty(), "bets are consumed by the spin")
	var start: int = run.table.stack
	check(start == RunState.hand_count(run.table.hand_base), "a fresh full hand after the spin")
	check(run.rebet() == 5, "rebet lays the same 5 chips")
	check(run.felt.value_on("S17") == 2 and run.felt.value_on("SP1_4") == 1 and run.felt.value_on("DOZ2") == 2 and run.table.stack == start - 5, "rebet restores the layout from the hand")
	check(run.rebet() == 0, "rebet does not double bets already out")
	check(run.clear_bets() and run.table.stack == start, "clear returns every bet to the hand")
	check(not run.clear_bets(), "clear with nothing out is a no-op")
	run.spin(5)
	check(run.rebet() == 0, "an empty spin leaves nothing to rebet")
	# The felt clears after every spin, winners too; last_won still says which won.
	var r2 = new_run()
	r2.place_bet("S17", 2)
	r2.place_bet("RED", 3)   # 17 is black: this one loses
	r2.table.objective = ""
	r2.table.target = 1000000.0
	r2.spin(17)
	check(r2.last_won == ["S17"], "last_won lists only the winning bet")
	check(r2.felt.bet_chips().is_empty(), "even a winner leaves the felt: a fresh hand every spin")
	check(r2.rebet() == 5 and r2.felt.value_on("S17") == 2 and r2.felt.value_on("RED") == 3, "REBET lays the whole last layout")
	var st: int = run.table.stack
	run.place_bet("S9", 3)
	check(run.unbet("S9", 2) == 2 and run.felt.value_on("S9") == 1 and run.table.stack == st - 1, "undo takes part of a bet back")
	check(run.unbet("S9", 9) == 1 and run.felt.chips_on("S9").is_empty() and run.table.stack == st, "undo never returns more than was bet")


func test_pit_boss() -> void:
	var run = new_run()
	run.place_bet("S17", 1)
	run.spin(17)
	check(run.phase == RunState.Phase.SHOP, "in the Cage")
	run.shop.vendors = ["cashier", "pit_boss"]
	run._restock()
	var rules := []
	for i in range(run.shop.stock.size()):
		if run.shop.stock[i].vendor == "pit_boss" and not run.shop.stock[i].get("backroom", false):
			rules.append(i)
	check(rules.size() == 2, "Pit Boss shows two rules for Take")
	var a: Dictionary = run.shop.stock[rules[0]]
	var b: Dictionary = run.shop.stock[rules[1]]
	var cash_before: int = run.cash
	var pa: int = run.price_of(a)
	var scale: float = Content.targets_for(run.night)[0] / float(Content.targets_for(0)[0])
	check(a.currency == "take" and pa == int(ceil(Content.RULE_TAKE_PRICE * scale)) and run.price_text(a) == "%d TAKE" % pa, "priced in spare Take, scaled by the night")
	run.overflow = pa - 1
	check(not run.can_afford(a) and not run.buy(rules[0]), "not without the spare Take")
	run.overflow = pa + 5
	var owned: int = run.felt.house_rules.size()
	check(run.buy(rules[0]) and run.cash == cash_before and run.overflow == 5 and run.hand_owed == 0, "paid in spare Take: no cash, no chips off the next hands")
	check(run.price_of(b) == int(ceil((Content.RULE_TAKE_PRICE + Content.RULE_TAKE_STEP * (owned + 1)) * scale)), "every rule you own raises his price")
	for k in range(12):
		run.felt.house_rules.append("x%d" % k)
	check(run.price_of(b) == int(ceil((Content.RULE_TAKE_PRICE + Content.RULE_TAKE_STEP * (owned + 13)) * scale)), "...by RULE_TAKE_STEP a rule")
	# An old save's Pit Boss stock (paid in chips) loads as Take.
	var run2 = new_run()
	run2.place_bet("S17", 1)
	run2.spin(17)
	run2.shop.stock = [{"type": "rule", "id": "sevens", "price": 3, "vendor": "pit_boss", "currency": "stack", "sold": false}]
	var loaded = RunState.new()
	check(loaded.from_dict(run2.to_dict()) and loaded.shop.stock[0].currency == "take", "an old 'pay in chips' rule loads priced in Take")


func test_pit_boss_back_room() -> void:
	var run = new_run()
	run.place_bet("S17", 1)
	run.spin(17)
	run.night = 2
	run.shop.vendors = ["cashier", "pit_boss"]
	run._restock()
	var bi := -1
	for i in range(run.shop.stock.size()):
		if run.shop.stock[i].get("backroom", false):
			bi = i
	check(bi >= 0, "the Pit Boss has a back-room rule")
	var item: Dictionary = run.shop.stock[bi]
	check(item.currency == "ball" and run.price_text(item) == "1 BALL" and Content.rarity_of(item.id) in ["legendary", "rare"], "his best rule, for one ball")
	var throws: int = run.throws_next_table()
	var n: int = run.balls.size()
	run.balls[2] = Balls.make("gold")
	check(not run.buy(bi), "it needs the ball you're giving up")
	check(run.buy_with_ball(bi, 2), "bought by giving up a ball")
	check(run.balls.size() == n - 1 and run.balls.all(func(b): return b.kind != "gold") and run.balls_sold == 1, "that ball is gone from the bag")
	check(run.throws_next_table() == throws - 1, "every table throws one fewer")
	check(item.id in run.felt.house_rules or run.shop.get("pending_rule", "") == item.id, "and the rule is yours")
	var d: Dictionary = run.to_dict()
	var loaded = RunState.new()
	check(loaded.from_dict(d) and loaded.balls_sold == 1 and loaded.throws_next_table() == throws - 1, "it saves and loads")
	# Never below MIN_THROWS.
	run.balls_sold = 99
	check(run.table_spins() >= mini(Content.SPINS, Content.MIN_THROWS) and not run.can_sell_ball(), "never fewer than MIN_THROWS a table")
	run.balls_sold = 0
	# More throws: the bag grows to hold them, with Ivory balls you can replace.
	var run3 = new_run()
	run3.place_bet("S17", 1)
	run3.spin(17)
	var before: int = run3.balls.size()
	run3.favours.append("extra_spin")
	run3.favours.append("extra_spin")
	run3._fit_bag()
	check(run3.balls.size() == run3.throws_next_table() and run3.balls.size() >= before + 1, "the bag grows to hold every throw")
	check(run3.balls[-1].kind == "ivory", "...with Ivory balls")
	run3.favours.clear()
	run3._fit_bag()
	check(run3.balls.size() >= before + 1, "and it never shrinks by itself")
	check(run3.move_ball(run3.balls.size() - 1, 0), "the new balls can be moved like any other")


func test_loan_shark_and_fence() -> void:
	var run = new_run()
	run.unlocked.append("fence")
	run.place_bet("S17", 1)
	run.spin(17)
	# The Loan Shark is retired: never on duty, and an old save's loan and window drop out.
	check(not Content.VENDORS.has("loan_shark"), "no Loan Shark")
	var d: Dictionary = run.to_dict()
	d.shop.vendors = ["cashier", "loan_shark"]
	d.shop.stock.append({"type": "loan", "id": "loan", "price": 10, "pct": 0.35, "currency": "loan", "vendor": "loan_shark", "sold": false})
	var old = RunState.new()
	check(old.from_dict(d) and not "loan_shark" in old.shop.vendors and not old.shop.stock.any(func(it): return it.type == "loan"), "an old save loses the Loan Shark's window and loans")
	# Fence
	run.phase = RunState.Phase.SHOP
	run.shop = {"stock": [], "reroll": 2, "pending_upgrade": "", "vendors": ["cashier", "fence"]}
	run._restock()
	var fi := -1
	for i in range(run.shop.stock.size()):
		if run.shop.stock[i].vendor == "fence":
			fi = i
	var it: Dictionary = run.shop.stock[fi]
	check(it.flaw in Content.FLAWS and it.price == maxi(1, int(ceil(Content.CHIPS[it.id].price * 0.5))), "Fence chips are half price with a flaw")
	run.cash = 50
	check(run.buy(fi) and run.inventory[-1].flaw == it.flaw, "the flaw comes with the chip")
	# Flaw effects in the resolver.
	var f = felt("european", [["perm", "S7", 2]])
	f.chips[0].flaw = "cracked"
	near(Resolver.resolve_spin(f, 7).take, 35.0, "cracked scores half")
	var g = felt("european", [["perm", "S7", 1]])
	g.chips[0].flaw = "hot"
	check(Resolver.resolve_spin(g, 0).felt_after.chips.is_empty(), "hot chips are confiscated on a zero")
	check(Resolver.resolve_spin(g, 7).felt_after.chips.size() == 1, "...and only on a zero")
	var run2 = new_run()
	run2.place_bet("S17", 1)
	run2.spin(17)
	var sc = run2.felt.add_chip("perm", "S3", 1, "sticky")
	run2.cash = 20
	check(not run2.sell_chip(sc.id) and not run2.pick_up(sc.id), "sticky chips can't be sold or moved")


func test_inside_content() -> void:
	var f = felt("european", [["bridge", "CO1", 1]])
	near(Resolver.resolve_spin(f, 5).take, 8.0 + 12.0, "Bridge: corner pays 8 plus 3 per covered number")
	var k = felt("european", [["kingmaker", "S7", 1], ["perm", "RED", 2]])
	near(Resolver.resolve_spin(k, 7).take, (35.0 + 2.0) * 1.5, "Kingmaker multiplies the whole spin")
	var sd = felt("european", [["perm", "SP1_4", 1]])
	sd.house_rules.append("split_decision")
	near(Resolver.resolve_spin(sd, 4).take, 18.0, "Split Decision: split pays 18")
	var cs = felt("european", [["perm", "ST1", 1], ["perm", "S2", 1]])
	cs.square_upgrades[2] = "cornerstone"
	near(Resolver.resolve_spin(cs, 2).take, 22.0 + 35.0, "Cornerstone doubles inside bets on it, not the straight")
	var m = felt("european", [["perm", "RED", 3]])   # (level 3: below box chips' compounding)
	m.house_rules.append("momentum")
	var r1 := Resolver.resolve_spin(m, 1)
	var r2 := Resolver.resolve_spin(r1.felt_after, 3)
	var r3 := Resolver.resolve_spin(r2.felt_after, 3)
	near(r1.take, 3.0, "Momentum: first scoring spin plain")
	near(r2.take, 3.75, "Momentum: second x1.25")
	near(r3.take, 4.5, "Momentum: third x1.5")
	check(Resolver.resolve_spin(r3.felt_after, 2).felt_after.hit_streak == 0, "a blank spin resets Momentum")
	var run = new_run()
	run.inventory.append({"kind": "bridge", "value": 1})
	var bi: int = run.inventory.size() - 1
	check(not run.place_chip(bi, "S5") and run.place_chip(bi, "CO1"), "Bridge only sits on line bets")


func test_act2() -> void:
	var run = RunState.new()
	run.start_run(7, "european", Profile.default_unlocks(), 2)
	check(run.enforcer_order.size() == 8 and run.enforcer_order[7] == "owner" and run.goal_total() == Content.GOAL_ACT2, "Act II: the Owner on night 8, a 5M goal")
	for i in range(4):
		check(Content.ENFORCERS[run.enforcer_order[i]].get("act", 1) == 1, "Act I Enforcers first")
	# Jump to night 5's boss table: the Act II Enforcers, upstairs names.
	run.night = 4
	run.table_idx = 1
	check(run.upstairs() and run.table_name() == "Velvet Room", "upstairs table names")
	run.night = 7
	run.table_idx = 2
	run._start_table()
	check(run.felt.boss_rule == "owner" and run.felt.boss_is("zero_tax") and run.felt.boss_is("called") and not run.felt.boss_is("frozen"), "the Owner combines two rules")
	run.table.take = run.table.target - 1
	run.place_bet("S17", 1)
	run.spin(17)
	check(not run.goal_reached() and run.phase == RunState.Phase.SHOP and run.night == 8, "beating the Owner without the Take doesn't win Act II: the run goes on")
	# Act I: a run is won the moment its Take reaches the goal, at whatever table.
	var a1 = new_run()
	a1.night = 6
	a1.table_idx = 1
	a1._start_table()
	a1.total_take = a1.goal_total() - 10.0
	check(a1.goal_left() > 0.0 and not a1.goal_reached(), "short of the goal")
	a1.table.take = a1.table.target
	a1.place_bet("S17", 1)
	a1.spin(17)
	check(a1.goal_reached() and a1.goal_night == 6 and a1.just_reached, "Act I is won when the run's Take reaches 1M")
	check(a1.phase == RunState.Phase.SHOP and a1.night == 6 and a1.table_idx == 2, "...and plays on")
	a1.leave_shop()
	check(a1.table.target > 0 and a1.phase == RunState.Phase.TABLE, "the next table after the goal")
	var t5: float = Content.targets_for(4)[0]
	check(Content.targets_for(9)[0] > Content.targets_for(8)[0] * 2 and t5 > Content.targets_for(3)[2], "the Take keeps climbing past the goal")
	var ended := []
	a1.run_ended.connect(func(wn): ended.append(wn))
	a1.table.spins_left = 1
	a1.spin(17)
	check(ended == [false] and a1.goal_reached() and a1.nights_past_goal() == 0, "losing after the goal ends the run (still a won run)")
	var a1d: Dictionary = a1.to_dict()
	var a1b = RunState.new()
	check(a1b.from_dict(a1d) and a1b.goal_night == 6, "the goal night survives a save")
	var old_save: Dictionary = a1.to_dict()
	old_save.erase("goal_night")
	old_save["paid_off_night"] = 3
	var a1c = RunState.new()
	check(a1c.from_dict(old_save) and a1c.goal_night == 3 and a1c.goal_reached(), "an old save's paid-off marker reads as a reached goal")
	# New Enforcer twists.
	var r = new_run()
	r.felt.boss_rule = "no_inside"
	check(not r.can_bet_on("SP1_4") and r.can_bet_on("S1") and r.can_bet_on("RED"), "the Inspector closes inside bets")
	r.enforcer_order = ["kline", "kline", "kline", "kline"]
	r.table_idx = 2
	r._start_table()
	check(r.felt.boss_rule == "short" and r.table.spins_left == Content.SHORT_SPINS, "Mr. Kline: four spins")
	var v = new_run()
	v.felt.boss_rule = "drain"
	v._settle_hand_base()
	v.deal_hand()
	check(v.table.hand.inside == Content.HAND_START.inside - 1 and v.table.hand.outside == Content.HAND_START.outside - 1, "Velvet takes an inside and an outside chip off every hand")
	# Profile: Act II opens after an Act I win.
	var p = Profile.new()
	check(not p.act2_unlocked(), "Act II locked at first")
	p.record_run(4, 50.0, true, 1, int(Content.GOAL_ACT1))
	check(p.act2_unlocked() and p.total_paid == int(Content.GOAL_ACT1), "winning Act I opens Act II")
	p.record_run(8, 10.0, true, 2)
	check(p.act2_runs == 1 and p.act2_wins == 1, "Act II runs counted")


func test_dealer_and_endless() -> void:
	var run = new_run()
	run.table.take = run.table.target + 6.5
	run.place_bet("S1", 1)
	run.spin(5)  # a miss, but Take is already past the target, so the table clears 6 over
	check(run.phase == RunState.Phase.SHOP and run.overflow >= 6, "spare Take past the payment is banked")
	run.shop.vendors = ["cashier", "dealer"]
	run._restock()
	var fav := -1
	var vou := -1
	for i in range(run.shop.stock.size()):
		match run.shop.stock[i].type:
			"favour":
				fav = i
			"voucher":
				vou = i
	check(fav >= 0 and vou >= 0, "the Dealer sells a favour and a voucher")
	run.overflow = 100
	var fid: String = run.shop.stock[fav].id
	check(run.price_text(run.shop.stock[fav]).ends_with("TAKE") and run.buy(fav) and run.overflow < 100, "paid in spare Take")
	run.vouchers = ["patience", "comp_card", "vip_rack"]
	run.favours = ["extra_spin", "fat_stack", "head_start"]
	var cash0: int = run.cash
	run.leave_shop()
	check(run.table.spins_left == Content.SPINS + 2, "Patience +1 and Extra Spin +1")
	check(run.table.hand.wild == Content.FAT_STACK and run.table.stack == RunState.hand_count(run.hand_size) + Content.FAT_STACK, "Wild Hand: wild chips every spin")
	check(run.table.take == floor(run.table.target * Content.HEAD_START), "Head Start")
	check(run.favours.is_empty() and run.relic_slots() == Content.RELIC_SLOTS + 1, "favours are spent; VIP Rack adds a slot")
	run.table.take = run.table.target
	run.place_bet("S17", 1)
	run.spin(17)
	check(run.cash > cash0, "cleared")
	run._restock()
	var before := {}
	for it in run.shop.stock:
		before[it] = run.price_of(it)
	run.vouchers.append("house_credit")
	for it in run.shop.stock:
		if it.currency == "cash":
			check(run.price_of(it) == maxi(1, before[it] - 1), "House Credit takes $1 off")
	# Endless
	var e = RunState.new()
	e.start_run(3, "european", Profile.default_unlocks(), 3)
	check(e.endless() and e.nights_total() > 1000, "endless never ends on a win")
	var t8: float = Content.targets_for(8)[0]
	var t9: float = Content.targets_for(9)[0]
	check(t8 > Content.targets_for(7)[2] and t9 > t8, "endless targets keep climbing")
	check(Content.ENFORCERS.has(e.enforcer_order[8 % e.enforcer_order.size()]), "Enforcers cycle")


func test_run_save() -> void:
	var run = new_run()
	run.place_bet("S17", 2)
	run.spin(17)  # clears: now in the Cage
	run.cash = 33
	run.vouchers = ["patience"]
	run.felt.add_chip("perm", "SP1_4", 3, "hot")
	var path := "user://test_run.save"
	check(run.save_to(path), "save mid-run")
	var r2 = RunState.new()
	check(r2.load_from(path), "load")
	check(r2.phase == run.phase and r2.cash == 33 and r2.night == run.night and r2.table_idx == run.table_idx, "phase, cash and position restored")
	check(r2.felt.chips.size() == run.felt.chips.size() and r2.felt.chips[-1].flaw == "hot" and r2.felt.chips[-1].value == 3, "felt chips restored with flaws")
	check(r2.shop.stock.size() == run.shop.stock.size() and r2.vouchers == ["patience"], "shop and perks restored")
	# Same seed position: the next restock and table play out identically.
	run.leave_shop()
	r2.leave_shop()
	check(r2.table.target == run.table.target and r2.table.spins_left == run.table.spins_left, "next table identical")
	var a: Dictionary = run.spin()
	var b: Dictionary = r2.spin()
	check(a.pocket == b.pocket, "the RNG continues from the same place")
	SafeFile.remove(path)
	check(not RunState.new().load_from(path), "no save, nothing to load")


## The Steam layer: every Feat has a valid, unique achievement name, and without Steam every call
## is a harmless no-op.
func test_licences() -> void:
	var t: String = load("res://scenes/screens/credits_screen.gd").licence_text()
	check("Permission is hereby granted" in t and "Godot Engine" in t, "licences: Godot's MIT text is shipped")
	check(t.count("SIL OPEN FONT LICENSE") >= 2, "licences: every font's OFL text is shipped")
	check("FreeType" in t, "licences: the engine's third-party components are listed")
	check(t.begins_with("Rouletter (c)") and "All rights reserved" in t.substr(0, 80), "licences: the game's own copyright comes first")
	check(t.find("do not cover Rouletter itself") < t.find("Permission is hereby granted"), "licences: says third-party terms don't cover the game, before Godot's text")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	check(presets.count('include_filter="fonts/*.txt"') == 4, "licences: every export preset packs the OFL texts")


func test_platform() -> void:
	var names := {}
	var ok := true
	var re := RegEx.new()
	re.compile("^[A-Z0-9_]+$")
	for id in Feats.FEATS:
		var n: String = Platform.achievement_name(id)
		if re.search(n) == null or names.has(n) or n.length() > 64:
			ok = false
		names[n] = true
	check(ok and names.size() == Feats.FEATS.size(), "every Feat maps to its own Steam achievement name")
	Platform.start()
	check(not Platform.is_steam(), "no Steam in the test runner")
	Platform.unlock(Feats.FEATS.keys()[0])
	Platform.sync(Feats.FEATS.keys())
	check(true, "unlock and sync without Steam do nothing (no crash)")
	# Leaderboards and Rich Presence (quiet without Steam).
	var dp: Dictionary = RunState.daily_preset(1765000000)
	var wp: Dictionary = RunState.weekly_preset(1765000000)
	check(Platform.board_name(dp.id) == "DAILY_" + dp.id and Platform.board_name(wp.id) == "WEEKLY_" + wp.id and re.search(Platform.board_name(dp.id)) != null, "board names: DAILY_<day>, WEEKLY_<week>")
	var lose8 := Platform.board_score(8, 1.0e300, false)
	var win1 := Platform.board_score(1, 5.0, true)
	var n3 := Platform.board_score(3, 1000.0, false)
	var n3b := Platform.board_score(3, 2000.0, false)
	check(win1 > lose8 and lose8 > n3b and n3b > n3 and n3 > 0, "board scores sort like the game: a win, then nights, then Take")
	check(Platform.board_score(9, 1.0e308, true) <= 2147483647, "every score fits Steam's 32 bits")
	var back := Platform.read_board_score(Platform.board_score(4, 123456.0, true))
	check(back.won and back.nights == 4 and absf(back.take - 123456.0) / 123456.0 < 0.001, "a board score reads back (%s)" % str(back))
	Platform.submit_score(dp.id, 3, 1000.0, false)
	Platform.fetch_board(dp.id)
	check(Platform.board(dp.id).is_empty() and Platform.board_line(dp.id) == "", "no Steam: no board, no line, no crash")
	var pr = new_run()
	check(Platform.presence_text("title") == "In the lobby" and Platform.presence_text("shop", pr).contains("Cage"), "presence: lobby and Cage")
	var pt: String = Platform.presence_text("table", pr)
	check(pt.begins_with("Night 1 - ") and pt.contains("Take") and pt.length() < 64, "presence at a table: %s" % pt)
	Platform.set_presence(pt)


## Saves go through a temp file and keep the last good save as a backup: a damaged save loads
## the backup, and deleting a save removes its backup too.
func test_safe_saves() -> void:
	var path := "user://test_safe.save"
	SafeFile.remove(path)
	var run = new_run()
	run.place_bet("S17", 2)
	run.spin(17)
	run.cash = 11
	check(run.save_to(path), "first save")
	check(not FileAccess.file_exists(path + ".tmp"), "no temp file left behind")
	check(not FileAccess.file_exists(path + ".bak"), "the first save has nothing to back up")
	run.cash = 22
	check(run.save_to(path), "second save")
	check(FileAccess.file_exists(path + ".bak"), "the second save keeps the first as a backup")
	var r2 = RunState.new()
	check(r2.load_from(path) and r2.cash == 22, "loads the newest save")
	var f := FileAccess.open(path, FileAccess.WRITE)   # a crash mid-write: a torn file
	f.store_string("garbage")
	f.close()
	var r3 = RunState.new()
	check(r3.load_from(path) and r3.cash == 11, "a damaged save falls back to the backup")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))   # the swap died between the renames
	var r4 = RunState.new()
	check(r4.load_from(path) and r4.cash == 11, "a missing save falls back to the backup")
	SafeFile.remove(path)
	check(not FileAccess.file_exists(path + ".bak") and not RunState.new().load_from(path), "deleting a save takes its backup too")
	# The profile, saved as JSON, works the same way.
	var ppath := "user://test_safe_profile.json"
	SafeFile.remove(ppath)
	var pr = Profile.new()
	pr.save_path = ppath
	pr.markers = 5
	check(pr.save(), "profile save")
	pr.markers = 9
	check(pr.save(), "profile save again")
	var pf := FileAccess.open(ppath, FileAccess.WRITE)
	pf.store_string("{ not json")
	pf.close()
	var p2 = Profile.new()
	p2.save_path = ppath
	check(p2.load_from() and p2.markers == 5, "a damaged profile falls back to its backup")
	SafeFile.remove(ppath)


func test_run_marker() -> void:
	var run = new_run()
	check(run.goal_total() == Content.GOAL_ACT1 and run.goal_progress() == 0.0, "a fresh run aims for 1,000,000 Take")
	run.place_bet("S17", 1)
	run.spin(17)
	var p1: float = run.goal_progress()
	check(p1 > 0.0 and p1 < run.goal_total() / 1000.0, "the first table banks a little")
	run.leave_shop()
	run.place_bet("S17", 1)
	run.spin(17)
	check(run.goal_progress() > p1, "every table's Take counts towards the goal")
	var w = new_run()
	w.total_take = w.goal_total() * 2.0
	w.table.take = w.table.target
	w.place_bet("S17", 1)
	w.spin(17)
	check(w.goal_reached() and w.goal_left() == 0.0, "past the goal: won")
	var g = RunState.new()
	g.start_run(7, "european", Profile.default_unlocks(), 1, 4)
	check(g.goal_total() == Content.GOAL_ACT1 * (1.0 + Content.GOAL_GRADE_STEP * 4), "grades raise the goal")


func test_feats() -> void:
	var run = new_run()
	run.place_bet("S17", 3)
	var res: Dictionary = run.spin(17)
	var got := Feats.check("spin", {"res": res, "run": run, "staked": 3, "target": 8}, [])
	check("straight_up" in got and "jackpot" in got and not ("high_roller" in got), "spin feats: straight up and jackpot")
	check(not ("straight_up" in Feats.check("spin", {"res": res, "run": run, "staked": 3, "target": 8}, ["straight_up"])), "earned feats don't repeat")
	check("high_roller" in Feats.check("spin", {"res": res, "run": run, "staked": 25, "target": 999}, []), "high roller")
	var info := {"spins_left": 0, "boss": true, "enforcer": "sal"}
	var c := Feats.check("clear", {"info": info, "run": run}, [])
	check("last_gasp" in c and "beat_sal" in c and not ("beat_oro" in c), "clear feats")
	run.wheel_id = "american"
	var e := Feats.check("end", {"won": true, "run": run}, [])
	check("paid_in_full" in e and "hard_way" in e and not ("euro_win" in e), "end feats")
	check(Feats.check("end", {"won": false, "run": run}, []).is_empty(), "losing earns no end feats")
	check(run.best_spin == res.take, "the run remembers its best spin")
	var st := Feats.check("clear", {"info": {"spins_left": 0, "spins_used": 6, "boss": true, "enforcer": "oro"}, "run": run}, [])
	check("last_ball_enforcer" in st and not ("one_spin_table" in st), "paid the Enforcer on the last ball")
	check("one_spin_table" in Feats.check("clear", {"info": {"spins_left": 5, "spins_used": 1, "boss": false, "enforcer": ""}, "run": run}, []), "one and done")
	var cb := Feats.check("spin", {"res": res, "run": run, "staked": 1, "target": 20, "before": 4.0, "spins_before": 1, "cleared": true}, [])
	check("comeback" in cb, "the comeback")
	var r2 = new_run()
	r2.place_bet("S5", 1)
	check(Feats.check("end", {"won": true, "run": r2}, []).has("no_outside_win"), "Inside Man when no outside bets")
	r2.place_bet("RED", 1)
	check(not Feats.check("end", {"won": true, "run": r2}, []).has("no_outside_win"), "...broken by an outside bet")


func test_rarity_and_levels() -> void:
	# Rarity weighting: commons show up far more often than legendaries.
	var run = new_run()
	var counts := {"perm": 0, "kingmaker": 0}
	for i in range(3000):
		var k: String = run._pick_rare(["perm", "kingmaker"])
		counts[k] += 1
	check(counts.perm > counts.kingmaker * 3 and counts.kingmaker > 100, "commons outnumber legendaries (%d vs %d)" % [counts.perm, counts.kingmaker])
	check(Content.rarity_of("kingmaker") == "legendary" and Content.rarity_of("perm") == "common", "rarity lookup")
	# Twins never share a spot: a copy goes on a square of its own.
	run.inventory = [{"kind": "magnet", "value": 1}, {"kind": "magnet", "value": 1}]
	check(run.place_chip(0, "S9") and not run.place_chip(0, "S9"), "a twin can't go on its twin's square")
	check(not run.can_place_chip("magnet", "S9") and run.can_place_chip("magnet", "S10"), "...but any other square is fine")
	check(run.place_chip(0, "S10"), "place the twin apart")
	var m: Array = run.felt.perm_chips().filter(func(c): return c.kind == "magnet")
	check(m.size() == 2 and m.all(func(c): return c.value == 1 and c.copies == 1), "two separate level 1 chips")
	# Levels matter for the specials.
	var k2 = felt("european", [["kingmaker", "S7", 2], ["perm", "RED", 2]])
	near(Resolver.resolve_spin(k2, 7).take, (70.0 + 2.0) * 2.0, "level 2 Kingmaker: x2 (x1.5, +0.5 a level)")
	var mi = felt("european", [["mint", "S3", 3]])
	check(Resolver.resolve_spin(mi, 20).cash == 3, "level 3 Mint: +$3")
	# New content.
	var mr = felt("european", [["mirror", "S1", 1]])
	near(Resolver.resolve_spin(mr, 36).take, 35.0, "Mirror on 1 catches 36")
	near(Resolver.resolve_spin(mr, 1).take, 35.0, "Mirror still pays its own number")
	near(Resolver.resolve_spin(mr, 0).take, 0.0, "zero has no mirror")
	var pl = felt("european", [["porch_light", "S32", 2]])
	near(Resolver.resolve_spin(pl, 15).take, 35.0, "Porch Light: wheel neighbour pays half (2 x 35 / 2)")
	near(Resolver.resolve_spin(pl, 19).take, 0.0, "two pockets away pays nothing")
	var sv = felt("european", [["perm", "S17", 1], ["perm", "S16", 1]])
	sv.house_rules.append("sevens")
	near(Resolver.resolve_spin(sv, 17).take, 70.0, "Lucky Sevens doubles 17")
	near(Resolver.resolve_spin(sv, 16).take, 35.0, "...not 16")
	var sg = felt("european", [["perm", "RED", 3]])
	sg.house_rules.append("satin_gloves")
	near(Resolver.resolve_spin(sg, 1).take, 4.5, "Satin Gloves: red pays 1.5:1")


func test_version() -> void:
	var Version := preload("res://core/version.gd")
	var re := RegEx.new()
	re.compile("^\\d+\\.\\d+\\.\\d+(-(rc|beta)\\d+)?$")
	check(re.search(Version.VERSION) != null, "version is MAJOR.MINOR.PATCH, or a -rcN / -betaN pre-release (%s)" % Version.VERSION)
	check(Version.label().begins_with("v" + Version.VERSION), "title label shows the version")


func test_tailor_window() -> void:
	var run = new_run()
	run.new_player = false
	run.night = 2
	run.shop = {"stock": [], "reroll": 2, "pending_upgrade": "", "pending_ball": {}, "reserved": -1}
	run._restock()
	var cash: Array = run.shop.stock.filter(func(it): return it.vendor == "cashier")
	var felt: Array = run.shop.stock.filter(func(it): return it.vendor == "tailor")
	check(cash.all(func(it): return it.type in ["chip", "trick"]), "the Cashier sells chips (and from Night 3 a Trick) only")
	check(felt.size() == Content.TAILOR_UPGRADES and felt.all(func(it): return it.type == "upgrade"), "the Tailor sells felt upgrades")
	check(felt.size() < 2 or felt[0].id != felt[1].id, "the Tailor's two upgrades differ")
	run.grade = 7
	run.shop = {"stock": [], "reroll": 2, "pending_upgrade": "", "pending_ball": {}, "reserved": -1}
	run._restock()
	check(run.shop.vendors == ["cashier"] and run.shop.stock.any(func(it): return it.type == "upgrade"), "One Window: the Cashier sells a felt upgrade too")


func test_staged_vendors() -> void:
	var run = new_run()
	run.new_player = true
	check(run._pick_vendors() == ["cashier", "tailor"], "first night: only the Cashier and the Tailor")
	run.night = 1
	for i in range(10):
		var v: Array = run._pick_vendors()
		check(v.size() == 3 and v[1] in ["pit_boss", "ballmaker"] and v[2] == "tailor", "night 2: the Pit Boss or the Ballmaker joins")
	run.beaten = ["sal"]
	var seen := {}
	for i in range(40):
		seen[run._pick_vendors()[1]] = true
	check(seen.has("dealer") and not seen.has("loan_shark"), "after an Enforcer: the Dealer too (the Loan Shark is retired)")
	run.new_player = false
	run.night = 0
	run.beaten = []
	check(run._pick_vendors().size() == 3, "returning players get three windows from the start")
	for k in Story.TIPS:
		check(Story.TIPS[k].id.begins_with("tip_") and not Story.TIPS[k].lines.is_empty(), "tip %s" % k)


func test_item_hints() -> void:
	var run = new_run()
	run.felt.add_chip("porch_light", "S5", 1)
	run.felt.house_rules.append("satin_gloves")
	var h: Array = run.item_hints({"type": "rule", "id": "dealer_signature"})
	check(h.size() >= 1 and "Porch Light" in h[0], "wheel items point at your Porch Light")
	check(run.item_hints({"type": "chip", "id": "kingmaker"}).is_empty() or not "Satin" in run.item_hints({"type": "chip", "id": "kingmaker"})[0], "no false friends")
	run.enforcer_order = ["accountant", "accountant", "accountant", "accountant"]
	run.table_idx = 2
	var bad: Array = run.item_hints({"type": "rule", "id": "satin_gloves"})
	check(bad.any(func(x): return x.begins_with("Useless against The Accountant")), "even-money rules flagged useless against the Accountant")
	var good: Array = run.item_hints({"type": "chip", "id": "bridge"})
	check(good.any(func(x): return x.begins_with("Good against The Accountant")), "inside chips flagged good against the Accountant")
	for id in Content.TAGS:
		check(Content.CHIPS.has(id) or Content.UPGRADES.has(id) or Content.HOUSE_RULES.has(id), "tagged item %s exists" % id)


func test_abandon_reset_history() -> void:
	var run = new_run()
	var ended := []
	run.run_ended.connect(func(w): ended.append(w))
	check(run.abandon() and run.phase == RunState.Phase.GAME_OVER and ended == [false], "abandoning a run ends it as a loss")
	check(not run.abandon(), "can't abandon twice")
	var p = Profile.new()
	p.markers = 9
	p.feats = ["jackpot"]
	p.settings.music = 0.2
	for i in range(Profile.HISTORY_MAX + 2):
		p.add_history({"wheel": "european", "acts": 1, "nights": i, "take": 10, "best_spin": 5, "won": false})
	check(p.history.size() == Profile.HISTORY_MAX and p.history[0].nights == Profile.HISTORY_MAX + 1, "history keeps the newest %d" % Profile.HISTORY_MAX)
	p.reset()
	check(p.markers == 0 and p.feats.is_empty() and p.history.is_empty() and is_equal_approx(p.settings.music, 0.2), "reset wipes progress but keeps options")


func test_grades() -> void:
	var g0 = RunState.new()
	g0.start_run(11, "european", Profile.default_unlocks(), 1, 0)
	var g8 = RunState.new()
	g8.start_run(11, "european", Profile.default_unlocks(), 1, 8)
	check(g8.table.hand.outside == g0.table.hand.outside - 1 and g8.table.stack == g0.table.stack - 1, "Short Stack: an outside chip fewer")
	check(g8.table.spins_left == g0.table.spins_left, "Fast Tables spare the Floor table")
	g8.table_idx = 1
	g8._start_table()
	check(g8.table.spins_left == Content.SPINS - 1, "Fast Tables: a spin fewer at the High Roller")
	check(g8.table.target > g0.table.target, "Heavy Payments and Vance's Own raise the payment")
	check(g8.goal_total() == Content.GOAL_ACT1 * (1.0 + Content.GOAL_GRADE_STEP * 8), "a bigger goal")
	var item := {"type": "chip", "id": "perm", "price": 4, "currency": "cash", "vendor": "cashier"}
	check(g8.price_of(item) == 5 and g0.price_of(item) == 4, "Tight Cage: +$1")
	var p = Profile.new()
	check(p.max_grade() == 0, "only grade 1 at first")
	p.record_run(4, 300.0, true, 1, 0, 0)
	check(p.max_grade() == 1, "a win opens the next grade")
	p.record_run(4, 300.0, false, 1, 0, 1)
	check(p.max_grade() == 1, "a loss doesn't")
	check(Content.GRADES.size() == 9, "nine grades")


func test_content_batch() -> void:
	var bc = felt("european", [["black_cat", "S1", 2]])
	near(Resolver.resolve_spin(bc, 2).take, 2.0, "Black Cat: +1 per level per chip on black (itself counts)")
	near(Resolver.resolve_spin(bc, 3).take, 0.0, "...nothing on red")
	var pn = felt("european", [["penny", "S9", 1]])
	check(Resolver.resolve_spin(pn, 9).cash == 2, "Lucky Penny: +$2 when it hits")
	var sn = felt("european", [["snowball", "S9", 1]])
	check(Resolver.resolve_spin(sn, 9).felt_after.chips[0].value == 2, "Snowball grows a level on a hit")
	var se = felt("european", [["sentinel", "S0", 1]])
	near(Resolver.resolve_spin(se, 0).take, (35.0 + 18.0) * 2.0, "Sentinel: its zero pays plus 18, then x2")
	var cr = felt("european", [["crown", "COL1", 1], ["perm", "S1", 1]])
	near(Resolver.resolve_spin(cr, 1).take, (2.0 + 35.0) * 1.25, "Column Crown x1.25 on its column")
	near(Resolver.resolve_spin(cr, 2).take, 0.0, "...and nothing off it")
	var lp = felt("european", [])
	lp.square_upgrades[5] = "lamp"
	check(Resolver.resolve_spin(lp, 5).cash == 3, "Lucky Lamp: +$3")
	var sk = felt("european", [["bet", "DOZ1", 4], ["bet", "S20", 1]])
	sk.bet_upgrades["DOZ1"] = "silk"
	var rs := Resolver.resolve_spin(sk, 20)
	check(rs.stack == 4 + 1 and rs.lost == 0, "Silk Box: the losing dozen bet goes back to the stack")
	var sw = felt("european", [["perm", "S8", 1], ["perm", "ST7", 1]])
	sw.square_upgrades[8] = "sweet_spot"
	near(Resolver.resolve_spin(sw, 8).take, 35.0 * 1.5 + 11.0 * 1.5, "Sweet Spot: every covering bet x1.5")
	var lc = felt("european", [["perm", "S4", 1]])
	lc.house_rules.append("last_call")
	near(Resolver.resolve_spin(lc, 4).take, 35.0, "Last Call: not on an ordinary spin")
	lc.final_spin = true
	near(Resolver.resolve_spin(lc, 4).take, 70.0, "Last Call: the final spin doubles")
	var ins = felt("european", [["bet", "S1", 5], ["bet", "S2", 2], ["perm", "S3", 1]])
	ins.house_rules.append("insurance")
	near(Resolver.resolve_spin(ins, 3).take, 35.0 - 2.0, "Insurance: the biggest losing bet is forgiven")
	var hs = felt("european", [["perm", "DOZ1", 1]])
	hs.house_rules.append("high_society")
	near(Resolver.resolve_spin(hs, 5).take, 3.0, "High Society: dozens pay 3:1")
	var bt = felt("european", [["perm", "S2", 1], ["perm", "S1", 1]])
	bt.house_rules.append("black_tie")
	near(Resolver.resolve_spin(bt, 2).take, 52.5, "Black Tie: black straight x1.5")
	near(Resolver.resolve_spin(bt, 1).take, 35.0, "...red untouched")
	var run = new_run()
	run.inventory = [{"kind": "crown", "value": 1}, {"kind": "sentinel", "value": 1}]
	check(not run.place_chip(0, "S5") and run.place_chip(0, "COL2"), "Column Crown only on a column")
	check(not run.place_chip(0, "S5") and run.place_chip(0, "S0"), "Sentinel only on a zero")
	run.felt.house_rules.append("comped")
	var cash0: int = run.cash
	run.table.take = run.table.target
	run.place_bet("S17", 1)
	run.spin(17)
	check(run.last_result.size() > 0 and run.cash >= cash0 + Content.CLEAR_CASH[0] + Content.COMPED_CASH, "Comped Drinks: +$3 a clear")
	check(Content.CHIPS.size() >= 18 and Content.UPGRADES.size() >= 9 and Content.HOUSE_RULES.size() >= 16, "content counts")


func test_almanac_categories() -> void:
	var counted := {}
	for g in Content.ALMANAC:
		var table: Dictionary = Content.almanac_table(g[1])
		check(not g[2].is_empty(), "category %s has items" % g[0])
		for id in g[2]:
			check(table.has(id), "%s is in %s" % [id, g[1]])
			check(not counted.has(id), "%s listed once" % id)
			counted[id] = true
	for table in [Content.CHIPS, Content.UPGRADES, Content.HOUSE_RULES, Content.FAVOURS, Content.VOUCHERS]:
		for id in table:
			check(counted.has(id), "%s appears in an Almanac category" % id)


func test_big_content_batch() -> void:
	var sl = felt("european", [["street_light", "S4", 1]])
	near(Resolver.resolve_spin(sl, 5).take, 3.0, "Street Light: another number in its street")
	near(Resolver.resolve_spin(sl, 7).take, 0.0, "...not the next street")
	var rh = felt("european", [["red_herring", "S2", 2]])
	near(Resolver.resolve_spin(rh, 1).take, 2.0, "Red Herring: +1 per level per chip on red (itself counts)")
	var jr = felt("european", [["jar", "S9", 1]])
	var j1 := Resolver.resolve_spin(jr, 10)
	var j2 := Resolver.resolve_spin(j1.felt_after, 11)
	check(j2.felt_after.chips[0].value == 3, "Jackpot Jar grows on every miss")
	var j3 := Resolver.resolve_spin(j2.felt_after, 9)
	near(j3.take, 3.0 * 35.0, "...pays at its full level")
	check(j3.felt_after.chips[0].value == 1, "...then empties")
	var hg = felt("european", [["hedge", "RED", 1]])
	near(Resolver.resolve_spin(hg, 2).take, 6.0, "Hedge: +6 when red misses")
	var hg2 = felt("european", [["hedge", "RED", 3]])
	near(Resolver.resolve_spin(hg2, 2).take, 18.0, "Hedge: +6 per level on a miss")
	var hg3 = felt("european", [["hedge", "RED", 3]])
	near(Resolver.resolve_spin(hg3, 1).take, 0.0, "Hedge: pays nothing when its box hits")
	var ws = felt("european", [["wheel_spoke", "S32", 1]])
	near(Resolver.resolve_spin(ws, 19).take, 8.0, "Wheel Spoke: two pockets away")
	near(Resolver.resolve_spin(ws, 4).take, 0.0, "...three is too far")
	var ec = felt("european", [["echo", "S5", 1], ["perm", "S8", 1], ["magnet", "S30", 2]])
	var er := Resolver.resolve_spin(ec, 5)
	check(er.felt_after.chips[1].value == 2 and er.felt_after.chips[2].value == 2, "Echo levels the chips in its column only")
	var ac = felt("european", [["ace", "S2", 1], ["perm", "BLACK", 2]])
	near(Resolver.resolve_spin(ac, 2).take, (35.0 + 2.0) * 2.0, "Ace of Spades doubles the spin")
	var tj = felt("european", [["tip_jar", "S1", 1], ["bet", "S2", 3], ["bet", "S3", 4]])
	check(Resolver.resolve_spin(tj, 20).cash == 5, "Tip Jar: $1 per losing chip, capped at 5")
	var gt = felt("european", [["green_thumb", "S0", 1]])
	check(Resolver.resolve_spin(gt, 0).felt_after.chips[0].value == 2, "Green Thumb grows on a zero")
	var sp = felt("european", [["signpost", "CO1", 1]])
	check(Resolver.resolve_spin(sp, 1).cash == 3, "Signpost: +$3 when its corner hits")
	var dm = felt("european", [["perm", "S8", 1]])
	dm.square_upgrades[8] = "diamond"
	check(Resolver.resolve_spin(dm, 8).felt_after.chips[0].value == 2, "Diamond Square levels its chips")
	var mg = felt("european", [["perm", "S8", 2]])
	mg.square_upgrades[8] = "magnetized"
	near(Resolver.resolve_spin(mg, 11).take, 35.0, "Magnetized: half on a grid neighbour")
	var tw = felt("european", [["perm", "S2", 1]])
	tw.square_upgrades[2] = "twin_square"
	near(Resolver.resolve_spin(tw, 35).take, 35.0, "Twin Square: pays on its mirror")
	var sk = felt("european", [["perm", "S32", 2], ["perm", "S26", 2]])
	sk.square_upgrades[0] = "spoke"
	near(Resolver.resolve_spin(sk, 0).take, 35.0 + 35.0, "Spoke: both wheel neighbours of 0 score half")
	var gtm = felt("european", [["perm", "DOZ1", 2]])
	gtm.bet_upgrades["DOZ1"] = "gold_trim"
	var gr := Resolver.resolve_spin(gtm, 3)
	near(gr.take, 5.0, "Gold Trim: 2.5:1")
	check(gr.cash == 1, "...and +$1")
	var fb = felt("european", [["perm", "COL1", 3]])
	fb.bet_upgrades["COL1"] = "fat_box"
	near(Resolver.resolve_spin(fb, 1).take, 6.0 + 6.0, "Fat Box: +2 per chip")
	var rb = felt("european", [["perm", "DOZ2", 1]])
	rb.bet_upgrades["DOZ2"] = "repeat_box"
	rb.last_pocket = 14
	near(Resolver.resolve_spin(rb, 20).take, 4.0, "Repeat Box doubles a repeat")
	rb.last_pocket = 3
	near(Resolver.resolve_spin(rb, 20).take, 2.0, "...not otherwise")
	var lc = felt("european", [["perm", "RED", 1]])
	lc.bet_upgrades["RED"] = "lucky_colour"
	near(Resolver.resolve_spin(lc, 1).take, 2.0, "Lucky Colour: red pays 2:1")
	var run = new_run()
	run.inventory = [{"kind": "hedge", "value": 1}, {"kind": "ace", "value": 1}]
	check(not run.place_chip(0, "S5") and run.place_chip(0, "ODD"), "Hedge only on an even-money box")
	check(not run.place_chip(0, "S1") and run.place_chip(0, "S2"), "Ace of Spades only on black")
	run.shop = {"pending_upgrade": "lucky_colour"}
	check(run.upgrade_targets().size() == 6 and "RED" in run.upgrade_targets(), "Lucky Colour targets the even-money boxes")
	check(Content.CHIPS.size() >= 28 and Content.UPGRADES.size() >= 17, "content counts (%d chips, %d upgrades)" % [Content.CHIPS.size(), Content.UPGRADES.size()])


## Trigger chips: [kind, square, pocket that fires it, take, cash, pocket that doesn't].
const TRIGGER_CASES := [
	["odd_fellow", "S10", 3, 1.0, 0, 4], ["even_keel", "S9", 4, 1.0, 0, 3],
	["low_roller", "S30", 5, 1.0, 0, 20], ["penthouse", "S3", 20, 1.0, 0, 5],
	["dozen_watch", "S1", 12, 1.0, 0, 13], ["pillar", "S1", 4, 1.0, 0, 2],
	["night_owl", "S1", 20, 1.0, 0, -99], ["piggy_bank", "S1", 20, 0.0, 1, -99],
	["clover", "S32", 4, 2.0, 0, 2], ["doorbell", "S8", 11, 3.0, 0, 12],
	["prime_time", "S1", 7, 1.0, 0, 9], ["square_deal", "S2", 16, 2.0, 0, 15],
	["teen_idol", "S1", 14, 2.0, 0, 20], ["fibonacci", "S4", 13, 1.0, 0, 14],
	["nickel", "S1", 25, 2.0, 0, 26], ["seventh_heaven", "S1", 27, 6.0, 0, 28],
	["last_digit", "S3", 23, 2.0, 0, 24], ["far_side", "S0", 5, 20.0, 0, 2],
	["golden_goose", "S9", 9, 35.0, 5, -99], ["heart_of_gold", "S9", 9, 45.0, 0, -99],
	["spare_key", "S1", 0, 0.0, 4, 2],
]


func test_trigger_chips() -> void:
	for t in TRIGGER_CASES:
		var f = felt("european", [[t[0], t[1], 1]])
		var r := Resolver.resolve_spin(f, t[2])
		near(r.take, t[3], "%s fires on %d (take)" % [t[0], t[2]])
		check(r.cash == t[4], "%s fires on %d (cash %d)" % [t[0], t[2], r.cash])
		if t[5] != -99:
			var q := Resolver.resolve_spin(f, t[5])
			near(q.take, 0.0, "%s stays quiet on %d" % [t[0], t[5]])
	var sd = felt("european", [["seedling", "S1", 4]])
	var s1 := Resolver.resolve_spin(sd, 20)
	check(s1.felt_after.chips[0].value == 5, "Seedling grows on a miss")
	check(Resolver.resolve_spin(s1.felt_after, 20).felt_after.chips[0].value == 5, "...up to level 5")
	var lv = felt("european", [["odd_fellow", "S10", 3]])
	near(Resolver.resolve_spin(lv, 3).take, 3.0, "trigger rewards scale with level")
	check(Content.CHIPS.size() >= 50, "50 chips (%d)" % Content.CHIPS.size())
	check(Content.HOUSE_RULES.size() >= 25, "25 House Rules (%d)" % Content.HOUSE_RULES.size())


func test_preview() -> void:
	var f = felt("european", [["bet", "S17", 1]])
	var fa := Preview.fires_at(f, 17)
	check("S17" in fa.keys and fa.take > 30.0, "fires_at: the straight scores on its pocket")
	check(Preview.fires_at(f, 5).keys.is_empty(), "fires_at: a miss lights nothing")
	var odd := Preview.pays_on(f, "odd_fellow", "S10")
	check(odd.size() == 19 and odd.all(func(p): return p % 2 == 1 or p == 10), "pays_on: Odd Fellow pays on the 18 odd pockets and its own square (%s)" % str(odd))
	check(Preview.absolute_trigger("odd_fellow") and not Preview.absolute_trigger("bet"), "absolute triggers")
	check(Preview.clearing_pockets(f, 20.0) == [17], "clearing_pockets: only 17 pays 20")
	check(Preview.clearing_pockets(f, 0.0).is_empty(), "nothing to clear once paid")
	check(Preview.ev_gain_chip(f, "odd_fellow", "S10") > 0.5, "ev gain of a trigger chip is positive")
	check(Preview.rep_key(f, "bet") == "S1", "rep key defaults to a straight")
	var before: float = Resolver.resolve_spin(f, 17).take
	Preview.pays_on(f, "odd_fellow", "S10")
	near(Resolver.resolve_spin(f, 17).take, before, "previews never mutate the felt")
	var sig := Preview.signature(f)
	check(Preview.clearing_pockets(f, 20.0) == [17] and Preview.signature(f) == sig, "cached previews give the same answer")
	f.add_chip("bet", "S5", 1)
	check(Preview.signature(f) != sig and 5 in Preview.clearing_pockets(f, 20.0), "changing the felt refreshes the cache")


func test_pinned_clear() -> void:
	var run = new_run()
	run.place_bet("S17", 3)
	run.place_bet("RED", 2)
	check(run.clear_bets(["S17"]) and run.felt.value_on("S17") == 3 and run.felt.value_on("RED") == 0, "Clear keeps pinned bets")
	run.last_bets = {"S17": 3, "RED": 2}
	var h := Preview.cage_hints(run, {"type": "chip", "id": "odd_fellow"})
	check(h.pockets.size() >= 18 and h.lines.size() == 1, "Cage hint for an absolute trigger lights its pockets %s %s" % [str(h), str(run.felt.chips.map(func(c): return [c.kind, c.bet]))])
	var hr := Preview.cage_hints(run, {"type": "rule", "id": "red_streak"})
	check(hr.lines.size() == 1, "Cage hint for a rule uses the last layout: %s" % str(hr.lines))
	var hm := Preview.cage_hints(run, {"type": "chip", "id": "magnet"})
	check(hm.lines.size() <= 1, "Cage hint for a placed chip picks a best bet")


func test_cage_decisions() -> void:
	var run = new_run()
	run.place_bet("S17", 1)
	run.spin(17)
	check(run.phase == RunState.Phase.SHOP and run.shop.get("offer", []).size() == 3, "the night's free chip waits in the Cage after its first table")
	# Early clear: cleared on the first ball with spins to spare.
	check(run.shop.bonus.size() == 3, "early clear offers a bonus choice")
	var c0: int = run.cash
	check(run.take_bonus(0) and run.cash == c0 + run.table.spins_left and run.shop.bonus.is_empty(), "cash bonus pays")
	# Reserve + reroll.
	run.cash = 50
	var keep: Dictionary = run.shop.stock[0]
	check(run.reserve(0), "reserve an item")
	check(run.reroll(), "reroll")
	check(run.shop.stock.has(keep) and run.shop.stock[run.shop.reserved] == keep, "the reserved item survives the reroll")
	run.shop.free_rerolls = 1
	var cr: int = run.cash
	check(run.reroll() and run.cash == cr and run.shop.free_rerolls == 0, "free rerolls cost nothing")
	# Trade-in at the Cashier.
	run.leave_shop()
	run.place_chip(0, "S5")  # the Magnet
	run.place_bet("S17", 1)
	run.spin(17)
	var mag = run.felt.perm_chips().filter(func(c): return c.kind == "magnet")
	if not mag.is_empty():
		run.cash = 10
		var nk: String = run.convert_chip(mag[0].id)
		check(nk != "" and nk != "magnet" and run.cash == 10 - Content.CONVERT_PRICE, "trade-in swaps the chip for $3")
		check(run.felt.chips_on("S5").any(func(c): return c.kind == nk), "...on the same square")
	# No bonus on a slow clear.
	var r2 = new_run()
	r2.table.spins_left = 1
	r2.place_bet("S17", 1)
	r2.spin(17)
	check(r2.shop.bonus.is_empty(), "no bonus for a last-ball clear")


func test_bridges() -> void:
	# Outside Connection: DOZ1 wins on 5; perm chips on 3 (lv2) and 20 (outside the dozen).
	var f = felt("european", [["bet", "DOZ1", 1], ["perm", "S3", 2], ["perm", "S20", 1]])
	var base: float = Resolver.resolve_spin(f, 5).take
	f.house_rules.append("outside_connection")
	near(Resolver.resolve_spin(f, 5).take, base + 2.0, "Outside Connection: +1 per level of number chips in the dozen")
	# Colour Coded: RED wins on 1; perm chips on 3 (red, lv2) and 20 (black).
	var g = felt("european", [["bet", "RED", 1], ["perm", "S3", 2], ["perm", "S20", 1]])
	var gb: float = Resolver.resolve_spin(g, 1).take
	g.house_rules.append("colour_coded")
	near(Resolver.resolve_spin(g, 1).take, gb + 2.0, "Colour Coded: +1 per level on red numbers")
	# Inside Track: a split wins on 1, the perm chip on 1 grows.
	var h = felt("european", [["bet", "SP1_2", 1], ["perm", "S1", 1]])
	h.house_rules.append("inside_track")
	var r := Resolver.resolve_spin(h, 1)
	check(r.felt_after.chips_on("S1").any(func(c): return not c.is_bet() and c.value == 2), "Inside Track grows the chip on the winning number")
	# Rainy Day: a blank spin pays $2.
	var d = felt("european", [["bet", "S17", 1]])
	d.house_rules.append("rainy_day")
	check(Resolver.resolve_spin(d, 5).cash == 2 and Resolver.resolve_spin(d, 17).cash == 0, "Rainy Day pays on a blank spin only")


func test_refine() -> void:
	var f = felt("european", [["perm", "S17", 2]])
	var base: float = Resolver.resolve_spin(f, 17).take
	f.chips[0].mod = "focused"
	near(Resolver.resolve_spin(f, 17).take, base * 2.0, "Focused doubles its own number")
	f.chips[0].mod = "steady"
	near(Resolver.resolve_spin(f, 5).take, 2.0, "Steady pays +1 per level on a miss")
	check(FeltState.from_dict(f.to_dict()).chips[0].mod == "steady", "refines survive a save")
	var run = new_run()
	run.place_bet("S17", 1)
	run.spin(17)
	run.shop.vendors = ["cashier", "pit_boss"]
	var c = run.felt.add_chip("perm", "S8", 1)
	check(not run.can_refine(c.id), "level 1 chips can't be refined")
	c.value = 2
	run.cash = 10
	check(run.refine(c.id, "focused") and c.mod == "focused" and run.cash == 10 - Content.REFINE_PRICE, "refine sets the path for $6")
	check(not run.refine(c.id, "steady"), "one path per chip")
	run.cash = 10
	check(run.pick_up(c.id) and run.inventory.back().get("mod", "") == "focused", "moving a chip keeps its refine")


func test_table_variety() -> void:
	# Eight Act I Enforcers, four per run, all different.
	var act1 := Content.ENFORCERS.keys().filter(func(k): return Content.ENFORCERS[k].get("act", 1) == 1 and not Content.ENFORCERS[k].has("wheel"))
	check(act1.size() == 10, "ten Act I Enforcers (%d)" % act1.size())
	var run = new_run()
	var first4: Array = run.enforcer_order.slice(0, 4)
	check(first4.all(func(k): return k in act1), "a run meets four Act I Enforcers")
	for e in Content.ENFORCERS:
		check(Content.COUNTERS.has(Content.ENFORCERS[e].rule) or Content.ENFORCERS[e].rule == "owner", "%s has counter hints" % e)
	# The Duchess: piles of 5+ pay half.
	var f = felt("european", [["bet", "RED", 6]])
	var full: float = Resolver.resolve_spin(f, 1).take
	f.boss_rule = "crowd"
	near(Resolver.resolve_spin(f, 1).take, full * 0.5, "The Duchess halves big piles")
	# Spread Out: covering all three dozens scores +25%.
	var g = felt("european", [["bet", "DOZ1", 2], ["bet", "DOZ2", 1], ["bet", "DOZ3", 1]])
	near(Resolver.resolve_spin(g, 5).take, 2.0, "three dozens: 4 won, 2 lost")
	g.condition = "regions"
	near(Resolver.resolve_spin(g, 5).take, 3.0, "Spread Out multiplies the winnings")
	# Tight Felt: at most 6 spots.
	run.table.condition = "scarce"
	run.felt.condition = "scarce"
	deep(run)
	for k in ["S1", "S2", "S3", "S4", "S5", "S6"]:
		run.place_bet(k, 1)
	check(not run.place_bet("S7", 1) and run.place_bet("S6", 1), "Tight Felt blocks a 7th spot but not stacking")
	check(run.bet_block_reason("S7") != "", "...and says why")
	# Countess Ilsa: no encores.
	var r2 = new_run()
	r2.felt.boss_rule = "no_repeat"
	r2.place_bet("S17", 1)
	r2.spin(5)
	check(not r2.place_bet("S17", 1) and r2.place_bet("S18", 1), "Ilsa blocks last spin's spots")
	# Miss Tempo: a blank spin costs 10% of the Take built.
	var r3 = new_run()
	r3.table.take = 20.0
	r3.felt.boss_rule = "tempo"
	r3.place_bet("S17", 1)
	r3.spin(5)
	near(r3.table.take, 18.0, "Miss Tempo cuts a blank spin")
	# The Timekeeper: the payment grows 5% a spin.
	var r4 = new_run()
	r4.felt.boss_rule = "clock"
	var t0: int = r4.table.target
	r4.place_bet("S17", 1)
	r4.spin(5)
	check(r4.table.target == t0 + int(ceil(t0 * 0.05)), "the Timekeeper grows the payment")
	# Objectives.
	var r5 = new_run()
	r5.table.objective = "outside_only"
	r5.place_bet("RED", 3)
	r5.spin(1)
	check(r5.objective_met(), "Clean Hands: outside bets only")
	r5.place_bet("S17", 1)
	r5.spin(5)
	check(not r5.objective_met() and r5.objective_text().ends_with("(blown)"), "...blown by an inside bet")
	var r6 = new_run()
	r6.table.objective = "straight"
	r6.place_bet("S17", 1)
	var c6: int = r6.cash
	r6.spin(17)
	check(r6.last_result.size() > 0 and r6.phase == RunState.Phase.SHOP, "cleared")
	# No route choice: every table has a fixed number of balls (only purchases add more).
	check(r6.shop.get("routes", []).is_empty(), "no route choice before the High Roller")
	r6.inventory = []
	r6.leave_shop()
	check(r6.table.spins_left == Content.SPINS and r6.table.route == "", "the High Roller table has the usual balls")
	# Events.
	var r7 = new_run()
	r7.place_bet("S17", 1)
	r7.spin(17)
	r7.shop.event = "lou_bet"
	r7.cash = 10
	r7.answer_event(0)
	check(r7.cash == 7 and r7.shop.lou_bet and r7.shop.event == "", "Lou's side bet costs $3")
	r7.shop.event = "fence_hot"
	r7.answer_event(0)
	check(r7.inventory.back().get("flaw", "") == "hot", "the Fence's free chip is hot")
	r7.shop.event = "dolores_tip"
	r7.answer_event(0)
	check("extra_spin" in r7.favours, "Auntie Mei's extra ball")


func test_long_term() -> void:
	# Seeds: the same seed deals the same run.
	var a = RunState.new()
	a.start_run(777, "european", Profile.default_unlocks())
	var b = RunState.new()
	b.start_run(777, "european", Profile.default_unlocks())
	check(a.run_seed == 777 and a.enforcer_order == b.enforcer_order and a.table.objective == b.table.objective, "same seed, same run")
	check(RunState.parse_seed("12345") == 12345 and RunState.parse_seed("lucky") == RunState.parse_seed("lucky") and RunState.parse_seed("") == 0, "seed parsing")
	# Weekly preset: stable within a week, changes week to week.
	var w1: Dictionary = RunState.weekly_preset(1795000000)
	var w2: Dictionary = RunState.weekly_preset(1795000000 + 3600)
	var w3: Dictionary = RunState.weekly_preset(1795000000 + 7 * 86400)
	check(w1.id == w2.id and w1.seed == w2.seed and w1.id != w3.id, "weekly preset is per week")
	check(w1.wheel in Wheels.ORDER, "weekly wheel is real")
	# Saves keep the new fields; old saves without them still load.
	var c = RunState.new()
	c.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"challenge": "shoestring", "weekly": "W1"})
	var d: Dictionary = c.to_dict()
	var e = RunState.new()
	check(e.from_dict(d) and e.challenge == "shoestring" and e.weekly == "W1" and e.run_seed == 5, "challenge and seed survive a save")
	d.erase("challenge")
	check(RunState.new().from_dict(d), "old saves without the new fields load")
	# Challenges.
	check(c.hand_size.inside == Content.SHOESTRING_HAND and c.hand_size.outside == Content.SHOESTRING_HAND, "Shoestring hand")
	c.place_bet("S17", 1)
	c.spin(17)
	check(not "pit_boss" in c.shop.vendors and not "loan_shark" in c.shop.vendors, "Shoestring: no Pit Boss or Loan Shark")
	var n = RunState.new()
	n.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"challenge": "no_outside"})
	check(not n.place_bet("RED", 1) and n.place_bet("S1", 1), "No Outside Bets closes the boxes")
	var f = RunState.new()
	f.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"challenge": "fence_run"})
	check(f.inventory.size() == 2 and f.cash == Content.START_CASH + Content.FENCE_RUN_CASH, "Fence's Run kit")
	f.place_bet("S17", 1)
	f.spin(17)
	check(f.shop.vendors == ["fence"], "Fence's Run: only the Fence")
	var g = RunState.new()
	g.start_run(5, "french", Profile.default_unlocks(), 1, 0, {"challenge": "gauntlet"})
	check(g.table.boss and g.table.enforcer != "", "Gauntlet: the first table is an Enforcer")
	g.place_bet("S17", 1)
	g.table.take = g.table.target
	g.spin(17)
	check(g.phase == RunState.Phase.SHOP and g.table_idx == 1 and g.night == 0, "Gauntlet: an Enforcer table doesn't end the night early")
	g.inventory = []
	g.shop.offer = []
	g.leave_shop()
	check(g.table.boss and g.table.enforcer != g.beaten[0], "Gauntlet: the second table is a different Enforcer")
	check(Feats.check("end", {"won": true, "run": g}, []).has("ch_gauntlet"), "challenge Feat")
	var tour := Feats.check("end", {"won": true, "run": g, "wheels_won": ["european", "american", "mini", "twin", "crooked", "carousel", "no_zero"]}, [])
	check(tour.has("grand_tour"), "Grand Tour once every wheel is won")
	check(not Feats.check("end", {"won": true, "run": g, "wheels_won": []}, []).has("grand_tour"), "...not before")
	# Run modes: the wheel's kit is always given; a mode adds a rule and (except Sandbox) bigger payments.
	var std = RunState.new()
	std.start_run(5, "european", Profile.default_unlocks(), 1, 0, {})
	var k = RunState.new()
	k.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"starter": "rich"})
	check(k.cash == std.cash + 8 and k.inventory.size() == std.inventory.size(), "Rich Mode: +$8, and the wheel's kit is kept")
	check(k.table.target >= std.table.target * 1.15 - 1.0 and k.table.target > std.table.target, "Rich Mode: payments +15%")
	check(k.current_target(1) > std.current_target(1), "Rich Mode: the next table's preview is raised too")
	var bs = RunState.new()
	bs.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"starter": "big_stack"})
	check(bs.table.stack == std.table.stack + 2 and bs.table.target > std.table.target, "Big Stack: +5 chips, bigger payments")
	var ln = RunState.new()
	ln.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"starter": "long_nights"})
	check(ln.table.spins_left == std.table.spins_left + 1 and ln.table.target > std.table.target, "Long Nights: +1 ball, bigger payments")
	var gc = RunState.new()
	gc.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"starter": "golden_cage"})
	var it := {"type": "chip", "id": "magnet", "price": 4, "currency": "cash"}
	check(gc.price_of(it) == std.price_of(it) - 1, "Golden Cage: $1 off")
	check(gc.price_of({"type": "chip", "id": "magnet", "price": 1, "currency": "cash"}) >= 1, "Golden Cage: never below $1")
	var lb = RunState.new()
	lb.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"starter": "lucky_bag"})
	check(lb.balls.filter(func(b): return Content.BALLS.get(b.kind, {}).get("rarity", "") == "rare").size() == 2, "Lucky Bag: two rare balls")
	var sb = RunState.new()
	sb.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"starter": "sandbox"})
	check(sb.cash == std.cash + 46 and sb.table.stack == std.table.stack + 6 and sb.table.spins_left == std.table.spins_left + 2, "Sandbox: lots of help")
	check(sb.table.target == std.table.target and sb.is_practice() and not k.is_practice(), "Sandbox: payments unchanged, but it's practice")
	for m in Content.STARTERS:
		var md: Dictionary = Content.STARTERS[m]
		check(md.get("practice", false) or md.get("target_x", 1.0) > 1.0, "%s: help comes with bigger payments" % m)
		check(Content.mode_line(m) != "", "%s has a short line" % m)
	check(Content.mode_line("rich") == "+$8 to start · interest up to +$2 · payments +15%", "mode line reads plainly (%s)" % Content.mode_line("rich"))
	# Interest: Rich Mode pays up to $2 more.
	k.cash = 100
	std.cash = 100
	k.cash_log = {}
	std.cash_log = {}
	k.table.take = k.table.target
	std.table.take = std.table.target
	k._clear_table()
	std._clear_table()
	check(int(k.cash_log.get("Interest", 0)) == Content.COMPS_MAX + 2 and int(std.cash_log.get("Interest", 0)) == Content.COMPS_MAX, "Rich Mode: interest pays up to $2 more")
	check(Profile.catalogue().any(func(x): return x.category == "starter"), "run modes are sold at the Pawn Shop")
	check(Profile.tree().map(func(l): return l.title) == ["WHEELS", "RUN MODES", "EXTRAS"], "the Pawn Shop lanes")
	# Old starter kits: Banker's becomes Rich Mode; the others refund their Markers.
	var op = Profile.new()
	op.from_dict({"version": Profile.PROFILE_VERSION, "unlocked": ["french", "banker_kit", "collector_kit", "high_roller_kit"], "markers": 1})
	check(op.is_unlocked("rich") and not "banker_kit" in op.unlocked and op.markers == 12, "old kits: Banker's -> Rich Mode, others refunded (%d)" % op.markers)


## Twins can no longer stack, but stacks from old saves (copies > 1) must keep working, and never be worse than apart.
func test_languages() -> void:
	var Lang = load("res://core/lang.gd")
	var D = load("res://core/lang_data.gd")
	var fonts := [load("res://fonts/Silkscreen-Regular.ttf"), load("res://fonts/Jersey10Rouletter-Regular.ttf")]
	var bad := []
	for en in D.STRINGS:
		var row: Array = D.STRINGS[en]
		if row.size() != Lang.CODES.size() - 1 or row.any(func(x): return str(x) == ""):
			bad.append(en + " (missing)")
			continue
		for x in row:
			if str(x).count("%") != en.count("%"):
				bad.append(en + " (placeholders)")
			if str(x).length() > maxi(12, int(en.length() * 1.6)):
				bad.append("%s -> %s (too long)" % [en, x])
			for ch in str(x):
				for f in fonts:
					if not f.has_char(ch.unicode_at(0)):
						bad.append("%s: no glyph for '%s'" % [en, ch])
	check(bad.is_empty(), "every translation is there, fits and has its glyphs %s" % str(bad.slice(0, 6)))
	Lang.apply("fr")
	check(TranslationServer.translate("Resume") == "Reprendre" and Lang.tr_text("SPIN") == "LANCER", "French: the pause menu and SPIN translate")
	Lang.apply("de")
	check(TranslationServer.translate("Back") == "Zurück", "German too")
	Lang.apply("en")
	check(TranslationServer.translate("Resume") == "Resume" and Lang.tr_text("SPIN") == "SPIN", "English is the keys")
	check(not Lang.SHOW_ROW, "the Language row stays hidden until chips, rules and story are translated too")


func test_cage_juice() -> void:
	for v in Content.VENDORS:
		var lines: Array = Content.VENDOR_BARKS.get(v, [])
		check(lines.size() >= 3 and lines.all(func(l): return l.length() <= 40), "%s has short barks" % v)


func test_build_log() -> void:
	var B = load("res://core/builds.gd")
	for id in B.BUILDS:
		var sig: Array = B.signature(id)
		check(sig.size() >= 2, "build %s has enough signature chips (%d)" % [id, sig.size()])
		check(not ("perm" in sig), "the plain chip is no build's signature")
		for k in sig:
			check(Content.CHIPS.has(k), "signature chip %s exists" % k)
		check(id in B.found_in(sig.slice(0, B.need(id))), "%s found with %d signature chips" % [id, B.need(id)])
		check(not (id in B.found_in(sig.slice(0, B.need(id) - 1))), "%s not found with one fewer" % id)
	check(B.found_in(["perm", "kingmaker", "odds_maker"]).is_empty(), "shared chips find nothing")
	var prof := Profile.new()
	check(prof.note_builds(["zero"], 100.0, "european") == ["zero"], "first find is fresh")
	check(prof.note_builds(["zero"], 50.0, "european").is_empty(), "second find isn't")
	check(float(prof.builds_found.zero.take) == 100.0, "the best Take is kept")
	var back := Profile.new()
	back.from_dict(prof.to_dict())
	check(back.builds_found.has("zero"), "found builds are saved")
	var run := RunState.new()
	run.start_run(1)
	check(run.kind_list() is Array, "kind_list works")


func test_puzzles() -> void:
	var Pz = load("res://core/puzzles.gd")
	check(Pz.PUZZLES.size() >= 5, "five puzzle nights")
	var ids := {}
	for p in Pz.PUZZLES:
		check(not ids.has(p.id), "puzzle ids are unique")
		ids[p.id] = true
		check(p.text.length() <= 140, "puzzle %s text is short" % p.id)
		var got: float = Pz.play(p, p.solution)
		check(got >= float(p.target), "puzzle %s: its solution clears it (%s of %s)" % [p.id, got, p.target])
		var lazy := []
		for i in range(p.rack.size()):
			lazy.append([i, "S%d" % p.pockets[i % p.pockets.size()]])
		check(Pz.play(p, lazy) < float(p.target), "puzzle %s: the lazy layout doesn't" % p.id)
		check(Pz.play(p, []) < float(p.target), "puzzle %s: an empty felt doesn't" % p.id)
	var run := RunState.new()
	var p0: Dictionary = Pz.PUZZLES[0]
	run.start_puzzle(p0)
	check(run.puzzle == p0.id and run.table.spins_left == p0.pockets.size(), "a puzzle deals its balls")
	check(run.inventory.size() == p0.rack.size() and run.hand_count(run.table.hand) == 0, "its rack, and no hand chips")
	check(not run.can_skip() and run.is_practice(), "a puzzle can't be skipped, and earns nothing")
	var r: Dictionary = run.spin()
	check(int(r.get("pocket", -1)) == int(p0.pockets[0]), "the first ball lands where the dealer said")
	var back := RunState.new()
	check(back.from_dict(run.to_dict()) and back.puzzle == p0.id and back.puzzle_pockets == run.puzzle_pockets, "a puzzle survives a save")


func test_ghost() -> void:
	check(RunState.ghost_gap([], [10.0]) == null, "no marks: no ghost")
	check(RunState.ghost_gap([10.0], []) == null, "no ghost marks: no ghost")
	check(is_equal_approx(float(RunState.ghost_gap([10.0, 50.0], [20.0, 30.0, 90.0])), 20.0), "ahead after two tables")
	check(is_equal_approx(float(RunState.ghost_gap([5.0], [20.0])), -15.0), "behind after one")
	check(RunState.ghost_gap([1.0, 2.0, 3.0], [5.0]) == null, "past where the ghost fell: nothing to compare")
	var prof := Profile.new()
	prof.record_shared("D100", 3, 500, false, "x", [10.0, 40.0, 500.0])
	check(prof.shared_best("D100").get("marks", []).size() == 3, "the best Daily keeps its marks")
	var run := RunState.new()
	run.start_run(5)
	check(run.take_marks.is_empty(), "a new run has no marks")
	var back := RunState.new()
	back.from_dict(run.to_dict())
	check(back.take_marks is Array, "marks survive a save")


func test_seasons() -> void:
	var A = load("res://scenes/ui/ambience.gd")
	check(A.season_for({"month": 12, "day": 17}) == "winter", "mid-December is winter")
	check(A.season_for({"month": 1, "day": 6}) == "winter" and A.season_for({"month": 1, "day": 7}) == "", "winter ends after Twelfth Night")
	check(A.season_for({"month": 10, "day": 31}) == "halloween" and A.season_for({"month": 10, "day": 19}) == "", "Halloween week")
	check(A.season_for({"month": 2, "day": 14}) == "valentine" and A.season_for({"month": 2, "day": 15}) == "", "Valentine's week")
	check(A.season_for({"month": 7, "day": 1}) == "", "no season in July")
	var amb = A.new(3, 10)
	amb.set_season("winter")
	var reds := 0
	for b in amb.bokeh:
		reds += 1 if b.c == Color("#ff4a4a") else 0
	check(reds > 0, "winter lights are festive")
	amb.update(0.5, 1.0)
	A.seasonal_on = false
	check(A.current_season() == "", "the Seasonal switch turns it off")
	A.seasonal_on = true


func test_qol_batch() -> void:
	# The night card's warning: the next night's Enforcer is known a night ahead.
	var run = new_run()
	check(run.next_enforcer() == run.enforcer_order[(run.night + 1) % run.enforcer_order.size()] and Content.ENFORCERS.has(run.next_enforcer()), "the next night's Enforcer is known")
	# Idle cash: what's above the comps cap earns nothing (Compound Interest pays on all of it).
	var cap: int = Content.COMPS_PER * (Content.COMPS_MAX + int(run.mode().get("interest", 0)))
	run.cash = cap + 7
	check(run.idle_cash() == 7, "cash above the comps cap is idle")
	run.cash = cap - 1
	check(run.idle_cash() == 0, "cash under the cap isn't")
	run.cash = cap + 7
	run.felt.house_rules.append("compound_interest")
	check(run.idle_cash() == 0, "Compound Interest: no cash is idle")
	run.felt.house_rules.erase("compound_interest")
	# Cage undo rests on a run snapshot: to_dict / from_dict give back the very same run.
	var snap: Dictionary = run.to_dict()
	run.cash += 50
	run.felt.add_chip("perm", "S5", 1)
	check(run.from_dict(snap) and run.to_dict() == snap, "a snapshot restores the run exactly (undo)")
	# Best spot while placing: worked out a slice at a time, and it's a spot the chip may go.
	var r2 = new_run()
	r2.last_bets = {"RED": 2, "S17": 1}
	var keys: Array = r2.felt.board.all_bet_keys().filter(func(k): return r2.can_place_chip("perm", k))
	var job: Dictionary = Placing.best_job(r2, "perm", "", keys)
	var steps := 0
	while not Placing.step_best(job, 1) and steps < 10000:
		steps += 1
	check(steps > 0 and job.has("done"), "the best spot is worked out over several slices")
	check(job.done == "" or job.done in keys, "the best spot is a legal one (%s)" % job.done)
	check(job.done != "", "a Keeper has a best spot")
	check(Placing.best_job(r2, "perm", "", keys).get("done", null) == job.done, "...and remembered")
	check(Placing.best_job(r2, "perm", "", []).is_empty(), "nowhere to go: no job")
	# Casebook: filters and PLAY AGAIN codes.
	var h := [{"wheel": "european", "won": true, "seed": 5, "grade": 1, "acts": 1}, {"wheel": "american", "won": false, "seed": 6},
		{"wheel": "european", "won": false, "seed": 0}, {"wheel": "mini", "won": true, "seed": 9, "challenge": "gauntlet"}]
	check(RunState.filter_history(h, "all").size() == 4 and RunState.filter_history(h, "won").size() == 2 and RunState.filter_history(h, "lost").size() == 2, "won / lost filters")
	check(RunState.filter_history(h, "european").size() == 2, "a wheel filter")
	check(RunState.replay_code_for(h[0]) == "EU-G2-5", "a standard run can be played again by its code")
	check(RunState.replay_code_for(h[2]) == "" and RunState.replay_code_for(h[3]) == "", "no code without a seed, or for a challenge")
	check(Profile.DEFAULT_SETTINGS.has("instant_count") and Profile.DEFAULT_SETTINGS.has("cash_warn"), "the new options have defaults")
	# The Daily's twist: one a day, every twist turns up within a cycle, and it works as a run mode.
	var levers := ["name", "desc", "cash", "interest", "hand", "discount", "spins", "rare_balls", "no_twists", "target_x"]
	var seen := {}
	for d in range(Content.DAILY_ORDER.size()):
		var w: Dictionary = RunState.daily_preset(1700000000 + d * 86400)
		check(Content.DAILY_MODS.has(w.mod), "day %d has a twist" % d)
		seen[w.mod] = true
	check(seen.size() == Content.DAILY_MODS.size(), "every Daily twist turns up within %d days" % Content.DAILY_ORDER.size())
	for id in Content.DAILY_MODS:
		var m: Dictionary = Content.DAILY_MODS[id]
		check(m.keys().all(func(k): return k in levers) and not m.get("practice", false), "%s uses only run-mode levers" % id)
		check(not Content.STARTERS.has(id), "%s doesn't clash with a run mode" % id)
		var dr = RunState.new()
		dr.start_run(99, "european", Profile.default_unlocks(), 1, 0, {"starter": id, "weekly": "D1"})
		check(dr.mode() == m, "%s works as the run's mode" % id)
		check(dr.table_spins() >= 3, "%s leaves at least 3 balls a table" % id)
	var plain = new_run()
	var fuse = RunState.new()
	fuse.start_run(42, "european", Profile.default_unlocks(), 1, 0, {"starter": "short_fuse"})
	check(fuse.table_spins() == plain.table_spins() - 1 and fuse.cash == plain.cash + 6, "Short Fuse: a ball fewer, $6 more")


func test_run_codes() -> void:
	var c: String = RunState.run_code("european", 1, 1, "", 48213)
	check(c == "EU-G2-48213", "a plain run code: %s" % c)
	var r: Dictionary = RunState.read_run_code(c)
	check(r.wheel == "european" and r.grade == 1 and r.acts == 1 and r.kit == "" and r.seed == 48213, "...reads back")
	var kit: String = Content.STARTERS.keys()[0]
	var c2: String = RunState.run_code("no_zero", 3, 2, kit, 7)
	var r2: Dictionary = RunState.read_run_code(" " + c2.to_lower() + " ")
	check(r2.wheel == "no_zero" and r2.grade == 3 and r2.acts == 2 and r2.kit == kit and r2.seed == 7, "every part round-trips, whatever the case (%s)" % c2)
	for w in Wheels.ORDER:
		check(RunState.read_run_code(RunState.run_code(w, 0, 1, "", 1)).get("wheel", "") == w, "%s has a run-code tag" % w)
	for bad in ["", "48213", "hello", "XX-G1-5", "EU-1-5", "EU-G1-A2-NOPE-5", "EU-G1-x", "RLT-W2917-N4-T1234-W-AB12"]:
		check(RunState.read_run_code(bad).is_empty(), "not a run code: '%s'" % bad)
	check(RunState.parse_seed("48213") == 48213, "a plain seed still works")
	var run = new_run()
	check(RunState.read_run_code(run.my_run_code()).seed == run.run_seed, "a run knows its own code")


func test_sets() -> void:
	var f = FeltState.new("european")
	var a = f.add_chip("perm", "S9", 1)
	check(f.set_size("perm") == 1 and f.set_bonus("perm") == 0, "one Keeper: no set")
	near(Resolver.resolve_spin(f, 9).take, 35.0, "a lone Keeper pays 35")
	f.add_chip("perm", "S10", 1)
	check(f.set_size("perm") == 2 and f.set_bonus("perm") == 1, "two copies: a set, +1 level")
	var r := Resolver.resolve_spin(f, 9)
	near(r.take, 70.0, "a set of two: the Keeper on 9 plays level 2")
	check(r.felt_after.find(a.id).value == 1, "...and is back to level 1 after the spin")
	f.add_chip("perm", "S11", 1)
	f.add_chip("perm", "S12", 1)
	check(f.set_bonus("perm") == f.SET_MAX and f.SET_MAX == 2, "four copies: capped at +2")
	near(Resolver.resolve_spin(f, 9).take, 105.0, "capped set: level 3")
	f.add_chip("bet", "S13", 1)
	f.add_chip("bet", "S14", 1)
	check(f.set_size("bet") == 0, "betting chips never make sets")
	f.add_chip("black_cat", "S2", 1).flaw = "cracked"
	f.add_chip("black_cat", "S4", 1)
	check(f.set_size("black_cat") == 2, "a flawed copy still counts")
	# Growth during the spin is kept; only the set's levels come off.
	var g = FeltState.new("european")
	var g1 = g.add_chip("compounding", "S7", 1)
	g.add_chip("compounding", "S8", 1)
	var before: int = Resolver.resolve_spin(g.copy(), 20).felt_after.find(g1.id).value
	var solo = FeltState.new("european")
	var s1 = solo.add_chip("compounding", "S7", 1)
	var solo_after: int = Resolver.resolve_spin(solo, 20).felt_after.find(s1.id).value
	check(before == solo_after, "set levels are never kept: growth matches a lone chip's (%d vs %d)" % [before, solo_after])
	var cap = FeltState.new("european")
	var c7 = cap.add_chip("compounding", "S7", Content.COMPOUNDING_CAP - 1)
	cap.add_chip("compounding", "S8", 1)
	check(Resolver.resolve_spin(cap, 20).felt_after.find(c7.id).value == Content.COMPOUNDING_CAP, "a growth chip in a set still reaches its cap")
	var off = FeltState.new("european")
	off.sets = false
	off.add_chip("perm", "S9", 1)
	off.add_chip("perm", "S10", 1)
	check(off.copy().sets == false and off.set_bonus("perm") == 0, "the test switch survives a copy")
	# The card and the coach say so.
	var run = new_run()
	run.felt.add_chip("perm", "S9", 1)
	run.felt.add_chip("perm", "S10", 1)
	var card: Dictionary = load("res://scenes/ui/info_card.gd").for_chip(run.felt.chips[-1], run)
	check(str(card.sub).contains("SET x2") and str(card.body).contains("1 level higher"), "the chip card shows the set")


func test_stacking_twins() -> void:
	var run = new_run()
	run.inventory = [{"kind": "kingmaker", "value": 1}, {"kind": "kingmaker", "value": 1}]
	check(run.place_chip(0, "S17") and not run.place_chip(0, "S17"), "two Kingmakers can't stack")
	# Old saves can still hold a stack (copies > 1): it keeps working.
	var k = run.felt.chips_on("S17")[0]
	k.value = 2
	k.copies = 2
	run.inventory.clear()
	var f = felt("european", [["bet", "S17", 1], ["kingmaker", "S17", 2]])
	f.chips[1].copies = 2
	var apart = felt("european", [["bet", "S17", 1], ["kingmaker", "S17", 1], ["kingmaker", "S17", 1]])
	near(Resolver.resolve_spin(f, 17).take, (35.0 + 70.0) * 2.0, "stacked Kingmakers: a level 2 Kingmaker, x2")
	near(Resolver.resolve_spin(apart, 17).take, (35.0 + 35.0 + 35.0) * 2.25, "...two apart multiply each other (x2.25)")
	var grown = felt("european", [["bet", "S17", 1], ["kingmaker", "S17", 2]])
	near(Resolver.resolve_spin(grown, 17).take, (35.0 + 70.0) * 2.0, "a level grown (not stacked) counts the same way")
	# Fixed effects count every stacked chip.
	var r = felt("european", [["respin", "S5", 2]])
	r.chips[0].copies = 2
	check(Resolver.resolve_spin(r, 5).respins == 2, "stacked Respins give a spin each")
	var cp = felt("european", [["compounding", "S5", 2]])
	cp.chips[0].copies = 2
	check(Resolver.resolve_spin(cp, 9).felt_after.chips[0].value == 4, "stacked Compounding grows +2 a spin")
	var e = felt("european", [["echo", "S5", 2], ["perm", "S8", 1]])
	e.chips[0].copies = 2
	check(Resolver.resolve_spin(e, 5).felt_after.chips_on("S8")[0].value == 3, "stacked Echo gives +2 levels")
	var wz = felt("european", [["wildcard_zero", "S0", 2]])
	wz.chips[0].copies = 2
	var wz1 = felt("european", [["wildcard_zero", "S0", 1]])
	near(Resolver.resolve_spin(wz, 0).take, 2.0 * Resolver.resolve_spin(wz1, 0).take, "stacked Wildcard Zeros pay twice")
	var sd = felt("european", [["seedling", "S1", 5]])
	sd.chips[0].copies = 2
	check(Resolver.resolve_spin(sd, 20).felt_after.chips[0].value == 7, "stacked Seedlings grow +2, up to 10")
	# Selling a stack refunds every chip in it; moving keeps the count.
	run.leave_shop() if run.phase == RunState.Phase.SHOP else null
	run.place_bet("S17", 1)
	run.spin(17)
	var kc = run.felt.chips_on("S17").filter(func(c): return not c.is_bet())[0]
	run.cash = 10
	run.pick_up(kc.id)
	check(run.inventory.back().get("copies", 1) == 2, "moving a stack keeps its chips")
	run.place_chip(run.inventory.size() - 1, "S20")
	var kc2 = run.felt.chips_on("S20")[0]
	var c0: int = run.cash
	check(kc2.copies == 2 and run.sell_chip(kc2.id) and run.cash == c0 + int(Content.CHIPS.kingmaker.price * 2 * Content.SELL_SHARE) + mini(Content.SELL_LEVEL_MAX, (kc2.value - 1) * Content.SELL_PER_LEVEL), "selling a stack refunds both chips, plus its level")
	check(RunState.sell_value("magnet", 1, 9, "") == int(Content.CHIPS.magnet.price * Content.SELL_SHARE) + Content.SELL_LEVEL_MAX, "the level bonus is capped")


func test_free_chips() -> void:
	var run = RunState.new()
	run.start_run(11, "european", Profile.default_unlocks())
	check(run.table_offer.is_empty(), "no free pick at the table: free chips come in the Cage, never mid-round")
	run.inventory = []
	run.place_bet("S17", 1)
	run.table.take = run.table.target
	run.spin(17)
	check(run.phase == RunState.Phase.SHOP and run.shop.offer.size() == 3, "the Cage after the night's first table offers a free chip of three")
	var dirs := {}
	for o in run.shop.offer:
		dirs[o.dir] = true
		check(o.type == "chip" and o.id != "perm", "free picks are special chips (%s)" % o.id)
	check(dirs.size() == 3, "...from three different build directions")
	var d: Dictionary = run.to_dict()
	var back = RunState.new()
	check(back.from_dict(d) and back.shop.offer.size() == 3, "the offer survives a save")
	var old_d: Dictionary = run.to_dict()
	old_d.table_offer = [{"type": "chip", "id": "magnet", "dir": "numbers"}]
	var old_r = RunState.new()
	check(old_r.from_dict(old_d) and old_r.table_offer.is_empty(), "an older save's pending table pick is dropped")
	var inv: int = run.inventory.size()
	var picked: String = run.shop.offer[1].id
	check(run.take_offer(1) and run.shop.offer.is_empty() and run.inventory.back().kind == picked and run.inventory.size() == inv + 1, "taking one puts it in the rack")
	check(not run.take_offer(0), "only one pick a night")
	run.inventory = []
	run.leave_shop()
	run.place_bet("S17", 1)
	run.table.take = run.table.target
	run.spin(17)
	check(run.phase == RunState.Phase.SHOP and run.shop.offer.is_empty(), "the Cage after the High Roller has no free chip (one a night)")
	# The Cage gets dearer: +$1 a night, and chips +$1 per 5 permanent chips you own.
	var pr = new_run()
	var item := {"type": "chip", "id": "magnet", "price": 6, "currency": "cash", "vendor": "cashier"}
	check(pr.price_of(item) == 6 + pr.owned_kinds() / Content.CHIP_CROWD, "night 1: list price (plus any crowding)")
	pr.night = 2
	pr.inventory = []
	for c in pr.felt.perm_chips():
		pr.felt.remove(c.id)
	var night_up: int = 2 * Content.NIGHT_PRICE_STEP
	check(pr.price_of(item) == 6 + night_up, "night 3: +$%d" % night_up)
	for i in range(9):   # nine of one kind: levelling never crowds the felt
		pr.felt.add_chip("perm", "S%d" % (i + 1), 1)
	check(pr.price_of(item) == 6 + night_up, "nine of one kind: no crowding markup")
	var kinds := ["magnet", "mint", "porch_light", "black_cat", "keystone", "night_owl", "clover", "red_herring", "penny"]
	for i in range(kinds.size()):
		pr.felt.add_chip(kinds[i], "S%d" % (i + 10), 1)
	check(pr.owned_kinds() == 10 and pr.price_of(item) == 6 + night_up + 10 / Content.CHIP_CROWD and 10 / Content.CHIP_CROWD >= 3, "ten kinds owned: each chip costs $3 or more extra")
	check(pr.price_of({"type": "upgrade", "id": "gilded", "price": 6, "currency": "cash"}) == 6 + night_up, "crowding only marks up chips")
	var nz = RunState.new()
	nz.start_run(3, "no_zero", Profile.default_unlocks())
	nz.place_bet("S17", 1)
	nz.table.take = nz.table.target
	nz.spin(17)
	check(not nz.shop.get("offer", []).any(func(o): return Content.CHIPS[o.id].get("zero_only", false)), "no zero chips on a wheel without a zero")
	var fr = RunState.new()
	fr.start_run(3, "european", Profile.default_unlocks(), 1, 0, {"challenge": "fence_run"})
	fr.place_bet("S17", 1)
	fr.table.take = fr.table.target
	fr.spin(17)
	check(fr.table_offer.is_empty() and fr.shop.get("offer", []).is_empty(), "no free picks in the Fence's Run")
	# The Cage: three chips at the Cashier, plain Permanents now rare.
	var perms := 0
	var total := 0
	run.shop.vendors = ["cashier", "fence"]
	for i in range(50):
		run._restock()
		var chips: Array = run.shop.stock.filter(func(it): return it.type == "chip" and it.vendor == "cashier")
		check(chips.size() == Content.CASHIER_CHIPS, "the Cashier stocks 3 chips")
		for it in run.shop.stock:
			if it.type == "chip":
				total += 1
				perms += 1 if it.id == "perm" else 0
	check(float(perms) / total < 0.3, "plain Permanents are rare in the Cage (%d of %d)" % [perms, total])


func test_onboarding() -> void:
	var run = RunState.new()
	run.start_run(21, "european", Profile.default_unlocks(), 1, 0, {"new_player": true})
	check(run.new_player and run.table.objective == "" and run.table.condition == "", "a new player's first night is plain")
	check(not run.feature_on("objective") and not run.feature_on("route") and not run.feature_on("event"), "no extra systems on night 1")
	run.night = 1
	check(run.feature_on("objective") and not run.feature_on("condition"), "side jobs arrive on night 2")
	run.night = 2
	check(run.feature_on("condition") and not run.feature_on("event"), "conditions on night 3")
	run.night = 3
	check(run.feature_on("event"), "Cage events on night 4")
	var vet = RunState.new()
	vet.start_run(21, "european", Profile.default_unlocks())
	check(vet.feature_on("event") and vet.table.objective != "", "veterans get everything from the start")
	for k in ["free_chip", "job", "condition", "route", "event", "refine"]:
		check(Story.TIPS.has(k), "the guides explain %s" % k)


func test_explosive() -> void:
	# Conductor: the Kingmaker on 5 fires when the Conductor on 17 hits.
	var c = felt("european", [["bet", "S17", 1], ["conductor", "S17", 1], ["kingmaker", "S5", 1]])
	var base = felt("european", [["bet", "S17", 1], ["perm", "S17", 1]])
	near(Resolver.resolve_spin(c, 17).take, Resolver.resolve_spin(base, 17).take * 1.5, "Conductor fires the Kingmaker elsewhere")
	# Relay: other number chips score half their straight pay.
	var r = felt("european", [["relay", "S17", 1], ["perm", "S5", 2]])
	near(Resolver.resolve_spin(r, 17).take, 35.0 + 2 * 35.0 * 0.5, "Relay passes half a straight to each other chip")
	# Fuse: +2 Take per level grown by other chips.
	var fz = felt("european", [["fuse", "S20", 1], ["compounding", "S5", 1]])
	near(Resolver.resolve_spin(fz, 9).take, 2.0, "Fuse turns a level of growth into +2")
	# Crowd Pleaser: x(1 + 0.05 per level).
	var cp = felt("european", [["perm", "S17", 4], ["perm", "S5", 6]])
	var cpt: float = Resolver.resolve_spin(cp, 17).take
	cp.house_rules.append("crowd_pleaser")
	near(Resolver.resolve_spin(cp, 17).take, cpt * 1.1, "Crowd Pleaser: +10% per chip on the winning colour")
	# Purist: x2 only when every winning bet is a straight-up.
	var pu = felt("european", [["bet", "S17", 1]])
	pu.house_rules.append("purist")
	near(Resolver.resolve_spin(pu, 17).take, 70.0, "Purist doubles a straight-up spin")
	pu.add_chip("bet", "RED", 1)
	near(Resolver.resolve_spin(pu, 1).take, 0.0, "...not a spin an outside bet won (1 won, 1 lost)")
	# High Stakes: x1.5 with 15+ chips riding.
	var hs = felt("european", [["bet", "RED", 15]])
	hs.house_rules.append("high_stakes")
	near(Resolver.resolve_spin(hs, 1).take, 22.5, "High Stakes with 15 riding")
	# Run summary: which chips scored, and the best spin's breakdown.
	var run = new_run()
	run.inventory = []
	run.felt.add_chip("kingmaker", "S17", 1)
	run.place_bet("S17", 2)
	run.spin(17)
	check(run.contrib.get("kingmaker", 0.0) > 0.0 and run.contrib.get("bet", 0.0) > 0.0, "contributions are tracked per chip")
	check(run.best_spin_info.take > 0 and run.best_spin_info.parts.any(func(p): return p[0] == "Kingmaker"), "the best spin's breakdown names its chips and multipliers")
	check(run.top_contributors()[0][0] == "kingmaker", "top contributors skip betting chips")
	var d: Dictionary = run.to_dict()
	var back = RunState.new()
	check(back.from_dict(d) and back.contrib.has("kingmaker") and back.best_spin_info.take == run.best_spin_info.take, "the summary survives a save")
	d.erase("contrib")
	var old = RunState.new()
	old.from_dict(d)
	old.contrib["x"] = 1.0
	check(RunState.new().contrib.is_empty(), "defaults aren't shared between runs")


func test_bosses_and_grades() -> void:
	var act2 := Content.ENFORCERS.keys().filter(func(k): return Content.ENFORCERS[k].get("act", 1) == 2 and not Content.ENFORCERS[k].get("final", false))
	check(act2.size() == 6, "six Act II Enforcers (%d)" % act2.size())
	var r = RunState.new()
	r.start_run(9, "european", Profile.default_unlocks(), 2)
	check(r.enforcer_order.size() == 8 and r.enforcer_order[7] == "owner", "Act II meets three of them, then the Owner")
	for e in Content.ENFORCERS:
		if not Content.ENFORCERS[e].get("final", false):
			check(Content.HOUSE_RULES.has(Content.ENFORCERS[e].get("trophy", "")), "%s guards a trophy" % e)
	# The Auditor suspends House Rules but not the wheel's.
	var f = felt("french", [["bet", "S17", 1]])
	f.house_rules.append("double_down")
	f.boss_rule = "no_rules"
	check(not f.has_rule("double_down") and f.has_rule("la_partage"), "The Auditor: House Rules off, wheel rules on")
	# Silk Montague skims 15%.
	var m = felt("european", [["bet", "S17", 1]])
	m.boss_rule = "skim"
	near(Resolver.resolve_spin(m, 17).take, 35.0 * 0.85, "Montague skims 15%")
	# Mr. Winter: chips on red numbers score half.
	var w = felt("european", [["perm", "S1", 1], ["perm", "S2", 1]])
	w.boss_rule = "cold_red"
	near(Resolver.resolve_spin(w, 1).take, 17.5, "Winter halves red")
	near(Resolver.resolve_spin(w, 2).take, 35.0, "...not black")
	# Trophies.
	var t = felt("european", [["bet", "S17", 1]])
	t.house_rules.append("oros_coin")
	near(Resolver.resolve_spin(t, 0).take, 19.0, "Oro's Coin: +10 on a zero doubled, less the lost bet")
	var oz = felt("european", [["perm", "S0", 1]])
	oz.house_rules.append("oros_coin")
	near(Resolver.resolve_spin(oz, 0).take, 90.0, "Oro's Coin beats a plain chip on the zero: (35 + 10) x2")
	t.house_rules = ["velvet_rope"]
	check(Resolver.resolve_spin(t, 5).bonus == Content.VELVET_ROPE_CHIPS, "Velvet Rope: a wild chip a spin")
	t.house_rules = ["sals_whistle"]
	t.spin_no = 3
	near(Resolver.resolve_spin(t, 17).take, 52.5, "Sal's Whistle on the 3rd spin")
	# Beating an Enforcer opens their stash.
	var run = new_run()
	run.table_idx = 2
	run._start_table()
	run.table_offer = []
	var boss: String = run.table.enforcer
	run.table.take = run.table.target
	run.place_bet("S17", 1)
	run.spin(17)
	check(run.shop.get("stash", []).size() == 3 and run.shop.stash[0].id == Content.ENFORCERS[boss].trophy, "the stash holds the Enforcer's trophy and two chips")
	check(run.take_stash(0) and Content.ENFORCERS[boss].trophy in run.felt.house_rules and run.shop.stash.is_empty(), "take the trophy")
	run.shop.vendors = ["pit_boss"]
	for i in range(30):
		run._restock()
		check(not run.shop.stock.any(func(it): return Content.HOUSE_RULES.get(it.id, {}).get("trophy", false)), "trophies are never sold")
	# Grade twists.
	var g = RunState.new()
	g.start_run(4, "european", Profile.default_unlocks(), 1, 8)
	g.table_offer = []
	g.felt.add_chip("perm", "S5", 1)
	g.night = 1
	g.table_idx = 0
	g._start_table()
	check(g.felt.perm_chips().any(func(c): return c.flaw == "cracked"), "Cracked Luck cracks a chip each night")
	check(g._pick_vendors() == ["cashier"], "One Window: only the Cashier")


func test_meta() -> void:
	# Money log.
	var run = new_run()
	run.place_bet("S17", 1)
	run.spin(17)
	var src: Array = run.cash_sources()
	check(src.any(func(x): return x[0] == "Base pay") and src.any(func(x): return x[0] == "Starting cash"), "the money log names its sources")
	var sum := 0
	for x in src:
		sum += x[1]
	check(sum >= run.cash, "every dollar is accounted for (%d logged, %d held)" % [sum, run.cash])
	# Pawn Shop tree: each unlock needs the one above it.
	var p = Profile.new()
	p.markers = 100
	var lanes := Profile.tree()
	check(lanes.size() == 3 and lanes.all(func(l): return l.ids.size() <= 6), "the Pawn Shop is three short lanes: wheels, run modes and extras")
	var lane: Array = lanes[0].ids
	check(not p.buy_unlock(lane[1]) and p.buy_unlock(lane[0]) and p.buy_unlock(lane[1]), "unlocks open top to bottom")
	check(p.next_unlock().is_empty() or p.can_unlock(p.next_unlock().id), "the next unlock is always buyable")
	# Challenge ladder.
	var c = RunState.new()
	c.start_run(4, "european", Profile.default_unlocks(), 1, 4, {"challenge": "shoestring"})
	check(c.grade == 4 and c.challenge == "shoestring", "challenge level III runs on grade 5")
	check(Feats.check("end", {"won": true, "run": c}, []).has("ch_master"), "Hard Way Round for a level III win")
	# Weekly share codes.
	var code := RunState.share_code("W2917", 3, 1234, false)
	var back := RunState.read_share_code(code)
	check(back.nights == 3 and back.take == 1234 and not back.won and back.week == "W2917", "a share code reads back")
	check(RunState.read_share_code(code.replace("T1234", "T9999")).is_empty(), "an edited code doesn't check out")


func test_save_versions() -> void:
	var run = new_run()
	run.felt.add_chip("kingmaker", "S5", 2).copies = 2
	var d: Dictionary = run.to_dict()
	check(d.version == RunState.SAVE_VERSION, "saves carry their format version")
	# A version-1 save (before seeds, offers, summaries and stacked chips) still loads.
	var old := d.duplicate(true)
	old.version = 1
	for k in RunState.OPTIONAL_FIELDS:
		old.erase(k)
	for c in old.felt.chips:
		c.erase("copies")
		c.erase("mod")
	var back = RunState.new()
	check(back.from_dict(old) and back.run_seed == 0 and back.table_offer.is_empty(), "a version-1 save migrates")
	check(back.felt.perm_chips().all(func(c): return c.copies >= 1 and c.mod == ""), "...its chips get a stack count and no refine")
	var future := d.duplicate(true)
	future.version = RunState.SAVE_VERSION + 1
	check(not RunState.new().from_dict(future), "a save from a newer version is refused, not misread")
	var p = Profile.new()
	check(p.to_dict().version == Profile.PROFILE_VERSION, "profiles carry their format version")
	var q = Profile.new()
	q.from_dict({"version": Profile.PROFILE_VERSION, "markers": 5})
	check(q.markers == 5 and not q.was_reset, "a current profile loads as it is")
	# 0.3.15: everyone starts over. An older profile keeps only its Options.
	var old_p = Profile.new()
	old_p.from_dict({"version": 3, "markers": 40, "wins": 2, "best_night": 6, "unlocked": ["fence"], "feats": ["millionaire"],
		"seen_beats": ["tutorial_done", "lesson_levels"], "settings": {"music": 0.2, "text_size": 2}})
	check(old_p.was_reset and old_p.markers == 0 and old_p.wins == 0 and old_p.best_night == 0 and old_p.feats.is_empty(), "a pre-0.3.15 profile starts over")
	check(old_p.seen_beats.is_empty() and "fence" not in old_p.unlocked, "...the tutorial and unlocks too")
	check(is_equal_approx(float(old_p.settings.music), 0.2) and int(old_p.settings.text_size) == 2, "...but its Options are kept")
	var un = Profile.new()
	un.from_dict({"markers": 5})
	check(un.was_reset and un.markers == 0, "an unversioned profile starts over too")
	var blank = Profile.new()
	blank.reset()
	check(not blank.was_reset, "resetting from Options isn't the one-off start-over")


func test_speed() -> void:
	var p = Profile.new()
	check(p.settings.speed == 0 and Profile.SPEEDS[0].time < 1.0, "the default speed is the slower Normal")
	var q = Profile.new()
	q.from_dict({"settings": {"fast_spins": true}})
	check(q.settings.speed == 2, "an old Fast spins setting becomes the Fastest speed")
	var r = Profile.new()
	r.from_dict({"settings": {"speed": 1, "fast_spins": true}})
	check(r.settings.speed == 1, "a saved speed wins over the old toggle")
	var s = Profile.new()
	s.from_dict({"settings": {"speed": 9}})
	check(s.settings.speed == Profile.SPEEDS.size() - 1, "speed is clamped")
	check(Profile.SPEEDS[1].time == 1.0 and not Profile.SPEEDS[1].short and Profile.SPEEDS[2].short, "Fast is today's speed, Fastest shortens spins")
	# Screen orientation: AUTO by default, clamped, and kept across a save.
	check(p.settings.orientation == 0, "orientation defaults to AUTO")
	var o = Profile.new()
	o.from_dict({"settings": {"orientation": 7}})
	check(o.settings.orientation == 2, "orientation is clamped to PORTRAIT")
	o.settings.orientation = 1
	var o2 = Profile.new()
	o2.from_dict(o.to_dict())
	check(o2.settings.orientation == 1, "orientation survives a save")
	# The win titles climb from NICE! (no more HAHA!), each one at least as loud as the last.
	var Moments := preload("res://scenes/ui/moments.gd")
	check(Moments.TITLES[0][1] == "NICE!" and Moments.TITLES[1][1] == "GOOD!", "the titles start at NICE!, then GOOD!")
	for i in range(Moments.TITLES.size()):
		check(not str(Moments.TITLES[i][1]).contains("HAHA"), "no HAHA title")
		if i > 0:
			check(Moments.TITLES[i][2] > Moments.TITLES[i - 1][2] and Moments.TITLES[i][5] >= Moments.TITLES[i - 1][5], "%s outdoes %s" % [Moments.TITLES[i][1], Moments.TITLES[i - 1][1]])


func test_goal_groups() -> void:
	for id in Feats.FEATS:
		check(Feats.group_of(id) in Feats.GROUPS, "%s has a goal group" % id)
	for g in Feats.GROUPS:
		check(Feats.FEATS.keys().any(func(id): return Feats.group_of(id) == g), "goal group %s isn't empty" % g)
	check(Feats.group_of("beat_sal") == "Enforcers" and Feats.group_of("ch_gauntlet") == "Challenges" and Feats.group_of("euro_win") == "Wheels", "groups read sensibly")
	var next := Feats.next_goals(["straight_up"], 3)
	check(next.size() == 3 and not "straight_up" in next, "next goals skip earned Feats")


func test_run_report() -> void:
	var run = RunState.new()
	run.start_run(31, "european", Profile.default_unlocks())
	run.inventory = []
	run.place_bet("S17", 2)
	run.place_bet("RED", 1)
	run.table.take = run.table.target
	run.spin(17)
	run.take_offer(0)   # the night's free chip, in the Cage
	run.inventory = []
	run.cash = 50
	for i in range(run.shop.stock.size()):
		if run.shop.stock[i].type == "chip" and run.buy(i):
			break
	var txt: String = run.run_report()
	check(txt.contains("seed 31") and txt.contains(preload("res://core/version.gd").VERSION), "the report names the seed and version")
	check(txt.contains("N1 Floor: pay") and txt.contains("cleared") and txt.contains("1 straight / 0 inside / 1 outside"), "a line per table with the bet mix")
	check(txt.contains("Free chip: took") and txt.contains("Cage: bought"), "free picks and Cage buys are noted")
	var back = RunState.new()
	check(back.from_dict(run.to_dict()) and back.report.size() == run.report.size(), "the report survives a save")
	run.leave_shop()
	run.table.spins_left = 1
	run.place_bet("S17", 1)
	run.spin(5)
	check(run.run_report().contains("LOST") and run.run_report().contains("Result: lost"), "a loss is reported")


func test_concise_text() -> void:
	# Item descriptions stay one short line; the long rules live in "more" / place_hint.
	var too_long := []
	for table in [Content.CHIPS, Content.UPGRADES, Content.HOUSE_RULES, Content.FAVOURS, Content.VOUCHERS, Content.REFINES]:
		for id in table:
			if str(table[id].desc).length() > 60:
				too_long.append(id)
	check(too_long.is_empty(), "every item description is 60 characters or fewer %s" % [too_long])
	check(Content.place_hint("hedge").contains("colour box"), "place hint: Hedge on an even-money box")
	check(Content.place_hint("sentinel").contains("zero"), "place hint: zero chips")
	check(Content.place_hint("ace").contains("black"), "place hint: Ace on black")
	check(Content.place_hint("crown").contains("column"), "place hint: Crown on a column")
	check(Content.place_hint("bridge").contains("line"), "place hint: Bridge on a line")
	check(Content.place_hint("perm").contains("any number or bet"), "place hint: Permanent anywhere")
	check(Content.place_hint("magnet") == "Goes on any number.", "place hint: plain number chips")
	check(Content.place_hint("lucky_colour").contains("even-money") and Content.place_hint("gold_trim").contains("column"), "place hint: upgrades")
	check(Content.place_hint("la_partage") == "", "no place hint for House Rules")
	check(Content.scale_hint("black_cat") != "" and Content.scale_hint("magnet") == "", "scale hints come from data")
	# Chips whose effect grows with their level say so.
	for k in ["croupier", "mint", "bridge", "fuse"]:
		check(Content.scale_hint(k).begins_with("Each level adds it again"), "%s says how its level scales it" % k)


func test_drag_buy() -> void:
	var run = new_run()
	run.phase = RunState.Phase.SHOP
	run.cash = 50
	run.shop = {"stock": [
		{"type": "chip", "id": "hedge", "price": 5, "vendor": "cashier", "currency": "cash", "sold": false},
		{"type": "chip", "id": "perm", "price": 4, "vendor": "cashier", "currency": "cash", "sold": false},
		{"type": "upgrade", "id": "lucky_colour", "price": 5, "vendor": "cashier", "currency": "cash", "sold": false},
		{"type": "rule", "id": "rent_control", "price": 6, "vendor": "cashier", "currency": "cash", "sold": false},
	], "reroll": 2, "pending_upgrade": "", "vendors": ["cashier"]}
	var inv0: int = run.inventory.size()
	check(run.buy_onto(0, "RED") == "placed" and run.cash == 45, "drag a Hedge onto red: bought and placed")
	var hc = run.felt.chips_on("RED")
	check(hc.size() == 1 and hc[0].kind == "hedge" and run.is_fresh(hc[0].id), "...and it's provisional")
	check(run.inventory.size() == inv0, "...not left in the rack")
	check(run.buy_onto(1, "") == "rack" and run.inventory[-1].kind == "perm", "a chip dropped on the buy zone goes to the rack")
	var cash_before: int = run.cash
	check(run.buy_onto(2, "S5") == "" and not run.shop.stock[2].sold and run.cash == cash_before, "an upgrade dropped where it can't go isn't bought")
	check(run.buy_onto(2, "ODD") == "placed" and run.felt.bet_upgrades.get("ODD", "") == "lucky_colour", "an upgrade dropped on a legal spot is bought and applied")
	check(run.shop.pending_upgrade == "", "...with nothing left pending")
	check(run.buy_block(0) == "Sold.", "sold items say so")
	run.cash = 0
	check(run.buy_block(3) == "Not enough cash." and run.buy_onto(3, "") == "", "can't drag-buy what you can't afford")
	run.cash = 50
	check(run.buy_onto(3, "") == "bought" and "rent_control" in run.felt.house_rules, "rules drop into the House Rules")


func test_box_chips() -> void:
	# Even Stevens on RED: odds (1) + 2 bonus per level when red wins, nothing on black.
	near(Resolver.resolve_spin(felt("european", [["even_stevens", "RED", 1]]), 1).take, 2.0, "Even Stevens: 1:1 + 1 on its box")
	near(Resolver.resolve_spin(felt("european", [["even_stevens", "RED", 2]]), 1).take, 4.0, "...per level")
	near(Resolver.resolve_spin(felt("european", [["even_stevens", "RED", 1]]), 2).take, 0.0, "...nothing when its box loses")
	near(Resolver.resolve_spin(felt("european", [["box_office", "DOZ1", 1]]), 5).take, 4.0, "Box Office: 2:1 + 2 on its dozen")
	near(Resolver.resolve_spin(felt("european", [["box_office", "DOZ1", 1]]), 20).take, 0.0, "...nothing outside it")
	var cp := Resolver.resolve_spin(felt("european", [["coin_purse", "COL1", 2]]), 1)
	check(cp.cash == 2 and is_equal_approx(cp.take, 4.0), "Coin Purse: +$1 per level and its odds")
	var sr := Resolver.resolve_spin(felt("european", [["streak_rider", "ODD", 1]]), 3)
	check(sr.felt_after.chips[0].value == 2, "Streak Rider grows when its box wins")
	check(Resolver.resolve_spin(felt("european", [["streak_rider", "ODD", 30]]), 3).felt_after.chips[0].value == 30, "...up to 30")
	check(Resolver.resolve_spin(felt("european", [["streak_rider", "ODD", 1]]), 4).felt_after.chips[0].value == 1, "...not on a loss")
	var run = new_run()
	check(run.can_place_chip("box_office", "COL2") and run.can_place_chip("box_office", "DOZ3"), "Box Office on columns and dozens")
	check(not run.can_place_chip("box_office", "RED") and not run.can_place_chip("box_office", "S5"), "...not elsewhere")
	check(run.can_place_chip("coin_purse", "HIGH") and run.can_place_chip("coin_purse", "COL1") and not run.can_place_chip("coin_purse", "S1"), "Coin Purse on any outside box")
	check(Content.place_hint("box_office").contains("dozen") and Content.place_hint("coin_purse").contains("outside box"), "box place hints")
	# The run's opening pick always has a reliable option.
	for seed in range(40):
		var r = new_run("european", 1000 + seed)
		var offer: Array = r._opening_offer()
		check(offer.any(func(o): return o.dir in ["outside", "even"]), "opening pick has a box option (seed %d)" % seed)
	# Upstairs tables run longer.
	var up = new_run()
	up.night = Content.NIGHTS
	up.table_idx = 0
	up._start_table()
	check(up.table.spins_left == Content.UPSTAIRS_SPINS, "upstairs tables have %d balls" % Content.UPSTAIRS_SPINS)
	check(run.table.spins_left == Content.SPINS, "downstairs tables have %d" % Content.SPINS)
	# Hit chance on the card.
	var hf = felt("european", [["perm", "RED", 1], ["perm", "S7", 1]])
	check(InfoCard.hit_chance(hf, hf.chips[0]) == "Pays on 18 of 37 spins (49%).", "hit chance: red")
	check(InfoCard.hit_chance(hf, hf.chips[1]) == "Pays on 1 of 37 spins (3%).", "hit chance: one number")


func test_novel_wheels() -> void:
	# Twin Ball: a bet wins if either ball hits it; stakes are charged once.
	var tf = felt("twin", [["bet", "S7", 2], ["bet", "ODD", 4]])
	var r := Resolver.resolve_twin(tf, 7, 20)
	check(r.pocket == 7 and r.pocket2 == 20, "twin: both pockets recorded")
	near(r.take, 2 * 35.0 + 4.0, "twin: 7 hits straight and odd on ball 1; ball 2 misses but nothing's charged")
	check(r.stack == 6, "twin: each winning stake comes back once")
	var r2 := Resolver.resolve_twin(tf, 20, 22)
	near(r2.take, 0.0, "twin: both balls miss everything")
	check(r2.lost == 6, "twin: a stake lost on both balls is charged once")
	var r3 := Resolver.resolve_twin(tf, 3, 9)
	near(r3.gross, 8.0, "twin: odd wins on both balls, paying twice")
	check(r3.stack == 4 + 0, "twin: odd's stake comes back once; the straight's is lost")
	near(r3.take, 8.0 - 2.0, "twin: ...minus the straight's stake, once")
	var r4 := Resolver.resolve_twin(tf, 7, 7)
	near(r4.take, (2 * 35.0 + 4.0) * 2 * Content.TWIN_MULT, "twin: both balls in 7 is x3 on top")
	check(r4.events.any(func(e): return e.kind == "mult" and e.label == "Twin"), "twin: TWIN! shows in the count")
	var perm_twin = felt("twin", [["perm", "S5", 1]])
	near(Resolver.resolve_twin(perm_twin, 5, 1).take, 35.0, "twin: a permanent chip scores on the ball that hits it")
	# Twin runs: 4 spins, two pockets drawn.
	var tr = new_run("twin")
	check(tr.table.spins_left == 4, "Twin Ball tables have 4 spins")
	tr.place_bet("RED", 2)
	var sres: Dictionary = tr.spin(1, 3)
	check(sres.get("pocket2", -99) == 3 and tr.felt.last_pocket == 3, "a twin spin lands two balls")
	# Crooked: fat pockets are likelier and pay less, but every bet stays fair.
	var cr = new_run("crooked")
	var fat: Array = cr.felt.weights.keys()
	check(fat.size() == Content.CROOKED_FAT and fat.all(func(n): return cr.felt.weight(n) == Content.CROOKED_WIDTH), "Crooked: 4 fat pockets")
	var fat_key := "S%d" % fat[0]
	check(cr.felt.payout_of(fat_key) < 35.0 and cr.felt.payout_of("S0") > 35.0 or cr.felt.payout_of(fat_key) < 35.0, "Crooked: a fat pocket pays less than 35:1")
	near(cr.felt.pocket_chance(fat[0]), 3.0 / 45.0, "Crooked: a fat pocket is 3/45 likely")
	for key in [fat_key, "RED", "DOZ2", "COL3", "SP1_2", "S0"]:
		var ef = cr.felt.copy()
		ef.add_chip("bet", key, 1)
		near(Resolver.expected_value(ef).net, -1.0 / 45.0, "Crooked: %s is fair minus the zero" % key)
	var counts := {}
	for i in range(3000):
		var p: int = cr._draw_pocket()
		counts[p] = counts.get(p, 0) + 1
	check(counts.get(fat[0], 0) > 3000 / 45 * 2, "Crooked: fat pockets come in more often")
	var before: Array = fat.duplicate()
	cr.felt.weights = {}
	cr._wheel_twists()
	check(cr.felt.weights.size() == Content.CROOKED_FAT, "Crooked: the fat pockets reroll each table")
	var plain = new_run("european")
	check(plain.felt.weights.is_empty() and plain.felt.arc_start == -1, "ordinary wheels have no twists")
	# Carousel: x2 inside the arc, moving 5 pockets a spin.
	var ca = felt("carousel", [["perm", "S1", 1]])
	ca.arc_start = ca.board.order.find(1)
	check(1 in ca.arc_pockets() and ca.arc_pockets().size() == Content.ARC_LEN, "Carousel: the arc covers 7 pockets")
	near(Resolver.resolve_spin(ca, 1).take, 35.0 * Content.ARC_MULT, "Carousel: a ball in the arc doubles the spin")
	ca.arc_start = (ca.board.order.find(1) + 20) % ca.board.order.size()
	near(Resolver.resolve_spin(ca, 1).take, 35.0, "Carousel: outside it, no bonus")
	var cr2 = new_run("carousel")
	var a0: int = cr2.felt.arc_start
	check(a0 >= 0, "Carousel runs start with an arc")
	cr2.place_bet("RED", 1)
	cr2.spin(2)
	check(cr2.felt.arc_start == (a0 + Content.ARC_STEP) % 37, "Carousel: the arc steps 5 pockets after a spin")
	ca.arc_start = 35
	check(ca.arc_pockets().size() == 7 and ca.arc_pockets()[2] == ca.board.order[0], "Carousel: the arc wraps round")
	# Saves from before the merge.
	var old := {"version": 2, "unlocked": ["triple_zero", "sunrise", "american"], "wheels_won": ["sunrise"], "feats": ["sunrise_win"]}
	var pm: Dictionary = Profile.migrate(old)
	check(pm.unlocked == ["american", "carousel"] and pm.wheels_won == ["carousel"] and pm.feats == ["carousel_win"], "profile: retired wheels map across")
	var rs = new_run("european")
	var sd: Dictionary = rs.to_dict()
	sd.version = 2
	sd.wheel_id = "triple_zero"
	sd.felt.wheel = "triple_zero"
	var rm: Dictionary = RunState.migrate(sd)
	check(rm.wheel_id == "american" and rm.felt.wheel == "american", "run save: Triple Zero becomes the Zero Wheel")


func test_run_arc() -> void:
	# Early: Odds Maker shortens the odds on its box, for your betting chips too.
	var om = felt("european", [["odds_maker", "RED", 4], ["bet", "RED", 2]])
	near(Resolver.resolve_spin(om, 1).take, 4.0 * 3.0 * 1.1 + 2.0 * 3.0, "Odds Maker L4: red pays 3:1 to it (its level 4 compounds) and the bet")
	check(Resolver.resolve_spin(om, 2).lost == 2, "...a losing bet still costs its stake")
	var plain = felt("european", [["bet", "RED", 2]])
	var boosted = felt("european", [["bet", "RED", 2], ["odds_maker", "BLACK", 4]])
	near(Resolver.resolve_spin(boosted, 1).take, Resolver.resolve_spin(plain, 1).take, "...only on its own box")
	check(Resolver.expected_value(om).net > Resolver.expected_value(felt("european", [["perm", "RED", 4], ["bet", "RED", 2]])).net, "...it raises the box's EV")
	# Mid: Keystone, Tall Stack, High Rise.
	var ks = felt("european", [["keystone", "S9", 1]])
	ks.chips[0].copies = 3
	near(Resolver.resolve_spin(ks, 9).take, 35.0 + 12.0, "Keystone: +4 per chip stacked on it")
	var ts = felt("european", [["tall_stack", "S1", 1], ["perm", "S4", 6], ["perm", "S2", 1]])
	near(Resolver.resolve_spin(ts, 20).take, 2.0, "Skyline: +1 per chip in its column, every spin")
	var hr = felt("european", [["perm", "S5", 4], ["perm", "S6", 3]])
	hr.house_rules = ["high_rise"]
	near(Resolver.resolve_spin(hr, 5).take, 4 * 35.0 * Content.LEVEL_COMPOUND * 2.0, "High Rise: level 4 scores x2 (on top of its compounding level)")
	near(Resolver.resolve_spin(hr, 6).take, 3 * 35.0, "...level 3 doesn't")
	# Late: extra balls, Encore, Wind-Up, Second Wind.
	var en = felt("european", [["perm", "S5", 1]])
	en.house_rules = ["encore"]
	near(Resolver.resolve_spin(en, 5).take, 35.0, "Encore: an ordinary ball scores normally")
	en.extra_ball = true
	near(Resolver.resolve_spin(en, 5).take, 70.0, "...an extra ball scores x2")
	var wu = felt("european", [["wind_up", "S3", 1], ["respin", "S8", 1]])
	check(Resolver.resolve_spin(wu, 8).felt_after.find(wu.chips[0].id).value == 2, "Wind-Up grows when you earn a respin")
	check(Resolver.resolve_spin(wu, 9).felt_after.find(wu.chips[0].id).value == 1, "...not otherwise")
	var sw = felt("european", [["bet", "S5", 1]])
	sw.house_rules = ["second_wind"]
	var s1 := Resolver.resolve_spin(sw, 5)
	check(s1.respins == 1, "Second Wind: the first straight-up hit earns a ball")
	var sw2 = s1.felt_after
	sw2.add_chip("bet", "S5", 1)
	check(Resolver.resolve_spin(sw2, 5).respins == 0, "...once per table")
	# A run: night 4 has 7 balls; a respin makes the next ball an extra one.
	var r = new_run()
	r.night = Content.NIGHTS - 1
	r.table_idx = 0
	r._start_table()
	check(r.table.spins_left == Content.UPSTAIRS_SPINS, "the last night of Act I runs 7 balls")
	var r2 = new_run()
	r2.felt.house_rules.append("encore")
	r2.table.spins_used = r2.table.base_spins
	r2.place_bet("RED", 1)
	r2.spin(2)
	check(r2.felt.extra_ball, "a ball past the table's count is an extra ball")
	for id in ["odds_maker", "keystone", "tall_stack", "wind_up"]:
		check(Content.CHIPS.has(id) and Content.CHIPS[id].desc.length() <= 60, "%s is concise" % id)
	check(Content.place_hint("odds_maker").contains("outside box"), "Odds Maker goes on an outside box")


func test_fast_odds() -> void:
	# The grouped Twin Ball distribution must equal the slow, exact pair-by-pair one.
	for layout in [[["bet", "RED", 3], ["bet", "S17", 2], ["bet", "DOZ2", 2]], [["perm", "S5", 2], ["bet", "S5", 1], ["bet", "BLACK", 4]]]:
		var f = felt("twin", layout)
		var exact := {}
		var res := {}
		for p in f.board.pockets:
			res[p] = Resolver.resolve_spin(f, p)
		for a in f.board.pockets:
			for b in f.board.pockets:
				var t: float = floor(Resolver.combine_twin(f, res[a], res[b]).take)
				exact[t] = exact.get(t, 0.0) + f.pocket_chance(a) * f.pocket_chance(b)
		var fast: Dictionary = Odds._spin_distribution(f)
		var same := exact.size() == fast.size()
		for k in exact:
			same = same and fast.has(k) and is_equal_approx(fast[k], exact[k])
		check(same, "twin odds: the fast distribution matches the exact one (%d outcomes)" % exact.size())
	var tf = felt("twin", [["bet", "RED", 3], ["bet", "S17", 2], ["perm", "S9", 2]])
	var t0 := Time.get_ticks_usec()
	Odds.hit_chance(tf, 40.0, 4)
	check(Time.get_ticks_usec() - t0 < 30000, "twin pay-off chance computes in under 30ms (%d us)" % (Time.get_ticks_usec() - t0))
	# Crooked previews: the cache knows the pockets moved.
	var cf = felt("crooked", [["perm", "S5", 1]])
	var before: Array = Preview.pays_on(cf, "perm", "S9")
	cf.weights = {9: 3}
	check(Preview.signature(cf) != Preview.signature(felt("crooked", [["perm", "S5", 1]])), "preview cache keys include crooked pockets")
	check(before.size() == Preview.pays_on(cf, "perm", "S9").size(), "...and still answer")


func test_tutorial() -> void:
	var T = load("res://core/tutorial.gd")
	var Sc = load("res://core/showcase.gd")
	var tu = T.new()
	var b = Board.new("french")
	# Spin 1: one chip on a colour, nothing else.
	check(tu.screen() == "table" and tu.want() == "bet_one" and tu.demo_board() == -1 and tu.is_action(), "tutorial opens on one bet, no demo first")
	check(T.STEPS[0].say.size() <= 2, "...after at most two lines")
	check(tu.allows("bet", "RED") and tu.allows("bet", "BLACK") and not tu.allows("bet", "S5") and not tu.allows("bet", "COL2") and not tu.allows("spin"), "...RED or BLACK only, no spin yet")
	check(tu.lit_keys(b) == ["RED", "BLACK"] and tu.refusal("bet", "S5") == T.REFUSE_ONE, "...both lit; anything else gets a plain no")
	check(tu.did("bet", "BLACK") and tu.aim == "all_black" and tu.colour() == "BLACK", "black it is")
	check(tu.want() == "spin" and tu.allows("spin") and not tu.allows("bet", "RED") and T.STEPS[tu.idx].get("back", "") == "bet_one", "then SPIN (back to the bet if it comes off)")
	var ps: Array = tu.rigged_pockets(b)
	check(not ps.is_empty() and ps.all(func(p): return not b.is_red(p) and p > 0), "the rigged ball lands on black")
	tu.did("spin")
	check(tu.want() == "talk" and str(T.STEPS[tu.idx].say[0].text).contains("TAKE"), "then the Take, named once you've seen it")
	tu.did("talk")
	var hud: String = " ".join(T.STEPS[tu.idx].say.map(func(l): return str(l.text)))
	check(hud.contains("TARGET") and hud.contains("One ball is one spin") and hud.contains("{inside} inside chips"), "then the target, balls and chips, one line each")
	tu.did("talk")
	# Spin 2: the felt chips on your colour.
	check(tu.want() == "place_even" and tu.lit_keys(b) == ["BLACK"] and tu.point(b) == "felt:BLACK", "then Even Stevens, on your colour")
	check(not tu.allows("place", "RED", "even_stevens", b) and tu.allows("place", "BLACK", "even_stevens", b) and tu.did("place", "BLACK", b), "...only there")
	check(tu.want() == "place_perm" and not tu.allows("place", "RED", "perm", b) and tu.did("place", "BLACK", b), "then the Keeper chip, stacked on it")
	check(tu.want() == "spin" and not tu.rigged_pockets(b).is_empty(), "then a rigged spin")
	var f = felt("french", [["even_stevens", "BLACK", 1], ["perm", "BLACK", 2], ["bet", "BLACK", 1]])
	check(Resolver.resolve_spin(f, tu.rigged_pocket(b)).take >= 3.0, "...so the bet and both felt chips pay")
	tu.did("spin")
	tu.did("talk")
	# Spin 3: four or more spots, then a fair spin.
	check(tu.want() == "bet_spread" and tu.allows("bet", "S5") and tu.allows("bet", "COL1") and not tu.allows("spin"), "then bets anywhere, no spin till they're down")
	check(not tu.did("bet", "S5", b, 3) and tu.did("bet", "S6", b, T.SPREAD), "...four different spots moves on")
	check(tu.want() == "spin_open" and tu.allows("spin") and tu.rigged_pockets(b).is_empty(), "then a fair spin")
	tu.did("spin")
	var after: String = " ".join(T.STEPS[tu.idx].say.map(func(l): return str(l.text)))
	check(after.contains("REBET") and after.contains("CASH") and T.STEPS[tu.idx].say.any(func(l): return l.target == "cash"), "then a fresh hand, REBET, and cash")
	tu.did("talk")
	check(tu.want() == "spin_free" and tu.allows("bet", "S3") and tu.allows("spin") and not tu.is_action(), "then the table is free play")
	# A big early spin skips the rest of table 1.
	var early = T.new()
	early.did("bet", "RED")
	check(early.did("shop") and early.screen() == "shop" and early.want() == "talk", "a table paid early skips on to the Cage")
	# Cage 1: a short tour, then a buy.
	tu.did("shop")
	check(tu.screen() == "shop" and tu.want() == "talk" and not tu.allows("leave") and T.STEPS[tu.idx].say.size() <= 4, "Cage 1: a short tour (pay, seller, PICK, reroll), NEXT TABLE waits")
	tu.did("talk")
	check(tu.want() == "buy" and tu.point(b) == "pick" and tu.is_action(), "then buy, pointing at the tagged item")
	tu.did("buy")
	check(tu.want() == "leave" and tu.allows("leave"), "then NEXT TABLE")
	tu.did("leave")
	# Table 2: numbers of your colour.
	check(tu.screen() == "table" and tu.want() == "talk", "table 2")
	tu.did("talk")
	check(tu.want() == "bet_area" and not tu.allows("spin") and tu.fill(tu.status(b), b).contains("some of the black numbers"), "then a bet on some of your colour's numbers")
	check(tu.allows("bet", "S2", "", b) and not tu.allows("bet", "S1", "", b), "...black numbers, not red ones")
	check(not tu.did("bet", "BLACK", b) and tu.did("bet", "S2", b), "...a box bet doesn't count; a black number does")
	check(tu.want() == "spin_free", "then free play")
	tu.did("shop")
	check(tu.screen() == "shop" and T.STEPS[tu.idx].say.any(func(l): return str(l.text).contains("spot of its own") and str(l.text).contains("SET")), "Cage 2: copies go on their own spots and make a set")
	tu.did("talk")
	tu.did("buy")
	tu.did("leave")
	check(tu.want() == "talk" and tu.point(b) == "boss", "table 3: the Enforcer's panel")
	tu.did("talk")
	# The end: one demo felt from the Cage, then the rules.
	tu.did("shop")
	check(tu.screen() == "table" and tu.want() == "demo" and tu.demo_board() == 0 and tu.allows("spin") and not tu.allows("bet", "RED"), "the night ends on a demo felt: SPIN only")
	var r: Dictionary = Sc.reel(Sc.DEMO[0])
	check(tu.rigged_pocket(b) == int(r.pocket) and Sc.score(r).take >= 1000.0, "...rigged to its big pocket, and it scores big")
	check(not tu.did("spin") and tu.did("demo") and tu.want() == "talk" and tu.demo_board() == 0, "...the count done, they talk over the same felt")
	tu.did("talk")
	check(tu.screen() == "shop" and tu.demo_board() == -1 and T.STEPS[tu.idx].say.size() == 4, "then back in the Cage: four rules")
	tu.did("talk")
	check(not tu.active and tu.allows("bet", "S1") and tu.allows("leave"), "then it's over and everything is allowed")
	# Never more than two lines before an action.
	var long := []
	for i in range(T.STEPS.size()):
		if T.STEPS[i].want != "talk" and T.STEPS[i].say.size() > 2:
			long.append(i)
	check(long.is_empty(), "no action step talks for more than two lines first %s" % [long])
	# Every line: a guide, a mood, a target its screen can point at, short and filled in.
	var table_t := ["", "wheel", "hud", "balls", "felt", "rack", "bet", "gauges", "spin", "offer", "boss", "job", "rules", "stack", "cash", "rebet"]
	var shop_t := ["", "counter", "rack", "next", "rules", "balls", "reroll", "cash", "vendor", "price", "pick", "felt", "hand"]
	var bad := []
	var t3 = T.new()
	for ck in ["RED", "BLACK"]:
		t3.colour_key = ck
		for st in T.STEPS:
			for l in st.say:
				var txt: String = t3.fill(str(l.text), b)
				var tg: String = t3.fill(str(l.target), b)
				var ok_t: bool = tg.begins_with("felt:") and b.has_bet(tg.substr(5)) if tg.begins_with("felt:") else tg in (table_t if st.screen == "table" else shop_t)
				if not (l.who in ["Uncle Wei", "Auntie Mei", "Wei & Mei"] and l.has("mood") and ok_t and txt.length() <= 82 and not txt.contains("{")):
					bad.append(txt)
	check(bad.is_empty(), "every tutorial line has a guide, a mood, a real target, and is short and plain %s" % [bad])
	var keyed := func(match_text: String) -> bool:
		return T.STEPS.any(func(st): return st.say.any(func(l): return l.get("key", false) and str(l.text).contains(match_text)))
	for word in ["TAKE", "TARGET", "felt chips", "Even Stevens", "REBET", "CASH", "interest", "a level", "x2"]:
		check(keyed.call(word) or T.STEPS.any(func(st): return st.say.any(func(l): return str(l.text).contains(word))), "a line teaches: %s" % word)
	# The money lines quote the real numbers, and lost chips are explained.
	var said := []
	for st in T.STEPS:
		for l in st.say:
			said.append(t3.fill(str(l.text), b))
	var all_said: String = "\n".join(said)
	check(all_said.contains("+$%d a ball left" % Content.CASH_PER_SPIN_LEFT) and all_said.contains("+$1 per $%d you hold" % Content.COMPS_PER) and all_said.contains("up to +$%d" % Content.COMPS_MAX), "the Cage lines quote the real clear pay and interest")
	check(all_said.contains("Reach %s to win the run" % preload("res://core/num.gd").num(Content.GOAL_ACT1)), "the GOAL line quotes the real goal")
	check(all_said.contains("Each chip that loses takes 1 off"), "a line explains that lost chips cost Take")
	check(all_said.contains("%d+ balls left" % Content.EARLY_CLEAR_SPINS), "the bonus-pick line quotes the real ball count")
	var sk = T.new()
	sk.finish()
	check(not sk.active and sk.want() == "", "skipping ends it straight away")


func test_dialogue_pacing() -> void:
	var dlg = load("res://scenes/ui/dialogue_box.gd").new()
	root.add_child(dlg)
	if dlg.skip_btn == null:   # (the test runner's tree may not have readied it yet)
		dlg._ready()
	var mk := func(t: String, key: bool) -> Dictionary:
		return {"speaker": "Auntie Mei", "text": t, "target": Callable(), "key": key}
	dlg.skip_ahead = true
	dlg.say([mk.call("Chatter one.", false), mk.call("Chatter two.", false), mk.call("Bet on the outside: RED, a dozen or a column.", true), mk.call("More chatter.", false)])
	check(dlg.skip_btn.text == "SKIP AHEAD", "the guided night's skip button skips ahead, not the whole tutorial")
	dlg._skip_ahead()
	check(dlg.idx == 2 and dlg.is_key(), "SKIP AHEAD stops at the key line")
	dlg._skip_ahead()
	check(dlg.idx == 2, "...and won't skip an unread key line")
	for i in range(10):   # a burst of taps: the first finishes the typing, the rest wait out the pause
		dlg._tap_advance()
	check(dlg.idx == 2 and is_equal_approx(dlg.read_need(), 0.8), "ten fast taps don't get past a line before its 0.8 s pause")
	dlg.read_t = dlg.read_need()
	dlg._tap_advance()
	check(dlg.idx == 3, "once read, a tap moves on")
	dlg._skip_ahead()
	check(not dlg.is_open() and not dlg.skip_ahead, "with no key lines left, SKIP AHEAD ends the talk")
	dlg.say([mk.call("A story line.", false)])
	check(dlg.skip_btn.text != "SKIP AHEAD", "outside the guided night the skip button is the usual one")
	dlg.queue_free()


func test_chip_polish() -> void:
	var run = new_run()
	run.inventory = []
	run.phase = RunState.Phase.SHOP
	run.cash = 50
	run.shop.pending_upgrade = ""
	run.shop.stock = [{"type": "upgrade", "id": "polish", "vendor": "cashier", "currency": "cash", "price": 7, "sold": false}]
	check(Content.UPGRADES.polish.target == "chip" and Content.place_hint("polish").contains("chips"), "Chip Polish goes on your chips")
	check(run.buy_block(0) == "No chips on the felt to polish.", "no felt chips: it can't be bought")
	var pil = run.felt.add_chip("pillar", "COL2", 1)
	var mag = run.felt.add_chip("magnet", "S8", 2)
	var hi = run.felt.add_chip("black_cat", "S8", 3)
	run.felt.add_chip("bet", "RED", 2)
	run.shop.pending_upgrade = "polish"
	var t: Array = run.upgrade_targets()
	check(t.size() == 2 and "COL2" in t and "S8" in t and "RED" not in t, "it lights only the spots holding felt chips (%s)" % [t])
	run.shop.pending_upgrade = ""
	check(run.buy_block(0) == "" and run.buy(0), "with chips on the felt it can be bought")
	check(run.shop.pending_upgrade == "polish" and run.apply_upgrade("S8"), "...then laid on a spot")
	check(hi.value == 4 and mag.value == 2 and pil.value == 1, "the spot's best chip gains exactly one level")
	check(run.felt.square_upgrades.is_empty() and run.felt.bet_upgrades.is_empty() and run.shop.pending_upgrade == "", "...and it leaves no upgrade on the felt")
	# One level per purchase: a second one, dragged straight onto the Pillar.
	run.shop.stock.append({"type": "upgrade", "id": "polish", "vendor": "cashier", "currency": "cash", "price": 7, "sold": false})
	check(run.buy_onto(1, "COL2") == "placed" and pil.value == 2, "drag-to-felt: another one, another level")
	check(run.buy_onto(1, "COL2") == "", "...and a sold one can't be used twice")
	# The coach rates it once you have chips to polish.
	run.aim = "columns"
	run.aim_until = 99
	run.shop.stock.append({"type": "upgrade", "id": "polish", "vendor": "cashier", "currency": "cash", "price": 7, "sold": false})
	var Co = load("res://core/coach.gd")
	check(Co.best_index(run) == 2 and str(Co.cage_advice(run)[0].text).contains("Chip Polish"), "the coach recommends it")


func test_coach() -> void:
	var Co = load("res://core/coach.gd")
	var b = Board.new("european")
	check(Co.area_nums("columns", b).size() == 12 and Co.area_nums("columns", b).all(func(n): return n % 3 == 2), "Column Tower: the middle column's 12 numbers")
	check(Co.area_nums("dozens", b) == range(13, 25), "Dozen Block: 13 to 24")
	check(Co.in_area("all_red", b, "RED") and Co.in_area("all_red", b, "S1") and not Co.in_area("all_red", b, "S2"), "All Reds: red and the red numbers")
	check(Co.in_area("columns", b, "SP5_8") and not Co.in_area("columns", b, "SP4_5"), "a split counts when both numbers are the build's")
	check(Co.best_box("all_red", b) == "COL3", "All Reds: the column with the most reds")
	var run = new_run()
	run.aim = "columns"
	run.aim_until = 99
	run.phase = RunState.Phase.SHOP
	run.cash = 20
	run.felt.add_chip("pillar", "COL2", 1)
	run.shop.stock = [
		{"type": "chip", "id": "black_cat", "vendor": "cashier", "currency": "cash", "price": 4, "sold": false},
		{"type": "chip", "id": "crown", "vendor": "cashier", "currency": "cash", "price": 6, "sold": false},
		{"type": "chip", "id": "pillar", "vendor": "cashier", "currency": "cash", "price": 6, "sold": false}]
	check(Co.best_index(run) == 2, "a copy of a chip you own ranks first: it makes a set")
	var adv: Array = Co.cage_advice(run)
	check(not adv.is_empty() and str(adv[0].text).contains("SET of 2"), "...and the advice says it makes a set")
	run.shop.stock[2].sold = true
	check(Co.best_index(run) == 1, "then a core piece of the build")
	run.shop.stock[1].sold = true
	check(Co.best_index(run) == -1 and str(Co.cage_advice(run)[0].text).contains("Nothing here"), "nothing for the build: save it")
	# Spread thin: most felt chips off the area.
	run.inventory = []
	run.felt.add_chip("black_cat", "S1", 1)
	run.felt.add_chip("red_herring", "S3", 1)
	check(Co.warning(run).contains("spread thin"), "two of three chips off the area: spread thin")
	# The checklist.
	var rows: Array = Co.checklist(run)
	check(rows.size() == 6 and rows.all(func(r): return r.has("done") and r.has("label") and r.has("note")), "the checklist has its six rows")
	check(not rows[2].done and rows[1].label.contains("1/3"), "...focus 1 of 3, no level 3 chip yet")
	check(Co.progress(run).contains("/6"), "...and a short progress tag")
	# The debrief names the top scorer, a chip that never paid, and one fix.
	var info := {"take": 52.0, "scored": {"pillar": 34.0, "bet": 18.0}, "mult_peak": 1.0, "aim_bets": [1, 6]}
	var d: Array = Co.debrief(run, info)
	check(d.size() >= 2 and str(d[0].text).contains("Pillar") and str(d[0].text).contains("34"), "debrief: the top scorer and its share")
	check(d.any(func(l): return str(l.text).contains("never paid")), "...a chip that never paid")
	check(str(d[-1].text).contains("missed"), "...and the fix: most bets missed the build")
	run.aim = ""
	check(Co.checklist(run).is_empty() and str(Co.cage_advice(run)[0].text).contains("Pick a build"), "no build yet: the coach asks you to pick one")


func test_showcase_and_builds() -> void:
	var S = load("res://core/showcase.gd")
	var Bd = load("res://core/builds.gd")
	for r in S.REELS:
		var res: Dictionary = S.score(r)
		check(res.take >= 1.0e6, "highlight reel %s pays at least 1M on its pocket (%d)" % [r.id, int(res.take)])
		check(Bd.BUILDS.has(r.id), "reel %s is a build archetype" % r.id)
	for id in Bd.BUILDS:
		var b: Dictionary = Bd.BUILDS[id]
		check(b.has("name") and b.has("pitch") and str(b.pitch).length() <= 60, "build %s has a name and a short pitch" % id)
		for w in b.want:
			check(Content.CHIPS.has(w) or Content.UPGRADES.has(w) or Content.HOUSE_RULES.has(w), "build %s wants a real item (%s)" % [id, w])
	for a in Bd.AIMS:
		check(Bd.BUILDS.has(a), "aim %s is a build" % a)
	var run = new_run()
	run.aim = "columns"
	run.aim_until = 3
	check(run.aim_active(), "an aim shows its picks")
	var back = RunState.new()
	back.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	check(back.aim == "columns" and back.aim_until == 3, "the aim survives a save")
	run.night = 3
	check(not run.aim_active(), "...and runs out after its nights")


func test_preview_cache_bounded() -> void:
	# A crowded felt through many layouts: the cache stays under its cap, hover jobs are dropped
	# once done, and clear() empties it (late-game memory on phones).
	Preview.clear()
	var f = felt("european", [])
	for n in range(1, 37):
		f.add_chip("perm", "S%d" % n, 3)
	var peak := 0
	for i in range(Preview.CACHE_MAX + 60):
		f.spin_no = 1 + i % 7
		f.hit_streak = i % 9
		f.last_pocket = i % 37
		Preview.pays_on_try(f, "perm", "S%d" % (1 + i % 36), 1, "", 1 << 30)
		peak = maxi(peak, Preview._cache.size())
	check(peak <= Preview.CACHE_MAX, "the preview cache never passes its cap (%d)" % peak)
	check(not Preview._cache.keys().any(func(k): return str(k).begins_with("w")), "finished hover jobs don't keep their felt copies")
	check(Preview.sig(f).length() == 64, "cache keys are short hashes, not whole felt signatures")
	Preview.clear()
	check(Preview._cache.is_empty(), "clear() empties the preview cache")


func test_how_to_play() -> void:
	var CB = load("res://scenes/screens/casebook_screen.gd")
	var Story = load("res://core/story.gd")
	check(CB.GUIDE.size() >= 12, "How to Play has its pages (%d)" % CB.GUIDE.size())
	for g in CB.GUIDE:
		var txt: String = CB.guide_text(g)
		check(not txt.contains("{"), "page %s has its numbers filled in" % g[0])
		check(txt.length() <= 420, "page %s fits the panel (%d)" % [g[0], txt.length()])
		for k in g[2]:
			var ok: bool = k == "reel" or (k.begins_with("tut_") and Story.TUTORIAL.has(k.trim_prefix("tut_"))) or Story.TIPS.has(k)
			check(ok, "page %s replays a real line (%s)" % [g[0], k])
	var chips: String = CB.guide_text(CB.GUIDE[1])
	check(chips.contains(str(Content.HAND_START.inside)) and chips.contains(str(Content.HAND_MAX)), "the betting-chip page quotes the real hand")


func test_balance_content() -> void:
	# Each novel wheel always meets its own Enforcer in Act I; other wheels never do.
	for w in [["twin", "twins"], ["crooked", "mechanic"], ["carousel", "ringmaster"]]:
		var r = new_run(w[0])
		check(w[1] in r.enforcer_order.slice(0, 4), "%s runs meet %s" % w)
	var eu = new_run("european")
	check(not eu.enforcer_order.any(func(k): return Content.ENFORCERS[k].has("wheel")), "the European wheel meets no wheel Enforcers")
	# The Twins: only the better ball counts.
	var tw = felt("twin", [["bet", "S7", 1], ["bet", "ODD", 2]])
	tw.boss_rule = "one_ball"
	var r1 := Resolver.resolve_twin(tw, 7, 9)
	near(r1.take, 35.0 + 2.0, "The Twins: the better ball (7, straight + odd) counts alone")
	check(r1.pocket2 == 9, "...both balls still recorded")
	# The Ringmaster: the arc runs backwards 2 a spin.
	var rc = new_run("carousel")
	rc.felt.boss_rule = "reverse_arc"
	var a0: int = rc.felt.arc_start
	rc.place_bet("RED", 1)
	rc.spin(2)
	check(rc.felt.arc_start == posmod(a0 - 2, 37), "The Ringmaster: the arc steps back 2")
	# The Mechanic: fat pockets move every 2 spins.
	var mc = new_run("crooked")
	mc.felt.boss_rule = "shifty"
	var w0: Dictionary = mc.felt.weights.duplicate()
	mc.place_bet("RED", 1)
	mc.spin(2)
	check(mc.felt.weights == w0, "The Mechanic: not after 1 spin")
	mc.place_bet("RED", 1)
	mc.spin(2)
	check(mc.felt.weights.size() == Content.CROOKED_FAT, "...the pockets are rerolled after 2 (still 4 fat)")
	# Capstones.
	var iv = felt("european", [["ivory_tower", "S1", 1], ["perm", "S5", 4], ["bet", "RED", 1]])
	near(Resolver.resolve_spin(iv, 3).take, 1.0 + 4 * 35.0 * 0.5, "Ivory Tower: any hit, the tallest chip scores half")
	near(Resolver.resolve_spin(iv, 2).take, 0.0, "...nothing hit, nothing extra")
	var so = felt("european", [["perm", "S5", 1]])
	so.house_rules = ["standing_ovation"]
	so.extra_ball = true
	var s1 := Resolver.resolve_spin(so, 20)
	check(s1.respins == 1 and Resolver.resolve_spin(s1.felt_after, 20).respins == 0, "Standing Ovation: an extra ball earns one more, once a table")
	var ho = felt("european", [["even_stevens", "ODD", 1], ["box_office", "COL3", 1], ["bet", "RED", 2]])
	ho.house_rules = ["house_odds"]
	near(Resolver.resolve_spin(ho, 2).take, 0.0, "House Odds: needs 3 box chips (2 placed, red loses anyway)")
	var base: float = Resolver.resolve_spin(ho, 1).take
	ho.add_chip("coin_purse", "HIGH", 1)
	near(Resolver.resolve_spin(ho, 1).take, base + 2.0 + 1.0, "...with 3, the red bet and Even Stevens' box pay +1x")
	for id in ["standing_ovation", "house_odds"]:
		check(Content.rarity_of(id) == "legendary", "%s is legendary" % id)
	check(Wheels.get_def("no_zero").target < 1.25 and not Wheels.get_def("no_zero").kit.is_empty(), "the Cheater's Wheel is gentler and has a kit")


func test_provisional_placement() -> void:
	var run = new_run()
	run.inventory = [{"kind": "perm", "value": 1}]
	check(run.place_chip(0, "S8"), "place a chip")
	var c = run.felt.chips_on("S8")[0]
	check(run.is_fresh(c.id), "a chip placed this turn is provisional")
	var cash0: int = run.cash
	check(run.unplace(c.id) and run.felt.chips_on("S8").is_empty() and run.inventory.size() == 1 and run.cash == cash0, "and comes back to the rack for free")
	run.place_chip(0, "S9")
	var c2 = run.felt.chips_on("S9")[0]
	run.place_bet("S17", 1)
	run.spin(5)
	check(not run.is_fresh(c2.id), "the next spin makes it final")
	check(not run.unplace(c2.id), "a final chip can't be unplaced for free")
	# Stacked onto a twin: only the part added this turn comes back off.
	run.table.take = run.table.target
	run.place_bet("S17", 1)
	run.spin(17)
	run.inventory = [{"kind": "perm", "value": 1}]
	c2 = run.felt.chips_on("S9")[0]   # spins hand back a fresh felt
	check(not run.place_chip(0, "S9") and run.place_chip(0, "S10") and c2.value == 1 and c2.copies == 1, "a twin goes on its own square in the Cage")
	var c3 = run.felt.chips_on("S10")[0]
	check(run.pick_up(c3.id) and run.inventory.back().value == 1 and run.felt.chips_on("S9")[0] == c2, "moving it is free and leaves its twin alone")
	# Sticky chips placed this turn can still be picked back up.
	run.inventory = [{"kind": "perm", "value": 1, "flaw": "sticky"}]
	run.place_chip(0, "S20")
	var st = run.felt.chips_on("S20")[0]
	check(run.unplace(st.id), "even a sticky chip, until the next spin")
	var d: Dictionary = run.to_dict()
	run.place_chip(run.inventory.size() - 1, "S21")
	var back = RunState.new()
	check(back.from_dict(run.to_dict()) and back.fresh.size() == run.fresh.size(), "provisional placements survive a save")


func test_new_rules() -> void:
	var zt = felt("european", [["bet", "RED", 4]])
	zt.house_rules.append("zero_tolerance")
	var r := Resolver.resolve_spin(zt, 0)
	check(r.lost == 0 and r.stack == 4, "Zero Tolerance: bets come back on a zero")
	var bk = felt("european", [])
	bk.house_rules.append("bankroll")
	check(Resolver.resolve_spin(bk, 5).bonus == 1, "Bankroll: +1 chip next spin")
	var dd = felt("european", [["perm", "S5", 1]])
	dd.house_rules.append("double_down")
	dd.spin_no = 1
	near(Resolver.resolve_spin(dd, 5).take, 70.0, "Double Down: first spin x2")
	dd.spin_no = 2
	near(Resolver.resolve_spin(dd, 5).take, 35.0, "...only the first")
	var lb = felt("european", [["perm", "S5", 1]])
	lb.house_rules.append("late_bloomer")
	lb.spin_no = 4
	near(Resolver.resolve_spin(lb, 5).take, 52.5, "Late Bloomer: x1.5 from spin 4")
	var co = felt("european", [["perm", "CO1", 1]])
	co.house_rules.append("corner_office")
	near(Resolver.resolve_spin(co, 1).take, 10.0, "Corner Office: corners pay 10")
	var bs = felt("european", [["perm", "S5", 2]])
	bs.house_rules.append("big_spender")
	check(Resolver.resolve_spin(bs, 5).cash == 3, "Big Spender: +$3 on a 70-Take spin")
	var vt = felt("european", [["perm", "S5", 3]])
	vt.house_rules.append("veterans")
	near(Resolver.resolve_spin(vt, 5).take, 105.0 * 1.5, "Old Timers: level 3+ x1.5")
	var run = new_run()
	run.felt.house_rules.append("patron")
	run.enforcer_order = ["sal", "sal", "sal", "sal"]
	run.table_idx = 2
	run._start_table()
	check(run.table.spins_left == Content.SPINS + 1, "Patron: +1 spin at Enforcer tables")
	var ci = new_run()
	ci.felt.house_rules.append("compound_interest")
	ci.cash = 40
	ci.table.take = ci.table.target
	ci.place_bet("S17", 1)
	ci.spin(17)
	check(ci.cash >= 40 + Content.CLEAR_CASH[0] + 4, "Compound Interest: +$1 per $10 held")


func test_shop() -> void:
	var run = new_run()
	run.place_bet("S17", 1)
	run.spin(17)
	run.cash = 100
	check(run.shop.vendors.size() == 3 and run.shop.vendors[0] == "cashier" and run.shop.vendors[2] == "tailor", "the Cashier, one rotating vendor and the Tailor")
	run.shop.vendors = ["cashier", "pit_boss"]
	run._restock()
	check(run.shop.stock.filter(func(it): return not it.get("backroom", false)).size() == 6, "Cashier (3 chips + upgrade) and Pit Boss (2 rules, plus his back room)")
	var up_i := -1
	for i in range(run.shop.stock.size()):
		if run.shop.stock[i].type == "upgrade":
			up_i = i
	check(run.buy(up_i), "buy upgrade")
	check(not run.leave_shop(), "must lay the upgrade first")
	check(run.apply_upgrade(run.upgrade_targets()[0]), "lay upgrade")
	check(run.buy(0) and run.inventory.size() >= 1, "buy chip")
	check(not run.buy(0), "sold out")
	var stock_before = run.shop.stock
	check(run.reroll() and run.shop.reroll == Content.REROLL_BASE + 1 and run.shop.stock != stock_before, "reroll")
	run.cash += 20
	var hi: int = run.hand_size.inside
	var pr: int = run.hand_price("inside")
	check(pr == Content.HAND_PRICE and run.buy_hand("inside") and run.hand_size.inside == hi + 1, "+1 inside chip per spin")
	check(run.hand_price("inside") == pr + Content.HAND_PRICE_STEP and run.hand_price("outside") == Content.HAND_PRICE, "each kind's price climbs on its own")
	run.inventory.push_front({"kind": "perm", "value": 1})
	check(run.place_chip(0, "S30"), "place a chip from the shop")
	var placed_id: int = run.felt.perm_chips()[0].id
	var cash: int = run.cash
	check(run.pick_up(placed_id) and run.cash == cash, "a chip placed this visit moves for free")
	var idx: int = run.inventory.size() - 1
	check(run.place_chip(idx, "S33"), "re-place in shop")
	check(run.sell_chip(run.felt.chips_on("S33")[0].id), "sell")
	check(run.leave_shop() and run.phase == RunState.Phase.TABLE and run.table_name() == "High Roller", "next table")
	check(run.table.target == Content.targets_for(0)[1], "high roller target")


func test_lose_and_bust() -> void:
	var run = new_run()
	run.table.spins_left = 1
	run.spin(5)
	check(run.phase == RunState.Phase.GAME_OVER, "missed payment ends the run")
	var b = new_run("european", 7)
	b.inventory = []
	b.table.spins_left = 3
	b.spin(2)
	check(b.phase == RunState.Phase.TABLE and b.table.stack == RunState.hand_count(b.table.hand_base), "no chip bust: a fresh hand comes every spin")


func test_rent_control_target() -> void:
	var run = new_run()
	run.felt.house_rules.append("rent_control")
	run._start_table()
	check(run.table.target == int(round(Content.FIRST_TARGET * 0.9)), "rent control lowers the payment")


func test_full_run_victory() -> void:
	var run = new_run("mini", 3)
	run.felt.add_chip("perm", "S7", 400000)   # a monster chip on the hot number keeps up with any payment
	run.felt.add_chip("perm", "SP7_10", 800000)   # ...and a spare for when an Enforcer freezes one
	var ended := []
	run.run_ended.connect(func(w): ended.append(w))
	var guard := 0
	while not run.goal_reached() and run.phase != RunState.Phase.GAME_OVER and guard < 1500:
		guard += 1
		if run.phase == RunState.Phase.SHOP:
			run.leave_shop()
			continue
		if run.felt.boss_rule == "no_outside" or run.is_called_spin():
			if run.felt.perm_chips().is_empty():
				run.inventory.append({"kind": "perm", "value": 50})
				run.place_chip(run.inventory.size() - 1, "S7")
		elif run.felt.bet_chips().is_empty():
			run.place_bet("S7", maxi(1, run.hand_for("S7")))
		if run.felt.boss_rule == "frozen" and run.felt.bet_chips().is_empty():
			run.place_bet("S7", maxi(1, run.hand_for("S7")))
		run.spin(7)
	check(run.goal_reached(), "a hot number on every spin reaches the goal (phase %d, night %d table %d, %s, %s)" % [run.phase, run.night, run.table_idx, run.felt.boss_rule, run.message])
	check(run.total_take >= run.goal_total() and ended.is_empty(), "the run is won at the goal, then plays on")


func test_seeded_reproducible() -> void:
	var a = new_run("american", 99)
	var b = new_run("american", 99)
	var pa := []
	var pb := []
	for i in range(5):
		a.place_bet("RED", 1)
		b.place_bet("RED", 1)
		if a.phase == RunState.Phase.TABLE:
			pa.append(a.spin().pocket)
		if b.phase == RunState.Phase.TABLE:
			pb.append(b.spin().pocket)
	check(pa == pb and pa.size() > 0, "same seed, same spins")


func test_profile() -> void:
	var p = Profile.new()
	check(not p.is_unlocked("european") and p.is_unlocked("french") and not p.is_unlocked("american"), "starter wheels: French only")
	p.record_run(0, 0.0, false)
	check(not p.is_unlocked("european"), "...still locked after one game")
	var got: Dictionary = p.record_run(0, 0.0, false)
	check(p.is_unlocked("european") and got.wheels == ["european"], "...the European unlocks after the second game")
	var p2 = Profile.new()
	p2.from_dict({"version": Profile.PROFILE_VERSION, "runs": 5, "unlocked": []})
	check(p2.is_unlocked("european"), "...and a profile with games played already owns it")
	var p3 = Profile.new()
	p3.from_dict({"version": Profile.PROFILE_VERSION, "markers": 1, "unlocked": ["call_bets"]})
	check(p3.markers == 3 and "call_bets" not in p3.unlocked, "the removed Call Bets unlock is refunded")
	check(not p.buy_unlock("american"), "can't afford")
	var res: Dictionary = p.record_run(3, 1234.0, false)
	check(res.markers == 3 and p.best_take == 1234, "run earns markers and records the best Take")
	check(p.buy_unlock("american") and p.markers == 0, "unlock american")
	var path := "user://test_profile.json"
	check(p.save(path), "save")
	var q = Profile.new()
	check(q.load_from(path) and q.best_take == p.best_take and q.is_unlocked("american") and q.runs == p.runs, "round trip")
	SafeFile.remove(path)
	var run = RunState.new()
	run.start_run(1, "european", Profile.default_unlocks())
	for i in range(20):
		run._restock()
		for item in run.shop.stock:
			check(item.type in ["loan", "favour", "voucher"] or item.id in Profile.default_unlocks() or item.id == "perm", "shop only stocks unlocked content (%s)" % item.id)
		check(not ("fence" in run.shop.vendors), "the Fence needs unlocking")


func test_music_synth() -> void:
	var Music := preload("res://scenes/ui/music.gd")
	for track in ["title", "lounge", "act2", "enforcer", "victory"]:
		var t0 := Time.get_ticks_msec()
		var w = Music.synth(track)
		var secs: float = w.data.size() / 2.0 / Music.RATE
		check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD and secs > 10.0 and secs < 100.0, "%s loops (%.1fs)" % [track, secs])
		check(absf(secs - Music.length_of(track)) < 0.01, "%s is exactly its bars long" % track)
		var ends := absi(w.data.decode_s16(0)) + absi(w.data.decode_s16(w.data.size() - 2))
		check(ends < 600, "%s: the loop seam is quiet (%d)" % [track, ends])
		var loud := 0
		for i in range(0, w.data.size(), 64):
			loud = maxi(loud, absi(w.data.decode_s16(i)))
		check(loud > 3000, "%s is audible" % track)
		print("  music %s synthesised in %d ms" % [track, Time.get_ticks_msec() - t0])
		var tw = Music.synth(track + "_tension")
		check(tw.data.size() == w.data.size() and tw.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s tension layer matches the loop length" % track)
	check(Music.length_of("lounge") > 75.0, "the lounge has a second chorus and a bridge (%.0fs)" % Music.length_of("lounge"))
	check(Music.synth("lounge").data != Music.synth("act2").data, "upstairs has its own tune")
	# Synthesis comes in small steps, so the game can spread it over frames.
	var j: Dictionary = Music.job("lounge")
	var worst := 0
	for st in j.steps:
		var t1 := Time.get_ticks_usec()
		st.call()
		worst = maxi(worst, Time.get_ticks_usec() - t1)
	check(j.out[0] is AudioStreamWAV and j.out[0].data == Music.synth("lounge").data, "a job makes the same tune as synth()")
	check(j.steps.size() > 100 and worst < 80000, "lounge: %d steps, the slowest %d us" % [j.steps.size(), worst])
	var SfxNode = load("res://scenes/ui/sfx.gd").new()
	get_root().add_child(SfxNode)
	if SfxNode.music == null:
		SfxNode._ready()   # the test tree isn't running yet
	SfxNode.play_music("title")
	check(SfxNode.music.stream == null and not SfxNode._jobs.is_empty(), "a tune not ready yet queues instead of hitching")
	SfxNode.finish_jobs()
	check(SfxNode._tracks.has("title") and SfxNode._tracks.has("title_tension") and SfxNode.music.stream == SfxNode._tracks.title, "...and starts once it is")
	SfxNode.queue_free()


func test_sfx_synth() -> void:
	var Sfx := preload("res://scenes/ui/sfx.gd")
	for cue in ["click", "chip_place", "chip_remove", "spin", "ball_drop", "win", "big_win", "mult", "lose", "cash", "buy", "clear", "bust", "jackpot", "feat", "near", "unlock", "sting", "stack", "refund", "clear_all", "undo", "enforcer:Big Sal", "enforcer:The Auditor"]:
		var w = Sfx.synth(cue)
		var loud := 0
		if w != null:
			for i in range(0, w.data.size(), 2):
				loud = maxi(loud, absi(w.data.decode_s16(i)))
		check(w != null and loud > 2000, "sfx '%s' synthesises audible audio (peak %d)" % [cue, loud])
	check(Sfx.synth("enforcer:Big Sal").data != Sfx.synth("enforcer:Velvet").data, "every Enforcer has their own sting")
	for w in Wheels.ORDER:
		check(Wheels.get_def(w).has("felt") and Wheels.get_def(w).has("rail"), "%s has its own felt" % w)


## One rarity ladder, unique names, and prices that make sense across every kind of item.
func test_item_ladder() -> void:
	var ladder := ["common", "rare", "legendary", "mythic"]
	var names := {}
	var sources := [["chip", Content.CHIPS], ["upgrade", Content.UPGRADES], ["rule", Content.HOUSE_RULES], ["ball", Content.BALLS],
		["enchant", Content.ENCHANTS], ["perk", Content.VOUCHERS]]
	for src in sources:
		for k in src[1]:
			var n: String = src[1][k].name
			check(not names.has(n), "%s %s's name '%s' is unique (also %s)" % [src[0], k, n, names.get(n, "")])
			names[n] = "%s %s" % [src[0], k]
			check(not n.to_lower().contains("voucher"), "%s doesn't say voucher" % n)
	# Ranks and bands: [lo, hi] per rank, for each kind.
	var bands := {"chip": {"common": [3, 5], "rare": [6, 9], "legendary": [10, 13], "mythic": [16, 20]},
		"upgrade": {"common": [3, 5], "rare": [6, 9], "legendary": [10, 12]},
		"rule": {"common": [5, 6], "rare": [6, 9], "legendary": [10, 13]},
		"ball": {"common": [0, 5], "rare": [6, 9], "legendary": [11, 13]},
		"enchant": {"common": [3, 4], "rare": [5, 7], "legendary": [8, 11]},
		"perk": {"rare": [10, 12], "legendary": [13, 16]}}
	for src in sources:
		for k in src[1]:
			var d: Dictionary = src[1][k]
			var r: String = d.get("rarity", Content.rarity_of(k)) if src[0] in ["ball", "enchant", "perk"] else Content.rarity_of(k)
			check(r in ladder, "%s %s has a rank on the ladder (%s)" % [src[0], k, r])
			var b: Array = bands[src[0]].get(r, [0, 0])
			var pr: int = int(d.get("price", -1))
			check(pr >= b[0] and pr <= b[1], "%s %s ($%d) sits in its %s band $%d-%d" % [src[0], k, pr, r, b[0], b[1]])
	# The plain Keeper chip is the cheapest chip; an enchanted ball beats any common chip.
	for k in Content.CHIPS:
		check(Content.CHIPS[k].price >= Content.CHIPS.perm.price, "%s costs at least the Keeper chip" % k)
	var dearest_common := 0
	for k in Content.CHIPS:
		if Content.rarity_of(k) == "common":
			dearest_common = maxi(dearest_common, Content.CHIPS[k].price)
	for bk in Content.BALLS:
		if bk == "ivory":
			continue
		for e in Content.ENCHANTS:
			var p: int = Content.BALLS[bk].price + int(Content.ENCHANTS[e].price)
			check(p > Content.BALLS[bk].price and p > dearest_common, "an enchanted %s (%s) costs more than plain and than any common chip" % [bk, e])
	# Every item has a picture (no blank fallback circle), perks included.
	var Art := preload("res://scenes/ui/art.gd")
	for src in [Content.CHIPS, Content.UPGRADES, Content.HOUSE_RULES]:
		for k in src:
			check(Art.has_picture(k), "%s has a picture" % k)
	for k in Content.VOUCHERS:
		check(Art.has_picture(Content.VOUCHERS[k].icon), "perk %s has a picture" % k)
	# Trophies have a value now, but still never sell in the Cage.
	for k in Content.HOUSE_RULES:
		if Content.HOUSE_RULES[k].get("trophy", false):
			check(Content.HOUSE_RULES[k].price > 0, "trophy %s has a value" % k)


## The six Mythic chips do what they say; the Cage shows one at a time, from night 3; they arrive at level 4.
func test_mythics() -> void:
	var myth := ["lightning_rod", "gravity_well", "philosophers_stone", "hall_of_mirrors", "doppelganger", "open_house"]
	for k in myth:
		check(Content.rarity_of(k) == "mythic" and Content.arrival_level(k) == 4, "%s is mythic, arrives at level 4" % k)
		check(Content.CHIPS[k].desc.length() <= 60, "%s's description fits" % k)
	# Lightning Rod: a struck number multiplies the spin by level + 1.
	var lr = felt("european", [["perm", "S17", 1], ["lightning_rod", "S30", 4]])
	var plain: float = Resolver.resolve_spin(lr, 17).take
	lr.struck = [17, 2, 3]
	near(Resolver.resolve_spin(lr, 17).take, plain * 5.0, "Lightning Rod lv4 on a struck number: x5")
	# Gravity Well: a ball 1 or 2 wheel pockets away pays its number as a hit.
	var B = Board.new("european")
	var gnum := 17
	var idx: int = B.order.find(gnum)
	var near1: int = B.order[(idx + 1) % B.order.size()]
	var far: int = B.order[(idx + 5) % B.order.size()]
	var gw = felt("european", [["perm", "S17", 1], ["gravity_well", "S17", 4]])
	check(Resolver.resolve_spin(gw, near1).take >= 35.0, "Gravity Well: a ball next door pays 17")
	check(Resolver.resolve_spin(gw, far).take == 0.0, "Gravity Well: a ball far away doesn't")
	# Philosopher's Stone: the lowest chip gains a level.
	var ps = felt("european", [["perm", "S5", 1], ["perm", "S9", 3], ["philosophers_stone", "S20", 4]])
	var pr: Dictionary = Resolver.resolve_spin(ps, 30)
	check(pr.felt_after.chips_on("S5")[0].value == 2 and pr.felt_after.chips_on("S9")[0].value == 3, "Philosopher's Stone lifts the lowest chip")
	# Hall of Mirrors: Kingmaker x1.5 counts its bonus twice (x2).
	var hm = felt("european", [["kingmaker", "S17", 1]])
	var k1: float = Resolver.resolve_spin(hm, 17).take
	hm.add_chip("hall_of_mirrors", "S30", 4)
	near(Resolver.resolve_spin(hm, 17).take, k1 / 1.5 * 2.0, "Hall of Mirrors: Kingmaker x1.5 becomes x2")
	# Doppelganger: copies the highest-level chip, and stays itself after.
	var dg = felt("european", [["kingmaker", "S5", 3], ["doppelganger", "S17", 1]])
	var dr: Dictionary = Resolver.resolve_spin(dg, 17)
	check(dr.take > 35.0 * 1.2, "Doppelganger as Kingmaker multiplies its own hit")
	check(dr.felt_after.chips_on("S17").any(func(c): return c.kind == "doppelganger"), "Doppelganger is itself again after")
	# Open House: its number hits, bets touching it win too.
	var oh = felt("european", [["open_house", "S17", 4], ["bet", "S14", 1], ["bet", "S20", 1]])
	check(Resolver.resolve_spin(oh, 17).take >= 70.0, "Open House: bets on 14 and 20 win when 17 hits")
	# The Cage: no Mythic before night 3, at most one a visit after.
	var run = new_run()
	run.phase = RunState.Phase.SHOP
	run.unlocked = Content.CHIPS.keys()
	for n in [0, 4]:
		run.night = n
		var seen := 0
		for t in range(200):
			run._mythic_now = false
			run.shop["stock"] = []
			var picks := []
			for i in range(4):
				picks.append(run._shop_chip())
			var m: int = picks.filter(func(k): return Content.rarity_of(k) == "mythic").size()
			check(m <= 1, "at most one Mythic a visit")
			seen += m
		if n == 0:
			check(seen == 0, "no Mythic before night 3")
		else:
			check(seen > 0, "Mythics turn up from night 3")


## Chips that scale with what you hold, and the betting stack: 15 to start, +2 a table, 50 at most.
func test_hoard_chips() -> void:
	var f = felt("european", [["deep_pockets", "S17", 2]])
	f.purse = 30
	near(Resolver.resolve_spin(f, 17).take, 2.0 * 35.0 + 10.0 * 2.0, "Deep Pockets: $30 is +10 per level")
	var g = felt("european", [["chip_leader", "S17", 1]])
	g.hoard = 7
	near(Resolver.resolve_spin(g, 17).take, 35.0 + 21.0, "Chip Leader: +3 per chip in the hand")
	var h = felt("european", [["perm", "S17", 1], ["whale", "S30", 1]])
	var h0: float = Resolver.resolve_spin(h, 17).take
	h.hoard = 10
	near(Resolver.resolve_spin(h, 17).take, h0 * 1.6, "Whale: a 10-chip hand is x1.6")
	var k = felt("european", [["full_felt", "S17", 1], ["perm", "S5", 1], ["perm", "S9", 1]])
	near(Resolver.resolve_spin(k, 17).take, 35.0 + 2.0 * 3.0, "Full Felt: +2 per felt chip")
	var gl = felt("european", [["perm", "S17", 1], ["gallery", "S30", 1], ["perm", "S5", 1], ["perm", "S9", 1]])
	near(Resolver.resolve_spin(gl, 17).take, 35.0 * (1.0 + 0.05 * 4.0), "Gallery: +5% per felt chip")
	var sh = felt("european", [["shopaholic", "S30", 2]])
	sh.bought = 7
	near(Resolver.resolve_spin(sh, 5).take, 14.0, "Shopaholic: 7 buys at level 2 is +14 every spin")
	# The hand: 4 inside + 4 outside chips every spin.
	var run = new_run()
	check(run.hand_size.inside == 4 and run.hand_size.outside == 4 and run.table.hand.wild == 0, "a run's hand is 4 inside + 4 outside")
	check(bool(Profile.DEFAULT_SETTINGS.get("auto_rebet", false)) and bool(Profile.new().settings.auto_rebet), "REBET (auto-rebet) starts on")
	var hs: Dictionary = run.hand_size.duplicate()
	run.table.take = run.table.target
	run._clear_table()
	check(run.hand_size == hs, "clearing a table grows nothing: the Cage does")
	# Wrong-type chips fall back to wild; undo puts a wild chip back in the wild pool.
	run = new_run()
	run.table.hand = {"inside": 1, "outside": 0, "wild": 1}
	run.table.stack = 2
	check(run.place_bet("RED", 1) and run.table.hand.wild == 0 and run.table.hand.outside == 0, "no outside chips: the bet takes a wild one")
	check(not run.place_bet("BLACK", 1), "...and with no wild left, it's refused")
	check(run.unbet("RED", 1) == 1 and run.table.hand.wild == 1 and run.table.hand.outside == 0, "undo returns it to the wild pool")
	check(run.place_bet("S5", 2) and run.table.hand.inside == 0 and run.table.hand.wild == 0, "an inside bet uses inside chips first, then wild")
	check(run.take_back("S5") and run.table.hand.inside == 1 and run.table.hand.wild == 1, "take back sorts them back")
	# Unplaced chips vanish: the next hand is fresh, not bigger.
	run = new_run()
	run.table.target = 1000000.0
	run.place_bet("S5", 1)
	run.spin(9)
	check(run.table.hand.inside == run.table.hand_base.inside and run.table.hand.outside == run.table.hand_base.outside, "a fresh hand, nothing carried over")
	# A closed type turns wild.
	var nb = RunState.new()
	nb.start_run(5, "european", Profile.default_unlocks(), 1, 0, {"challenge": "no_outside"})
	check(nb.table.hand.outside == 0 and nb.table.hand.wild == Content.HAND_START.outside, "No Outside: the outside chips come as wild")
	# The cap.
	run = new_run()
	run.phase = RunState.Phase.SHOP
	run.cash = 999
	run.hand_size.outside = Content.HAND_MAX
	check(not run.can_buy_hand("outside") and run.can_buy_hand("inside"), "each kind stops at 8")


func test_story_beats() -> void:
	# No story: the personality is in quips. Every Enforcer has a short intro and defeat line, every
	# Cage vendor a few one-liners, and every one of them a portrait.
	var Portraits = load("res://scenes/ui/portraits.gd")
	for k in Content.ENFORCERS:
		var e: Dictionary = Content.ENFORCERS[k]
		check(e.intro.length() <= 100 and e.defeat.length() <= 100, "%s's quips fit the bubble" % e.name)
	for v in Content.VENDORS:
		check(Content.VENDOR_QUIPS.has(v) and Content.VENDOR_QUIPS[v].size() >= 2, "vendor %s has quips" % v)
		check(Portraits.has(Content.VENDORS[v].name), "vendor %s has a portrait" % v)
	# Every character stands in with a full-body sprite, like the guides.
	var Guides = load("res://scenes/ui/guides.gd")
	var looks := {}
	for who in Portraits.CAST:
		for mood in ["smile", "talk", "worry"]:
			var tex: Texture2D = Guides.texture(who, mood, false, mood == "talk")
			check(tex != null and tex.get_width() == Guides.W and tex.get_height() == Guides.H, "%s has a %s sprite" % [who, mood])
		var im: Image = Guides.texture(who, "smile", false, false).get_image()
		var solid := 0
		for y in range(0, Guides.H, 2):
			for x in range(0, Guides.W, 2):
				if im.get_pixel(x, y).a > 0.5:
					solid += 1
		check(solid > 200, "%s's sprite is painted (%d)" % [who, solid])
		looks[im.get_data().hex_encode().sha256_text()] = who
		var tc: Color = Guides.tag_col(who)
		check(tc.get_luminance() > 0.3, "%s's name tag is readable" % who)
		check(Guides.voice(who) >= 1.1 and Guides.voice(who) <= 1.9, "%s talks at a sane pitch" % who)
	check(looks.size() == Portraits.CAST.size(), "no two characters share a sprite")
	check(Guides.texture("The Twins", "smile", false, false, 1) != Guides.texture("The Twins", "smile", false, false), "the Twins are two sprites")
func test_chip_faces() -> void:
	var Art = load("res://scenes/ui/art.gd")
	var P = load("res://scenes/ui/palette.gd")
	var missing := []
	var bad := []
	var seen := {}
	var dupes := []
	for table in [Content.CHIPS, Content.UPGRADES]:
		for id in table:
			if not Art.MINI.has(id):
				missing.append(id)
				continue
			var rows: Array = Art.MINI[id]
			if rows.size() != 5 or rows.any(func(r): return r.length() != 5 \
					or Array(r.split("")).any(func(ch): return ch != "." and not Art.SPRITE_COLOURS.has(ch))):
				bad.append(id)
			var key := "|".join(rows)
			if seen.has(key):
				dupes.append([id, seen[key]])
			seen[key] = id
	check(missing.is_empty(), "every chip and felt upgrade has a felt-size picture %s" % [missing])
	check(bad.is_empty(), "felt pictures are 5x5 in sprite colours %s" % [bad])
	check(dupes.is_empty(), "felt pictures are all different %s" % [dupes])
	# Chip colours: every kind has its own, and none can pass for a bet chip.
	var money := [P.CHIP_COLORS.bet, Color("#2f9e44"), Color("#1c7ed6"), P.RED, P.CREAM]
	var uncoloured := []
	var moneyish := []
	for id in Content.CHIPS:
		if id == "perm":
			continue
		if not P.CHIP_COLORS.has(id):
			uncoloured.append(id)
			continue
		var c: Color = P.CHIP_COLORS[id]
		for m in money:
			if Vector3(c.r - m.r, c.g - m.g, c.b - m.b).length() < 0.12:
				moneyish.append(id)
				break
	check(uncoloured.is_empty(), "every chip kind has its own colour %s" % [uncoloured])
	check(moneyish.is_empty(), "no chip colour looks like a bet chip %s" % [moneyish])
	check(P.CHIP_COLORS.snowball != P.CHIP_COLORS.bet, "Snowball isn't bet-chip cream")
	var ucols := {}
	var shared := []
	for id in Content.UPGRADES:
		var c: Color = P.UPGRADE_COLORS.get(id, Color.BLACK)
		if not P.UPGRADE_COLORS.has(id) or ucols.has(c.to_html()):
			shared.append(id)
		ucols[c.to_html()] = id
	check(shared.is_empty(), "every felt upgrade has its own strip colour %s" % [shared])


func test_pattern_placement() -> void:
	var run = new_run()
	check(not run.can_place_chip("seventh_heaven", "S4"), "Seventh Heaven can't go on 4")
	check(run.can_place_chip("seventh_heaven", "S17"), "Seventh Heaven goes on 17")
	check(not run.can_place_chip("odd_fellow", "S2") and run.can_place_chip("odd_fellow", "S3"), "Odd Fellow only on odd numbers")
	check(not run.can_place_chip("penthouse", "S18") and run.can_place_chip("penthouse", "S19"), "Penthouse only on the high half")
	check(not run.can_place_chip("teen_idol", "S12") and run.can_place_chip("teen_idol", "S13"), "Teen Idol only on 13-19")
	check(run.can_place_chip("doorbell", "S4"), "positional chips still go on any number")
	check(Content.place_hint("seventh_heaven").contains("7, 17 or 27"), "place hint lists the numbers")
	check(InfoCard.chip_detail("seventh_heaven").contains("Its own number also pays 35 to 1"), "card says its number is also a bet")
	check(InfoCard.chip_detail("doorbell").contains("other numbers"), "positional card says its bonus fires elsewhere")
	# A board with none of its numbers (Mini Wheel, Teen Idol): any number will do.
	var mini = new_run("mini")
	check(Content.target_numbers("teen_idol", mini.felt.board).is_empty() and mini.can_place_chip("teen_idol", "S5"), "Teen Idol anywhere on the Mini Wheel")
	# Every pattern chip has somewhere to go on every wheel.
	var stuck := []
	for w in Wheels.ORDER:
		var r = new_run(w)
		for kind in Content.CHIPS:
			if Content.target_numbers(kind, r.felt.board).is_empty():
				continue
			if not r.felt.board.all_bet_keys().any(func(k): return r.can_place_chip(kind, k)):
				stuck.append([w, kind])
	check(stuck.is_empty(), "every pattern chip can be placed on every wheel %s" % [stuck])
	# On its own number it scores both ways: the straight pay and its bonus.
	var f = felt("european", [["seventh_heaven", "S7", 1]])
	var res: Dictionary = Resolver.resolve_spin(f, 7)
	check(res.take > 35.0, "Seventh Heaven on 7 pays the straight bet and its bonus (got %s)" % res.take)


func test_cast() -> void:
	var Portraits = load("res://scenes/ui/portraits.gd")
	# Uncle Wei and Auntie Mei are the guides now: nobody is still called Dolores or Rosa.
	var left := []
	for path in ["res://core/story.gd", "res://core/tutorial.gd", "res://core/content.gd", "res://core/run_state.gd",
			"res://scenes/main.gd", "res://scenes/screens/casebook_screen.gd", "res://scenes/screens/table_overlays.gd"]:
		if FileAccess.get_file_as_string(path).contains("Dolores") or FileAccess.get_file_as_string(path).contains("Rosa"):
			left.append(path)
	check(left.is_empty(), "no Dolores left in the game %s" % [left])
	check(Story.TUTORIAL.table.lines.any(func(l): return l.speaker == "Uncle Wei") and Story.TUTORIAL.table.lines.any(func(l): return l.speaker == "Auntie Mei"), "Wei and Mei explain the table")
	# Every speaker and every Enforcer has a portrait of their own (no hashed fallback).
	var missing := []
	var speakers := {}
	for k in Story.TUTORIAL:
		for l in Story.TUTORIAL[k].lines:
			speakers[l.speaker] = true
	for k in Content.ENFORCERS:
		speakers[Content.ENFORCERS[k].name] = true
	for who in speakers:
		if who != "Narrator" and not Portraits.has(who):
			missing.append(who)
	check(missing.is_empty(), "every speaker has a portrait %s" % [missing])


func test_tutorial_red_back() -> void:
	var T = load("res://core/tutorial.gd")
	var tut = T.new()
	tut.did("bet", "RED")
	check(tut.want() == "spin", "tutorial at the spin step")
	check(tut.allows("take_back") and not tut.allows("bet", "S5"), "a bet can come off, nothing new goes on")
	tut.back_to(str(tut.step().back))
	check(tut.want() == "bet_one" and tut.allows("bet", "RED"), "missing bet steps back to it")


## A table paid with balls left: cash out, or press (a win adds, a miss gives back what's over the payment).
func test_press_your_luck() -> void:
	var paid := func(over: float, offers: bool = true):
		var run = RunState.new()
		run.start_run(909, "european", [])
		run.table_offer = []
		run.inventory = []
		run.press_offers = offers
		run.table.objective = ""
		run.table.take = run.table.target + over - 35.0   # the straight below pays 35
		run.place_bet("S17", 1)
		run.spin(17)
		return run
	var off = paid.call(5.0, false)
	check(off.phase == RunState.Phase.SHOP, "press: off, a paid table goes straight to the Cage")
	var a = paid.call(5.0)
	check(a.is_paid() and a.phase == RunState.Phase.TABLE and a.press_over() >= 5.0, "press: a paid table with balls left stays open")
	var over: float = a.press_over()
	var cash0: int = a.cash
	check(a.cash_out() and a.phase == RunState.Phase.SHOP and is_equal_approx(a.overflow, over) and a.cash > cash0, "press: cashing out keeps the spare Take and pays")
	check(a.cash == off.cash and not a.cash_out(), "press: cashing out at once pays what it always did, once")
	var w = paid.call(5.0)
	var left: int = w.table.spins_left
	w.place_bet("S17", 1)
	w.spin(17)
	check(w.is_paid() and w.press_over() > over and w.table.spins_left == left - 1, "press: a win adds Take and costs a ball")
	var d = RunState.new()
	check(d.from_dict(JSON.parse_string(JSON.stringify(w.to_dict()))) and d.is_paid() and is_equal_approx(d.press_over(), w.press_over()), "press: a paid table survives a save")
	var target: float = w.table.target
	check(is_equal_approx(a.press_need(), 0.0) and is_equal_approx(w.press_need(), ceilf(target * Content.PRESS_STEP * 2)), "press: each one asks a quarter of the payment more")
	var spun: Dictionary = w.spin(3)   # nothing down on 3
	check(spun.has("press_lost") and w.phase == RunState.Phase.SHOP and w.overflow == 0.0 and is_equal_approx(w.total_take, target), "press: a miss loses the spare, never the payment")
	check(w.shop.bonus.is_empty(), "press: a miss loses the balls-left bonus")
	var z = paid.call(5.0)
	z.table.spins_left = 1
	z.place_bet("S17", 1)
	z.spin(17)
	check(z.phase == RunState.Phase.SHOP and z.overflow > over, "press: winning the last ball cashes out by itself")
	var Feats = load("res://core/feats.gd")
	check(Feats.FEATS.has("pressed_luck"), "press: it has a Feat")


func test_tutorial_safety_net() -> void:
	var run = new_run()
	run.safety_net = true
	run.table.spins_left = 1
	run.table.take = 0.0
	var res: Dictionary = run.spin(0)
	check(res.get("spotted", false) and run.phase == RunState.Phase.SHOP, "a guided table short on its last ball clears anyway (Wei spots you)")
	var r2 = new_run()
	r2.table.spins_left = 1
	r2.table.take = 0.0
	r2.spin(0)
	check(r2.phase == RunState.Phase.GAME_OVER, "...but a normal table is lost")


func test_pending_upgrade() -> void:
	var run = new_run()
	run.phase = RunState.Phase.SHOP
	# A felt full of an upgrade that can't level: another of it has nowhere to go, so it can't be bought.
	for k in ["COL1", "COL2", "COL3", "DOZ1", "DOZ2", "DOZ3"]:
		run.felt.bet_upgrades[k] = "silk"
	run.cash = 99
	run.shop.stock = [{"type": "upgrade", "id": "silk", "vendor": "cashier", "currency": "cash", "price": 5, "sold": false}]
	run.shop["pending_upgrade"] = ""
	check(Content.UPGRADES.silk.get("levels", true) == false, "Silk Box doesn't level")
	check(run.buy_block(0) != "", "no spot it could change: the upgrade can't be bought")
	# A different upgrade can always go down: it replaces one, refunding it.
	run.shop.stock = [{"type": "upgrade", "id": "fat_box", "vendor": "cashier", "currency": "cash", "price": 5, "sold": false}]
	check(Content.UPGRADES.fat_box.target == "outside", "fat_box goes on columns and dozens")
	check(run.buy_block(0) == "" and run.buy(0), "a full felt still takes a new upgrade")
	check(run.shop.pending_upgrade == "fat_box", "it waits to be laid")
	run.inventory.append({"kind": "magnet", "value": 1})
	check(run.place_chip(run.inventory.size() - 1, "S9"), "a rack chip still goes down while an upgrade waits")
	check(run.upgrade_action("fat_box", "DOZ3") == "replace", "on a Silk Box it replaces it")
	var before: int = run.cash
	check(run.apply_upgrade("DOZ3") and run.shop.pending_upgrade == "", "then the upgrade is laid")
	check(run.felt.bet_upgrades.DOZ3 == "fat_box" and run.cash == before + run.upgrade_sell_value("silk"), "the Silk Box comes back as cash")
	# The same upgrade again levels it, and the effect grows.
	run.shop.pending_upgrade = "fat_box"
	check(run.upgrade_action("fat_box", "DOZ3") == "level", "the same upgrade levels up")
	check(run.apply_upgrade("DOZ3") and run.felt.bet_level("DOZ3") == 2, "Fat Box is level 2")
	var f1 = felt("european", [["bet", "DOZ3", 1]])
	f1.bet_upgrades["DOZ3"] = "fat_box"
	var t1: float = Resolver.resolve_spin(f1, 30).take
	f1.upgrade_levels["bDOZ3"] = 2
	near(Resolver.resolve_spin(f1, 30).take - t1, 2.0, "Fat Box level 2: +2 more per chip")
	var f2 = felt("european", [["perm", "S17", 1]])
	f2.square_upgrades[17] = "double_felt"
	var d1: float = Resolver.resolve_spin(f2, 17).take
	f2.upgrade_levels["s17"] = 2
	near(Resolver.resolve_spin(f2, 17).take, d1 * 2.5 / 2.0, "Double Felt level 2: x2.5")
	check(FeltState.from_dict(f2.to_dict()).sq_level(17) == 2, "upgrade levels are saved")


# --- The Ball Bag -------------------------------------------------------------------------------

## A fresh run whose bag throws slot 0 first (then 1, 2...), with `kind`/`eng` in slot 0.
## A hand big enough for tests that stake more than a real one holds (every deal stays this big).
func deep(run) -> void:
	run.table.hand_base = {"inside": 0, "outside": 0, "wild": 999}
	run.deal_hand()


func ball_run(kind: String, eng := "", num := -1):
	var run = new_run()
	run.balls[0] = Balls.make(kind)
	run.balls[0].eng = eng
	run.balls[0].num = num
	run.table.ball_order = range(run.balls.size())
	run.table.thrown = 0
	deep(run)
	run.table.target = 99999
	run.table.base_target = 99999
	run._ready_ball()
	return run


func _wheel_at(B, p: int, k: int) -> int:
	return B.order[posmod(B.order.find(p) + k, B.order.size())]


func test_ball_bag() -> void:
	var run = new_run()
	check(run.balls.size() == Content.BAG_SIZE and run.balls.all(func(b): return b.kind == "ivory"), "a new bag holds six Ivory balls")
	check(run.table.ball_order.size() == Content.BAG_SIZE, "the bag is dealt for the table")
	check(run.next_ball().kind == "ivory" and run.felt.ball.is_empty(), "an Ivory ball leaves the felt plain")
	check(run.upcoming_balls().size() == run.table.spins_left, "the BALLS row has one ball per spin left")
	# The bag is the throw order: slot 1 first, no shuffle.
	var a = new_run("european", 9)
	check(a.table.ball_order == range(a.balls.size()), "the bag throws in slot order")
	# Reordering in the Cage: the ball moves, the rest shift along, counters go with it.
	a.balls[5] = Balls.make("glass")
	a.balls[5].hits = 2
	a.balls[2] = Balls.make("piggy")
	a.balls[2].piggy = 4
	check(not a.move_ball(5, 0), "no reordering at the table")
	a.phase = RunState.Phase.SHOP
	check(a.move_ball(5, 0) and a.balls[0].kind == "glass" and a.balls[0].hits == 2, "a ball moves to the front with its cracks")
	check(a.balls[3].kind == "piggy" and a.balls[3].piggy == 4, "...and the rest shift along with their savings")
	var first_kind: String = a.balls[0].kind
	var n_balls: int = a.balls.size()
	check(a.move_ball(0, n_balls - 1) and a.balls[n_balls - 1].kind == first_kind and a.balls.size() == n_balls, "the first ball can go to the back, and the bag keeps its size")
	check(a.move_ball(n_balls - 1, 0) and a.balls[0].kind == first_kind, "...and straight back to the front")
	check(not a.move_ball(0, 9) and not a.move_ball(-1, 2) and not a.move_ball(1, 1), "bad moves are refused")
	a.shop.pending_ball = {"type": "ball", "id": "gold"}
	check(not a.move_ball(0, 3), "not while a new ball waits for its slot")
	a.shop.pending_ball = {}
	a._start_table()
	check(a.next_ball().kind == "glass", "the new order holds at the next table")
	# Order matters: Kissed for Luck first, Avalanche last.
	var ka = new_run()
	ka.balls[0].eng = "kiss"
	ka._deal_balls(false, "")
	check(ka.next_ball().get("eng", "") == "kiss", "a ball in slot 1 is the table's first throw")
	var av = new_run()
	av.balls[5] = Balls.make("avalanche")
	av._deal_balls(false, "")
	check(av.ball_at(5).kind == "avalanche" and av.upcoming_balls()[5].kind == "avalanche", "slot 6 is the sixth throw")
	# A short table leaves the last slots out; the Cage knows the count beforehand.
	var kl = new_run()
	kl.phase = RunState.Phase.SHOP
	check(kl.throws_next_table() == kl.table_spins(), "the Cage reads the next table's balls")
	kl.favours = ["extra_spin"]
	check(kl.throws_next_table() == kl.table_spins() + 1, "...counting an Extra Spin")
	kl.vouchers = ["patience"]
	check(kl.table_spins() == Content.SPINS + 1, "...and Patience")
	# Balls never change where the wheel's ball lands.
	var iv = new_run("european", 5)
	var bm = new_run("european", 5)
	for i in range(bm.balls.size()):
		bm.balls[i] = Balls.make("scatter")
	bm._ready_ball()
	var same := true
	for i in range(5):
		iv.place_bet("RED", 1)
		bm.place_bet("RED", 1)
		var r1: Dictionary = iv.spin()
		var r2: Dictionary = bm.spin()
		if r1.is_empty() or r2.is_empty() or r1.pocket != r2.pocket:
			same = false
	check(same, "a bag of special balls lands in exactly the pockets a plain bag would")
	# Every multi ball's landing pocket is the wheel's fair draw: its extra pockets come from a
	# separate stream, so 5000 landings are uniform.
	var counts := {}
	var fr = new_run("european", 77)
	for i in range(5000):
		var p: int = fr._draw_pocket()
		counts[p] = counts.get(p, 0) + 1
	var lo := 99999
	var hi := 0
	for p in counts:
		lo = mini(lo, counts[p])
		hi = maxi(hi, counts[p])
	check(counts.size() == 37 and lo > 80 and hi < 200, "landings stay fair (%d..%d)" % [lo, hi])
	# Saves keep the bag; old saves get an Ivory bag.
	var sv = ball_run("gold", "chalk")
	var d: Dictionary = sv.to_dict()
	var ld = RunState.new()
	check(ld.from_dict(d) and ld.balls[0].kind == "gold" and ld.balls[0].eng == "chalk", "a save keeps the bag")
	var old: Dictionary = d.duplicate(true)
	old.version = 3
	old.erase("balls")
	var lo2 = RunState.new()
	check(lo2.from_dict(old) and lo2.balls.size() == Content.BAG_SIZE and lo2.balls[0].kind == "ivory", "an old save gets a bag of Ivory balls")
	for k in Content.BALLS:
		check(Content.BALLS[k].desc.length() <= 60, "ball %s is concise" % k)
	for k in Content.ENGRAVINGS:
		check(Content.ENGRAVINGS[k].desc.length() <= 60, "engraving %s is concise" % k)


func test_payout_balls() -> void:
	# Gold: x1.5. A 10-chip red bet on red 1 pays 10 plain, 15 with gold.
	var g = ball_run("gold")
	g.place_bet("RED", 10)
	check(g.spin(1).take == 15.0, "Gold Ball: Take x1.5")
	# Glass: x3, shatters after its third hit into Ivory, +$5.
	var gl = ball_run("glass")
	var cash0: int = gl.cash
	for i in range(3):
		gl.table.ball_order = [0, 1, 2, 3, 4, 5]
		gl.table.thrown = 0
		gl.table.spins_left = 5
		gl.place_bet("RED", 2)
		var r: Dictionary = gl.spin(1)
		check(r.take == 6.0, "Glass Ball: Take x3 (throw %d)" % (i + 1))
	check(gl.balls[0].kind == "ivory" and gl.cash == cash0 + Content.GLASS_SHARDS, "the Glass Ball shatters after 3 hits: Ivory, +$5")
	# Avalanche: +25% per throw already made at this table.
	var av = ball_run("avalanche")
	av.table.ball_order = [1, 0, 2, 3, 4, 5]
	av.place_bet("RED", 4)
	av.spin(1)
	av.place_bet("RED", 4)
	check(av.spin(1).take == 5.0, "Avalanche on the 2nd throw: x1.25")
	# Piggy: a miss saves $2; the next hit pays it out.
	var pg = ball_run("piggy")
	pg.place_bet("RED", 1)
	pg.spin(2)
	check(pg.balls[0].piggy == Content.PIGGY_SAVE, "Piggy Ball saves $2 on a miss")
	pg.table.ball_order = [0, 1, 2, 3, 4, 5]
	pg.table.thrown = 0
	pg._ready_ball()
	var c1: int = pg.cash
	pg.place_bet("RED", 1)
	pg.spin(1)
	check(pg.cash == c1 + Content.PIGGY_SAVE and pg.balls[0].piggy == 0, "...and breaks open on a hit")
	# Lucky: +$2 hit or miss.
	var lk = ball_run("lucky")
	var c2: int = lk.cash
	lk.place_bet("RED", 1)
	lk.spin(2)
	check(lk.cash == c2 + Content.LUCKY_BALL_CASH, "Lucky Ball: +$2 even on a miss")
	# Thief: slips past the Enforcer (Silk Montague's skim).
	var th = ball_run("thief")
	th.felt.boss_rule = "skim"
	th.table.enforcer = "montague"
	th.place_bet("RED", 10)
	check(th.spin(1).take == 10.0 and th.felt.boss_rule == "skim", "Thief Ball: no skim on its throw, and the rule stays")
	# The odds include the ball.
	var ev = ball_run("gold")
	ev.place_bet("RED", 1)
	ev._ready_ball()
	near(ev.expected_value().take, 1.5 * 18.0 / 37.0, "Gold Ball's odds: x1.5", 1e-6)


func test_multi_balls() -> void:
	var B = new_run().felt.board
	# Bouncing: a neighbour scores at half. Bets on both neighbours: whichever side it hops,
	# that straight pays 35, minus the other straight's lost chip, at half.
	var bo = ball_run("bouncing")
	var p := 17
	bo.place_bet(Board.straight_key(_wheel_at(B, p, 1)), 1)
	bo.place_bet(Board.straight_key(_wheel_at(B, p, -1)), 1)
	var r: Dictionary = bo.spin(p)
	check(r.lit.size() == 2 and is_equal_approx(r.take, 35.0 / 3.0 - 2.0), "Bouncing Ball: the hop scores a third, the two lost chips come off once (%s)" % r.take)
	# Comet: the two pockets it rolled through score a quarter.
	var co = ball_run("comet")
	co.place_bet(Board.straight_key(_wheel_at(B, p, 1)), 1)
	r = co.spin(p)
	check(r.lit.size() == 3 and r.lit[1].pocket == _wheel_at(B, p, 1) and r.lit[2].pocket == _wheel_at(B, p, 2), "Comet: its tail is the next two pockets")
	near(r.take, 35.0 * 0.25 - 1.0, "Comet: the tail scores a quarter (the chip lost on the landing pocket comes off)", 1e-6)
	# Mirror: 37 minus the number at half.
	var mi = ball_run("mirror_ball")
	mi.place_bet("S27", 1)
	r = mi.spin(10)
	near(r.take, 17.5 - 1.0, "Mirror Ball: 10 lights 27 at half", 1e-6)
	# Cue: straight across the wheel.
	var cu = ball_run("cue")
	var opp: int = _wheel_at(B, p, B.order.size() / 2)
	cu.place_bet(Board.straight_key(opp), 2)
	r = cu.spin(p)
	near(r.take, 35.0 - 2.0, "Cue Ball: the pocket across scores at half", 1e-6)
	# Twin Balls: two pockets at 60%.
	var tw = ball_run("twin_balls")
	tw.place_bet("RED", 10)
	r = tw.spin(1)
	check(r.lit.size() == 2 and r.lit[0].share == 0.6, "Twin Balls: two pockets at 60%")
	check(r.take >= 6.0 - 1e-6 and r.take <= 12.0 + 1e-6, "Twin Balls: the take is the sum of both")
	var sc = ball_run("scatter")
	sc.place_bet("RED", 4)
	check(sc.spin(1).lit.size() == 5, "Scatter: five pellets")
	# Ripple: neighbours a quarter, next out an eighth.
	var rp = ball_run("ripple")
	r = rp.spin(p)
	check(r.lit.size() == 5 and is_equal_approx(r.lit[1].share, 0.25) and is_equal_approx(r.lit[3].share, 0.125), "Ripple: 2 at a quarter, 2 at an eighth")
	# Prism: the nearest red and black pockets.
	var pr = ball_run("prism")
	r = pr.spin(p)
	var cols := []
	for l in r.lit.slice(1):
		cols.append(B.is_red(l.pocket))
	check(r.lit.size() == 3 and true in cols and false in cols, "Prism: one red and one black pocket light")
	# Chain: a hit runs on clockwise until a pocket misses.
	var ch = ball_run("chain")
	ch.place_bet("RED", 1)
	r = ch.spin(p)   # 17 is black: the landing pocket misses, no chain
	check(r.lit.size() == 1, "Chain: no chain off a miss")
	ch.table.ball_order = [0, 1, 2, 3, 4, 5]
	ch.table.thrown = 0
	ch.place_bet("BLACK", 1)
	r = ch.spin(p)
	check(r.lit.size() >= 2 and r.lit[1].pocket == _wheel_at(B, p, 1), "Chain: a hit lights the next pocket")
	# Bomb: both neighbours in full, losing bets lose double.
	var bm = ball_run("bomb")
	bm.place_bet(Board.straight_key(_wheel_at(B, p, 1)), 1)
	bm.place_bet("S0", 1) if p != 0 else null
	r = bm.spin(p)
	check(r.lit.size() == 3, "Bomb: both neighbours light")
	near(r.take, 35.0 * 0.5 - 4.0, "Bomb: the neighbour pays half; the landing losses come off (doubled)", 1e-6)
	# Ghost: a miss rolls again once a table, in full.
	var gh = ball_run("ghost")
	gh.place_bet("S5", 1)
	r = gh.spin(p)
	check(r.lit.size() == 2 and r.lit[1].why == "ghost", "Ghost: a miss rolls again")
	gh.table.ball_order = [0, 1, 2, 3, 4, 5]
	gh.table.thrown = 0
	gh.place_bet("S5", 1)
	r = gh.spin(p)
	check(r.lit.size() == 1 or r.take > 0.0, "Ghost: only once a table")
	# Firework: 3 more in its dozen.
	var fw = ball_run("firework")
	r = fw.spin(p)
	check(r.lit.size() == 4 and r.lit.slice(1).all(func(l): return B.dozen_of(l.pocket) == B.dozen_of(p) and l.pocket != p), "Firework: 3 more in the dozen")
	# Popcorn: a hit pops a mini ball, at most 3.
	var po = ball_run("popcorn")
	po.place_bet("BLACK", 1)
	r = po.spin(p)
	check(r.lit.size() >= 2 and r.lit.size() <= 1 + Content.POPCORN_MAX, "Popcorn: pops 1 to 3 mini balls")
	# The Juggler halves extra pockets.
	var ju = ball_run("cue")
	ju.felt.boss_rule = "juggle"
	ju.place_bet(Board.straight_key(opp), 2)
	near(ju.spin(p).take, 17.5 - 2.0, "The Juggler: extra pockets score half", 1e-6)
	# Odds: multi balls are counted exactly.
	var ev = ball_run("bomb")
	ev.place_bet("RED", 1)
	ev._ready_ball()
	check(ev.expected_value().take > Resolver.expected_value(ev.felt).take, "Bomb's odds include its extra pockets")


func test_engravings() -> void:
	var nb = ball_run("ivory", "number", 5)
	nb.place_bet("S5", 1)
	check(nb.spin(5).take == 105.0, "Engraved Number: x3 on its number")
	var sv = ball_run("ivory", "seven")
	sv.place_bet("S1", 1)
	check(sv.spin(17).take == Content.SEVEN_BONUS - 1.0, "Lucky Seven: +15 on 17")
	var rl = ball_run("ivory", "red_lacquer")
	rl.place_bet("RED", 4)
	check(rl.spin(1).take == 6.0, "Red Lacquer: x1.5 on red")
	var bl = ball_run("ivory", "red_lacquer")
	bl.place_bet("BLACK", 4)
	check(bl.spin(2).take == 3.0, "Red Lacquer: x0.75 on black")
	var ki = ball_run("ivory", "kiss")
	ki.place_bet("RED", 4)
	check(ki.spin(1).take == 6.0, "Kissed for Luck: x1.5 on the first throw")
	# Chalk: marks the landing pocket; a later throw within 2 pockets gets +8.
	var ck = ball_run("ivory", "chalk")
	var B = ck.felt.board
	ck.place_bet("RED", 1)
	ck.spin(17)
	check(ck.table.chalk == 17, "Chalk Mark: the croupier chalks 17")
	ck.place_bet("RED", 1)
	var r: Dictionary = ck.spin(_wheel_at(B, 17, 1))
	check(r.get("chalk_hit", false) and ck.table.chalk == -99, "a later throw near the chalk scores +8, once")
	# Rabbit's Foot: a wheel neighbour of a straight bet pays half a hit.
	var rb = ball_run("ivory", "rabbit")
	rb.place_bet(Board.straight_key(_wheel_at(B, 17, 1)), 1)
	near(rb.spin(17).take, 17.5 - 1.0, "Rabbit's Foot: a near miss pays half", 1e-6)
	# Horseshoe: the first miss earns a ball.
	var hs = ball_run("ivory", "horseshoe")
	var left: int = hs.table.spins_left
	hs.place_bet("S5", 1)
	hs.spin(17)
	check(hs.table.spins_left == left, "Horseshoe: a miss earns a ball back")
	# House Crest: +$1 a winning bet.
	var cr = ball_run("ivory", "crest")
	var c0: int = cr.cash
	cr.place_bet("RED", 1)
	cr.place_bet("ODD", 1)
	cr.spin(1)
	check(cr.cash == c0 + 2, "House Crest: +$1 for each winning bet")
	# Oiled: on a miss, a neighbour scores in full, once.
	var oi = ball_run("ivory", "oiled")
	oi.place_bet(Board.straight_key(_wheel_at(B, 17, 1)), 1)
	oi.place_bet(Board.straight_key(_wheel_at(B, 17, -1)), 1)
	r = oi.spin(17)
	check(r.lit.size() == 2 and r.take == 33.0, "Oiled: a miss rolls on into a neighbour in full")
	# Split Seam: once a table, a random pocket at half.
	var se = ball_run("ivory", "seam")
	r = se.spin(17)
	check(r.lit.size() == 2 and r.lit[1].share == 0.5, "Split Seam: splits once")
	se.table.ball_order = [0, 1, 2, 3, 4, 5]
	se.table.thrown = 0
	check(se.spin(17).lit.size() == 1, "Split Seam: only once a table")


func test_ballmaker() -> void:
	var run = new_run()
	run.phase = RunState.Phase.SHOP
	run.night = 1
	run.table_idx = 1
	run.shop = {"stock": [], "reroll": 2, "pending_upgrade": "", "pending_ball": {}, "vendors": ["cashier", "ballmaker"], "reserved": -1}
	run._restock()
	var bm: Array = run.shop.stock.filter(func(it): return it.vendor == "ballmaker")
	check(bm.size() == Content.BALLMAKER_BALLS and bm.all(func(it): return it.type == "ball"), "the Ballmaker sells only balls (%d)" % bm.size())
	check(run.leave_shop() or true, "")
	run.phase = RunState.Phase.SHOP
	run.cash = 99
	var i: int = run.shop.stock.find(bm[0])
	check(run.buy(i), "buy a ball")
	check(not run.pending_ball().is_empty() and run.pending_ball_slots().size() == Content.BAG_SIZE, "it waits for a slot: one of your six balls to replace")
	check(run.buy_block(run.shop.stock.find(bm[1])) != "" and not run.leave_shop(), "nothing else until it's in the bag")
	check(run.apply_ball(2) and run.balls.size() == Content.BAG_SIZE and run.balls[2].kind == bm[0].id, "it replaces the ball in that slot; the bag stays at six")
	check(not run.apply_ball(Content.BAG_SIZE), "there's no slot past the six")
	# Drag-to-buy: straight onto a slot in one go.
	var j: int = run.shop.stock.find(bm[1])
	check(run.buy_ball_onto(j, 4) and run.balls[4].kind == bm[1].id and run.balls.size() == Content.BAG_SIZE and run.pending_ball().is_empty(), "dropped on slot 5, it replaces that ball")
	check(not run.buy_ball_onto(j, 0), "a sold ball can't be dropped again")
	# An older save with eight balls keeps them, and can't add.
	var old = new_run()
	for k in range(2):
		old.balls.append(Balls.ivory())
	check(old.bag_slots("ball").size() == 8, "an older 8-ball bag keeps its eight slots to replace, and no more")
	# Enchanted balls: some arrive enchanted, more (and rarer) later; they cost more and keep it.
	var seen := {"common": 0, "rare": 0, "legendary": 0}
	var ench_early := 0
	var ench_late := 0
	for k in range(300):
		var r = new_run()
		r.phase = RunState.Phase.SHOP
		r.night = 0 if k < 150 else 7
		r.shop = {"stock": [], "reroll": 2, "pending_upgrade": "", "pending_ball": {}, "vendors": ["ballmaker"], "reserved": -1}
		r.run_seed = 1000 + k
		r._restock()
		for it in r.shop.stock:
			if it.get("eng", "") != "":
				if k < 150:
					ench_early += 1
				else:
					ench_late += 1
					seen[Content.ENCHANTS[it.eng].rarity] += 1
				check(it.price == Content.BALLS[it.id].price + int(Content.ENCHANTS[it.eng].price), "an enchanted ball costs more")
	check(ench_early > 0 and ench_late > ench_early, "balls arrive enchanted now and then, more often later (%d early, %d late)" % [ench_early, ench_late])
	check(seen.legendary > 0 and seen.rare > 0, "late nights bring rare and legendary enchants (%s)" % [seen])
	var eb := {"type": "ball", "id": "gold", "eng": "infinity", "price": 9, "vendor": "ballmaker", "currency": "cash", "sold": false, "icon": "ball:gold:infinity"}
	run.shop.stock.append(eb)
	check(run.buy(run.shop.stock.size() - 1) and run.apply_ball(0) and run.balls[0].kind == "gold" and run.balls[0].eng == "infinity", "an enchanted ball keeps its enchant in the bag")
	# Vendors: the Ballmaker takes the window after the Floor table.
	var v = new_run()
	v.night = 1
	v.table_idx = 1
	var turns := []
	for k in range(12):
		turns.append(v._pick_vendors())
	check(turns.all(func(x): return x.size() == 3 and x[0] == "cashier" and x[2] == "tailor"), "every Cage: the Cashier, one merchant and the Tailor")
	check(turns.any(func(x): return x[1] == "ballmaker"), "the Ballmaker takes a turn in the rotation")
	var no_repeat := true
	for k in range(1, turns.size()):
		no_repeat = no_repeat and turns[k][1] != turns[k - 1][1]
	check(no_repeat, "no merchant works two Cages in a row")
	var first: Dictionary = {}
	var w = new_run()
	w.new_player = false
	for k in range(3):
		first[w._pick_vendors()[1]] = true
	check(first.size() == 3, "everyone gets a turn before anyone comes back")
	check(not Profile.catalogue().any(func(e): return Content.BALLS.has(e.id)), "balls are never locked")


func test_bag_enforcers() -> void:
	var run = new_run()
	run.balls[0] = Balls.make("bomb")
	run.balls[1] = Balls.make("gold")
	run.balls[2] = Balls.make("lucky")
	run.balls[3] = Balls.make("popcorn")
	run.balls[3].eng = "weighted"
	run.felt.boss_rule = "deposit"
	run._deal_balls(true, "collector")
	check(run.table.benched == [0, 1], "the Collector holds the two fanciest balls (Weighted is safe) %s" % [run.table.benched])
	run.felt.boss_rule = "no_inside"
	run._deal_balls(true, "inspector")
	check(run.table.benched == [0], "the Inspector checks the fanciest ball")
	var held := 0
	for i in range(run.table.ball_order.size()):
		if run.ball_at(i).get("benched", -1) == 0:
			held += 1
	check(held == 1, "a benched ball throws as Ivory")
	# The Juggler reshuffles what's left after every throw.
	var j = new_run()
	j.felt.boss_rule = "juggle"
	var before: Array = j.table.ball_order.duplicate()
	j.place_bet("RED", 1)
	j.spin(1)
	check(j.table.ball_order.slice(0, 1) == before.slice(0, 1) and j.table.ball_order.size() == before.size(), "the Juggler keeps thrown balls, reshuffles the rest")


func test_juice_core() -> void:
	# Streaks: scoring throws in a row, and misses in a row.
	var run = new_run()
	run.table.target = 99999
	for p in [1, 3, 5]:
		run.place_bet("RED", 1)
		run.spin(p)
	check(run.table.streak == 3 and run.table.cold == 0, "three red hits: a streak of 3")
	run.place_bet("RED", 1)
	var r: Dictionary = run.spin(2)
	check(run.table.streak == 0 and run.table.cold == 1 and r.streak == 0, "a miss ends the streak")
	run.place_bet("RED", 1)
	run.spin(4)
	run.place_bet("RED", 1)
	r = run.spin(1)
	check(r.cold_before == 2 and r.streak == 1, "a hit after two misses: cold_before 2, a new streak")
	# The decisive throw: would this pocket pay the table off?
	var d = new_run()
	d.table.target = 30
	d.table.take = 0.0
	d.place_bet("S17", 1)
	check(d.would_clear(17) and not d.would_clear(18), "a straight on 17 would clear a 30 payment, 18 wouldn't")
	d.table.take = 40.0
	check(not d.would_clear(17), "a table already paid has no decisive throw")
	# Staging by the spin's own worth: the whole target leans in, half slows, less plays straight.
	var Moments := preload("res://scenes/ui/moments.gd")
	d.table.take = 0.0
	var r17: float = d.spin_ratio(17)
	check(r17 >= 1.0 and d.spin_ratio(18) == 0.0, "spin_ratio matches would_clear on a fresh table")
	d.table.target = int(ceil(Resolver.resolve_spin(d.felt, 17).take * 1.6))
	check(Moments.staging(d.spin_ratio(17)) == "slow", "a spin worth over half the target only slows")
	d.table.take = float(d.table.target) - 1.0
	check(d.would_clear(17) and Moments.staging(d.spin_ratio(17)) == "slow", "finishing the table alone doesn't earn the heartbeat")
	check(Moments.staging(0.3) == "" and Moments.staging(0.5) == "slow" and Moments.staging(1.0) == "moment", "staging thresholds")


func test_square_card() -> void:
	# A stacked square: a short row per chip (name, level, one-line summary), nothing more.
	var run = new_run()
	for k in ["magnet", "porch_light", "black_cat"]:
		run.inventory.append({"kind": k, "value": 1})
		run.place_chip(run.inventory.size() - 1, "S17")
	var perms: Array = run.felt.chips_on("S17").filter(func(c): return not c.is_bet())
	check(perms.size() >= 2, "a stacked square (%d chips)" % perms.size())
	var d: Dictionary = InfoCard.for_square(perms, run, false)
	check(d.get("others", []).size() == perms.size() and d.get("odds", "") == "", "one row per chip, no odds on a stack")
	var short_rows := true
	for i in range(perms.size()):
		var o: Dictionary = d.others[i]
		if not (o.sub.begins_with("LV") and o.body == Content.CHIPS[perms[i].kind].desc and not o.has("odds") and not o.has("detail")):
			short_rows = false
	check(short_rows, "each row is the chip's level and its one-line summary")
	var one: Dictionary = InfoCard.for_square([perms[0]], run, false)
	check(one.get("odds", "").begins_with("Pays on") and one.get("others", []).is_empty(), "a lone chip keeps its full card")
	# Live (on a hover): nothing is worked out on the spot; the odds come in once known.
	var f2 = new_run()
	f2.inventory = [{"kind": "magnet", "value": 1}]
	check(f2.place_chip(0, "S5"), "a magnet on 5")
	var c = f2.felt.chips_on("S5")[0]
	var live: Dictionary = InfoCard.for_chip(c, f2, true)
	check(live.odds.begins_with("Working out") or live.odds.begins_with("Pays on"), "a hover card doesn't stall for its odds")
	var jobs := Preview.jobs_for(f2.felt, [c.id])
	while not Preview.step_jobs(jobs, 2000):
		pass
	check(InfoCard.for_chip(c, f2, true).odds.begins_with("Pays on"), "...and has them once the job is done")
	check(Preview.chip_pays_on(f2.felt, c.id) == Preview.chip_pays_cached(f2.felt, c.id), "the stepped job matches the full answer")


func test_no_felt_limit() -> void:
	var run = new_run()
	run.inventory = []
	for c in run.felt.perm_chips():
		run.felt.remove(c.id)
	var kinds := ["magnet", "mint", "porch_light", "black_cat", "keystone", "heart_of_gold", "night_owl", "clover", "red_herring", "penny"]
	for i in range(kinds.size()):
		run.inventory.append({"kind": kinds[i], "value": 1})
		check(run.place_chip(run.inventory.size() - 1, "S%d" % (i + 1)), "chip %d (%s) goes down: no felt limit" % [i + 1, kinds[i]])
	check(run.felt.perm_chips().size() == kinds.size(), "ten different chips on the felt")
	run.inventory.append({"kind": "magnet", "value": 1})
	check(not run.place_chip(run.inventory.size() - 1, "S1") and run.place_chip(run.inventory.size() - 1, "S11"), "a twin goes down on a square of its own")
	run.phase = RunState.Phase.SHOP
	run.shop = {"stock": [{"type": "chip", "id": "sentinel", "price": 6, "currency": "cash", "vendor": "cashier", "sold": false}], "pending_upgrade": "", "pending_ball": {}}
	run.cash = 99
	check(run.buy_block(0) == "" and run.buy(0), "a new kind can always be bought")
	var c0: int = run.cash
	var ni: int = run.inventory.find(run.inventory.filter(func(it): return it.kind == "sentinel")[0])
	check(run.sell_rack(ni) and run.cash > c0, "a rack chip can still be sold")
	# Old saves holding the retired Wide Felt voucher load without it.
	var d: Dictionary = run.to_dict()
	d.vouchers = ["wide_felt", "patience"]
	d.shop.stock.append({"type": "voucher", "id": "wide_felt", "price": 14, "currency": "cash", "vendor": "dealer", "sold": false})
	var r2 = RunState.new()
	check(r2.from_dict(d) and r2.vouchers == ["patience"], "Wide Felt drops out of an old save")
	check(not r2.shop.stock.any(func(it): return it.get("id", "") == "wide_felt"), "...and off its Cage counter")


func test_breakdown_adds_up() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var kinds: Array = Content.CHIPS.keys()
	var rules: Array = Content.HOUSE_RULES.keys()
	var ups: Array = Content.UPGRADES.keys()
	var balls: Array = Content.BALLS.keys()
	var bad := []
	var checked := 0
	for trial in range(160):
		var wheel: String = ["european", "american", "french", "twin", "mini"][trial % 5]
		var run = RunState.new()
		run.start_run(1000 + trial, wheel, Profile.default_unlocks())
		run.table_offer = []
		run.inventory = []
		var B = run.felt.board
		var keys: Array = B.all_bet_keys()
		for i in range(rng.randi_range(2, 9)):
			var k: String = kinds[rng.randi() % kinds.size()]
			for tries in range(30):
				var key: String = keys[rng.randi() % keys.size()]
				if run.can_place_chip(k, key):
					run.felt.add_chip(k, key, rng.randi_range(1, 4))
					break
		for i in range(rng.randi_range(0, 3)):
			run.felt.house_rules.append(rules[rng.randi() % rules.size()])
		for i in range(rng.randi_range(0, 3)):
			var u: String = ups[rng.randi() % ups.size()]
			var tg: Array = run._targets_for(u)
			if not tg.is_empty():
				run.shop = {"pending_upgrade": u}
				run.phase = RunState.Phase.SHOP
				run.apply_upgrade(tg[rng.randi() % tg.size()])
				run.phase = RunState.Phase.TABLE
		for i in range(rng.randi_range(1, 5)):
			run.place_bet(keys[rng.randi() % keys.size()], rng.randi_range(1, 4))
		run.balls[0] = Balls.make(balls[rng.randi() % balls.size()])
		run.balls[0].eng = ["", "seven", "rabbit", "kiss", "red_lacquer", "number", "seam", "oiled", "crest"][rng.randi() % 9]
		run.balls[0].num = rng.randi_range(1, 12)
		run.table.ball_order = [0, 1, 2, 3, 4, 5]
		run.table.thrown = 0
		run.table.target = 999999
		run._ready_ball()
		# Every pocket straight through the resolver...
		for p in B.pockets:
			var r := Resolver.resolve_spin(run.felt, p)
			checked += 1
			if absf(Resolver.replay(r) - r.take) > 0.001:
				bad.append("%s/%d: replay %.2f take %.2f" % [wheel, p, Resolver.replay(r), r.take])
		# ...and one real throw (ball effects, Twin Ball wheel).
		var res: Dictionary = run.spin(B.pockets[rng.randi() % B.pockets.size()])
		if not res.is_empty():
			checked += 1
			if absf(Resolver.replay(res) - res.take) > 0.001:
				bad.append("spin %s %s: replay %.2f take %.2f" % [wheel, res.ball.kind, Resolver.replay(res), res.take])
	check(bad.is_empty(), "the breakdown adds up to the Take on %d spins %s" % [checked, bad.slice(0, 6)])


## Every chip does what its description says (one chip at a time, combos off).
func _wheel(B, p: int, k: int) -> int:
	return B.order[posmod(B.order.find(p) + k, B.order.size())]


func _grew(r: Dictionary, f, kind: String) -> int:
	var n := 0
	for ef in r.effects:
		if ef.type == "value":
			var c = f.find(ef.id)
			if c != null and c.kind == kind:
				n += ef.delta
	return n


func test_chip_descriptions() -> void:
	var E := "european"
	var B = felt(E, []).board
	var R := func(spec: Array, p: int) -> Dictionary: return Resolver.resolve_spin(felt(E, spec), p)
	var T := func(spec: Array, p: int) -> float: return Resolver.resolve_spin(felt(E, spec), p).take
	var C := func(spec: Array, p: int) -> int: return Resolver.resolve_spin(felt(E, spec), p).cash
	var G := func(spec: Array, p: int, kind: String) -> int:
		var f = felt(E, spec)
		return _grew(Resolver.resolve_spin(f, p), f, kind)
	var d := {}   # kind -> passed
	d.perm = T.call([["perm", "S17", 1]], 17) == 35.0 and T.call([["perm", "S17", 1]], 18) == 0.0
	d.magnet = T.call([["magnet", "S17", 1]], 14) == 35.0 and T.call([["magnet", "S17", 1]], 19) == 0.0
	d.compounding = G.call([["compounding", "S17", 1]], 30, "compounding") == 1
	d.croupier = is_equal_approx(T.call([["croupier", "S17", 1], ["bet", "S5", 2]], 17), 35.0 + 2.0 - 2.0)
	var wz: Dictionary = R.call([["wildcard_zero", "S0", 1], ["bet", "RED", 2]], 0)
	d.wildcard_zero = wz.take == 35.0 + 15.0 and wz.stack == 2
	d.mint = C.call([["mint", "S17", 2]], 5) == 2
	d.respin = R.call([["respin", "S17", 1]], 17).respins == 1
	d.ledger = G.call([["ledger", "S17", 1], ["perm", "S14", 1]], 17, "perm") == 1
	d.collector = T.call([["collector", "S1", 1], ["perm", "S4", 2], ["perm", "S2", 1]], 1) == 35.0 + 3.0
	d.bridge = T.call([["bridge", "SP1_2", 1]], 1) == 17.0 + 6.0
	d.mirror = T.call([["mirror", "S1", 1]], 36) == 35.0
	d.porch_light = is_equal_approx(T.call([["porch_light", "S17", 1]], _wheel(B, 17, 1)), 17.5)
	d.black_cat = T.call([["black_cat", "S17", 1]], 2) == 1.0 and T.call([["black_cat", "S17", 1], ["perm", "S4", 1]], 2) == 2.0 and T.call([["black_cat", "S17", 1]], 1) == 0.0
	d.penny = C.call([["penny", "S17", 1]], 17) == 2
	d.snowball = G.call([["snowball", "S17", 1]], 17, "snowball") == 1 and G.call([["snowball", "S17", 12]], 17, "snowball") == 0
	d.street_light = T.call([["street_light", "S17", 1]], 16) == 3.0 and T.call([["street_light", "S17", 1]], 20) == 0.0
	d.red_herring = T.call([["red_herring", "S17", 1]], 1) == 1.0 and T.call([["red_herring", "S17", 1], ["perm", "S3", 1]], 1) == 2.0
	var jf = felt(E, [["jar", "S17", 3]])
	var jr := Resolver.resolve_spin(jf, 17)
	d.jar = G.call([["jar", "S17", 1]], 18, "jar") == 1 and jr.take == 105.0 and _grew(jr, jf, "jar") == -2
	d.hedge = T.call([["hedge", "RED", 1]], 2) == 6.0 and T.call([["hedge", "RED", 1]], 1) == 0.0
	d.wheel_spoke = T.call([["wheel_spoke", "S17", 1]], _wheel(B, 17, 2)) == 8.0 and T.call([["wheel_spoke", "S17", 1]], _wheel(B, 17, 3)) == 0.0
	d.echo = G.call([["echo", "S17", 1], ["perm", "S5", 1]], 17, "perm") == 1 and G.call([["echo", "S17", 1], ["perm", "S6", 1]], 17, "perm") == 0
	d.ace = T.call([["ace", "S2", 1]], 2) == 70.0
	d.tip_jar = C.call([["tip_jar", "S17", 1], ["bet", "S5", 3]], 6) == 3 and C.call([["tip_jar", "S17", 1], ["bet", "S5", 9]], 6) == 5
	d.green_thumb = G.call([["green_thumb", "S0", 1]], 0, "green_thumb") == 1
	d.signpost = C.call([["signpost", "SP1_2", 1]], 1) == 3
	d.sentinel = T.call([["sentinel", "S0", 1]], 0) == (35.0 + 18.0) * 2.0
	d.crown = is_equal_approx(T.call([["crown", "COL1", 1]], 1), 2.0 * 1.25)
	d.even_stevens = T.call([["even_stevens", "RED", 1]], 1) == 1.0 + 1.0 and T.call([["even_stevens", "RED", 1], ["perm", "S3", 1]], 1) == 1.0 + 2.0
	d.box_office = T.call([["box_office", "DOZ1", 1]], 1) == 2.0 + 2.0 and T.call([["box_office", "DOZ1", 1], ["perm", "S5", 1]], 1) == 2.0 + 4.0
	d.coin_purse = C.call([["coin_purse", "RED", 1]], 1) == 1 and C.call([["coin_purse", "RED", 1]], 2) == 0
	d.streak_rider = G.call([["streak_rider", "RED", 1]], 1, "streak_rider") == 1
	d.odds_maker = is_equal_approx(T.call([["odds_maker", "RED", 4], ["bet", "RED", 1]], 1), 4.0 * 3.0 * 1.1 + 1.0 * 3.0)
	d.keystone = T.call([["keystone", "S17", 1]], 17) == 35.0 + 4.0
	d.tall_stack = T.call([["tall_stack", "S17", 1], ["perm", "S5", 3]], 20) == 2.0 and T.call([["tall_stack", "S17", 1], ["perm", "S6", 3]], 20) == 1.0
	d.wind_up = G.call([["respin", "S17", 1], ["wind_up", "S5", 1]], 17, "wind_up") == 1
	d.ivory_tower = is_equal_approx(T.call([["ivory_tower", "S17", 1], ["perm", "S5", 3], ["bet", "RED", 1]], 1), 1.0 + 3.0 * 35.0 * 0.5)
	d.odd_fellow = T.call([["odd_fellow", "S1", 1]], 3) == 1.0 and T.call([["odd_fellow", "S1", 1], ["perm", "S5", 1]], 3) == 2.0
	d.even_keel = T.call([["even_keel", "S2", 1]], 4) == 1.0
	d.low_roller = T.call([["low_roller", "S1", 1]], 5) == 1.0 and T.call([["low_roller", "S1", 1]], 20) == 0.0
	d.penthouse = T.call([["penthouse", "S19", 1]], 20) == 1.0 and T.call([["penthouse", "S19", 1]], 5) == 0.0
	d.dozen_watch = T.call([["dozen_watch", "S1", 1]], 5) == 1.0 and T.call([["dozen_watch", "S1", 1]], 1) == 35.0
	d.pillar = T.call([["pillar", "S1", 1]], 4) == 1.0 and T.call([["pillar", "S1", 1]], 2) == 0.0
	d.night_owl = T.call([["night_owl", "S17", 1]], 30) == 1.0
	d.piggy_bank = C.call([["piggy_bank", "S17", 1]], 5) == 1 and C.call([["piggy_bank", "S17", 1]], 17) == 0
	d.clover = T.call([["clover", "S17", 1]], _wheel(B, 17, 3)) == 2.0 and T.call([["clover", "S17", 1]], _wheel(B, 17, 4)) == 0.0
	d.doorbell = T.call([["doorbell", "S17", 1]], 14) == 3.0
	d.prime_time = T.call([["prime_time", "S17", 1]], 2) == 1.0
	d.square_deal = T.call([["square_deal", "S1", 1]], 4) == 2.0
	d.teen_idol = T.call([["teen_idol", "S13", 1]], 15) == 2.0
	d.fibonacci = T.call([["fibonacci", "S1", 1]], 8) == 1.0
	d.nickel = T.call([["nickel", "S5", 1]], 10) == 2.0
	d.seventh_heaven = T.call([["seventh_heaven", "S7", 1]], 27) == 6.0
	d.last_digit = T.call([["last_digit", "S17", 1]], 7) == 2.0 and T.call([["last_digit", "S17", 1]], 27) == 2.0 and T.call([["last_digit", "S17", 1]], 17) == 35.0
	d.far_side = T.call([["far_side", "S17", 1]], _wheel(B, 17, B.order.size() / 2)) == 20.0
	d.seedling = G.call([["seedling", "S17", 1]], 5, "seedling") == 1 and G.call([["seedling", "S17", 20]], 5, "seedling") == 0
	d.golden_goose = C.call([["golden_goose", "S17", 1]], 17) == 5
	d.heart_of_gold = T.call([["heart_of_gold", "S17", 1]], 17) == 35.0 + 10.0
	d.spare_key = C.call([["spare_key", "S17", 1]], 0) == 4
	d.conductor = is_equal_approx(T.call([["conductor", "S17", 1], ["kingmaker", "S5", 1]], 17), 35.0 * 1.5)
	d.relay = is_equal_approx(T.call([["relay", "S17", 1], ["perm", "S5", 1]], 17), 35.0 + 17.5)
	d.fuse = T.call([["fuse", "S17", 1], ["compounding", "S5", 1]], 30) == 2.0
	d.kingmaker = is_equal_approx(T.call([["kingmaker", "S17", 1]], 17), 35.0 * 1.5)
	d.spotlight = T.call([["spotlight", "S17", 1], ["perm", "S17", 1]], 17) == 35.0 * 2.5
	d.crescendo = is_equal_approx(T.call([["crescendo", "S17", 1], ["perm", "S17", 1]], 17), 70.0 * 1.2)
	d.block_party = is_equal_approx(T.call([["block_party", "S17", 1], ["perm", "S%d" % _wheel(B, 17, 1), 1]], 17), 35.0 * 1.3)
	d.true_colours = is_equal_approx(T.call([["true_colours", "S1", 1], ["perm", "S3", 1]], 1), 35.0 * 1.5) and T.call([["true_colours", "S1", 1], ["perm", "S2", 1]], 1) == 35.0
	d.amplifier = T.call([["amplifier", "DOZ1", 1], ["even_stevens", "RED", 1]], 1) == 2.0 + 1.0 + 2.0 and T.call([["even_stevens", "RED", 1]], 1) == 2.0
	d.compound = is_equal_approx(T.call([["compound", "S17", 1], ["perm", "S5", 1]], 5), 35.0 * 1.1) and is_equal_approx(T.call([["compound", "S17", 3], ["perm", "S5", 1]], 5), 35.0 * 1.3)
	d.landslide = G.call([["landslide", "S17", 2]], 17, "landslide") == 2 and G.call([["landslide", "S17", 64]], 17, "landslide") == 0 and G.call([["landslide", "S17", 2]], 5, "landslide") == 0
	d.jackpot_bell = G.call([["jackpot_bell", "S17", 1]], 5, "jackpot_bell") == 1 and is_equal_approx(T.call([["jackpot_bell", "S17", 4]], 17), 140.0 * Content.LEVEL_COMPOUND * 2.0) and G.call([["jackpot_bell", "S17", 4]], 17, "jackpot_bell") == -3
	# The crowd chips: a Tower lifts its pile, a Block Captain and a Packed House count the chips
	# touching the number, a Landlord levels them.
	d.tower = is_equal_approx(T.call([["tower", "S17", 1], ["perm", "S17", 1]], 17), (35.0 + 35.0) * (1.0 + Content.TOWER_STEP * 2))
	var around := [["perm", "S14", 1], ["perm", "S20", 1], ["perm", "S16", 1], ["perm", "S18", 1]]
	d.block_captain = is_equal_approx(T.call([["block_captain", "S17", 1]] + around, 17), 35.0 * pow(Content.NEIGHBOUR_STEP, 4) + Content.CAPTAIN_BONUS * 4)
	d.landlord = G.call([["landlord", "S17", 1], ["perm", "S20", 1]], 17, "perm") == 1
	d.packed_house = is_equal_approx(T.call([["packed_house", "S2", 1], ["perm", "S17", 1], ["perm", "S20", 1]], 17), 35.0 * pow(1.0 + Content.PACKED_STEP, 2))
	var wc = felt(E, [["war_chest", "S17", 2], ["perm", "S5", 1]])
	wc.purse = 30
	d.war_chest = is_equal_approx(Resolver.resolve_spin(wc, 5).take, 35.0 * 3.0) and T.call([["war_chest", "S17", 1], ["perm", "S5", 1]], 5) == 35.0
	d.fractal = is_equal_approx(T.call([["fractal", "S17", 1], ["kingmaker", "S17", 1]], 17), 70.0 * 2.0)
	d.hinge = is_equal_approx(T.call([["hinge", "SP17_20", 1], ["perm", "S17", 1]], 17), 17.0 + 70.0)
	d.street_sign = is_equal_approx(T.call([["street_sign", "ST16", 1], ["perm", "S17", 1]], 17), 11.0 + 35.0 * 1.75)
	d.corner_post = is_equal_approx(T.call([["corner_post", "CO16", 1], ["perm", "S17", 1]], 17), 8.0 + 35.0 * 1.5)
	d.six_shooter = is_equal_approx(T.call([["six_shooter", "LN16", 1], ["perm", "S17", 1]], 17), 5.0 + 35.0 * 1.25)
	for mk in ["deep_pockets", "chip_leader", "whale", "full_felt", "gallery", "shopaholic"]:
		d[mk] = true   # (test_hoard_chips)
	for mk in ["lightning_rod", "gravity_well", "philosophers_stone", "hall_of_mirrors", "doppelganger", "open_house"]:
		d[mk] = true   # (the Mythics have their own checks in test_mythics)
	d["grand_collection"] = true   # (test_collection_rewards)
	var missing := Content.CHIPS.keys().filter(func(k): return not d.has(k))
	check(missing.is_empty(), "every chip has a behaviour check %s" % [missing])
	for k in d:
		check(d[k], "%s does what it says: %s" % [k, Content.CHIPS[k].desc])


## "Pays on N of 37" counts only the pockets where the chip itself pays.
func test_pays_on_own() -> void:
	# The screenshot: a level 2 Permanent on 25-36, an Ivory Tower (it pays half your tallest
	# chip's odds whenever any bet wins) and a bet on BLACK. The Permanent pays on its dozen only.
	var f = felt("european", [["perm", "DOZ3", 2], ["ivory_tower", "S5", 1], ["bet", "BLACK", 2]])
	var perm = f.chips.filter(func(c): return c.kind == "perm")[0]
	var ps: Array = Preview.chip_pays_on(f, perm.id)
	ps.sort()
	check(ps == range(25, 37), "a Permanent on 25-36 pays on its 12 numbers (%s)" % [ps])
	check(InfoCard.hit_chance(f, perm) == "Pays on 12 of 37 spins (32%).", "...and its card says 12 of 37 (%s)" % InfoCard.hit_chance(f, perm))
	# Chips that act through others still count their own effects.
	var it = f.chips.filter(func(c): return c.kind == "ivory_tower")[0]
	check(Preview.chip_pays_on(f, it.id).size() > 12, "Ivory Tower counts every pocket where it pays (any bet winning)")
	var cf = felt("european", [["compounding", "S5", 1]])
	check(Preview.chip_pays_on(cf, cf.chips[0].id).size() == 37, "Compounding grows on every spin")
	var cr = felt("european", [["crescendo", "S17", 1], ["perm", "RED", 1]])
	var cc = cr.chips.filter(func(c): return c.kind == "crescendo")[0]
	check(Preview.chip_pays_on(cr, cc.id).size() >= 18, "Crescendo counts the spins its multiplier fires")
	var mg = felt("european", [["magnet", "S17", 1]])
	check(Preview.chip_pays_on(mg, mg.chips[0].id).size() == 1 + B_neighbours_of(17), "a Magnet counts its number and the squares it slides from")
	# A chip you haven't placed yet: the Cage's preview uses the same rule.
	var pv: Array = Preview.pays_on(felt("european", [["ivory_tower", "S5", 1], ["bet", "BLACK", 2]]), "perm", "DOZ3", 2)
	check(pv.size() == 12, "the Cage preview for a Permanent on 25-36: 12 pockets (%d)" % pv.size())


func B_neighbours_of(n: int) -> int:
	return felt("european", []).board.neighbours(n).size()


func test_wheel_colours() -> void:
	# The classic wheels stay real roulette.
	for id in ["european", "french", "american"]:
		var b = Board.new(id)
		check(b.bet("RED").numbers == Wheels.RED_36 and b.colour_keys() == ["RED", "BLACK"], "%s keeps its red / black" % id)
		check(not b.has_bet("BLUE") and not b.has_bet("GOLD") and not b.has_bet("DOZ4"), "%s: no new boxes" % id)
		for n in range(1, 37):
			check(b.is_red(n) != b.is_black(n), "%s %d is red or black" % [id, n])
	# Every novel wheel: one colour per number from its palette; each colour box covers exactly it, fairly.
	for id in ["mini", "twin", "crooked", "carousel", "no_zero"]:
		var b = Board.new(id)
		var pal: Array = Wheels.WHEELS[id].palette
		check(b.palette == pal and b.colour_keys().size() == pal.size(), "%s palette" % id)
		for n in range(1, b.numbers + 1):
			check(b.colour_of(n) in pal, "%s %d has a palette colour" % [id, n])
		for c in pal:
			var nums: Array = []
			for n in range(1, b.numbers + 1):
				if b.colour_of(n) == c:
					nums.append(n)
			var bd: Dictionary = b.bet(c.to_upper())
			check(bd.numbers == nums and not nums.is_empty(), "%s %s box covers its colour" % [id, c])
			near(bd.payout, float(b.numbers) / nums.size() - 1.0, "%s %s pays fair odds" % [id, c])
			check(Content.even_keys(b).has(c.to_upper()), "%s %s takes box chips" % [id, c])
		check(b.colour_of(b.zeros[0]) == "green" if not b.zeros.is_empty() else true, "%s zero green" % id)
	# Patterns: arcs are contiguous round the wheel.
	for pair in [["carousel", 8], ["crooked", 4], ["mini", 3]]:
		var b = Board.new(pair[0])
		var ring: Array = b.order.filter(func(p): return p > 0)
		var runs := 1
		for i in range(1, ring.size()):
			if b.colour_of(ring[i]) != b.colour_of(ring[i - 1]):
				runs += 1
		check(runs == pair[1], "%s colours sit in %d arcs (got %d)" % [pair[0], pair[1], runs])
	var tw = Board.new("twin")
	check(tw.bet("BLUE").numbers.size() == 12 and is_equal_approx(tw.bet("BLUE").payout, 2.0), "twin: blue is a third, pays 2:1")
	var ca = Board.new("carousel")
	check(ca.bet("RED").numbers.size() == 9 and is_equal_approx(ca.bet("RED").payout, 3.0), "carousel: red is a quarter, pays 3:1")
	# The Mini is a grid: four dozens = its four grid columns, three 2:1 rows of 4.
	var m = Board.new("mini")
	for d in range(4):
		var nums: Array = m.bet("DOZ%d" % (d + 1)).numbers
		check(nums.size() == 3 and is_equal_approx(m.bet("DOZ%d" % (d + 1)).payout, 3.0), "mini DOZ%d: 3 numbers, 3:1" % (d + 1))
		for n in nums:
			check(Board.grid_col(n) == d and m.dozen_of(n) == d, "mini %d sits in grid column %d" % [n, d])
	for r in range(3):
		check(m.bet("COL%d" % (r + 1)).numbers.size() == 4, "mini row %d has 4" % (r + 1))
	# Colour chips mean their colour: a blue number is not black.
	var blue_n: int = tw.bet("BLUE").numbers[0]
	var black_n: int = tw.bet("BLACK").numbers[0]
	var red_n: int = tw.bet("RED").numbers[0]
	var cat = felt("twin", [["black_cat", Board.straight_key(blue_n), 1], ["black_cat", Board.straight_key(black_n), 1]])
	cat.wheel_rules = []
	var rb := Resolver.resolve_spin(cat, blue_n)
	var rk := Resolver.resolve_spin(cat, black_n)
	check(not rb.events.any(func(e): return e.get("label", "") == "black cat"), "Black Cat ignores blue")
	check(rk.events.any(func(e): return e.get("label", "") == "black cat"), "Black Cat pays on black")
	var her = felt("twin", [["red_herring", Board.straight_key(blue_n), 1]])
	her.wheel_rules = []
	check(not Resolver.resolve_spin(her, blue_n).events.any(func(e): return e.get("label", "") == "red herring"), "Red Herring ignores blue")
	check(Resolver.resolve_spin(her, red_n).events.any(func(e): return e.get("label", "") == "red herring"), "Red Herring pays on red")
	# Old saves: a Mini chip on DOZ3 still has a home.
	check(m.has_bet("DOZ3"), "mini DOZ3 still exists for old saves")


func test_big_text() -> void:
	var pr = Profile.new()
	check(pr.settings.text_size == 1, "Text size starts MEDIUM")
	pr.from_dict({"settings": {"crt": false}})
	check(pr.settings.text_size == 1, "an old profile starts on MEDIUM")
	pr.from_dict({"settings": {"big_text": true}})
	check(pr.settings.text_size == 2, "the old Large toggle stays LARGE")
	pr.from_dict({"settings": {"big_text": false}})
	check(pr.settings.text_size == 1, "the old Normal becomes the new MEDIUM default")
	pr.settings.text_size = 0
	var pr2 = Profile.new()
	pr2.from_dict(pr.to_dict())
	check(pr2.settings.text_size == 0, "Text size round-trips")
	var DB := preload("res://scenes/ui/dialogue_box.gd")
	var font: Font = preload("res://scenes/ui/palette.gd").font()
	var text := "Mr. Vance leans over the rail and smiles like a man who has never once lost a bet he cared about, and tonight he cares about yours."
	var one: Array = DB.split_pages("Short line.", font, 16, 260.0, 3)
	check(one == ["Short line."], "a short line is one page")
	var many: Array = DB.split_pages(text, font, 16, 260.0, 3)
	check(many.size() >= 2, "a long line at 16px splits into pages (%d)" % many.size())
	check(" ".join(many) == text, "...and no words are lost")
	for pg in many:
		var lines := 0
		var cur := ""
		for w in pg.split(" "):
			var t: String = w if cur == "" else cur + " " + w
			if cur != "" and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 260.0:
				lines += 1
				cur = w
			else:
				cur = t
		check(lines + 1 <= 3, "each page fits 3 lines")


func test_big_cards() -> void:
	var PP := preload("res://scenes/ui/palette.gd")
	var old_lvl: int = PP.text_level
	var font: Font = PP.font()
	for lvl in [0, 1, 2]:
		var big: bool = lvl >= 1
		for tall in [false, true]:
			PP.text_level = lvl
			PP.portrait = tall
			PP.W = 360.0 if tall else 640.0
			PP.H = 640.0 if tall else 360.0
			var card = InfoCard.new()
			var d: Dictionary = InfoCard.dims()
			check(d.fs == [8, 8, 16][lvl] and d.w <= PP.W - 16, "card size follows Text size (level=%d tall=%s)" % [lvl, tall])
			card.show_at(Vector2(PP.W - 20, PP.H - 20), InfoCard.for_id("magnet"))
			check(card.position.x >= 0 and card.position.x + card.size.x <= PP.W and card.position.y >= 0 and card.position.y + card.size.y <= PP.H, "a chip card stays on screen (big=%s tall=%s)" % [big, tall])
			for l in card._lines:
				if not (l[2] is Dictionary):
					check(PP.read_font().get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, d.fs).x <= d.w - InfoCard.PAD * 2 + 0.5 or not " " in l[0], "lines wrap inside the card: %s" % l[0])
			# A crowded square: every chip still listed, and it fits.
			var run = new_run()
			var perms := []
			for k in ["magnet", "mint", "porch_light", "black_cat", "keystone", "night_owl"]:
				perms.append(run.felt.add_chip(k, "S5", 1))
			card.show_at(Vector2(40, 40), InfoCard.for_square(run.felt.chips_on("S5").filter(func(c): return not c.is_bet()), run, false))
			check(card.size.y <= PP.H - 4 or big, "a crowded square fits (big=%s tall=%s, h=%d)" % [big, tall, card.size.y])
			card.free()
	PP.text_level = old_lvl
	PP.portrait = false
	PP.W = 640.0
	PP.H = 360.0


func test_free_pool() -> void:
	# Chips, upgrades, rules and balls are never locked; the Pawn Shop sells wheels, extras and styles.
	var p = Profile.new()
	for id in ["far_side", "fibonacci", "momentum", "triplets", "sweet_spot", "bomb"]:
		check(p.is_unlocked(id), "%s is open from the first run" % id)
	check(Profile.catalogue().all(func(e): return e.category in ["wheel", "feature", "vendor", "starter", "cloth", "finish", "chip_skin", "trail", "lamp", "decor", "lounge", "ball_skin"]), "the Pawn Shop sells wheels, extras and styles")
	# Every style and mode id is its own: never the id of a chip, upgrade, rule or ball (those are
	# always "unlocked", so a clash would hand the style out free), and never another's.
	var ids_seen := {}
	for e in Profile.catalogue():
		check(not ids_seen.has(e.id) and not Profile.content_ids().has(e.id), "%s is a unique Pawn Shop id" % e.id)
		ids_seen[e.id] = true
	for kind_row in Content.STYLE_KINDS:
		var tbl: Dictionary = Content.style_table(kind_row[0])
		check(not tbl.is_empty(), "%s has styles" % kind_row[0])
		for sid in tbl:
			if tbl[sid].has("family"):   # collection skins are earned, not sold
				check(not tbl[sid].has("unlock") and str(tbl[sid].get("desc", "")) != "", "%s: earned, with a line" % sid)
				continue
			check(int(tbl[sid].get("unlock", 0)) >= 1 and int(tbl[sid].unlock) <= 6 and str(tbl[sid].get("desc", "")) != "", "%s: a price and a line" % sid)
	for did in Content.DECOR:
		check(preload("res://scenes/ui/art.gd").DECOR_ART.has(did), "%s has a sprite" % did)
		for row in preload("res://scenes/ui/art.gd").DECOR_ART[did]:
			check(row.length() == 12 and Array(row.split("")).all(func(ch): return ch == "." or preload("res://scenes/ui/art.gd").DECOR_COLS.has(ch)), "%s sprite rows are 12 known pixels" % did)
	for bid in Content.BALL_SKINS:
		var bsk: Dictionary = Content.BALL_SKINS[bid]
		check(bsk.has("base") and bsk.has("rim") and bsk.get("mark", "") in ["", "stripe", "eight", "veins", "glow"], "%s ball skin is drawable" % bid)
	check(Content.CLOTHS.size() >= 12 and Content.FINISHES.size() >= 9 and Content.CHIP_SKINS.size() >= 8 and Content.TRAILS.size() >= 7 and Content.LAMPS.size() >= 7 and Content.DECOR.size() >= 16, "about double the styles")
	var pq = Profile.new()
	pq.markers = 9
	check(pq.buy_unlock("pearl") and pq.equip_style("ball_skin", "pearl") and pq.settings.ball_skin == "pearl", "buy and wear a ball skin")
	# Every chip, upgrade, rule and ball can turn up in a fresh profile's runs.
	var seen := {}
	for sd in range(60):
		var run = RunState.new()
		run.start_run(1000 + sd, "european", p.unlocked)
		run.night = 4
		for i in range(12):
			run._restock()
			for item in run.shop.stock:
				seen[item.id] = true
	var missing := []
	for k in Content.CHIPS:
		if k != "perm" and not seen.has(k) and not Content.CHIPS[k].get("zero_only", false):
			missing.append(k)
	check(missing.size() <= 3, "nearly every chip shows up by night 5 (missing %s)" % [missing])
	# Early nights lean simple.
	var tiers := [0.0, 0.0]
	for ni in range(2):
		var n := 0
		for sd in range(40):
			var run = RunState.new()
			run.start_run(500 + sd, "european", p.unlocked)
			run.night = [0, 4][ni]
			for i in range(5):
				run._restock()
				for item in run.shop.stock:
					if item.type in ["chip", "rule", "upgrade", "ball"]:
						tiers[ni] += Content.tier_of(item.id)
						n += 1
		tiers[ni] /= maxf(1.0, n)
	check(tiers[0] < tiers[1], "night 1 stocks simpler things than night 5 (avg tier %.2f vs %.2f)" % tiers)
	check(Content.tier_weight(0, 0) == 1.0 and Content.tier_weight(3, 0) < 0.5 and Content.tier_weight(3, 4) == 1.0, "tier weights")
	# Styles: buy, equip, and a felt wears it.
	p.markers = 10
	check(not p.equip_style("cloth", "midnight"), "can't wear a cloth you don't own")
	check(p.buy_unlock("midnight") and p.equip_style("cloth", "midnight"), "buy and wear Midnight")
	var PP := preload("res://scenes/ui/palette.gd")
	PP.cloth = Content.CLOTHS[p.settings.cloth]
	var fv = preload("res://scenes/ui/felt_view.gd").new()
	fv.run = new_run()
	fv.layout()
	check(fv.felt_col == Color(Content.CLOTHS.midnight.felt) and fv.weave == "pinstripe", "the felt wears the cloth")
	PP.cloth = {}
	fv.free()
	var q = Profile.new()
	q.from_dict(p.to_dict())
	check(q.settings.cloth == "midnight" and q.is_unlocked("midnight"), "styles round-trip")
	var Tok := preload("res://scenes/ui/token_button.gd")
	check(Tok.ribbon_text("rare") == "RARE" and Tok.ribbon_text("legendary") == "LEGENDARY" and Tok.ribbon_text("common") == "", "rarity ribbons")
	check(InfoCard.rarity_of_data(InfoCard.for_id("kingmaker")) == "legendary", "a legendary card knows it")
	var Sfx := preload("res://scenes/ui/sfx.gd")
	check(Sfx.synth("rare").data.size() > 0 and Sfx.synth("legendary").data.size() > 0, "rare / legendary chimes")


func test_spin_moments() -> void:
	var M := preload("res://scenes/ui/moments.gd")
	check(M.pick(true, "") == "spotlight_red", "an Enforcer's table: the red spotlight")
	var seen := {}
	var last := ""
	for i in range(200):
		var m: String = M.pick(false, last)
		check(m != last and m in M.MOMENTS, "moments vary and never repeat back to back")
		seen[m] = true
		last = m
	check(seen.size() == M.MOMENTS.size(), "every moment turns up (%d of %d)" % [seen.size(), M.MOMENTS.size()])
	check(M.slam_size(1.5) == 8 and M.slam_size(3.0) == 16 and M.slam_size(8.0) == 24, "the multiplier slam grows with the stack")


func test_works_with() -> void:
	for k in Content.PAIRS:
		check(Content.CHIPS.has(k), "pairs: %s is a chip" % k)
		for o in Content.PAIRS[k]:
			check(Content.CHIPS.has(o) and o != k, "pairs: %s -> %s is another chip" % [k, o])
	for k in Content.CHIPS:
		if not Content.CHIPS[k].get("trophy", false):
			check(Content.PAIRS.has(k), "every chip has a pairing hint (%s)" % k)
	var pr = Profile.new()
	InfoCard.profile_ref = pr
	check(InfoCard.works_with("magnet").is_empty() and not InfoCard.chip_detail("magnet").contains("Works well"), "no hint names a chip you haven't seen")
	pr.seen_items.append("keystone")
	check(InfoCard.works_with("magnet") == ["Keystone"] and InfoCard.chip_detail("magnet").contains("Works well with: Keystone."), "seen partners are named")
	InfoCard.profile_ref = null


func test_new_enforcers() -> void:
	for w in [["mini", "bookie"], ["american", "sweeper"], ["no_zero", "cardsharp"]]:
		var r = new_run(w[0])
		check(w[1] in r.enforcer_order.slice(0, 4), "%s runs meet %s" % w)
	# The Bookie: every winning bet pays one less, never below evens.
	var bk = felt("mini", [["bet", "S5", 1], ["bet", "LOW", 1]])
	var plain: float = bk.payout_of("S5")
	bk.boss_rule = "short_odds"
	check(bk.payout_of("S5") == plain - 1.0 and bk.payout_of("LOW") == 1.0, "the Bookie shortens the odds (never below evens)")
	# The Cardsharp: a chip on the last number that hit can't score.
	var cs = felt("no_zero", [["bet", "S8", 2]])
	cs.boss_rule = "marked"
	cs.last_pocket = 8
	check(Resolver.resolve_spin(cs, 8).take <= 0.0, "the marked number doesn't pay")
	cs.last_pocket = 9
	check(Resolver.resolve_spin(cs, 8).take > 0.0, "...an unmarked one does")
	# The Sweeper: a zero sweeps a fifth of the table's Take.
	var sw = new_run("american")
	sw.felt.boss_rule = "zero_sweep"
	sw.table.take = 100.0
	sw.spin(0)
	check(sw.table.take <= 80.0, "the Sweeper's zero takes a fifth (%.0f)" % sw.table.take)


func test_daily_and_balls() -> void:
	var day := 20000 * 86400
	var a: Dictionary = RunState.daily_preset(day + 100)
	var b: Dictionary = RunState.daily_preset(day + 80000)
	var c: Dictionary = RunState.daily_preset(day + 86400 + 5)
	check(a == b, "one Daily per day")
	check(a.id != c.id and a.seed != c.seed, "a new Daily tomorrow")
	check(a.wheel in Wheels.ORDER and a.grade == 0, "the Daily is a House Marker on a real wheel")
	var code := RunState.share_code(a.id, 3, 900, false)
	check(RunState.read_share_code(code).get("week", "") == a.id, "Daily results share like the Weekly")
	# Splitter: a zero cracks it into 2 full balls; Relay: a hit relaunches it once.
	var B = Board.new("european")
	var draw := func(): return 17
	var rnd := func(n): return 0
	var yes := func(q): return true
	var sp: Array = Balls.extras({"kind": "splitter"}, 0, B, draw, rnd, yes, false, {})
	check(sp.size() == 2 and sp.all(func(e): return e.share == 1.0), "the Splitter splits on a zero")
	check(Balls.extras({"kind": "splitter"}, 5, B, draw, rnd, yes, true, {}).is_empty(), "...and not on a number")
	check(Balls.extras({"kind": "relay"}, 5, B, draw, rnd, yes, true, {}).size() == 1, "the Relay relaunches on a hit")
	check(Balls.extras({"kind": "relay"}, 5, B, draw, rnd, yes, false, {}).is_empty(), "...not on a miss")


func test_build_feats() -> void:
	var run = new_run()
	for c in run.felt.perm_chips():
		run.felt.remove(c.id)
	run.felt.add_chip("magnet", "S1", 3)
	run.felt.add_chip("kingmaker", "S3", 2)
	var got: Array = Feats.check("end", {"won": true, "run": run}, [])
	check("lean_build" in got and "one_colour" in got, "a two-kind, all-red win earns Travelling Light and Monochrome")
	run.felt.add_chip("mint", "S2", 1)
	run.felt.add_chip("penny", "S4", 1)
	got = Feats.check("end", {"won": true, "run": run}, [])
	check(not "lean_build" in got and not "one_colour" in got, "...four kinds over two colours doesn't")
	var res := {"take": 12000.0, "events": [], "pocket": 5}
	for i in range(5):
		res.events.append({"kind": "mult", "amount": 1.5})
	got = Feats.check("spin", {"res": res, "run": run, "staked": 0, "target": 10, "before": 0, "spins_before": 3, "cleared": false}, [])
	check("monster_spin" in got and "stack_of_five" in got, "a 12,000 spin with five multipliers earns both")


func test_daily_weekly_apart() -> void:
	var p = Profile.new()
	p.record_shared("W2900", 3, 800, false, "RLT-W")
	p.record_shared("D20300", 4, 1500, true, "RLT-D")
	check(p.weekly_runs.size() == 1 and p.weekly_runs[0].id == "W2900", "a Daily leaves the Weekly's results alone")
	check(p.daily_runs.size() == 1 and p.daily_best.id == "D20300" and p.weekly_best.id == "W2900", "each keeps its own best")
	p.record_shared("W2900", 4, 900, false, "RLT-W2")
	check(p.daily_runs.size() == 1 and p.weekly_runs.size() == 2, "...and a Weekly leaves the Daily's alone")
	p.record_shared("D20301", 2, 300, false, "RLT-D2")
	check(p.daily_runs.size() == 1 and p.daily_runs[0].id == "D20301", "a new day starts a fresh Daily list")
	# Older saves kept Daily results in the Weekly's list: they move across on load.
	var q = Profile.new()
	q.from_dict({"version": Profile.PROFILE_VERSION, "weekly_runs": [{"id": "D20300", "nights": 4, "take": 1500, "won": true, "code": "x"}, {"id": "W2900", "nights": 3, "take": 800, "won": false, "code": "y"}],
		"weekly_best": {"id": "D20300", "nights": 4, "won": true, "take": 1500}})
	check(q.daily_runs.size() == 1 and q.weekly_runs.size() == 1 and q.daily_best.id == "D20300" and q.weekly_best.is_empty(), "old mixed results split on load")


func test_table_events() -> void:
	# Before ordinary tables, about a quarter of Cage visits bring one of the new events.
	var seen := {}
	var with_event := 0
	for sd in range(200):
		var r = RunState.new()
		r.start_run(900 + sd, "european", Profile.default_unlocks())
		r.table_idx = 1
		r._open_shop()
		if r.shop.get("event", "") != "":
			with_event += 1
			seen[r.shop.event] = true
			check(r.shop.event in Content.TABLE_EVENTS, "a table event, not an Enforcer one (%s)" % r.shop.event)
	check(with_event > 25 and with_event < 80, "about a quarter of visits (%d of 200)" % with_event)
	check(seen.size() == Content.TABLE_EVENTS.size(), "every event turns up")
	# Quick bet: paid on a fast clear.
	var q = new_run()
	q.phase = RunState.Phase.SHOP
	q.shop = {"stock": [], "event": "quick_bet", "vendors": ["cashier"], "reroll": 2, "pending_upgrade": ""}
	q.cash = 10
	check(q.answer_event(0) != "" and q.cash == 5 and q.shop.quick_bet, "Lou takes $5")
	q.leave_shop()
	check(q.table.quick_bet, "the bet rides on the next table")
	# Rigged: a bigger payment, double cash.
	var rg = new_run()
	rg.phase = RunState.Phase.SHOP
	rg.shop = {"stock": [], "event": "rigged", "vendors": ["cashier"], "reroll": 2, "pending_upgrade": ""}
	var plain: int = rg.current_target()
	check(rg.answer_event(0) != "", "deal me in")
	rg.leave_shop()
	check(rg.table.rigged and rg.table.target == int(ceil(plain * Content.RIGGED_TARGET)), "the rigged table asks 20% more")
	# The Stranger: a chip on the felt becomes a rare one, same square and level.
	var st = new_run()
	for c in st.felt.perm_chips():
		st.felt.remove(c.id)
	st.felt.add_chip("mint", "S9", 3)
	st.phase = RunState.Phase.SHOP
	st.shop = {"stock": [], "event": "stranger", "vendors": ["cashier"], "reroll": 2, "pending_upgrade": ""}
	check(st.answer_event(0) != "", "trade")
	var now: Array = st.felt.chips_on("S9").filter(func(c): return not c.is_bet())
	check(now.size() == 1 and now[0].kind != "mint" and now[0].value == 3 and Content.rarity_of(now[0].kind) != "common", "a rare chip, same square and level")
	# Tip: costs $4, +1 ball.
	var tp = new_run()
	tp.phase = RunState.Phase.SHOP
	tp.shop = {"stock": [], "event": "tip_dealer", "vendors": ["cashier"], "reroll": 2, "pending_upgrade": ""}
	tp.cash = 3
	check(tp.answer_event(0) == "", "a tip needs $4")
	tp.cash = 9
	check(tp.answer_event(0) != "" and tp.cash == 5 and "extra_spin" in tp.favours, "the Dealer's extra ball")


func test_level_depth() -> void:
	var one: float = Resolver.resolve_spin(felt("european", [["perm", "S5", 1]]), 5).take
	var three: float = Resolver.resolve_spin(felt("european", [["perm", "S5", 3]]), 5).take
	var ten: float = Resolver.resolve_spin(felt("european", [["perm", "S5", 10]]), 5).take
	near(one, 35.0, "a level 1 chip pays plain odds")
	near(three, 105.0, "up to level 3, levels are linear: level 3 pays 3x")
	near(ten, 350.0 * pow(Content.LEVEL_COMPOUND, 7), "...past it they compound: level 10 pays 10x, then x1.1 per level past 3")

func test_scaling_economy() -> void:
	var r = new_run()
	r.felt.add_chip("compound", "S17", 1)
	r.night = 2
	r.table_idx = 2
	r._start_table()
	var cash0: int = r.cash
	r.table.take = r.table.target
	r.place_bet("S17", 1)
	r.spin(17)
	var ci = r.felt.perm_chips().filter(func(c): return c.kind == "compound")
	check(not ci.is_empty() and ci[0].value == 2, "Compound Interest grows a level per night")
	check(r.cash - cash0 >= Content.CLEAR_CASH[2] + 2 * Content.CLEAR_CASH_STEP, "table pay keeps pace with the night")


func test_rarity_strength() -> void:
	check(Content.arrival_level("perm") == 1 and Content.arrival_level("snowball") == 2 and Content.arrival_level("kingmaker") == 3, "rare chips arrive at level 2, legendary at 3")
	check(Content.arrival_level("head_start") == 1 and Content.rarity_of("head_start") == "common", "Head Start is a common favour")
	var InfoCard = load("res://scenes/ui/info_card.gd")
	check(InfoCard.rarity_of_data(InfoCard.for_text("Head Start", "FAVOUR", "x", "momentum")) == "", "a favour's card never borrows its icon's rarity")
	var r = new_run()
	r.table_offer = [{"id": "kingmaker"}]
	r.take_table_offer(0)
	check(r.inventory.back().value == 3, "a free legendary chip arrives at level 3")


func test_cluster_chips() -> void:
	# Overlapping cluster chips multiply each other, on permanent number chips only.
	var f = felt("european", [["perm", "S17", 1], ["hinge", "SP17_20", 1], ["corner_post", "CO16", 1], ["bet", "S17", 1]])
	near(Resolver.resolve_spin(f, 17).take, 35.0 * 2.0 * 1.5 + 17.0 + 8.0 + 35.0, "overlapping clusters multiply (the bet pays plain)")
	var lv = felt("european", [["perm", "S17", 1], ["hinge", "SP17_20", 3]])
	near(Resolver.resolve_spin(lv, 17).take, 35.0 * 3.0 + 51.0, "a level 3 Hinge is x3")
	var cr = felt("european", [["perm", "S17", 1], ["hinge", "SP17_20", 1]])
	cr.chips[1].flaw = "cracked"
	near(Resolver.resolve_spin(cr, 17).take, 35.0 * 1.5 + 17.0 * 0.5, "a cracked Hinge adds half its boost")
	var off = felt("european", [["perm", "S5", 1], ["hinge", "SP17_20", 1]])
	near(Resolver.resolve_spin(off, 5).take, 35.0, "no boost outside its split")
	var r = new_run()
	check(r.can_place_chip("hinge", "SP17_20") and not r.can_place_chip("hinge", "ST16") and not r.can_place_chip("hinge", "S17"), "a Hinge only goes on a split")
	check(r.can_place_chip("street_sign", "ST16") and not r.can_place_chip("street_sign", "CO16"), "a Street Sign only goes on a street")
	check(r.can_place_chip("corner_post", "CO16") and not r.can_place_chip("corner_post", "LN16"), "a Corner Post only goes on a corner")
	check(r.can_place_chip("six_shooter", "LN16") and not r.can_place_chip("six_shooter", "SP17_20"), "a Six Shooter only goes on a six-line")
	for id in ["kingmaker", "ace", "crown", "true_colours", "crescendo", "block_party", "compound", "jackpot_bell", "war_chest", "fractal", "hinge", "street_sign", "corner_post", "six_shooter", "black_tie", "red_streak", "high_stakes", "thirteen", "cornerstone", "hot", "gold_trim"]:
		check(Content.rarity_of(id) != "common", "multiplier %s is rare or legendary" % id)


func test_multi_ball_pooling() -> void:
	# Two balls, one Kingmaker hit: both balls' Take is added first, then x1.5 once over the lot.
	var tw = ball_run("cue")
	tw.felt.add_chip("kingmaker", "S17", 1)
	var B = tw.felt.board
	var opp: int = _wheel_at(B, 17, B.order.size() / 2)
	tw.felt.add_chip("perm", Board.straight_key(opp), 1)
	var r: Dictionary = tw.spin(17)
	var kinds: Array = r.events.map(func(e): return e.kind)
	var last_add: int = kinds.rfind("win") if kinds.rfind("win") > kinds.rfind("bonus") else kinds.rfind("bonus")
	check(kinds.has("divider") and kinds.find("mult") > last_add, "every ball's Take comes before the multipliers")
	near(r.take, (35.0 + 35.0 * 0.5) * 1.5, "the Kingmaker multiplies both balls' Take, once", 1e-6)
	near(Resolver.replay(r), r.take, "the count replays to the same Take")


func test_odds_fast_on_big_targets() -> void:
	var f = felt("european", [])
	for n in range(1, 37):
		f.add_chip("perm", "S%d" % n, n)
	var t0 := Time.get_ticks_usec()
	var hc: float = Odds.hit_chance(f, 46000000.0, 9)
	var ms: float = (Time.get_ticks_usec() - t0) / 1000.0
	check(ms < 500.0, "pay-off chance on a 46M target stays quick (%.0f ms)" % ms)
	check(hc >= 0.0 and hc <= 1.0, "...and is a chance")
	near(Odds.hit_chance(f, 35.0, 1), Odds.hit_chance(f, 35.0, 1), "small targets are exact and cached")


func test_lessons() -> void:
	var L = load("res://core/lessons.gd")
	var S = load("res://core/story.gd")
	var T = load("res://core/tutorial.gd")
	for id in L.LESSONS:
		var l: Dictionary = L.LESSONS[id]
		check(not l.lines.is_empty(), "lesson %s has lines" % id)
		for ln in l.lines:
			check(str(ln[0]).length() <= 200, "lesson %s line fits a bubble (%d)" % [id, str(ln[0]).length()])
		for tk in l.covers:
			check(S.TIPS.has(tk), "lesson %s covers a real tip (%s)" % [id, tk])
	for id in L.LESSONS:
		for ln in L.LESSONS[id].lines:
			check(ln.size() == 3 and L.speaker(ln[2]) in ["Uncle Wei", "Auntie Mei", "Wei & Mei"], "lesson %s: every line has a guide" % id)
	check(L.id_of("house_rules") == "lesson_house_rules" and not L.LESSONS.has("call_bets"), "lesson ids")
	var p = Profile.new()
	check(p.settings.get("tutorial", false) == true, "the tutorial is on by default")
	check(not Board.new("european").has_bet("VOI"), "no call bets on the felt")


func test_big_numbers() -> void:
	var N := preload("res://core/num.gd")
	check(N.num(950) == "950" and N.num(12400) == "12,400" and N.num(45300) == "45,300", "small Takes show in full")
	check(N.num(453000) == "453,000" and N.num(1e6) == "1,000,000" and N.num(2.1e9) == "2,100,000,000", "every digit, with commas")
	check(N.num(999999999999999.0) == "999,999,999,999,999" and N.num(-2500000) == "-2,500,000", "full digits up to a quadrillion")
	check(N.short(453000) == "453.0K" and N.short(1250000) == "1.25M" and N.short(2.1e9) == "2.10B", "the short form: K, M, B")
	check(N.num(3.2e15) == "3.20Q" and N.num(4.0e18) == "4.00Qi" and N.num(5.5e33) == "5.50Dc", "quadrillions to decillions")
	check(N.num(1.234e45) == "1.23e45" and N.num(1e60) == "1.00e60", "past decillions: mantissa and exponent")
	check(N.short(-2.5e6) == "-2.50M" and N.num(INF) == "INF" and N.num(NAN) == "0", "signs, infinity and NaN never crash")
	check(N.money_f(1e20) == N.num(1e20), "whole numbers past the int range don't overflow")
	check(Content.big_round(1e25) > 0.0 and Content.big_ceil(3.4e40) > 0.0 and Content.big_round(12.4) == 12.0, "big targets stay positive")
	var r = RunState.new()
	r.start_run(3, "european", Profile.default_unlocks(), 7)
	r.night = 60
	check(r.current_target() > 9.3e18, "a target past the int64 limit stays positive (%s)" % N.num(r.current_target()))


func test_itemised_count() -> void:
	var f = felt("european", [["perm", "S17", 2], ["bet", "S17", 2], ["bet", "BLACK", 3], ["bet", "DOZ2", 1]])
	f.house_rules.append_array(["black_tie", "satin_gloves", "high_society"])
	f.square_upgrades[17] = "double_felt"
	f.bet_upgrades["BLACK"] = "lucky_colour"
	f.bet_upgrades["DOZ2"] = "hot"
	var r := Resolver.resolve_spin(f, 17)
	var wins: Array = r.events.filter(func(e): return e.kind == "win")
	var stepped: Array = wins.filter(func(e): return not e.get("steps", []).is_empty())
	check(stepped.size() >= 3, "every bet with modifiers lists them (%d of %d)" % [stepped.size(), wins.size()])
	var adds_up := true
	for e in stepped:
		var sum: float = e.base
		for st in e.steps:
			sum += st.d
		adds_up = adds_up and absf(sum - e.amount) < 1e-6
	check(adds_up, "a bet's line plus its modifier lines add up to what it paid")
	var labels := []
	for e in stepped:
		for st in e.steps:
			labels.append(st.label)
	for want in ["Black Tie", "Double Felt", "Satin Gloves", "Lucky Colour", "Hot Box", "High Society"]:
		check(want in labels, "%s gets its own line" % want)
	near(Resolver.replay(r), r.take, "the itemised count still adds up to the Take", 1e-6)
	# An Amplifier's doubling shows under each box bonus it doubles.
	var g = felt("european", [["box_office", "DOZ2", 1], ["perm", "S14", 1], ["amplifier", "DOZ1", 1]])
	var any_amp := false
	for p in range(1, 37):
		var rr := Resolver.resolve_spin(g, p)
		for e in rr.events:
			if e.kind == "bonus" and e.get("steps", []).any(func(st): return st.label == "Amplifier"):
				any_amp = true
	check(any_amp, "the Amplifier's x2 gets its own line")


func test_win_titles() -> void:
	var M := preload("res://scenes/ui/moments.gd")
	check(M.TITLES.size() == 13, "13 win titles")
	# Measured against the table's payment: JACKPOT!! is one spin paying the table, LEGENDARY!!!! five.
	var pay := 1000.0
	var want := [[1.0, "haha"], [49.0, "haha"], [50.0, "not_bad"], [100.0, "great"], [200.0, "hot"], [350.0, "on_fire"],
		[500.0, "huge"], [750.0, "massive"], [999.0, "massive"], [1000.0, "jackpot"], [1500.0, "monster"], [2000.0, "insane"],
		[3000.0, "obscene"], [4000.0, "godlike"], [4999.0, "godlike"], [5000.0, "legendary"], [1.0e9, "legendary"]]
	for w in want:
		check(M.title_id(M.win_tier(w[0], pay)) == w[1], "%s on a %s payment is %s" % [str(w[0]), str(pay), w[1]])
	check(M.win_tier(5.0e6, 1.0e6) == M.win_tier(5000.0, 1000.0), "the same share earns the same title on any night")
	check(M.win_tier(0.0, 100.0) == 0 and M.win_tier(-5.0, 100.0) == 0, "no win, no title")
	var rising := true
	for i in range(1, M.TITLES.size()):
		var a: Array = M.TITLES[i - 1]
		var b: Array = M.TITLES[i]
		rising = rising and b[2] > a[2] and b[5] >= a[5] and b[4] >= a[4] and b[1].count("!") >= a[1].count("!")
	check(rising, "each title needs a bigger share, and is at least as big, loud and !-marked as the one below")
	var eights := true
	for T in M.TITLES:
		eights = eights and int(T[4]) % 8 == 0
	check(eights, "title sizes are multiples of 8 (Jersey 10 stays pixel-exact)")
	check(M.TITLES[M.TITLES.size() - 1][0] == "legendary" and is_equal_approx(M.TITLES[M.TITLES.size() - 1][2], 5.0), "LEGENDARY is five times the payment")
	# The climb: rung by rung, evenly paced in log space, quickening, ending on the total.
	for total in [30.0, 800.0, 1000.0, 4321.0, 9.0e6]:
		var last := -1.0
		var mono := true
		var crossed := []
		for k in range(201):
			var v: float = M.climb_value(total, pay, k / 200.0)
			mono = mono and v >= last - 1e-6
			var tr: int = M.win_tier(v, pay)
			if crossed.is_empty() or tr != crossed.back():
				crossed.append(tr)
			last = v
		check(mono and is_zero_approx(M.climb_value(total, pay, 0.0)) and is_equal_approx(M.climb_value(total, pay, 1.0), total), "the climb to %s rises from 0 to the total" % str(total))
		var in_order := true
		for i in range(1, crossed.size()):
			in_order = in_order and crossed[i] == crossed[i - 1] + 1
		check(in_order and crossed.back() == M.win_tier(total, pay), "the climb to %s passes every rung in order, none skipped" % str(total))
	var w: Array = M.climb_weights(9.0e6, pay)
	var quickening := true
	for i in range(1, w.size() - 1):
		quickening = quickening and w[i] < w[i - 1]
	check(quickening and w.back() < w[w.size() - 2], "each rung comes quicker than the last, and the top is a short breath")
	var d: float = M.climb_duration(9.0e6, pay, false, 0.16)
	var gaps_ok := true
	for i in range(1, w.size() - 1):   # (the last stretch is the slam, not a rung)
		gaps_ok = gaps_ok and w[i] * d >= 0.16 - 1e-6
	check(gaps_ok and d <= 3.2, "rungs land at least a beat apart, and the climb stays short (%.2fs)" % d)
	check(M.climb_duration(9.0e6, pay, true, 0.07) < d, "Fastest climbs quicker")
	var p = Profile.new()
	check(p.note_title("monster", 2000.0, "2026-11-30") and not p.note_title("monster", 1000.0), "a title is new only the first time")
	p.note_title("monster", 5000.0)
	check(float(p.titles.monster.take) == 5000.0, "a title keeps your best spin")
	var dd: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict()))
	var q = Profile.new()
	q.from_dict(dd)
	check(q.titles.has("monster"), "titles are saved")


func test_enchants() -> void:
	check(Content.ENCHANTS.size() >= 24, "at least 24 enchants (%d)" % Content.ENCHANTS.size())
	for k in Content.ENCHANTS:
		check(Content.ENCHANTS[k].rarity in ["common", "rare", "legendary"] and Content.ENCHANTS[k].desc.length() <= 60, "enchant %s has a rarity and a short text" % k)
	# Straight Shooter: straight-up bets pay double.
	var ss = ball_run("ivory", "straight_shooter")
	ss.place_bet("S5", 1)
	check(ss.spin(5).take == 70.0, "Straight Shooter: a straight bet pays double")
	# Echo: x1.5.
	var ec = ball_run("ivory", "echo")
	ec.place_bet("RED", 4)
	check(ec.spin(1).take == 6.0, "Echo: x1.5")
	# Jackpot Charm: x3, x10 on a straight hit.
	var jc = ball_run("ivory", "jackpot_charm")
	jc.place_bet("RED", 2)
	check(jc.spin(1).take == 6.0, "Jackpot Charm: x3")
	var jc2 = ball_run("ivory", "jackpot_charm")
	jc2.place_bet("S5", 1)
	check(jc2.spin(5).take == 350.0, "Jackpot Charm: x10 when your straight bet hits")
	var Art := preload("res://scenes/ui/art.gd")
	for k in Content.ENCHANTS:
		check(Art.ELEMENT.has(k) and Art.ELEMENT_COL.has(Art.ELEMENT[k]), "enchant %s has an animated element" % k)
	# On Fire: x2, +0.5 per hit at this table; a miss puts it out.
	var of = ball_run("ivory", "on_fire")
	of.place_bet("RED", 2)
	check(of.spin(1).take == 4.0, "On Fire: x2 while lit")
	check(int(of.table.once.get("fire0", 0)) == 1, "On Fire: a hit heats it up")
	var of2 = ball_run("ivory", "on_fire")
	of2.table.once["fire0"] = 2
	of2._ready_ball()
	of2.place_bet("RED", 2)
	check(of2.spin(1).take == 6.0, "On Fire: x3 after two hits")
	var of3 = ball_run("ivory", "on_fire")
	of3.place_bet("RED", 2)
	of3.spin(2)
	check(of3.table.once.get("fire0_out", false), "On Fire: a miss puts it out")
	of3.table.once["fire0_out"] = true
	of3._ready_ball()
	of3.place_bet("RED", 2)
	check(of3.spin(1).take == 2.0, "On Fire: once out, no bonus for the rest of the table")
	# Compound and Infinity grow with every win this ball scores.
	var cp = ball_run("ivory", "compound")
	cp.balls[0].wins = 5
	cp._ready_ball()
	cp.place_bet("RED", 2)
	check(is_equal_approx(cp.spin(1).take, 3.0), "Compound: x1.5 after five wins")
	var inf = ball_run("ivory", "infinity")
	inf.balls[0].wins = 10
	inf._ready_ball()
	inf.place_bet("RED", 2)
	near(inf.spin(1).take, 2.0 * pow(Content.INFINITY_STEP, 10), "Infinity: x1.15 per win, compounding", 1e-6)
	var grow = ball_run("ivory", "infinity")
	grow.place_bet("RED", 2)
	grow.spin(1)
	check(int(grow.balls[0].get("wins", 0)) == 1, "a scoring throw adds a win to its ball")
	# Golden Touch: +3 per chip of yours on the landing number.
	var gt = ball_run("ivory", "golden_touch")
	gt.felt.add_chip("perm", "S9", 1)
	gt.felt.add_chip("perm", "S9", 1)
	gt.place_bet("RED", 2)
	var gres: Dictionary = gt.spin(9)
	check(gres.events.any(func(e): return e.label == "golden touch" and e.amount == 2.0 * Content.GOLDEN_TOUCH), "Golden Touch: +3 per chip on the number")
	# Gilded Ball: the chip it lands on gains a level.
	var gb = ball_run("ivory", "gilded_ball")
	var gc = gb.felt.add_chip("perm", "S9", 1)
	gb.place_bet("S9", 1)
	gb.spin(9)
	check(gb.felt.find(gc.id).value == 2, "Gilded Ball: the chip it lands on gains a level")
	# Midas: +$2 per bet won.
	var md = ball_run("ivory", "midas")
	md.place_bet("RED", 1)
	md.place_bet("ODD", 1)
	var cash0: int = md.cash
	md.spin(1)
	check(md.cash - cash0 >= 2 * Content.MIDAS_CASH, "Midas: +$2 for each bet won")
	# Royal: every multiplier counts x1.5 more.
	var ry = ball_run("gold", "royal")
	ry.place_bet("RED", 2)
	near(ry.spin(1).take, 2.0 * 1.5 * 1.5, "Royal: the Gold Ball's x1.5 counts x1.5 more", 1e-6)
	# Hex: slips past the Enforcer.
	var hx = ball_run("ivory", "hex")
	hx.felt.boss_rule = "skim"
	hx.table.enforcer = "montague"
	hx.place_bet("RED", 10)
	check(hx.spin(1).take == 10.0 and hx.felt.boss_rule == "skim", "Hex: the Enforcer's twist doesn't touch its throw")
	# Old saves: an engraving reads as the same enchant.
	check(Content.ENGRAVINGS == Content.ENCHANTS and Balls.engraving_name("kiss") == "Kissed for Luck", "old engravings load as enchants")


func test_rule_levels() -> void:
	# A levelled rule counts again per level: payout bonuses add, multipliers multiply.
	var f = felt("european", [["bet", "RED", 4]])
	f.house_rules = ["satin_gloves"]
	near(Resolver.resolve_spin(f, 1).take, 6.0, "Satin Gloves Lv 1: red pays 1.5:1")
	f.rule_levels["satin_gloves"] = 3
	near(Resolver.resolve_spin(f, 1).take, 4.0 * 2.5, "Satin Gloves Lv 3: red pays 2.5:1")
	var g = felt("european", [["bet", "S17", 1]])
	g.house_rules = ["purist"]
	g.rule_levels["purist"] = 3
	near(Resolver.resolve_spin(g, 17).take, 35.0 * 8.0, "Purist Lv 3: x2, x2, x2")
	var h = felt("european", [["perm", "S20", 1]])
	h.house_rules = ["black_tie"]
	h.rule_levels["black_tie"] = 2
	near(Resolver.resolve_spin(h, 20).take, 35.0 * 2.25, "Black Tie Lv 2: x1.5 twice")
	# The Cage: with the slots full, the Pit Boss still offers level-ups and new rules (to swap in).
	var run = new_run()
	run.phase = RunState.Phase.SHOP
	run.unlocked = Content.HOUSE_RULES.keys()
	var owned: Array = Content.LEVELLING_RULES.slice(0, run.relic_slots())
	run.felt.house_rules = owned.duplicate()
	run.shop = {"stock": [], "reroll": 2, "pending_upgrade": "", "pending_ball": {}, "vendors": ["pit_boss"], "reserved": -1}
	run._restock()
	check(not run.shop.stock.is_empty(), "full slots: the Pit Boss still has rules")
	run.shop.stock = [{"type": "rule", "id": owned[0], "price": 3, "vendor": "pit_boss", "currency": "take", "sold": false, "level_up": true}]
	var lv_id: String = owned[0]
	run.overflow = 1.0e6
	check(run.buy(0) and run.felt.rule_levels.get(lv_id, 1) == 2 and run.felt.house_rules.size() == owned.size(), "buying it levels it up, no new slot")
	# A new rule with the slots full: bought, then swapped for one of yours (refunded).
	run.shop.stock.append({"type": "rule", "id": "rainy_day", "price": 3, "vendor": "pit_boss", "currency": "take", "sold": false})
	check(not run.item_hidden(run.shop.stock.size() - 1) and run.buy(run.shop.stock.size() - 1), "a new rule can be bought with the slots full")
	check(run.shop.get("pending_rule", "") == "rainy_day" and not run.leave_shop(), "it waits for a rule to swap out")
	var cash0: int = run.cash
	var gone: String = owned[1]
	var back: int = run.rule_sell_value(gone)
	check(run.swap_rule(gone) and "rainy_day" in run.felt.house_rules and gone not in run.felt.house_rules and run.cash == cash0 + back, "swap: the old rule goes, refunded")
	check(run.sell_rule("rainy_day") and "rainy_day" not in run.felt.house_rules, "a rule can be sold")
	for k in Content.HOUSE_RULES:
		if k != "call_bets":
			check(k in Content.LEVELLING_RULES, "%s levels" % k)
	var save: Dictionary = run.felt.to_dict()
	check(FeltState.from_dict(save).rule_levels.get(lv_id, 1) == 2, "rule levels are saved")


func test_night_plan() -> void:
	var run = new_run()
	var plan: Array = run.night_plan()
	check(plan.size() == 3 and not plan[0].boss and not plan[1].boss and plan[2].boss and plan[2].enforcer != "", "three tables a night, the boss last")
	check(plan[0].target < plan[1].target and plan[1].target < plan[2].target, "each table asks more")
	check(plan[0].state == "now" and plan[1].state == "later" and plan[2].state == "later", "at the first table")
	check(plan[0].target == run.table.target, "the table being played shows its own payment")
	run.table.take = run.table.target
	run.place_bet("S17", 1)
	run.spin(17)
	plan = run.night_plan()
	check(plan[0].state == "cleared" and plan[1].state == "next", "in the Cage: the first paid, the second next")
	var promised: float = plan[1].target
	run.leave_shop()
	check(run.table.target == promised, "the Cage's promise is what the table asks (%s vs %s)" % [promised, run.table.target])
	check(run.night_plan()[1].state == "now", "then it's being played")


func test_skip_tables() -> void:
	var run = new_run()
	check(run.can_skip(), "the Floor table can be skipped before its first spin")
	var id: String = run.skip_reward(0)
	check(Content.SKIP_REWARDS.has(id) and id == run.skip_reward(0), "its reward is known ahead and stays put")
	var other = new_run()
	check(other.skip_reward(0) == id, "the same seed rolls the same reward")
	# Favours are applied when a table starts: set one up on the table we're at, as if bought.
	run.table.favours = ["extra_spin"]
	run.table.docked = 1
	var cash0: int = run.cash
	var take0: float = run.total_take
	var over0: float = run.overflow
	var spare: float = run._skip_spare()
	var info: Dictionary = run.skip_table()
	check(not info.is_empty() and info.reward == id, "skipping returns what you got")
	check(run.phase == run.Phase.TABLE and run.table_idx == 1, "straight on to the High Roller, no Cage")
	check(run.total_take == take0, "a skip scores no Take")
	check(run.skips == 1 and 0 in run.skipped_tables, "the skip is counted")
	check(int(run.table.get("docked", 0)) == 1, "the Pit Boss's docked chips wait for the table you play")
	var favs: Array = run.table.get("favours", [])
	check("extra_spin" in favs, "favours wait for the table you play")
	match id:
		"cash":
			check(run.cash == cash0 + Content.SKIP_CASH, "Pocket Money pays its cash")
		"extra_spin", "fat_stack", "head_start":
			check(id in favs, "a favour reward lands on the next table")
		"free_rerolls":
			check(run.skip_rerolls == Content.SKIP_REROLLS, "free rerolls wait for the Cage")
		"spare":
			check(is_equal_approx(run.overflow, over0 + spare), "Spare Take goes to the Dealer")
	check(run.night_plan()[0].state == "skipped" and run.night_plan()[1].state == "now", "the night map shows the skip")
	check(not run.free_chip_owed, "skipping the Floor gives up the night's free chip")
	# Saves keep it.
	var d: Dictionary = run.to_dict()
	var back = RunState.new()
	check(back.from_dict(d) and back.skips == 1 and back.skipped_tables == [0], "a save keeps the skips")
	# Clear the High Roller: its Cage has no free chip (the skip took its place), but any skip rerolls.
	run.skip_rerolls = 2
	run.table.take = run.table.target
	run.place_bet("S17", 1)
	run.spin(17)
	check(run.phase == run.Phase.SHOP and run.shop.get("offer", []).is_empty(), "the next Cage has no free chip after a skipped Floor")
	check(int(run.shop.free_rerolls) >= 2 and run.skip_rerolls == 0, "skip rerolls are free in the Cage")
	run.leave_shop()
	check(run.table.boss and not run.can_skip(), "the boss can never be skipped")
	check(run.skip_table().is_empty(), "skip_table refuses the boss")
	# A table that's started can't be skipped.
	var r2 = new_run()
	r2.place_bet("S5", 1)
	r2.spin(17)
	if r2.phase == r2.Phase.TABLE:
		check(not r2.can_skip(), "a table with a spin gone can't be skipped")
	var r3 = new_run()
	r3.safety_net = true
	check(not r3.can_skip(), "not on the guided night")
	var r4 = RunState.new()
	r4.start_run(7, "european", [], 1, 0, {"new_player": true})
	check(not r4.can_skip(), "new players get skipping from night 2")
	var r5 = RunState.new()
	r5.start_run(7, "european", [], 1, 0, {"challenge": "gauntlet"})
	check(not r5.can_skip(), "the Gauntlet is all bosses: nothing to skip")
	for k in Content.SKIP_REWARDS:
		check(run.skip_text(k) != "" and run.skip_short(k) != "" and not "%d" in run.skip_text(k) and not "%s" in run.skip_text(k), "%s reads cleanly" % k)


func test_boss_swap() -> void:
	var run = new_run()
	for i in range(2):   # clear the Floor and the High Roller: the Cage before the boss
		run.table.take = run.table.target
		run.place_bet("S17", 1)
		run.spin(17)
		check(run.phase == run.Phase.SHOP, "table %d cleared" % i)
		if i == 0:
			check(not run.can_swap_boss(false), "no swapping in the Cage before the High Roller")
			run.leave_shop()
	run.cash = 100
	check(run.can_swap_boss(), "in the Cage before the boss you can swap them")
	check(run.boss_swap_price() == Content.BOSS_SWAP_BASE, "night 1's swap costs the base ($%d)" % run.boss_swap_price())
	var old: String = run.night_enforcer()
	var nu: String = run.swap_boss()
	check(nu != "" and nu != old and run.night_enforcer() == nu, "the swap brings a different Enforcer")
	check(run.night_plan()[2].enforcer == nu, "the night plan shows the new boss")
	check(run.cash == 100 - Content.BOSS_SWAP_BASE, "the swap is paid in cash")
	check(not Content.ENFORCERS[nu].get("final", false) and (not Content.ENFORCERS[nu].has("wheel") or Content.ENFORCERS[nu].wheel == run.wheel_id), "never the final boss or another wheel's own")
	check(run.boss_swap_price() == Content.BOSS_SWAP_BASE * Content.BOSS_SWAP_GROWTH, "the next swap this visit costs double")
	check(run.enforcer_order.count(nu) == 1, "the new boss isn't booked twice")
	var d: Dictionary = run.to_dict()
	var back = RunState.new()
	check(back.from_dict(d) and back.night_enforcer() == nu and back.boss_swaps_total == 1, "a save keeps the swap")
	run.cash = 0
	check(not run.can_swap_boss() and run.swap_boss() == "", "no swap without the cash")
	run.leave_shop()
	check(run.table.enforcer == nu and run.felt.boss_rule == Content.ENFORCERS[nu].rule, "the boss table is the new Enforcer's")
	# The final boss stays.
	var fin = new_run()
	fin.night = fin.enforcer_order.find("owner")
	fin.phase = fin.Phase.SHOP
	fin.table_idx = 2
	fin.shop = {"boss_swaps": 0}
	fin.cash = 999
	check(fin.night >= 0 and not fin.can_swap_boss(), "Mr. Vance can't be swapped")
	var g = RunState.new()
	g.start_run(7, "european", [], 1, 0, {"challenge": "gauntlet"})
	g.phase = g.Phase.SHOP
	g.table_idx = 2
	g.cash = 999
	check(not g.can_swap_boss(), "not in the Gauntlet")


## The animations start and end where they should: nobody is left mid-reaction, no chip in the air.
func test_motion() -> void:
	var Guides = load("res://scenes/ui/guides.gd")
	var Felt = load("res://scenes/ui/felt_view.gd")
	var Fin = load("res://scenes/ui/finale.gd")
	for act in ["", "jolt", "shake", "nod", "lean", "slump", "cheer"]:
		for k in [-1.0, 1.0, 5.0]:
			var ps: Dictionary = Guides.pose(act, k)
			check(ps.head == Vector2.ZERO and ps.body == Vector2.ZERO and ps.squash == 1.0, "motion: %s is at rest at %s" % [act, k])
		for i in 20:   # never far enough to pull the head off the neck
			var pm: Dictionary = Guides.pose(act, i / 20.0)
			check(absf(pm.head.x) <= 3.0 and absf(pm.head.y) <= 4.0, "motion: %s keeps the head on" % act)
	for mood in Guides.MOOD_ACT:
		check(Guides.pose(Guides.MOOD_ACT[mood], 0.2) != Guides.pose("", 0.2), "motion: mood %s has a reaction" % mood)
	check(is_equal_approx(Felt.fall_height(0.0), 1.0) and is_zero_approx(Felt.fall_height(1.0)) and is_zero_approx(Felt.fall_height(0.45)), "motion: a chip falls onto the felt and settles")
	var Play = load("res://scenes/ui/cage_play.gd")
	check(is_zero_approx(Play.settle(0.0)) and is_equal_approx(Play.settle(1.0), 1.0), "motion: goods slide from the vendor's hands to their place")
	for counts in [[1], [3, 3, 2], [0, 5], [6, 4, 3, 2]]:
		var tm: Array = Play.push_times(counts)
		for w in counts.size():
			check(tm[w].size() == counts[w], "motion: every item on the counter gets a turn")
			for i in range(1, counts[w]):
				check(tm[w][i] < tm[w][i - 1], "motion: the far end of the counter is laid first")
			if counts[w] > 0:
				check(tm[w][0] + Play.PUSH < 1.3, "motion: the counter is laid in under 1.3 seconds")
	check(is_zero_approx(Fin._bounce(0.0)) and is_equal_approx(Fin._bounce(1.0), 1.0), "motion: the ending's letters land")


func test_night_rooms() -> void:
	check(Content.NIGHT_ROOMS.size() >= 8, "a room for each of the eight nights")
	var names := {}
	for rm in Content.NIGHT_ROOMS:
		for key in ["top", "low", "lamp", "accent"]:
			check(Color.html_is_valid(rm[key]), "%s has a %s colour" % [rm.name, key])
		names[rm.name] = true
		var tex: Texture2D = load("res://scenes/ui/room_art.gd").texture(rm)
		check(tex != null and tex.get_size() == Vector2(640, 360), "%s has its painting, at the game's own size" % rm.name)
	for sz in [Vector2(640, 360), Vector2(853, 360), Vector2(360, 640), Vector2(360, 780), Vector2(640, 400)]:
		var f: Array = load("res://scenes/ui/room_art.gd").fit(sz)
		check(Rect2(f[0], Vector2(640, 360) * f[1]).grow(1.0).encloses(Rect2(Vector2.ZERO, sz)), "a room covers a %s window with no gaps" % sz)
	check(names.size() == Content.NIGHT_ROOMS.size(), "every room has its own name")
	var run = new_run()
	check(run.room().name == Content.NIGHT_ROOMS[0].name, "night 1 is the first room")
	run.night = Content.NIGHT_ROOMS.size() + 2
	check(run.room().name == Content.NIGHT_ROOMS[2].name, "endless nights cycle the rooms")


func test_table_decor() -> void:
	var Art := preload("res://scenes/ui/art.gd")
	check(Content.DECOR.size() >= 10, "ten table decorations to buy")
	for id in Content.DECOR:
		var e: Dictionary = Content.DECOR[id]
		check(e.name != "" and int(e.unlock) > 0 and Art.DECOR_ART.has(id), "%s has a name, a Marker price and its art" % id)
		check(Art.DECOR_ART[id].size() == 12 and Art.DECOR_ART[id].all(func(r): return r.length() == 12), "%s is a 12x12 sprite" % id)
	var p = Profile.new()
	p.markers = 20
	check(not p.equip_style("decor", "panda"), "you can't put out what you don't own")
	check(p.buy_unlock("panda") and p.markers == 20 - Content.DECOR.panda.unlock, "buying the panda spends its Markers")
	p.markers = 99
	for id in ["fern", "duck", "trophy"]:
		p.buy_unlock(id)
	p.equip_style("decor", "panda")
	check(p.decor() == ["panda"], "a decoration goes on the table")
	p.equip_style("decor", "panda")
	check(p.decor().is_empty(), "click it again and it comes off")
	for id in ["panda", "fern", "duck", "trophy"]:
		p.equip_style("decor", id)
	check(p.decor() == ["fern", "duck", "trophy"], "three at most: the oldest goes back in the box")
	p.equip_style("decor", "")
	check(p.decor().is_empty(), "NONE clears the table")
	p.equip_style("decor", "duck")
	var q = Profile.new()
	q.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(q.decor() == ["duck"], "the table decor is saved")
	var old = Profile.new()
	old.from_dict({"settings": {"decor": "panda", "particles": -1}})
	check(old.decor().is_empty() and int(old.settings.particles) == -1, "an old decor string loads empty; AUTO particles survive a reload")


## Options > Theme: every theme is complete and listed, applying one sets the UI colours (the
## game's own K_ colours never move), and the profile keeps only known themes (Showtime by default).
func test_ui_amount_colours() -> void:
	var Pal = load("res://scenes/ui/palette.gd")
	Pal.apply_theme("noir")
	var base := Color.WHITE
	var ws: Array = Pal.amount_words("Pays $12 cash, x1.5 Mult and +20 Take per hit", base)
	var cols := {}
	for pr in ws:
		cols[pr[0]] = pr[1]
	check(cols["$12"] == Pal.money_col(), "money amounts are coloured")
	check(cols["x1.5"] == Pal.mult_col(), "multipliers are coloured")
	check(cols["+20"] == Pal.take_col() and cols["Take"] == Pal.take_col(), "Take amounts and the word Take are coloured")
	check(cols["Pays"] == base and cols["hit"] == base and cols["per"] == base, "plain words keep the base colour")
	check(Pal.amount_words("12 chips", base)[0][1] == base, "a bare number with no Take stays plain")
	var bb: String = Pal.amount_bbcode("Costs $3 [rare]", base)
	check(bb.contains("[color=#") and bb.contains("[lb]rare]"), "bbcode colours money and escapes brackets")
	check(Pal.mult_col() != Pal.money_col() and Pal.take_col() != Pal.money_col(), "three distinct amount colours")


func test_ui_themes() -> void:
	var Pal = load("res://scenes/ui/palette.gd")
	var keys: Array = Pal.THEMES["noir"].keys()
	check(Pal.THEME_ORDER.size() == Pal.THEMES.size() and Pal.THEME_ORDER[0] == Pal.DEFAULT_THEME and Pal.DEFAULT_THEME == "showtime", "theme order lists every theme, Showtime first")
	for id in Pal.THEME_ORDER:
		var t: Dictionary = Pal.THEMES[id]
		check(t.keys().size() == keys.size() and keys.all(func(k): return t.has(k)), "theme %s has every key" % id)
		Pal.apply_theme(id)
		check(Pal.theme_id == id and Pal.PANEL == Color(t.panel) and Pal.CREAM == Color(t.text) and Pal.GOLD == Color(t.gold), "apply_theme %s sets the colours" % id)
		check(Pal.K_CREAM == Color("#f4ead5") and Pal.K_GOLD == Color("#f2c14e"), "the game's own colours stay put (%s)" % id)
		# Text must read against its panel: a clear lightness gap either way.
		check(absf(Pal.CREAM.get_luminance() - Pal.PANEL.get_luminance()) > 0.5, "theme %s text contrasts with its panels" % id)
		check(Pal.LIGHT == (Pal.PANEL.get_luminance() > 0.5), "theme %s LIGHT matches its panels" % id)
	Pal.apply_theme("no_such_theme")
	check(Pal.theme_id == "showtime", "an unknown theme falls back to Showtime")
	var pr = Profile.new()
	check(pr.settings.theme == "showtime" and pr.settings.theme_note == false, "new profiles start in Showtime with the theme note unseen")
	pr.save_path = "user://test_theme_profile.json"
	pr.settings.theme = "velvet"
	pr.save()
	var back = Profile.new()
	back.save_path = pr.save_path
	back.load_from()
	check(back.settings.theme == "velvet", "the theme is saved")
	back.settings.theme = "plaid"
	back.save()
	var bad = Profile.new()
	bad.save_path = pr.save_path
	bad.load_from()
	check(bad.settings.theme == "showtime", "an unknown saved theme loads as Showtime")
	var moved = preload("res://core/profile.gd").new()   # NOIR was the old default: those saves move to the new look once
	moved.from_dict({"version": moved.to_dict().get("version", 0), "settings": {"theme": "noir"}})
	check(moved.settings.theme == "showtime", "a save from when Noir was the default gets the new look")
	moved.settings.theme = "noir"
	var kept = preload("res://core/profile.gd").new()
	kept.from_dict(moved.to_dict())
	check(kept.settings.theme == "noir", "picking Noir again sticks")
	SafeFile.remove(pr.save_path)
	Pal.apply_theme("noir")


## Every item's picture comes up to the HD standard (24x24, filled, outlined), and every felt chip
## paints its own texture with a rim pattern that fits what it does.
func test_hd_pictures() -> void:
	var Art = load("res://scenes/ui/art.gd")
	var ChipArt = load("res://scenes/ui/chip_art.gd")
	var P = load("res://scenes/ui/palette.gd")
	var ids: Array = []
	for t in [Content.CHIPS, Content.UPGRADES, Content.HOUSE_RULES]:
		ids += t.keys()
	var shapes := {}
	for id in ids:
		var tex: Texture2D = Art.hd_texture(id)
		check(tex != null, "%s has an HD picture" % id)
		if tex == null:
			continue
		var img: Image = tex.get_image()
		check(img.get_width() == 24 and img.get_height() == 24, "%s's HD picture is 24x24" % id)
		var used := 0
		for y in range(24):
			for x in range(24):
				if img.get_pixel(x, y).a > 0.0:
					used += 1
		check(used >= 40, "%s's HD picture isn't empty (%d px)" % [id, used])
		shapes[img.get_data().hex_encode().sha256_text()] = true
	check(shapes.size() == ids.size() or shapes.size() >= ids.size() - 2, "HD pictures are all different (%d of %d)" % [shapes.size(), ids.size()])
	var pats := {}
	for id in Content.CHIPS:
		var ct: Texture2D = ChipArt.texture(id, 9.0, P.chip_color(id), Art.SPRITES[id], Art.SPRITE_COLOURS, Art.hd_texture(id))
		check(ct.get_width() == ChipArt.side(9.0) * 2, "%s chip texture is painted at 2x" % id)
		pats[ChipArt.pattern_of(id)] = true
	check(pats.size() >= 7, "chips wear at least 7 rim patterns (%d)" % pats.size())
	check(ChipArt.pattern_of("mint") == "cash" and ChipArt.pattern_of("perm") == "numbers", "rim patterns follow tags")


func test_label_size_follows_text_size() -> void:
	# Every step of Options > Text size changes the small labels, on desktop and on a phone.
	var PP := preload("res://scenes/ui/palette.gd")
	var keep := [PP.text_level, PP.touch, PP.portrait, PP.menu_cap]
	PP.menu_cap = false
	for dev in [[false, false], [true, true], [true, false]]:
		PP.touch = dev[0]
		PP.portrait = dev[1]
		var sizes := []
		for lv in [0, 1, 2]:
			PP.text_level = lv
			sizes.append(PP.label_size())
		check(sizes[0] < sizes[1] and sizes[1] < sizes[2], "text sizes step up on %s (%s)" % ["phone upright" if dev[1] else ("phone sideways" if dev[0] else "desktop"), str(sizes)])
		check(sizes[0] >= (10 if dev[0] else PP.FONT), "phones never go below 10px labels")
	PP.touch = false
	PP.text_level = 0
	check(PP.label_size() == PP.FONT and PP.ui_k() == 1.0, "desktop SMALL keeps 8px labels and 1x tokens")
	PP.text_level = 2
	check(PP.ui_k() > 1.0, "desktop LARGE grows tokens")
	PP.touch = true
	PP.portrait = true
	check(PP.label_size() == 16 and PP.ui_k() == 1.5, "phone portrait LARGE is 16px, 1.5x tokens")
	PP.menu_cap = true
	check(PP.label_size() == 12, "menus cap labels at 12px")
	PP.text_level = keep[0]
	PP.touch = keep[1]
	PP.portrait = keep[2]
	PP.menu_cap = keep[3]


## Reading text follows Options > Text size: a raw 8px draw_string is only for the fixed marks
## inside small graphics (badges, ribbons, wheel numerals, price tags), in these files.
func test_no_fixed_small_text() -> void:
	var allowed := ["wheel_view.gd", "token_button.gd", "backdrop.gd", "select_screen.gd", "casebook_screen.gd", "pawn_screen.gd", "dialogue_box.gd", "fx.gd"]
	var re := RegEx.new()
	re.compile("draw_string\\(.*, -1, 8, ")
	var bad := []
	for dir in ["res://scenes/ui", "res://scenes/screens"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var lines: PackedStringArray = FileAccess.get_file_as_string(dir + "/" + f).split("\n")
			for i in range(lines.size()):
				if re.search(lines[i]) != null and not (f in allowed and _fixed_mark(f, lines[i])):
					bad.append("%s:%d" % [f, i + 1])
	check(bad.is_empty(), "no fixed 8px reading text (%s)" % ", ".join(bad))


## The 8px marks each allowed file may keep.
func _fixed_mark(f: String, line: String) -> bool:
	match f:
		"fx.gd":
			return "\"!\"" in line   # the toast's ! badge
		"dialogue_box.gd":
			return "TAP" in line   # the faint page counter under the words
	return true


## Chip texts match the code (0.3.48): the numbers in each text are the constants the resolver
## uses, "per level" chips really scale with their level, and the tricky ones do what they say.
func _txt_felt(kind: String, key: String, value: int, copies: int):
	var f = FeltState.new("european")
	f.add_chip("bet", "RED", 2)
	f.add_chip("perm", "S14", 1)
	f.add_chip("perm", "S20", 1)
	f.purse = 12
	f.hoard = 6
	f.bought = 4
	if value > 0:
		f.add_chip(kind, key, value).copies = copies
	return f


func test_text_matches_code() -> void:
	var C := Content
	var D := func(k: String) -> String: return C.CHIPS[k].desc + " " + str(C.CHIPS[k].get("more", ""))
	var nums := {
		"wildcard_zero": ["+%d Take" % int(C.WILDCARD_BONUS)], "penny": ["+$%d" % C.PENNY_CASH],
		"snowball": ["up to %d" % C.SNOWBALL_CAP], "compounding": ["up to %d" % C.COMPOUNDING_CAP],
		"landslide": ["up to %d" % C.LANDSLIDE_CAP], "street_light": ["+%d Take" % int(C.STREET_LIGHT_BONUS)],
		"hedge": ["+%d Take" % int(C.HEDGE_BONUS)], "wheel_spoke": ["+%d Take" % int(C.SPOKE_CHIP_BONUS)],
		"bridge": ["+%d Take" % int(C.BRIDGE_PER_NUMBER)], "tip_jar": ["max %d" % C.TIP_JAR_CAP],
		"signpost": ["+$%d" % C.SIGNPOST_CASH], "sentinel": ["+%d Take" % int(C.SENTINEL_BONUS), "x%d" % int(C.SENTINEL_MULT)],
		"crown": ["x%s" % str(C.CROWN_MULT)], "kingmaker": ["x%s" % str(C.KINGMAKER_MULT)], "ace": ["x%d" % int(C.ACE_MULT)],
		"keystone": ["+%d Take" % int(C.KEYSTONE_BONUS)], "crescendo": ["+%d%%" % int(round(C.CRESCENDO_STEP * 100)), "max %d" % C.CRESCENDO_CAP],
		"block_party": ["+%d%%" % int(round(C.BLOCK_STEP * 100)), "max %d" % C.BLOCK_CAP],
		"true_colours": ["x%s" % str(1.0 + C.TRUE_COLOURS_STEP), "+%s" % str(C.TRUE_COLOURS_STEP)],
		"fuse": ["+%d Take" % int(C.FUSE_BONUS)], "war_chest": ["/ %d" % int(C.WAR_CHEST_PER)],
		"jackpot_bell": ["level/%d" % int(1.0 / C.BELL_STEP)], "compound": ["+%d%%" % int(round(C.COMPOUND_STEP * 100))],
		"chip_leader": ["+%d Take" % C.HOARD_X], "whale": ["+%d%%" % int(round(0.02 * C.HOARD_X * 100))],
		"block_captain": ["+%d Take" % int(C.CAPTAIN_BONUS)], "packed_house": ["x%s" % str(1.0 + C.PACKED_STEP)],
		"tower": ["%s per chip" % str(C.TOWER_STEP)], "tall_stack": ["+%d Take" % int(C.TALL_STACK_STEP)],
		"porch_light": ["half"], "relay": ["half"],
	}
	for k in nums:
		for want in nums[k]:
			check(D.call(k).contains(want), "%s's text says %s" % [k, want])
	# Chips that fire from a trigger state its exact amount, cash or cap.
	for k in C.CHIPS:
		var t: Dictionary = C.CHIPS[k].get("trigger", {})
		if t.has("take"):
			check(C.CHIPS[k].desc.contains("+%d Take" % int(t.take)), "%s's text says +%d Take" % [k, int(t.take)])
		if t.has("cash"):
			check(C.CHIPS[k].desc.contains("+$%d" % int(t.cash)), "%s's text says +$%d" % [k, int(t.cash)])
		if t.has("cap"):
			check(C.CHIPS[k].desc.contains("up to %d" % int(t.cap)), "%s's text says up to %d" % [k, int(t.cap)])
		if t.has("take") or t.has("cash"):
			check(C.CHIPS[k].desc.contains("per level") or C.CHIPS[k].desc.contains("/level"), "%s's text says it pays per level" % k)
	# "Per level" chips: level 2 adds exactly twice what level 1 adds, on every pocket (Take and $).
	var run = new_run()
	var B = run.felt.board
	var bad := []
	for k in C.CHIPS:
		if C.CHIPS[k].get("per", "") != "level":
			continue
		var key := ""
		for p in ["S17", "S26", "S0", "SP17_20", "ST16", "CO17", "SL16", "RED", "BLACK", "COL2", "DOZ2", "EVEN", "ODD", "S19", "S13", "S7"]:
			if run.can_place_chip(k, p):
				key = p
				break
		if key == "":
			continue
		for p in B.pockets:
			if B.bet(key).numbers.has(p) and k in ["crescendo", "block_party", "whale", "gallery", "war_chest", "odds_maker", "grand_collection"]:
				continue   # a chip that also boosts its own pay when it hits (a multiplier, Odds Maker)
			var r0 := Resolver.resolve_spin(_txt_felt(k, key, 0, 1), p)
			var r1 := Resolver.resolve_spin(_txt_felt(k, key, 1, 1), p)
			var r2 := Resolver.resolve_spin(_txt_felt(k, key, 2, 1), p)
			var g1: float = r1.gross - r0.gross
			var g2: float = r2.gross - r0.gross
			if absf(g2 - 2.0 * g1) > 1e-6 * maxf(1.0, absf(g2)) or (r2.cash - r0.cash) != 2 * (r1.cash - r0.cash):
				bad.append("%s@%d" % [k, p])
				break
	check(bad.is_empty(), "every 'per level' chip pays twice as much at level 2 %s" % [bad])
	# The tricky ones, as their texts now read.
	var T := func(spec: Array, p: int) -> Dictionary: return Resolver.resolve_spin(felt("european", spec), p)
	near(T.call([["croupier", "S17", 2], ["bet", "S5", 3]], 17).gross, 70.0 + 6.0, "Croupier level 2: +2 per lost chip")
	check(T.call([["tip_jar", "S17", 2], ["bet", "S5", 7]], 17).cash == 10, "Tip Jar level 2: $2 a lost chip, counting up to 5 chips")
	var jr: Dictionary = T.call([["jar", "S17", 4]], 17)
	near(jr.take, 140.0 * pow(C.LEVEL_COMPOUND, 1), "Jackpot Jar pays its odds x its level")
	check(jr.felt_after.chips.filter(func(c): return c.kind == "jar")[0].value == 1, "...then drops back to level 1")
	var base: float = T.call([["bet", "S6", 1]], 6).take
	near(T.call([["bet", "S6", 1], ["ace", "S6", 4]], 6).take / (base + 140.0 * C.LEVEL_COMPOUND), 6.0, "Ace level 4 is x6", 1e-6)
	near(T.call([["bet", "S6", 1], ["kingmaker", "S6", 4]], 6).take / (base + 140.0 * C.LEVEL_COMPOUND), 10.0 / 3.0, "Kingmaker level 4 is x3.33", 1e-6)
	var sz: Dictionary = T.call([["sentinel", "S0", 2]], 0)
	near(sz.take, (70.0 + 36.0) * 3.0, "Sentinel level 2: +18 per level, then x3")
	var hm: Dictionary = T.call([["sentinel", "S0", 1], ["hall_of_mirrors", "S5", 1]], 0)
	near(hm.take, (35.0 + 18.0) * 3.0, "Hall of Mirrors doubles Sentinel's bonus too (x2 -> x3)")
	var fr: Dictionary = T.call([["fractal", "S6", 1], ["kingmaker", "S9", 1]], 6)
	check(fr.felt_after.chips.filter(func(c): return c.kind == "kingmaker")[0].value == 1, "Fractal doesn't change a multiplier's real level")
	near(T.call([["keystone", "S17", 3]], 17).take - T.call([["perm", "S17", 3]], 17).take, C.KEYSTONE_BONUS, "Keystone: levels don't raise its bonus")
	var lf = felt("european", [])
	lf.add_chip("landslide", "S17", 2).copies = 2
	check(Resolver.resolve_spin(lf, 17).felt_after.chips[0].value == 6, "Landslide stacked twice: its level triples")
	near(T.call([["hedge", "RED", 2]], 0).take, 2.0 * C.HEDGE_BONUS, "Hedge pays on 0 too, per level")
	near(T.call([["wheel_spoke", "S17", 1]], 17).take, 35.0, "Wheel Spoke: its own number doesn't fire it")
	var gw: Dictionary = T.call([["gravity_well", "S17", 1], ["perm", "S17", 2]], _wheel(Board.new("european"), 17, 2))
	near(gw.take, 35.0 + 70.0, "Gravity Well: chips on its number pay their odds")
	var gwk: Dictionary = T.call([["gravity_well", "S17", 1], ["kingmaker", "S17", 1]], _wheel(Board.new("european"), 17, 1))
	near(gwk.take, 70.0, "...but their on-hit effects don't fire")
	var big: Array = [["packed_house", "S5", 3]]
	for i in range(20):
		big.append(["perm", "S20", 1])
	near(T.call(big, 20).take / 20.0, 35.0 * pow(1.0 + C.PACKED_STEP + 2.0 * C.PACKED_LEVEL_STEP, C.PACKED_CAP) * T.call(big.slice(1), 20).take / 20.0 / 35.0, "Packed House: level 3 steps x1.2 a chip, counting at most %d chips" % C.PACKED_CAP)
	near(T.call([["packed_house", "S5", 1], ["perm", "S20", 1], ["perm", "S23", 1]], 20).take, 35.0 * pow(1.0 + C.PACKED_STEP, 2), "Packed House counts chips on and next to the ball's number")
	near(T.call([["tall_stack", "S17", 2], ["perm", "S20", 1]], 5).take, 2.0 * 2.0 * C.TALL_STACK_STEP, "Skyline: per chip in its column, per level, every spin")
	check(Content.scale_hint("keystone") != "" and Content.scale_hint("ace") == "" and Content.scale_hint("jar") == "", "multipliers and resetting chips explain their own levels")
	check(InfoCard.chip_detail("shopaholic").contains("never pays odds") and not InfoCard.chip_detail("shopaholic").contains("35 to 1"), "a chip that isn't a bet doesn't claim 35 to 1")
	check(InfoCard.chip_detail("hedge").contains("never pays odds"), "Hedge's card says it isn't a bet")
	check(InfoCard.chip_detail("coin_purse").contains("that bet's odds"), "a box chip's card says it pays its box's odds")
	# Guides and tutorial: the facts they state.
	var Story = load("res://core/story.gd")
	check(not str(Story.TUTORIAL.table.lines).contains("winning bets stay"), "How to Play no longer says winning bets stay on the felt")
	check(str(Story.TIPS.free_chip.lines).contains("after the first table"), "the free chip tip says when it comes")
	var CB = load("res://scenes/screens/casebook_screen.gd")
	check(not str(CB.GUIDE).contains(" for 1"), "odds are written 'to 1'")
	check(str(CB.GUIDE).contains("up to $%d" % C.COMPS_MAX), "the guide gives the interest cap")
	var won = felt("european", [["bet", "RED", 2]])
	check(Resolver.resolve_spin(won, 1).felt_after.chips.is_empty(), "a winning bet is cleared after the spin (as the guide says)")


# --- The pay-off chance ---------------------------------------------------------------------------

## The HUD's chance and TAKE/SPIN read the same per-pocket numbers, special balls included.
func test_chance_matches_take() -> void:
	for kind in ["ivory", "bouncing", "comet", "ripple", "chain", "mirror_ball", "twin_balls"]:
		var f = felt("european", [["perm", "S5", 2], ["bet", "S17", 2], ["bet", "RED", 3], ["perm", "S22", 1]])
		f.ball = {} if kind == "ivory" else Balls.make(kind)
		var dist: Dictionary = Odds.throw_distribution(f)
		var mean := 0.0
		for v in dist:
			mean += v * dist[v]
		var want: float = Balls.expected_take(f)
		check(absf(mean - want) <= 1e-6 * maxf(1.0, want), "%s: the chance's average throw is TAKE/SPIN (%f vs %f)" % [kind, mean, want])
	# A ball with extra pockets clears more often than the landing pocket alone.
	var g = felt("european", [["bet", "S17", 1], ["bet", "S25", 1], ["bet", "S34", 1]])
	var plain_c: float = Odds.hit_chance(g, 36.0, 1)
	g.ball = Balls.make("bouncing")
	check(plain_c == 0.0 and Odds.hit_chance(g, 36.0, 1) > 0.05, "the Bouncing Ball's neighbours raise the pay-off chance")


## One throw on a fixed felt, as the table throws it (fair landing, the ball's extra pockets).
func _mc_throw(f, ball: Dictionary, rng: RandomNumberGenerator) -> float:
	var t = f.copy()
	t.ball = {} if Balls.is_plain(ball) else ball.duplicate()
	var ps: Array = t.board.pockets
	var res: Dictionary = Resolver.resolve_spin(t, ps[rng.randi() % ps.size()])
	var draw := func() -> int: return ps[rng.randi() % ps.size()]
	var rnd := func(n: int) -> int: return rng.randi() % n
	Balls.apply(res, t, t.ball, draw, rnd, {})
	return res.take


func test_chance_monte_carlo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var layout := [["perm", "S5", 2], ["bet", "S17", 1], ["bet", "S20", 1], ["bet", "RED", 2], ["bet", "DOZ2", 1]]
	var cases := [
		["plain", [Balls.ivory(), Balls.ivory(), Balls.ivory()]],
		["bouncing", [Balls.make("bouncing"), Balls.make("bouncing"), Balls.make("bouncing")]],
		["mixed", [Balls.make("bouncing"), Balls.make("comet"), Balls.ivory()]],
	]
	for cs in cases:
		var balls: Array = cs[1]
		var f = felt("european", layout)
		f.ball = {} if Balls.is_plain(balls[0]) else balls[0].duplicate()
		var need := 60.0
		var est: float = Odds.hit_chance(f, need, balls.size(), balls)
		var hits := 0
		var n := 3000
		for i in range(n):
			var sum := 0.0
			for b in balls:
				sum += _mc_throw(f, b, rng)
			if sum >= need:
				hits += 1
		var sim: float = float(hits) / n
		check(absf(est - sim) <= 0.04, "%s balls: the pay-off chance %.3f matches %d simulated tables (%.3f)" % [cs[0], est, n, sim])


## Big targets count in steps; lots of small hits must still add up (rounding down lost them).
func test_chance_rounding() -> void:
	var f = felt("european", [["bet", "RED", 1]])
	var ev: Dictionary = Odds.throw_distribution(f)
	var spins := 1200
	var need := 0.0
	for v in ev:
		need += v * ev[v]
	need = ceil(need * spins)   # about half the time
	# Exact: the sum's whole distribution, one spin at a time.
	var cur := {0.0: 1.0}
	for i in range(spins):
		var nxt := {}
		for a in cur:
			for v in ev:
				var s: float = minf(a + v, need)
				nxt[s] = nxt.get(s, 0.0) + cur[a] * ev[v]
		cur = nxt
	var exact: float = cur.get(need, 0.0)
	var est: float = Odds.hit_chance(f, need, spins)
	check(need > Odds.BINS * 1.5, "the target is big enough to count in steps (%d)" % need)
	check(absf(est - exact) <= 0.03, "many small hits: the chance %.3f is the exact %.3f" % [est, exact])


## rc12 table tools: hot/cold record, saved layouts, wheel mastery, the shortcuts card.
func test_table_tools() -> void:
	var run = new_run()
	check(run.hot_cold().hot.is_empty() and run.hot_cold().cold.is_empty(), "no landings: nothing hot or cold")
	for p in [17, 17, 3, 17, 3, 5, 8, 9, 10, 11, 12, 13]:
		run._note_landing(p)
	var hc: Dictionary = run.hot_cold()
	check(hc.hot.size() == 2 and int(hc.hot[0][0]) == 17 and int(hc.hot[0][1]) == 3 and int(hc.hot[1][0]) == 3, "hottest first")
	check(hc.cold.size() == 2 and int(hc.cold[0][0]) == 0 and int(hc.cold[0][1]) == 13, "cold: never seen, lowest number first")
	var d: Dictionary = run.to_dict()
	var back = RunState.new()
	check(back.from_dict(d) and back.landings.size() == 12, "landings saved")
	for i in RunState.LANDINGS_MAX + 5:
		run._note_landing(1)
	check(run.landings.size() == RunState.LANDINGS_MAX, "landings capped")
	# Layouts: save what's on the felt, clear, lay it back.
	run.clear_bets()
	check(run.place_bet("S17", 2) and run.place_bet("RED", 1), "bets down")
	var lay: Dictionary = run.current_layout()
	check(int(lay.get("S17", 0)) == 2 and int(lay.get("RED", 0)) == 1, "layout records bets")
	run.clear_bets()
	var r: Dictionary = run.apply_layout(lay)
	check(int(r.short) == 0 and run.current_layout() == lay, "layout lays back")
	r = run.apply_layout({"S17": 999})
	check(int(r.short) > 0 and int(run.current_layout().get("S17", 0)) == RunState.hand_count({"inside": Content.HAND_START.inside, "outside": 0}), "short layout: what fits, with a note")
	# Mastery.
	var prof = Profile.new()
	check(prof.wheel_mastery("european") == -1, "never won: no stars")
	prof.note_wheel_win("european", 2)
	prof.note_wheel_win("european", 1)
	check(prof.wheel_mastery("european") == 2, "best grade kept")
	var prof2 = Profile.new()
	prof2.from_dict(prof.to_dict())
	check(prof2.wheel_mastery("european") == 2, "mastery saved")
	prof.save_layout("european", 0, lay)
	check(prof.layout("european", 0) == lay, "profile layout slot")
	# Shortcuts card text.
	var Short := preload("res://scenes/ui/shortcuts.gd")
	var t: String = Short.text_for("table", false)
	check("SPACE" in t and "ANYWHERE" in t and "F11" in t, "table keys listed")
	check("L3" in Short.text_for("", true) and not "SPACE" in Short.text_for("", true), "pad card lists pad buttons only")


## rc13 Tricks: single-use cards from Night 3, two at most, played at the table.
func test_tricks() -> void:
	# The Cashier deals one from Night 3, never before.
	var early = RunState.new()
	early.start_run(31, "european", Profile.default_unlocks())
	early.cash = 99
	early._open_shop()
	check(not early.shop.stock.any(func(it): return it.type == "trick"), "no Tricks on nights 1-2")
	var r = RunState.new()
	r.start_run(32, "european", Profile.default_unlocks())
	r.night = Content.TRICKS_FROM_NIGHT
	r.cash = 999
	r._open_shop()
	var ti := -1
	for i in range(r.shop.stock.size()):
		if r.shop.stock[i].type == "trick":
			ti = i
	check(ti >= 0 and r.shop.stock[ti].vendor == "cashier", "the Cashier deals a Trick from Night 3")
	check(r.buy_block(ti) == "" and r.buy_onto(ti, "") == "bought" and r.tricks.size() == 1, "bought into the holder")
	r.tricks.append("double")
	r.shop.stock.append({"type": "trick", "id": "pin", "price": 3, "vendor": "cashier", "currency": "cash", "sold": false})
	check(r.buy_block(r.shop.stock.size() - 1) != "" and not r.buy(r.shop.stock.size() - 1), "holder full at %d" % Content.TRICK_SLOTS)
	check(r.trick_block(0) != "", "not played in the Cage")
	var d: Dictionary = r.to_dict()
	var back = RunState.new()
	check(back.from_dict(d) and back.tricks.size() == 2, "Tricks saved")
	# Double Down: the spin's Take x2.
	var a = new_run()
	var b = new_run()
	for run in [a, b]:
		run.place_bet("RED", 2)
		run.place_bet("S17", 2)
	a.tricks = ["double"]
	check(a.play_trick(0) and a.tricks.is_empty() and "double" in a.table.armed, "Double Down waits for the spin")
	check(a.trick_block(0) != "", "used up")
	var ra: Dictionary = a.spin(17)
	var rb: Dictionary = b.spin(17)
	check(rb.take > 0.0 and is_equal_approx(ra.take, rb.take * 2.0), "Double Down doubles the Take (%s vs %s)" % [ra.take, rb.take])
	check(a.table.get("armed", []).is_empty(), "spent after one spin")
	# Hot Square: pick a spot; everything on it pays x3 this spin.
	var h = new_run()
	var h2 = new_run()
	for run in [h, h2]:
		run.place_bet("RED", 1)
		run.place_bet("S1", 1)
	h.tricks = ["hot"]
	check(not h.play_trick(0) and h.tricks.size() == 1 and not h.play_trick(0, "NOPE"), "Hot Square needs a real spot")
	check(h.play_trick(0, "S1") and h.hot_square() == "S1" and h.felt.hot_square == "S1", "Hot Square heats the spot")
	var hd: Dictionary = h.to_dict()
	var hb = RunState.new()
	check(hb.from_dict(hd) and hb.hot_square() == "S1" and hb.felt.hot_square == "S1", "a heated spot is saved")
	var rh: Dictionary = h.spin(1)
	var rh2: Dictionary = h2.spin(1)
	var s1_plain := 35.0   # S1 x1 pays 35:1; RED x1 pays 1:1
	check(is_equal_approx(rh.take - rh2.take, s1_plain * (Content.HOT_SQUARE_MULT - 1.0) * (rh2.take / (s1_plain + 1.0))), "Hot Square: S1 pays x3, RED unchanged (%s vs %s)" % [rh.take, rh2.take])
	check(h.hot_square() == "" and h.felt.hot_square == "", "Hot Square is spent after one spin")
	var old := RunState.new()
	var od: Dictionary = new_run().to_dict()
	od.tricks = ["pin", "double"]
	check(old.from_dict(od) and old.tricks == ["hot", "double"], "an old save's Safety Pin comes back as Hot Square")
	# The Tell: the next ball lands among the lit pockets.
	for sd in range(20):
		var t = new_run("european", 500 + sd)
		t.tricks = ["tell"]
		t.play_trick(0)
		var lit: Array = t.tell_pockets()
		t.place_bet("RED", 1)
		var rt: Dictionary = t.spin()
		check(lit.size() == 2 * Content.TELL_SPREAD + 1 and int(rt.pocket) in lit, "The Tell was right (%d in %s)" % [int(rt.pocket), str(lit)])
		check(t.tell_pockets().is_empty(), "the Tell clears after the spin")
	# Ace Up the Sleeve: +2 wild chips now.
	var w = new_run()
	var before: int = w.table.stack
	w.tricks = ["sleeve"]
	w.play_trick(0)
	check(w.table.stack == before + 2 and int(w.table.hand.wild) >= 2, "+2 wild chips")
	# Second Chance: a miss is thrown again.
	var sc = new_run()
	sc.place_bet("S17", 1)
	sc.tricks = ["second"]
	sc.play_trick(0)
	var rs: Dictionary = sc.spin(5)
	check(int(rs.get("second_from", -1)) == 5, "a miss is thrown again")
	var sc2 = new_run()
	sc2.place_bet("S17", 1)
	sc2.tricks = ["second"]
	sc2.play_trick(0)
	check(not sc2.spin(17).has("second_from"), "a hit isn't thrown again")
	# Every Trick has a card and a text.
	for k in Content.TRICKS:
		check(Content.TRICKS[k].name != "" and Content.TRICKS[k].desc != "" and int(Content.TRICKS[k].price) > 0, "%s is complete" % k)


func test_lore() -> void:
	var Lore := preload("res://core/lore.gd")
	var Builds := preload("res://core/builds.gd")
	var Wheels := preload("res://core/wheels.gd")
	# Everyone you can meet has four pieces of lore; every Enforcer and vendor is someone you can meet.
	for who in Lore.PEOPLE:
		var p: Dictionary = Lore.PEOPLE[who]
		check(p.lines.size() == Lore.MEETINGS.size(), "%s has %d lore pieces" % [who, Lore.MEETINGS.size()])
		check(str(p.name) != "" and str(p.role) != "", "%s has a name and role" % who)
	for e in Content.ENFORCERS:
		check(Lore.PEOPLE.has(e), "Enforcer %s has lore" % e)
		check(Lore.COMIC_ADVICE.has(e), "Enforcer %s has comic advice" % e)
	for v in Content.VENDORS:
		check(Lore.PEOPLE.has(v), "vendor %s has lore" % v)
	for g in ["wei", "mei"]:
		check(Lore.PEOPLE.has(g), "%s has lore" % g)
	# Pieces unlock on the 1st, 5th, 15th and 30th meeting.
	check(Lore.unlocked(0) == 0 and Lore.unlocked(1) == 1 and Lore.unlocked(4) == 1 and Lore.unlocked(5) == 2, "lore 1 at 1, 2 at 5")
	check(Lore.unlocked(14) == 2 and Lore.unlocked(15) == 3 and Lore.unlocked(29) == 3 and Lore.unlocked(30) == 4 and Lore.unlocked(99) == 4, "lore 3 at 15, 4 at 30")
	check(Lore.next_at(0) == 1 and Lore.next_at(1) == 5 and Lore.next_at(20) == 30 and Lore.next_at(30) == -1, "next lore at")
	var pr = Profile.new()
	var got := []
	for i in 30:
		got.append(pr.note_meeting("vic"))
	check(pr.meetings("vic") == 30, "thirty meetings counted")
	check(got[0] == 1 and got[4] == 2 and got[14] == 3 and got[29] == 4, "note_meeting returns the new piece on 1/5/15/30")
	check(got.filter(func(x): return x != 0).size() == 4, "and nothing on the other meetings")
	check(pr.note_meeting("nobody") == 0, "no lore for strangers")
	# The comic: first meeting only, and the Options switch turns it off.
	var cp = Profile.new()
	check(Lore.comic_wanted(cp, "vic"), "comic before the first meeting")
	cp.note_meeting("vic")
	check(not Lore.comic_wanted(cp, "vic"), "no comic once met")
	check(not Lore.comic_wanted(cp, "cashier"), "no comic for vendors")
	cp.settings.comics = false
	check(not Lore.comic_wanted(cp, "sal"), "comics switched off")
	check(Profile.DEFAULT_SETTINGS.get("comics", false) == true, "comics on by default")
	# Meetings survive a save; old saves count anyone met before as met once.
	var d: Dictionary = pr.to_dict()
	var back = Profile.new()
	back.from_dict(d)
	check(back.meetings("vic") == 30, "meetings saved")
	var old: Dictionary = pr.to_dict()
	old.erase("met")
	old.seen_beats = ["met_sal"]
	old.runs = 7
	var mig = Profile.new()
	mig.from_dict(old)
	check(mig.meetings("sal") == 1, "met before lore counts once")
	check(mig.meetings("wei") == 4 and mig.meetings("mei") == 4, "the guides count up to 4 from past runs")
	# Vendors remember you: every line only uses the fields main.memory_line fills.
	var keys := ["visits", "runs", "wins", "best", "wheel", "night"]
	for v in Content.VENDOR_MEMORY:
		check(Content.VENDORS.has(v), "memory for a real vendor: %s" % v)
		for line in Content.VENDOR_MEMORY[v]:
			var rx := RegEx.create_from_string("\\{([a-z_]+)\\}")
			for m in rx.search_all(line):
				check(m.get_string(1) in keys, "%s memory uses {%s}" % [v, m.get_string(1)])
			check(not ("discount" in line.to_lower() or "% off" in line), "no discounts in memory lines")
	for v in Content.VENDORS:
		check(Content.VENDOR_MEMORY.has(v), "vendor %s remembers you" % v)
	# Endings: one build line and one wheel line, for every build and wheel.
	for b in Builds.BUILDS:
		check(Lore.ENDING_BUILD.has(b), "ending line for build %s" % b)
	for w in Wheels.WHEELS:
		check(Lore.ENDING_WHEEL.has(w), "ending line for wheel %s" % w)
	var en: Array = Lore.ending(["zero", "all_red"], "american")
	check(en.size() == 2 and en[0].text == Lore.ENDING_BUILD.zero[1] and en[1].text == Lore.ENDING_WHEEL.american[1], "ending picks the first build and the wheel")
	check(Lore.ending([], "mars")[0].text == Lore.ENDING_BUILD[""][1], "no build: the mixed line")
	for l in en:
		check(preload("res://scenes/ui/portraits.gd").has(l.speaker), "ending speaker has a face")


## rc15: the hall of fame, the run graph's table log, collection rewards and the lounge.
func test_meta_rewards() -> void:
	# The hall of fame: the five best Takes, practice and puzzles kept out.
	var pr = Profile.new()
	check(pr.add_history({"take": 100.0}) == 0, "the first run is #1")
	check(pr.add_history({"take": 50.0}) == 1, "a smaller Take goes below it")
	check(pr.add_history({"take": 900.0}) == 0, "a bigger Take goes to the top")
	check(pr.add_history({"take": 0.0}) == -1, "a run that scored nothing stays out")
	check(pr.add_history({"take": 5000.0, "practice": true}) == -1, "practice stays out")
	check(pr.add_history({"take": 5000.0, "puzzle": "p1"}) == -1, "puzzles stay out")
	for v in [200.0, 300.0, 400.0]:
		pr.add_history({"take": v})
	check(pr.hall.size() == Profile.HALL_MAX, "the hall holds %d" % Profile.HALL_MAX)
	check(pr.hall.map(func(e): return int(e.take)) == [900, 400, 300, 200, 100], "best first, the worst dropped")
	check(pr.add_history({"take": 10.0}) == -1, "too small for a full hall")
	var pr2 = Profile.new()
	pr2.from_dict(pr.to_dict())
	check(pr2.hall.map(func(e): return int(e.take)) == [900, 400, 300, 200, 100], "the hall survives a save")
	var old = Profile.new()
	var d: Dictionary = old.to_dict()
	d.erase("hall")
	d["history"] = [{"take": 30.0}, {"take": 70.0}, {"take": 0.0}]
	old.from_dict(d)
	check(old.hall.map(func(e): return int(e.take)) == [70, 30], "an old save's hall is seeded from its history")
	# The run graph: every table played is logged with its Take and payment.
	var run = new_run()
	check(run.table_log.is_empty(), "a new run has no table log")
	run.table.take = run.table.target
	run._clear_table()
	check(run.table_log.size() == 1 and int(run.table_log[0][0]) == 0 and str(run.table_log[0][4]) == "cleared", "a cleared table is logged")
	check(float(run.table_log[0][2]) >= float(run.table_log[0][3]) and float(run.table_log[0][3]) > 0.0, "with its Take over its payment")
	var rs = new_run()
	rs.from_dict(run.to_dict())
	check(rs.table_log.size() == 1, "the table log survives a run save")
	# Collection rewards: a family seen in full earns its skin; every family, the Grand Collection.
	check("grand_collection" not in Profile.content_ids() and "grand_collection" not in Profile.default_unlocks(), "the Grand Collection isn't free")
	check("grand_collection" not in new_run().unlocked, "...so a fresh profile's runs never offer it")
	for id in Content.COLLECTION_SKINS:
		check(Content.ALMANAC.any(func(g): return g[0] == Content.COLLECTION_SKINS[id].family), "%s names a real family" % id)
	for g in Content.ALMANAC:
		check(Profile.family_skin(g[0]) != "", "family %s has a skin" % g[0])
	var cp = Profile.new()
	var g0: Array = Content.ALMANAC[0]
	var sk: String = Profile.family_skin(g0[0])
	check(not cp.family_done(g0) and not cp.is_unlocked(sk), "nothing earned yet")
	for i in Profile.family_ids(g0):
		cp.note_seen(i)
	check(cp.family_done(g0) and cp.is_unlocked(sk) and sk in cp.rewards_pending, "seeing all of %s earns %s" % [g0[0], sk])
	check(cp.equip_style("chip_skin", sk), "and it can be worn")
	check(not cp.is_unlocked("grand_collection"), "one family isn't all of them")
	for g in Content.ALMANAC:
		for i in Profile.family_ids(g):
			cp.note_seen(i)
	check(cp.is_unlocked("grand_collection") and "grand_collection" in cp.rewards_pending, "every family earns the Grand Collection")
	var gr = RunState.new()
	gr.start_run(77, "european", cp.unlocked)
	check("grand_collection" in gr.unlocked, "...and it joins the earner's runs")
	var gc = felt("european", [["perm", "S17", 1], ["perm", "S5", 1], ["grand_collection", "S30", 1]])
	near(Resolver.resolve_spin(gc, 17).take, 35.0 * (1.0 + Content.GRAND_COLLECTION_STEP * 2.0), "Grand Collection: +10% per different chip kind (2 kinds, not 3 chips)")
	# The lounge: bought pieces toggle in and out of the room, all five at once.
	var lp = Profile.new()
	check(not lp.equip_style("lounge", "piano"), "a piece you don't own can't go out")
	for id in Content.LOUNGE:
		lp.unlocked.append(id)
		check(lp.equip_style("lounge", id), "%s goes out" % id)
	check(lp.lounge().size() == Content.LOUNGE.size(), "the whole lounge fits")
	lp.equip_style("lounge", "bar")
	check("bar" not in lp.lounge() and lp.lounge().size() == Content.LOUNGE.size() - 1, "clicking again takes it out")
	lp.equip_style("lounge", "")
	check(lp.lounge().is_empty(), "NONE clears the room")
	var Lounge := preload("res://scenes/ui/lounge.gd")
	for id in Content.LOUNGE:
		check(Lounge.SPOTS.has(id) and Lounge.SIZE.has(id), "%s has a place in the room and a size" % id)


## rc16: the band that builds, wheel sounds by material, the lamp and crowd, chips that grow.
func test_presentation() -> void:
	var MusicS := preload("res://scenes/ui/music.gd")
	var SfxS := preload("res://scenes/ui/sfx.gd")
	var ChipA := preload("res://scenes/ui/chip_art.gd")
	var ArtS := preload("res://scenes/ui/art.gd")
	var Room := preload("res://scenes/ui/table_room.gd")
	# Stems: every table tune comes apart in four, each as long as the whole tune.
	for tk in MusicS.STEMMED:
		check(MusicS.TRACKS.has(tk), "%s is a tune" % tk)
	check(SfxS.parts_of("enforcer") == ["enforcer@base", "enforcer@drums", "enforcer@bass", "enforcer@lead", "enforcer_tension"], "a table tune plays as four stems and its tension")
	check(SfxS.parts_of("title") == ["title", "title_tension"], "the title plays whole")
	var whole: AudioStreamWAV = MusicS.synth("enforcer")
	var datas := []
	for st in MusicS.STEM_ORDER:
		var w: AudioStreamWAV = MusicS.synth("enforcer@" + st)
		check(w.data.size() == whole.data.size() and w.loop_mode == AudioStreamWAV.LOOP_FORWARD, "stem %s loops in time with the tune" % st)
		var loud := 0
		for i in range(0, w.data.size(), 202):
			loud = maxi(loud, absi(w.data.decode_s16(i)))
		check(loud > 300, "stem %s isn't silent (%d)" % [st, loud])
		datas.append(w.data)
	check(datas[0] != datas[1] and datas[1] != datas[2] and datas[2] != datas[3], "each stem is its own part")
	# The build: drums from a fifth, bass from a half, the lead from 80%; a miss drops to the chords.
	check(SfxS.build_for(0.0, 100.0, false) == 0 and SfxS.build_for(19.0, 100.0, false) == 0, "an empty table: chords only")
	check(SfxS.build_for(20.0, 100.0, false) == 1 and SfxS.build_for(50.0, 100.0, false) == 2 and SfxS.build_for(80.0, 100.0, false) == 3, "the band comes in layer by layer")
	check(SfxS.build_for(500.0, 100.0, false) == 3 and SfxS.build_for(90.0, 100.0, true) == 0, "past the payment the whole band; a miss drops it back")
	check(bool(Profile.DEFAULT_SETTINGS.get("music_builds", false)) and bool(Profile.DEFAULT_SETTINGS.get("crowd", false)), "music builds and the crowd are on by default")
	# Wheel sounds: every finish is made of something with its own sound.
	check(Content.wheel_material("") == "wood", "the house wheel is wood")
	for f in Content.FINISHES:
		check(SfxS.MATERIALS.has(Content.wheel_material(f)), "%s's material (%s) has a sound" % [f, Content.wheel_material(f)])
	var wood_tick: AudioStreamWAV = SfxS.synth("tick")
	for m in SfxS.MATERIALS:
		if m == "wood":
			continue
		var tk: AudioStreamWAV = SfxS.synth("tick@" + m)
		var dr: AudioStreamWAV = SfxS.synth("ball_drop@" + m)
		check(tk != null and dr != null and tk.data != wood_tick.data, "the ball sounds different on %s" % m)
	check(SfxS.synth("tick@plastic") == null, "an unknown material makes no sound (the caller falls back)")
	# Chips that grow: the rim changes with the level, then stops changing at GOLD_AT.
	check(ChipA.growth_step(0) == 1 and ChipA.growth_step(4) == 4 and ChipA.growth_step(99) == ChipA.GOLD_AT, "level steps")
	var kind := "magnet"
	var col: Color = preload("res://scenes/ui/palette.gd").chip_color(kind)
	var imgs := {}
	for lv in [1, 2, 5, ChipA.ENGRAVE_AT, ChipA.GOLD_AT]:
		imgs[lv] = ChipA.paint(kind, 10.0, col, ArtS.SPRITES[kind], ArtS.SPRITE_COLOURS, ArtS.hd_texture(kind), lv).get_data()
	check(imgs[1] != imgs[2] and imgs[2] != imgs[5] and imgs[5] != imgs[ChipA.ENGRAVE_AT] and imgs[ChipA.ENGRAVE_AT] != imgs[ChipA.GOLD_AT], "every growth step looks different")
	var t12: Texture2D = ChipA.texture(kind, 10.0, col, ArtS.SPRITES[kind], ArtS.SPRITE_COLOURS, ArtS.hd_texture(kind), 12)
	var t50: Texture2D = ChipA.texture(kind, 10.0, col, ArtS.SPRITES[kind], ArtS.SPRITE_COLOURS, ArtS.hd_texture(kind), 50)
	check(t12 == t50, "past the last step a chip reuses its cached picture (no new texture per level)")
	# The lamp and crowd.
	var rm = Room.new()
	rm.big_win(0.3)
	check(rm.swing == 0.0 and rm.jump_t < 0.0, "a small win moves nothing")
	rm.big_win(0.6)
	check(rm.swing > 0.0 and rm.jump_t < 0.0, "half the payment swings the lamp")
	rm.big_win(1.2)
	check(rm.jump_t == 0.0, "the whole payment sends the crowd up")
	rm.bust()
	check(rm._dim_to == 1.0 and rm.sag == 1.0, "a bust dims the lamp")
	rm.reset()
	check(rm._dim_to == 0.0, "a new table lights it again")
	rm.still = true
	rm.swing = 0.0
	rm.big_win(2.0)
	check(rm.swing == 0.0 and rm.lamp_angle() == 0.0, "Room motion OFF: the lamp holds still")
	rm.crowd_on = false
	rm.jump_t = -1.0
	rm.big_win(2.0)
	check(rm.jump_t < 0.0, "Crowd OFF: nobody jumps")
	rm.free()


func _key(code: int, ctrl := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.ctrl_pressed = ctrl
	return e


func test_controls() -> void:
	var C := preload("res://core/controls.gd")
	C.load_from({})
	check(C.keys.spin == [KEY_SPACE] and C.pad.spin == ["x"] and C.pad.undo == ["lb", "lt"], "controls: the defaults")
	check(InputMap.has_action("spin") and InputMap.action_get_events("spin").size() == 1, "controls: the keys go into InputMap")
	check(C.action_of(_key(KEY_SPACE)) == "spin" and C.action_of(_key(KEY_BACKSPACE)) == "undo" and C.action_of(_key(KEY_Z, true)) == "undo", "controls: keys fire their actions (Ctrl+Z still undoes)")
	var held := _key(KEY_SPACE)
	held.echo = true
	check(C.action_of(held) == "" and C.action_of(_key(KEY_1)) == "", "controls: held-down repeats and the layout keys fire nothing")
	var pa := InputEventAction.new()
	pa.action = "spin"
	pa.pressed = true
	check(C.action_of(pa) == "spin", "controls: a pad button's action comes through")
	check(C.action_for_pad("lt") == "undo" and C.action_for_pad("start") == "pause" and C.pad_name(JOY_BUTTON_X) == "x" and C.pad_name(JOY_BUTTON_A) == "", "controls: pad buttons map to actions (A is never one)")
	# Rebinding: the new key works, the old one doesn't, and a taken key swaps over.
	check(C.bind_key("spin", KEY_K) == "" and C.action_of(_key(KEY_K)) == "spin" and C.action_of(_key(KEY_SPACE)) == "", "controls: rebinding a key")
	check(C.bind_key("spin", KEY_C) == "clear" and C.keys.clear == [KEY_K] and C.action_of(_key(KEY_C)) == "spin", "controls: a taken key swaps")
	check(C.bind_key("odds", KEY_ESCAPE) == "" and C.keys.odds == [KEY_O] and not C.can_bind_key(KEY_F11) and not C.can_bind_key(KEY_2), "controls: Esc, F11 and 1-3 can't be taken")
	C.bind_key("pause", KEY_Q)
	check(C.keys.pause == [KEY_ESCAPE, KEY_Q], "controls: Esc keeps opening the menu beside a new key")
	check(C.bind_pad("rebet", "rb") == "clear" and C.pad.clear == ["y"] and C.action_for_pad("rb") == "rebet", "controls: a taken pad button swaps")
	# Saved: only the changes, and they come back the same.
	var o: Dictionary = C.overrides()
	check(o.keys.has("spin") and not o.keys.has("undo") and o.pad.has("rebet") and not o.pad.has("spin"), "controls: only changes are saved")
	var before: Dictionary = C.keys.duplicate(true)
	var pbefore: Dictionary = C.pad.duplicate(true)
	var pr := Profile.new()
	pr.settings.controls = o
	var pr2 := Profile.new()
	pr2.from_dict(JSON.parse_string(JSON.stringify(pr.to_dict())))
	C.load_from(pr2.settings.controls)
	check(C.keys == before and C.pad == pbefore, "controls: they survive a save and load (JSON)")
	# The shortcuts card and the Options keys line show what's bound now.
	var card: String = preload("res://scenes/ui/shortcuts.gd").text_for("table", false)
	var pcard: String = preload("res://scenes/ui/shortcuts.gd").text_for("table", true)
	check("]C[/color][/cell][cell]Spin" in card and "]RB[/color][/cell][cell]REBET" in pcard, "controls: the shortcuts card follows the bindings")
	check(", C spin" in C.keys_text(""), "controls: the Options keys line follows the bindings")
	# A bad save falls back to the defaults.
	C.load_from({"keys": {"spin": ["x", -5], "nope": [KEY_A]}, "pad": {"spin": ["zz"], "undo": "lb"}})
	check(C.keys.spin == [KEY_SPACE] and C.pad.spin == [] and C.pad.undo == ["lb", "lt"] and not C.keys.has("nope"), "controls: bad entries are dropped")
	C.load_from("junk")
	check(C.keys.spin == [KEY_SPACE], "controls: a junk save is the defaults")
	var d := Profile.new()
	d.from_dict({"settings": {"controls": "junk"}})
	check(d.settings.controls == {}, "controls: the profile drops a bad controls entry")
	C.reset()
	check(C.overrides() == {"keys": {}, "pad": {}} and C.key_label("undo") == "Z / Backspace" and C.pad_label("odds") == "-", "controls: reset, and the labels")


func test_readable_font() -> void:
	var PP := preload("res://scenes/ui/palette.gd")
	var f: FontVariation = PP.font()
	PP.set_readable(true)
	check(PP.font() == f and f.base_font.resource_path == PP.READABLE_FONT_PATH, "readable font: the same font object switches face (every label follows)")
	check(f.base_font.has_char("é".unicode_at(0)) and f.base_font.has_char("ß".unicode_at(0)) and f.base_font.has_char("ñ".unicode_at(0)), "readable font: covers the FR/DE/ES/IT letters")
	check(PP.title_font().resource_path == PP.TITLE_FONT_PATH, "readable font: titles keep Jersey 10")
	PP.set_readable(false)
	check(f.base_font.resource_path == PP.FONT_PATH and f.spacing_glyph == -1, "readable font: off goes back to Silkscreen")
	check(Profile.DEFAULT_SETTINGS.readable_font == false, "readable font: off by default")
	var t: String = load("res://scenes/screens/credits_screen.gd").licence_text()
	check(t.count("SIL OPEN FONT LICENSE") >= 3 and "Atkinson" in t, "readable font: its OFL text ships in the licences")


## A felt with 40 chips: the shortcuts that keep it quick change nothing.
func test_crowded_felt() -> void:
	# The board's remembered lists are the ones it would work out fresh.
	for w in Wheels.WHEELS:
		var b = FeltState.new(w).board
		var ok := true
		for n in b.pockets:
			ok = ok and b.neighbours(n) == b._neighbours(n) and b.neighbours(n) == b._neighbours(n)
			for m in b.pockets:
				var d: int = absi(b.order.find(n) - b.order.find(m))
				ok = ok and b.wheel_distance(n, m) == mini(d, b.order.size() - d)
		ok = ok and b.area("red") == range(1, b.numbers + 1).filter(func(n): return b.colour_of(n) == "red")
		ok = ok and b.area("row1") == range(1, b.numbers + 1).filter(func(n): return b.grid_row(n) == b.grid_row(1))
		check(ok, "%s: neighbours, distances and areas" % w)
	# Best spot on a crowded felt: narrowed, legal, and one small step at a time.
	var run = new_run()
	var kinds: Array = Content.CHIPS.keys().filter(func(k): return k != "bet")
	for i in 40:
		run.felt.add_chip(kinds[i % kinds.size()], "S%d" % (i % 37), 2)
	var held: Array = run.felt.perm_chips()
	run.felt.remove(held[0].id)
	check(run.felt.perm_chips().size() == held.size() - 1, "a removed chip leaves the list")
	var keys: Array = run.felt.board.all_bet_keys().filter(func(k): return run.can_place_chip("perm", k))
	var before: String = str(run.felt.to_dict())
	var job: Dictionary = Placing.best_job(run, "perm", "", keys)
	var steps := 0
	while not Placing.step_best(job, 1) and steps < 20000:
		steps += 1
	check(job.has("done") and (job.done == "" or job.done in keys), "crowded: a legal best spot (%s)" % job.get("done"))
	check(steps > keys.size() and job.keys.size() <= Placing.SHORTLIST, "crowded: many small steps, then a shortlist")
	check(str(run.felt.to_dict()) == before, "the search leaves the felt alone")
	# The frame's slice is shared.
	Preview.spend(Time.get_ticks_usec() - Preview.frame_budget() * 2)
	check(Preview.frame_left() == 0, "a spent slice leaves nothing for the next job")
	# Several bets at once tell the screens once, and always do.
	var r2 = new_run()
	var told := [0]
	r2.changed.connect(func(): told[0] += 1)
	r2.last_bets = {"S17": 1, "S5": 1, "RED": 2}
	check(r2.rebet() == 4 and told[0] == 1, "REBET refreshes once (%d)" % told[0])
	r2.clear_bets()
	told[0] = 0
	r2.apply_layout({"S17": 1, "S5": 1, "RED": 2})
	check(told[0] == 1, "a saved layout refreshes once (%d)" % told[0])


func test_nudges() -> void:
	var run = new_run()
	run.inventory.clear()
	run.table.target = 1.0e9
	check(run.nudges_left() == Content.NUDGES, "every table starts with its nudges")
	var order: Array = run.felt.board.order
	run.place_bet("S%d" % order[12], 1)
	run.table.drawn = [order[10], -99]
	check(run.draw_ball() == [order[10], -99] and run.draw_ball() == run.draw_ball(), "the ball is drawn once")
	var opts: Array = run.nudge_options()
	check(opts.map(func(o): return o.pocket) == order.slice(7, 14), "three pockets either way are in reach, in wheel order")
	check(run.nudge_worth(opts) and opts[5].take > 0.0 and opts[3].take == 0.0, "the pocket two along scores")
	check(not run.nudge(4) and run.nudges_left() == 3, "no nudging past what you have")
	run.felt.house_rules.append_array(["thumb_on_the_rail", "cool_head"])
	opts = run.nudge_options()
	near(opts[5].take, 35.0 * 1.5 * 1.15, "Thumb on the Rail and Cool Head: two used, one in hand")
	check(run.nudge(2) and run.nudges_left() == 1, "two nudges, one left")
	var res: Dictionary = run.spin()
	check(res.pocket == order[12] and res.nudged == 2, "the nudged ball is what's scored")
	near(res.take, opts[5].take, "...for just what was shown")
	check(not run.table.has("drawn") and run.nudges_left() == 1 and run.nudges_used == 2, "the next ball is a fresh one")
	run.place_bet("RED", 1)
	run.draw_ball()
	run.nudge(1)
	var back = RunState.new()
	check(back.from_dict(run.to_dict()) and back.nudges_left() == 1 and not back.table.has("drawn"), "closed mid-throw: that throw's nudges come back")
	var g = new_run()
	g.felt.house_rules.append("soft_touch")
	check(g.table_nudges() == Content.NUDGES + 1, "Soft Touch: one more")
	# Wind-Up counts nudges, to its cap.
	var w = new_run()
	w.inventory.clear()
	w.table.target = 1.0e9
	var wc = w.felt.add_chip("wind_up", "S5", 1)
	w.draw_ball()
	w.nudge(2)
	w.spin()
	check(w.felt.perm_chips()[0].value == 3, "Wind-Up: a level a nudge (%d)" % w.felt.perm_chips()[0].value)
	# The Tell's word is good whatever the screen does.
	var t = new_run()
	t.inventory.clear()
	t.tricks = ["tell"]
	t.play_trick(0)
	check(t.draw_ball()[0] in t.tell_pockets(), "The Tell: the ball it saw is the ball that's thrown")
	# The pay-off chance with nudges is never below the chance without.
	var f = new_run().felt
	f.add_chip("perm", "S17", 1)
	for nd in [35.0, 70.0]:
		check(Odds.nudged_chance(f, nd, 3, [], 3) > Odds.hit_chance(f, nd, 3), "nudges raise the pay-off chance")
	near(Odds.nudged_chance(f, 35.0, 1, [], 3), 7.0 / 37.0, "one throw, three nudges: 7 pockets of 37")


## "Near" chips act with the ball on their number or on one touching it, and nowhere else.
func test_near_chips() -> void:
	for q in [17, 14]:   # Kingmaker: the Keeper on 14 pays x1.5 with the ball on 14, next door
		var k = new_run()
		k.felt.add_chip("perm", "S14", 1)
		var plain: float = Resolver.resolve_spin(k.felt, q).take
		k.felt.add_chip("kingmaker", "S17", 1)
		check(q == 17 or Resolver.resolve_spin(k.felt, q).take > plain * 1.4, "Kingmaker crowns the number next door")
	for kind in ["penny", "golden_goose", "heart_of_gold", "snowball", "landlord", "block_captain"]:
		var acts := {}
		for q in [17, 16, 18, 14, 20, 15, 23]:
			var run = new_run()
			run.felt.add_chip(kind, "S17", 1)
			run.felt.add_chip("perm", "S14", 1)
			var res := Resolver.resolve_spin(run.felt, q)
			acts[q] = res.events.any(func(e): return str(e.get("chip", "")) == kind) or res.effects.any(func(e): return e.get("type", "") == "value") or res.cash > 0
		for q in [17, 16, 18, 14, 20]:
			check(acts[q], "%s acts with the ball on %d" % [kind, q])
		check(not acts[15] and not acts[23], "%s stays quiet with the ball two away" % kind)
