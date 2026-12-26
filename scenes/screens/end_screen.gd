extends Control
## Run summary: how much of the run's marker was paid, Markers earned, then any story beats.

const P := preload("res://scenes/ui/palette.gd")
const Story := preload("res://core/story.gd")
const Content := preload("res://core/content.gd")
const Feats := preload("res://core/feats.gd")
const FeltView := preload("res://scenes/ui/felt_view.gd")
const Art := preload("res://scenes/ui/art.gd")
const RunState := preload("res://core/run_state.gd")
const Platform := preload("res://core/platform.gd")

var main
var title_lbl: Label
var msg_lbl: Label
var stats_lbl: Label
var values_lbl: Label
var build_panel: Panel
var felt_view
var build_lbl: Label
var build_canvas: Control
var share_lbl: Label
var show_money := false
var show_graph := false   ## the run graph: each table's Take against its payment
var tab_btn: Button
var photo: Control        ## the final felt as a tilted photo, captioned with the run (click: save it)
var build_title: Label


var btns := []   ## Continue, Save image, Copy summary
var replay_btn: Button
var shown_parts := 99   ## the best-spin replay: how many of its parts are showing so far
var backdrop: Control   ## behind everything: a won run's sunburst, marquee bulbs and PAID marker
var won_now := false
var tall_now := false
var t := 0.0
var vals: Array = []    ## the stat values, as shown
var count_k := 1.0      ## 0 -> 1 while a won run's Take and Markers count up
var next_pop := 0.0


func setup() -> void:
	backdrop = Control.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.draw.connect(_draw_backdrop)
	add_child(backdrop)
	title_lbl = P.label(self, "", P.FONT_HUGE, P.GOLD)
	P.place(title_lbl, Vector2(40, 50))
	msg_lbl = P.label(self, "", P.FONT, P.CREAM)
	msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(msg_lbl, Vector2(42, 96), Vector2(556, 30))
	stats_lbl = P.label(self, "", P.FONT, P.DIM)
	P.place(stats_lbl, Vector2(42, 136))
	values_lbl = P.label(self, "", P.FONT, P.CREAM)
	P.place(values_lbl, Vector2(160, 136))
	btns.append(P.button(self, "Continue", _continue, Vector2(120, 24)))
	P.gold_button(btns[0], true)
	btns.append(P.button(self, "Save image", _save_image, Vector2(100, 24)))
	# A short summary to share, with the whole run as text under it (for playtest notes).
	btns.append(P.button(self, "Copy summary", func():
		DisplayServer.clipboard_set(summary_text() + "\n\n" + main.run.run_report())
		share_lbl.text = "Summary copied: paste it to a friend (the full run report is under it)."
		Sfx.play("click"), Vector2(100, 24)))
	for i in range(3):
		P.place(btns[i], Vector2([42, 170, 278][i], 300))
	share_lbl = P.label(self, "", P.FONT_SMALL, P.DIM)
	share_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(share_lbl, Vector2(42, 330), Vector2(330, 24))
	# Your build: the felt you finished with, your top chips and the best spin's breakdown.
	build_panel = Panel.new()
	build_panel.add_theme_stylebox_override("panel", P.box(P.PANEL, P.LINE, 1))
	P.place(build_panel, Vector2(392, 128), Vector2(240, 214))
	add_child(build_panel)
	build_title = P.label(build_panel, "YOUR BUILD", P.FONT_SMALL, P.GOLD)
	P.place(build_title, Vector2(6, 4))
	tab_btn = P.button(build_panel, "MONEY >", func():
		# BUILD -> MONEY -> GRAPH -> BUILD
		if show_graph:
			_set_view("build")
		elif show_money:
			_set_view("graph")
		else:
			_set_view("money")
		Sfx.play("click"), Vector2(56, 12), P.FONT_SMALL)
	P.place(tab_btn, Vector2(180, 2))
	replay_btn = P.button(build_panel, "REPLAY", func(): replay_best(), Vector2(50, 12), P.FONT_SMALL)
	P.place(replay_btn, Vector2(126, 2))
	# The final felt, as a photo: a cream card, a little tilted, with the run written under it.
	photo = Control.new()
	photo.mouse_filter = Control.MOUSE_FILTER_STOP
	photo.tooltip_text = "Click to save this photo"
	photo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	photo.draw.connect(_draw_photo)
	photo.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			save_photo())
	build_panel.add_child(photo)
	felt_view = FeltView.new()
	felt_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	felt_view.scale = Vector2(PHOTO_K, PHOTO_K)
	P.place(felt_view, Vector2(PHOTO_PAD, PHOTO_PAD))
	photo.add_child(felt_view)
	build_canvas = Control.new()
	build_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	P.place(build_canvas, Vector2(6, BUILD_Y), Vector2(228, 112))
	build_canvas.draw.connect(_draw_build)
	build_panel.add_child(build_canvas)
	relayout(P.portrait)


## Portrait: the verdict and stats on top, your build under them, the buttons at the bottom.
func relayout(tall: bool) -> void:
	tall_now = tall
	title_lbl.add_theme_font_size_override("font_size", P.FONT_BIG if tall else P.FONT_HUGE)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if tall else TextServer.AUTOWRAP_OFF
	if tall:
		P.place(title_lbl, Vector2(16, 24), Vector2(328, 40))
		P.place(msg_lbl, Vector2(16, 70), Vector2(328, 44))
		P.place(stats_lbl, Vector2(16, 120))
		P.place(values_lbl, Vector2(134, 120))
		P.place(build_panel, Vector2(60, 330))
		for i in range(3):
			P.place(btns[i], Vector2([16, 142, 250][i], 556))
		P.place(share_lbl, Vector2(16, 594), Vector2(328, 40))
	else:
		P.place(title_lbl, Vector2(22, 14), Vector2(596, 30))
		P.place(msg_lbl, Vector2(24, 52), Vector2(592, 30))
		P.place(stats_lbl, Vector2(24, 96))
		P.place(values_lbl, Vector2(142, 96))
		P.place(build_panel, Vector2(384, 96), Vector2(240, 214))
		for i in range(3):
			P.place(btns[i], Vector2([24, 152, 260][i], 322))
		P.place(share_lbl, Vector2(384, 326), Vector2(240, 24))


func refresh() -> void:
	var s: Dictionary = main.last_summary
	var won: bool = s.get("won", false)
	title_lbl.text = ("THE OWNER FALLS" if main.run.acts == 2 else "YOU MADE IT") if won else "THE HOUSE COLLECTS"
	title_lbl.add_theme_color_override("font_color", P.GOLD if won else P.DANGER)
	won_now = won
	t = 0.0
	next_pop = 0.6
	set_process(won)
	backdrop.queue_redraw()
	if won and not main.fast_ui:
		# The title drops in big and lands, coins rain and the Take counts up.
		title_lbl.pivot_offset = title_lbl.size / 2.0
		title_lbl.scale = Vector2(2.2, 2.2)
		title_lbl.modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(title_lbl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(title_lbl, "modulate:a", 1.0, 0.2)
		get_tree().create_timer(0.3).timeout.connect(func():
			if is_visible_in_tree():
				main.shake(4.0, 0.2)
				main.fx.coin_rain(70)
				main.buzz("big")
				Sfx.play("jackpot"))
		count_k = 0.0
		var ct := create_tween()
		ct.tween_interval(0.5)
		ct.tween_method(_set_count, 0.0, 1.0, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	else:
		title_lbl.scale = Vector2.ONE
		title_lbl.modulate.a = 1.0
		count_k = 1.0
	msg_lbl.text = main.run.message
	if won and main.run.goal_reached():
		var past: int = main.run.nights_past_goal()
		msg_lbl.text = "%s Take reached on night %d, then %d more night%s before a table beat you." % [P.num(main.run.goal_total()), main.run.goal_night + 1, past, "" if past == 1 else "s"]
	# A clean read of a missed payment: how far short, and what was on the felt.
	var ll: Dictionary = main.last_layout
	if not ll.is_empty() and main.run.phase == RunState.Phase.GAME_OVER:
		var bets := []
		for b in ll.layout:
			bets.append("%s x%d" % [_bet_label(b[0]), b[1]])
		msg_lbl.text += "  Short by %s Take (%s of %s).  Your layout: %s." % [P.num(ll.short), P.num(ll.take), P.num(ll.target), ", ".join(bets) if not bets.is_empty() else "no bets"]
	felt_view.run = main.run
	felt_view.layout()
	felt_view.queue_redraw()
	build_canvas.queue_redraw()
	_set_view("build")
	_fit_photo()
	replay_btn.visible = not main.run.best_spin_info.is_empty()
	if not main.run.best_spin_info.is_empty() and not main.fast_ui:
		get_tree().create_timer(0.8).timeout.connect(replay_best)   # the recap opens on your best spin
	# A won run: Wei and Mei close it with a line about how you won and one about where.
	var ending: Array = s.get("ending", [])
	if won and not ending.is_empty() and not main.fast_ui:
		get_tree().create_timer(2.4).timeout.connect(func():
			if is_visible_in_tree() and not main.dialogue.is_open():
				main.say(ending))
	var seed_txt: String = ("Run code %s" % main.run.my_run_code()) if main.run.challenge == "" and main.run.weekly == "" else ("Seed %d" % main.run.run_seed)
	if main.run.puzzle != "":
		seed_txt = "Puzzle: " + str(preload("res://core/puzzles.gd").get_def(main.run.puzzle).get("name", ""))
	share_lbl.text = "v%s  -  %s%s" % [preload("res://core/version.gd").VERSION, seed_txt, ("  -  " + Content.CHALLENGES[main.run.challenge].name) if main.run.challenge != "" else ("  -  weekly " + main.run.weekly if main.run.weekly != "" else "")]
	if main.run.weekly != "" and main.last_share_code != "":
		share_lbl.text = "Weekly code (copied): %s" % main.last_share_code
		# On Steam: where you stand on today's (or this week's) board, once Steam answers.
		var wk: String = main.run.weekly
		Platform.fetch_board(wk, func(_r):
			if is_instance_valid(self) and visible and Platform.board_line(wk) != "":
				share_lbl.text = Platform.board_line(wk) + "   Code: " + main.last_share_code)
	stats_lbl.text = "\n".join(["Wheel", "Nights cleared", "Total Take", "Best spin", "Star chip", "Goal", "Still to go", "Enforcers beaten" if P.label_size() <= P.FONT else "Beaten", "Markers earned", "Feats", "Next unlock"])
	vals = [
		main.run.felt.board.def.name,
		("%d (endless)" % s.get("nights", 0)) if main.run.endless() else ("%d  (made it on %d)" % [s.get("nights", 0), main.run.goal_night + 1] if main.run.goal_reached() else "%d" % s.get("nights", 0)),
		P.num(s.get("take", 0.0)),
		"+" + P.num(s.get("best_spin", 0.0)),
		_star_text(),
		"%s of %s" % [P.num(minf(float(s.get("paid", 0)), float(s.get("marker", 0)))), P.num(float(s.get("marker", 0)))],
		"MADE IT" if float(s.get("paid", 0)) >= float(s.get("marker", 0)) else P.num(maxf(0.0, float(s.get("marker", 0)) - float(s.get("paid", 0)))),
		_names(s.get("beaten", []), func(e): return Content.ENFORCERS[e].name),
		"%d   (now %d)" % [s.get("markers", 0) + _feat_markers(s.get("feats", [])), main.profile.markers],
		_names(s.get("feats", []), func(f): return Feats.FEATS[f].name),
		_next_unlock(),
	]
	_show_values()


## A won run's Take and Markers tick up from zero (with a chip click as they climb).
func _set_count(k: float) -> void:
	var before := int(float(main.last_summary.get("take", 0.0)) * count_k)
	count_k = k
	if int(float(main.last_summary.get("take", 0.0)) * k) != before and Engine.get_process_frames() % 3 == 0:
		Sfx.play("chip_place", 1.0 + k * 0.8)
	_show_values()


func _show_values() -> void:
	var s: Dictionary = main.last_summary
	var shown := vals.duplicate()
	if count_k < 1.0 and shown.size() > 8:
		shown[2] = P.num(float(s.get("take", 0.0)) * count_k)
		var mk: int = s.get("markers", 0) + _feat_markers(s.get("feats", []))
		shown[8] = "%d" % int(round(mk * count_k))
	values_lbl.text = "\n".join(shown)


func _process(delta: float) -> void:
	if not won_now or not is_visible_in_tree():
		return
	t += delta
	if t >= next_pop and t < 4.0 and not main.fast_ui:
		# Fireworks over the room for the first few seconds.
		next_pop = t + randf_range(0.4, 0.75)
		var at := Vector2(randf_range(0.1, 0.9) * P.W, randf_range(0.08, 0.35) * P.H)
		main.fx.burst(at, 24, [[P.GOLD, P.CREAM], [P.VIOLET, P.CREAM], [P.CYAN, P.GOLD], [P.GOOD, P.CREAM]][randi() % 4], 130.0)
		Sfx.play("win", randf_range(1.3, 1.7))
	backdrop.queue_redraw()


## A won run: a slow gold sunburst from the title, warm light, chasing marquee bulbs round the
## edge, and (on a wide screen) the run's goal ticket stamped MADE IT beside the title.
func _draw_backdrop() -> void:
	var c := backdrop
	if won_now:
		_draw_rays(c)
	P.Chunk.block(c.get_canvas_item(), Rect2(8, 112, 344, 212) if tall_now else Rect2(14, 88, 362, 224), P.PANEL, P.PANEL.darkened(0.4), Color("#120b20"), 3.0, 6)


func _draw_rays(c: Control) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	var o := Vector2(w * (0.5 if tall_now else 0.36), 60.0 if not tall_now else 44.0)
	for i in range(18):
		var a: float = TAU * i / 18.0 + t * 0.12
		var a2: float = a + TAU / 44.0
		c.draw_colored_polygon(PackedVector2Array([o, o + Vector2(cos(a), sin(a)) * 900.0, o + Vector2(cos(a2), sin(a2)) * 900.0]), Color(P.GOLD, 0.06))
	for r in range(4):
		c.draw_circle(o, 40.0 + r * 30.0, Color(P.GOLD, 0.035), true, -1.0, false)
	# Marquee bulbs: every third one lit, chasing round the edge.
	var step := 16.0
	var pts := []
	var x := 6.0
	while x < w - 6.0:
		pts.append(Vector2(x, 5))
		x += step
	var y := 5.0 + step
	while y < h - 6.0:
		pts.append(Vector2(w - 5, y))
		y += step
	x = w - 6.0
	while x > 6.0:
		pts.append(Vector2(x, h - 5))
		x -= step
	y = h - 5.0 - step
	while y > 6.0:
		pts.append(Vector2(5, y))
		y -= step
	var phase := int(t * 8.0)
	for i in range(pts.size()):
		var lit: bool = (i + phase) % 3 == 0
		c.draw_circle(pts[i], 2.5, Color("#3b2414"), true, -1.0, false)
		c.draw_circle(pts[i], 1.8, P.GOLD.lightened(0.4) if lit else Color(P.GOLD, 0.25), true, -1.0, false)
		if lit:
			c.draw_circle(pts[i], 5.0, Color(P.GOLD, 0.18), true, -1.0, false)
	if tall_now:
		return
	# The goal ticket, stamped MADE IT, pinned to the top right.
	var nr := Rect2(Vector2(w - 150, 18), Vector2(120, 64))
	c.draw_set_transform(nr.get_center(), deg_to_rad(4.0), Vector2.ONE)
	var lr := Rect2(-nr.size / 2.0, nr.size)
	c.draw_rect(lr.grow(2), Color(0, 0, 0, 0.5))
	c.draw_rect(lr, Color("#efe2c0"))
	c.draw_rect(lr.grow(-3), Color("#8a6a3a"), false, 1.0)
	var font := P.font()
	var tf := P.title_font()
	var ink := Color("#3a2414")
	Art.text(c, font, Vector2(0, lr.position.y + 14), "THE GOAL", 8, ink, true)
	Art.text(c, font, Vector2(0, lr.position.y + 28), P.num(float(main.last_summary.get("marker", 0))) + " TAKE", 8, Color("#6b1a14"), true)
	c.draw_line(Vector2(lr.position.x + 16, lr.end.y - 12), Vector2(lr.end.x - 16, lr.end.y - 12), Color(ink, 0.6), 1.0)
	c.draw_set_transform(nr.get_center() + Vector2(26, 16), deg_to_rad(-12.0), Vector2(0.8, 0.8))
	var red := Color("#c8302a")
	var sw: float = tf.get_string_size("MADE IT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var box := Rect2(Vector2(-sw / 2.0 - 6, -14), Vector2(sw + 12, 22))
	c.draw_rect(box, red, false, 2.0)
	c.draw_string(tf, Vector2(-sw / 2.0, 3), "MADE IT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, red)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


const PHOTO_K := 0.56      ## the felt's scale inside the photo
const PHOTO_PAD := 4.0     ## the photo's white border (the caption strip is under it)
const PHOTO_CAP := 13.0
const PHOTO_TILT := -0.035 ## radians
const BUILD_Y := 96.0      ## TOP CHIPS starts no higher than this (under the photo)


## Which view the build panel shows: "build" (the photo, top chips, best spin), "money" or "graph".
func _set_view(v: String) -> void:
	show_money = v == "money"
	show_graph = v == "graph"
	build_title.text = {"build": "YOUR BUILD", "money": "WHERE THE MONEY CAME FROM", "graph": "TAKE PER TABLE"}[v]
	tab_btn.text = {"build": "MONEY >", "money": "GRAPH >", "graph": "< BUILD"}[v]
	photo.visible = v == "build"
	build_canvas.position.y = photo_bottom() if v == "build" else 16.0
	build_canvas.size.y = 112.0 if v == "build" else build_panel.size.y - 20.0
	build_canvas.queue_redraw()


## Where TOP CHIPS starts: under the photo (allowing for its tilt).
func photo_bottom() -> float:
	return maxf(BUILD_Y, floorf(photo.position.y + photo.size.y + absf(sin(PHOTO_TILT)) * photo.size.x * 0.5 + 2.0))


## Size the photo to the felt: a border round it, the caption strip under it, tilted about its middle.
func _fit_photo() -> void:
	var rail := 7.0 * PHOTO_K   # the felt's wooden rail is drawn round its squares, outside its size
	felt_view.position = Vector2(PHOTO_PAD + rail, PHOTO_PAD + rail)
	var fs: Vector2 = felt_view.custom_minimum_size * PHOTO_K + Vector2(rail * 2.0, rail * 2.0 + 1.0)
	var ps := Vector2(fs.x + PHOTO_PAD * 2.0, fs.y + PHOTO_PAD + PHOTO_CAP)
	P.place(photo, Vector2(floorf((build_panel.size.x - ps.x) / 2.0), 22), ps)
	photo.pivot_offset = ps / 2.0
	photo.rotation = PHOTO_TILT
	photo.queue_redraw()
	if photo.visible:
		build_canvas.position.y = photo_bottom()


## The run, as written under the photo: the verdict, the wheel and the Take.
func photo_caption() -> String:
	var s: Dictionary = main.last_summary
	var verdict: String = "WON" if s.get("won", false) else "LOST"
	return "%s  -  %s  -  %s TAKE" % [main.run.felt.board.def.name.to_upper(), verdict, P.num(float(s.get("take", 0.0)))]


func _draw_photo() -> void:
	var r := Rect2(Vector2.ZERO, photo.size)
	photo.draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.45))   # its shadow
	photo.draw_rect(r, Color("#f1ead8"))
	photo.draw_rect(Rect2(PHOTO_PAD - 1, PHOTO_PAD - 1, photo.size.x - PHOTO_PAD * 2.0 + 2, photo.size.y - PHOTO_PAD - PHOTO_CAP + 2), Color("#cfc6b0"))
	var font := P.font()
	var cap := photo_caption()
	var fs := 8
	var w: float = font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while w > photo.size.x - 8.0 and fs > 6:
		fs -= 1
		w = font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	photo.draw_string(font, Vector2((photo.size.x - w) / 2.0, photo.size.y - 4.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#2a2420"))
	# A strip of tape at the top.
	photo.draw_rect(Rect2(photo.size.x / 2.0 - 14, -3, 28, 7), Color(1, 0.96, 0.8, 0.55))


## Save just the photo as a PNG (the Pictures folder; a download on the web).
func save_photo() -> void:
	if not photo.visible:
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var xf: Transform2D = photo.get_global_transform_with_canvas()
	var pts := [Vector2.ZERO, Vector2(photo.size.x, 0), photo.size, Vector2(0, photo.size.y)].map(func(p): return xf * p)
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	box = box.grow(4.0).intersection(Rect2(Vector2.ZERO, Vector2(img.get_size())))
	if box.size.x < 4 or box.size.y < 4:
		return
	var cut := img.get_region(Rect2i(box.position.floor(), box.size.ceil()))
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var fname := "rouletter_photo_%s.png" % stamp
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(cut.save_png_to_buffer(), fname, "image/png")
		share_lbl.text = "Saved %s (check your downloads)." % fname
	else:
		DirAccess.make_dir_recursive_absolute("user://pictures")
		var path := "user://pictures/" + fname
		share_lbl.text = ("Photo saved: pictures/%s, in the save folder." % fname) if cut.save_png(path) == OK else "Couldn't save the photo."
		last_photo = path
	Sfx.play("click")


var last_photo := ""   ## where the last photo was saved (the smoke checks it)


## The run graph: a bar per table played (gold: paid, red: lost), the payment marked on each,
## on a log scale so a run's first tables and its last both show. Nights are split by a line.
func _draw_graph(c: Control) -> void:
	var font := P.font()
	var log_rows: Array = main.run.table_log
	if log_rows.is_empty():
		Art.text(c, font, Vector2(0, 10), "No tables played.", 8, P.DIM)
		return
	var gx := 30.0
	var gy := 14.0
	var gw: float = c.size.x - gx - 2.0
	var gh: float = c.size.y - gy - 24.0
	var hi := 1.0
	for r in log_rows:
		hi = maxf(hi, maxf(float(r[2]), float(r[3])))
	var top_e: float = ceilf(log(hi) / log(10.0))
	top_e = maxf(top_e, 1.0)
	var ylog := func(v: float) -> float:
		return gy + gh - gh * clampf((log(maxf(v, 1.0)) / log(10.0)) / top_e, 0.0, 1.0)
	# Gridlines: every power of ten (every few, on long runs), labelled on the left.
	var step: int = maxi(1, int(ceil(top_e / 5.0)))
	for e in range(0, int(top_e) + 1, step):
		var y: float = ylog.call(pow(10.0, e))
		c.draw_rect(Rect2(gx, y, gw, 1), Color(P.DIM, 0.25))
		Art.text(c, font, Vector2(0, y + 3), P.num_short(pow(10.0, e)), 7, P.DIM)
	var n: int = log_rows.size()
	var bw: float = gw / n
	var last_night := -1
	for i in n:
		var r: Array = log_rows[i]
		var x: float = gx + i * bw
		if int(r[0]) != last_night:
			if last_night != -1:
				c.draw_rect(Rect2(x, gy, 1, gh), Color(P.CREAM, 0.25))
			if bw * 3.0 >= 14.0 or int(r[0]) % 2 == 0:
				Art.text(c, font, Vector2(x + 1, gy + gh + 10), "N%d" % (int(r[0]) + 1), 7, P.DIM)
			last_night = int(r[0])
		var lost: bool = str(r[4]) == "LOST"
		var yt: float = ylog.call(float(r[2]))
		var col: Color = P.DANGER if lost else P.GOLD
		yt = minf(yt, gy + gh - 3.0)   # a table that scored nothing still shows a stub
		c.draw_rect(Rect2(x + maxf(1.0, bw * 0.15), yt, maxf(1.0, bw * 0.7), gy + gh - yt), Color(col, 0.85))
		var yp: float = ylog.call(float(r[3]))   # the payment: a cream tick across the bar
		c.draw_rect(Rect2(x, yp, maxf(2.0, bw), 2), P.CREAM)
	c.draw_rect(Rect2(gx, gy + gh, gw, 1), P.DIM)
	# Key.
	var ky: float = c.size.y - 2.0
	c.draw_rect(Rect2(0, ky - 6, 6, 6), P.GOLD)
	Art.text(c, font, Vector2(9, ky), "TAKE", 7, P.CREAM)
	c.draw_rect(Rect2(44, ky - 4, 8, 2), P.CREAM)
	Art.text(c, font, Vector2(55, ky), "PAYMENT", 7, P.CREAM)
	c.draw_rect(Rect2(110, ky - 6, 6, 6), P.DANGER)
	Art.text(c, font, Vector2(119, ky), "LOST", 7, P.CREAM)


func _draw_build() -> void:
	var c := build_canvas
	var run = main.run
	var font := P.font()
	if show_graph:
		_draw_graph(c)
		return
	if show_money:
		var src: Array = run.cash_sources()
		var total := 0
		for x in src:
			total += x[1]
		Art.text(c, font, Vector2(0, 8), "EARNED $%d IN ALL" % total, 8, P.DIM)
		var top: float = maxf(1.0, src[0][1]) if not src.is_empty() else 1.0
		for i in range(mini(src.size(), 12)):
			var y := 14 + i * 14
			Art.text(c, font, Vector2(0, y + 9), src[i][0], 8, P.CREAM)
			c.draw_rect(Rect2(110, y + 3, 70.0 * src[i][1] / top, 5), P.GOOD.darkened(0.2))
			Art.text(c, font, Vector2(186, y + 9), "$%d" % src[i][1], 8, P.GOOD)
		return
	Art.text(c, font, Vector2(0, 8), "TOP CHIPS", 8, P.DIM)
	var top: Array = run.top_contributors(3)
	if top.is_empty():
		Art.text(c, font, Vector2(0, 20), "no chips scored", 8, P.DIM)
	var most: float = maxf(1.0, top[0][1]) if not top.is_empty() else 1.0
	for i in range(top.size()):
		var y := 14 + i * 14
		Art.icon(c, top[i][0] if Content.CHIPS.has(top[i][0]) else "ball:" + top[i][0], Vector2(6, y + 5), 1)
		Art.text(c, font, Vector2(16, y + 9), run.item_title(top[i][0]), 8, P.CREAM)
		var w: float = 50.0 * top[i][1] / most
		c.draw_rect(Rect2(76, y + 3, w, 5), P.GOLD.darkened(0.2))
		Art.text(c, font, Vector2(130, y + 9), "+" + P.num(top[i][1]), 8, P.GOLD)
	var b: Dictionary = run.best_spin_info
	Art.text(c, font, Vector2(0, 62), "BEST SPIN" + ("  +%s on %s" % [P.num(b.take), b.pocket] if not b.is_empty() else ""), 8, P.DIM)
	if not b.is_empty():
		var parts: Array = b.parts
		for i in range(mini(mini(parts.size(), 6), shown_parts)):
			var x := (i % 2) * 116
			var y := 72 + (i / 2) * 12
			var nm: String = str(parts[i][0])
			if nm.length() > 10:   # two columns: long names are cut so they never run into the next
				nm = nm.substr(0, 9) + "."
			Art.text(c, font, Vector2(x, y + 8), nm, 8, P.CREAM)
			Art.text(c, font, Vector2(x + 62, y + 8), parts[i][1], 8, P.VIOLET if parts[i][1].begins_with("x") else P.GOLD)
			if x == 0:
				pass


## The chip that earned the most Take this run.
func _star_text() -> String:
	var top: Array = main.run.top_contributors(1)
	if top.is_empty():
		return "-"
	return "%s  (+%s)" % [main.run.item_title(top[0][0]), P.num(top[0][1])]


## Replay the best spin: its parts land one by one (bets and chips, then each multiplier slams in),
## and the total lands last.
func replay_best() -> void:
	var b: Dictionary = main.run.best_spin_info
	if b.is_empty() or not is_visible_in_tree():
		return
	if show_money or show_graph:
		_set_view("build")
	var parts: Array = b.parts
	shown_parts = 0
	build_canvas.queue_redraw()
	var at: Vector2 = main.fx.local(build_canvas.get_global_transform() * (Vector2(114, 80)))
	for i in range(mini(parts.size(), 6)):
		await get_tree().create_timer(0.35).timeout
		if not is_visible_in_tree():
			return
		shown_parts = i + 1
		build_canvas.queue_redraw()
		var p: Array = parts[i]
		if str(p[1]).begins_with("x"):
			main.fx.banner(str(p[1]) + " " + str(p[0]).to_upper(), P.VIOLET, 0.8, 92, 16)
			main.shake(2.0, 0.12)
			Sfx.play("mult", 1.0 + 0.1 * i)
		else:
			main.fx.burst(at, 10, [P.GOLD, P.CREAM])
			Sfx.play("win", 1.0 + 0.08 * i)
	await get_tree().create_timer(0.4).timeout
	if is_visible_in_tree():
		main.fx.banner("+%s ON %s" % [P.num(b.take), b.pocket], P.GOLD, 1.2, 92, 16)
		Sfx.play("big_win")
	shown_parts = 99


## A few lines to share: the verdict, the wheel and grade, how far it went, the best spin and the star.
func summary_text() -> String:
	var s: Dictionary = main.last_summary
	var run = main.run
	var b: Dictionary = run.best_spin_info
	var lines := ["ROULETTER - %s" % title_lbl.text,
		"%s, Grade %d%s." % [run.felt.board.def.name, run.grade + 1, (" (%s)" % run.weekly) if run.weekly != "" else ""],
		"%d night%s cleared, %s Take in all." % [s.get("nights", 0), "" if s.get("nights", 0) == 1 else "s", P.num(s.get("take", 0.0))]]
	if not b.is_empty():
		var mults: Array = b.parts.filter(func(p): return str(p[1]).begins_with("x")).map(func(p): return "%s %s" % [p[0], p[1]])
		lines.append("Best spin: +%s on %s%s." % [P.num(b.take), b.pocket, (" (" + ", ".join(mults) + ")") if not mults.is_empty() else ""])
	lines.append("Star chip: %s." % _star_text())
	lines.append(("Run code %s (type it into SEED to play this run)" % run.my_run_code()) if run.challenge == "" and run.weekly == "" else "Seed %d" % run.run_seed)
	return "\n".join(lines)


## Save a picture of this summary to share: a download on the web, a PNG in the user folder elsewhere.
func _save_image() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var fname := "rouletter_run_%s.png" % stamp
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), fname, "image/png")
		share_lbl.text = "Saved %s (check your downloads)." % fname
	else:
		var path := "user://" + fname
		if img.save_png(path) == OK:
			share_lbl.text = "Saved to %s" % ProjectSettings.globalize_path(path)
		else:
			share_lbl.text = "Couldn't save the image."
	Sfx.play("click")


func _bet_label(key: String) -> String:
	if key.begins_with("S") and not key.begins_with("SP") and not key.begins_with("ST"):
		return main.run.felt.board.label(int(key.substr(1)))
	return key


func _names(ids: Array, name_of: Callable) -> String:
	if ids.is_empty():
		return "-"
	var out := []
	for i in ids:
		out.append(name_of.call(i))
	var txt := ", ".join(out)
	return txt if txt.length() <= 34 else txt.substr(0, 31) + "..."


func _next_unlock() -> String:
	var nu: Dictionary = main.profile.next_unlock()
	if nu.is_empty():
		return "everything owned"
	var m: int = main.profile.markers
	if m >= nu.cost:
		return "%s (ready at the Pawn Shop)" % nu.name
	var bar := ""
	for i in range(nu.cost):
		bar += "#" if i < m else "-"
	return "%s  [%s] %d/%d" % [nu.name, bar, m, nu.cost]


func _feat_markers(ids: Array) -> int:
	var t := 0
	for i in ids:
		t += Feats.FEATS[i].reward
	return t


func _continue() -> void:
	# The first win of each act gets its card (once).
	var p = main.profile
	var act2_done: bool = p.act2_wins >= 1 and "act2_card" not in p.seen_beats and "act2_free" not in p.seen_beats
	var act_done: bool = p.wins >= 1 and "act1_card" not in p.seen_beats and "free" not in p.seen_beats
	if act2_done:
		p.seen_beats.append("act2_card")
	if act_done:
		p.seen_beats.append("act1_card")
	main.save_profile()
	if act2_done:
		main.go("title", "END OF ACT II", "The house is yours", P.GOLD)
	elif act_done:
		main.go("title", "END OF ACT I", "The Floor Above is waiting", P.GOLD)
	else:
		main.show_screen("title")
