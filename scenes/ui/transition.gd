extends Control
## Themed loading card between screens: the room dims to the Gilded Ace after dark (out-of-focus
## lights drifting, as on the home screen), a rounded card shows the title, subtitle and a
## rotating tip or quote, a little wheel spins while the screen underneath swaps, then the room
## fades back in. Click / Space / Enter skips. Lives on its own CanvasLayer under the CRT so it
## covers the whole window.

const P := preload("res://scenes/ui/palette.gd")
const Controls := preload("res://core/controls.gd")
const Art := preload("res://scenes/ui/art.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")
const Ambience := preload("res://scenes/ui/ambience.gd")

const RoomArt := preload("res://scenes/ui/room_art.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const Content := preload("res://core/content.gd")

const FADE := 0.18
const WIPE := 0.34          ## the wheel wipe, each way (scenes/ui/wheel_wipe.gdshader)
const ROOM_TOP := Color("#1a1038")
const ROOM_LOW := Color("#3a1550")
const HOLD := 0.75
const HOLD_ROOM := 1.5     ## the first card of a night: long enough to look round the room
const HOLD_BOSS := 1.6     ## Enforcer cards linger for the entrance

const TIPS := [
	"The wheel is honest. The felt is where you win.",
	"A losing bet costs its value off the spin's Take.",
	"Permanent chips are never lost. They score every hit.",
	"Covering everything scores nothing. Pick your shots.",
	"Splits, corners and lines sit on the felt's edges.",
	"The Pit Boss takes spare Take. His best rule is in the back room, and it costs a ball.",
	"REBET ON lays your last bets again after every spin. Tap it off for a clean felt.",
	"\"The house edge is patience.\" - Mr. Vance",
	"\"Green is my favourite colour, darling.\" - Madame Oro",
	"\"Nobody comes back from upstairs.\" - Big Sal",
]

var title := ""
var subtitle := ""
var tip := ""
var accent: Color = P.K_GOLD
var who := ""           ## optional portrait on the card (Enforcers)
var alpha := 0.0
var t := 0.0
var stage := 0          ## 0 idle, 1 fading in, 2 holding, 3 fading out
var mid: Callable
var tip_i := 0
var elapsed := 0.0      ## since the card started (drives the Enforcer entrance)
var plain := false      ## just fade (Options > Room motion OFF)
var _wipe: ShaderMaterial
var amb = Ambience.new(11, 26, 0.05, 0.9)
var room: Dictionary = {}   ## the painted room behind the card ({}: the lights, out of focus)
var arriving := false       ## the first look at a new room
var bare := false       ## just the card and the little wheel, no room behind (baking the boot splash)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_i = randi() % TIPS.size()
	_wipe = ShaderMaterial.new()
	_wipe.shader = preload("res://scenes/ui/wheel_wipe.gdshader")
	material = _wipe


## The game opening: start fully covered (no fade in) and lift onto the screen already shown.
func cover_then_reveal(title_in: String, subtitle_in: String) -> void:
	title = title_in
	subtitle = subtitle_in
	accent = P.K_GOLD
	who = ""
	tip_i = (tip_i + 1) % TIPS.size()
	tip = TIPS[tip_i]
	room = {}   # the boot splash is just the card: the hand-over must not show
	arriving = false
	mid = Callable()
	stage = 2
	t = -0.6     # a little longer on the opening card
	elapsed = 0.0
	alpha = 1.0
	self_modulate = Color.WHITE
	_wipe.set_shader_parameter("cover", 1.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func busy() -> bool:
	return stage != 0


## Show a card; `swap` runs while the screen is fully covered.
## A tip as one line if it fits `w` at 8px, else two halves split at the space nearest the middle.
static func tip_lines(s: String, w: float) -> Array:
	if P.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x <= w:
		return [s]
	var mid := s.length() / 2
	var best := -1
	for i in range(s.length()):
		if s[i] == " " and (best < 0 or absi(i - mid) < absi(best - mid)):
			best = i
	if best < 0:
		return [s]
	return [s.substr(0, best), s.substr(best + 1)]


func play(title_in: String, subtitle_in: String, swap: Callable, accent_in: Color = P.K_GOLD, who_in: String = "", room_in: Dictionary = {}, arriving_in: bool = false) -> void:
	room = room_in
	arriving = arriving_in
	if arriving:   # a new night: the card names the room you've walked into
		subtitle_in = title_in + "  -  " + subtitle_in
		title_in = str(room.name).to_upper()
	who = who_in
	if stage != 0:
		# Already covering: run the swap now and just update the card text.
		swap.call()
		title = title_in
		subtitle = subtitle_in
		accent = accent_in
		return
	title = title_in
	subtitle = subtitle_in
	accent = accent_in
	tip_i = (tip_i + 1) % TIPS.size()
	tip = TIPS[tip_i]
	mid = swap
	stage = 1
	t = 0.0
	elapsed = 0.0
	if who != "":
		Sfx.play("enforcer:" + who)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if stage == 0:
		return
	var fade: float = FADE if plain else WIPE
	t += delta
	elapsed += delta
	amb.update(delta, 1.0)
	match stage:
		1:
			alpha = clampf(t / fade, 0.0, 1.0)
			if t >= fade:
				if mid.is_valid():
					mid.call()
				mid = Callable()
				stage = 2
				t = 0.0
		2:
			alpha = 1.0
			if t >= (HOLD_BOSS if who != "" else (HOLD_ROOM if arriving else HOLD)):
				_out()
		3:
			alpha = 1.0 - clampf(t / fade, 0.0, 1.0)
			if t >= fade:
				stage = 0
				alpha = 0.0
				mouse_filter = Control.MOUSE_FILTER_IGNORE
	self_modulate = Color(1, 1, 1, alpha if plain else (1.0 if alpha > 0.0 else 0.0))
	_wipe.set_shader_parameter("cover", 1.0 if plain or stage == 2 else smoothstep(0.0, 1.0, alpha))
	_wipe.set_shader_parameter("dir", -1.0 if stage == 3 else 1.0)
	_wipe.set_shader_parameter("window", size)
	queue_redraw()


func _out() -> void:
	stage = 3
	t = 0.0


func _gui_input(event: InputEvent) -> void:
	if stage == 2 and event is InputEventMouseButton and event.pressed:
		_out()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if stage != 0 and ((event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]) or Controls.action_of(event) in ["spin", "pause"]):
		if stage == 2:
			_out()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if alpha <= 0.0:
		return
	var a := 1.0   # the whole layer fades through self_modulate (set in _process)
	var W := size.x
	var H := size.y
	# The room after dark: a deep gradient in bands, the bar's lights drifting out of focus.
	# (The web loading page paints the same gradient: ROOM_TOP / ROOM_LOW, see export_presets.cfg.)
	var in_room: bool = RoomArt.has(room) and not bare
	if in_room:   # tonight's room, all of it; the card moves down out of its way
		RoomArt.draw(self, room, size, elapsed, 1.0, 1.0)
		if who != "":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.0, 0.02, 0.45))
		for i in range(10):
			draw_rect(Rect2(0, H - (10 - i) * 13.0, W, 13.0 * (10 - i)), Color(0, 0, 0, 0.09))
		amb.draw_front(self, size, 1.0)
	elif not bare:
		for i in range(12):
			var col := ROOM_TOP.lerp(ROOM_LOW, i / 11.0)
			draw_rect(Rect2(0, floor(H * i / 12.0), W, ceil(H / 12.0) + 1), Color(col, a))
		amb.draw_back(self, size, 1.0)
		amb.draw_front(self, size, 1.0)
		# Vignette.
		for i in range(6):
			var va := (0.2 - i * 0.03) * a
			draw_rect(Rect2(0, 0, W, (6 - i) * 6.0), Color(0, 0, 0, va))
			draw_rect(Rect2(0, H - (6 - i) * 6.0, W, (6 - i) * 6.0), Color(0, 0, 0, va))
	var c := (size / 2.0).floor()
	if in_room:
		c.y = floor(H - (92.0 if W > H else 150.0))
	if in_room and who != "":
		_loom(c)
	# The card: a rounded panel with a gold frame and a soft glow, like a felt-backed plaque.
	var w := minf(344.0, W - 12.0)
	var card := Rect2(c.x - w / 2.0, c.y - 58, w, 104)
	Art.card(self, card, accent, a, 6, true, Color(0.13, 0.09, 0.24, 0.97))   # the loading card stays a dark house card on every theme
	if title == "ROULETTER":
		Art.logo(self, Vector2(c.x, c.y - 28), 1.0)
	else:
		Art.neon(self, Vector2(c.x, c.y - 26), title, 16, accent, a)
	if subtitle != "":
		Art.text(self, P.font(), Vector2(c.x, c.y + 4), subtitle.to_upper(), 8, Color(P.K_CREAM, a), true)
	draw_rect(Rect2(c.x - 60, c.y + 12, 120, 1), Color(accent, 0.35 * a))
	# The tip: one line if it fits the card, else two (split at the space nearest the middle).
	var tl: Array = tip_lines(tip.to_upper(), w - 16.0)
	var ty: float = c.y + (28.0 if tl.size() == 1 else 24.0)
	for ln in tl:
		Art.text(self, P.font(), Vector2(c.x, ty), ln, 8, Color(P.K_DIM.lightened(0.15), a), true)
		ty += 10.0
	# A little wheel spinning while the screen swaps: red and black pockets, a ball running round.
	var wc := Vector2(c.x, card.end.y + 26)
	var wr := 9.0
	var rot := elapsed * 2.2
	for k in range(12):
		var a0: float = rot + TAU * k / 12.0
		var col2: Color = P.GREEN if k == 0 else (P.RED if k % 2 == 1 else Color("#1a1a22"))
		draw_colored_polygon(PackedVector2Array([wc + Vector2(cos(a0), sin(a0)) * wr, wc + Vector2(cos(a0 + TAU / 12.0), sin(a0 + TAU / 12.0)) * wr,
			wc + Vector2(cos(a0 + TAU / 12.0), sin(a0 + TAU / 12.0)) * (wr * 0.55), wc + Vector2(cos(a0), sin(a0)) * (wr * 0.55)]), Color(col2, a))
	draw_arc(wc, wr + 1.0, 0.0, TAU, 24, Color(P.K_GOLD.darkened(0.3), a), 1.0)
	draw_circle(wc, wr * 0.5, Color(P.K_WOOD, a), true, -1.0, false)
	draw_circle(wc, 1.5, Color(P.K_GOLD, a), true, -1.0, false)
	var ba := -elapsed * 5.0
	draw_circle(wc + Vector2(cos(ba), sin(ba)) * (wr + 3.5), 1.6, Color(P.K_CREAM, a), true, -1.0, false)
	if who != "" and in_room:
		var sweep2: float = clampf((elapsed - 0.35) / 0.3, 0.0, 1.0)
		draw_rect(Rect2(card.position.x + 10, c.y + 12, (w - 20) * sweep2, 2), Color(P.K_DANGER, 0.9 * a))
	elif who != "" and a > 0.05:
		# The Enforcer's entrance: a spotlight snaps on, the portrait slides in from the dark,
		# and a red bar sweeps under the name.
		var k2: float = clampf((elapsed - 0.1) / 0.35, 0.0, 1.0)
		var ease_k: float = 1.0 - pow(1.0 - k2, 3.0)
		var beside: bool = card.position.x >= 80.0   # no room beside the card on a narrow screen: above it
		var px: float = lerpf(-80.0, card.position.x - 74 if beside else c.x - 32, ease_k)
		var pr := Rect2(px, c.y - 40 if beside else card.position.y - 74, 64, 64)
		var spot: float = clampf(elapsed / 0.15, 0.0, 1.0) * a
		draw_colored_polygon(PackedVector2Array([Vector2(pr.get_center().x - 10, 0), Vector2(pr.get_center().x + 10, 0),
			Vector2(pr.end.x + 10, pr.end.y + 6), Vector2(pr.position.x - 10, pr.end.y + 6)]), Color(1.0, 0.85, 0.6, 0.07 * spot))
		Art.rbox(self, pr.grow(2), Color(0, 0, 0, 0), Color(accent, 0.9 * a), 3)
		Portraits.draw(self, who, pr, elapsed, elapsed > 0.4 and elapsed < 1.6, "smile")
		var sweep: float = clampf((elapsed - 0.35) / 0.3, 0.0, 1.0)
		draw_rect(Rect2(card.position.x + 10, c.y + 12, (w - 20) * sweep, 2), Color(P.K_DANGER, 0.9 * a))


## Tonight's Enforcer, in the room: a figure twice the height of anyone else there, stepping up
## out of the dark into a hard light, standing over the card.
func _loom(c: Vector2) -> void:
	var k2: float = clampf((elapsed - 0.05) / 0.45, 0.0, 1.0)
	var e: float = 1.0 - pow(1.0 - k2, 3.0)
	var u: float = 3.5 if size.x > size.y else 4.6
	var foot := Vector2(c.x, c.y - 58.0 + 52.0 * u * 0.36 + (1.0 - e) * 60.0)
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - 24, 0), Vector2(c.x + 24, 0), Vector2(c.x + 150, c.y), Vector2(c.x - 150, c.y)]), Color(1.0, 0.8, 0.6, 0.13 * e))
	Guides.draw(self, who, foot, u, "smile", elapsed, elapsed > 0.4 and elapsed < 1.6)
	if e < 1.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6 * (1.0 - e)))
