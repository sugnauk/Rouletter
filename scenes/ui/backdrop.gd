extends Control
## The Gilded Ace after midnight, out of focus: the same room as the home screen's live table,
## seen past the screen you're using. A deep night gradient (ink blue up top, burgundy low down),
## the room's life (scenes/ui/ambience.gd: drifting lights, people passing, far-table
## flashes), two lamp glows that breathe, motes that catch their light, and a vignette. It fills
## the whole window. Purely decorative; `level` (set by main) keeps it calm behind play.

const P := preload("res://scenes/ui/palette.gd")
const Ambience := preload("res://scenes/ui/ambience.gd")
const RoomArt := preload("res://scenes/ui/room_art.gd")
const Content := preload("res://core/content.gd")

const Swirl := preload("res://scenes/ui/swirl.gdshader")
const SHADE_PLAY := 0.74   ## how far the painted room is dimmed behind the table and the Cage...
const SHADE_MENU := 0.78   ## ...and behind the menus (the Ground Floor), so words read over it


var t := 0.0
var motes: Array = []
var lamps: Array = [Vector2(0.62, 0.12), Vector2(0.18, 0.2)]   ## as fractions of the window
var sign_on := true
var level := 1.0          ## how lively the room is: 1 full, 0.5 calm (behind play), 0 still (main sets it)
var amb = Ambience.new(7, 34, 0.04, 0.7)
var warm := 0.0           ## a hot streak at the table warms the room (0..1)...
var cool := 0.0           ## ...and a cold run cools it
var room: Dictionary = {}  ## tonight's room (Content.NIGHT_ROOMS): tints the gradient and the lamps; {} off a run
var _warm_to := 0.0
var _cool_to := 0.0
var _tint_hold := 0.0


## The table's mood: called every frame while it wants a tint; it fades away when it stops.
func tint(w: float, c: float) -> void:
	_warm_to = w
	_cool_to = c
	_tint_hold = 0.3


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The great wheel of light behind play. It's drawn small, one pixel to each chunky pixel you
	# see, about 15 times a second, then stretched: a full-size shader would cost every frame.
	_swirl_port = SubViewport.new()
	_swirl_port.disable_3d = true
	_swirl_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_swirl_port)
	_swirl = ColorRect.new()
	_swirl.material = ShaderMaterial.new()
	_swirl.material.shader = Swirl
	_swirl_port.add_child(_swirl)
	_swirl_view = TextureRect.new()
	_swirl_view.texture = _swirl_port.get_texture()
	_swirl_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_swirl_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_swirl_view.stretch_mode = TextureRect.STRETCH_SCALE
	_swirl_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swirl_view.show_behind_parent = true
	_swirl_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_swirl_view)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(30):
		motes.append({"p": Vector2(rng.randf(), rng.randf()), "v": rng.randf_range(0.006, 0.02), "ph": rng.randf() * TAU})


var _swirl: ColorRect
var _swirl_port: SubViewport
var _swirl_view: TextureRect
var _swirl_wait := 0.0
const CELL := 2.0         ## canvas units one of its pixels covers


## The swirl in tonight's colours: the room's accent, sunk into the theme's own.
func _paint_swirl() -> void:
	var m: ShaderMaterial = _swirl.material
	var hue: Color = Color(room.accent) if not room.is_empty() else Color("#8a5cff")
	if warm > 0.0:
		hue = hue.lerp(Color("#ff8a2a"), 0.7 * warm)
	if cool > 0.0:
		hue = hue.lerp(Color("#4a7aff"), 0.6 * cool)
	m.set_shader_parameter("deep", room_top().lerp(hue.darkened(0.82), 0.6))
	m.set_shader_parameter("mid", room_low().lerp(hue.darkened(0.6), 0.75))
	m.set_shader_parameter("high", room_low().lerp(hue.darkened(0.35), 0.85))
	var px := Vector2i((size / CELL).ceil().clamp(Vector2(8, 8), Vector2(1024, 1024)))
	if _swirl_port.size != px:
		_swirl_port.size = px
		_swirl.size = Vector2(px)
	m.set_shader_parameter("size", Vector2(px))
	m.set_shader_parameter("cell", 1.0)
	m.set_shader_parameter("t", t)
	_swirl_port.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	_swirl_view.visible = not P.LIGHT
	_swirl_wait -= delta
	if not P.LIGHT and _swirl_wait <= 0.0:
		_swirl_wait = 1.0 / 15.0 if level > 0.0 else 0.5   # (Room motion OFF: it holds still, and only follows the colours)
		_paint_swirl()
	_tint_hold = maxf(0.0, _tint_hold - delta)
	if _tint_hold <= 0.0:
		_warm_to = 0.0
		_cool_to = 0.0
	warm = move_toward(warm, _warm_to, delta * 0.6)
	cool = move_toward(cool, _cool_to, delta * 0.6)
	if warm > 0.0 or cool > 0.0:
		queue_redraw()
	amb.update(delta, level)
	if level <= 0.0:
		return
	t += delta * (0.6 + 0.4 * level)
	for m in motes:
		m.p.y -= m.v * delta * level
		m.p.x += sin(t * 0.7 + m.ph) * delta * 0.004 * level
		if m.p.y < -0.01:
			m.p.y = 1.01
	sign_on = not (fmod(t, 7.3) > 6.9 and fmod(t * 20.0, 2.0) > 1.0)
	if P.ambient():   # the motes drift slowly: 30 redraws a second is plenty
		queue_redraw()


func _draw() -> void:
	var W := size.x
	var H := size.y
	if not P.LIGHT:   # (the swirl is the room; motes catch the light)
		for m in motes:
			draw_rect(Rect2((m.p * size).round(), Vector2(1, 1)), Color(1, 0.92, 0.75, 0.22))
		amb.draw_front(self, size, level)
		return
	# The night gradient, in bands so it stays pixel-crisp.
	var bands := 14
	for i in range(bands):
		var col: Color = room_top().lerp(room_low(), float(i) / (bands - 1))
		draw_rect(Rect2(0, floor(H * i / bands), W, ceil(H / bands) + 1), col)
	# Tonight's painted room (the Ground Floor behind the menus), dimmed so the game reads over it.
	var rm: Dictionary = room if RoomArt.has(room) else Content.NIGHT_ROOMS[0]
	RoomArt.draw(self, rm, size, t, 1.0, level)
	var shade: float = SHADE_MENU if room.is_empty() else SHADE_PLAY
	draw_rect(Rect2(Vector2.ZERO, size), Color(room_top().darkened(0.0 if P.LIGHT else 0.55), 0.93 if P.LIGHT else shade))
	# Lamp glows overhead, breathing slowly.
	for li in range(lamps.size()):
		var l: Vector2 = lamps[li] * size
		var breathe := 1.0 + 0.2 * sin(t * 0.6 + li * 2.1)
		for i in range(5):
			draw_circle(l, 170.0 - i * 30.0, Color(lamp(), (0.014 + i * 0.006) * breathe * (2.0 if P.LIGHT else 1.0)), true, -1.0, false)
	# The room: drifting lights, people passing, far tables flaring (scenes/ui/ambience.gd).
	amb.draw_people(self, size, level)
	# Smoke motes, brighter where the lamps catch them.
	for m in motes:
		var mp: Vector2 = m.p * size
		var near := 0.0
		for l in lamps:
			near = maxf(near, 1.0 - clampf(mp.distance_to(l * size) / 170.0, 0.0, 1.0))
		draw_rect(Rect2(mp.round(), Vector2(1, 1)), Color(0.45, 0.35, 0.2, 0.06 + 0.12 * near) if P.LIGHT else Color(1, 0.88, 0.65, 0.08 + 0.28 * near))
	amb.draw_front(self, size, level)
	# The table's mood: amber when you're hot, blue when you've gone cold.
	if warm > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.55, 0.15, 0.09 * warm))
		for i in range(4):
			draw_circle(Vector2(W * 0.5, H * 1.05), H * (0.9 - i * 0.18), Color(1.0, 0.5, 0.15, 0.035 * warm), true, -1.0, false)
	if cool > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.35, 0.7, 0.1 * cool))
	# A soft vignette pulls the eye to the middle: a gentle radial falloff with no straight edges
	# (stepped strips along the window's edges read as hard borders on a phone). Upright phone
	# screens skip it: the play area already fills them.
	if W > H:
		var c := Vector2(W * 0.5, H * 0.5)
		var R: float = c.length()
		for i in range(8):
			var k: float = float(i) / 7.0
			draw_arc(c, R * (0.78 + 0.22 * k), 0.0, TAU, 64, P.shade(0.05 + 0.04 * k), R * 0.06, false)


## The room's light: the theme's colours, leaned toward tonight's room.
const ROOM_MIX := 0.45


func room_top() -> Color:
	return P.ROOM_TOP if room.is_empty() else P.ROOM_TOP.lerp(Color(room.top), ROOM_MIX * (0.5 if P.LIGHT else 1.0))


func room_low() -> Color:
	return P.ROOM_LOW if room.is_empty() else P.ROOM_LOW.lerp(Color(room.low), ROOM_MIX * (0.5 if P.LIGHT else 1.0))


func lamp() -> Color:
	return P.LAMP if room.is_empty() else P.LAMP.lerp(Color(room.lamp), 0.6)


## Small neon sign, drawn by screens that have room for it.
static func neon(ci: CanvasItem, pos: Vector2, text: String, on: bool) -> void:
	var font := P.title_font()
	var col := Color("#ff4fa3") if on else Color("#4a2236")
	if on:
		for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			ci.draw_string(font, pos + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(col, 0.35))
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
