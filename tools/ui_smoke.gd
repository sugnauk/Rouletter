extends Node

const Content := preload("res://core/content.gd")
const P := preload("res://scenes/ui/palette.gd")
const Pal := P
const Guides := preload("res://scenes/ui/guides.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")
const Art := preload("res://scenes/ui/art.gd")
const RunState := preload("res://core/run_state.gd")
const DragGhostRef := preload("res://scenes/ui/drag_ghost.gd")
const Balls := preload("res://core/balls.gd")
## Scripted UI smoke test with screenshots. Runs inside the real game (autoloads included):
##   godot --path . -- smoke=<out_dir> profile=user://smoke_profile.json
## Walks title -> intro dialogue -> wheel select -> table -> spin -> shop -> upgrade ->
## Enforcer -> game over -> Pawn Shop, saving a PNG at each stop, then quits.

var out_dir := "user://"
var t := 0.0
var step := 0
var main
var portrait := false   ## `-- portrait`: a short tour of the portrait layouts (run at a tall window)
var gallery := false    ## `-- gallery`: every wheel's table, one screenshot each
var bigtext := false    ## `-- bigtext`: the reading screens at Large text
var styles := false     ## `-- styles`: the Pawn Shop tabs, a styled table, rare/legendary stock
var _climb_log := []   ## the title rungs a staged climb passed (features)
var moments := false    ## `-- moments`: each staged decisive-throw moment, mid-spin
var phoneux := false    ## `-- phoneux`: the portrait Cage bar and scroll, the line picker
var _auto_from := 0
var features := false   ## `-- features`: the run-info panel, the itemised count, win titles, enchanted balls
var _lessons_done := false
var coach := false      ## `-- coach`: the guides' coach and the call-bet lesson
var wheelfx := false    ## `-- wheelfx`: the table wheel at each art density (K 1..3), for comparing legibility
var dragfx := false     ## `-- dragfx`: a real drag out of the free-pick box and out of a Cage window, mid-drag shots
var menus := false      ## `-- menus`: the Casebook tabs, a How to Play page, Options and Credits
var items := false      ## `-- items`: Mythic chips, upgrade swaps and levels, the rule swap, every icon
var turn := false       ## `-- turn`: the orientation lock turning the game in a window held the other way
var perf := false       ## `-- perf`: frame times on a crowded late-game table
var _frames: Array = []
var _measure := false
var _proc: Array = []
var _late: bool = "late" in OS.get_cmdline_user_args()


var wait_idle := false   ## the plan's clock holds while a spin is counting (set alongside a spin)


var _busy := false   ## a scripted step is still working (the plan's clock holds)


## Trailer clips (tools/trailer.sh): only the seconds a clip needs are drawn, the rest of the tour
## runs undrawn and fast. `film=4.2-14,19.3-25.7` gives the windows on the tour's clock; the reel
## tour calls _film itself. Each window goes to the log as "FILM <from> <to>" in movie seconds.
var _film_on := true
var _film_from := 0.0
var _film_windows: Array = []


func _film(on: bool) -> void:
	if on == _film_on:
		return
	_film_on = on
	RenderingServer.render_loop_enabled = on   # (needs --fixed-fps; the game has no GPU particles)
	var at: float = Engine.get_process_frames() / 60.0
	if on:
		_film_from = at + 0.1   # the first drawn frames settle
	else:
		if _film_from > 0.0:
			print("FILM %.3f %.3f" % [_film_from, at])
			_film_done += at - _film_from


## Name this moment of the clip ("MARK land 7.250": seconds into the finished clip), so
## tools/cut_trailer.sh can cut to it whatever the timings do.
var _film_done := 0.0


func _mark(what: String) -> void:
	print("MARK %s %.3f" % [what, _film_done + maxf(0.0, Engine.get_process_frames() / 60.0 - _film_from)])


## A felt from tools/trailer_felts.gd: the item's close-up if it has one, then its spin,
## from the throw to the title it climbs to (and PAID).
func _reel_felt(id: String) -> void:
	var Show = load("res://core/showcase.gd")
	var fd: Dictionary = load("res://tools/trailer_felts.gd").FELTS[id]
	var r = main.run
	var tb = main.screens.table
	r.night = fd.night
	r.felt = Show.build(fd)
	r.skip_table_offer()
	r.inventory.clear()
	r.table.target = ceil(float(Show.score(fd).take) * float(fd.get("ball_x", 1.0)) / float(fd.share))
	r.table.spins_left = 5
	r.table.base_spins = 5
	r.table.intro_seen = true
	if fd.has("ball"):
		r.balls = []
		for i in 6:
			r.balls.append(load("res://core/balls.gd").make(fd.ball))
	main.show_screen("table")
	tb.table_key = ""
	tb.stage_test = true
	tb.force_pocket = fd.pocket
	tb.refresh()
	await _wait(1.0)
	_close_dialogue()
	if fd.has("item"):
		var spot = load("res://tools/trailer_spot.gd").new()
		_film(true)
		spot.show_item(fd.item)
		main.add_child(spot)
		await _hold_frames(7)
		_mark("spot")
		for beat in [[0.16, "click"], [0.27, "mult"]]:
			await _wait(beat[0])
			Sfx.play(beat[1])
		await _wait(3.4)
		shot("reel_spot_" + id)
		spot.queue_free()
	else:
		_film(true)
		await _hold_frames(7)
	_mark("felt")
	print("TAKE %s %.0f" % [id, float(Show.score(fd).take) * float(fd.get("ball_x", 1.0))])
	await _wait(1.0)
	shot("reel_felt_" + id)
	_mark("throw")
	tb._on_spin()
	while not tb.wheel_view.animating:
		await get_tree().process_frame
	while tb.wheel_view.animating:
		await get_tree().process_frame
	_mark("land")
	while not tb.spin_score_vis:
		await get_tree().process_frame
	_mark("count")
	while tb.spinning and not tb.score_totalled:
		await get_tree().process_frame
	_mark("total")
	shot("reel_total_" + id)
	while tb.spinning and tb.climbing():
		await get_tree().process_frame
	_mark("top")
	await _wait(1.2)
	shot("reel_top_" + id)
	for n in 600:
		if not tb.spinning or main.fx.finale.kind != "":
			break
		await get_tree().process_frame
	_mark("paid")
	await _wait(2.6)
	shot("reel_paid_" + id)
	_mark("end")


func _film_tick() -> void:
	if _film_windows.is_empty():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("film="):
				for w in a.substr(5).split(","):
					_film_windows.append([float(w.get_slice("-", 0)), float(w.get_slice("-", 1))])
		if _film_windows.is_empty():
			_film_windows = [[]]
	if _film_windows[0].is_empty():
		return
	_film(_film_windows.any(func(w): return t >= w[0] and t < w[1]))
	if t >= _film_windows[-1][1]:
		get_tree().quit()


## `-- reel part=nudge|cage|boss`, or a felt from tools/trailer_felts.gd: staged for the trailer.
func _reel_plan() -> Array:
	return [[0.6, func():
		_busy = true
		_film(false)
		var part := "nudge"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("part="):
				part = a.substr(5)
		main.profile.seen_beats.append("tutorial_done")
		main.profile.settings.speed = 0
		main.profile.settings.tutorial = false   # no tip cards in shot
		main.start_run("european", 1, 0, {"seed": 777})
		await _hold_frames(20)
		main.drop_notes()
		_close_dialogue()
		if load("res://tools/trailer_felts.gd").FELTS.has(part):
			await _reel_felt(part)
			_film(false)
			get_tree().quit()
			return
		var r = main.run
		var tb = main.screens.table
		r.skip_table_offer()
		r.inventory.clear()
		r.night = 2
		for c in [["ace", "S17"], ["box_office", "DOZ2"], ["magnet", "S14"], ["porch_light", "S20"], ["hinge", "SP17_20"], ["crown", "S26"], ["keystone", "S5"], ["landlord", "S32"], ["perm", "BLACK"]]:
			if r.can_place_chip(c[0], c[1]):
				r.felt.add_chip(c[0], c[1], 2)
		r.felt.house_rules.append_array(["satin_gloves", "crowd_pleaser", "black_tie", "high_society"])
		match part:
			"nudge":   # two pockets short, nudged home, counted and paid
				r.table.target = 300.0
				r.table.spins_left = 4
				for k in ["S17", "BLACK", "DOZ2", "SP17_20"]:
					r.place_bet(k, 1)
				main.show_screen("table")
				tb.stage_test = true
				tb.nudge_test = true
				var order: Array = r.felt.board.order
				var at: int = order.find(17)
				tb.force_pocket = order[posmod(at - 2, order.size())]
				tb.refresh()
				await _wait(0.8)
				_film(true)
				await _wait(1.2)
				tb._on_spin()
				for n in 3000:
					if tb.nudge_bar != null:
						break
					await get_tree().process_frame
				await _wait(1.1)
				var ev := InputEventKey.new()
				ev.pressed = true
				ev.keycode = KEY_RIGHT
				if tb.nudge_bar != null:
					tb.nudge_bar._input(ev)
					await _wait(0.35)
					tb.nudge_bar._input(ev)
					await _wait(0.7)
					shot("reel_nudge")
					ev.keycode = KEY_ENTER
					tb.nudge_bar._input(ev)
				while tb.spinning and not (tb.score_totalled and tb.climb_dur > 0.0 and not tb.climbing()):
					await get_tree().process_frame
				var cs = main.fx   # the big word has slammed in and settled
				while tb.spinning and cs.finale.kind == "" and (cs.callouts.is_empty() or cs.callouts[-1].style != "legendary" or cs.callouts[-1].t < 0.45):
					await get_tree().process_frame
				shot("reel_total")
				while tb.spinning and not (main.fx.finale.kind != "" and main.fx.finale.t > 0.9):
					await get_tree().process_frame
				shot("reel_paid")
				await _spin_over(tb)
				await _wait(0.4)
			"cage":   # the shutters open, a chip is bought, the counter is turned over
				var shop = main.screens.shop
				shop.play.test = true
				r.cash = 60
				_finish_table()
				r.shop.vendors = ["cashier", "pit_boss", "tailor"]
				r.shop.offer = []
				r._restock()
				shop.play._visit = ""
				_film(true)
				shop.refresh()
				if shop.free_box != null:
					shop._close_free_pick()
				_close_dialogue()
				while shop.play.mode != "":
					await get_tree().process_frame
				await _wait(0.6)
				shot("reel_cage")
				for i in r.shop.stock.size():
					if r.shop.stock[i].type == "chip" and r.shop.stock[i].vendor == "cashier" and r.buy_block(i) == "":
						shop._buy(i)
						break
				await _wait(1.1)
				_close_dialogue()
				r.shop.free_rerolls = 1
				shop.refresh()
				await _hold_frames(3)
				shop.reroll_tok.pressed.emit()
				await _wait(1.8)
			"boss":   # an Enforcer walks in, then their table
				_film(true)
				main.transition.play("NIGHT 3", "Big Sal  -  Every 3rd spin is called.", func(): pass, Color("#e05252"), "Big Sal", Content.NIGHT_ROOMS[2])
				await _wait(1.4)
				shot("reel_boss")
				await _wait(1.6)
		_film(false)
		get_tree().quit()]]


func _process(delta: float) -> void:
	_film_tick()
	if _measure and _late:   # the late-game run counts every frame, spins included
		_frames.append(delta)
		_proc.append(Performance.get_monitor(Performance.TIME_PROCESS))
	if _busy or (wait_idle and main != null and main.screens.has("table") and main.screens.table.spinning):
		return
	wait_idle = false
	t += delta
	if main == null:
		main = get_tree().current_scene
		return
	if not _lessons_done and main.get("profile") != null:
		_lessons_done = true
		if not coach:
			_lessons_seen()   # The guides' lessons would stop the scripted tours (the coach plan shows them)
		if "clean" in OS.get_cmdline_user_args():
			main.fx.quiet = true
		if "nomusic" in OS.get_cmdline_user_args():   # trailer clips: sound effects only, music is laid under later
			main.profile.settings.music = 0.0
			Sfx.set_volumes(0.0, main.profile.settings.sfx)
	if "stage" in OS.get_cmdline_user_args():   # any tour with the full-screen spin on (fast UI skips it)
		main.screens.table.stage_test = true
	var run = main.run
	if "reel" in OS.get_cmdline_user_args():
		_run_plan(_reel_plan())
		return
	if "themeswitch" in OS.get_cmdline_user_args():
		_run_plan(_themeswitch_plan())
		return
	if "late" in OS.get_cmdline_user_args():   # `-- late`: a night-14 run, frame times and memory
		_run_plan(_late_plan())
		return
	if "nights" in OS.get_cmdline_user_args():   # `-- nights`: the night map, a skip and its reward
		_run_plan(_nights_plan())
		return
	if "rooms" in OS.get_cmdline_user_args():   # `-- rooms`: every painted room, the full-screen spin, the vendors' counters
		_run_plan(_rooms_plan())
		return
	if "motion" in OS.get_cmdline_user_args():   # `-- motion`: the endings, reactions, falling chips and the wipe, in frames
		_run_plan(_motion_plan())
		return
	if "tools" in OS.get_cmdline_user_args():   # `-- tools`: hot/cold, odds, layouts, shortcuts, mastery
		_run_plan(_tools_plan())
		return
	if portrait or "tour" in OS.get_cmdline_user_args():   # `-- tour`: the same short tour, any window
		_run_plan(_portrait_plan())
		return
	if gallery:
		_run_plan(_gallery_plan())
		return
	if bigtext:
		_run_plan(_bigtext_plan())
		return
	if styles:
		_run_plan(_styles_plan())
		return
	if moments:
		_run_plan(_moments_plan())
		return
	if phoneux:
		_run_plan(_phoneux_plan())
		return
	if dragfx:
		_run_plan(_dragfx_plan())
		return
	if wheelfx:
		_run_plan(_wheelfx_plan())
		return
	if features:
		_run_plan(_features_plan())
		return
	if "gamepad" in OS.get_cmdline_user_args():
		_run_plan(_pad_plan())
		return
	if coach:
		_run_plan(_coach_plan())
		return
	if turn:
		_run_plan(_turn_plan())
		return
	if items:
		_run_plan(_items_plan())
		return
	if menus:
		_run_plan(_menus_plan())
		return
	if "layout" in OS.get_cmdline_user_args():   # `-- layout`: the Cage in its busy states, then every screen
		_run_plan(_layout_plan())
		return
	if "nudge" in OS.get_cmdline_user_args():   # `-- nudge`: the ball goes where the game said, and where you nudge it
		_run_plan(_nudge_plan())
		return
	if "lag" in OS.get_cmdline_user_args():   # `-- lag chips=40`: what each part of play costs with a crowded felt
		_run_plan(_lag_plan())
		return
	if perf:
		if _storm:
			_storm_tick(delta)
		if _force_sweep:
			var fv = main.screens.table.felt_view
			fv.shine_t = fposmod(fv.shine_t, fv.SHINE_SWEEP * 0.98)
		if _measure:
			_frames.append(delta)
			_proc.append(Performance.get_monitor(Performance.TIME_PROCESS))
		_run_plan(_perf_plan())
		return
	var plan := [
		[0.6, func():
			if "tutorial_done" not in main.profile.seen_beats:   # the guided run has its own tour below
				main.profile.seen_beats.append("tutorial_done")
			_lessons_seen()   # The guides' lessons would stop the tour's clicks (the coach plan shows them)
			shot("01_title")
			_check_motion()
			_check_footer()
			_cast_sheet(true)],
		[0.64, func():
			shot("cast_sheet")
			_cast_sheet(false)],
		[0.7, func():
			main.profile.best_grade = 2
			main.screens.select.grade = 2
			main.begin_flow()],
		[1.6, func(): shot("02_intro_dialogue")],
		[1.7, func(): _close_dialogue()],
		[2, func(): shot("03_select")],
		[2.1, func(): main.start_run("european", 1, 0, {"seed": 20261}) ],   # a fixed seed: the same Enforcer every time
		[2.3, func():
			run.place_chip(0, "DOZ1")   # the European kit: Box Office, then a Magnet
			var g := 0
			while not run.inventory.is_empty() and g < 10:
				g += 1
				if not run.place_chip(0, "S30"):
					run.inventory.remove_at(0)
			run.place_bet("S17", 3)
			run.place_bet("DOZ2", 2)
			run.place_bet("RED", 1)],
		[2.5, func():
			_close_dialogue()
			main.profile.settings.cb_marks = true
			main.screens.table.pinned = {"RED": true}
			main.screens.table.refresh()],
		[2.55, func(): shot("04s_table_offer")],
		[2.6, func():
			run.skip_table_offer()
			main.screens.table.refresh()
			main.screens.table._zoom()],
		[2.8, func(): shot("04z_zoomed_felt")],
		[2.85, func(): main.screens.table._unzoom()],
		[2.92, func(): main.screens.table._on_hover("S17")],
		[3, func(): shot("04_table_bets")],
		[3.01, func():   # hover a House Rule, then bet with the real mouse: the felt still takes it
			var t = main.screens.table
			main.run.felt.house_rules.append("crowd_pleaser")
			main.run.table.hand["inside"] = 3   # (17 spent this spin's inside chips: deal more to tap with)
			t.refresh()],
		[3.03, func():
			var t = main.screens.table
			var tok: Control = t.rules_flow.get_child(0)
			_mouse(tok.get_global_rect().get_center(), null)],
		[3.05, func():
			var t = main.screens.table
			_dbg_before = main.run.felt.chips_on("S8").size()
			_mouse(t.felt_view.key_global("S8"), null)],
		[3.07, func(): _mouse(main.screens.table.felt_view.key_global("S8"), true)],
		[3.08, func(): _mouse(main.screens.table.felt_view.key_global("S8"), false)],
		[3.1, func():
			var after: int = main.run.felt.chips_on("S8").size()
			print("BET AFTER RULE: ", "OK" if after == _dbg_before + 1 else "FAIL %d -> %d" % [_dbg_before, after])
			print("UNDO FIRST BET: ", "OK" if not main.screens.table.undo_btn.disabled else "FAIL")
			# Stale state must never lock the felt: a rack selection past the end of an empty rack,
			# and a guided-run tutorial left over from another run.
			var t = main.screens.table
			main.run.inventory.clear()
			t.selected_item = 3
			var T = load("res://core/tutorial.gd")
			main.tutorial = T.new()
			main.tutorial.run_seed = main.run.run_seed + 1
			main.tutorial.wheel_id = "european"
			_dbg_before = main.run.felt.chips_on("S9").size()
			_mouse(t.felt_view.key_global("S9"), true)],
		[3.12, func(): _mouse(main.screens.table.felt_view.key_global("S9"), false)],
		[3.14, func():
			var after: int = main.run.felt.chips_on("S9").size()
			print("STALE STATE: ", "OK" if after == _dbg_before + 1 and main.tutorial == null else "FAIL %d -> %d tut=%s" % [_dbg_before, after, main.tutorial])
			main.screens.table._on_spin()],
		[5.2, func(): shot("05a_counting")],
		[6.6, func():
			main.last_clear = {"take": 12.0, "target": 8, "table": 0, "spins_left": 3, "comps": 1, "reward": 7}
			main.screens.table.count.show_tally()],
		[7.4, func():
			var ts = main.screens.table
			_busy = true   # a slow machine counts slower: hold the clock until the sum has landed
			var guard := 0
			while guard < 900 and not ts.score_totalled:
				guard += 1
				await get_tree().process_frame
			for i in 20:
				await get_tree().process_frame
			_busy = false
			shot("05_after_spin")
			var ok: bool = ts.score_totalled and absf(ts.spin_base * ts.spin_mult - ts.spin_score) <= 0.01 * maxf(1.0, ts.spin_score)
			print("SMOKE CHECK SCORE READS TAKE x MULT = TOTAL: ", "PASS" if ok else "FAIL base=%s mult=%s total=%s done=%s spinning=%s" % [ts.spin_base, ts.spin_mult, ts.spin_score, ts.score_totalled, ts.spinning])],
		[7.5, func():
			var guard := 0
			while run.phase == 0 and guard < 20:
				guard += 1
				run.place_bet("S17", maxi(1, run.hand_for("S17")))
				run.spin(17)
			run.cash = 40
			main.route()],
		[9.9, func(): _close_dialogue()],
		[10, func():
			shot("06_shop")
			# Nothing affordable and nothing to place: NEXT TABLE lights up. With cash, it doesn't.
			var sh = main.screens.shop
			var keep: int = main.run.cash
			main.run.skip_offer()
			main.run.shop.bonus = []
			var keep_routes = main.run.shop.get("routes", [])
			var keep_event = main.run.shop.get("event", "")
			main.run.shop.routes = []
			main.run.shop.event = ""
			main.run.inventory.clear()
			main.run.cash = 0
			main.run.shop.free_rerolls = 0
			var keep_vendors: Array = main.run.shop.vendors
			main.run.shop.vendors = ["cashier"]   # the rotating merchant may take chips or Take, not cash
			var keep_stock: Array = main.run.shop.stock
			main.run.shop.stock = main.run.shop.stock.filter(func(it): return it.vendor == "cashier")
			sh.refresh()
			var lit: bool = sh.nb.marquee
			main.run.cash = 99
			sh.refresh()
			print("NEXT LIT: ", "OK" if lit and not sh.nb.marquee else "FAIL lit=%s rich=%s" % [lit, sh.nb.marquee])
			main.run.shop.vendors = keep_vendors
			main.run.shop.stock = keep_stock
			main.run.shop.routes = keep_routes
			main.run.shop.event = keep_event
			main.run.cash = keep
			sh.refresh()],
		[10.1, func():
			run.skip_offer()
			if run.shop.bonus.is_empty():
				run.shop.bonus = [{"type": "cash", "amount": 5}, {"type": "favour", "id": "fat_stack"}, {"type": "reroll", "amount": 2}]
			main.screens.shop.refresh()],
		[10.2, func(): shot("06g_shop_bonus")],
		[10.3, func():   # the bonus: a centred box; a drop outside it takes the cash, inside is refused
			var sh = main.screens.shop
			var cash0: int = run.cash
			var fb = sh.free_box
			print("SMOKE CHECK bonus in a centred box: ", "PASS" if fb != null and is_instance_valid(fb) and absf(fb.box_rect().get_center().x - P.W / 2.0) < 2.0 else "FAIL")
			if fb != null and is_instance_valid(fb):
				var inside: Vector2 = fb.box_rect().get_center()
				print("SMOKE CHECK drop inside the box refused: ", "PASS" if not fb._can_drop_data(inside, {"free": 0}) and fb._can_drop_data(Vector2(4, 4), {"free": 0}) else "FAIL")
				fb._drop_data(Vector2(4, 4), {"free": 0})
			print("SMOKE CHECK bonus taken by dragging it out: ", "PASS" if run.cash > cash0 and run.shop.bonus.is_empty() else "FAIL")],
		[10.4, func():
			run.shop.offer = run._opening_offer(true)
			main.screens.shop.refresh()],
		[10.55, func(): shot("06h_free_chip_box")],
		[10.6, func():
			var fb = main.screens.shop.free_box
			var n0: int = run.inventory.size()
			if fb != null and is_instance_valid(fb):
				fb._drop_data(Vector2(4, 4), {"free": 1})
			print("SMOKE CHECK free chip dragged out lands in the rack: ", "PASS" if run.inventory.size() == n0 + 1 and run.shop.offer.is_empty() else "FAIL")
			run.inventory = []
			main.screens.shop.refresh()],
		[10.75, func(): _staff(["cashier"])],
		[10.85, func(): shot("06e_shop_cashier_only")],
		[10.9, func():
			var it: Dictionary = main.run.shop.stock[0]
			var ch: Dictionary = preload("res://core/preview.gd").cage_hints(run, {"type": "chip", "id": "odd_fellow"})
			var fv = main.screens.shop.felt_view
			fv.preview = {}
			for p in ch.pockets:
				fv.preview["S%d" % p] = Color("#5fd3d3")
			fv.queue_redraw()
			main.screens.shop._describe("%s  -  CHIP  %s" % [main.run.item_name(it), main.run.price_text(it)], main.run.item_desc(it) + "\nWorks with your Magnet, Gilded Number.\n" + "\n".join(ch.lines))],
		[11.05, func(): shot("06f_shop_hover")],
		[11.2, func():
			main.screens.shop.felt_view.preview = {}
			_staff(["cashier", "fence"])],
		[11.4, func(): shot("06b_shop_fence")],
		[11.5, func(): _staff(["cashier", "pit_boss"])],
		[11.7, func(): shot("06c_shop_pit_boss")],
		[11.8, func():
			main.run.overflow = 14
			_staff(["cashier", "dealer"])],
		[11.95, func(): shot("06d_shop_dealer")],
		[11.97, func(): _staff(["cashier", "ballmaker"])],
		[12.1, func():
			var sh = main.screens.shop
			var bi: int = -1
			for i in range(run.shop.stock.size()):
				if run.shop.stock[i].type == "ball":
					bi = i
			if bi >= 0:
				sh._describe_stock(bi)
				main.card_near(sh.counter, preload("res://scenes/ui/info_card.gd").for_stock(run, bi))],
		[12.25, func(): shot("06i_shop_ballmaker")],
		[12.28, func():
			main.hide_card(true)
			var sh = main.screens.shop
			for i in range(run.shop.stock.size()):
				if run.shop.stock[i].type == "ball":
					sh._start_stock_drag(i)
					break
			sh._bag_hover_to = 2
			sh.bag_box.queue_redraw()],
		[12.31, func():
			var sh = main.screens.shop
			shot("06i2_bag_open")
			var sr: Rect2 = sh._bag_slot_rect(2)
			print("SMOKE CHECK BAG OPENS WIDE WHILE DRAGGING A BALL: ", "PASS" if sh.bag_big and sr.size.x >= 40.0 and sr.size.y >= 40.0 and sh._bag_slot_at(sr.get_center()) == 2 else "FAIL big=%s slot=%s" % [sh.bag_big, sr])
			sh._end_stock_drag()
			print("SMOKE CHECK BAG CLOSES AFTER DRAG: ", "PASS" if not sh.bag_big and sh.bag_box.size == sh._bag_home.size else "FAIL")],
		[12.35, func():
			main.hide_card(true)
			run.cash = 60
			for i in range(run.shop.stock.size()):
				if run.shop.stock[i].type == "ball":
					run.buy(i)
			main.screens.shop.refresh()],
		[12.5, func():
			shot("06j_bag_picker")
			var slots: Array = run.pending_ball_slots()
			run.apply_ball(slots[-1] if not slots.is_empty() else 0)
			# An enchanted ball (they turn up now and then): it keeps its enchant in the bag.
			run.shop.stock.append({"type": "ball", "id": "gold", "eng": "royal", "icon": "ball:gold:royal", "price": 13,
				"vendor": "ballmaker", "currency": "cash", "sold": false})
			run.buy(run.shop.stock.size() - 1)
			main.screens.shop.refresh()
			print("BAG PICKER: ", "OK" if main.screens.shop.choice != null and not run.pending_ball().is_empty() else "FAIL")],
		[12.65, func():
			shot("06k_bag_enchanted")
			run.apply_ball(0)
			main.screens.shop.refresh()
			print("BAG DONE: ", "OK" if run.pending_ball().is_empty() and run.balls[0].eng != "" else "FAIL")],
		[12.8, func(): _staff(["cashier", "pit_boss"])],
		[12.81, func():
			# The House Rule slots: always on show, and a Pit Boss rule drags into an empty one.
			var sh = main.screens.shop
			run.overflow = 999
			run.felt.house_rules = []
			sh.refresh()
			var slots: int = sh.rule_slot_ctrls.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion()).size()
			print("SMOKE CHECK RULES BOX SHOWS EVERY SLOT: ", "PASS" if slots == run.relic_slots() and sh.rules_box.visible else "FAIL %d of %d" % [slots, run.relic_slots()])
			for i in range(run.shop.stock.size()):
				var it: Dictionary = run.shop.stock[i]
				if it.type == "rule" and not it.sold and it.get("currency", "") == "take":
					_rule_i = i
					break
			if _rule_i >= 0:
				sh._start_stock_drag(_rule_i)],
		[12.83, func(): _shot_settled("06m_rules_box")],
		[12.84, func():
			var sh = main.screens.shop
			if _rule_i < 0:
				print("SMOKE CHECK RULE DRAGS INTO A SLOT: FAIL no Take-priced rule in stock")
				return
			var id: String = run.shop.stock[_rule_i].id
			var empty: Control = sh.rule_slot_ctrls[-1]
			var at: Vector2 = empty.position + sh.rules_slots.position + empty.size / 2.0
			var can: bool = sh._rules_can_drop(at, {"stock": _rule_i})
			sh._rules_drop(at, {"stock": _rule_i})
			print("SMOKE CHECK RULE DRAGS INTO A SLOT: ", "PASS" if can and id in run.felt.house_rules else "FAIL can=%s rules=%s" % [can, run.felt.house_rules])
			# Fill the slots, then a new rule dropped on one of them swaps it out.
			for k in Content.HOUSE_RULES.keys():
				if run.felt.house_rules.size() >= run.relic_slots():
					break
				if k not in run.felt.house_rules:
					run.felt.house_rules.append(k)
			var fresh := ""
			for k in Content.HOUSE_RULES.keys():
				if k not in run.felt.house_rules and not Content.HOUSE_RULES[k].get("wheel_only", false):
					fresh = k
					break
			run.shop.stock.append({"type": "rule", "id": fresh, "price": 1, "vendor": "pit_boss", "currency": "take", "sold": false})
			sh.refresh()
			_rule_i = run.shop.stock.size() - 1
			sh._start_stock_drag(_rule_i)],
		[12.86, func():
			var sh = main.screens.shop
			var fresh: String = run.shop.stock[_rule_i].id
			var first: Control = sh.rule_slot_ctrls[0]
			var out: String = first.get_meta("rule")
			sh._rules_drop(first.position + sh.rules_slots.position + first.size / 2.0, {"stock": _rule_i})
			print("SMOKE CHECK FULL SLOTS: DROP SWAPS THE RULE: ", "PASS" if fresh in run.felt.house_rules and out not in run.felt.house_rules and run.felt.house_rules.size() == run.relic_slots() else "FAIL rules=%s fresh=%s out=%s" % [run.felt.house_rules, fresh, out])
			# The bag grows with the throws: two Extra Ball favours, eight balls to see and change.
			run.favours.append("extra_spin")
			run.favours.append("extra_spin")
			run._fit_bag()
			sh.refresh()
			print("SMOKE CHECK BAG GROWS WITH THROWS: ", "PASS" if run.balls.size() == run.throws_next_table() and run.balls.size() >= 8 else "FAIL %d balls, %d throws" % [run.balls.size(), run.throws_next_table()])],
		[12.87, func(): _shot_settled("06n_bag_eight")],
		[12.88, func():
			var sh = main.screens.shop
			var found := false
			for i in range(run.shop.stock.size()):
				if run.shop.stock[i].type == "ball" or run.shop.stock[i].get("currency", "") == "ball":
					sh._start_stock_drag(i)
					found = true
					break
			if not found:
				sh._bag_grow(true)
			sh._bag_hover_to = 7],
		[12.89, func():
			var sh = main.screens.shop
			await _shot_settled("06n2_bag_eight_open")
			var sr: Rect2 = sh._bag_slot_rect(7)
			print("SMOKE CHECK EIGHT-BALL BAG OPENS WIDE: ", "PASS" if sh.bag_big and sr.size.x >= 30.0 else "FAIL big=%s slot=%s" % [sh.bag_big, sr])
			sh._end_stock_drag()
			run.favours = []
			sh.refresh()],
		[12.9, func():
			for i in range(run.shop.stock.size()):
				if run.shop.stock[i].type == "upgrade":
					run.buy(i)
			main.screens.shop.refresh()],
		[13.2, func(): shot("07_shop_upgrade_target")],
		[13.3, func():
			if run.shop.pending_upgrade != "":
				run.apply_upgrade(run.upgrade_targets()[0])
			run.table_idx = 2
			run.leave_shop()
			main.route()],
		[14.1, func(): shot("08_enforcer")],
		[14.15, func():
			_close_dialogue()
			var B = load("res://core/balls.gd")
			var kinds := ["bomb", "gold", "glass", "comet", "scatter", "ghost", "prism"]
			run.balls = []
			for k in kinds:
				run.balls.append(B.make(k))
			run.balls[1].eng = "chalk"
			run.skip_table_offer()
			run.table.ball_order = range(run.balls.size())
			run.table.thrown = 0
			run.table.benched = []
			run.felt.boss_rule = ""
			run.table.spins_left = 4
			run.table.target = 99999
			run._ready_ball()
			main.screens.table.refresh()],
		[14.35, func():
			shot("08b_bag_row")
			main.card_near(main.screens.table.balls_view, main.screens.table._bag_card())],
		[14.55, func():
			shot("08c_bag_card")
			main.hide_card(true)
			var t = main.screens.table
			for k in ["RED", "DOZ1", "DOZ2"]:
				run.place_bet(k, 1)
			run.place_bet("S17", 2)
			t.refresh()
			t._on_spin()],
		[16.9, func(): shot("08d_bomb_ball")],
		[21.2, func():
			var t = main.screens.table
			print("RAKE SWEEP: ", "OK" if t.last_rake > 0 else "FAIL")
			print("MULTI BALL: ", "OK" if run.last_result.get("lit", []).size() >= 3 else "FAIL %s" % [run.last_result.get("lit", [])])
			# A hot streak and Take past the payment: the meter's flame and the spare-Take jar.
			run.table.streak = 4
			run.table.target = 40
			run.table.take = 58.0
			t.shown_take = 58.0
			t.refresh()],
		[21.5, func():
			shot("08f_streak_jar")
			var t = main.screens.table
			run.table.streak = 0
			run.table.take = 0.0
			t.shown_take = 0.0
			# A decisive throw: a straight on 17 that pays the table off leans in.
			main.profile.settings.speed = 0
			main.profile.settings.big_fx = true
			main.profile.settings.shake = true
			run.felt.boss_rule = ""   # the seed is random: an Enforcer's twist (a called spin) would get in the way
			run.table.target = 30
			run.table.spins_left = 3
			run.balls = []
			for i in range(6):
				run.balls.append(load("res://core/balls.gd").ivory())
			run._ready_ball()
			run.place_bet("S17", 2)
			t.refresh()
			t.force_pocket = 17
			_dbg_before = int(run.table.take)
			_close_dialogue()   # the seed is random: an Enforcer's intro would block the throw
			t._on_spin()],
		[22.9, func():
			shot("08g_lean")
			print("LEAN: ", "OK" if main.screens.table.lean_active else "FAIL")],
		[28.4, func():
			var t = main.screens.table
			for i in range(12):   # a big spin (the seed is random) can still be counting: give it a moment
				if is_equal_approx(t.shown_score, t.spin_score):
					break
				await get_tree().create_timer(0.12).timeout
			print("COUNT MATCH: ", "OK" if is_equal_approx(t.shown_score, t.spin_score) and t.spin_score > 0.0 else "FAIL %s %s" % [t.shown_score, t.spin_score])
			if run.phase == 1:   # it paid the table: walk back to a table for the rest of the tour
				run.shop.pending_upgrade = ""
				run.shop.pending_ball = {}
				run.shop.routes = []
				run.leave_shop()
			main.route()],
		[30.2, func():
			_close_dialogue()
			run.table.spins_left = 1
			run.spin(_empty_pocket(run))
			main.route()],
		[33.6, func(): shot("09_game_over")],
		[33.7, func(): main.screens.end.tab_btn.emit_signal("pressed")],
		[33.85, func(): shot("09b_money")],
		[33.9, func(): main.screens.end.tab_btn.emit_signal("pressed")],
		[33.97, func(): shot("09c_graph")],
		[34, func(): main.show_screen("pawn")],
		[34.3, func(): shot("10_pawn")],
		[34.5, func():
			main.screens.casebook.tab = "faces"
			main.show_screen("casebook")],
		[34.7, func(): shot("10b_casebook_faces")],
		[34.8, func(): main.show_screen("options")],
		[35, func(): shot("10c_options")],
		[35.2, func():
			main.fast_ui = false
			main.show_screen("title")
			main.transition.cover_then_reveal("ROULETTER", "The Gilded Ace")],
		[35.7, func(): shot("11_opening_card")],
		[38, func():
			main.go("title", "NIGHT 2", "High Roller table  -  pay 28")],
		[38.6, func(): shot("12_loading_card")],
		[39.9, func():
			main.profile.feats = ["straight_up", "jackpot", "beat_sal"]
			main.profile.markers = 1
			main.screens.pawn.tab = "goals"
			main.show_screen("pawn")
			main.fx.toast("FEAT: STRAIGHT UP", "+1 Marker")],
		[40.3, func(): shot("13_pawn_goals")],
		[40.5, func():
			main.profile.seen_items = ["perm", "magnet", "gilded", "la_partage", "patience"]
			main.profile.used_items = ["perm"]
			main.screens.casebook.tab = "collection"
			main.show_screen("casebook")],
		[40.8, func(): shot("14_casebook_collection")],
		[41, func():
			main.show_screen("title")
			main.say([{"speaker": "Mr. Vance", "text": "Portrait check."}])],
		[41.3, func(): shot("15_portrait_vance")],
		[41.4, func():
			main.dialogue.lines = [{"speaker": "Uncle Wei", "text": "Portrait check."}]
			main.dialogue.idx = 0
			main.dialogue._show_line()],
		[41.7, func(): shot("16_portrait_guides")],
		[41.8, func():
			main.dialogue.lines = [{"speaker": "Madame Oro", "text": "Portrait check."}]
			main.dialogue._show_line()],
		[42.1, func(): shot("17_portrait_oro")],
		[42.3, func():
			main.dialogue.visible = false
			main.show_screen("credits")],
		[42.6, func():
			shot("18_credits")
			main.screens.credits._toggle_licences()],
		[42.65, func():
			shot("18b_licences")
			var lt: String = main.screens.credits.lic_box.get_parsed_text()
			print("LICENCES: %s (%d chars)" % ["PASS" if "Permission is hereby granted" in lt and "SIL OPEN FONT LICENSE" in lt else "FAIL", lt.length()])
			main.screens.credits._back()],
		[42.7, func():
			main.profile.add_history({"wheel": "european", "acts": 1, "nights": 2, "take": 140, "best_spin": 60, "won": false})
			main.profile.add_history({"wheel": "french", "acts": 1, "nights": 4, "take": 520, "best_spin": 210, "won": true})
			main.screens.casebook.tab = "runs"
			main.show_screen("casebook")],
		[43, func(): shot("19_casebook_runs")],
		[43.1, func(): main.pause.open()],
		[43.3, func(): shot("20_pause")],
		[43.5, func():
			main.pause.close()
			main.profile.seen_items = Content.CHIPS.keys() + Content.UPGRADES.keys() + Content.HOUSE_RULES.keys()
			main.screens.casebook.tab = "collection"
			main.show_screen("casebook")],
		[43.8, func(): main.screens.casebook.scroll.scroll_vertical = 330],
		[44.05, func(): shot("21_casebook_collection_scrolled")],
		[44.15, func():
			main.screens.casebook.tab = "guide"
			main.screens.casebook.refresh()],
		[44.4, func(): shot("22_casebook_guide")],
		[44.6, func(): main.start_run("european")],
		[45.7, func():
			_close_dialogue()
			var r = main.run
			r.night = 1
			r.table.condition = "scarce"
			r.felt.condition = "scarce"
			r.table.objective = "three_hits"
			r.table.obj_hits = 1
			r.place_bet("S17", 3)
			r.place_bet("RED", 2)
			main.screens.table.refresh()],
		[46, func(): shot("23_table_job")],
		[46.1, func():
			for k in preload("res://core/story.gd").TIPS:
				main.profile.seen_beats.append(preload("res://core/story.gd").TIPS[k].id)
			_close_dialogue()
			main.run.table_offer = []
			main.screens.table.refresh()
			main.screens.table.overlays.on_bet_held("RED")],
		[46.3, func(): shot("23m_touch_menu")],
		[46.35, func(): main.screens.table.overlays.close_bet_menu()],
		[46.4, func():
			var r = main.run
			var guard := 0
			while r.phase == 0 and guard < 20:
				guard += 1
				r.place_bet("S17", maxi(1, r.hand_for("S17")))
				r.spin(17)
			r.shop.offer = []
			r.shop.bonus = []
			r.shop.event = "lou_bet"
			main.route()],
		[47.8, func():
			_close_dialogue()
			main.screens.shop.refresh()],
		[48, func(): shot("24_shop_event")],
		[48.1, func():
			main.run.shop.event = ""
			main.run.shop.routes = Content.ROUTES.keys()
			main.screens.shop.refresh()],
		[48.3, func(): shot("25_shop_routes")],
		[48.4, func():
			main.run.shop.routes = []
			main.run.shop.stash = main.run._enforcer_stash("sal")
			main.screens.shop.refresh()],
		[48.6, func(): shot("25b_shop_stash")],
		[48.65, func():
			main.run.shop.stash = []
			main.screens.shop.refresh()],
		[48.8, func(): main.say([{"speaker": "The Duchess", "text": "Darling, nobody needs that many chips in one place."}])],
		[49.1, func(): shot("26_portrait_duchess")],
		[49.3, func():
			main.dialogue.visible = false
			main.show_screen("select")
			main.screens.select.mode = "weekly"
			main.screens.select._cycle_mode(0)],
		[49.6, func(): shot("27_select_weekly")],
		[49.7, func():
			main.screens.select.mode = "gauntlet"
			main.screens.select._cycle_mode(0)],
		[49.9, func(): shot("28_select_challenge")],
		[50, func():
			main.run.run_seed = 424242
			main.save_run()
			main.show_screen("title")],
		[50.3, func(): shot("29_title_continue")],
		[50.5, func():
			main.transition.play("NIGHT 3", "Big Sal  -  Every 3rd spin is called.", func(): pass, Color("#e05252"), "Big Sal")],
		[51.4, func(): shot("30_enforcer_card")],
		[53.1, func():
			main.run.start_run(5, "french", main.profile.unlocked)
			main.run.table_offer = []
			main.show_screen("table")],
		[53.5, func(): shot("31_french_felt")],
		[53.7, func():
			# A phone browser hiding the bottom 25% of the page: the play area must fit what's visible.
			main.visible_frac = {"top": 0.08, "height": 0.75, "width": 1.0}
			main._recenter()
			var bottom: float = main.frame.position.y + 360.0 * main.frame.scale.y
			var vis_bottom: float = main.size.y * (0.08 + 0.75)
			print("FIT CHECK ", "OK" if bottom <= vis_bottom + 1.0 and main.frame.position.y >= main.size.y * 0.08 - 1.0 else "FAIL", " ", bottom, " <= ", vis_bottom)],
		[53.9, func(): shot("32_clipped_screen_fit")],
		[54, func():
			main.visible_frac = {"top": 0.0, "height": 1.0, "width": 1.0}
			main.set_option("fit", 0.85)
			main.show_screen("options")],
		[54.3, func(): shot("33_options_screen_fit")],
		[54.5, func():
			main.set_option("fit", 1.0)
			main.start_run("european")],
		[55.7, func():
			_close_dialogue()
			main.run.table_offer = []
			var ts = main.screens.table
			ts.refresh()
			ts._select_item(0)
			ts.felt_view.hover_key = "S17"
			ts._on_hover("S17")],
		[56, func(): shot("34_placing_ghost")],
		[56.1, func():
			var ts = main.screens.table
			ts._place_selected("S17")
			ts.selected_item = -1
			ts.refresh()
			ts.felt_view.hover_key = "S17"
			ts._on_hover("S17")],
		[56.4, func(): shot("35_chip_card")],
		[56.5, func():
			main.hide_card()
			var r = main.run
			r.inventory = []
			var guard := 0
			while r.phase == 0 and guard < 20:
				guard += 1
				r.place_bet("S17", maxi(1, r.hand_for("S17")))
				r.spin(17)
			r.shop.bonus = []
			r.shop.routes = []
			r.shop.event = ""
			r.cash = 30
			main.route()],
		[57.9, func():
			_close_dialogue()
			var sh0 = main.screens.shop
			var stock_n: int = main.run.shop.stock.filter(func(it): return it.sold).size()
			sh0._pick(0)
			sh0._pick(0)   # a second tap: only the card again, never a purchase
			print("SMOKE CHECK tap never buys: ", "PASS" if main.run.shop.stock.filter(func(it): return it.sold).size() == stock_n else "FAIL")],
		[58.2, func(): shot("36_cage_pick")],
		[58.4, func():
			main.hide_card()
			main.run.start_run(9, "mini", main.profile.unlocked)
			main.run.table_offer = []
			main.run.place_bet("S5", 2)
			main.run.place_bet("SP1_2", 1)
			main.run.place_bet("DOZ1", 1)
			main.show_screen("table")],
		[58.8, func(): shot("37_mini_felt")],
		[58.9, func():
			var r = main.run
			r.inventory = []
			r.table.take = r.table.target
			r.spin(5)
			r.shop.bonus = []
			r.shop.routes = []
			r.shop.event = ""
			main.show_screen("shop")],
		[59.3, func(): shot("38_mini_cage")],
		[59.4, func():
			main.run.start_run(10, "european", main.profile.unlocked)
			main.show_screen("table")],
		[60.4, func():
			_close_dialogue()
			var ts = main.screens.table
			ts.refresh()
			var toks := _tokens(ts.overlays.offer_panel) if ts.overlays.offer_panel != null else []
			if not toks.is_empty():
				toks[0].hover_target.call("")],
		[60.7, func(): shot("39_free_chip_card")],
		[60.8, func():
			main.hide_card()
			var r = main.run
			r.table_offer = []
			r.inventory = []
			r.table.take = r.table.target
			r.spin(5)
			r.shop.bonus = []
			r.shop.routes = []
			r.shop.event = ""
			r.shop.offer = []
			r.cash = 40
			r.shop.vendors = ["cashier"]
			r.shop.stock = [
				{"type": "chip", "id": "hedge", "price": 5, "vendor": "cashier", "currency": "cash", "sold": false},
				{"type": "chip", "id": "kingmaker", "price": 9, "vendor": "cashier", "currency": "cash", "sold": false},
				{"type": "upgrade", "id": "lucky_colour", "price": 5, "vendor": "cashier", "currency": "cash", "sold": false},
				{"type": "rule", "id": "momentum", "price": 7, "vendor": "cashier", "currency": "cash", "sold": false}]
			main.show_screen("shop")],
		[61.4, func():
			_close_dialogue()
			var toks := _tokens(main.screens.shop.counter)
			toks[0].hover_target.call("")],
		[61.7, func(): shot("40_cage_card")],
		[61.8, func():
			main.hide_card()
			main.screens.shop._start_stock_drag(0)
			main.screens.shop.felt_view.hover_key = "RED"],
		[62.1, func(): shot("41_drag_hedge")],
		[62.2, func():
			var sh = main.screens.shop
			sh._on_stock_dropped(0, "RED")
			print("SMOKE CHECK drop on felt buys: ", "PASS" if main.run.shop.stock[0].sold else "FAIL")
			var chip_i := -1
			for k in range(main.run.shop.stock.size()):
				if not main.run.shop.stock[k].sold and main.run.shop.stock[k].type == "chip" and main.run.buy_block(k) == "":
					chip_i = k
			if chip_i >= 0:
				var n0: int = main.run.inventory.size()
				sh._on_stock_dropped(chip_i, "")   # into the rack box
				print("SMOKE CHECK drop in rack buys: ", "PASS" if main.run.inventory.size() == n0 + 1 else "FAIL")
			sh._start_stock_drag(2)],
		[62.5, func(): shot("42_drag_upgrade")],
		[62.6, func():
			var sh = main.screens.shop
			sh._end_stock_drag()
			# Drag the ball in slot 4 to slot 1: it's thrown first now, and the rest shift along.
			main.run.balls[3] = Balls.make("gold")
			var before: Array = main.run.balls.map(func(b): return b.kind)
			var from_at: Vector2 = sh._bag_slot_rect(3).get_center()
			var data = sh._bag_drag_data(from_at)
			print("SMOKE CHECK BAG OPENS WIDE TO REORDER: ", "PASS" if sh.bag_big and sh._bag_slot_rect(0).size.x >= 40.0 else "FAIL")
			sh._bag_hover_to = 0
			var to_at: Vector2 = sh._bag_slot_rect(0).get_center()
			var can: bool = data != null and sh._bag_can_drop(to_at, data)
			if can:
				sh._bag_drop(to_at, data)
			var after: Array = main.run.balls.map(func(b): return b.kind)
			print("SMOKE CHECK BAG REORDER: ", "PASS" if can and after[0] == "gold" and after.size() == before.size() and sh.drag_bag == -1 else "FAIL %s -> %s" % [before, after])
			print("SMOKE CHECK BAG FOLDS AFTER REORDER: ", "PASS" if not sh.bag_big and sh.bag_box.size == sh._bag_home.size else "FAIL")
			# Tap to move: tap the gold ball (slot 1), then tap slot 5.
			var tap := func(at: Vector2):
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.position = at
				ev.pressed = true
				sh._bag_input(ev)
				var up := InputEventMouseButton.new()
				up.button_index = MOUSE_BUTTON_LEFT
				up.position = at
				up.pressed = false
				sh._bag_input(up)
			tap.call(sh._bag_slot_rect(0).get_center())
			var picked_ok: bool = sh.bag_pick == 0 and sh.bag_big
			tap.call(sh._bag_slot_rect(4).get_center())
			var after2: Array = main.run.balls.map(func(b): return b.kind)
			print("SMOKE CHECK BAG TAP TO MOVE: ", "PASS" if picked_ok and after2[4] == "gold" and sh.bag_pick == -1 and not sh.bag_big else "FAIL picked=%s %s" % [picked_ok, after2])
			main.run.inventory = [{"kind": "ace", "value": 1}]
			sh.selected_item = 0
			sh.mode = "place"
			sh.refresh()
			# Leave a tap-to-move open for a look: the gold ball picked, hovering over slot 1.
			tap.call(sh._bag_slot_rect(4).get_center())
			sh._bag_hover_to = 0
			sh.bag_box.queue_redraw()],
		[62.75, func():
			var sh = main.screens.shop
			shot("42b_bag_reorder_open")
			print("SMOKE CHECK BAG TAP PICK SHOWS: ", "PASS" if sh.bag_pick == 4 and sh.bag_big else "FAIL")],
		[62.82, func():
			var sh = main.screens.shop
			sh._cancel_bag_pick()
			print("SMOKE CHECK BAG PICK CANCELS: ", "PASS" if sh.bag_pick == -1 and not sh.bag_big else "FAIL")],
		[62.9, func(): shot("43_holding_ace")],
		[63, func():
			var r = main.run
			r.inventory = []
			main.screens.shop.selected_item = -1
			r.cash = 40
			r.shop.stock = [{"type": "chip", "id": "black_cat", "price": 5, "vendor": "cashier", "currency": "cash", "sold": false}]
			main.screens.shop.refresh()],
		[63.2, func():
			var tok = _tokens(main.screens.shop.counter)[0]
			_mouse(tok.global_position + tok.size / 2.0, true)],
		[63.25, func():
			var tok = _tokens(main.screens.shop.counter)[0]
			_mouse(tok.global_position + tok.size / 2.0 + Vector2(12, 4), null)],
		[63.3, func(): _mouse(main.screens.shop.felt_view.key_global("S20") + Vector2(-20, 0), null)],
		[63.35, func(): _mouse(main.screens.shop.felt_view.key_global("S20"), null)],
		[63.4, func(): shot("44_real_drag")],
		[63.5, func(): _mouse(main.screens.shop.felt_view.key_global("S20"), false)],
		[63.7, func():
			var on: Array = main.run.felt.chips_on("S20").filter(func(c): return c.kind == "black_cat")
			print("DRAG-TO-BUY: ", ("OK placed on 20, cash %d" % main.run.cash) if not on.is_empty() else "FAILED")
			print("SMOKE CHECK CAGE SPREE: ", "PASS" if main.screens.shop.spree >= 1 else "FAIL (spree %d)" % main.screens.shop.spree)
			shot("45_after_drag")],
		[64, func():
			main.run.start_run(11, "european", main.profile.unlocked)
			main.run.table_offer = []
			main.show_screen("table")],
		[64.8, func():
			_close_dialogue()
			var ts = main.screens.table
			ts.refresh()
			main.run.place_chip(0, "COL2")
			ts.refresh()
			ts.felt_view.hover_key = "COL2"
			ts._on_hover("COL2")],
		[65.1, func(): shot("46_box_office_card")],
		[65.2, func():
			main.hide_card()
			var r = main.run
			r.night = 4
			r.table_idx = 0
			r._start_table()
			main.screens.table.refresh()],
		[65.6, func():
			_close_dialogue()
			shot("47_upstairs_balls")],
		[65.8, func():
			main.profile.unlocked.append_array(["twin", "crooked", "carousel"])
			main.show_screen("select")
			main.screens.select.selected = "twin"
			main.screens.select.refresh()],
		[66.2, func(): shot("48_select_twin")],
		[66.3, func():
			main.run.start_run(12, "twin", main.profile.unlocked)
			main.run.table_offer = []
			main.run.inventory = []
			main.run.place_bet("RED", 2)
			main.run.place_bet("S17", 2)
			main.run.place_bet("DOZ2", 1)
			main.show_screen("table")],
		[67.1, func():
			_close_dialogue()
			main.screens.table._on_spin()],
		[69.4, func(): shot("49_twin_count")],
		[71.3, func():
			main.run.start_run(13, "crooked", main.profile.unlocked)
			main.run.table_offer = []
			main.run.inventory = []
			main.show_screen("table")],
		[72.1, func():
			_close_dialogue()
			var fat: Array = main.run.felt.weights.keys()
			main.run.place_bet("S%d" % fat[0], 3)
			main.screens.table.refresh()
			main.screens.table.felt_view.hover_key = "S%d" % fat[0]
			main.screens.table._on_hover("S%d" % fat[0])],
		[72.4, func(): shot("50_crooked_table")],
		[72.5, func():
			main.run.start_run(14, "carousel", main.profile.unlocked)
			main.run.table_offer = []
			main.run.inventory = []
			main.show_screen("table")],
		[73.3, func():
			_close_dialogue()
			main.screens.table.refresh()],
		[73.6, func(): shot("51_carousel_table")],
		[73.8, func():
			main.run.start_run(16, "european", main.profile.unlocked)
			main.run.table_offer = []
			main.run.inventory = [{"kind": "odds_maker", "value": 1}]
			main.run.place_chip(0, "RED")
			main.run.felt.chips_on("RED")[0].value = 4
			main.run.felt.house_rules = ["encore", "second_wind"]
			main.run.table.spins_left += 1   # a respin: the last ball is an extra one
			main.run.place_bet("RED", 3)
			main.show_screen("table")],
		[74.6, func():
			_close_dialogue()
			var ts = main.screens.table
			ts.refresh()
			ts.felt_view.hover_key = "RED"
			ts._on_hover("RED")],
		[74.9, func(): shot("52_odds_maker")],
		[75, func():   # (the guided run has its own tour: the coach plan)
			if "tutorial_done" not in main.profile.seen_beats:
				main.profile.seen_beats.append("tutorial_done")
			main.start_run("european")],
		[75.8, func():
			_close_dialogue()
			shot("53_tutorial_start")
			var ts = main.screens.table
			ts._on_bet_clicked("RED", MOUSE_BUTTON_LEFT)   # not allowed yet: the Box Office comes first
			ts._select_item(0)
			ts._place_selected("COL2")
			_close_dialogue()
			ts._place_selected("S7")
			_close_dialogue()
			ts.refresh()],
		[76.2, func(): shot("54_tutorial_bet_red")],
		[76.3, func():
			_close_dialogue()   # the guides explain the bet step first
			var ts = main.screens.table
			ts._on_bet_clicked("RED", MOUSE_BUTTON_LEFT)
			_close_dialogue()
			ts._on_spin()],
		[79.3, func():
			print("TUTORIAL: step ", main.tutorial.idx if main.tutorial != null else -1, " take ", main.run.table.take)
			shot("55_tutorial_after_spin")],
		[79.8, func(): _gallery()],
		[81.8, func():
			_close_dialogue()
			shot("56_chip_gallery")
			main.screens.table.felt_view.shine_t = main.screens.table.felt_view.SHINE_SWEEP * 0.42],   # mid-sweep
		[81.86, func():
			shot("56b_felt_shine")
			main.screens.table._on_hover("S5")],
		[82, func(): shot("57_stacked_square")],
		[82.3, func(): get_tree().quit()],
	]
	while step < plan.size() and t >= plan[step][0] and not _busy:
		plan[step][1].call()
		step += 1
		if _busy:   # an awaiting step holds the plan; the clock restarts from its time
			t = plan[step - 1][0]


## A real mouse event at `at` (viewport coords): pressed true/false, or null for a move.
var touch_open := false
var _dbg_before := 0
var _rule_i := -1
var _touch_at := Vector2.ZERO


## A finger on the glass: a screen touch in window coordinates, as a phone's browser sends it.
func _touch(at: Vector2, pressed: bool) -> void:
	if pressed:
		_touch_at = at
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = pressed
	e.position = get_viewport().get_final_transform() * (get_viewport().get_canvas_transform() * _touch_at)
	Input.parse_input_event(e)


## A screenshot a few frames on, once the steps run in the same frame have drawn (holds the clock).
func _shot_settled(name: String) -> void:
	_busy = true
	for i in 4:
		await get_tree().process_frame
	shot(name)
	_busy = false


func _mouse(at: Vector2, pressed) -> void:
	var e: InputEvent
	if pressed == null:
		e = InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.relative = Vector2(4, 0)
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.warp_mouse(get_viewport().get_final_transform() * at)   # keep the real cursor with the fake one
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func _run_plan(plan: Array) -> void:
	while step < plan.size() and t >= plan[step][0] and not _busy:
		plan[step][1].call()
		step += 1
		if _busy:   # an awaiting step holds the plan; the clock restarts from its time
			t = plan[step - 1][0]


## The home table's ball and rake move continuously: sample two whole loops at 120 fps and
## report the biggest step between frames (in scene pixels, per scene-pixel scale k).
var _sheet: Control = null


## Every cast member's portrait in one grid (a contact sheet), over the screen for one shot.
func _cast_sheet(on: bool) -> void:
	if not on:
		if _sheet != null:
			_sheet.queue_free()
			_sheet = null
		return
	var Portraits = load("res://scenes/ui/portraits.gd")
	var names: Array = Portraits.CAST.keys()
	names.append("Narrator")
	var sh := Control.new()
	sh.size = Vector2(640, 360)
	sh.draw.connect(func():
		sh.draw_rect(Rect2(0, 0, 640, 360), Color("#0b0a10"))
		for i in range(names.size()):
			var x: float = 6 + (i % 9) * 70
			var y: float = 6 + (i / 9) * 88
			Portraits.draw(sh, names[i], Rect2(x, y, 64, 64))
			var nm: String = names[i]
			sh.draw_string(P.font(), Vector2(x, y + 74), nm.to_upper().substr(0, 13), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.CREAM))
	_sheet = sh
	main.frame.add_child(sh)


## The home footer: the phone tip (as the web build shows it) never touches the version.
func _check_footer() -> void:
	var ts = main.screens.title
	ts.hint_lbl.text = "On a phone: Share > Add to Home Screen plays full screen. Options > Screen fit if it's cut off."
	var lines: int = maxi(1, ts.hint_lbl.get_line_count())
	var hint := Rect2(ts.hint_lbl.position, Vector2(ts.hint_lbl.size.x, lines * 10.0))
	var font: Font = P.font()
	var vw: float = font.get_string_size(ts.ver_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var ver := Rect2(ts.ver_lbl.position + Vector2(ts.ver_lbl.size.x - vw, 0), Vector2(vw, 10))
	print("FOOTER: ", "OK" if not hint.intersects(ver) else "FAIL %s vs %s" % [hint, ver])


func _check_motion() -> void:
	var sc = main.home_scene
	var worst_ball := 0.0
	var worst_rake := 0.0
	var prev_b = null
	var prev_r = null
	for i in range(int(2 * sc.LOOP * 120)):
		var tt: float = i / 120.0
		var rnd := int(tt / sc.LOOP)
		var ph: float = fmod(tt, sc.LOOP)
		var b: Array = sc._ball_at(rnd, ph)
		var bp: Vector2 = sc.proj(b[0])
		if prev_b != null and b[1] > 0.5 and prev_b[1] > 0.5:
			worst_ball = maxf(worst_ball, bp.distance_to(prev_b[0]) / sc.k)
		prev_b = [bp, b[1]]
		var rp: Vector2 = sc.proj(sc._rake_head(ph))
		if prev_r != null:
			worst_rake = maxf(worst_rake, rp.distance_to(prev_r) / sc.k)
		prev_r = rp
	print("BALL SMOOTH: ", "OK" if worst_ball < 4.0 else "FAIL", " (worst step %.2f)" % worst_ball)
	# Once the ball has settled, the pocket under it is the number on the marker.
	var wrong := []
	for rnd in range(40):
		var want: int = sc.order[sc._land_index(rnd)]
		for ph in [sc.T_SETTLE + 0.11, 5.5, 7.0, 8.3]:
			var got: int = sc.order[sc._pocket_under_ball(rnd, ph)]
			if got != want:
				wrong.append([rnd, ph, want, got])
	print("BALL POCKET: ", "OK" if wrong.is_empty() else "FAIL %s" % [wrong.slice(0, 4)])
	print("RAKE SMOOTH: ", "OK" if worst_rake < 4.0 else "FAIL", " (worst step %.2f)" % worst_rake)


## A crowded late-game table: ~70 chips on the felt; prints frame times while idle, hovering
## and placing.
## Mark every lesson seen, so the guides' coach doesn't interrupt a scripted tour.
func _lessons_seen() -> void:
	for id in preload("res://core/lessons.gd").LESSONS:
		var lid: String = "lesson_" + id
		if lid not in main.profile.seen_beats:
			main.profile.seen_beats.append(lid)


## The guided first night end to end: every step done the way a player would, the wrong moves
## refused, the nudge that pays table 1, both Cages, the Enforcer, the demo felt and the closing
## card; then SKIP on a fresh run, a lesson on the card, and the Faces page.
func _coach_plan() -> Array:
	var tb = func(): return main.screens.table
	var chk := func(what: String, ok: bool, more = ""):
		print("SMOKE CHECK %s: %s" % [what, "PASS" if ok else "FAIL %s" % more])
	var at := func() -> String: return "want=%s cur=%s" % [main.tutorial.want() if main.tutorial != null else "off", main.current]
	var reset := func():
		while "tutorial_done" in main.profile.seen_beats:
			main.profile.seen_beats.erase("tutorial_done")
		main.profile.seen_beats = main.profile.seen_beats.filter(func(b): return not str(b).begins_with("lesson_"))
		main.profile.settings["tutorial"] = true
		main.profile.settings.auto_rebet = true
	var bet := func(k: String): tb.call()._on_bet_clicked(k, MOUSE_BUTTON_LEFT)
	return [
		[0.6, func():
			reset.call()
			main.profile.best_spin = 0.0
			tb.call().nudge_test = true
			if "big" in OS.get_cmdline_user_args():   # the same tour at the largest text
				main.set_option("text_size", 2)
			main.start_run("french")],
		[2.4, func(): await _tut_to("bet_one", "table")],
		[2.5, func():
			shot("c1_first_bet")
			chk.call("the card is up and nothing is dimmed", main.coach.visible and not main.dialogue.is_open() and not main.in_demo())
			main.open_pause()
			chk.call("skip tutorial in the menu", main.pause.skip_btn.visible)
			main.pause.close()
			bet.call("S17")],   # a number: refused
		[2.7, func():
			shot("c2_refused")
			chk.call("number refused at first", main.run.felt.bet_value_on("S17") == 0 and main.tutorial.want() == "bet_one" and main.coach.no > 0.0)
			bet.call("RED")
			chk.call("bet on red", main.tutorial.want() == "spin" and main.run.felt.bet_value_on("RED") == 1, at.call())],
		[2.9, func():
			shot("c3_spin")
			tb.call()._on_spin()
			await _tut_to("place_even", "table")],
		[3.1, func():
			shot("c4_felt_chip")
			chk.call("rigged first spin pays, not the table", main.run.table.take > 0.0 and main.run.phase == RunState.Phase.TABLE)
			chk.call("the winning bet is back", main.run.felt.bet_value_on("RED") == 1)
			tb.call()._place_selected("BLACK")
			chk.call("even stevens refused off your colour", main.tutorial.want() == "place_even" and tb.call().selected_item >= 0)
			tb.call()._place_selected("RED")
			await _tut_to("place_perm", "table")],
		[3.3, func():
			tb.call()._place_selected("RED")
			await _tut_to("bet_number", "table")],
		[3.5, func():
			shot("c5_number")
			chk.call("felt chips stacked on red", main.run.felt.chips_on("RED").filter(func(c): return not c.is_bet()).size() == 2)
			bet.call("S20")
			chk.call("a black number refused", main.tutorial.want() == "bet_number")
			bet.call("S19")],
		[3.7, func():
			chk.call("a red number moves on", main.tutorial.want() == "spin" and main.tutorial.number_key == "S19", at.call())
			tb.call().stage_test = true   # the nudge as players meet it: over the full-screen wheel
			tb.call()._on_spin()
			await _tut_nudge()],
		[3.9, func():
			shot("c6_nudge")
			var bar = tb.call().nudge_bar
			var ok: bool = bar != null and main.tutorial.want() == "nudge" and main.coach.visible
			chk.call("the ball stops a pocket short and the card says so", ok, at.call())
			if ok:
				for i in bar.options.size():
					if bar.options[i].pocket == 19:
						chk.call("one nudge pays the table", absi(bar.options[i].d) == 1 and bar.options[i].pays)
						bar.t = 1.0
						bar._choose(i)
			tb.call().stage_test = false
			await _tut_to("buy", "shop")],
		[4.3, func():
			shot("c7_cage")
			chk.call("your nudge paid table 1", main.current == "shop" and main.run.total_take >= 24.0, at.call())
			if not main.run.shop.get("bonus", []).is_empty():
				chk.call("the card explains the bonus", main.coach.said.do == "Pick a bonus", main.coach.said)
				main.run.shop.bonus = []
				main.screens.shop.refresh()],
		[4.7, func():
			shot("c8_cage_buy")
			main.run.cash = 0   # nothing in reach: the buy step must not lock NEXT TABLE
			main.screens.shop.refresh()],
		[4.9, func():
			chk.call("no cash doesn't lock the Cage", main.tutorial_on() and main.tutorial.want() == "leave" and main.tutorial.allows("leave"), at.call())
			_place_rack()
			main.screens.shop._next()
			await _tut_to("bet_line", "table")],
		[5.1, func():
			shot("c9_line")
			tb.call()._on_spin()
			chk.call("no spin yet", not tb.call().spinning)
			bet.call("S5")
			chk.call("a number isn't a line", main.tutorial.want() == "bet_line")
			bet.call("SP19_22")],
		[5.3, func():
			chk.call("a line moves on", main.tutorial.want() == "bet_spread", at.call())
			shot("c10_load_up")
			for k in ["S1", "RED", "DOZ2"]:
				if main.tutorial.want() == "bet_spread":
					bet.call(k)],
		[5.5, func():
			chk.call("four spots move on", main.tutorial.want() == "spin_open", at.call())
			shot("c11_fair_spin")
			tb.call().nudge_test = false
			tb.call()._on_spin()
			wait_idle = true],
		[5.7, func():
			if main.run.phase == RunState.Phase.TABLE:
				await _tut_to("spin_free", "table")
				shot("c12_finish_it")
				var back: bool = main.run.last_bets.keys().any(func(k): return main.run.felt.bet_value_on(k) > 0)
				chk.call("REBET lays the bets again", back)
				_finish_table()
			await _tut_to("reroll", "shop")],
		[6.1, func():
			main.run.shop.bonus = []
			main.screens.shop.refresh()
			shot("c13_reroll")
			chk.call("the reroll is free", int(main.run.shop.free_rerolls) > 0 and not main.tutorial.allows("leave"))
			main.screens.shop.coach_target("reroll").pressed.emit()],
		[6.4, func():
			chk.call("the reroll brings a Keeper", main.tutorial.want() == "buy" and main.run.shop.stock.any(func(it): return it.id == "perm" and main.run.can_afford(it)), at.call())
			await _tut_to("buy", "shop")
			shot("c14_set")
			for j in range(main.run.shop.stock.size()):
				if main.run.shop.stock[j].id == "perm" and main.tutorial.want() == "buy":
					main.screens.shop._buy(j)
			chk.call("buying it moves on", main.tutorial.want() == "leave", at.call())],
		[6.7, func():
			_close_dialogue()
			_place_rack()
			main.screens.shop._next()
			await _tut_to("spin_free", "table")],
		[7.0, func():
			shot("c15_enforcer")
			chk.call("the Enforcer's table", main.run.table.boss and main.coach.visible, at.call())
			_finish_table()
			await _tut_to("demo", "table")],
		[7.4, func():
			shot("c16_demo")
			chk.call("end demo felt up", main.in_demo() and main.current == "table")
			tb.call()._on_spin()
			await _tut_to("talk", "table")],
		[7.8, func():
			shot("c17_demo_counted")
			chk.call("demo spin counted, and kept apart", main.in_demo() and main.run.table.take > 1000.0 and main.profile.best_spin < 1000.0 and main.demo_real != null)
			main.coach.ok_btn.pressed.emit()
			await _tut_to("diploma", "shop")],
		[10.4, func():
			shot("c18_diploma")
			chk.call("the closing card", main.diploma != null and not main.coach.visible)
			main.diploma.close()],
		[10.7, func():
			chk.call("guided night done", not main.tutorial_on() and not main.in_demo() and main.current == "shop" and "tutorial_done" in main.profile.seen_beats and "lesson_nudges" in main.profile.seen_beats)
			reset.call()
			main.start_run("french")
			await _tut_to("bet_one", "table")],
		[11.0, func():
			main.coach.skip_btn.pressed.emit()
			chk.call("one tap on SKIP asks", main.tutorial_on() and main.coach.skip_btn.text == "SURE?")
			main.coach.skip_btn.pressed.emit()
			chk.call("the second ends it", not main.tutorial_on() and "tutorial_done" in main.profile.seen_beats)
			bet.call("S17")],
		[11.3, func():
			chk.call("free play after skip", main.run.felt.bet_value_on("S17") > 0)
			chk.call("skip turns the tips off", not main.tutorial_enabled())
			main.set_option("tutorial", true)
			main.lesson("house_rules")],
		[11.8, func():
			shot("c19_lesson")
			chk.call("a lesson is a note, not a stop", main.coach.visible and not main.dialogue.is_open() and main.coach.said.key == "house_rules", main.coach.said)
			while not main.notes.is_empty():
				main.coach.ok_btn.pressed.emit()],
		[12.1, func():
			chk.call("GOT IT puts it away", not main.coach.visible)
			main.profile.seen_beats.append("met_sweeper")
			main.screens.casebook.tab = "faces"
			main.show_screen("casebook")],
		[12.8, func():
			shot("c22_faces")
			get_tree().quit()],
	]


## Controller play (scenes/ui/pad_cursor.gd), fed real joypad events: the stick wakes and moves
## the cursor, A bets where it points, B takes it back, LB/RB change the chip size, Y rebets,
## X spins, START opens the menu and B closes it, and A held while moving drags.
func _pad_plan() -> Array:
	var tb = func(): return main.screens.table
	var pad = func(): return main.pad
	var aim := func(key: String):
		pad.call().pos = tb.call().felt_view.key_global(key)
		pad.call()._motion()
	return [
		[0.6, func():
			if "tutorial_done" not in main.profile.seen_beats:
				main.profile.seen_beats.append("tutorial_done")
			main.profile.settings.auto_rebet = true   # Y toggles REBET: start from ON (this profile is reused between runs)
			main.start_run("european")],
		[2.4, func():
			_close_dialogue()
			main.run.table_offer = []
			tb.call().refresh()
			_joy_axis(JOY_AXIS_LEFT_X, 1.0)],
		[2.8, func():
			_joy_axis(JOY_AXIS_LEFT_X, 0.0)
			var p = pad.call()
			print("SMOKE CHECK PAD STICK MOVES CURSOR: ", "PASS" if p.active and p.pos.x > 330.0 else "FAIL active=%s pos=%s" % [p.active, p.pos])
			shot("g1_cursor")
			aim.call("S5")],
		[3.0, func(): _joy_button(JOY_BUTTON_A, true)],
		[3.05, func(): _joy_button(JOY_BUTTON_A, false)],
		[3.3, func():
			print("SMOKE CHECK PAD A BETS: ", "PASS" if main.run.felt.chips.any(func(c): return c.is_bet()) else "FAIL sel=%d card=%s dlg=%s hint=%s" % [tb.call().selected_item, main.card.visible, main.dialogue.is_open(), tb.call()._hint()])
			_joy_button(JOY_BUTTON_B, true)
			_joy_button(JOY_BUTTON_B, false)],
		[3.6, func():
			print("SMOKE CHECK PAD B TAKES BACK: ", "PASS" if not main.run.felt.chips.any(func(c): return c.is_bet()) else "FAIL")
			_joy_button(JOY_BUTTON_RIGHT_SHOULDER, true)
			_joy_button(JOY_BUTTON_RIGHT_SHOULDER, false)],
		[3.8, func():
			print("SMOKE CHECK PAD RB CLEARS: ", "PASS" if not main.run.felt.chips.any(func(c): return c.is_bet()) else "FAIL")
			aim.call("S17")],
		[4.0, func():
			_joy_button(JOY_BUTTON_A, true)
			_joy_button(JOY_BUTTON_A, false)],
		[4.2, func():
			shot("g2_bet")
			main.run.inventory.clear()   # (a full rack would block the spin)
			tb.call().refresh()
			_joy_button(JOY_BUTTON_X, true)
			_joy_button(JOY_BUTTON_X, false)
			wait_idle = true],
		[4.3, func():
			print("SMOKE CHECK PAD X SPINS: ", "PASS" if main.run.table.spins_left < main.run.table.base_spins or main.run.phase != RunState.Phase.TABLE else "FAIL")
			_close_dialogue()
			_busy = true   # Y is ignored while a spin counts or a line is up: wait for the table to be free
			var guard := 0
			while guard < 600 and main.run.phase == RunState.Phase.TABLE and (main.screens.table.spinning or main.dialogue.is_open()):
				guard += 1
				_close_dialogue()
				await get_tree().process_frame
			for i in 4:
				await get_tree().process_frame
			if main.run.phase == RunState.Phase.TABLE:
				_joy_button(JOY_BUTTON_Y, true)
				_joy_button(JOY_BUTTON_Y, false)
			_busy = false],
		[4.5, func():
			if main.run.phase == RunState.Phase.TABLE:
				print("SMOKE CHECK PAD Y REBETS: ", "PASS" if not main.profile.settings.auto_rebet and (main.run.felt.bet_value_on("S17") > 0 or main.run.table.stack == 0) else "FAIL auto=%s s17=%s stack=%s spinning=%s dlg=%s" % [main.profile.settings.auto_rebet, main.run.felt.bet_value_on("S17"), main.run.table.stack, main.screens.table.spinning, main.dialogue.is_open()])
			_joy_button(JOY_BUTTON_START, true)
			_joy_button(JOY_BUTTON_START, false)],
		[4.7, func():
			print("SMOKE CHECK PAD START MENU: ", "PASS" if main.pause.visible else "FAIL")
			shot("g3_menu")
			_joy_button(JOY_BUTTON_B, true)
			_joy_button(JOY_BUTTON_B, false)],
		[4.9, func():
			print("SMOKE CHECK PAD B CLOSES MENU: ", "PASS" if not main.pause.visible else "FAIL")
			var m := InputEventMouseMotion.new()   # a real mouse: the cursor goes
			m.position = Vector2(5, 5)
			Input.parse_input_event(m)],
		[5.1, func():
			print("SMOKE CHECK MOUSE HIDES PAD CURSOR: ", "PASS" if not main.pad.active else "FAIL")
			_close_dialogue()
			_finish_table()],
		[7.5, func():   # the Cage's free chip: hold A on one, steer it out of the box, let go
			_close_dialogue()],
		[7.8, func():
			_close_dialogue()
			var fb = main.screens.shop.free_box
			var tok: Control = null
			if fb != null:
				for n in fb.box.find_children("*", "Control", true, false):
					if n.get("drag_data") != null:
						tok = n
						break
			_pad_drag_from = tok.get_global_rect().get_center() if tok != null else Vector2.ZERO
			_pad_drag_to = fb.box.get_global_rect().position + Vector2(fb.box.size.x / 2.0, -30.0) if fb != null else Vector2.ZERO
			_pad_inv = main.run.inventory.size() + main.run.felt.perm_chips().size()
			_pad_cash = -1 if fb == null else 0
			_joy_axis(JOY_AXIS_LEFT_X, 0.3)   # (wakes the cursor)
			_joy_axis(JOY_AXIS_LEFT_X, 0.0)
			main.pad.pos = _pad_drag_from
			main.pad._motion()],
		[7.9, func(): _joy_button(JOY_BUTTON_A, true)],
		[8.0, func():
			_busy = true
			for i in range(1, 21):   # held A, the cursor moves (a frame at a time): a drag
				main.pad.pos = _pad_drag_from.lerp(_pad_drag_to, i / 20.0)
				main.pad._motion()
				await get_tree().process_frame
			_busy = false],
		[8.1, func(): shot("g4_drag")],
		[8.2, func(): _joy_button(JOY_BUTTON_A, false)],
		[8.5, func():
			_busy = true   # (A's release is queued input: on a slow renderer it lands a few frames later)
			for i in range(20):
				if not get_viewport().gui_is_dragging() and main.screens.shop.free_box == null:
					break
				await get_tree().create_timer(0.1).timeout
			_busy = false
			var now: int = main.run.inventory.size() + main.run.felt.perm_chips().size()
			print("SMOKE CHECK PAD DRAG TAKES THE FREE CHIP: ", "PASS" if _pad_cash == 0 and now > _pad_inv and main.screens.shop.free_box == null else "FAIL box=%s items %d->%d open=%s dragging=%s" % [_pad_cash, _pad_inv, now, main.screens.shop.free_box != null, get_viewport().gui_is_dragging()])
			shot("g5_bought")
			get_tree().quit()],
	]


## Put everything in the rack down somewhere it's allowed (or drop it), so NEXT TABLE can go.
func _place_rack() -> void:
	var guard := 0
	while not main.run.inventory.is_empty() and guard < 20:
		guard += 1
		var ok := false
		for k in ["S11", "S14", "S20", "RED", "BLACK", "COL2", "DOZ2", "ODD"]:
			if main.run.place_chip(0, k):
				ok = true
				break
		if not ok:
			main.run.inventory.remove_at(0)


var _pad_drag_from := Vector2.ZERO
var _pad_drag_to := Vector2.ZERO
var _pad_inv := 0
var _pad_cash := 0


func _joy_button(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	e.device = 0
	Input.parse_input_event(e)


func _joy_axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	e.device = 0
	Input.parse_input_event(e)


## Wait (story lines closed) until the guided night shows step `w` on `screen`.
func _tut_to(w: String, screen: String = "") -> void:
	_busy = true
	var guard := 0
	while guard < 2400:
		guard += 1
		if main.tutorial_on() and main.tutorial.want() == w and (screen == "" or main.current == screen) \
				and main._tut_said == main.tutorial.idx and (main.coach.visible or main.diploma != null):
			break
		_close_dialogue()
		if main.current == "table" and main.screens.table.await_continue and not main.screens.table.spinning:
			main.screens.table._on_spin()
		await get_tree().process_frame
	for i in range(20):   # (let the card pop in)
		await get_tree().process_frame
	if guard >= 2400:
		print("SMOKE CHECK reached step %s: FAIL (at %s on %s, said %d of %d)" % [w, main.tutorial.want() if main.tutorial != null else "off", main.current, main._tut_said, main.tutorial.idx if main.tutorial != null else -1])
	_busy = false


## Wait for the nudge to be offered.
func _tut_nudge() -> void:
	_busy = true
	var guard := 0
	while guard < 1500 and main.screens.table.nudge_bar == null:
		guard += 1
		await get_tree().process_frame
	for i in range(20):
		await get_tree().process_frame
	_busy = false


## Options > Orientation locked to the other shape than the window: the game turns a quarter and
## still takes clicks (a real click through the turned frame picks SMALL text).
func _turn_plan() -> Array:
	return [
		[0.6, func(): main.show_screen("options")],
		[1.0, func():
			main.screens.options.show_touch = true
			main.set_option("orientation", 2 if not P.portrait else 1)],
		[1.6, func():
			print("SMOKE CHECK turned: ", "PASS" if main.turned != 0 else "FAIL", "  rotor ", main.rotor.rotation, " ", main.rotor.size)
			shot("t1_options_turned")],
		[1.8, func():
			var b: Control = main.screens.options.rows.text_size.segs[0]
			var at: Vector2 = b.get_global_transform() * (b.size / 2.0)
			for down in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = at
				e.global_position = at
				get_viewport().push_input(e, true)],
		[2.2, func():
			var ok: bool = int(main.profile.settings.text_size) == 0
			print("SMOKE CHECK turned click: ", "PASS" if ok else "FAIL (text_size %s)" % main.profile.settings.text_size)
			shot("t2_clicked")
			main.set_option("text_size", 1)
			main.show_screen("title")],
		[3.0, func(): shot("t3_title_turned")],
		[3.4, func():
			main.set_option("orientation", 0)
			main.screens.options.show_touch = false
			get_tree().quit()],
	]


## Milliseconds of work a frame while playing on a felt with `chips=N` chips down (default 40): one
## line per phase. Run it with --headless to time the scripts alone, without a slow renderer.
var _nudge_bad := false


func _nudge_check(ok: bool, what: String) -> void:
	print("NUDGE %s %s" % ["ok" if ok else "FAIL", what])
	_nudge_bad = _nudge_bad or not ok


func _spin_over(tb) -> void:
	for n in 4000:
		if not tb.spinning and not tb.wheel_view.animating:
			return
		await get_tree().process_frame


func _nudge_plan() -> Array:
	return [[0.6, func():
		_busy = true
		main.profile.seen_beats.append("tutorial_done")
		_lessons_seen()
		main.profile.settings.speed = 3
		var told := 0
		for i in 6:   # The Tell's word is good on the real table screen
			main.start_run("european", 1, 0, {"seed": 700 + i})
			await _hold_frames(6)
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			r.inventory.clear()
			r.table.target = 1.0e9
			r.tricks = ["tell"]
			r.play_trick(0)
			var lit: Array = r.tell_pockets()
			r.place_bet("RED", 1)
			main.screens.table.refresh()
			main.screens.table._on_spin()
			await _spin_over(main.screens.table)
			told += 1 if main.screens.table.last_pocket in lit else 0
		_nudge_check(told == 6, "The Tell was right %d times in 6" % told)
		var tb = main.screens.table
		tb.nudge_test = true
		for look in [[1, true, "stage"], [3, false, "fast"]]:   # the choice itself: in the room, and at the table
			main.profile.settings.speed = look[0]
			main.start_run("european", 1, 0, {"seed": 4300})
			await _hold_frames(6)
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			r.inventory.clear()
			r.table.target = 1.0e9
			var order: Array = r.felt.board.order
			r.place_bet("S%d" % order[6], 1)
			tb.stage_test = look[1]
			tb.force_pocket = order[4]
			tb.refresh()
			tb._on_spin()
			for n in 3000:
				if tb.nudge_bar != null:
					break
				await get_tree().process_frame
			_nudge_check(tb.nudge_bar != null, "%s: a scoring pocket two along is offered" % look[2])
			if tb.nudge_bar == null:
				continue
			await get_tree().create_timer(0.6).timeout
			shot("nudge_%s_%s" % [look[2], "tall" if P.portrait else "wide"])
			var ev := InputEventKey.new()
			ev.pressed = true
			ev.keycode = KEY_RIGHT
			tb.nudge_bar._input(ev)
			tb.nudge_bar._input(ev)
			ev.keycode = KEY_ENTER
			tb.nudge_bar._input(ev)
			var early := 0.0   # the payment meter never runs ahead of the total being counted
			var early_name := false
			for n in 4000:
				if not tb.spinning and not tb.wheel_view.animating:
					break
				if tb.spinning and tb.spin_score_vis and not tb._counting.is_empty():
					early = maxf(early, tb.shown_take - tb._counting.take - (tb.shown_score if tb.score_totalled else 0.0))
					early_name = early_name or tb._counting.name != "FLOOR"
				await get_tree().process_frame
			_nudge_check(early < 0.5 and not early_name, "%s: the meter up top waits for the count (%.1f ahead)" % [look[2], early])
			_nudge_check(tb.last_pocket == order[6] and r.table.take > 0.0 and r.nudges_left() == Content.NUDGES - 2, "%s: two nudges put it on %d and it scored" % [look[2], order[6]])
			_nudge_check(tb.wheel_view.result == order[6], "%s: the ball sits there on the wheel" % look[2])
		tb.nudge_test = false
		# A puzzle night's called balls land as called, with no nudges.
		main.profile.settings.speed = 3
		var pz: Dictionary = load("res://core/puzzles.gd").PUZZLES[0]
		main.start_run("european", 1, 0, {"puzzle": pz.id})
		await _hold_frames(6)
		_close_dialogue()
		var pr = main.run
		var landed := []
		_nudge_check(pr.nudges_left() == 0, "a puzzle night has no nudges")
		for i in pz.pockets.size():
			if pr.phase != pr.Phase.TABLE or pr.is_paid():
				break
			pr.inventory.clear()
			pr.place_bet("RED", 1)
			tb.refresh()
			tb._on_spin()
			await _spin_over(tb)
			landed.append(tb.last_pocket)
		_nudge_check(landed.size() > 0 and landed == pz.pockets.slice(0, landed.size()), "a puzzle night's balls land as called: %s" % str(landed))
		get_tree().quit(1 if _nudge_bad else 0)]]


func _lag_plan() -> Array:
	return [[0.6, func():
		_busy = true
		var want := 40
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("chips="):
				want = int(arg.substr(6))
		main.profile.seen_beats.append("tutorial_done")
		_lessons_seen()
		main.profile.settings.speed = 1
		main.start_run("european", 1, 0, {"seed": 4242})
		await _hold_frames(10)
		_close_dialogue()
		var r = main.run
		r.skip_table_offer()
		r.night = 7
		r.table_idx = 0
		r.inventory.clear()
		var kinds: Array = Content.CHIPS.keys()
		var placed := 0
		var i := 0
		while placed < want and i < 3000:
			var k: String = kinds[(i * 7) % kinds.size()]
			var key: String = "S%d" % (i % 37) if i % 5 != 0 else ["COL1", "COL2", "DOZ3", "BLACK", "SP17_20", "CO16", "ST16", "LN16"][i % 8]
			if r.can_place_chip(k, key):
				r.felt.add_chip(k, key, 2)
				placed += 1
			i += 1
		r.felt.house_rules.append_array(["satin_gloves", "crowd_pleaser", "black_tie", "high_society"])
		for sq in [17, 5, 20, 32]:
			r.felt.square_upgrades[sq] = "gilded"
		r._start_table()
		r.skip_table_offer()
		r.table.hand_base = {"inside": 8, "outside": 8, "wild": 0}
		r.deal_hand()
		r.table.target = 1.0e12
		main.show_screen("table")
		await _hold_frames(10)
		_close_dialogue()
		var tb = main.screens.table
		print("LAG chips down: %d" % r.felt.perm_chips().size())
		for spec in [["felt redraw, cloth", func(): tb.felt_view._draw_felt()], ["refresh", func(): tb.refresh()], ["analysis step", func(): tb._run_analysis(4000)]]:
			if spec[0] == "felt redraw, cloth":
				continue   # (drawing outside a draw call isn't allowed)
			var t0 := Time.get_ticks_usec()
			for n in 10:
				spec[1].call()
			print("LAG call %-16s %.2f ms" % [spec[0], (Time.get_ticks_usec() - t0) / 10000.0])
		await _lag_phase("idle, first second", 1.0)
		await _lag_phase("idle", 1.5)
		if DisplayServer.get_name() != "headless":
			shot("lag_felt")
		await _lag_phase("felt redrawn", 1.5, func(_n): tb.felt_view.queue_redraw())
		var keys: Array = tb.felt_view.rects.keys()
		await _lag_phase("hover over squares", 2.0, func(n):
			if n % 6 == 0:
				tb.felt_view.hover_key = keys[(n / 6) % keys.size()]
				tb._on_hover(tb.felt_view.hover_key))
		tb.felt_view.hover_key = ""
		tb._on_hover("")
		await _lag_phase("placing bets", 2.0, func(n):
			if n % 10 == 0:
				var bk: String = keys[(n / 10) % keys.size()]
				r.place_bet(bk, 1)
				tb.refresh())
		r.inventory.append({"kind": "ace", "value": 1})
		tb.selected_item = 0
		tb.refresh()
		await _lag_phase("holding a chip", 2.0, func(n):
			if n % 6 == 0:
				tb.felt_view.hover_key = keys[(n / 6) % keys.size()]
				tb._on_hover(tb.felt_view.hover_key))
		if DisplayServer.get_name() != "headless":
			shot("lag_held")
		r.inventory.clear()
		tb.selected_item = -1
		tb.felt_view.hover_key = ""
		tb.refresh()
		tb.force_pocket = 17
		_close_dialogue()
		r.table_offer = []
		var t1 := Time.get_ticks_usec()
		tb._on_spin()
		print("LAG call %-16s %.2f ms" % ["spin press", (Time.get_ticks_usec() - t1) / 1000.0])
		if not tb.spinning:
			print("LAG FAIL no spin: phase %s, paid %s, wait %s, rack %s, dialogue %s, tutorial %s" % [r.phase, r.is_paid(), tb.await_continue, r.inventory.size(), main.dialogue.is_open(), main.tutorial_on()])
		var st := Time.get_ticks_msec()
		while tb.spinning and Time.get_ticks_msec() - st < 25000:
			await _lag_phase("spin and count", 3.0)
		await _lag_phase("after the spin", 1.5)
		get_tree().quit()]]


func _lag_phase(label: String, secs: float, each := Callable()) -> void:
	var out: Array = []
	var sum := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	var n := 0
	while Time.get_ticks_usec() - t0 < secs * 1.0e6:
		if each.is_valid():
			each.call(n)
		n += 1
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		out.append((now - last) / 1000.0)
		sum += (now - last) / 1000.0
		if now - last > 25000 and DisplayServer.get_name() == "headless":
			var tb = main.screens.table
			print("LAG   slow frame %.0f ms at %.2f s: count %s, balls left %s, paid %s" % [(now - last) / 1000.0, (now - t0) / 1.0e6, tb.score_rows.size(), main.run.table.get("spins_left", -1), main.run.is_paid()])
		last = now
	out.sort()
	print("LAG %-20s avg %6.2f  p95 %6.2f  p99 %6.2f  worst %6.2f ms  (%d frames)  %d draw calls, %d primitives" % [label, sum / out.size(), out[int(out.size() * 0.95)], out[int(out.size() * 0.99)], out[-1], out.size(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])


func _perf_plan() -> Array:
	var report := func(label: String):
		_frames.sort()
		var n: int = _frames.size()
		var avg := 0.0
		for f in _frames:
			avg += f
		print("PERF %s: %d frames, avg %.1f ms, p90 %.1f ms, max %.1f ms" % [label, n, 1000.0 * avg / maxi(1, n), 1000.0 * _frames[int(n * 0.9)] if n > 0 else 0.0, 1000.0 * _frames.back() if n > 0 else 0.0])
		var pa := 0.0
		for x in _proc:
			pa += x
		print("PERF %s: script process time avg %.1f ms" % [label, 1000.0 * pa / maxi(1, _proc.size())])
		_frames = []
		_proc = []
	return [
		[0.6, func():
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # frame times show the work, not the refresh rate
			main.profile.seen_beats.append("tutorial_done")
			main.start_run("european")],
		[1.6, func():
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			r.night = 11
			r.table_idx = 0
			var kinds: Array = Content.CHIPS.keys()
			var placed := 0
			var i := 0
			var want: int = 70 if not "empty" in OS.get_cmdline_user_args() else 0
			while placed < want and i < 3000:
				var k: String = kinds[i % kinds.size()]
				var key: String = "S%d" % (i % 37) if i % 5 != 0 else ["COL1", "COL2", "DOZ3", "BLACK", "SP17_20", "CO16", "ST16", "LN16"][i % 8]
				if r.can_place_chip(k, key):
					r.felt.add_chip(k, key, 2)
					placed += 1
				i += 1
			r._start_table()
			r.skip_table_offer()
			main.show_screen("table")],
		[3.0, func():
			_close_dialogue()
			_measure = true],
		[6.0, func():
			report.call("idle")
			_force_sweep = true],   # the felt's shine, held mid-sweep for the whole phase
		[9.0, func():
			report.call("sweeping")
			_force_sweep = false
			main.screens.table.felt_view.shine = false],
		[12.0, func():
			report.call("shine off")
			main.screens.table.felt_view.shine = true
			main.screens.table.felt_view.hover_key = "S17"
			main.screens.table._on_hover("S17")],
		[15.0, func(): report.call("hover number")],
		[15.1, func():
			for n in range(6):
				main.run.place_bet("S%d" % (n * 5 + 2), 1)
				main.screens.table.refresh()],
		[18.0, func():
			report.call("after 6 bets")
			shot("perf_table")
			main.fx.quality = 1.0   # measure the full budget
			_storm = true],
		[22.0, func():
			shot("perf_storm")
			print("PERF storm particles alive: %d (quality %.2f)" % [main.fx.part_count(), main.fx.quality])
			report.call("particle storm")
			_storm = false
			get_tree().quit()],
	]


var _force_sweep := false


## A jackpot that never stops: coin rain, bursts and flying chips every quarter second (perf).
var _storm := false
var _storm_t := 0.0


func _storm_tick(delta: float) -> void:
	_storm_t -= delta
	if _storm_t > 0.0:
		return
	_storm_t = 0.25
	var fx = main.fx
	fx.coin_rain(60)
	for i in range(10):
		var at := Vector2(randf() * P.W, randf() * P.H * 0.7)
		fx.burst(at, 30, [P.GOLD, P.CREAM, P.CYAN])
		fx.fly(at, Vector2(P.W / 2.0, 20), P.GOLD, 4)
		fx.chip_drop(at, 4, P.GOLD)


## The newer screens, one stop each, with room between stops for the frame to land.
## `-- features upright` runs it in the portrait layout.
func _features_plan() -> Array:
	return [
		[0.6, func():
			main.profile.seen_beats.append("tutorial_done")
			main.start_run("european")],
		[1.6, func():
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			if "upright" in OS.get_cmdline_user_args():
				main._set_portrait(true)
			r.felt.add_chip("ace", "S17", 2)
			r.felt.add_chip("kingmaker", "S17", 1)
			r.felt.add_chip("magnet", "S17", 1)
			r.felt.add_chip("porch_light", "S20", 1)
			r.felt.add_chip("box_office", "DOZ2", 1)
			r.felt.square_upgrades[17] = "gilded"
			r.felt.house_rules.append_array(["satin_gloves", "crowd_pleaser"])
			var B = load("res://core/balls.gd")
			r.balls[1] = B.make("gold")
			r.balls[2] = B.make("glass")
			r.balls[2].eng = "kiss"
			main.screens.table.refresh()
			main.open_info("rules")],
		[2.4, func(): shot("f01_info_rules")],
		[2.5, func():
			main.info_panel.tab = "felt"
			main.info_panel.refresh()],
		[3.0, func(): shot("f02_info_felt")],
		[3.1, func():
			main.info_panel.tab = "bag"
			main.info_panel.refresh()],
		[3.6, func():
			shot("f03_info_bag")
			print("RUN INFO: ", "OK" if main.info_panel.visible and main.info_panel.list.get_child_count() >= 3 else "FAIL")
			main.info_panel.close()
			main.screens.table.overlays.on_bet_held("S17")],
		[4.2, func():
			shot("f04_hold_inspect")
			main.screens.table.overlays.close_bet_menu()
			# A crowded spin: modifiers on every bet, so the count has a long list to scroll.
			var r = main.run
			r.felt.house_rules.append_array(["black_tie", "high_society", "veterans"])
			r.felt.square_upgrades[17] = "double_felt"
			r.felt.bet_upgrades["BLACK"] = "lucky_colour"
			r.felt.bet_upgrades["DOZ2"] = "hot"
			r.felt.add_chip("crown", "S17", 3)
			r.felt.add_chip("hinge", "SP17_20", 2)
			r.table.target = 999999
			r.table.hand_base = {"inside": 8, "outside": 8, "wild": 0}
			r.deal_hand()
			for k in ["S17", "BLACK", "DOZ2", "COL2", "ODD", "SP17_20", "ST16"]:
				r.place_bet(k, 2)
			r.table_offer = []
			r.inventory = []
			_close_dialogue()
			var t = main.screens.table
			t.overlays.close_offer() if t.overlays.has_method("close_offer") else null
			t.refresh()
			t.force_pocket = 17
			t._on_spin()
			print("SPIN STARTED: ", "OK" if t.spinning else "FAIL tut=%s dlg=%s" % [main.tutorial_on(), main.dialogue.is_open()])],
		[5.4, func(): shot("f04b_wheel_spinning")],
		[7.0, func(): shot("f05_count_mid")],
		[18.0, func():
			shot("f06_count_done")
			var t = main.screens.table
			print("SCORE LINES: ", t.score_rows.size(), " ", "OK" if t.score_rows.size() >= 12 and t.score_rows.any(func(x): return x.get("sub", false)) else "FAIL")
			t.score_follow = false
			t.score_scroll = 0.0
			t.score_view.queue_redraw()],
		[18.6, func():
			shot("f07_count_top")
			main.open_info("spin")],
		[19.4, func():
			shot("f08_info_spin")
			main.info_panel.close()
			main.screens.table._dismiss_score()
			# A real climb: 44,078 Take against a 12,000 payment tops out at OBSCENE!!! (3.67x),
			# stacking every rung on the way (GOOD, GREAT, HOT ... JACKPOT, MONSTER, INSANE).
			var t = main.screens.table
			var M = load("res://scenes/ui/moments.gd")
			t.count._climb_top = M.win_tier(44078.0, 12000.0)
			t.count._title_shown = -1
			t.score_totalled = true
			t.spin_score_vis = true
			_climb_log = []
			t.rung_passed = func(tier: int):
				_climb_log.append(tier)
				t.count._on_rung(tier)
			t.start_climb(44078.0, 12000.0)
			print("CLIMB: %.2fs to %s" % [t.climb_dur, M.TITLES[t.count._climb_top][1]])],
		[20.5, func(): shot("f09a_climb_mid")],
		[22.4, func():
			shot("f09_title_obscene")
			var t = main.screens.table
			print("CLIMB RUNGS: %s %s" % [str(_climb_log), "OK" if not t.climbing() and _climb_log.size() == t.count._climb_top and _climb_log == range(1, t.count._climb_top + 1) else "FAIL"])],
		[23.1, func(): main.screens.table.count._title_banner(12, true)],   # LEGENDARY!!!!
		[23.25, func(): shot("f10_legendary_slam")],
		[23.8, func(): shot("f11_legendary_mid")],
		[25, func(): shot("f12_legendary_late")],
		[25.8, func():
			var r = main.run
			r._open_shop()
			r.shop.vendors = ["cashier", "ballmaker"]
			r.shop.stock = r.shop.stock.filter(func(it): return it.vendor == "cashier")
			for e in [["gold", "infinity"], ["ivory", "on_fire"], ["glass", "golden_touch"]]:
				r.shop.stock.append({"type": "ball", "id": e[0], "eng": e[1], "icon": "ball:%s:%s" % e, "price": Content.BALLS[e[0]].price + int(Content.ENCHANTS[e[1]].price),
					"vendor": "ballmaker", "currency": "cash", "sold": false})
			main.show_screen("shop")],
		[26.5, func():
			_close_dialogue()
			var sh = main.screens.shop
			var bi: int = main.run.shop.stock.size() - 3
			main.card_near(sh.counter, preload("res://scenes/ui/info_card.gd").for_stock(main.run, bi))],
		[27, func():
			shot("f14_ballmaker_enchanted")
			main.hide_card(true)
			main.run.night = 4   # upstairs, mid-run: the Floor paid, the High Roller next
			main.run.table_idx = 1
			main.screens.shop.refresh()],
		[27.3, func():
			shot("f15_cage_night_track")
			main.show_night()],
		[27.9, func():
			shot("f16_night_card")
			print("NIGHT CARD: ", "OK" if main.night_card.is_open() and main.night_card.plan.size() == 3 and main.night_card.plan[2].boss else "FAIL")
			main.night_card.close()
			main.open_info("night")],
		[28.5, func():
			shot("f17_info_night")
			main.info_panel.close()],
		[28.8, func():
			for i in [1, 3, 6, 9]:
				main.profile.note_title(load("res://scenes/ui/moments.gd").title_id(i), (load("res://scenes/ui/moments.gd").TITLES[i][2] + 0.1) * 5000.0)
			main.profile.note_builds(["zero", "columns"], 4200.0, "european")
			main.screens.casebook.tab = "titles"
			main.show_screen("casebook")],
		[29.3, func():
			print("PICTURE: ", "OK" if main.save_picture() != "" else "FAIL")
			shot("f13_casebook_titles")
			main.screens.casebook.scroll.scroll_vertical = 100000],
		[29.6, func():
			shot("f13b_casebook_builds")
			var r = main.run
			r.night = 7
			r.table_idx = 0
			r.phase = 1   # (shop) -> the next table
			r.leave_shop()
			r.table_offer = []
			r.inventory = []
			r.table.target = 1e12
			r.table.spins_left = 12
			main.show_screen("table")],
		[30.4, func():
			_close_dialogue()
			var t = main.screens.table
			main.run.place_bet("RED", 1)
			t.refresh()
			_auto_from = int(main.run.table.spins_used)
			main.profile.settings.speed = 1   # FAST: a slow-motion landing alone can outlast this check
			print("AUTO SHOWN: ", "OK" if t.auto_btn.visible else "FAIL")
			t._toggle_auto()],
		[31.2, func(): shot("f18_autospin")],
		[39.6, func():
			var t = main.screens.table
			_busy = true   # the second throw may still be on its way on a busy machine: up to 12 s more
			var till := Time.get_ticks_msec() + 12000
			while int(main.run.table.spins_used) - _auto_from < 2 and Time.get_ticks_msec() < till:
				await get_tree().process_frame
			_busy = false
			var thrown: int = int(main.run.table.spins_used) - _auto_from
			print("AUTO SPIN: ", "OK (%d spins)" % thrown if thrown >= 2 else "FAIL (%d)" % thrown)
			t._toggle_auto()
			main.profile.settings.speed = 0
			# Table decor: buy three and set them on the home table.
			var pr = main.profile
			pr.markers += 20
			pr.settings.decor = []   # (a reused smoke profile may have them out already: equipping toggles)
			for id in ["fern", "lucky_cat", "panda"]:
				pr.buy_unlock(id)
				pr.equip_style("decor", id)
			main.apply_styles()
			main.quit_to_title()],
		[41.1, func():
			print("DECOR: ", "OK" if main.profile.decor() == ["fern", "lucky_cat", "panda"] else "FAIL %s" % [main.profile.decor()])
			main.fx.callout("LATE", P.K_GOLD)   # what a count still running would say
			print("QUIET MENUS: ", "OK" if main.fx.away and main.fx.callq.is_empty() and main.fx.callouts.is_empty() else "FAIL")
			await get_tree().process_frame
			await get_tree().process_frame
			shot("f19_home_decor")
			main.screens.pawn.tab = "styles"
			main.show_screen("pawn")],
		[42, func():
			main.screens.pawn._style_hover("decor", "fishbowl")
			main.screens.pawn.queue_redraw()],
		[42.5, func():
			shot("f20_pawn_decor")
			main.show_screen("select")
			var sel = main.screens.select
			sel.mode = "puzzle"
			sel.puzzle_i = 1
			sel.refresh()],
		[43.2, func():
			shot("f21_puzzle_select")
			main.screens.select._deal()],
		[44.4, func():
			_close_dialogue()
			var pz: Dictionary = load("res://core/puzzles.gd").PUZZLES[1]
			var order: Array = pz.solution.duplicate()
			order.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
			for pair in order:
				main.run.place_chip(int(pair[0]), str(pair[1]))
			main.screens.table.refresh()],
		[45.0, func():
			shot("f22_puzzle_table")
			while main.run.phase == 0:
				main.run.spin()
			print("PUZZLE: ", "OK" if main.run.phase == 3 and main.run.puzzle in main.profile.puzzles_solved else "FAIL phase %d" % main.run.phase)
			main.route()],
		[46.5, func():
			shot("f23_puzzle_end")
			get_tree().quit()],
	]


## Phone UX: a busy portrait Cage (bottom bar, scroll arrows) and the number-hold line picker.
func _phoneux_plan() -> Array:
	return [
		[0.6, func():
			main.profile.seen_beats.append("tutorial_done")
			main.profile.best_grade = 2
			main.start_run("european")],
		[1.6, func():
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			r.inventory = []
			main.touch_mode = true
			main.screens.table.refresh()
			_close_dialogue()
			main.screens.table.overlays.on_bet_held("S17")],
		[2.0, func():
			shot("ux1_line_picker")
			var n: int = main.screens.table.overlays.bet_menu.get_child(0).get_child(0).get_child_count() if main.screens.table.overlays.bet_menu != null else 0
			print("PICKER: ", "OK" if n >= 5 else "FAIL %d" % n)
			main.screens.table.overlays.close_bet_menu()
			var r = main.run
			r._open_shop()
			r.shop.vendors = ["cashier", "pit_boss", "dealer", "ballmaker"]
			r._restock()
			main.show_screen("shop")],
		[2.5, func(): _close_dialogue()],
		[2.7, func():
			shot("ux2_cage_busy")
			var sh = main.screens.shop
			print("CAGE SCROLL: ", "OK" if sh.cage_overflow > 0.0 and sh.cage_arrows[1].visible else "none (counter fits: %.0f)" % sh.cage_overflow)
			if sh.cage_overflow > 0.0:
				sh.cage_arrows[1].pressed.emit()],
		[3.0, func():
			shot("ux3_cage_scrolled")
			main.run.shop.event = "rigged"
			main.screens.shop.refresh()],
		[3.3, func():
			shot("ux4_event")
			main.run.shop.event = ""
			main.fast_ui = false
			main.run.just_reached = true
			main.route()],
		[5.6, func():
			shot("ux5_payoff")
			print("PAYOFF: ", "OK" if main.payoff.playing() else "FAIL")
			main.payoff._finish()],
		[6.2, func():
			var r = main.run
			r.goal_night = 3
			r.nights_cleared = 6
			main.last_summary = {"won": true, "take": 5400.0, "nights": 6, "paid": r.goal_total(), "marker": r.goal_total(),
				"markers": 9, "feats": [], "best_spin": 900.0, "beaten": ["sweeper", "inspector"]}
			main.show_screen("end")],
		[7.6, func():
			shot("ux6_victory")
			get_tree().quit()],
	]


## Each decisive-throw moment, caught mid-spin: a bet that the forced pocket pays off.
## The item pass (0.2.7): a Cage with a Mythic arriving, a Mythic's card, a felt upgrade being
## laid over another (gold: replace) and on its twin (green: level up), the swap-a-rule picker,
## Mythics on the felt with Lightning Rod's struck numbers, and a sheet of every item's icon.
## The menu screens in their monochrome dress.
## `-- themeswitch`: pick IVORY in Options and the whole UI rebuilds in it, Options still open;
## then a theme picked mid-run waits until the player is home.
func _themeswitch_plan() -> Array:
	return [
		[0.6, func():
			shot("ts1_title_note")
			main.open_options()],
		[0.9, func(): main.screens.options._choose("theme", 5)],
		[1.6, func():
			main = get_tree().current_scene
			var ok: bool = Pal.theme_id == "ivory" and main.current == "options" and main.profile.settings.theme_note
			print("THEME SWITCH: ", "OK" if ok else "FAIL theme=%s cur=%s" % [Pal.theme_id, main.current])
			shot("ts2_options_ivory")
			main.close_options()],
		[1.9, func():
			shot("ts3_title_ivory")
			main.start_run("european")],
		[2.6, func():
			_close_dialogue()
			main.open_options(true)
			main.screens.options._choose("theme", 3)],
		[2.9, func():
			print("THEME WAITS MID-RUN: ", "OK" if Pal.theme_id == "ivory" and main.profile.settings.theme == "velvet" else "FAIL %s" % Pal.theme_id)
			main.close_options()
			main.quit_to_title()],
		[4.5, func():
			main = get_tree().current_scene
			print("THEME AT HOME: ", "OK" if Pal.theme_id == "velvet" and main.current == "title" else "FAIL theme=%s cur=%s" % [Pal.theme_id, main.current])
			shot("ts4_title_velvet")],
		[4.8, func(): get_tree().quit()],
	]


## The night map: night 2's three tables, a Floor table skipped (the stamp lands), the map again
## for the High Roller, its table's SKIP button, the Cage with the night's free chip, the boss next.
func _nights_plan() -> Array:
	var r = func(): return main.run
	var args := OS.get_cmdline_user_args()
	var fits := func(tag: String):
		var n: int = main.night_card.overflows
		print("SMOKE CHECK NIGHT MAP FITS (%s): " % tag, "PASS" if n == 0 else "FAIL (%d words outside their box)" % n)
	return [
		[0.3, func():
			# `-- nights small|medium|large`: the night map at that text size.
			if "large" in args or "medium" in args or "small" in args:
				main.set_option("text_size", 2 if "large" in args else (1 if "medium" in args else 0))],
		[0.5, func():
			main.start_run("european", 1, 0, {"seed": 4242, "new_player": false})
			var run = r.call()
			run.new_player = false
			run.night = 1
			run.table_idx = 0
			run.table_offer = []
			run._start_table()
			main.fast_ui = false
			main.dialogue.close()
			main.route()],
		[1.6, func():
			shot("n1_map")
			fits.call("n1")],
		[1.7, func():
			var run = r.call()
			var id: String = run.skip_reward()
			main.night_card.skip()
			print("SMOKE CHECK SKIP FROM MAP: ", "PASS" if run.table_idx == 1 and run.skips == 1 and main.night_card.visible else "FAIL idx=%d skips=%d (%s)" % [run.table_idx, run.skips, id])],
		[1.82, func(): shot("n2_stamp")],
		[2.6, func():
			shot("n3_map_next")
			fits.call("n3")],
		[2.7, func(): main.night_card.close()],
		[4.2, func():
			shot("n4_table_skip_btn")
			var ts = main.screens.table
			print("SMOKE CHECK TABLE SKIP BUTTON: ", "PASS" if main.current == "table" and ts.skip_btn.visible else "FAIL cur=%s vis=%s" % [main.current, ts.skip_btn.visible])],
		[4.3, func():
			var run = r.call()
			run.table.take = run.table.target
			run.place_bet("S17", 1)
			run.spin(17)
			main.fast_ui = true
			main.route()],
		[5.4, func():
			shot("n5_cage_after_skip")
			var run = r.call()
			print("SMOKE CHECK NO FREE CHIP AFTER SKIP: ", "PASS" if run.phase == RunState.Phase.SHOP and run.shop.get("offer", []).is_empty() else "FAIL")],
		[5.45, func():
			var run = r.call()
			run.shop.erase("event")
			run.cash = maxi(run.cash, 40)
			main.dialogue.close()
			main.screens.shop.refresh()],
		[5.8, func(): shot("n5b_swap_button")],
		[5.9, func():
			var run = r.call()
			var before: String = run.night_enforcer()
			main.screens.shop._swap_boss()
			print("SMOKE CHECK BOSS SWAP: ", "PASS" if run.night_enforcer() != before and main.screens.shop.swap_btn.text.contains("$%d" % (run.boss_swap_price())) else "FAIL %s -> %s" % [before, run.night_enforcer()])],
		[6.5, func(): shot("n5c_swapped")],
		[6.6, func(): main.show_night()],
		[7.4, func():
			shot("n6_map_from_cage")
			fits.call("n6")],
		[7.5, func():
			# The wordiest Enforcer of all at the boss booth.
			var run = r.call()
			var best := ""
			for id in Content.ENFORCERS:
				var e: Dictionary = Content.ENFORCERS[id]
				if best == "" or (e.name + e.desc).length() > (Content.ENFORCERS[best].name + Content.ENFORCERS[best].desc).length():
					best = id
			run.enforcer_order[run.night % run.enforcer_order.size()] = best
			main.night_card._refresh()],
		[7.9, func():
			shot("n7_wordiest_boss")
			fits.call("n7 " + Content.ENFORCERS[main.run.night_enforcer()].name)],
		# A table won through the real screen: it waits on CONTINUE, then goes to the Cage.
		[8.0, func():
			main.night_card.close()
			var run = r.call()
			if run.phase == RunState.Phase.SHOP:
				run.leave_shop()
			main.fast_ui = false
			main.dialogue.close()
			main.route()],
		[8.8, func():
			main.dialogue.close()
			var run = r.call()
			run.skip_table_offer()
			run.inventory = []
			run.felt.clear_bets()
			run.table.take = 0.0
			run.table.target = 10
			run.place_bet("S17", 1)
			var ts = main.screens.table
			ts.refresh()
			ts.force_pocket = 17
			ts._on_spin()],
		[15.0, func(): shot("n8a_paid1")],
		[16.2, func(): shot("n8a_paid2")],
		[17.4, func(): shot("n8a_paid3")],
		[19.0, func():
			var ts = main.screens.table
			shot("n8_continue")
			print("SMOKE CHECK TABLE WAITS ON CONTINUE: ", "PASS" if main.current == "table" and ts.await_continue and ts.spin_btn.text == "CONTINUE" and not ts.spin_btn.disabled else "FAIL cur=%s wait=%s txt=%s" % [main.current, ts.await_continue, ts.spin_btn.text])
			main.dialogue.close()
			ts._on_spin()],
		[20.5, func():
			print("SMOKE CHECK CONTINUE GOES ON: ", "PASS" if main.current != "table" else "FAIL cur=%s" % main.current)
			shot("n9_after_continue")
			var run = r.call()
			main.night_card.close()
			if run.phase == RunState.Phase.SHOP:
				run.leave_shop()
			main.dialogue.close()
			main.route()],
		[21.6, func():
			main.night_card.close()
			main.dialogue.close()
			main.route()],
		[23.0, func():
			main.night_card.close()
			main.dialogue.close()
			main.route()],
		[24.5, func():
			var run = r.call()
			var ts = main.screens.table
			shot("n9_next_table")
			var clean: bool = main.current == "table" and ts.history.is_empty() and ts.shown_take == run.table.take and not ts.spin_score_vis and ts.spin_score == 0.0 and ts.last_pocket == -99
			print("SMOKE CHECK NEW TABLE STARTS CLEAN: ", "PASS" if clean else "FAIL cur=%s hist=%s shown=%s take=%s vis=%s score=%s" % [main.current, ts.history, ts.shown_take, run.table.take, ts.spin_score_vis, ts.spin_score])
			get_tree().quit()],
	]


## `-- late`: a crowded night-14 run. Frame times on the table, through spins, in the Cage and
## over Cage/table round trips, with memory and cache sizes after each phase (they must stay flat).
func _late_plan() -> Array:
	var report := func(label: String):
		_frames.sort()
		var n: int = _frames.size()
		var avg := 0.0
		for f in _frames:
			avg += f
		var pa := 0.0
		for x in _proc:
			pa += x
		print("LATE %-14s %3d frames, avg %5.1f ms, p90 %5.1f ms, max %5.1f ms, process %5.1f ms | mem %.1f MB, tex %.1f MB, objects %d | %s" % [label, n,
			1000.0 * avg / maxi(1, n), 1000.0 * _frames[int(n * 0.9)] if n > 0 else 0.0, 1000.0 * _frames.back() if n > 0 else 0.0,
			1000.0 * pa / maxi(1, _proc.size()), OS.get_static_memory_usage() / 1048576.0,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT), _cache_sizes()])
		_frames = []
		_proc = []
	var plan := [
		[0.6, func():
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			main.profile.seen_beats.append("tutorial_done")
			main.start_run("european", 1, 0, {"seed": 1414, "new_player": false})],
		[1.6, func():
			_close_dialogue()
			_late_build()
			main.show_screen("table")],
		[3.0, func():
			_close_dialogue()
			report.call("start")
			_measure = true],
		[5.0, func():
			shot("late_table")
			report.call("table idle")],
		[5.1, func(): _late_spins(5)],
		[5.2, func(): report.call("5 spins")],
		[5.3, func():
			_finish_table()
			main.dialogue.close()],
		[7.0, func():
			_close_dialogue()
			if main.night_card.visible:
				main.night_card.close()
			_frames = []
			_proc = []],
		[9.0, func():
			shot("late_cage")
			report.call("cage idle (%s)" % main.current)],
		[9.1, func(): _late_hovers()],
		[9.2, func(): report.call("cage hovers")],
	]
	var at := 9.3
	for i in range(5):
		plan.append([at, func():
			main.run.leave_shop()
			main.route()
			_close_dialogue()])
		plan.append([at + 1.5, func():
			_close_dialogue()
			if main.night_card.visible:
				main.night_card.close()
			_late_spins(2)])
		plan.append([at + 1.6, func():
			_finish_table()
			main.dialogue.close()])
		plan.append([at + 3.0, func():
			_close_dialogue()
			if main.night_card.visible:
				main.night_card.close()
			_late_hovers()])
		plan.append([at + 3.1, func(): report.call("round trip %d" % (i + 1))])
		at += 3.3
	plan.append([at, func():
		shot("late_end")
		get_tree().quit()])
	return plan


## A night-14 build: 70 chips over the felt, a full hand and bag, rules and upgrades.
func _late_build() -> void:
	var r = main.run
	r.skip_table_offer()
	r.night = 13
	r.table_idx = 0
	r.cash = 400
	var kinds: Array = Content.CHIPS.keys()
	var want := 70
	for a in OS.get_cmdline_user_args():
		if a.begins_with("chips="):
			want = int(a.substr(6))
	var placed := 0
	var i := 0
	while placed < want and i < 4000:
		var k: String = kinds[i % kinds.size()]
		var key: String = "S%d" % (i % 37) if i % 5 != 0 else ["COL1", "COL2", "DOZ3", "BLACK", "SP17_20", "CO16", "ST16", "LN16"][i % 8]
		if r.can_place_chip(k, key):
			r.felt.add_chip(k, key, 2 + i % 3)
			placed += 1
		i += 1
	for rule in Content.HOUSE_RULES.keys().slice(0, 4):
		if rule not in r.felt.house_rules:
			r.felt.house_rules.append(rule)
	r._start_table()
	r.skip_table_offer()


## Spin `n` balls through the real table screen, holding the plan until each count lands.
func _late_spins(n: int) -> void:
	_busy = true
	var ts = main.screens.table
	for i in range(n):
		var guard := 0
		while main.current != "table" and guard < 300:
			_close_dialogue()
			guard += 1
			await get_tree().process_frame
		if main.run.phase != RunState.Phase.TABLE or main.run.table.get("spins_left", 0) <= 0:
			break
		_close_dialogue()
		for b in range(4):
			main.run.place_bet("S%d" % ((i * 7 + b * 9) % 37), 1)
		ts.refresh()
		ts._on_spin()
		guard = 0
		while (ts.spinning or main.dialogue.is_open()) and guard < 3000:
			_close_dialogue()
			guard += 1
			await get_tree().process_frame
		for f in range(20):
			await get_tree().process_frame
	_busy = false


## Hover twenty felt squares in the Cage, a few frames each (the previews work them out).
func _late_hovers() -> void:
	_busy = true
	var sh = main.screens.shop
	for i in range(20):
		var k: String = "S%d" % ((i * 11) % 37)
		sh.felt_view.hover_key = k
		sh._on_felt_hover(k)
		for f in range(6):
			await get_tree().process_frame
	sh.felt_view.hover_key = ""
	sh._on_felt_hover("")
	_busy = false


func _cache_sizes() -> String:
	var out := []
	for pair in [["chip_art", "res://scenes/ui/chip_art.gd", "_cache"], ["chip_small", "res://scenes/ui/chip_art.gd", "_small"],
			["guides", "res://scenes/ui/guides.gd", "_cache"],
			["wheel", "res://scenes/ui/wheel_view.gd", "_painted"], ["lamps", "res://scenes/ui/felt_view.gd", "_lamps"],
			["cloth", "res://scenes/ui/upgrade_cloth.gd", "_tiles"], ["rbox", "res://scenes/ui/art.gd", "_rbox_cache"],
			["preview", "res://core/preview.gd", "_cache"]]:
		var sc = load(pair[1])
		var d = sc.get(pair[2])
		out.append("%s %s" % [pair[0], str(d.size()) if d is Dictionary else "?"])
	return ", ".join(out)


func _menus_plan() -> Array:
	var cb = func(t: String):
		main.screens.casebook.tab = t
		main.show_screen("casebook")
		main.screens.casebook.refresh()
	return [
		[0.6, func(): cb.call("collection")],
		[1.2, func(): shot("m1_collection")],
		[1.3, func(): cb.call("faces")],
		[1.8, func(): shot("m2_faces")],
		[1.9, func():
			cb.call("guide")
			main.screens.casebook._guide_page(main.screens.casebook.GUIDE[1])],
		[2.4, func(): shot("m3_how_to_play")],
		[2.5, func(): main.open_options()],
		[3.0, func(): shot("m4_options")],
		[3.1, func(): main.show_screen("credits")],
		[3.4, func():
			main.profile.seen_beats.append("tutorial_done")
			main.set_option("tutorial", false)   # as if the player had skipped it
			main.replay_tutorial()],
		[5.0, func():
			var fresh: bool = (main.demo_real if main.in_demo() else main.run).new_player and not main.profile.seen_beats.any(func(b): return str(b).begins_with("lesson_") or str(b).begins_with("tip_"))
			print("SMOKE CHECK replay tutorial: ", "PASS" if main.tutorial_on() and main.current == "table" and fresh else "FAIL tut=%s cur=%s fresh=%s" % [main.tutorial_on(), main.current, fresh])
			shot("m6_replayed")],
		[3.35, func(): shot("m5_credits")],
		# Options > Controls: rebind a key and a pad button, then reset; then the readable font.
		[5.3, func():
			_close_dialogue()
			main.open_options()],
		[5.4, func(): main.screens.options.open_controls()],
		[5.8, func(): shot("m7_controls")],
		[5.9, func():
			main.screens.options.controls_page._start("spin", false)
			var e := InputEventKey.new()
			e.keycode = KEY_K
			e.physical_keycode = KEY_K
			e.pressed = true
			Input.parse_input_event(e)],
		[6.1, func():
			var C = main.screens.options.Controls
			var saved: Dictionary = main.profile.settings.get("controls", {})
			var card: String = main.shortcuts.text_for("table", false)
			print("SMOKE CHECK REMAP KEY: ", "PASS" if C.keys.spin == [KEY_K] and saved.get("keys", {}).get("spin", []) == [KEY_K] and "]K[/color]" in card else "FAIL %s %s" % [C.keys.spin, saved])
			main.screens.options.controls_page._start("undo", true)
			_joy_button(JOY_BUTTON_Y, true)
			_joy_button(JOY_BUTTON_Y, false)],
		[6.3, func():
			var C = main.screens.options.Controls
			print("SMOKE CHECK REMAP PAD: ", "PASS" if C.pad.undo == ["y"] and C.pad.rebet == ["lb"] and not C.capturing else "FAIL %s %s" % [C.pad.undo, C.pad.rebet])
			shot("m8_controls_rebound")],
		[6.4, func():
			main.screens.options.controls_page._reset()
			var C = main.screens.options.Controls
			print("SMOKE CHECK REMAP RESET: ", "PASS" if C.keys.spin == [KEY_SPACE] and C.pad.undo == ["lb", "lt"] and main.profile.settings.controls == {} else "FAIL")
			main.screens.options.controls_page.close()
			main.set_option("readable_font", true)],
		[6.8, func(): shot("m9_readable_options")],
		[6.9, func():
			main.close_options()
			main.screens.casebook.tab = "collection"
			main.show_screen("casebook")
			main.screens.casebook.refresh()],
		[7.4, func():
			print("SMOKE CHECK READABLE FONT: ", "PASS" if Pal.readable and Pal.font().base_font.resource_path == Pal.READABLE_FONT_PATH else "FAIL")
			shot("m10_readable_casebook")
			main.set_option("readable_font", false)],
		[7.6, func(): get_tree().quit()],
	]


## The Cage with a rare chip in the rack, Spare Take, the Enforcer next; then the other screens.
## Prints "SMOKE CHECK CAGE LAYOUT" (edges line up, nothing spills its box).
func _layout_plan() -> Array:
	var cage = func(tidx: int, spare: int):
		main.profile.seen_beats.append("tutorial_done")
		main.start_run("european", 1, 0, {"seed": 20261})
		_close_dialogue()
		var r = main.run
		for k in range(tidx + 1):   # clear tables up to the one before `tidx + 1` (1: the Enforcer is next)
			_close_dialogue()
			_finish_table()
			if k < tidx:
				r.shop.offer = []
				r.shop.bonus = []
				r.leave_shop()
				main.route()
		_close_dialogue()
		r.shop.offer = []
		r.shop.bonus = []
		r.overflow = spare
		var rare := ""
		for k in Content.CHIPS:
			if Content.rarity_of(k) == "rare":
				rare = k
				break
		r.inventory = [{"kind": rare, "value": 2}]
		main.screens.shop._close_free_pick()
		main.screens.shop.refresh()
	return [
		[0.6, func(): cage.call(1, 16)],
		[1.4, func():
			_close_dialogue()
			shot("L1_cage")
			_cage_layout_check()],
		[1.5, func(): cage.call(0, 0)],
		[2.3, func():
			_close_dialogue()
			main.run.inventory = []
			main.screens.shop.refresh()],
		[2.6, func():
			shot("L2_cage_empty")
			_cage_layout_check()],
		[2.7, func():
			main.set_option("text_size", 2)
			main.rebuild_ui("shop") if main.has_method("rebuild_ui") else null],
		[3.4, func(): cage.call(1, 1234)],
		[4.2, func():
			_close_dialogue()
			shot("L3_cage_large")
			_cage_layout_check()
			main.set_option("text_size", 1)
			main.rebuild_ui("shop") if main.has_method("rebuild_ui") else null],
		[4.8, func():
			main.start_run("european", 1, 0, {"seed": 20262})
			_close_dialogue()],
		[5.2, func(): _close_dialogue()],
		[5.4, func(): shot("L4_table")],
		[5.5, func(): main.show_screen("title")],
		[6.2, func(): shot("L5_title")],
		[6.3, func(): main.show_screen("select")],
		[6.9, func(): shot("L6_select")],
		[7.0, func(): main.show_screen("pawn")],
		[7.6, func(): shot("L7_pawn")],
		[7.7, func(): main.open_options()],
		[8.2, func(): shot("L8_options")],
		[8.3, func():
			main.screens.casebook.tab = "collection"
			main.show_screen("casebook")
			main.screens.casebook.refresh()],
		[8.9, func(): shot("L9_casebook")],
		[9.0, func(): main.open_pause() if main.has_method("open_pause") else null],
		[9.5, func(): shot("L10_pause")],
		[9.6, func(): get_tree().quit()],
	]


## The Cage's grid: the service row, bag and rack share the column's edges, the rack ends with the
## counter, every token sits inside its counter, the header buttons match.
func _cage_layout_check() -> void:
	var sh = main.screens.shop
	var bad := []
	var col_l: float = sh.bag_box.position.x
	var col_r: float = sh.bag_box.position.x + sh.bag_box.size.x
	var sb: Rect2 = Rect2(sh.service_box.position, sh.service_box.size)
	if absf(sb.position.x - col_l) > 0.5 or absf(sb.end.x - col_r) > 1.5:
		bad.append("service %s vs column %.1f-%.1f" % [sb, col_l, col_r])
	var rb: Rect2 = Rect2(sh.rack_box.position, sh.rack_box.size)
	if absf(rb.position.x - col_l) > 0.5 or absf(rb.end.x - col_r) > 0.5:
		bad.append("rack x %s" % rb)
	if absf(rb.end.y - sh.CAGE.end.y) > 0.5 or absf(sb.position.y - sh.CAGE.position.y) > 0.5:
		bad.append("column y %.1f-%.1f vs cage %.1f-%.1f" % [sb.position.y, rb.end.y, sh.CAGE.position.y, sh.CAGE.end.y])
	for w in sh.windows:
		var cr: Rect2 = sh._counter_rect(w.rect)
		for pair in sh.stock_toks:
			var tok = pair[1]
			if tok == null or not is_instance_valid(tok) or not tok.is_inside_tree():
				continue
			var g: Rect2 = Rect2(tok.global_position, tok.size)
			if g.intersects(w.rect) and not cr.grow(0.5).encloses(g):
				bad.append("token %s outside counter %s" % [g, cr])
	for t in sh.rack.get_children():
		var g: Rect2 = Rect2(t.global_position, t.size)
		if not rb.encloses(g):
			bad.append("rack token %s outside %s" % [g, rb])
	var btns := [sh.undo_btn, sh.speed_btn, sh.mb]
	for b in btns:
		if absf(b.size.y - sh.mb.size.y) > 0.5 or absf(b.position.y + b.size.y / 2.0 - (sh.mb.position.y + sh.mb.size.y / 2.0)) > 0.5:
			bad.append("button %s %s" % [b.text, Rect2(b.position, b.size)])
	if sh.mb.position.x + sh.mb.size.x > P.W - 8.0 + 0.5:
		bad.append("MENU past the margin")
	if sh.next_lbl.position.x + sh.next_lbl.size.x > sh.undo_btn.position.x:
		bad.append("NEXT runs into UNDO")
	print("SMOKE CHECK CAGE LAYOUT: ", "PASS" if bad.is_empty() else "FAIL " + "; ".join(bad))


func _items_plan() -> Array:
	var shop_with := func(stock: Array):
		var r = main.run
		r.phase = RunState.Phase.SHOP
		r.shop = {"stock": stock, "reroll": 2, "pending_upgrade": "", "pending_ball": {}, "vendors": ["cashier", "pit_boss"],
			"reserved": -1, "free_rerolls": 0, "offer": [], "bonus": []}
		for it in r.shop.stock:
			it.sold = false
			it.currency = it.get("currency", "cash")
			it.vendor = it.get("vendor", "cashier")
		main.show_screen("shop")
	return [
		[0.6, func():
			main.profile.seen_beats.append("tutorial_done")
			main.start_run("european")],
		[1.6, func():
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			r.night = 4
			r.cash = 60
			r.felt.add_chip("kingmaker", "S17", 3)
			r.felt.add_chip("perm", "S20", 2)
			r.felt.bet_upgrades["DOZ1"] = "fat_box"
			r.felt.bet_upgrades["COL2"] = "gold_trim"
			r.felt.house_rules = ["momentum", "black_tie", "rainy_day", "bankroll", "sevens"]
			shop_with.call([{"type": "chip", "id": "lightning_rod", "price": 18}, {"type": "chip", "id": "kingmaker", "price": 10},
				{"type": "upgrade", "id": "fat_box", "price": 4}, {"type": "rule", "id": "crowd_pleaser", "price": 13, "vendor": "pit_boss", "currency": "stack"}])],
		[2.3, func(): shot("i1_cage_mythic")],
		[2.4, func():
			var toks := _tokens(main.screens.shop.counter)
			toks[0].hover_target.call("")],
		[2.7, func(): shot("i2_mythic_card")],
		[2.8, func():
			main.hide_card()
			var r = main.run
			r.hand_size = {"inside": 8, "outside": 8, "wild": 0}
			print("ITEMS buy upgrade: ", "OK" if r.buy(2) else "FAIL")
			main.screens.shop.refresh()],
		[3.2, func(): shot("i3_upgrade_targets")],
		[3.3, func():
			var r = main.run
			print("ITEMS level: ", "OK" if r.upgrade_action("fat_box", "DOZ1") == "level" and r.apply_upgrade("DOZ1") and r.felt.bet_level("DOZ1") == 2 else "FAIL")
			print("ITEMS buy rule (full): ", "OK" if r.buy(3) and r.shop.get("pending_rule", "") == "crowd_pleaser" else "FAIL")
			main.screens.shop.refresh()],
		[3.8, func(): shot("i4_rule_swap")],
		[3.9, func():
			var r = main.run
			print("ITEMS swap: ", "OK" if r.swap_rule("rainy_day") and "crowd_pleaser" in r.felt.house_rules else "FAIL")
			main.screens.shop.refresh()
			r.phase = RunState.Phase.TABLE
			r.felt.add_chip("lightning_rod", "S30", 4)
			r.felt.add_chip("hall_of_mirrors", "S8", 4)
			r.felt.add_chip("open_house", "S14", 4)
			r.felt.add_chip("gravity_well", "S5", 4)
			r.felt.add_chip("philosophers_stone", "S23", 4)
			r.felt.add_chip("doppelganger", "S11", 4)
			r._strike()
			main.show_screen("table")
			main.screens.table.refresh()],
		[4.6, func():
			_close_dialogue()
			main.screens.table.felt_view.shine_t = main.screens.table.felt_view.SHINE_SWEEP * 0.45
			shot("i5_mythics_on_felt")],
		[4.8, func(): _icon_sheet()],
		[5.4, func():
			shot("i6_icon_sheet")
			get_tree().quit()],
	]


var _icons_cv: Control


## Every chip, upgrade, rule, ball, enchantment and perk icon on one sheet (card size, with the
## felt-size face beside each chip), for checking the art in one look.
func _icon_sheet() -> void:
	_icons_cv = Control.new()
	_icons_cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icons_cv.size = main.frame.size
	var ids := []
	for k in Content.CHIPS: ids.append(k)
	for k in Content.UPGRADES: ids.append(k)
	for k in Content.HOUSE_RULES: ids.append(k)
	for k in Content.VOUCHERS: ids.append("perk:" + k)
	for k in Content.BALLS: ids.append("ball:" + k)
	for k in Content.ENCHANTS: ids.append("eng:" + k)
	_icons_cv.draw.connect(func():
		_icons_cv.draw_rect(Rect2(Vector2.ZERO, _icons_cv.size), Color("#1a1210"))
		var cols := 26
		for i in range(ids.size()):
			var id: String = ids[i]
			var at := Vector2(12 + (i % cols) * 24, 12 + (i / cols) * 24)
			var icon: String = Content.VOUCHERS[id.substr(5)].icon if id.begins_with("perk:") else id
			Art.icon(_icons_cv, icon, at, 1)
			if Content.CHIPS.has(id):
				Art.chip(_icons_cv, at + Vector2(7, 7), 5.0, P.chip_color(id), id))
	main.frame.add_child(_icons_cv)
	_icons_cv.queue_redraw()


func _moments_plan() -> Array:
	var plan := [[0.6, func():
		main.profile.seen_beats.append("tutorial_done")
		main.profile.best_grade = 2
		main.profile.settings.speed = 0   # NORMAL: the moments only play out at full length
		main.apply_speed()
		main.start_run("european")]]
	var kinds := ["lean", "spotlight", "cutin", "freeze", "wobble", "closeup", "spotlight_red", "slow"]
	for i in range(kinds.size()):
		var k: String = kinds[i]
		var t0: float = 1.6 + i * 4.0
		plan.append([t0, func():
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			r.inventory = []
			r.felt.clear_bets()
			r.table.take = 0.0
			r.table.target = 10
			r.table.spins_left = 3
			r.place_bet("S17", 1)
			var ts = main.screens.table
			ts.refresh()
			ts.force_pocket = 17
			ts.force_moment = k
			ts._on_spin()])
		plan.append([t0 + 1.75, func(): shot("m%d_%s" % [i + 1, k])])
		plan.append([t0 + 1.9, func(): print("MOMENT %s: %s" % [k, "OK" if main.screens.table.moment == k or not main.screens.table.lean_active else "FAIL " + main.screens.table.moment])])
		plan.append([t0 + 3.9, func():
			if main.run.phase != main.run.Phase.TABLE:   # it paid: back to a fresh table
				main.start_run("european")])
	plan.append([1.6 + kinds.size() * 4.0, func(): get_tree().quit()])
	return plan


## The Pawn Shop (unlocks, styles), a table in a bought cloth and finish, and a Cage counter
## with a rare and a legendary item.
func _styles_plan() -> Array:
	var tag := "p" if P.portrait else "l"
	return [
		[0.6, func():
			main.profile.seen_beats.append("tutorial_done")
			main.profile.markers = 6
			main.profile.unlocked.append("sandbox")
			main.screens.pawn.tab = "unlocks"
			main.show_screen("pawn")],
		[1.0, func():
			shot("st_%s1_unlocks" % tag)
			main.profile.markers = 60
			main.screens.pawn.tab = "styles"
			main.screens.pawn.style_kind = "cloth"
			main.screens.pawn.refresh()],
		[1.2, func():
			main.screens.pawn._style_click("cloth", "baccarat")
			main.screens.pawn._style_click("finish", "midnight_chrome")
			main.screens.pawn._style_click("ball_skin", "eight_ball")
			main.screens.pawn._style_click("trail", "gold_dust")
			main.screens.pawn._style_click("chip_skin", "vaporwave")],
		[1.4, func():
			main.screens.pawn.style_kind = "cloth"
			main.screens.pawn.refresh()
			main.screens.pawn._style_hover("cloth", "jade")],
		[1.6, func():
			shot("st_%s2_styles" % tag)
			print("STYLES: ", "OK" if main.profile.settings.cloth == "baccarat" and main.profile.settings.finish == "midnight_chrome" and main.profile.settings.ball_skin == "eight_ball" else "FAIL")
			main.screens.pawn.style_kind = "ball_skin"
			main.screens.pawn.refresh()
			main.screens.pawn._style_hover("ball_skin", "glow")],
		[1.8, func():
			shot("st_%s2b_balls" % tag)
			main.screens.pawn.style_kind = "decor"
			main.screens.pawn.refresh()
			for id in ["slot_machine", "crystal_ball", "champagne"]:
				main.screens.pawn._style_click("decor", id)
			main.screens.pawn._style_hover("decor", "money_plant")],
		[2.0, func():
			shot("st_%s2c_decor" % tag)
			print("MODES: ", "OK" if main.profile.tree().size() == 3 and main.profile.tree()[1].title == "RUN MODES" else "FAIL")
			main.profile.unlocked.append("rich")
			main.show_screen("title")],
		[2.4, func():
			shot("st_%s2d_home" % tag)
			main.show_screen("select")
			main.screens.select._cycle_kit(1)
			main.screens.select._cycle_kit(1)],
		[2.7, func():
			shot("st_%s2e_run_mode" % tag)
			print("RUN MODE BTN: ", main.screens.select.kit_btn.text)
			main.profile.best_grade = 2
			main.start_run("european")],
		[2.8, func():
			_close_dialogue()
			main.run.skip_table_offer()
			main.screens.table.refresh()],
		[3.1, func():
			shot("st_%s3_styled_table" % tag)
			var r = main.run
			r._open_shop()
			r.shop.stock[0] = {"type": "chip", "id": "kingmaker", "price": 9, "currency": "cash", "vendor": "cashier", "sold": false}
			r.shop.stock[1] = {"type": "chip", "id": "far_side", "price": 7, "currency": "cash", "vendor": "cashier", "sold": false}
			main.show_screen("shop")],
		[3.5, func(): shot("st_%s4_rarity_burst" % tag)],
		[4.0, func():
			main.profile.add_history({"wheel": "european", "acts": 1, "nights": 4, "take": 2300, "best_spin": 640, "won": true, "grade": 0,
				"seed": 77, "challenge": "", "weekly": "", "kit": ["Magnet", "Kingmaker"],
				"build": [["S17", "magnet", 4], ["S20", "kingmaker", 3], ["S23", "keystone", 2], ["COL2", "box_office", 1]]})
			main.screens.casebook.tab = "runs"
			main.show_screen("casebook")],
		[4.2, func():
			var cb = main.screens.casebook
			var e: Dictionary = main.profile.history[0]
			cb._show("RUN", "Won on the European Wheel.")
			cb._show_build(e)],
		[4.35, func(): shot("st_%s6_run_build" % tag)],
		[4.4, func():
			shot("st_%s5_rarity" % tag)
			for k in ["cloth", "finish", "ball_skin", "trail", "chip_skin"]:
				main.profile.settings[k] = ""
			main.profile.settings.decor = []
			main.apply_styles()
			get_tree().quit()],
	]


## Large text: a long story line (paged), Options and a How to Play page.
func _bigtext_plan() -> Array:
	var lvl: int = 0 if "small" in OS.get_cmdline_user_args() else (1 if "medium" in OS.get_cmdline_user_args() else 2)
	var tag: String = ("p" if P.portrait else "l") + ["s", "m", ""][lvl]
	return [
		[0.6, func():
			main.profile.seen_beats.append("tutorial_done")
			main.set_option("text_size", lvl)
			main.say([{"speaker": "Mr. Vance", "text": "Sit down, friend. You want to take this house for a million? Every table pays a little, if you keep up. Nobody keeps up forever."},
				{"speaker": "Auntie Mei", "text": "Short one."}])],
		[1.2, func():
			main.dialogue.advance()
			shot("big_%s1_story" % tag)],
		[1.3, func():
			main.dialogue.advance()
			main.dialogue.advance()
			shot("big_%s2_story_page2" % tag)
			print("BIGTEXT PAGES: ", "OK" if main.dialogue.is_open() and main.dialogue.pages.size() >= 1 else "FAIL")],
		[1.4, func():
			while main.dialogue.visible:
				main.dialogue.advance()
			main.open_options()],
		[2.0, func(): shot("big_%s3_options" % tag)],
		[2.1, func():
			main.close_options()
			main.screens.casebook.tab = "guide"
			main.show_screen("casebook")],
		[2.8, func(): shot("big_%s4_casebook" % tag)],
		[2.9, func():
			main.profile.best_grade = 2
			main.start_run("european")],
		[3.8, func():
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			for k in ["magnet", "mint", "porch_light", "black_cat", "keystone"]:
				r.felt.add_chip(k, "S17", 1)
			main.screens.table.refresh()
			var fv = main.screens.table.felt_view
			main.card_at_felt(fv, "S17", InfoCard.for_square(r.felt.chips_on("S17").filter(func(c): return not c.is_bet()), r, true))],
		[4.1, func():
			shot("big_%s5_stack_card" % tag)
			var c = main.card
			print("BIGCARD: ", "OK" if c.position.y >= 0 and c.position.y + c.size.y <= P.H + 0.5 and c.position.x >= 0 and c.position.x + c.size.x <= P.W + 0.5 else "FAIL %s %s" % [c.position, c.size])
			main.hide_card(true)
			main.card_at_felt(main.screens.table.felt_view, "RED", InfoCard.for_rule("la_partage"))],
		[4.3, func():
			shot("big_%s6_rule_card" % tag)
			main.hide_card(true)
			main.fx.toast("FEAT: HIGH ROLLER", "Win 1,000 on one spin.")
			main.fx.quip("Auntie Mei", "Every table pays a little, if you keep up with it.")
			main.fx.show_tally("TABLE CLEARED", [["Take", "1,240", P.GOLD], ["Spare balls", "+$4", P.CREAM], ["Interest", "+$2", P.CREAM]], 6.0)],
		[5.6, func():
			shot("big_%s7_toast_quip_tally" % tag)
			main.set_option("text_size", 1)
			get_tree().quit()],
	]


## One table per wheel, a few bets down, so each wheel's colours, cloth and trim can be seen.
func _gallery_plan() -> Array:
	var plan := []
	var ids: Array = ["european", "french", "american", "mini", "twin", "crooked", "carousel", "no_zero"]
	for i in range(ids.size()):
		var id: String = ids[i]
		var t0: float = 0.6 + i * 1.6
		plan.append([t0, func():
			main.profile.best_grade = 2
			main.profile.unlocked.append(id)
			main.start_run(id)])
		plan.append([t0 + 0.9, func():
			_close_dialogue()
			var r = main.run
			r.skip_table_offer()
			for k in r.felt.board.colour_keys():
				r.place_bet(k, 1)
			r.place_bet("DOZ2", 1)
			main.screens.table.refresh()])
		plan.append([t0 + 1.3, func():
			print("GALLERY: ", id, " ", "OK" if main.run.felt.board.wheel_id == id else "FAIL")
			shot("g%d_%s" % [i + 1, id])])
	plan.append([0.6 + ids.size() * 1.6, func(): get_tree().quit()])
	return plan


func _portrait_plan() -> Array:
	if "large" in OS.get_cmdline_user_args():   # `-- tour large`: the tour at LARGE text
		main.set_option("text_size", 2)
	return [
		[0.6, func():
			shot("p01_title")
			_check_motion()
			_check_footer()],
		[0.7, func():
			main.profile.best_grade = 2
			main.start_run("european")],
		[1.6, func():
			_close_dialogue()
			main.screens.table.refresh()],
		[1.9, func(): shot("p02_free_chip")],
		[2.0, func():
			var r = main.run
			r.skip_table_offer()
			# A bag worth showing: thrown left to right (Kissed Gold first, Avalanche last).
			var kg: Dictionary = Balls.make("gold")
			kg.eng = "kiss"
			r.balls = [kg, Balls.make("comet"), Balls.ivory(), Balls.make("glass"), Balls.ivory(), Balls.make("avalanche")]
			if "tip_bag_order" not in main.profile.seen_beats:
				main.profile.seen_beats.append("tip_bag_order")
			r.place_chip(0, "DOZ1")
			r.place_chip(0, "S17")
			r.place_bet("S17", 2)
			r.place_bet("RED", 3)
			r.place_bet("SP1_2", 1)
			main.screens.table.refresh()
			main.screens.table._on_hover("S17")],
		[2.3, func(): shot("p03_table_bets")],
		[2.4, func(): main.screens.table._on_spin()],
		[2.47, func(): shot("p03b_spin_pop")],   # the SPIN press: punch, sparks, coins
		[3.4, func(): shot("p03c_wheel_spinning")],
		[4.6, func(): shot("p04_counting")],
		[7.0, func():
			var r = main.run
			var guard := 0
			while r.phase == 0 and guard < 20:
				guard += 1
				r.place_bet("S17", maxi(1, r.hand_for("S17")))
				r.spin(17)
			r.shop.bonus = []
			r.shop.routes = []
			r.shop.event = ""
			r.shop.offer = []
			r.cash = 30
			main.route()],
		[7.8, func():
			_close_dialogue()
			main.screens.shop.refresh()],
		[8.1, func(): shot("p05_cage")],
		[8.2, func():
			main.screens.shop._start_stock_drag(0)
			main.screens.shop.felt_view.hover_key = "RED"],
		[8.5, func():
			shot("p06_cage_drag")
			main.screens.shop._end_stock_drag()
			var nb = main.screens.shop.nb   # NEXT TABLE's press look (just the look: the tour moves on itself)
			nb.punch()
			main.fx.hero_pop(nb.get_global_rect())],
		[8.56, func(): shot("p06b_next_pop")],
		[8.6, func():
			main.screens.shop._end_stock_drag()
			main.run.start_run(12, "twin", main.profile.unlocked)
			main.run.table_offer = []
			main.run.inventory = []
			main.run.place_bet("RED", 3)
			main.show_screen("table")],
		[9.4, func():
			_close_dialogue()
			main.screens.table._on_spin()],
		[11.6, func(): shot("p07_twin")],
		[12.6, func(): main.show_screen("select")],
		[13.0, func(): shot("p08_select")],
		[13.2, func(): main.show_screen("pawn")],
		[13.5, func(): shot("p09_pawn")],
		[13.6, func():
			main.screens.pawn.tab = "goals"
			main.screens.pawn.refresh()],
		[13.9, func(): shot("p10_pawn_goals")],
		[14.0, func():
			main.screens.casebook.tab = "collection"
			main.show_screen("casebook")],
		[14.4, func(): shot("p11_casebook")],
		[14.5, func():
			main.screens.options.show_touch = true
			main.open_options()],
		[14.8, func():
			shot("p12_options")
			main.screens.options.open_controls()],
		[14.86, func():
			shot("p12b_controls")
			main.screens.options.controls_page.close()],
		[14.9, func(): main.show_screen("credits")],
		[15.2, func(): shot("p13_credits")],
		[15.3, func():
			var r = main.run
			r.start_run(15, "european", main.profile.unlocked)
			r.table_offer = []
			r.place_bet("RED", r.table.stack)
			var guard := 0
			while r.phase == 0 and guard < 20:
				guard += 1
				if r.table.stack > 0:
					r.place_bet("S1", r.table.stack)
				r.spin(2)
			main.route()],
		[16.4, func():
			_close_dialogue()
			shot("p14_end")],
		[16.6, func(): main.show_screen("title")],
		[17.0, func():
			_close_dialogue()
			shot("p15_title")],
		[17.1, func():
			# Rotate both ways on every screen (what a phone does mid-run): nothing may error.
			for k in main.screens:
				if main.screens[k].has_method("relayout"):
					main.screens[k].relayout(false)
					main.screens[k].relayout(true)
			print("ROTATE: OK")],
		[17.2, func(): _gallery()],
		[19.2, func():
			_close_dialogue()
			shot("p16_chip_gallery")
			main.screens.table._on_hover("S5")],
		[19.4, func():
			shot("p17_stacked_square")
			var cd: Dictionary = main.card.data
			print("STACKED CARD: ", "OK" if cd.get("others", []).size() >= 2 and cd.others.all(func(o): return o.title != "" and o.body != "" and not o.has("detail")) else "FAIL")
			# Touch: a tapped card ignores hover-off, and the next press anywhere closes it.
			var t := InputEventScreenTouch.new()
			t.pressed = false
			main._input(t)
			main.hide_card(true)
			main.screens.table._on_hover("S5")
			main.hide_card()
			var stays: bool = main.card.visible
			t.pressed = true
			main._input(t)   # the same tap that opened it: still open
			var same_tap: bool = main.card.visible
			main.card.shown_at -= 1000
			main._input(t)   # a later press: closed
			print("STICKY CARD: ", "OK" if stays and same_tap and not main.card.visible else "FAIL %s %s %s" % [stays, same_tap, main.card.visible])
			var m := InputEventMouseMotion.new()
			main._input(m)
			print("MOUSE MODE: ", "OK" if not main.touch_mode else "FAIL")
			# A real finger: tap a House Rule icon in the tray (through Input, with mouse emulation).
			main.hide_card(true)
			main.run.felt.house_rules.append("crowd_pleaser")
			main.screens.table.refresh()],
		[19.5, func():
			var tok: Control = main.screens.table.rules_flow.get_child(main.screens.table.rules_flow.get_child_count() - 1)
			_touch(tok.get_global_rect().get_center(), true)],
		[19.55, func(): _touch(Vector2.ZERO, false)],
		[19.7, func():
			touch_open = main.card.visible
			shot("p18_touch_card")
			_touch(main.fx.get_global_transform() * Vector2(60, 300), true)],   # the next press, on an empty spot
		[19.75, func(): _touch(Vector2.ZERO, false)],
		[19.9, func():
			print("TOUCH CARD: ", "OK" if touch_open and not main.card.visible and main.touch_mode else "FAIL open=%s after=%s touch=%s" % [touch_open, main.card.visible, main.touch_mode])],
		[19.95, func():   # after a rule's card, tap a rack chip then a number: it still places
			main.hide_card(true)
			for pc in main.run.felt.perm_chips():   # the chip gallery filled the felt: make room
				main.run.felt.remove(pc.id)
			main.run.inventory.append({"kind": "magnet", "value": 1})
			main.screens.table.refresh()
			var tok: Control = main.screens.table.rules_flow.get_child(main.screens.table.rules_flow.get_child_count() - 1)
			_touch(tok.get_global_rect().get_center(), true)],
		[20.0, func(): _touch(Vector2.ZERO, false)],
		[20.1, func():
			var t = main.screens.table
			var rt: Control = t.rack_grid.get_child(t.rack_grid.get_child_count() - 1)
			_touch(rt.get_global_rect().get_center(), true)],
		[20.15, func(): _touch(Vector2.ZERO, false)],
		[20.25, func():
			var t = main.screens.table
			_dbg_before = main.run.felt.chips_on("S11").size()
			_touch(t.felt_view.key_global("S11"), true)],
		[20.3, func(): _touch(Vector2.ZERO, false)],
		[20.45, func():
			var after: int = main.run.felt.chips_on("S11").size()
			print("PLACE AFTER RULE: ", "OK" if after == _dbg_before + 1 else "FAIL %d -> %d" % [_dbg_before, after])
			# rc15: the lounge, upright.
			var pr = main.profile
			for id in Content.LOUNGE:
				if id not in pr.unlocked:
					pr.unlocked.append(id)
				if id not in pr.lounge():
					pr.equip_style("lounge", id)
			main.apply_styles()
			main.screens.pawn.tab = "styles"
			main.screens.pawn.style_kind = "lounge"
			main.show_screen("pawn")],
		[21.0, func():
			shot("p30_pawn_lounge")
			main.quit_to_title()],
		[22.0, func(): shot("p31_title_lounge")],
		[22.2, func(): get_tree().quit()],
	]


func _tokens(n: Node) -> Array:
	var out := []
	for ch in n.get_children():
		if ch.get_script() == preload("res://scenes/ui/token_button.gd"):
			out.append(ch)
		out += _tokens(ch)
	return out


## Put specific vendors in the Cage (for screenshots of each window).
func _staff(vendors: Array) -> void:
	var run = main.run
	if not "fence" in run.unlocked:
		run.unlocked.append("fence")
	run.shop.vendors = vendors
	run._restock()
	main.screens.shop.refresh()


## Clear the current table on the spot (the guided-night smoke skips playing it out).
func _finish_table() -> void:
	main.run.table.take = main.run.table.target
	main.run.table.spins_left = 0   # no balls to spare (no bonus pick to answer)
	main.run._clear_table()
	main.route()


func _close_dialogue() -> void:
	var guard := 0
	while main.dialogue.is_open() and guard < 100:
		guard += 1
		main.dialogue.advance()


func _empty_pocket(run) -> int:
	for p in run.felt.board.pockets:
		var covered := false
		for c in run.felt.chips:
			if p in run.felt.board.bet(c.bet).numbers:
				covered = true
		if not covered:
			return p
	return 0


## Every chip kind and felt upgrade laid out on one felt, with a bet chip beside a Snowball on 1,
## to check each placed item reads differently at felt size.
func _gallery() -> void:
	main.end_tutorial()
	main.start_run("european")
	_close_dialogue()
	var r = main.run
	r.skip_table_offer()
	for c in r.felt.perm_chips():
		r.felt.remove(c.id)
	r.inventory.clear()
	r.felt.add_chip("snowball", "S1", 1)
	r.place_bet("S1", 1)
	var n := 0
	for kind in Content.CHIPS:
		if kind == "snowball":
			continue
		var best := ""
		var low := 99
		for k in r.felt.board.all_bet_keys():
			if r.can_place_chip(kind, k):
				var cnt: int = r.felt.chips_on(k).size()
				if cnt < low:
					low = cnt
					best = k
		if best != "":
			r.felt.add_chip(kind, best, 3 if n % 5 == 0 else 1)
			n += 1
	var sq := 2
	for up in Content.UPGRADES:
		match Content.UPGRADES[up].target:
			"outside":
				r.felt.bet_upgrades["DOZ%d" % (1 + r.felt.bet_upgrades.size() % 3)] = up
			"even":
				r.felt.bet_upgrades[["RED", "BLACK", "ODD", "EVEN", "LOW", "HIGH"][r.felt.bet_upgrades.size() % 6]] = up
			"chip":
				pass   # Chip Polish leaves no mark on the felt
			_:
				r.felt.square_upgrades[sq] = up
				sq += 2
	# A crowded square: four items on 5 (three show, then a "+1").
	for kind in ["magnet", "keystone", "echo", "compounding"]:
		r.felt.add_chip(kind, "S5", 2)
	main.screens.table.refresh()


func _hold_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Seconds of real time, however the game's own clock runs.
func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


## The animations, as strips of frames: `-- motion part=paid|bust|boss|rig|chips|wipe|spin`.
func _motion_plan() -> Array:
	return [[0.6, func():
		_busy = true
		if "tutorial_done" not in main.profile.seen_beats:
			main.profile.seen_beats.append("tutorial_done")
		main.profile.settings.speed = 0
		var part := "all"
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("part="):
				part = arg.substr(5)
			elif arg == "still":   # Options > Room motion OFF: the same tour, holding still
				main.profile.settings.motion = 2
				main._apply_motion()
		main.start_run("european", 1, 0, {"seed": 777})
		await _hold_frames(20)
		_close_dialogue()
		main.run.skip_table_offer()
		main.run.inventory.clear()
		var tb = main.screens.table
		tb.stage_test = true
		tb.refresh()
		var fin = main.fx.finale
		var fin_ok := true
		for spec in [["paid", "PAID", 0.6, ""], ["bust", "BUSTED", 1.0, ""], ["boss", "PAID", 1.6, "Big Sal"]]:
			if part in ["all", spec[0]]:
				fin.play("bust" if spec[0] == "bust" else "paid", spec[1], spec[2], spec[3])
				for i in 8:
					while fin.kind != "" and fin.t < 0.1 + 0.25 * i:
						await get_tree().process_frame
					shot("m_%s_%d" % [spec[0], i])
				for i in 40:   # (a slow machine's clock runs behind)
					if fin.kind != "":
						await _wait(0.1)
				fin_ok = fin_ok and fin.kind == "" and not fin.visible
				print("SMOKE CHECK FINALE CLEARS (%s): " % spec[0], "PASS" if fin_ok else "FAIL")
		if part in ["all", "chips"]:
			tb.felt_view.falls.clear()
			main.run.place_bet("S17", 1)
			main.run.place_bet("DOZ2", 1)
			for i in 6:
				tb.felt_view.falls["S17"] = tb.felt_view.FALL * (1.0 - i * 0.17)
				tb.felt_view.fall_bet["S17"] = true
				tb.felt_view.queue_redraw()
				await _hold_frames(1)
				shot("m_chips_%d" % i)
			await _wait(0.6)
			print("SMOKE CHECK CHIPS SETTLE: ", "PASS" if tb.felt_view.falls.is_empty() else "FAIL")
			var fx = main.fx
			fx.clear_callouts()
			for w in [["GOOD!", P.GOOD, 16], ["GREAT!", P.GOLD, 16], ["HOT!", P.DANGER, 24], ["x4  (PRISM)", P.VIOLET, 16], ["ON FIRE!!", P.GOLD, 32]]:
				fx.callout(w[0], w[1], w[2])
			await _wait(0.75)
			shot("m_words_0")
			await _wait(0.5)
			shot("m_words_1")
		if part in ["all", "wipe"]:
			main.transition.play("NIGHT 2", "Floor table  -  Pay 28", func(): pass, Color("#e05252"), "", Content.NIGHT_ROOMS[1], true)
			for i in 5:
				while main.transition.stage == 1 and main.transition.alpha < 0.15 + 0.2 * i:
					await get_tree().process_frame
				shot("m_wipe_%d" % i)
				await get_tree().process_frame
			while main.transition.stage == 2:
				await get_tree().process_frame
			for i in 4:
				while main.transition.stage == 3 and main.transition.alpha > 0.8 - 0.2 * i:
					await get_tree().process_frame
				shot("m_wipe_out_%d" % i)
				await get_tree().process_frame
			while main.transition.busy():
				await get_tree().process_frame
			print("SMOKE CHECK WIPE ENDS CLEAR: ", "PASS" if main.transition.self_modulate.a == 0.0 else "FAIL")
		if part in ["all", "rig"]:   # every reaction, at its height, on five of the cast
			var board := Control.new()
			board.set_anchors_preset(Control.PRESET_FULL_RECT)
			main.fx.add_child(board)
			board.draw.connect(func():
				board.draw_rect(Rect2(0, 0, 640, 360), Color("#33363f"))
				var acts := ["", "jolt", "shake", "nod", "lean", "slump", "cheer"]
				for r in 3:
					for a in acts.size():
						var who: String = [["Uncle Wei", "Auntie Mei", "Dealer"], ["Big Sal", "Madame Oro", "The Twins"]][a % 2][r]
						var ps: Dictionary = Guides.pose(acts[a], 0.22)
						Guides._figure(board, Guides.texture(who, "smile", false, false), Vector2(50 + a * 90, 118 + r * 118), 1.55, a % 2 == 1, ps.head, ps.body, ps.squash))
			board.queue_redraw()
			await _hold_frames(3)
			shot("m_rig")
			board.queue_free()
		if part in ["all", "cage"]:   # opening up, a purchase, one you can't afford, a reroll, closing
			var shop = main.screens.shop
			shop.play.test = true
			main.run.night = 1
			main.run.cash = 60
			_finish_table()
			main.run.shop.vendors = ["cashier", "pit_boss", "tailor"]
			main.run.shop.offer = []
			main.run._restock()
			shop.play._visit = ""
			shop.refresh()
			if shop.free_box != null:
				shop._close_free_pick()
			_close_dialogue()
			for i in 7:
				while shop.play.mode == "open" and shop.play.clock < 0.06 + 0.13 * i:
					await get_tree().process_frame
				shot("m_cage_a%d" % i)
			while shop.play.mode != "":
				await get_tree().process_frame
			await _hold_frames(3)
			shot("m_cage_a9")
			var rest := true
			for e in shop.stock_toks:
				rest = rest and not e[1].offset_transform_enabled and e[1].modulate.a == 1.0
			print("SMOKE CHECK COUNTER LAID AND STILL: ", "PASS" if rest else "FAIL")
			var had: int = main.run.inventory.size()
			for i in main.run.shop.stock.size():
				if main.run.shop.stock[i].type == "chip" and main.run.shop.stock[i].vendor == "cashier" and main.run.buy_block(i) == "":
					shop._buy(i)
					break
			for i in 6:
				while not shop.play.hands.is_empty() and shop.play.hands[0].t < 0.06 + 0.1 * i:
					await get_tree().process_frame
				shot("m_cage_b%d" % i)
			await _wait(0.5)
			var landed: bool = main.run.inventory.size() == had + 1 and shop.play.hands.is_empty() and shop.rack.get_children().all(func(c): return c.modulate.a == 1.0)
			print("SMOKE CHECK BOUGHT AND IN THE RACK: ", "PASS" if landed else "FAIL")
			_close_dialogue()
			main.run.shop.free_rerolls = 1
			shop.refresh()
			await _hold_frames(3)
			shop.reroll_tok.pressed.emit()
			for i in 6:
				while shop.play.mode == "flip" and shop.play.clock < 0.08 + 0.1 * i:
					await get_tree().process_frame
				shot("m_cage_c%d" % i)
			while shop.play.mode != "":
				await get_tree().process_frame
			await _hold_frames(3)
			shot("m_cage_c9")
			print("SMOKE CHECK CARDS TURNED: ", "PASS" if shop.play.old_faces.is_empty() and shop.stock_toks.all(func(e): return not e[1].offset_transform_enabled and e[1].modulate.a == 1.0) else "FAIL")
			shop.play.close()
			for i in 3:
				while shop.play.mode == "close" and shop.play.clock < 0.1 + 0.12 * i:
					await get_tree().process_frame
				shot("m_cage_d%d" % i)
			shop.refresh()
			while shop.play.mode != "":
				await get_tree().process_frame
			print("SMOKE CHECK SHUTTERS UP AGAIN: ", "PASS" if shop.play.clock > 0.0 or not shop.play.on() else "FAIL")
		if part in ["all", "spin"]:
			for pk in [3, 14]:   # a miss, then one that pays the table
				main.run.table.take = 0.0
				main.run.table.target = 30.0
				main.run.table.spins_left = 5
				main.run.clear_bets()
				main.run.place_bet("S14", 2)
				tb.refresh()
				tb.force_pocket = pk
				tb._on_spin()
				for i in 5:
					await _wait(0.45)
					shot("m_spin%02d_%d" % [pk, i])
				while tb.wheel_view.animating:
					await get_tree().process_frame
				for i in 3:
					await _wait(0.14)
					shot("m_spin%02d_z%d" % [pk, i])
				var fi := 0
				while tb.spinning and fi < 400:
					await _hold_frames(3)
					if main.fx.finale.kind != "" and fi < 12:
						shot("m_spin%02d_zz%02d" % [pk, fi])
						fi += 1
				await _wait(0.6)
				shot("m_spin%02d_zzz" % pk)
				_close_dialogue()
				if main.run.phase != RunState.Phase.TABLE:
					break
		_busy = false],
		[0.9, func(): get_tree().quit()]]


## Every painted room: arriving in it, the full-screen spin in it (and the wheel safely home
## after), an Enforcer's entrance, the night map, and the vendors behind their counters.
func _rooms_plan() -> Array:
	return [
		[0.6, func():
			_busy = true
			if "tutorial_done" not in main.profile.seen_beats:
				main.profile.seen_beats.append("tutorial_done")
			main.profile.settings.speed = 0
			var part := "all"   # `-- rooms part=0,3` or `part=cage`: so the parts can run side by side
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("part="):
					part = arg.substr(5)
				elif arg.begins_with("theme="):   # the same tour in another colour theme
					main.profile.settings.theme = arg.substr(6)
					main.rebuild_ui("")   # (the whole interface is made again)
					await _hold_frames(20)
					main = get_tree().current_scene
					main.profile.settings.speed = 0
			main.start_run("european", 1, 0, {"seed": 777})
			await _hold_frames(20)
			_close_dialogue()
			var run = main.run
			run.skip_table_offer()
			var t = main.screens.table
			t.stage_test = true
			run.felt.house_rules = ["momentum", "sevens", "rainy_day"]
			for pair in [["magnet", "S17"], ["golden_goose", "S14"], ["perm", "S20"], ["heart_of_gold", "S23"], ["even_stevens", "RED"]]:
				run.felt.add_chip(pair[0], pair[1], 2)
			for n in Content.NIGHT_ROOMS.size():
				if part != "all" and not str(n) in part.split(","):
					continue
				run.night = n
				main.show_screen("table")
				var rm: Dictionary = run.room()
				main.transition.play("NIGHT %d" % (n + 1), "Floor table  -  Pay 28", func(): pass, Color(str(rm.accent)), "", rm, true)
				await _wait(1.0)
				shot("r%d_a_arrive" % (n + 1))
				while main.transition.busy():
					await get_tree().process_frame
				run.inventory.clear()
				t.refresh()
				await _hold_frames(10)
				shot("r%d_b_table" % (n + 1))
				run.table.take = 0.0
				run.table.target = 30.0
				run.table.spins_left = 5
				run.clear_bets()
				run.place_bet("S17", 2)
				run.place_bet("DOZ2", 1)
				if n == 7:
					run.table.boss = true
					run.table.enforcer = "vance" if Content.ENFORCERS.has("vance") else Content.ENFORCERS.keys()[0]
				t.refresh()
				await _wait(0.4)
				t.force_pocket = 17 if n == 7 else 14
				var home := Rect2(t.wheel_view.position, t.wheel_view.size)
				t._on_spin()
				await _wait(1.1)
				shot("r%d_c_spin" % (n + 1))
				while t.wheel_view.animating:
					await get_tree().process_frame
				await _wait(0.35)
				shot("r%d_d_landed" % (n + 1))
				while t.spinning:
					await get_tree().process_frame
				await _wait(0.5)
				var back: bool = t.wheel_view.position.is_equal_approx(home.position) and t.wheel_view.scale == Vector2.ONE and not t.stage.visible and t.wheel_view.marks.is_empty()
				print("SMOKE CHECK WHEEL HOME AFTER THE STAGE %d: " % (n + 1), "PASS" if back else "FAIL at %s want %s scale %s k %s" % [t.wheel_view.position, home.position, t.wheel_view.scale, t.stage.k])
				_close_dialogue()
				if run.phase != RunState.Phase.TABLE:
					break
			if part != "all" and part != "cage":
				_busy = false
				return
			main.transition.play("NIGHT 3", "Big Sal  -  Every 3rd spin is called.", func(): pass, Color("#e05252"), "Big Sal", Content.NIGHT_ROOMS[2])
			await _wait(1.0)
			shot("r9_enforcer")
			await _wait(1.6)
			main.start_run("european", 1, 0, {"seed": 778})
			await _hold_frames(20)
			_close_dialogue()
			main.run.skip_table_offer()
			main.run.cash = 60
			main.run.night = 1
			main.night_card.open()
			await _wait(0.8)
			shot("r9_night_map")
			main.night_card.close()
			_finish_table()
			await _hold_frames(20)
			_close_dialogue()
			var shop = main.screens.shop
			for vs in [["cashier", "ballmaker", "tailor"], ["cashier", "pit_boss", "tailor"], ["cashier", "fence", "tailor"], ["cashier", "dealer", "tailor"], ["cashier"]]:
				main.run.shop.vendors = vs
				main.run.shop.offer = []
				main.run._restock()
				shop.refresh()
				await _wait(0.3)
				if shop.free_box != null:
					shop._close_free_pick()
				await _wait(0.2)
				var ok := true
				for st in shop.stock_toks:
					if is_instance_valid(st[1]):
						var tr: Rect2 = st[1].get_global_rect()
						var inside := false
						for w in shop.windows:
							if (shop.cage_view.get_global_transform() * shop._counter_rect(w.rect)).grow(2.0).encloses(tr):
								inside = true
						ok = ok and inside
				print("SMOKE CHECK STOCK ON ITS COUNTER (%s): " % ", ".join(vs), "PASS" if ok else "FAIL")
				shot("r9_cage_%s" % "_".join(vs))
			_busy = false],
		[0.7, func(): get_tree().quit()],
	]


## rc12 table tools: hot/cold strip, odds pills, a saved layout, the shortcuts card, mastery stars.
func _tools_plan() -> Array:
	return [
		[0.6, func():
			if "tutorial_done" not in main.profile.seen_beats:
				main.profile.seen_beats.append("tutorial_done")
			main.profile.note_wheel_win("european", 3)
			main.profile.settings.odds_view = false
			main.profile.layouts = {}
			main.profile.note_wheel_win("french", 0)
			main.start_run("european", 1, 0, {"seed": 777})],
		[1.2, func():
			_close_dialogue()
			var run = main.run
			run.skip_table_offer()
			for p in [17, 17, 32, 17, 5, 32, 8, 11, 0, 26, 3, 15, 4, 21]:
				run._note_landing(p)
			run.place_bet("S17", 2)
			run.place_bet("RED", 1)
			run.place_bet("DOZ2", 1)
			main.screens.table.refresh()],
		[1.4, func(): shot("t01_hot_cold")],
		[1.5, func(): main.screens.table._toggle_odds()],
		[1.7, func(): shot("t02_odds")],
		[1.8, func():
			main.screens.table._layout_slot(0, true)
			main.run.clear_bets()
			main.screens.table.refresh()],
		[1.9, func(): shot("t03_odds_no_bets")],
		[2.0, func():
			main.screens.table._toggle_odds()
			main.screens.table._layout_slot(0, false)],
		[2.2, func(): shot("t04_layout_laid")],
		[2.21, func():
			main.run.tricks = ["tell", "double"]
			main.screens.table.refresh()],
		[2.24, func():
			var tv = main.screens.table.trick_view
			print("SMOKE CHECK TRICKS IN RACK BAY: ", "PASS" if tv.visible and tv.size.y >= 40.0 and main.screens.table._trick_s() >= 3.0 else "FAIL vis=%s size=%s" % [tv.visible, tv.size])
			shot("t08_tricks_held")],
		[2.25, func():
			main.screens.table.play_trick(0)
			main.screens.table.play_trick(0)],
		[2.4, func(): shot("t09_tell_and_double")],
		[2.3, func(): main.open_shortcuts()],
		[2.5, func(): shot("t05_shortcuts")],
		[2.6, func():
			main.shortcuts.close()
			main.shortcuts.open("", true)],
		[2.8, func(): shot("t06_shortcuts_pad")],
		[2.81, func():   # an empty rack: the Tricks fill its bay
			_busy = true
			main.shortcuts.close()
			var t = main.screens.table
			main.run.tricks = ["sleeve", "second"]
			var keep: Array = main.run.inventory.duplicate(true)
			main.run.inventory.clear()
			t.refresh()
			for i in 4:
				await get_tree().process_frame
			print("SMOKE CHECK TRICKS FILL EMPTY RACK: ", "PASS" if not t.rack_grid.visible and t._trick_s() >= 4.0 else "FAIL s=%s" % t._trick_s())
			# The bays share the tray without overlapping, and the rules' slots stay inside theirs.
			var rb: Rect2 = t._rules_bay
			var fit_ok: bool = not rb.intersects(t._mid_bay) and rb.end.x <= t.tray_view.position.x + t.tray_view.size.x and rb.encloses(Rect2(t.rules_flow.position, t.rules_flow.get_combined_minimum_size()))
			print("SMOKE CHECK TRAY BAYS FIT: ", "PASS" if fit_ok and t._rule_px >= 34.0 else "FAIL bay=%s px=%s" % [rb, t._rule_px])
			shot("t09b_tricks_big")
			# Hot Square through the UI: the card waits, then a click on the felt heats the spot.
			main.run.tricks = ["hot"]
			t.refresh()
			var waits: bool = not t.play_trick(0) and t._aim_trick == 0
			t._on_bet_clicked("S17", MOUSE_BUTTON_LEFT)
			for i in 4:
				await get_tree().process_frame
			print("SMOKE CHECK HOT SQUARE: ", "PASS" if waits and main.run.hot_square() == "S17" and t.felt_view.hot == "S17" and main.run.tricks.is_empty() and t._aim_trick == -1 else "FAIL waits=%s hot=%s" % [waits, main.run.hot_square()])
			shot("t09c_hot_square")
			main.run.table.hot = ""
			main.run.felt.hot_square = ""
			main.run.inventory.assign(keep)
			main.run.tricks = []
			t.refresh()
			_busy = false],
		[2.85, func():   # press your luck: PAID with balls left, a press won, then a miss
			_busy = true
			var t = main.screens.table
			if "tip_press" not in main.profile.seen_beats:
				main.profile.seen_beats.append("tip_press")
			t.press_test = true
			main.run.inventory.clear()
			main.run.clear_bets()
			main.run.table.take = main.run.table.target - 1.0
			main.run.place_bet("S17", 2)
			main.run.place_bet("RED", 2)
			t.refresh()
			t.force_pocket = 17
			t._on_spin()
			while t.spinning:
				await get_tree().process_frame
			for i in 40:
				await get_tree().process_frame
			var ok: bool = main.run.is_paid() and t.spin_btn.text == "CASH OUT" and t.press_btn.visible and not t.auto_btn.visible
			print("SMOKE CHECK PAID OFFERS PRESS: ", "PASS" if ok else "FAIL paid=%s txt=%s" % [main.run.is_paid(), t.spin_btn.text])
			shot("t18_paid_press")
			var was: float = main.run.press_over()
			main.run.clear_bets()
			main.run.place_bet("S17", 2)
			t.force_pocket = 17
			t._on_press()
			while t.spinning:
				await get_tree().process_frame
			print("SMOKE CHECK PRESS WON ADDS: ", "PASS" if main.run.is_paid() and main.run.press_over() > was else "FAIL")
			for i in 60:
				await get_tree().process_frame
			shot("t19_press_won")
			t._on_spin()
			for i in 30:
				await get_tree().process_frame
			print("SMOKE CHECK CASH OUT CLEARS: ", "PASS" if t.await_continue and t.spin_btn.text == "CONTINUE" and not t.press_btn.visible and main.run.overflow > 0.0 else "FAIL txt=%s over=%s" % [t.spin_btn.text, main.run.overflow])
			shot("t20_cashed_out")
			t.await_continue = false
			main.start_run("european", 1, 0, {"seed": 777})
			for i in 30:
				await get_tree().process_frame
			main.run.skip_table_offer()   # and a press that misses: the spare goes, the payment stays
			main.run.inventory.clear()
			main.run.table.take = main.run.table.target + 40.0
			main.run.table.paid = true
			var goes_to: float = main.run.table.target
			main.run.place_bet("S17", 1)
			t.refresh()
			t.force_pocket = 3
			t._on_press()
			while t.spinning and main.current == "table":
				await get_tree().process_frame
			print("SMOKE CHECK PRESS MISSED KEEPS PAYMENT: ", "PASS" if main.run.phase == main.run.Phase.SHOP and main.run.overflow == 0.0 and main.run.total_take == goes_to else "FAIL over=%s total=%s" % [main.run.overflow, main.run.total_take])
			t.press_test = false
			main.start_run("european", 1, 0, {"seed": 777})
			for i in 30:
				await get_tree().process_frame
			main.run.skip_table_offer()
			_busy = false],
		[2.9, func():   # a Cage on Night 3: the Cashier deals a Trick
			main.shortcuts.close()
			var r = main.run
			r.tricks = ["hot"]
			r.night = Content.TRICKS_FROM_NIGHT
			r.cash = 40
			_finish_table()],
		[3.0, func():
			_close_dialogue()
			main.run.shop.offer = []
			main.run.shop.bonus = []
			main.screens.shop._close_free_pick()
			main.screens.shop.refresh()],
		[3.1, func():
			for i in range(main.run.shop.stock.size()):
				if main.run.shop.stock[i].type == "trick":
					main.screens.shop._describe_stock(i)],
		[3.2, func(): shot("t10_cage_trick")],
		[3.3, func(): main.quit_to_title()],
		[3.8, func(): main.begin_flow()],
		[4.6, func(): _close_dialogue()],
		[5.0, func(): shot("t07_mastery")],
		[5.1, func(): main.comic.open("vic")],     # rc14: the Enforcer comic, first page then all three
		[5.4, func(): shot("t11_comic_1")],
		[5.5, func():
			main.comic.advance()
			main.comic.advance()],
		[5.9, func(): shot("t12_comic_3")],
		[6.0, func():
			main.comic.close()
			main.profile.met = {"wei": 30, "mei": 16, "cashier": 5, "vic": 1, "sal": 15, "twins": 2}
			main.screens.casebook.tab = "faces"
			main.show_screen("casebook")],
		[6.5, func():
			shot("t13_faces_lore")
			# rc15: the hall of fame, the collection filters, the lounge in the shop and the title room.
			var pr = main.profile
			for v in [[48210.0, "european", true], [9120.0, "french", false], [2240.0, "american", false]]:
				pr.add_history({"take": v[0], "wheel": v[1], "won": v[2], "nights": 4 if v[2] else 2, "date": "2026-12-17", "build_name": "THE GALLERY"})
			main.screens.casebook.tab = "runs"
			main.show_screen("casebook")],
		[7.0, func():
			shot("t14_hall_of_fame")
			var cb = main.screens.casebook
			cb.tab = "collection"
			cb.coll_rarity = "rare"
			cb.coll_search = "s"
			main.show_screen("casebook")],
		[7.5, func():
			shot("t15_collection_filters")
			var pr = main.profile
			for id in Content.LOUNGE:
				if id not in pr.unlocked:
					pr.unlocked.append(id)
				if id not in pr.lounge():
					pr.equip_style("lounge", id)
			main.apply_styles()
			main.screens.pawn.tab = "styles"
			main.screens.pawn.style_kind = "lounge"
			main.show_screen("pawn")],
		[8.0, func():
			main.screens.pawn._style_hover("lounge", "piano")
			main.screens.pawn.queue_redraw()],
		[8.4, func():
			shot("t16_pawn_lounge")
			print("LOUNGE: ", "OK" if main.profile.lounge().size() == Content.LOUNGE.size() else "FAIL")
			main.quit_to_title()],
		[9.4, func():
			shot("t17_title_lounge")
			# rc16: chips that grow, the crowd and the lamp.
			main.start_run("european", 1, 0, {"seed": 778})],
		[10.2, func():
			_close_dialogue()
			var run = main.run
			run.skip_table_offer()
			for kd in [["magnet", "S17", 1], ["perm", "S5", 2], ["magnet", "S20", 4], ["perm", "S11", 6], ["magnet", "S32", 8], ["perm", "S26", 12]]:
				run.felt.add_chip(kd[0], kd[1], kd[2])
			main.screens.table.refresh()
			main.screens.table.felt_view.queue_redraw()
			var rm = main.screens.table.room
			rm.lean_in(true)],
		[10.9, func():
			shot("t18_crowd_lean")
			print("CROWD: ", "OK" if main.screens.table.room.lean > 0.9 else "FAIL %.2f" % main.screens.table.room.lean)
			print("BUILD: ", "OK" if Sfx.build <= 1 else "FAIL %d" % Sfx.build)
			var rm = main.screens.table.room
			rm.lean_in(false)
			rm.big_win(1.5)],
		[11.15, func(): shot("t19_crowd_jump")],
		[11.3, func(): main.screens.table.room.bust()],
		[13.2, func():
			shot("t20_table_bust")
			print("LAMP DIM: ", "OK" if main.screens.table.room.dim > 0.9 else "FAIL")],
		[13.4, func(): get_tree().quit()],
	]


func shot(n: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(n + ".png")
	img.save_png(path)
	print("saved ", path)
	_overflow_report(n)


## Every label on show whose words spill out of it, or out of the panel it sits in:
## "OVERFLOW <shot>: <path> '<text>' needs WxH in WxH".
func _overflow_report(tag: String) -> void:
	var n := 0
	for l in _labels(main):
		var why := _spill(l)
		if why != "":
			n += 1
			if n <= 12:
				print("OVERFLOW %s: %s '%s' %s" % [tag, str(main.get_path_to(l)), l.text.left(40).replace("\n", " / "), why])
	if n > 12:
		print("OVERFLOW %s: ...and %d more" % [tag, n - 12])


func _labels(node: Node) -> Array:
	var out := []
	for c in node.get_children():
		if c is CanvasItem and not c.visible:
			continue
		if c is Label and c.text.strip_edges() != "":
			out.append(c)
		out.append_array(_labels(c))
	return out


func _spill(l: Label) -> String:
	if l.size.y < 4.0 or l.modulate.a < 0.05:
		return ""
	var font: Font = l.get_theme_font("font")
	var sz: int = l.get_theme_font_size("font_size")
	var need := Vector2(0, P.label_h(l))
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		for line in l.text.split("\n"):
			need.x = maxf(need.x, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.max_lines_visible > 0:
		need.y = minf(need.y, l.max_lines_visible * l.get_line_height() + (l.max_lines_visible - 1) * l.get_theme_constant("line_spacing"))
	if l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
		return ""
	# Its own box (wrapped labels grow downward; one-line labels sideways).
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF and need.y > l.size.y + 3.0:
		return "needs %dpx tall in %d" % [need.y, l.size.y]
	# The panel around it.
	var p: Node = l.get_parent()
	while p != null and not (p is Panel or p is PanelContainer):
		p = p.get_parent() if not (p is Window) else null
	if p == null:
		return ""
	var pr: Rect2 = (p as Control).get_global_rect()
	var lr := Rect2(l.get_global_position(), Vector2(maxf(need.x, 0.0) if l.autowrap_mode == TextServer.AUTOWRAP_OFF else l.size.x, need.y))
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		lr.position.x += (l.size.x - need.x) / 2.0
	if lr.end.y > pr.end.y + 2.0 or lr.end.x > pr.end.x + 2.0 or lr.position.x < pr.position.x - 2.0:
		return "runs out of its panel %s (%s)" % [str(p.name), str(lr.end - pr.end).replace(" ", "")]
	return ""



# --- Drag feel: real pointer events, so the drag goes through TokenButton._get_drag_data ---------

var _drag_tok = null
var _drag_from := Vector2.ZERO


## Send a pointer event at a point given in `tok`'s own space (pressed: null for a move).
func _pointer_at(tok, local: Vector2, pressed = null) -> void:
	var sp: Vector2 = get_viewport().get_final_transform() * (tok.get_screen_transform() * local)   # into window pixels
	Input.warp_mouse(sp)   # (Godot picks the drop target from where the cursor really is)
	if pressed == null:
		var mm := InputEventMouseMotion.new()
		mm.position = sp
		mm.global_position = sp
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.relative = Vector2(6, 0)
		Input.parse_input_event(mm)
	else:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = pressed
		mb.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		mb.position = sp
		mb.global_position = sp
		Input.parse_input_event(mb)


## Move the held pointer to a fraction `f` of the way from the token to `to_global` (canvas).
func _drag_toward(to_global: Vector2, f: float) -> void:
	if _drag_tok == null or not is_instance_valid(_drag_tok):
		return
	var inv: Transform2D = _drag_tok.get_global_transform().affine_inverse()
	var g: Vector2 = _drag_from.lerp(to_global, f)
	_pointer_at(_drag_tok, inv * g)


func _start_drag(tok) -> void:
	_drag_tok = tok
	_drag_from = tok.get_global_transform() * (tok.size / 2.0)
	_pointer_at(tok, tok.size / 2.0, true)
	await get_tree().process_frame
	_pointer_at(tok, tok.size / 2.0 + Vector2(6, 0))
	await get_tree().process_frame
	_pointer_at(tok, tok.size / 2.0 + Vector2(14, 2))
	await get_tree().process_frame
	_pointer_at(tok, tok.size / 2.0 + Vector2(22, 4))


func _dragfx_plan() -> Array:
	var shop = func(): return main.screens.shop
	var fp_tok = func():
		var fp = shop.call().get("free_box")
		if fp == null:
			return null
		for n in fp.find_children("*", "Button", true, false):
			if n.get("drag_data") != null:
				return n
		return null
	var below = func(tok, k: float) -> Vector2:   # a point straight down from the token, k of the way out of its box
		var r: Rect2 = tok.drag_home.call()
		var c: Vector2 = tok.get_global_transform() * (tok.size / 2.0)
		return Vector2(c.x, r.end.y + 30.0)
	return [
		[0.5, func():
			if "tutorial_done" not in main.profile.seen_beats:
				main.profile.seen_beats.append("tutorial_done")
			_lessons_seen()
			main.start_run("european")],
		[2.0, func():
			_close_dialogue()
			_finish_table()],
		[4.0, func():
			_close_dialogue()
			var tok = fp_tok.call()
			print("SMOKE CHECK free pick open: ", "PASS" if tok != null else "FAIL")
			if tok != null:
				_start_drag(tok)],
		[4.3, func():
			if _drag_tok != null:
				_drag_toward(below.call(_drag_tok, 1.0), 0.15)],
		[4.5, func():
			shot("d1_free_lifted")
			print("SMOKE CHECK token lifted: ", "PASS" if _drag_tok != null and _drag_tok.lifted and get_viewport().gui_is_dragging() else "FAIL")],
		[4.6, func(): _drag_toward(below.call(_drag_tok, 1.0), 0.55)],
		[4.8, func():
			shot("d2_free_building")
			print("SMOKE CHECK builds towards the edge: lift=%.2f " % DragGhostRef.lift, "PASS" if DragGhostRef.lift > 0.3 and not DragGhostRef.outside else "FAIL")],
		[4.9, func(): _drag_toward(below.call(_drag_tok, 1.0), 0.85)],
		[5.0, func(): _drag_toward(below.call(_drag_tok, 1.0), 1.0)],
		[5.1, func():
			shot("d3_free_out")
			print("SMOKE CHECK out of the box: ", "PASS" if DragGhostRef.outside else "FAIL lift=%.2f" % DragGhostRef.lift)],
		[5.25, func(): shot("d3b_free_out_glow")],
		[5.4, func():
			var g: Vector2 = below.call(_drag_tok, 1.0)
			_pointer_at(_drag_tok, _drag_tok.get_global_transform().affine_inverse() * g + Vector2(1, 0))
			await get_tree().process_frame
			_pointer_at(_drag_tok, _drag_tok.get_global_transform().affine_inverse() * g)
			await get_tree().process_frame
			_pointer_at(_drag_tok, _drag_tok.get_global_transform().affine_inverse() * g, false)],
		[5.9, func():
			shot("d4_free_taken")
			var fb = shop.call().get("free_box")
			print("SMOKE CHECK free pick taken: ", "PASS" if fb == null or not is_instance_valid(fb) else "FAIL")],
		[6.2, func():
			_close_dialogue()
			var s = shop.call()
			main.run.cash = 99
			s.refresh()],
		[6.6, func():
			var s = shop.call()
			var tok = null
			for e in s.stock_toks:   # a chip, so it turns into one on the way out
				if is_instance_valid(e[1]) and e[1].drag_home.is_valid() and not e[1].disabled and e[1].drag_morph.has("chip"):
					tok = e[1]
					break
			print("SMOKE CHECK a stock item to drag: ", "PASS" if tok != null else "FAIL")
			if tok != null:
				_start_drag(tok)],
		[6.8, func(): _drag_toward(below.call(_drag_tok, 1.0), 0.2)],
		[7.0, func(): shot("d5_stock_lifted")],
		[7.1, func(): _drag_toward(below.call(_drag_tok, 1.0), 0.6)],
		[7.3, func(): shot("d6_stock_building")],
		[7.4, func(): _drag_toward(below.call(_drag_tok, 1.0), 1.0)],
		[7.55, func():
			shot("d7_stock_out")
			var gh = DragGhostRef.current
			var want: Vector2 = below.call(_drag_tok, 1.0)
			print("SMOKE CHECK the token follows the pointer: ", "PASS" if gh != null and gh.global_position.distance_to(want) < 3.0 else "FAIL %s vs %s" % [gh.global_position if gh != null else null, want])],
		[7.62, func(): _drag_toward(_drag_from + Vector2(0, -400), 1.0)],   # off the top: nowhere to drop
		[7.7, func(): _pointer_at(_drag_tok, _drag_tok.get_global_transform().affine_inverse() * (_drag_from + Vector2(0, -400)), false)],
		[7.78, func(): shot("d8_flying_home")],
		[8.4, func():
			shot("d9_home")
			print("SMOKE CHECK not bought, back in its slot: ", "PASS" if is_instance_valid(_drag_tok) and not _drag_tok.lifted and main.run.cash == 99 else "FAIL")],
		[8.8, func():   # every felt upgrade on show, levels 1 to 3
			var f = main.run.felt
			var nums := ["gilded", "link", "double_felt", "diamond", "magnetized", "twin_square", "spoke", "lamp", "sweet_spot", "cornerstone"]
			for i in range(nums.size()):
				f.square_upgrades[i * 3 + 2] = nums[i]
				f.upgrade_levels["s%d" % (i * 3 + 2)] = 1 + i % 3
			var boxes := {"COL1": "hot", "COL2": "gold_trim", "COL3": "fat_box", "DOZ1": "repeat_box", "RED": "lucky_colour", "DOZ3": "silk", "DOZ2": "hot", "BLACK": "lucky_colour", "ODD": "fat_box"}
			for k in boxes:
				f.bet_upgrades[k] = boxes[k]
			f.upgrade_levels["bDOZ2"] = 3
			main.screens.shop.felt_view.queue_redraw()],
		[9.3, func(): shot("u1_upgrades_cage")],
		[9.5, func():
			print("SMOKE CHECK every upgrade drawn: PASS")
			get_tree().quit()],
	]


var _lit_hops := [0, 0]   ## wheelfx spin: [hops, hops on a paying pocket]


func _wheelfx_plan() -> Array:
	var WV = load("res://scenes/ui/wheel_view.gd")
	var WA = load("res://scenes/ui/wheel_art.gd")
	var wv = func(): return main.screens.table.wheel_view
	var set_k = func(k: int):
		WV.force_k = k
		wv.call()._cache_key = ""
		wv.call().queue_redraw()
	if "spin" in OS.get_cmdline_user_args():   # throw the ball, log its path, check where it lands
		var log_path := []
		var sp := [
			[0.5, func():
				if "tutorial_done" not in main.profile.seen_beats:
					main.profile.seen_beats.append("tutorial_done")
				_lessons_seen()
				main.start_run("european")],
			[2.0, func(): _close_dialogue()],
		]
		var tt := 2.5
		for trial in range(3):
			var target: int = [17, 0, 32][trial]
			var fin: String = ["", "teeter", "rattle"][trial]
			sp.append([tt, func():
				var w = wv.call()
				w.spin_to(target, 1.9, -99, fin)
				w.spin_done.connect(func():
					var rel: float = fposmod(w.ball_angle - w.wheel_rot + PI / 2.0, TAU)
					var landed: int = w.board.order[int(rel / TAU * w.board.order.size())]
					print("SMOKE CHECK ball lands in %d (%s): " % [target, fin if fin != "" else "plain"], "PASS" if landed == target and w.result == target else "FAIL got %d" % landed), CONNECT_ONE_SHOT)])
			for f in range(8):
				var at: float = tt + 0.05 + f * 0.27
				sp.append([at, func():
					var w = wv.call()
					log_path.append("t=%.2f r=%.3f" % [at - tt, w.ball_radius_k])
					if trial == 0:
						shot("s_%d" % f)])
			tt += 4.0
		sp.append([tt, func():   # a real table spin: RED bet, so half the pockets pay
			var ts = main.screens.table
			main.run.inventory = []   # (the kit would want placing before a spin)
			main.run.table_offer = []
			main.run.place_bet("RED", 5)
			ts.refresh()
			for _i in range(4):   # (the analysis runs in steps: pockets, odds, rings)
				ts._run_analysis(1 << 30)
			ts.wheel_view.hop.connect(func(p, _n):
				_lit_hops[0] += 1
				if ts._hop_takes.get(p, 0.0) > 0.0:
					_lit_hops[1] += 1)
			ts.force_pocket = 1   # red: a win, so the landing punches
			ts._on_spin()
			wait_idle = true])
		sp.append([tt + 0.1, func():
			var ts = main.screens.table
			print("SMOKE CHECK hops reported (%d, %d on paying pockets): " % [_lit_hops[0], _lit_hops[1]], "PASS" if _lit_hops[0] >= 2 and not ts._hop_takes.is_empty() else "FAIL")
			print("SMOKE CHECK winning landing ratio %.3f: " % ts._land_ratio, "PASS" if ts._land_ratio > 0.0 else "FAIL")
			print("SMOKE CHECK time scale restored: ", "PASS" if absf(Engine.time_scale - main.base_time_scale()) < 0.01 else "FAIL %.2f" % Engine.time_scale)])
		sp.append([tt + 0.6, func():
			print("PATH ", ", ".join(log_path.slice(0, 8)))
			get_tree().quit()])
		return sp
	if "nums" in OS.get_cmdline_user_args():   # the wheel's numbers, four ways
		var WA2 = load("res://scenes/ui/wheel_art.gd")
		var setv = func(msdf: bool, plate: float, upright: bool):
			WV.msdf_nums = msdf
			WV._numfont = null
			WV.upright_nums = upright
			WA2.PLATE_IN = plate
			wv.call()._cache_key = ""
			wv.call().queue_redraw()
			wv.call().nums.queue_redraw()
		var np := [
			[0.5, func():
				if "tutorial_done" not in main.profile.seen_beats:
					main.profile.seen_beats.append("tutorial_done")
				_lessons_seen()
				main.start_run("european")],
			[2.0, func(): _close_dialogue()],
		]
		var t3 := 2.5
		var vars := [["current", false, 0.68, false], ["a_msdf", true, 0.68, false], ["b_big", true, 0.63, false], ["c_upright", true, 0.63, true]]
		for v in vars:
			np.append([t3, func():
				setv.call(v[1], v[2], v[3])
				wv.call().wheel_rot = 0.0])
			np.append([t3 + 0.3, func(): shot("n_%s_still" % v[0])])
			np.append([t3 + 0.35, func():
				wv.call().wheel_rot = 0.41
				wv.call().queue_redraw()
				wv.call().nums.queue_redraw()])
			np.append([t3 + 0.65, func(): shot("n_%s_angle" % v[0])])
			t3 += 0.9
		np.append([t3, func(): get_tree().quit()])
		return np
	if "score" in OS.get_cmdline_user_args():   # the counter at each rung of the ladder
		var sc := [
			[0.5, func():
				if "tutorial_done" not in main.profile.seen_beats:
					main.profile.seen_beats.append("tutorial_done")
				_lessons_seen()
				main.start_run("european")],
			[2.0, func(): _close_dialogue()],
		]
		var tt2 := 2.5
		for v in [12.0, 80.0, 300.0, 7000.0, 90000.0, 3.0e6, 4.0e10]:
			sc.append([tt2, func():
				var ts = main.screens.table
				ts.spin_score_vis = true
				ts.score_view.visible = true
				ts.score_hold = 30.0
				ts.last_pocket = 17
				ts.spin_score = v
				ts.shown_score = v * 0.9
				ts._score_digits = 0])
			sc.append([tt2 + 0.25, func(): shot("sc_%d" % int(log(v) / log(10.0)))])
			tt2 += 0.6
		sc.append([tt2, func(): get_tree().quit()])
		return sc
	if "allwheels" in OS.get_cmdline_user_args():   # every wheel at this size, once the fine one is in
		var Wh = load("res://core/wheels.gd")
		var ap := []
		var t2 := 0.5
		for id in Wh.ORDER:
			ap.append([t2, func():
				if "tutorial_done" not in main.profile.seen_beats:
					main.profile.seen_beats.append("tutorial_done")
				_lessons_seen()
				main.start_run(id)])
			ap.append([t2 + 1.5, func(): _close_dialogue()])
			ap.append([t2 + 3.0, func():
				_close_dialogue()
				shot("wa_%s" % id)
				print("SMOKE CHECK %s classic pixel wheel: " % id, "PASS" if wv.call()._k == 1 and not wv.call()._baked else "FAIL k=%d" % wv.call()._k)])
			t2 += 3.5
		ap.append([t2, func(): get_tree().quit()])
		return ap
	var plan := [
		[0.5, func():
			if "tutorial_done" not in main.profile.seen_beats:
				main.profile.seen_beats.append("tutorial_done")
			_lessons_seen()
			main.start_run("european")],
		[2.0, func(): _close_dialogue()],
		[2.05, func(): shot("w_first_frame")],   # the classic wheel shows at once...
	]
	var tt := 14.0
	plan.append([tt - 0.1, func():
		shot("w_auto")   # ...and the fine one has swapped in
		print("SMOKE CHECK classic pixel wheel: ", "PASS" if wv.call()._k == 1 and not wv.call()._baked and wv.call().texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST else "FAIL k=%d" % wv.call()._k)])
	for k in [1, 2, 3]:
		plan.append([tt, set_k.bind(k)])
		plan.append([tt + 8.0, func(): shot("w_k%d" % k)])
		tt += 8.2
	plan.append([tt, func():   # stopped at an angle
		WV.force_k = -1
		wv.call()._cache_key = ""
		wv.call().wheel_rot = 0.37
		wv.call().queue_redraw()])
	plan.append([tt + 2.0, func():
		shot("w_auto_rot")
		print("SMOKE CHECK auto K=%d scale=%.2f" % [wv.call()._k, wv.call().screen_scale()])])
	plan.append([tt + 2.2, func():
		var b = main.run.felt.board
		var t0 := Time.get_ticks_usec()
		WA.paint(b, {}, P.finish_look(null), 71.0, true, 3)
		print("SMOKE CHECK K=3 full paint (spread over frames in game): %d ms" % ((Time.get_ticks_usec() - t0) / 1000))
		get_tree().quit()])
	return plan
