extends Control
## Screen router. Owns the screens, the dialogue overlay, screen shake and the CRT filter.
## Game rules live in res://core; screens only draw state and forward input.

const Ambience := preload("res://scenes/ui/ambience.gd")
const P := preload("res://scenes/ui/palette.gd")
const Tutorial := preload("res://core/tutorial.gd")
const SafeFile := preload("res://core/safe_file.gd")
const Platform := preload("res://core/platform.gd")
const Lang := preload("res://core/lang.gd")
const Coach := preload("res://core/coach.gd")
const Builds := preload("res://core/builds.gd")
const Puzzles := preload("res://core/puzzles.gd")
const BuildReel := preload("res://scenes/ui/build_reel.gd")
const DialogueBox := preload("res://scenes/ui/dialogue_box.gd")
const Backdrop := preload("res://scenes/ui/backdrop.gd")
const TableScene := preload("res://scenes/ui/table_scene.gd")
const FxLayer := preload("res://scenes/ui/fx.gd")
const Payoff := preload("res://scenes/ui/payoff.gd")
const PadCursor := preload("res://scenes/ui/pad_cursor.gd")
const CoachPointer := preload("res://scenes/ui/coach_pointer.gd")
const CoachCard := preload("res://scenes/ui/coach_card.gd")
const CoachDiploma := preload("res://scenes/ui/coach_diploma.gd")
const Lessons := preload("res://core/lessons.gd")
const Transition := preload("res://scenes/ui/transition.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const PauseMenu := preload("res://scenes/ui/pause_menu.gd")
const Shortcuts := preload("res://scenes/ui/shortcuts.gd")
const Controls := preload("res://core/controls.gd")
const Comic := preload("res://scenes/ui/comic.gd")
const RunInfo := preload("res://scenes/ui/run_info.gd")
const NightCard := preload("res://scenes/ui/night_card.gd")
const InfoCard := preload("res://scenes/ui/info_card.gd")
const Story := preload("res://core/story.gd")
const Content := preload("res://core/content.gd")
const Lore := preload("res://core/lore.gd")
const Preview := preload("res://core/preview.gd")
const RunState := preload("res://core/run_state.gd")
const Showcase := preload("res://core/showcase.gd")
const Balls := preload("res://core/balls.gd")
const Wheels := preload("res://core/wheels.gd")
const Profile := preload("res://core/profile.gd")
const Feats := preload("res://core/feats.gd")

const SCREENS := {
	"card": preload("res://scenes/screens/card_screen.gd"),
	"title": preload("res://scenes/screens/title_screen.gd"),
	"select": preload("res://scenes/screens/select_screen.gd"),
	"table": preload("res://scenes/screens/table_screen.gd"),
	"shop": preload("res://scenes/screens/shop_screen.gd"),
	"end": preload("res://scenes/screens/end_screen.gd"),
	"pawn": preload("res://scenes/screens/pawn_screen.gd"),
	"casebook": preload("res://scenes/screens/casebook_screen.gd"),
	"options": preload("res://scenes/screens/options_screen.gd"),
	"credits": preload("res://scenes/screens/credits_screen.gd"),
}

var run
var profile
var frame: Control  ## the play area (640x360, longer on long phones), centred in whatever window we get
var home_scene      ## the live table behind the home screen, filling the whole window
var rotor: Control      ## holds the room and the play area; turned a quarter when the orientation lock asks
var top_rotor: Control  ## the same for the loading cards
var turned := 0         ## quarter turns applied (0, 1 or -1)
var backdrop        ## the out-of-focus room behind every screen (scenes/ui/backdrop.gd)
var stage: Control
var screens: Dictionary = {}
var current: String = ""
var dialogue
var fx
var crt: CanvasLayer
var transition
var payoff               ## the "you made it" ceremony when the run's goal is reached (scenes/ui/payoff.gd)
var pad                  ## the controller cursor (scenes/ui/pad_cursor.gd)
var pointer              ## the guided run's pulsing frame on the thing to touch (scenes/ui/coach_pointer.gd)
var veil: ColorRect    ## the warm dip between screens (show_screen)
var pause
var shortcuts              ## the ? / F1 card: every key for this screen
var comic                  ## the Enforcer comic, the first time you meet each one (scenes/ui/comic.gd)
var night_card   ## tonight's three tables (scenes/ui/night_card.gd)
var info_panel   ## the run at a glance: rules, felt chips, bag (scenes/ui/run_info.gd)
var card   ## the pop-up info card for chips, rules and vouchers (scenes/ui/info_card.gd)
var pin_card   ## a card pinned in place (P or middle-click while a card shows), till P again
var options_return := ""   ## screen the Options screen goes back to (when opened mid-run)
var fast_ui := false
var shake_t := 0.0
var shake_amt := 0.0
var pending_lines: Array = []
var last_summary: Dictionary = {}
var last_clear: Dictionary = {}    ## the last table_cleared info, for the reward tally
var last_layout: Dictionary = {}   ## the bets on the felt when a table was missed (end screen)
var run_feats: Array = []          ## Feats earned during the current run (end screen)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var game := get_node_or_null("/root/Game")
	if game != null:
		run = game.run
		profile = game.profile
		fast_ui = game.fast_ui
	else:
		run = RunState.new()
		profile = Profile.new()
	P.apply_theme(str(profile.settings.get("theme", P.DEFAULT_THEME)))
	P.set_readable(bool(profile.settings.get("readable_font", false)))
	Controls.load_from(profile.settings.get("controls", {}))
	theme = P.make_theme()
	P.text_level = int(profile.settings.get("text_size", 1))
	P.touch = DisplayServer.is_touchscreen_available() or "touch" in OS.get_cmdline_user_args()
	apply_styles()
	Ambience.seasonal_on = bool(profile.settings.get("seasonal", true))
	Sfx.voice_on = bool(profile.settings.get("voice", true))
	InfoCard.profile_ref = profile   # "works well with" hints name only items this profile has seen
	if not bool(profile.settings.get("fullscreen", true)):   # they chose a window last time
		_apply_window(false)
	Lang.apply(Lang.wanted(str(profile.settings.get("lang", "en"))))
	Platform.start()   # Steam, in the Steam build: Feats already earned become achievements
	Platform.sync(profile.feats)
	rotor = Control.new()
	rotor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rotor)
	backdrop = Backdrop.new()
	rotor.add_child(backdrop)
	home_scene = TableScene.new()
	home_scene.visible = false
	rotor.add_child(home_scene)
	frame = Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = Vector2(640, 360)
	rotor.add_child(frame)
	resized.connect(_recenter)
	_recenter()
	stage = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(stage)
	for k in SCREENS:
		var s: Control = SCREENS[k].new()
		s.set("main", self)
		s.set_anchors_preset(Control.PRESET_FULL_RECT)
		s.visible = false
		stage.add_child(s)
		s.call("setup")
		screens[k] = s
	_fit_screens()
	pointer = CoachPointer.new()
	frame.add_child(pointer)
	payoff = Payoff.new()
	frame.add_child(payoff)
	payoff.setup(self)
	night_card = NightCard.new()
	frame.add_child(night_card)
	night_card.setup(self)
	fx = FxLayer.new()
	fx.z_index = 50   # above everything on the screens (the wheel and the spotlight raise their own z)
	frame.add_child(fx)
	fx.quip_fit = func() -> Dictionary:   # landscape: bubbles keep off the table's and the Cage's buttons
		if coach != null and coach.visible and (P.portrait or current == "shop"):   # over the coach's card, not on it
			return {"lift": P.H - coach.box.position.y + 6.0}
		if P.portrait:   # upright, the Cage's bottom bar is NEXT TABLE: speak from above it
			return {"lift": 60.0} if screens.has("shop") and screens.shop.visible else {}
		if screens.has("table") and screens.table.visible:
			return {"w": 108.0}
		if screens.has("shop") and screens.shop.visible:
			return {"w": 270.0, "inline": true}
		return {}
	apply_particles()
	card = InfoCard.new()
	card.z_index = 60
	frame.add_child(card)
	pin_card = InfoCard.new()
	pin_card.z_index = 59
	frame.add_child(pin_card)
	dialogue = DialogueBox.new()
	dialogue.z_index = 60
	frame.add_child(dialogue)
	pointer.dialogue = dialogue
	coach = CoachCard.new()
	coach.z_index = 44   # over the screens and the wheel, under the callouts
	frame.add_child(coach)
	coach.pressed_ok.connect(_coach_ok)
	coach.pressed_skip.connect(func():
		if not tutorial_on():
			notes = []
			set_option("tutorial", false)
			fx.toast("TIPS OFF", "Turn them back on in Options")
		else:
			skip_tutorial())
	pad = PadCursor.new()   # controller play: a cursor the stick drives (scenes/ui/pad_cursor.gd)
	pad.main = self
	add_child(pad)
	info_panel = RunInfo.new()
	info_panel.main = self
	info_panel.z_index = 60
	frame.add_child(info_panel)
	pause = PauseMenu.new()
	pause.main = self
	pause.z_index = 70
	frame.add_child(pause)
	shortcuts = Shortcuts.new()
	shortcuts.main = self
	shortcuts.z_index = 75
	frame.add_child(shortcuts)
	comic = Comic.new()
	comic.main = self
	comic.z_index = 72
	frame.add_child(comic)
	crt = CanvasLayer.new()
	crt.layer = 10
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/crt.gdshader")
	rect.material = mat
	crt.add_child(rect)
	add_child(crt)
	crt.visible = profile.settings.crt
	Sfx.set_volumes(profile.settings.music, profile.settings.sfx)
	apply_speed()
	Sfx.play_music.call_deferred("title")
	# The band's other tunes are synthesised a little later, one at a time, so nothing hitches.
	for i in range(3):
		var tk: String = ["lounge", "enforcer", "act2"][i]
		get_tree().create_timer(3.0 + 2.0 * i).timeout.connect(func(): Sfx.preload_track(tk))
	var tl := CanvasLayer.new()
	tl.layer = 9
	top_rotor = Control.new()
	top_rotor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(top_rotor)
	transition = Transition.new()
	top_rotor.add_child(transition)
	# A soft fade between screens (a quick dip, not a hard cut).
	veil = ColorRect.new()
	veil.color = Color(0.03, 0.015, 0.01, 0.0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_rotor.add_child(veil)
	add_child(tl)
	_recenter()
	lock_screen()
	run.changed.connect(_on_run_changed)
	run.table_cleared.connect(_on_table_cleared)
	run.run_ended.connect(_on_run_ended)
	# The home screen's live table is the title now: the game opens on it through a loading card.
	_watch_page()
	var reopen: String = str(game.reopen) if game != null else ""
	if reopen != "":   # rebuilt for a new theme: straight back to where the player was
		game.reopen = ""
		show_screen("title")
		if reopen == "options":
			open_options()
	elif fast_ui:
		show_screen("title")
	elif session_was_open() and has_saved_run():   # the app was closed mid-run: straight back in
		show_screen("title")
		transition.cover_then_reveal("ROULETTER", "Back at your table")
		(func():
			continue_run()
			fx.toast("WELCOME BACK", "Picked up where you left off.")).call_deferred()
	else:
		show_screen("title")
		transition.cover_then_reveal("ROULETTER", "The Gilded Ace")
		transition.tip = "Shuffling the deck..."   # the boot splash's line, so the hand-over is seamless


## The part of the window that's really on screen, as fractions of it: {top, height, width}.
## On phones the browser can make the page taller than what's visible (iPhone Safari's bars);
## the web build measures window.visualViewport to find out. 1.0 everywhere else.
var visible_frac := {"top": 0.0, "height": 1.0, "width": 1.0, "safe_top": 0.0, "safe_bottom": 0.0}   ## safe_*: status bar / home indicator
var _view_poll := 0.0


## Fit the 640x360 play area into the visible part of the window, clear of the phone's status
## bar and home indicator, and centre it there. Only a Screen fit below 100% pins it to the top
## (the player asked for room underneath). The room behind still fills the whole screen.
## Options > Screen orientation can lock a phone to one layout: held the other way, everything
## (the room, the play area and the loading cards) turns a quarter so it stays upright in the hand.
func _recenter() -> void:
	if rotor == null:
		return
	var fit: float = clampf(float(profile.settings.get("fit", 1.0)), Profile.FIT_MIN, 1.0) if profile != null else 1.0
	var st: float = float(visible_frac.get("safe_top", 0.0))
	var sb: float = float(visible_frac.get("safe_bottom", 0.0))
	var vis_pos := Vector2(0, size.y * (visible_frac.top + st))
	var vis_size := Vector2(size.x * visible_frac.width, size.y * maxf(0.5, visible_frac.height - st - sb))
	var device_tall: bool = vis_size.y > vis_size.x * 1.05
	var lock := orientation_lock()
	var tall: bool = (device_tall if lock == 0 else lock == 2) and _screen_has_portrait()
	turned = 0
	if lock != 0 and tall != device_tall:
		turned = _turn_dir(device_tall)
	_set_turn()
	if turned != 0:   # the play area lives in the turned room: its size, all of it on show
		vis_pos = Vector2.ZERO
		vis_size = rotor.size
	# A long phone gets a longer play area (no bars down the sides, or above and below):
	# the short side stays 360, the long one grows to the screen's shape, up to P.MAX_LONG.
	var long_side: float = 640.0
	if vis_size.x > 0.0 and vis_size.y > 0.0:
		long_side = clampf(floor(360.0 * (vis_size.y / vis_size.x if tall else vis_size.x / vis_size.y)), 640.0, P.MAX_LONG)
	_set_portrait(tall, long_side)
	var dim := Vector2(P.W, P.H)
	# Landscape never scales up (the window always gives at least 640x360); portrait fills the width.
	var s: float = minf(vis_size.x / dim.x, vis_size.y / dim.y) * fit
	if not P.portrait and turned == 0:
		s = minf(1.0, s)
	frame.scale = Vector2(s, s)
	var used := dim * s
	var x: float = vis_pos.x + (vis_size.x - used.x) / 2.0
	var y: float = vis_pos.y + ((vis_size.y - used.y) / 2.0 if fit >= 0.999 else 0.0)
	frame.position = Vector2(x, y).floor()
	if home_scene != null:
		home_scene.fill(rotor.size, Rect2(frame.position, dim * s), s, P.portrait)


## The screen orientation setting: 0 follows the device, 1 keeps landscape, 2 keeps portrait.
func orientation_lock() -> int:
	return clampi(int(profile.settings.get("orientation", 0)), 0, 2) if profile != null else 0


## Which way to turn the game (+1 a quarter clockwise, -1 anticlockwise) so it's upright for
## someone holding the phone the way the lock asks. The browser says which way the screen turned.
func _turn_dir(device_tall: bool) -> int:
	var angle := 0
	if OS.has_feature("web"):
		var a = JavaScriptBridge.eval("(screen.orientation && screen.orientation.angle) || window.orientation || 0", true)
		if a is float or a is int:
			angle = posmod(int(a), 360)
	if device_tall:   # upright phone, landscape game: the phone will be turned anticlockwise
		return -1 if angle == 180 else 1
	return 1 if angle == 270 else -1   # phone on its side, portrait game


## Turn the room (and the loading-card layer) by `turned` quarters inside the window.
func _set_turn() -> void:
	var real := size
	var v: Vector2 = real if turned == 0 else Vector2(real.y, real.x)
	var at := Vector2.ZERO
	if turned == 1:
		at = Vector2(real.x, 0)
	elif turned == -1:
		at = Vector2(0, real.y)
	for r in [rotor, top_rotor]:
		if r == null:
			continue
		r.size = v
		r.rotation = turned * PI / 2.0
		r.position = at


## Ask the browser to hold the screen still too (Android in full screen or installed; iPhones
## refuse, and the in-game turn does the job there).
func lock_screen() -> void:
	if not OS.has_feature("web"):
		return
	var mode: String = ["", "landscape", "portrait"][orientation_lock()]
	if mode == "":
		JavaScriptBridge.eval("try{screen.orientation&&screen.orientation.unlock&&screen.orientation.unlock()}catch(e){}", true)
	else:
		JavaScriptBridge.eval("try{var p=screen.orientation&&screen.orientation.lock&&screen.orientation.lock('%s');p&&p.catch&&p.catch(function(){})}catch(e){}" % mode, true)


## Does the screen on show have a portrait layout yet? (Screens without one keep landscape.)
func _screen_has_portrait() -> bool:
	return screens.has(current) and screens[current].has_method("relayout")


## Screens with a fluid layout (`fluid` = true) fill the whole frame; the rest keep the base
## 640x360 (360x640) area, centred in it.
func _fit_screens() -> void:
	var b: Vector2 = P.base()
	for k in screens:
		var s: Control = screens[k]
		if s.get("fluid") == true:
			s.set_anchors_preset(Control.PRESET_FULL_RECT)
			s.position = Vector2.ZERO
			s.size = frame.size
		else:
			s.set_anchors_preset(Control.PRESET_TOP_LEFT)
			s.position = ((frame.size - b) / 2.0).floor()
			s.size = b


## Small labels (P.label at 8px) follow the text size, which depends on the option and the shape.
func resize_labels() -> void:
	if not is_inside_tree():
		return
	for l in get_tree().get_nodes_in_group("label_text"):
		l.add_theme_font_size_override("font_size", P.label_size())


## Switch the play area between 640x360 and 360x640, and re-lay out everything on it.
func _set_portrait(on: bool, long_side: float = 640.0) -> void:
	var want := Vector2(360.0, long_side) if on else Vector2(long_side, 360.0)
	if on == P.portrait and frame.size == want and P.W == want.x and P.H == want.y:
		return
	P.portrait = on
	P.W = want.x
	P.H = want.y
	frame.size = want
	_fit_screens()
	resize_labels()
	for k in screens:
		if screens[k].has_method("relayout"):
			screens[k].relayout(on)
	for o in [dialogue, pause, info_panel, shortcuts, comic]:
		if o != null:
			o.relayout()
	if info_panel != null and info_panel.visible:
		info_panel.refresh()
	if night_card != null and night_card.visible:
		night_card.size = Vector2(P.W, P.H)
	if card != null:
		card.hide_card()
	_upright_tip()


var _tipped_upright := false   ## the "turn it upright" tip shows once a session


## A phone held sideways gets the cramped landscape layout: suggest turning it upright, once.
func _upright_tip() -> void:
	if _tipped_upright or P.portrait or orientation_lock() != 0 or fx == null or not DisplayServer.is_touchscreen_available():
		return
	_tipped_upright = true
	fx.toast("TIP", "Turn your phone upright: the table fits better.")


## Web only: ask the page how much of the canvas is actually visible.
func _measure_view() -> void:
	if not OS.has_feature("web"):
		return
	# JavaScriptBridge only hands back plain values, so the page answers with
	# "height,top,width[,safeTop,safeBottom]". The page's rlView (export_presets.cfg) knows about
	# Home Screen apps and the safe areas; older pages fall back to the visual viewport.
	var raw = JavaScriptBridge.eval("(function(){if(window.rlView)return window.rlView();var v=window.visualViewport;var h=window.innerHeight||1,w=window.innerWidth||1;" +
		"if(!v)return '1,0,1';return [Math.min(1,v.height/h),Math.max(0,v.offsetTop/h),Math.min(1,v.width/w)].join(',');})()", true)
	if not (raw is String):
		return
	var r: PackedStringArray = raw.split(",")
	if r.size() < 3:
		return
	var nf := {"top": clampf(float(r[1]), 0.0, 0.5), "height": clampf(float(r[0]), 0.5, 1.0), "width": clampf(float(r[2]), 0.5, 1.0),
		"safe_top": clampf(float(r[3]), 0.0, 0.15) if r.size() > 3 else 0.0, "safe_bottom": clampf(float(r[4]), 0.0, 0.15) if r.size() > 4 else 0.0}
	var moved := false
	for k in nf:
		moved = moved or absf(float(nf[k]) - float(visible_frac.get(k, 0.0))) > 0.005
	if moved:
		visible_frac = nf
		_recenter()


## A line of screen measurements for the title screen's version tap (web only): what the page
## reports, so a phone that still doesn't fit can be diagnosed from a screenshot.
func screen_info() -> String:
	var page := ""
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("window.rlInfo ? window.rlInfo() : ''", true)
		page = str(r) if r is String else ""
	return "%s  game %dx%d  vis %.2f/%.2f safe %.3f/%.3f" % [page, int(size.x), int(size.y), visible_frac.top, visible_frac.height,
		float(visible_frac.get("safe_top", 0.0)), float(visible_frac.get("safe_bottom", 0.0))]


func _on_run_changed() -> void:
	if screens.has(current) and screens[current].visible:
		screens[current].call("refresh")


func show_screen(n: String) -> void:
	if fx != null and fx.finale != null:
		fx.finale.stop()
	if fx != null:
		fx.away = not (n in ["table", "shop", "end"])
	if fx != null and fx.away:
		fx.quips.clear()   # table talk stays at the table
		fx.clear_callouts()
		fx.clear_stamps()
	if n == "title" and P.theme_id != str(profile.settings.get("theme", P.DEFAULT_THEME)) and is_inside_tree():
		rebuild_ui("")   # a theme picked mid-run takes over once you're home
		return
	for s in screens.values():
		s.visible = false
	if pin_card != null:
		pin_card.hide_card()   # a pin belongs to the screen it was pinned on
	if backdrop != null:   # tonight's room lights the casino behind play
		backdrop.room = run.room() if n in ["table", "shop"] and run != null else {}
	var changed: bool = current != n
	current = n
	P.menu_cap = not (n in ["table", "shop"])
	resize_labels()
	if home_scene != null:
		home_scene.visible = n == "title"
	_apply_motion()
	if card != null:
		card.hide_card()
	if changed and veil != null and not fast_ui and speed() < Profile.SPEEDS.size() - 1:
		veil.color.a = 0.75
		var tw := create_tween()
		tw.tween_property(veil, "color:a", 0.0, 0.22)
	screens[n].visible = true
	_recenter()
	screens[n].call("refresh")
	if n == "shop" and changed:
		Preview.clear()   # the next table is a new felt: old layouts never come back
	if n == "table" or n == "shop":
		save_run()
		set_session_open(true)
	if n != "card":
		Sfx.play_music(music_for(n))
		Platform.set_presence(Platform.presence_text(n, run if n in ["table", "shop"] else null))
	if n != "table":
		Sfx.set_tension(0.0)
		Sfx.set_build(3)   # the whole band, away from the table


# --- Run saves: the run in progress is kept next to the profile ---------------------------

func run_save_path() -> String:
	return profile.save_path.get_basename() + "_run.save"


func save_run() -> void:
	if in_demo():   # a demo felt is never saved (the real run's save stays as it was)
		return
	if not fast_ui or profile.save_path != Profile.DEFAULT_PATH:
		run.save_to(run_save_path())


# --- Coming back after the app was closed mid-run -----------------------------------------------
# A Home Screen web app can be closed by the phone at any moment (memory, a call, swiping away).
# A small flag file says a run was open; if it's still there at launch, the run picks straight
# back up instead of waiting on the title screen.

func session_flag_path() -> String:
	return profile.save_path.get_basename() + "_session.flag"


func set_session_open(open: bool) -> void:
	if fast_ui and profile.save_path == Profile.DEFAULT_PATH:
		return
	var path := session_flag_path()
	if open:
		if not FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f != null:
				f.store_string("1")
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func session_was_open() -> bool:
	return FileAccess.file_exists(session_flag_path())


var _page_cb = null   ## (keeps the browser callback alive)


## On the web: save the moment the page is hidden (switching apps, locking the phone), because
## iOS may close a hidden Home Screen app without warning.
func _watch_page() -> void:
	if not OS.has_feature("web"):
		return
	_page_cb = JavaScriptBridge.create_callback(func(_args):
		if run != null and current in ["table", "shop"]:
			save_run()
		save_profile())
	var doc = JavaScriptBridge.get_interface("document")
	var win = JavaScriptBridge.get_interface("window")
	if doc != null:
		doc.addEventListener("visibilitychange", _page_cb)
	if win != null:
		win.addEventListener("pagehide", _page_cb)


## Closing the window, alt-tabbing away, the Steam overlay quitting the game, a Deck suspending:
## save first, so nothing since the last spin is lost.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		save_now()


func save_now() -> void:
	if profile == null:
		return
	if run != null and current in ["table", "shop"]:
		save_run()
	save_profile()


func has_saved_run() -> bool:
	return SafeFile.exists(run_save_path())


func delete_saved_run() -> void:
	set_session_open(false)
	SafeFile.remove(run_save_path())   # with its backup, so a deleted run can't come back


func continue_run() -> void:
	_drop_tutorial()
	if run.load_from(run_save_path()):
		run_feats = []
		Sfx.play("click")
		route()
	else:
		delete_saved_run()
		screens.title.refresh()


## Switch screens behind a themed loading card (title + subtitle), or instantly when the
## card is empty or the UI runs in fast mode. Queued story lines play once the card lifts.
## The band's tune for a screen: the title tune in the menus, the lounge at the tables (a minor
## key upstairs, from night 5), the Enforcer's theme at his table, victory after a won run.
func music_for(n: String) -> String:
	if n == "end":
		return "victory" if last_summary.get("won", false) else "title"
	if n in ["table", "shop"] and run != null:
		if n == "table" and not run.table.is_empty() and run.table.boss:
			return "enforcer"
		return "act2" if run.upstairs() else "lounge"
	return "title"


func go(n: String, title: String = "", subtitle: String = "", accent: Color = P.GOLD, who: String = "") -> void:
	if title == "" or fast_ui or not profile.settings.cards:
		show_screen(n)
		_flush_lines()
		return
	transition.play(title, subtitle, func():
		show_screen(n)
		_flush_lines.call_deferred(), accent, who,
		run.room() if n in ["table", "shop"] and run != null else {},
		n == "table" and who == "" and run != null and run.table_idx == 0 and int(run.table.get("spins_used", 0)) == 0)


func _flush_lines() -> void:
	if not pending_lines.is_empty():
		var lines := pending_lines
		pending_lines = []
		say(lines, func(): tutorial_prompt.call_deferred())   # the guides' next step waits for these


## Skip the table you're at (scenes/ui/night_card.gd, or the table's SKIP button): its reward,
## a toast, and on to the next table.
func skip_table() -> Dictionary:
	var info: Dictionary = run.skip_table()
	if info.is_empty():
		return info
	Sfx.play("chip_place", 0.7)
	fx.toast("SKIPPED: " + str(info.name).to_upper(), info.text)
	save_run()
	return info


## The card shown before a table: night and table name, or the Enforcer's name and rule.
func table_card() -> Array:
	if run.puzzle != "":
		var pz: Dictionary = Puzzles.get_def(run.puzzle)
		return ["PUZZLE", "%s  -  pay %s  -  the balls: %s" % [pz.get("name", ""), P.num(run.table.target), ", ".join(run.puzzle_pockets.map(func(x): return str(run.felt.board.label(int(x)))))], P.CYAN]
	if run.table.boss:
		var e: Dictionary = Content.ENFORCERS[run.table.enforcer]
		return ["NIGHT %d" % (run.night + 1), "%s  -  %s" % [e.name, e.desc], P.DANGER if not e.get("final", false) else P.GOLD, e.name]
	if run.upstairs() and run.table_idx == 0:
		return ["NIGHT %d" % (run.night + 1), "%s  -  %s  -  pay %s" % [run.room().name, run.table_name(), P.num(run.table.target)], P.VIOLET]
	if run.table_idx == 0 and run.goal_reached():
		return ["NIGHT %d" % (run.night + 1), "%s table  -  pay %s  -  playing on" % [run.table_name(), P.num(run.table.target)], P.GOOD]
	if run.table_idx == 0:
		return ["NIGHT %d" % (run.night + 1), "%s  -  %s table  -  pay %s" % [run.room().name, run.table_name(), P.num(run.table.target)], P.GOLD]
	return ["NIGHT %d" % (run.night + 1), "%s table  -  pay %s" % [run.table_name(), P.num(run.table.target)], P.GOLD]


## Go wherever the run's phase says, then play any queued story lines.
func route() -> void:
	match run.phase:
		RunState.Phase.TABLE:
			var card := table_card()
			var to_table := func(): go("table", card[0], card[1], card[2], card[3] if card.size() > 3 else "")
			# A new night opens on its night map, the boss last; so does any table you could
			# skip (a choice to make, so it shows even with cards off).
			var fresh_table: bool = int(run.table.get("spins_used", 0)) == 0 and not run.table.get("intro_seen", false)
			if fresh_table and not fast_ui and not tutorial_on() and run.puzzle == "" \
					and ((run.table_idx == 0 and profile.settings.cards) or run.can_skip()):
				run.table.intro_seen = true
				night_card.open(to_table)
			else:
				to_table.call()
		RunState.Phase.SHOP:
			var names := []
			if tutorial_on():   # the guided night's kit stands in for the night's free chip
				run.shop.offer = []
			if tutorial_on():
				tutorial_did("shop")
				_guide_shop()
			else:
				_queue_debrief()
				if Story.TUTORIAL.shop.id not in profile.seen_beats:
					_queue_scene(Story.TUTORIAL.shop)
			for it in run.shop.stock:
				profile.note_seen(it.id)
			for v in run.shop.vendors:
				names.append(Content.VENDORS[v].name)
			if not tutorial_on():
				_vendor_quip(run.shop.vendors)
			if run.overflow > 0:
				tip("spare")
			if run.shop.stock.any(func(it): return it.get("flaw", "") != ""):
				tip("flaw")
			if run.shop.stock.any(func(it): return it.type == "trick"):
				tip("trick")
			if run.shop.stock.any(func(it): return it.type in ["chip", "upgrade", "rule"] and Content.rarity_of(it.id) != "common"):
				tip("rarity")
			if run.just_reached:   # the goal's reached: stamp it, then the house lets you play on
				run.just_reached = false
				var cage_line := " and ".join(names) + (" is open" if names.size() == 1 else " are open")
				var on_done := func():
					go("shop", "PLAY ON", cage_line, P.GOOD)
					quip("Uncle Wei", "You made it! Nobody leaves a winning table, though.", 1.4)
				if fast_ui:
					on_done.call()
				else:
					Sfx.play_music("victory")
					payoff.play(run.goal_total(), run.felt.board.def.name, "The house lets you play on, until a table beats you.", on_done)
			else:
				go("shop", "THE CAGE", " and ".join(names) + (" is open" if names.size() == 1 else " are open"), P.GOLD)
		_:
			if tutorial_on():   # the guided night ends with the run
				end_tutorial()
			if run.phase == RunState.Phase.VICTORY:
				go("end", "THE OWNER FALLS" if run.acts == 2 else "YOU MADE IT", "The Floor Above is yours, for tonight" if run.acts == 2 else "Mr. Vance almost smiles", P.GOOD)
			elif run.goal_reached():
				go("end", "LAST CALL", "%s Take, and %d more night%s on top" % [P.num(run.goal_total()), run.nights_past_goal(), "" if run.nights_past_goal() == 1 else "s"], P.GOOD)
			else:
				go("end", "LAST CALL", "%s Take short of %s" % [P.num(run.goal_left()), P.num(run.goal_total())], P.DANGER)


func begin_flow() -> void:
	_drop_tutorial()
	show_screen("select")


## The wheel screen with a run code typed in (the Casebook's PLAY AGAIN).
func replay_code(code: String) -> void:
	begin_flow()
	var sel = screens.get("select")
	if sel != null and sel.get("seed_edit") != null:
		sel.seed_edit.text = code
		sel.seed_edit.text_changed.emit(code)


## opts: {seed (0 = random), challenge, starter, weekly}
var last_share_code := ""   ## the weekly run just finished, as a code to share


func start_run(wheel: String, acts: int = 1, grade: int = 0, opts: Dictionary = {}) -> void:
	end_demo()
	var seed_v: int = opts.get("seed", 0)
	if seed_v == 0:
		seed_v = (int(Time.get_unix_time_from_system()) ^ randi()) % 1000000000
	var g: int = grade if opts.get("weekly", "") != "" or opts.get("challenge", "") != "" else mini(grade, profile.max_grade())
	opts = opts.duplicate()
	opts.new_player = opts.get("new_player", false) or (profile.best_night == 0 and profile.wins == 0)
	Preview.clear()
	if opts.get("puzzle", "") != "":
		run.start_puzzle(Puzzles.get_def(str(opts.puzzle)))
	else:
		run.start_run(seed_v, wheel, profile.unlocked, acts, g, opts)
	drop_notes()
	run_feats = []
	last_layout = {}
	Sfx.play("click")
	# A brand-new player's first run on the European wheel is guided, one step at a time.
	tutorial = null
	_tut_said = -1
	if opts.get("puzzle", "") == "":   # Wei and Mei sit down with you
		meet("wei")
		meet("mei")
	if opts.get("puzzle", "") != "":
		pass   # a puzzle explains itself
	elif opts.get("guided", false) or (Tutorial.DONE_ID not in profile.seen_beats and tutorial_enabled() and wheel == "french" and opts.get("challenge", "") == "" \
			and opts.get("weekly", "") == "" and opts.get("starter", "") == ""):
		tutorial = Tutorial.new()
		tutorial.run_seed = run.run_seed
		tutorial.wheel_id = run.wheel_id
		run.table_offer = []
	elif Story.TUTORIAL.table.id not in profile.seen_beats:
		_queue_scene(Story.TUTORIAL.table)
	var card := table_card()
	go("table", card[0], card[1], card[2], card[3] if card.size() > 3 else "")


## Check Feats for an event and pay out any newly earned ones.
func check_feats(event: String, ctx: Dictionary) -> void:
	if in_demo() or (run != null and run.is_practice()):   # demos and Sandbox earn no Feats
		return
	ctx.run = run
	var got := Feats.check(event, ctx, profile.feats)
	if got.is_empty():
		return
	for id in got:
		var f: Dictionary = Feats.FEATS[id]
		profile.feats.append(id)
		profile.markers += f.reward
		Platform.unlock(id)
		run_feats.append(id)
		fx.toast("FEAT: " + f.name.to_upper(), "+%d Marker%s" % [f.reward, "" if f.reward == 1 else "s"])
		if id == "millionaire":
			quip("Auntie Mei", "A million on one spin! Wei, close your mouth.", 1.2)
	save_profile()


func _on_table_cleared(info: Dictionary) -> void:
	last_clear = info
	if info.get("goal_reached", false):   # bank the win now: the run plays on, but the wheel is beaten
		if not run.wheel_id in profile.wheels_won:
			profile.wheels_won.append(run.wheel_id)
		if not run.is_practice():
			profile.note_wheel_win(run.wheel_id, run.grade)
		save_profile()
	check_feats("clear", {"info": info})
	if info.boss:
		var e: Dictionary = Content.ENFORCERS[info.enforcer]
		quip(e.name, e.defeat, 0.4)


## A character says a line from the corner (scenes/ui/fx.gd quip): never blocks play.
func quip(who: String, text: String, delay: float = 0.0) -> void:
	if text == "":
		return
	if delay <= 0.0 or fast_ui:
		fx.quip(who, text)
	else:
		get_tree().create_timer(delay).timeout.connect(func(): fx.quip(who, text))


## Entering the Cage: a vendor you haven't met says hello; after that, now and then, one chats.
func _vendor_quip(vendors: Array) -> void:
	for v in vendors:
		meet(v)
	var pick := ""
	for v in vendors:
		if Content.VENDOR_QUIPS.has(v) and "met_" + v not in profile.seen_beats:
			pick = v
			profile.seen_beats.append("met_" + v)
			save_profile()
			break
	if pick == "" and randf() < 0.33:
		var known: Array = vendors.filter(func(v): return Content.VENDOR_QUIPS.has(v))
		if not known.is_empty():
			pick = known[randi() % known.size()]
	if pick != "":
		var lines: Array = Content.VENDOR_QUIPS[pick]
		var line: String = lines[randi() % lines.size()]
		var mem := memory_line(pick)
		if mem != "" and randf() < 0.5:
			line = mem
		quip(Content.VENDORS[pick].name, line, 1.0)


## Someone who knows you: a vendor's line about your history with them (no discounts, just
## memory), once you've met them five times. "" before that.
func memory_line(v: String) -> String:
	var n: int = profile.meetings(v)
	if n < 5 or not Content.VENDOR_MEMORY.has(v):
		return ""
	var fav := ""
	var counts := {}
	for h in profile.history:
		var w: String = str(h.get("wheel", ""))
		counts[w] = int(counts.get(w, 0)) + 1
	for w in counts:
		if fav == "" or counts[w] > counts[fav]:
			fav = w
	var wname: String = str(preload("res://core/wheels.gd").get_def(fav).get("name", "that wheel")) if fav != "" else "that wheel"
	var opts: Array = Content.VENDOR_MEMORY[v]
	var line: String = opts[randi() % opts.size()]
	return line.format({"visits": n, "runs": profile.runs, "wins": profile.wins, "best": P.num(profile.best_take), "wheel": wname,
		"night": profile.best_night})


## Show the Enforcer comic for `who`? Their first meeting, the Options switch on, a real run (not a
## demo or a puzzle), and not in headless/fast smokes unless a smoke asks for it.
var force_comic := false
func wants_comic(who: String) -> bool:
	if in_demo() or run == null or run.puzzle != "":
		return false
	if fast_ui and not force_comic:
		return false
	return Comic.wanted(profile, who)


## One more meeting with `who` (core/lore.gd). Lore past the first piece gets a toast.
func meet(who: String) -> void:
	if in_demo():
		return
	var piece: int = profile.note_meeting(who)
	if piece >= 2 and Lore.PEOPLE.has(who):
		fx.toast("NEW LORE: %s" % str(Lore.PEOPLE[who].name).to_upper(), "Piece %d of %d, in the Casebook's FACES." % [piece, Lore.MEETINGS.size()], P.VIOLET)
	save_profile()


## Queue a one-time tip (Story.TIPS) if it hasn't been shown before and the tutorial option is on.
func tip(key: String) -> void:
	var t: Dictionary = Story.TIPS[key]
	if t.id in profile.seen_beats or not tutorial_enabled():   # (tips are part of the tutorial option)
		return
	profile.seen_beats.append(t.id)
	save_profile()
	for i in t.lines.size():   # a note at a time on the coach's card
		notes.append({"id": "%s_%d" % [key, i], "who": t.lines[i].speaker, "title": t.title, "text": t.lines[i].text, "target": "", "beat": t.id, "screen": "shop" if run.phase == RunState.Phase.SHOP else "table"})


## Queue a story scene to play after the next loading card, and remember it for the Journal.
func _queue_scene(scene: Dictionary) -> void:
	if scene.is_empty():
		return
	pending_lines.append_array(scene.lines)
	if scene.id not in profile.seen_beats:
		profile.seen_beats.append(scene.id)
		save_profile()


## The Daily (or Weekly) ghost: your best run today, as total Take after each table it cleared.
func ghost_marks() -> Array:
	if run == null or run.weekly == "" or run.is_practice():
		return []
	var best: Dictionary = profile.shared_best(run.weekly)
	return best.get("marks", []) if best.get("id", "") == run.weekly else []


## How far ahead of the ghost this run is at its last cleared table (null: no ghost to race).
func ghost_gap():
	return RunState.ghost_gap(run.take_marks, ghost_marks()) if run != null else null


func _on_run_ended(won_in: bool) -> void:
	var won: bool = won_in or run.goal_reached()   # once the goal's reached, the run is a win however it ends
	_drop_tutorial()
	delete_saved_run()
	var practice: bool = run.is_practice()   # Sandbox: no Markers, Feats, titles or records
	if run.puzzle != "":   # a puzzle night: only whether you solved it is kept
		if won and run.puzzle not in profile.puzzles_solved:
			profile.puzzles_solved.append(run.puzzle)
			fx.toast("PUZZLE SOLVED", "%d of %d solved." % [profile.puzzles_solved.size(), Puzzles.PUZZLES.size()])
		last_summary = {"won": won, "take": run.total_take, "nights": 0, "paid": run.total_take, "marker": run.table.get("target", 0.0),
			"markers": 0, "feats": [], "best_spin": run.best_spin, "beaten": [], "mode": ""}
		save_profile()
		return
	check_feats("end", {"won": won, "wheels_won": profile.wheels_won})
	if won and run.challenge != "":
		var lvl: int = run.grade / 2 + 1
		profile.challenge_level[run.challenge] = maxi(int(profile.challenge_level.get(run.challenge, 0)), lvl)
	if run.weekly != "":
		var code: String = RunState.share_code(run.weekly, run.nights_cleared, int(minf(run.total_take, 9.0e18)), won)
		profile.record_shared(run.weekly, run.nights_cleared, int(minf(run.total_take, 9.0e18)), won, code, run.take_marks)
		last_share_code = code
		DisplayServer.clipboard_set(code)
		if not practice:
			Platform.submit_score(run.weekly, run.nights_cleared, run.total_take, won)
	if won and not practice and not run.wheel_id in profile.wheels_won:
		profile.wheels_won.append(run.wheel_id)
	if won and not practice:
		profile.note_wheel_win(run.wheel_id, run.grade)
	var paid: int = int(minf(run.goal_progress(), 9.0e18))
	var found: Array = Builds.found_in(run.kind_list())
	var rank: int = profile.add_history({"wheel": run.wheel_id, "acts": run.acts, "nights": run.nights_cleared,
		"take": run.total_take, "best_spin": run.best_spin, "won": won, "grade": run.grade,
		"seed": run.run_seed, "challenge": run.challenge, "weekly": run.weekly, "kit": _kit_summary(), "mode": run.starter,
		"practice": practice, "puzzle": run.puzzle, "date": Time.get_date_string_from_system(),
		"build_name": Builds.name_of(found[0]) if not found.is_empty() else "",
		"build": run.felt.perm_chips().map(func(c): return [c.bet, c.kind, c.value])})   # the final felt, for the Casebook
	if rank >= 0 and profile.history.size() > 1:
		fx.toast("HALL OF FAME: #%d" % (rank + 1), "Your %s best run by Take. It's in the Casebook under RUNS." % ["", "2nd", "3rd", "4th", "5th"][rank] if rank > 0 else "Your best run ever. It's in the Casebook under RUNS.", P.GOLD)
	var res: Dictionary = {"paid": paid, "markers": 0, "wheels": []}
	if not practice:
		res = profile.record_run(run.nights_cleared, run.total_take, won, run.acts, paid, run.grade)
	last_summary = {"won": won, "take": run.total_take, "nights": run.nights_cleared,
		"paid": run.goal_progress(), "marker": run.goal_total(), "markers": res.markers, "feats": run_feats.duplicate(),
		"best_spin": run.best_spin, "beaten": run.beaten.duplicate(), "mode": run.starter,
		"ending": Lore.ending(Builds.found_in(run.kind_list()), run.wheel_id) if won and run.puzzle == "" else []}
	if not practice:
		for b in profile.note_builds(Builds.found_in(run.kind_list()), run.total_take, run.wheel_id):
			fx.toast("BUILD FOUND: %s" % Builds.name_of(b).to_upper(), "It's in the Casebook under BUILDS.")
	for w in res.get("wheels", []):
		fx.toast("%s UNLOCKED" % Wheels.get_def(w).name.to_upper(), "Two games played: a new wheel is yours.")
	save_profile()


## The run's key chips, biggest first (for the history and the Continue card).
func _kit_summary() -> Array:
	return kit_summary(run)


static func kit_summary(r) -> Array:
	var chips: Array = r.felt.perm_chips()
	chips.sort_custom(func(a, b): return a.value > b.value)
	var out := []
	for c in chips.slice(0, 3):
		out.append("%s%s" % [Content.CHIPS[c.kind].name, (" x%d" % c.value) if c.value > 1 else ""])
	return out


func say(lines: Array, done: Callable = Callable()) -> void:
	dialogue.say(lines, done)


# --- The guided first run (core/tutorial.gd) ----------------------------------------------------

var tutorial = null      ## a Tutorial while the first run is being guided, else null
var _tut_said := -1      ## the step the guides last explained
var reel: Control = null ## the highlight reel, while it's showing


## True while the guided run is on, and only for the run it was started for: a tutorial left
## over from a run that was quit or abandoned must never gate another run's felt.
func tutorial_on() -> bool:
	if tutorial == null or not tutorial.active:
		return false
	var real = demo_real if in_demo() else run
	if real == null or real.run_seed != tutorial.run_seed or real.wheel_id != tutorial.wheel_id:
		_drop_tutorial()
		return false
	return true


## Put the guided run away without marking it done (it runs again on the next fresh first run).
func _drop_tutorial() -> void:
	end_demo()
	tutorial = null
	notes = []
	_tut_said = -1
	if pointer != null:
		pointer.target = Callable()


## The step is up: its card shows (see _coach_tick) once its screen is there and free. The
## end-of-night demo jumps from the Cage to the table and back.
func tutorial_prompt() -> void:
	if not tutorial_on() or dialogue.is_open() or _tut_said == tutorial.idx or reel != null or not pending_lines.is_empty():
		return
	if current == "table" and screens.table.spinning and tutorial.want() != "nudge":   # wait for the count to finish
		return
	if tutorial.demo_board() >= 0 and not in_demo():
		if current != "shop" or not screens.shop.visible:
			return   # the night's demo waits for the Cage, then takes you back to a table
		sync_demo()
		go("table", "HIGH ROLLERS", "Where you're heading", P.GOLD)
		return
	if tutorial.demo_board() < 0 and in_demo() and tutorial.screen() == "shop":
		end_demo()
		go("shop")
		return
	if current != tutorial.screen() or not screens.has(current) or not screens[current].visible:
		return   # this step happens on the other screen: wait till we get there
	sync_demo()
	_tut_said = tutorial.idx
	_tut_idle = 0.0
	if tutorial.want() == "diploma":
		_open_diploma()
		return
	_tutorial_check_buy()
	_refresh_current()


## The guided night's Cages: enough cash for something, always.
func _guide_shop() -> void:
	if tutorial.want() == "diploma" or tutorial.demo_board() >= 0:
		return
	var least := 999
	for it in run.shop.stock:
		if it.type in ["chip", "upgrade"] and it.get("currency", "cash") == "cash":
			least = mini(least, int(it.price))
	if least < 999 and run.cash < least:
		run.cash = least
	if tutorial.want() == "reroll":
		run.shop["free_rerolls"] = int(run.shop.get("free_rerolls", 0)) + 1
		run.cash = maxi(run.cash, int(Content.CHIPS.perm.price))


## A Cage buy step with nothing you can afford moves on (no dead end): checked whenever the Cage
## changes (a reroll can leave nothing in reach).
func _tut_nothing_to_buy() -> bool:
	if not tutorial_on() or tutorial.want() != "buy" or run == null or run.shop.is_empty():
		return false
	return not run.shop.get("stock", []).any(func(it): return not it.get("sold", false) and run.can_afford(it))


func _tutorial_check_buy() -> void:
	if _tut_nothing_to_buy():
		tutorial_did("buy")


var _tut_idle := 0.0     ## seconds an action step has waited on you (the hint comes back at 8)


## Skip the guided night (the card's two-tap button, or the pause menu: one tap there, the menu
## is the "are you sure"), and the first-time lessons with it.
func skip_tutorial() -> void:
	# "Skip the tutorial" means all of it: the first-time lessons go quiet too (Options turns them
	# back on). Off first, so the screen refresh as the night ends doesn't open one straight away.
	profile.settings["tutorial"] = false
	end_tutorial()
	save_profile()
	fx.toast("TUTORIAL OFF", "Turn it back on in Options")


# --- The coach's card: what it says, and where (scenes/ui/coach_card.gd) ---------------------------

var coach                 ## the card
var notes: Array = []     ## the lessons (core/lessons.gd) and tips (Story.TIPS) waiting for it, first one up: {id, who, title, text, target, beat, screen}
var diploma = null        ## the card that ends the guided night, while it's up


func _coach_ok() -> void:
	Sfx.play("click")
	if tutorial_on():
		tutorial_did("talk")
	else:
		note_done()


## The note on the card has been read (or the game has moved past it): the next one, if any.
func note_done(id: String = "") -> void:
	if not notes.is_empty() and (id == "" or notes[0].id == id):
		notes.pop_front()


## Drop the notes that no longer fit (all of them, or those for a screen you've left). One you
## never saw isn't counted as seen: it comes round again.
func drop_notes(all: bool = true) -> void:
	for n in notes.duplicate():
		if all or n.screen != current:
			notes.erase(n)
			if not n.get("shown", false):
				profile.seen_beats.erase(n.beat)


## Is the screen free for the card? Not over a story scene, a menu, or a spin being counted (the
## nudge is the one thing taught while the ball is down).
func _coach_free(during_nudge: bool) -> bool:
	if dialogue.is_open() or reel != null or pause.visible or info_panel.visible or diploma != null or current not in ["table", "shop"] or not screens[current].visible:
		return false
	if current == "shop" and screens.shop.free_box != null and is_instance_valid(screens.shop.free_box):
		return tutorial_on()   # a free pick is up: a tip can wait (the guided night has no picks)
	if current == "table" and (screens.table.spinning or screens.table.await_continue):
		return during_nudge and screens.table.nudge_bar != null
	return true


func _coach_say() -> Dictionary:
	if tutorial_on():
		if _tut_said != tutorial.idx or not _coach_free(tutorial.want() == "nudge") or tutorial.want() == "diploma":
			return {}
		var st: Dictionary = tutorial.step()
		return {"key": "step%d" % tutorial.idx, "who": st.who, "mood": st.mood, "title": Tutorial.GOALS[tutorial.goal()][0], "goal": tutorial.goal(),
			"goals": Tutorial.GOALS.size(), "text": tutorial.text(run), "do": tutorial.todo(run), "button": st.get("button", "")}
	if current in ["table", "shop"] and screens[current].visible:
		drop_notes(false)
	if not notes.is_empty() and _coach_free(notes[0].id == "nudges"):
		var l: Dictionary = notes[0]
		l.shown = true
		return {"key": l.id, "who": l.who, "mood": "talk", "title": l.title, "text": l.text, "button": "GOT IT" if notes.size() == 1 else "NEXT", "skip_text": "TIPS OFF"}
	return {}


func _coach_tick(delta: float) -> void:
	if coach == null:
		return
	var d: Dictionary = _coach_say()
	if d.is_empty():
		coach.sync({})
		pointer.target = Callable()
		_tut_idle = 0.0
		return
	var dock: Dictionary = screens[current].coach_dock()
	coach.sync(d, dock.rect, dock.get("top", false))
	var at: String = tutorial.point(run) if tutorial_on() else str(notes[0].target)
	pointer.target = coach_rect.bind(at) if at != "" else Callable()
	# A step left waiting: the card hops and the pointer jumps.
	if tutorial_on() and tutorial.is_action():
		_tut_idle += delta
		if _tut_idle >= 8.0:
			_tut_idle = 0.0
			coach.bounce = 1.0
			pointer.urge = 1.5


func _open_diploma() -> void:
	diploma = CoachDiploma.new()
	diploma.goals = Tutorial.GOALS
	diploma.foot = "Now reach %s Take!" % P.num(Content.GOAL_ACT1)
	diploma.z_index = 58
	diploma.closed.connect(func():
		if diploma == null:
			return
		diploma.queue_free()
		diploma = null
		Sfx.play("clear")
		tutorial_did("diploma"))
	frame.add_child(diploma)


# --- The demo felts: three late-game builds the guided run lets you spin ---------------------------

var demo_real = null    ## the real run, put aside while a demo felt is on the table
var demo_board := -1    ## which demo felt is up (Showcase.DEMO index), or -1


func in_demo() -> bool:
	return demo_board >= 0


## Put up the demo felt the tutorial's step wants, or put the real run back when it wants none.
func sync_demo() -> void:
	if tutorial == null:
		end_demo()
		return
	var b: int = tutorial.demo_board() if tutorial.active else -1
	if b < 0:
		end_demo()
	elif b != demo_board:
		start_demo(b)


## A throwaway run holding demo felt `i`: the real table screen spins and counts it as normal, but
## it's never saved, earns no Feats and sets no records. Its target sits above the big spin, so
## the meter fills most of the way and the wheel leans in.
func start_demo(i: int) -> void:
	var r: Dictionary = Showcase.reel(Showcase.DEMO[i])
	if demo_real == null:
		demo_real = run
	var d = RunState.new()
	d.start_run(4242 + i, "european", [], 1, 0, {})
	d.inventory = []
	d.table_offer = []
	d.demo = true
	d.felt = Showcase.build(r)
	var take: float = Showcase.score(r).take * float(r.get("ball_x", 1.0))
	d.table.target = ceil(take * 1.6)   # (a float: the area felt's target is far past any int)
	if r.has("ball"):   # thrown with a special ball, to show those off too
		d.balls = []
		for bi in range(6):
			d.balls.append(Balls.make(r.ball))
	d.table.spins_left = 9
	d.table.base_spins = 9
	d.table.intro_seen = true
	run = d
	demo_board = i
	if screens.has("table"):
		screens.table.table_key = ""   # a fresh table: clear the last one's history and score list
		if current == "table":
			screens.table.refresh()


func end_demo() -> void:
	if demo_board < 0:
		return
	run = demo_real
	demo_real = null
	demo_board = -1
	if screens.has("table"):
		screens.table.table_key = ""
		if current == "table" and run != null and run.phase == RunState.Phase.TABLE:
			screens.table.refresh()


## The coach's debrief of the table just cleared (core/coach.gd): what scored, what didn't, one
## fix. Plays before the Cage while the tutorial setting is on, once per table.
func _queue_debrief() -> void:
	if tutorial_on() or not tutorial_enabled() or last_clear.is_empty() or last_clear.get("debriefed", false) or not last_clear.has("scored"):
		return
	last_clear.debriefed = true
	for l in Coach.debrief(run, last_clear):
		pending_lines.append({"speaker": l.who, "text": l.text, "target": coach_rect.bind(l.get("target", "")), "mood": "talk"})


## A refused move in the guided run: the card says what goes instead.
func tutorial_refuse() -> void:
	if tutorial_on():
		coach.refuse(tutorial.refusal(run))


## The highlight reel: Wei shows off five late-game builds. `guided` (the first run) ends on
## picking a build to aim for; from the Casebook it can set the current run's aim too.
func show_reel(guided: bool, done: Callable = Callable()) -> void:
	if reel != null:
		return
	reel = BuildReel.new()
	reel.main = self
	reel.z_index = 45   # under the callouts (fx is 50), so the words land on top of it
	frame.add_child(reel)
	reel.play(guided, func(aim: String):
		if guided and aim == "" and run != null:
			aim = "columns"   # the guided night needs a build to talk about: Wei's own
		if aim != "" and run != null:
			run.aim = aim
			run.aim_until = 99
			if tutorial_on():
				tutorial.aim = aim
		reel.queue_free()
		reel = null
		if done.is_valid():
			done.call())


## The player did something the tutorial may be waiting for.
func tutorial_did(action: String, key: String = "") -> void:
	if not tutorial_on():
		return
	_tut_idle = 0.0
	if tutorial.did(action, key, run.felt.board if run != null else null, Tutorial.bet_spots(run.felt) if run != null else 0):
		if not tutorial.active:
			end_tutorial()
		else:
			if run != null and not in_demo() and tutorial.aim != "" and run.aim != tutorial.aim:
				run.aim = tutorial.aim   # the guided build follows the colour Even Stevens went on
				run.aim_until = 99
			tutorial_prompt.call_deferred()


func end_tutorial() -> void:
	end_demo()
	var graduated: bool = tutorial != null and tutorial.idx >= Tutorial.STEPS.size()
	var nudged: bool = tutorial != null and tutorial.idx > Tutorial.index_of("nudge")
	if tutorial != null:
		tutorial.finish()
	tutorial = null
	if diploma != null:
		diploma.queue_free()
		diploma = null
	if Tutorial.DONE_ID not in profile.seen_beats:
		profile.seen_beats.append(Tutorial.DONE_ID)
		# The tutorial covered these: don't repeat them as first-time tips (the Enforcer and levels
		# only if the whole night was played through).
		var covered: Array = [Story.TUTORIAL.table.id, Story.TUTORIAL.shop.id]
		if graduated:
			covered += [Lessons.id_of("enforcer"), Lessons.id_of("levels")]
		if nudged:
			covered.append(Lessons.id_of("nudges"))
		for id in covered:
			if id not in profile.seen_beats:
				profile.seen_beats.append(id)
		save_profile()
	_refresh_current()


# --- The guides' lessons (core/lessons.gd): coached the first time you meet each part -----------

## The global rect of a named coach target on the current screen ("felt:KEY" for a felt spot), or
## an empty rect when there's nothing to point at.
func coach_rect(name: String) -> Rect2:
	if name == "" or not screens.has(current):
		return Rect2()
	var sc = screens[current]
	if name.begins_with("felt:"):
		var fv = sc.get("felt_view")
		var k := name.substr(5)
		if fv == null or not fv.visible or run == null or not run.felt.board.has_bet(k):
			return Rect2()
		return fv.get_global_transform() * fv.rect_of(k)
	if sc.has_method("coach_target"):
		var n = sc.coach_target(name)
		if n is Rect2:
			return n
		if n is Control and n.is_visible_in_tree():
			return n.get_global_transform() * Rect2(Vector2.ZERO, n.size)
	return Rect2()


func tutorial_enabled() -> bool:
	return profile.settings.get("tutorial", true)


## Play lesson `id` if it hasn't been seen (and the tutorial is on). True if it plays.
func lesson(id: String) -> bool:
	var lid: String = Lessons.id_of(id)
	if not tutorial_enabled() or lid in profile.seen_beats or dialogue.is_open() or tutorial_on() or not notes.is_empty() or not Lessons.LESSONS.has(id):
		return false
	var l: Dictionary = Lessons.LESSONS[id]
	profile.seen_beats.append(lid)
	for tk in l.covers:   # the older one-time tips this replaces
		var tid: String = Story.TIPS[tk].id
		if tid not in profile.seen_beats:
			profile.seen_beats.append(tid)
	save_profile()
	notes.append({"id": id, "who": l.who, "title": l.title, "text": l.text, "target": l.target, "beat": lid, "screen": current})
	return true


## Casebook > How to Play: the guided first run again, now. Lessons back on, the guided run
## marked unseen, and a fresh French run started with Wei and Mei at the table. (A run in
## progress is replaced: the button says so on its page.)
func replay_tutorial() -> void:
	# The whole first-time experience again: the guided night, every lesson and every first-time tip.
	var first_time := [Tutorial.DONE_ID, Story.TUTORIAL.table.id, Story.TUTORIAL.shop.id]
	for k in Story.TIPS:
		first_time.append(Story.TIPS[k].id)
	profile.seen_beats = profile.seen_beats.filter(func(b): return not (str(b) in first_time or str(b).begins_with("lesson_")))
	set_option("tutorial", true)
	save_profile()
	start_run("french", 1, 0, {"guided": true, "new_player": true})


## Options > Tutorial: off marks every lesson seen; replay clears them for the next run.
func replay_lessons() -> void:
	profile.seen_beats = profile.seen_beats.filter(func(b): return not str(b).begins_with("lesson_"))
	profile.settings["tutorial"] = true
	save_profile()


func _refresh_current() -> void:
	if screens.has(current) and screens[current].visible:
		screens[current].call("refresh")


## A short buzz on phones (Options > Vibration). kind: tick | place | win | big | jackpot.
func buzz(kind: String) -> void:
	if not profile.settings.get("vibrate", true) or not DisplayServer.is_touchscreen_available():
		return
	var ms: int = {"tick": 8, "place": 12, "win": 20, "big": 45, "jackpot": 90}.get(kind, 10)
	if OS.has_feature("web"):
		# Android browsers vibrate (navigator.vibrate). iPhones have no vibrate API, but Safari
		# (iOS 18+) gives a haptic tick when a switch toggle flips, so we flip a hidden one: one
		# tick for a small buzz, a few for a big win.
		if not _haptics_ready:
			_haptics_ready = true
			JavaScriptBridge.eval(HAPTICS_JS, true)
		var ticks: int = 3 if kind == "jackpot" else (2 if kind == "big" else 1)
		JavaScriptBridge.eval("window.__rlHaptic && window.__rlHaptic(%d, %d)" % [ms, ticks], true)
		if _no_vibrate == -1:
			_no_vibrate = 1 if bool(JavaScriptBridge.eval("typeof navigator.vibrate !== 'function'", true)) else 0
		if _no_vibrate == 1:
			_felt_buzz(kind)   # iPhones: the toggle tick is faint (and missing before iOS 18), so feel it too
		return
	Input.vibrate_handheld(ms)


var _haptics_ready := false
var _no_vibrate := -1   ## web: -1 not checked yet, 1 the browser can't vibrate (iPhone), 0 it can


## Where a phone can't vibrate, a hit is felt another way: a tiny shake, and on big ones a soft thunk.
func _felt_buzz(kind: String) -> void:
	match kind:
		"win":
			shake(0.6, 0.06)
		"big":
			shake(1.4, 0.1)
			Sfx.play("thunk")
		"jackpot":
			shake(2.4, 0.16)
			Sfx.play("thunk", 0.8)
const HAPTICS_JS := """(function(){
if (window.__rlHaptic) return;
var label = null;
function tick(){
	try {
		if (!label) {
			label = document.createElement('label');
			label.setAttribute('aria-hidden', 'true');
			label.style.display = 'none';
			var box = document.createElement('input');
			box.type = 'checkbox';
			box.setAttribute('switch', '');
			label.appendChild(box);
			document.head.appendChild(label);
		}
		label.click();
	} catch (e) {}
}
window.__rlHaptic = function(ms, ticks){
	if (typeof navigator.vibrate === 'function') {
		try { if (navigator.vibrate(ms)) return; } catch (e) {}
	}
	tick();
	for (var i = 1; i < ticks; i++) setTimeout(tick, i * 70);
};
})();"""


func shake(amount: float, t: float = 0.3) -> void:
	if not profile.settings.shake:
		return
	shake_amt = amount
	shake_t = t


func save_profile() -> void:
	profile.save()
	announce_rewards()


## Collection rewards earned since the last save: a toast for each (skins, then Grand Collection).
func announce_rewards() -> void:
	if profile.rewards_pending.is_empty() or fx == null or in_demo():
		return
	var skins: Array = profile.rewards_pending.filter(func(id): return Content.COLLECTION_SKINS.has(id))
	if skins.size() > 2:   # many at once (an older save's first load): one toast, not a pile
		fx.toast("%d FAMILIES COMPLETE" % skins.size(), "%d new sets of betting chips are yours: wear them from Pawn Shop > STYLES." % skins.size(), P.GOLD)
	for id in profile.rewards_pending:
		if Content.COLLECTION_SKINS.has(id) and skins.size() <= 2:
			var sk: Dictionary = Content.COLLECTION_SKINS[id]
			fx.toast("FAMILY COMPLETE: %s" % str(sk.family), "%s are yours: wear them from Pawn Shop > STYLES." % sk.name, P.GOLD)
		elif id == "grand_collection":
			fx.toast("THE GRAND COLLECTION", "Every family complete. A new Mythic chip, Grand Collection, now turns up in the Cage.", P.VIOLET)
	profile.rewards_pending = []


func _process(delta: float) -> void:
	_coach_tick(delta)
	_view_poll -= delta
	if _view_poll <= 0.0:
		_view_poll = 0.5
		_measure_view()
	if shake_t > 0.0:
		shake_t -= delta
		var a := int(ceil(shake_amt * clampf(shake_t / 0.3, 0.0, 1.0)))
		stage.position = Vector2(randi_range(-a, a), randi_range(-a, a))
	elif stage.position != Vector2.ZERO:
		stage.position = Vector2.ZERO


## The keys and pad buttons that work anywhere (Options > Controls remaps them; see core/controls.gd).
func _unhandled_input(event: InputEvent) -> void:
	var a := Controls.action_of(event)
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if key and (event.keycode == KEY_QUESTION or (event.keycode == KEY_SLASH and event.shift_pressed)):
		a = "shortcuts"
	elif key and event.keycode == KEY_ESCAPE:
		a = "pause"   # Esc always opens the menu, whatever else it's given
	if a == "shortcuts":
		if not dialogue.is_open():
			open_shortcuts()
			get_viewport().set_input_as_handled()
	elif a == "pause" and in_run() and not pause.visible and not dialogue.is_open():
		open_pause()
		get_viewport().set_input_as_handled()
	elif a == "run_info" and in_run() and not dialogue.is_open() and not pause.visible:
		open_info()
		get_viewport().set_input_as_handled()
	elif a == "speed" and in_run() and not dialogue.is_open():
		cycle_speed()
		get_viewport().set_input_as_handled()
	elif a == "pin" and not dialogue.is_open():
		toggle_pin()
		get_viewport().set_input_as_handled()
	elif a == "crt":
		set_option("crt", not profile.settings.crt)
	elif a == "picture":
		save_picture()
	elif key and (event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed)):
		toggle_fullscreen()


## ? / F1 (L3 on a pad): the shortcuts card for the screen you're on.
func open_shortcuts() -> void:
	var where := "shop" if current == "shop" else ("table" if current == "table" else "")
	shortcuts.open(where, pad != null and pad.active)


## F9: save what's on screen as a PNG in the game's Pictures folder (a best spin, a build to show off).
func save_picture() -> String:
	if OS.has_feature("web"):
		fx.toast("NOT ON THE WEB", "Use your browser's or phone's screenshot instead.")
		return ""
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return ""
	DirAccess.make_dir_recursive_absolute("user://pictures")
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var path := "user://pictures/rouletter_%s.png" % stamp
	if img.save_png(path) != OK:
		return ""
	Sfx.play("click")
	fx.toast("PICTURE SAVED", "pictures/%s, in the save folder" % path.get_file())
	return path


# --- Pause menu ------------------------------------------------------------------------

func in_run() -> bool:
	return current in ["table", "shop"] and (run.phase == RunState.Phase.TABLE or run.phase == RunState.Phase.SHOP)


## Tonight's three tables (from the Cage's night track).
func show_night() -> void:
	if in_run():
		night_card.open()


## The run at a glance: House Rules, every chip on the felt, the bag of balls.
func open_info(which: String = "") -> void:
	if current == "table" and screens.table.spinning:
		return
	info_panel.open(which)


func open_pause() -> void:
	if current == "table" and screens.table.spinning:
		return
	pause.open()


## Options, remembering where to go back to.
func open_options(from_run: bool = false) -> void:
	options_return = current if from_run else "title"
	if not bool(profile.settings.get("theme_note", false)):   # the home screen's theme note has done its job
		profile.settings.theme_note = true
		save_profile()
	show_screen("options")


func close_options() -> void:
	var back := options_return if options_return != "" else "title"
	options_return = ""
	if back == "table" or back == "shop":
		show_screen(back)
	else:
		show_screen("title")


func reset_progress() -> void:
	profile.reset()
	delete_saved_run()
	save_profile()


func quit_to_title() -> void:
	end_demo()
	save_run()
	set_session_open(false)   # a clean exit: next launch opens on the title
	go("title", "LAST ORDERS", "Your seat is kept for you", P.GOLD)


func abandon_run() -> void:
	end_demo()
	_drop_tutorial()
	if run.abandon():
		route()


## Change one option, apply it straight away and save it.
## The info card beside a control (rack tokens, rules) or a spot on a felt view.
func card_near(ctrl: Control, d: Dictionary) -> void:
	card.show_at(fx.local(ctrl.get_global_transform() * (Vector2(ctrl.size.x, 0))), d)


func card_at_felt(felt_view, key: String, d: Dictionary) -> void:
	card.show_at(fx.local(felt_view.key_global(key)), d)


## Hover-off hides the card with a mouse. With touch there's no hover-off: a card you tapped
## open stays until your next press (see _input), so `force` is only for real changes.
func hide_card(force: bool = false) -> void:
	if touch_mode and not force:
		return
	card.hide_card()


var touch_mode := false   ## the last input was a finger (set by _input), not a mouse
var _armed_pick := ""     ## touch: the pick tapped once (its card is showing); a second tap takes it


## A free pick tapped on a phone shows its card first; tapping the same one again takes it.
## With a mouse (hover already shows the card) one click takes it. True when it should be taken.
func confirm_pick(id: String, show: Callable) -> bool:
	if not touch_mode or _armed_pick == id:
		_armed_pick = ""
		return true
	_armed_pick = id
	show.call()
	fx.toast("TAP AGAIN TO TAKE IT", "Or tap another to read it first.")
	Sfx.play("click")
	return false
const CARD_TAP_GRACE := 150   ## ms: a card opened by this same tap isn't closed by it


## Pin the card that's showing where it is (it stays while you look elsewhere), or, with none
## showing, unpin. A new pin replaces the old one.
func toggle_pin() -> bool:
	if card.visible and not card.data.is_empty():
		var d: Dictionary = card.data.duplicate()
		d["pinned"] = true
		pin_card.show_at(card.position - Vector2(14, 10), d)
		pin_card.position = card.position
		card.hide_card()
		Sfx.play("chip_place")
		return true
	if pin_card.visible:
		pin_card.hide_card()
		Sfx.play("chip_remove")
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE and (card.visible or pin_card.visible):
		toggle_pin()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		touch_mode = true
		# The next press anywhere closes a card a tap opened earlier (not the one this tap opens).
		if event.pressed and card != null and card.visible and Time.get_ticks_msec() - card.shown_at > CARD_TAP_GRACE:
			card.hide_card()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		touch_mode = false


## How lively the room is: full on the home screen, calm behind play (the table and the Cage),
## and the Options setting can make it calm everywhere or hold it still.
func _apply_motion() -> void:
	var m: int = int(profile.settings.get("motion", 0)) if profile != null else 0
	var calm_here: bool = current in ["table", "shop"]
	var lvl: float = 0.0 if m == 2 else (0.5 if (m == 1 or calm_here) else 1.0)
	if backdrop != null:
		backdrop.level = lvl
	if home_scene != null:
		home_scene.level = 0.0 if m == 2 else (0.5 if m == 1 else 1.0)
	Guides.lively = m != 2
	if transition != null:
		transition.plain = m == 2
	for sn in ["table", "shop"]:   # the felt's sweeping shine holds still with the room
		if screens.has(sn) and screens[sn].get("felt_view") != null:
			screens[sn].felt_view.shine = m != 2


## Put the equipped table styles (Pawn Shop) on every felt and wheel.
func apply_styles() -> void:
	P.cloth = Content.CLOTHS.get(str(profile.settings.get("cloth", "")), {})
	P.finish = Content.FINISHES.get(str(profile.settings.get("finish", "")), {})
	Sfx.material = Content.wheel_material(str(profile.settings.get("finish", "")))
	P.chip_skin = Content.style_table("chip_skin").get(str(profile.settings.get("chip_skin", "")), {})
	P.trail = Content.TRAILS.get(str(profile.settings.get("trail", "")), {})
	P.lamp = Content.LAMPS.get(str(profile.settings.get("lamp", "")), {})
	P.ball_skin = Content.BALL_SKINS.get(str(profile.settings.get("ball_skin", "")), {})
	P.decor = profile.decor()
	P.lounge = profile.lounge()


## The particle budget (Options > Particles): AUTO is MEDIUM on phones and the web.
func apply_particles() -> void:
	if fx == null or profile == null:
		return
	var q: int = int(profile.settings.get("particles", -1))
	if q < 0:
		q = 1 if OS.has_feature("web") or DisplayServer.is_touchscreen_available() else 2
	fx.quality = [0.35, 0.65, 1.0][clampi(q, 0, 2)]


func set_option(key: String, value) -> void:
	profile.settings[key] = value
	apply_particles()
	if key == "lang":
		Lang.apply(str(value))
	if key == "seasonal":
		Ambience.seasonal_on = bool(value)
	if key == "voice":
		Sfx.voice_on = bool(value)
	if key == "tutorial" and bool(value):   # back on: every lesson plays again
		profile.seen_beats = profile.seen_beats.filter(func(b): return not str(b).begins_with("lesson_"))
	if key == "tutorial" and not bool(value) and tutorial != null:   # off mid-run: the guided night ends here
		end_tutorial()
	if key == "text_size":
		P.text_level = int(value)
		resize_labels()
		for k in screens:
			if screens[k].has_method("relayout"):
				screens[k].relayout(P.portrait)
		dialogue.relayout()
	if key == "orientation":
		lock_screen()
	if key == "readable_font":
		P.set_readable(bool(value))
	if key == "controls":
		Controls.load_from(value)
	if key == "fullscreen":
		_apply_window(bool(value))
	if key == "theme":
		save_profile()
		if not (options_return in ["table", "shop"]):   # mid-run it waits until you're back home
			rebuild_ui("options")
			return
	_apply_motion()
	crt.visible = profile.settings.crt
	_recenter()
	apply_speed()
	Sfx.set_volumes(profile.settings.music, profile.settings.sfx)
	save_profile()
	if screens.has(current) and screens[current].visible:
		screens[current].call("refresh")


func save_slot() -> int:
	var game := get_node_or_null("/root/Game")
	return int(game.slot) if game != null else 1


## Load another save slot and rebuild the interface around it (from the home screen only).
func switch_slot(n: int) -> void:
	var game := get_node_or_null("/root/Game")
	if game == null or game.slot_fixed:
		return
	game.set_slot(n)
	profile = game.profile
	run = game.run
	rebuild_ui("options")


## Rebuild the whole interface in the chosen theme (the screens bake their styles in when
## they're made). The run and profile live on in the Game autoload; `reopen` names the screen
## to come back to.
func rebuild_ui(reopen: String) -> void:
	var game := get_node_or_null("/root/Game")
	if game == null:
		P.apply_theme(str(profile.settings.get("theme", P.DEFAULT_THEME)))
		return
	game.reopen = reopen if reopen != "" else "title"
	set_process_input(false)
	get_tree().reload_current_scene.call_deferred()


## --- Game speed (the >> button) -------------------------------------------------------

func speed() -> int:
	return clampi(int(profile.settings.get("speed", 0)), 0, Profile.SPEEDS.size() - 1)


## The everyday time scale for the chosen speed (1.0 for screenshot runs, which need fixed timing).
func base_time_scale() -> float:
	return 1.0 if fast_ui else float(Profile.SPEEDS[speed()].time)


func apply_speed() -> void:
	Engine.time_scale = base_time_scale()


## Big moments (Options): the decisive-throw lean, the dimming and the slow motion. Off at
## the Fastest speed, and in screenshot runs that need fixed timing unless they ask for it.
func big_fx() -> bool:
	return bool(profile.settings.get("big_fx", true)) and not short_spins()


## Fastest also cuts the wheel spin and the count short.
func short_spins() -> bool:
	return bool(Profile.SPEEDS[speed()].short)


func cycle_speed() -> void:
	set_option("speed", (speed() + 1) % Profile.SPEEDS.size())
	Sfx.play("click")
	fx.pop_text(Vector2(560, 40), "SPEED: " + str(Profile.SPEEDS[speed()].name).to_upper(), P.GOLD, 0.8)


func toggle_fullscreen() -> void:
	var w := get_window()
	var full := w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	set_option("fullscreen", not full)   # remembered, and the Options row follows
	if screens.options.visible:
		screens.options.refresh()


## Full screen or a 1280x720 window (Options > Full screen, F11, Alt+Enter). The project starts
## full screen; a player who chose a window gets one again next launch.
func _apply_window(full: bool) -> void:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		if OS.has_feature("web"):   # the browser decides; F11 still asks it
			get_window().mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
		return
	var w := get_window()
	var is_full := w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	if full and not is_full:
		w.mode = Window.MODE_FULLSCREEN
	elif not full and is_full:
		w.mode = Window.MODE_WINDOWED
		w.size = Vector2i(1280, 720)
		w.move_to_center()

