extends Control
## The token you're dragging: a full copy of it (frame, rarity, price and all), lifted off the slot
## with a pop, a shadow under it, and a tilt that follows how fast you swing it. When it comes from
## a box you have to drag it out of (a Cage window, the free-pick box) it builds as you go: it
## grows and glows, ticks climb in pitch, and the box's border (which reads `lift`) brightens and
## races; the moment it's out, a burst and a whoosh say "let go now".
## Made by TokenButton._get_drag_data; Godot moves it with the pointer.

const P := preload("res://scenes/ui/palette.gd")

## Read by the boxes while a drag is on: 0 at the start .. 1 at the box's edge; `outside` once out.
static var lift := 0.0
static var outside := false
static var out_t := 9.0          ## seconds since it left its box (the boxes flash once)
static var last_center := Vector2.ZERO   ## where the token was last shown (canvas), for the snap back
static var active := false
static var current = null        ## the ghost being dragged now (for tools and tests)

var src                          ## the token being dragged
var holder: Control              ## scaled and tilted; holds the copy
var copy                         ## the copy of the token
var home: Callable               ## the box to drag it out of (a global Rect2), if any
var base := 1.0                  ## the source token's on-screen scale
var base_rot := 0.0
var lift_y := 0.0                ## on a touch screen the token rides a little above the finger
var t := 0.0
var tilt := 0.0
var _last_mouse := Vector2.ZERO
var _start_edge := -1.0
var _ticks := 0
var _sparks: Array = []          ## [pos, vel, life] in this node's space


func setup(token) -> void:
	src = token
	home = token.drag_home
	var gt: Transform2D = token.get_global_transform()
	base = gt.get_scale().x
	base_rot = gt.get_rotation()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 200   # over everything, overlays and the free-pick box included
	z_as_relative = false
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	copy = token.clone()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.position = -token.size / 2.0
	holder.add_child(copy)
	lift_y = -token.size.y * base * 0.35 if DisplayServer.is_touchscreen_available() else 0.0
	holder.position = Vector2(0, lift_y)
	holder.rotation = base_rot
	holder.scale = Vector2(base, base)
	lift = 0.0
	outside = false
	out_t = 9.0
	active = true
	current = self
	_last_mouse = token.get_global_mouse_position()


func _exit_tree() -> void:
	active = false
	current = null
	lift = 0.0
	outside = false


func _process(delta: float) -> void:
	t += delta
	var m: Vector2 = global_position   # Godot pins the preview to the pointer
	# Lean into the swing: the faster it moves sideways, the more it tips (a spring settles it).
	var vx: float = (m.x - _last_mouse.x) / maxf(delta, 0.001)
	_last_mouse = m
	tilt = lerpf(tilt, clampf(vx * 0.0011, -0.35, 0.35), minf(1.0, delta * 14.0))
	_measure()
	if outside:
		out_t += delta
	# The pick-up pop (overshoot, then settle), a little bigger the nearer it is to the edge.
	var pop: float = 1.0 - exp(-t * 9.0) * cos(t * 20.0)
	var s: float = base * (1.0 + 0.16 * pop + 0.10 * lift + (0.08 * maxf(0.0, 1.0 - out_t * 5.0) if outside else 0.0))
	holder.scale = Vector2(s, s)
	holder.rotation = base_rot + tilt + sin(t * 5.0) * 0.02
	holder.position = Vector2(0, lift_y - 3.0 * pop - 2.0 * lift)
	last_center = get_global_transform() * holder.position
	for sp in _sparks:
		sp[0] += sp[1] * delta
		sp[1] *= 0.9
		sp[2] -= delta
	_sparks = _sparks.filter(func(sp): return sp[2] > 0.0)
	queue_redraw()


## How far towards its box's edge the pointer has come, and the beats on the way.
func _measure() -> void:
	if not home.is_valid():
		return
	var r = home.call()
	if not (r is Rect2) or r.size == Vector2.ZERO:
		return
	var m: Vector2 = global_position   # Godot pins the preview to the pointer
	if r.has_point(m):
		var edge: float = minf(minf(m.x - r.position.x, r.end.x - m.x), minf(m.y - r.position.y, r.end.y - m.y))
		if _start_edge < 0.0:
			_start_edge = maxf(edge, 6.0)
		lift = clampf(1.0 - edge / _start_edge, 0.0, 1.0)
		if outside:   # back inside: it settles again
			outside = false
			_ticks = int(lift * 3.0)
		var step: int = int(lift * 3.0)   # rising ticks at a third and two thirds of the way
		if step > _ticks:
			_ticks = step
			_sfx("tick", 1.0 + 0.35 * step)
	elif not outside:
		outside = true
		lift = 1.0
		out_t = 0.0
		_ticks = 3
		_sfx("whoosh", 1.35)
		_sfx("chip_place", 1.5)
		var main = get_tree().root.get_node_or_null("Main")
		if main != null and main.has_method("buzz"):
			main.buzz("tick")
		for i in range(18):   # a ring of sparks off the token
			var a: float = TAU * i / 18.0 + randf() * 0.2
			_sparks.append([holder.position, Vector2(cos(a), sin(a)) * (90.0 + randf() * 70.0) * base, 0.35 + randf() * 0.2])


func _draw() -> void:
	if copy == null:
		return
	var sz: Vector2 = copy.size * holder.scale.x
	var c: Vector2 = holder.position
	# The shadow, dropped further the higher it's lifted.
	var drop: Vector2 = Vector2(3.0, 6.0) * base * (1.0 + 0.6 * lift)
	draw_set_transform(c + drop, holder.rotation, Vector2.ONE)
	draw_rect(Rect2(-sz / 2.0, sz), Color(0, 0, 0, 0.38), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# A glow that swells and quickens towards the edge, and burns bright once it's out.
	var glow: float = lift * (0.5 + 0.5 * sin(t * (6.0 + 16.0 * lift)))
	if outside:
		glow = 1.0
	if glow > 0.02:
		var col: Color = P.GOOD.lerp(P.GOLD, 0.3) if outside else P.GOLD
		for k in range(3):
			var g: float = (3.0 + k * 3.0) * base
			draw_set_transform(c, holder.rotation, Vector2.ONE)
			draw_rect(Rect2(-sz / 2.0 - Vector2(g, g), sz + Vector2(g, g) * 2.0), Color(col, glow * (0.22 - k * 0.06)), true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for sp in _sparks:
		var a: float = clampf(sp[2] / 0.4, 0.0, 1.0)
		draw_rect(Rect2(sp[0] - Vector2(1.5, 1.5) * base, Vector2(3, 3) * base), Color(P.GOLD.lerp(P.CREAM, 1.0 - a), a), true)


## The Sfx autoload, looked up at run time (so this script also loads where autoloads don't exist).
func _sfx(cue: String, pitch: float = 1.0) -> void:
	var sfx = get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.play(cue, pitch)
