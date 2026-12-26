extends Control
## The room around the table's wheel: the lamp over it and a few onlookers behind it.
##   - The lamp: a warm pool of light behind the wheel and a sheen across it (the `front` node,
##     drawn over the wheel, additive). A big win sets it swinging; a busted table dims it
##     (and the wheel) until the next table.
##   - The crowd: 4-6 dark silhouettes standing behind the wheel's upper rim. They lean in while
##     a long count runs, jump when a spin pays the whole table, and sag at a bust.
## Cheap by design: a handful of circles and polygons, redrawn only while something moves (and at
## the ambient rate otherwise). The table screen places this behind the wheel and `front` after it.

const P := preload("res://scenes/ui/palette.gd")

var wheel: Control            ## the wheel view it gathers round
var front: Control            ## the lamp's sheen, over the wheel
var crowd_on := true          ## Options > Crowd
var still := false            ## Options > Room motion OFF: nothing sways

var t := 0.0
var swing := 0.0              ## the lamp's swing (radians, decaying)
var _swing_t := 0.0
var dim := 0.0                ## 0 lit .. 1 busted
var _dim_to := 0.0
var lean := 0.0               ## the crowd leaning in (0..1)
var _lean_to := 0.0
var jump_t := -1.0            ## seconds since the crowd jumped (-1: not jumping)
var sag := 0.0                ## a bust: heads drop
var _busy := 0.0              ## seconds of animation left (full-rate redraws)

## The onlookers: where they stand, as fractions of the wheel's radius from its centre (x out to
## the side, y up), their size and their phase. The last two only fit on wide layouts.
const PEOPLE := [
	[-1.02, -0.58, 1.0, 0.0], [-0.86, -0.9, 0.92, 1.3], [0.98, -0.66, 1.05, 2.1],
	[0.82, -0.94, 0.9, 0.7], [-1.16, -0.18, 0.96, 2.8], [1.14, -0.26, 0.98, 1.9],
]
const SKIN := [Color("#2a2226"), Color("#221c24"), Color("#2c2420"), Color("#1e1a22"), Color("#262024"), Color("#241e1c")]
const COAT := [Color("#141018"), Color("#1a1214"), Color("#10141a"), Color("#181414"), Color("#12161a"), Color("#161216")]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## A spin paid big: `k` is its Take against the table's payment. Half the payment sets the lamp
## swinging; the whole of it swings it hard and sends the crowd up.
func big_win(k: float) -> void:
	if k >= 0.5 and not still:
		swing = clampf(0.12 + 0.18 * minf(k, 2.0), 0.0, 0.42)
		_swing_t = 0.0
		_busy = maxf(_busy, 6.0)
	if k >= 1.0 and crowd_on:
		jump_t = 0.0
		_busy = maxf(_busy, 2.0)


## The table is lost: the lamp dims and the crowd sags.
func bust() -> void:
	_dim_to = 1.0
	sag = 1.0
	_lean_to = 0.0
	_busy = maxf(_busy, 2.5)


## A new table (or leaving it): the lamp comes back up.
func reset() -> void:
	_dim_to = 0.0
	sag = 0.0
	_lean_to = 0.0
	jump_t = -1.0
	_busy = maxf(_busy, 1.5)


## The crowd leans in while a long count runs (and sits back after).
func lean_in(on: bool) -> void:
	_lean_to = 1.0 if on and crowd_on else 0.0
	_busy = maxf(_busy, 1.0)


func _process(delta: float) -> void:
	if wheel == null or not is_visible_in_tree():
		return
	t += delta
	_busy = maxf(0.0, _busy - delta)
	_swing_t += delta
	dim = move_toward(dim, _dim_to, delta * (1.2 if _dim_to > dim else 0.8))
	lean = move_toward(lean, _lean_to, delta * 2.5)
	if jump_t >= 0.0:
		jump_t += delta
		if jump_t > 1.6:
			jump_t = -1.0
	if _dim_to == 0.0:
		sag = move_toward(sag, 0.0, delta)
	wheel.modulate = Color(1, 1, 1).lerp(Color(0.55, 0.55, 0.64), dim)
	if _busy > 0.0 or P.ambient():
		queue_redraw()
		if front != null:
			front.queue_redraw()


## The lamp's swing now (radians): a damped pendulum, about 1.4 swings a second.
func lamp_angle() -> float:
	if still:
		return 0.0
	return swing * exp(-_swing_t * 0.55) * sin(_swing_t * TAU * 0.7) + 0.01 * sin(t * 0.8)


## How bright the lamp is (a bust dims it, with a flicker on the way down).
func lamp_level() -> float:
	var lv: float = 1.0 - 0.6 * dim
	if dim > 0.05 and dim < 0.95 and fmod(t * 13.0, 3.0) < 0.6:
		lv *= 0.7
	return lv


## The wheel's centre and radius in this node's space.
func _wheel_circle() -> Array:
	var gx: Transform2D = wheel.get_global_transform()
	var inv: Transform2D = get_global_transform().affine_inverse()
	var c: Vector2 = inv * (gx * (wheel.size / 2.0))
	var r: float = (floor(minf(wheel.size.x, wheel.size.y) / 2.0) - 2.0) * gx.get_scale().x / maxf(0.001, get_global_transform().get_scale().x)
	return [c, r]


## Where the lamp's light falls: above the wheel's centre, swung to one side.
func _pool(c: Vector2, r: float) -> Vector2:
	return c + Vector2(sin(lamp_angle()) * r * 1.6, -r * 0.08)


func _draw() -> void:
	if wheel == null:
		return
	var wc: Array = _wheel_circle()
	var c: Vector2 = wc[0]
	var r: float = wc[1]
	if r < 8.0:
		return
	# The lamp's pool of light on the table around the wheel.
	var lv: float = lamp_level()
	var pc: Vector2 = _pool(c, r)
	for i in 5:
		draw_circle(pc, r * (1.5 - i * 0.12), Color(P.LAMP, 0.035 * lv), true, -1.0, false)
	if crowd_on:
		_draw_crowd(c, r)


func _draw_crowd(c: Vector2, r: float) -> void:
	var n: int = 4 if P.portrait else 6
	var h: float = r * 0.12   # head radius
	for i in n:
		var pp: Array = PEOPLE[i]
		var s: float = pp[2]
		var side: float = signf(pp[0])
		var at: Vector2 = c + Vector2(pp[0], pp[1]) * r
		# Idle: a slow sway. Lean: in toward the wheel and a little up. Sag: heads drop.
		at.x += sin(t * 0.9 + pp[3]) * h * 0.12 - side * lean * r * 0.08
		at.y += -lean * h * 0.4 + sag * h * 0.5
		if jump_t >= 0.0:   # a jackpot: everyone goes up, a beat apart
			var jt: float = jump_t - pp[3] * 0.06
			if jt > 0.0 and jt < 1.2:
				at.y -= absf(sin(jt * TAU * 1.25)) * h * 1.6 * (1.0 - jt / 1.2)
		_person(at, h * s, SKIN[i], COAT[i], side, i)


## One onlooker: shoulders, neck and head, a warm rim of lamplight on the top edge.
func _person(at: Vector2, h: float, skin: Color, coat: Color, side: float, i: int) -> void:
	var rim := Color(P.LAMP, 0.22 * lamp_level())
	var sw: float = h * 1.9   # half the shoulders' width
	var top: float = at.y + h * 0.9
	var body := PackedVector2Array([Vector2(at.x - sw, top + h * 0.7), Vector2(at.x - sw * 0.7, top), Vector2(at.x + sw * 0.7, top),
		Vector2(at.x + sw, top + h * 0.7), Vector2(at.x + sw, top + h * 10.0), Vector2(at.x - sw, top + h * 10.0)])
	draw_colored_polygon(body, coat)
	draw_line(Vector2(at.x - sw * 0.7, top), Vector2(at.x + sw * 0.7, top), rim, maxf(1.0, h * 0.12))
	draw_rect(Rect2(at.x - h * 0.35, at.y + h * 0.5, h * 0.7, h * 0.6), skin)   # the neck
	draw_circle(at, h, skin, true, -1.0, false)
	draw_arc(at, h, PI * 1.1, PI * 1.9, 10, rim, maxf(1.0, h * 0.14), false)
	if i % 3 == 1:   # a hat on some
		draw_rect(Rect2(at.x - h * 1.3, at.y - h * 0.55, h * 2.6, h * 0.3), coat)
		draw_rect(Rect2(at.x - h * 0.8, at.y - h * 1.25, h * 1.6, h * 0.75), coat)


## The lamp's sheen over the wheel (drawn by `front`, additive): a soft spot that follows the swing.
func draw_front(ci: CanvasItem) -> void:
	if wheel == null:
		return
	var wc: Array = _wheel_circle()
	var r: float = wc[1]
	if r < 8.0:
		return
	var inv: Transform2D = ci.get_global_transform().affine_inverse() * get_global_transform()
	var pc: Vector2 = inv * _pool(wc[0], r)
	var lv: float = lamp_level()
	for i in 4:
		ci.draw_circle(pc + Vector2(0, -r * 0.1), r * (0.85 - i * 0.17), Color(P.LAMP, 0.025 * lv), true, -1.0, false)
