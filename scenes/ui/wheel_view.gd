extends Control
## Pixel wheel for any board: pockets in wheel order, a counter-rotating ball that skids and
## drops into its pocket. `spin_to(pocket)` animates and emits `spin_done`.

signal spin_done
signal fret(speed: float)          ## the ball clicked over a fret (speed 0..1, for the tick's pitch)
signal bounce(n: int)               ## the ball bounced as it dropped into the pockets
signal dropped                      ## the ball left the track and started down the cone
signal hop(pocket: int, n: int)     ## the ball came down on `pocket` mid-skitter (n: which hop)

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")

var board = null
var result: int = -99
var idle_spin := false
var animating := false
var wheel_rot: float = 0.0
var ball_angle: float = -PI / 2.0
var ball_radius_k: float = 0.915  ## ball radius as a fraction of the outer rim (0.915: rolling on the track)
var weights: Dictionary = {}      ## Crooked Wheel: pocket -> width (wider wedges)
var arc: Array = []               ## Carousel: pockets in the hot arc (gold rim)...
var next_arc: Array = []          ## ...and where it goes after this spin (faint)
var highlight: Array = []         ## pockets lit in cyan
var marks: Dictionary = {}        ## pocket -> 1 (it scores this spin) or 2 (it pays the table off): gold ticks by the plates
var twin := false                 ## Twin Ball: a second ball
var result2: int = -99
var ball2_angle: float = PI / 2.0
var ball2_radius_k: float = 0.915
var ball_kind := "ivory"          ## the Ball Bag: the thrown ball's look (core/balls.gd)
var ball_eng := ""
var lit: Array = []               ## a multi ball's extra pockets: {pocket, k (0..1 split-off)}
var zoom := 1.0                   ## the decisive-throw lean: the wheel grows towards you
var focus_k := 0.0                ## the close-up: 0 zooms about the wheel's centre, 1 follows the ball
var _ball_lp := Vector2.ZERO      ## where the ball was last drawn (wheel-local, before the lean)
var trail: Array = []             ## the ball's last few positions while it rolls (its trail)
var flick := 0.0                  ## the throw: a flash of light running round the rim (1 -> 0)
var land := 0.0                   ## the landing: rays from the pocket (1 -> 0)
var wobble := 0.0                 ## the teeter: the ball trembling on a fret
var tilt := 0.0                   ## the wobble moment: the whole wheel sways (radians)
var spot := 0.0                   ## the spotlight moment: the ball glows and trails fire (0..1)
var _last_rel := -1
var _last_rk := 0.95
var _rk_falling := false
var _bounces := 0
## The wheel itself is pixel art painted once into two textures (scenes/ui/wheel_art.gd): the
## bowl, and the rotor that turns, both drawn with nearest filtering so every pixel stays crisp.
## The ball, trails and highlights go on `fg`, a pixel layer on top, redrawn every frame.
var fg: Control
var nums: Control   ## the pocket numbers, as sharp text over the pixel wheel
static var _numfont: Font = null
var finish = null   ## a finish to show instead of the equipped one (a preview), or null
var _tex_bowl: Texture2D
var _tex_rotor: Texture2D
var _cache_key := ""
const WheelArt := preload("res://scenes/ui/wheel_art.gd")
## Painted wheels shared by every WheelView (the table, menus, previews), by look and size.
static var _painted := {}
## The art's density (WheelArt.K): art pixels per canvas pixel. Always 1 in the game (the classic,
## chunky pixel wheel); force_k > 1 paints a finer grid, for tools and comparisons only.
static var force_k := -1
var _k := 1
var _baked := false   ## the numbers are painted into the rotor (else drawn as text on top)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The pocket numbers: high-definition text between the pixel wheel and the ball, drawn at the
	# screen's own resolution (smooth filtering), so they stay sharp on a phone as the wheel turns.
	nums = Control.new()
	nums.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nums.set_anchors_preset(Control.PRESET_FULL_RECT)
	nums.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	nums.draw.connect(_draw_nums)
	add_child(nums)
	draw.connect(nums.queue_redraw)
	fg = Control.new()
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fg.set_anchors_preset(Control.PRESET_FULL_RECT)
	fg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fg.draw.connect(_draw_fg)
	add_child(fg)
	draw.connect(fg.queue_redraw)


func _process(delta: float) -> void:
	_paint_pending()
	_sim_step(delta)
	if idle_spin and not animating:
		wheel_rot += delta * 0.4
		ball_angle -= delta * 0.9
	flick = maxf(0.0, flick - delta * 2.2)
	land = maxf(0.0, land - delta * 1.6)
	if animating and board != null:
		# Fret ticks: the ball passing from one pocket to the next, relative to the wheel.
		var n: int = board.order.size()
		var rel: int = int(floor(fposmod(ball_angle - wheel_rot + PI / 2.0, TAU) / TAU * n))
		if rel != _last_rel:
			_last_rel = rel
			fret.emit(clampf(absf(_speed) / 18.0, 0.0, 1.0))
		# Bounces: the drop's bounce easing dips and recovers; each dip is one bounce.
		if ball_radius_k < _last_rk - 0.0005:
			_rk_falling = true
		elif ball_radius_k > _last_rk + 0.0005 and _rk_falling:
			_rk_falling = false
			_bounces += 1
			bounce.emit(_bounces)
		_last_rk = ball_radius_k
		var c := (size / 2.0).floor()
		var r: float = floor(min(size.x, size.y) / 2.0) - 2.0
		trail.push_front(c + Vector2(cos(ball_angle), sin(ball_angle)) * r * ball_radius_k)
		if trail.size() > 9:
			trail.pop_back()
	elif not trail.is_empty():
		trail.pop_back()
	_speed = (ball_angle - _prev_angle) / maxf(0.001, delta)
	_prev_angle = ball_angle
	if idle_spin or animating or flick > 0.0 or land > 0.0 or not trail.is_empty() or wobble > 0.0 or tilt != 0.0 or spot > 0.0 or ball_eng != "":
		queue_redraw()


var _speed := 0.0
var _prev_angle := 0.0


func _w(p: int) -> float:
	return float(weights.get(p, 1))


func _total_w() -> float:
	var t := 0.0
	for p in board.order:
		t += _w(p)
	return t


## The centre angle of the i-th pocket in wheel order (wedges are as wide as their weight).
func pocket_angle(i: int) -> float:
	var before := 0.0
	for k in range(i):
		before += _w(board.order[k])
	return wheel_rot - PI / 2.0 + (before + _w(board.order[i]) / 2.0) * TAU / _total_w()


func _seg(i: int) -> float:
	return _w(board.order[i]) * TAU / _total_w()


## Where a ball must end up (absolute angle, spun back a few laps) to sit in `pocket`.
func _ball_end(pocket: int, end_rot: float, from: float, laps: float) -> float:
	var idx: int = board.order.find(pocket)
	var rel := pocket_angle(idx) - wheel_rot
	var e := end_rot + rel - TAU * laps
	while e > from - TAU * (laps - 1.0):
		e -= TAU
	return e


## The pocket at angle `rel` on the wheel (measured like pocket_angle, without the wheel's turn).
func pocket_on(rel: float) -> int:
	var n: int = board.order.size()
	var best := 0
	var bd := INF
	for i in range(n):
		var d: float = absf(angle_difference(pocket_angle(i) - wheel_rot, rel))
		if d < bd:
			bd = d
			best = i
	return board.order[best]


## Where `pocket` sits on screen (global coordinates), for effects that start at the wheel.
func pocket_global(pocket: int) -> Vector2:
	var c := (size / 2.0).floor()
	var r: float = floor(min(size.x, size.y) / 2.0) - 2.0
	var i: int = board.order.find(pocket) if board != null else -1
	if i < 0:
		return get_global_transform() * c
	var a := pocket_angle(i)
	return get_global_transform() * (c + Vector2(cos(a), sin(a)) * r * 0.68)


## A multi ball splits after landing: extra balls roll off into `pockets`, one after another.
func split_to(pockets: Array, duration: float = 0.6) -> void:
	lit = []
	for i in range(pockets.size()):
		var l := {"pocket": pockets[i], "k": 0.0}
		lit.append(l)
		var tw := create_tween()
		tw.tween_interval(i * duration * 0.35)
		tw.tween_method(func(v: float):
			l.k = v
			queue_redraw(), 0.0, 1.0, duration).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Spin, and land the ball in `pocket` (the result is already decided; this is only showing it).
## The throw plays out like a real ball, solved backwards so it ends in the right pocket:
##   - on the track it races against the turning wheel, slowing as friction takes hold;
##   - too slow to hold the track, it drops and spirals down the cone, clipping a diamond deflector;
##   - it skitters across the frets in a few shrinking hops (one may kick it back a pocket);
##   - and settles, riding round with the wheel as the wheel slows to a stop.
## `finish` adds a staged last moment on top (the cheesy suspense):
##   "teeter"    stops on the fret just short of its pocket, trembles a beat, then tips in
##   "rattle"    hops between the neighbouring pockets two or three times before it settles
##   "overshoot" rides one pocket past, hangs, and rolls back in
func spin_to(pocket: int, duration: float = 1.9, pocket2: int = -99, finish: String = "") -> void:
	result = -99
	result2 = -99
	lit = []
	trail = []
	flick = 1.0
	_bounces = 0
	_last_rk = 0.95
	_rk_falling = false
	var D: float = maxf(0.4, duration)
	var idx: int = board.order.find(pocket)
	var seg: float = _seg(idx)
	var t_rel: float = pocket_angle(idx) - wheel_rot   # the pocket's angle on the wheel
	_sim = {"t": 0.0, "D": D, "rot0": wheel_rot, "rot_turn": TAU * 1.5 + randf() * TAU, "finish": finish,
		"pocket": pocket, "pocket2": pocket2, "balls": []}
	_sim.balls.append(_plan_ball(ball_angle, t_rel, seg, D, finish == "teeter", 0.0))
	twin = pocket2 != -99
	if twin:
		var i2: int = board.order.find(pocket2)
		ball2_angle = ball_angle + PI
		_sim.balls.append(_plan_ball(ball2_angle, pocket_angle(i2) - wheel_rot, _seg(i2), D, false, 0.06))
	ball_radius_k = 0.915
	ball2_radius_k = 0.915
	animating = true


var _sim: Dictionary = {}   ## the throw in progress (see spin_to), or {}


## The wheel's angle at time t of the throw: it slows smoothly to a stop (an ease-out quart).
func _rot_at(t: float) -> float:
	var u: float = clampf(t / _sim.D, 0.0, 1.0)
	return _sim.rot0 + _sim.rot_turn * (1.0 - pow(1.0 - u, 4.0))


## Plan one ball's throw so it ends in the pocket at `t_rel` on the wheel. `lag` delays its drop a
## little (a Twin Ball's second ball comes down just after the first).
func _plan_ball(a0: float, t_rel: float, seg: float, D: float, on_fret: bool, lag: float) -> Dictionary:
	var t_fall: float = D * (0.58 + lag)     # too slow to hold the track
	var t_hit: float = D * (0.72 + lag)      # down the cone, into the pockets
	var t_set: float = D * 0.93              # settled
	# The hops across the frets, as offsets from the pocket (in pockets). The ball travels backwards
	# against the wheel, so it arrives a pocket or two "ahead" and bounces its way home; sometimes a
	# fret kicks it back past, and it rolls in.
	var hops: Array = [2.2, 0.9, -0.35, 0.0] if randf() < 0.5 else ([1.5, 0.4, 0.0] if randf() < 0.6 else [2.6, 1.2, 0.3, -0.2, 0.0])
	if on_fret:   # the teeter: it ends up on the fret, half a pocket short
		hops[hops.size() - 1] = 0.5
	var k: float = 2.4 / D                   # how hard friction bites on the track
	var hit_abs: float = _rot_at_static(D, t_hit) + t_rel + hops[0] * seg
	# How far it travels before the drop: whole laps, so it lands just where it must.
	var laps: float = clampf(D * 2.4, 1.6, 5.0)
	var w: float = fposmod(a0 - hit_abs, TAU) + TAU * floor(laps)
	return {"a0": a0, "w": w, "k": k, "t_fall": t_fall, "t_hit": t_hit, "t_set": t_set, "t_rel": t_rel,
		"seg": seg, "hops": hops, "deflect": randf() < 0.7, "dphase": randf()}


## _rot_at before _sim's turn is known to the caller (same curve).
func _rot_at_static(D: float, t: float) -> float:
	var u: float = clampf(t / D, 0.0, 1.0)
	return _sim.rot0 + _sim.rot_turn * (1.0 - pow(1.0 - u, 4.0))


## Where a planned ball is at time t: [angle, radius as a fraction of the rim].
func _ball_at(b: Dictionary, t: float) -> Array:
	var rot: float = _rot_at(t)
	if t < b.t_hit:
		# Racing round the track, losing speed to friction (exponential decay).
		var e: float = (1.0 - exp(-b.k * t)) / (1.0 - exp(-b.k * b.t_hit))
		var a: float = b.a0 - b.w * e
		var rr: float = 0.915 + 0.004 * sin(t * 47.0)   # a faint chatter on the track
		if t > b.t_fall:
			# Off the track: gravity takes it down the cone, faster and faster.
			var s2: float = (t - b.t_fall) / (b.t_hit - b.t_fall)
			rr = 0.915 - 0.21 * s2 * s2
			if b.deflect and s2 > 0.35 and s2 < 0.6:   # it clips a diamond: a hop out and a jink
				var dv: float = sin((s2 - 0.35) / 0.25 * PI)
				rr += 0.045 * dv
				a += 0.06 * dv * (1.0 if b.dphase < 0.5 else -1.0)
		return [a, rr]
	var hops: Array = b.hops
	if t < b.t_set:
		# Skittering over the frets: each hop shorter and lower than the last.
		var n: int = hops.size() - 1
		var f: float = (t - b.t_hit) / (b.t_set - b.t_hit) * n
		var j: int = mini(int(f), n - 1)
		var p: float = f - j
		var from: float = hops[j]
		var to: float = hops[j + 1]
		var rel: float = b.t_rel + lerpf(from, to, sin(p * PI * 0.5)) * b.seg
		var h: float = 0.11 / (j + 1.0)
		var base: float = lerpf(0.705, 0.6, p) if j == 0 else 0.6
		return [rot + rel, base + h * 4.0 * p * (1.0 - p)]
	return [rot + b.t_rel + hops[hops.size() - 1] * b.seg, 0.6]


## The nudge: the settled ball hops `d` pockets along the wheel (minus is anticlockwise), one
## fret at a time. With `still` (Room motion off, or a fast game) it's just there.
func nudge_to(d: int, still: bool = false) -> void:
	var n: int = board.order.size()
	var at: int = board.order.find(result)
	if at < 0 or d == 0:
		return
	var tw := create_tween()
	for i in absi(d):
		var i0: int = posmod(at + signi(d) * i, n)
		var i1: int = posmod(at + signi(d) * (i + 1), n)
		var a0: float = pocket_angle(i0)
		var a1: float = a0 + signi(d) * (_seg(i0) + _seg(i1)) / 2.0
		tw.tween_method(func(v: float):
			ball_angle = lerpf(a0, a1, v)
			ball_radius_k = 0.6 + 0.09 * sin(v * PI)
			queue_redraw(), 0.0, 1.0, 0.01 if still else 0.2)
		tw.tween_callback(func(): bounce.emit(i + 1))
	tw.tween_callback(func():
		result = board.order[posmod(at + d, n)]
		ball_angle = pocket_angle(board.order.find(result))
		ball_radius_k = 0.6
		land = 0.0 if still else 1.0
		queue_redraw())
	await tw.finished


## Advance the throw; when it's over, play the finish (if any) and report the landing.
func _sim_step(delta: float) -> void:
	if _sim.is_empty():
		return
	var t_was: float = _sim.t
	_sim.t += delta
	var t: float = minf(_sim.t, _sim.D)
	var b: Dictionary = _sim.balls[0]
	if t_was < b.t_fall and t >= b.t_fall:
		dropped.emit()
	if t > b.t_hit and t < b.t_set:   # each hop landing: which pocket it touched down on
		var nh: int = b.hops.size() - 1
		var j: int = int((t - b.t_hit) / (b.t_set - b.t_hit) * nh)
		if j > int(_sim.get("hop_j", -1)):
			_sim.hop_j = j
			var land_rel: float = b.t_rel + float(b.hops[j]) * b.seg
			hop.emit(pocket_on(land_rel), j + 1)
	wheel_rot = _rot_at(t)
	var b0: Array = _ball_at(_sim.balls[0], t)
	ball_angle = b0[0]
	ball_radius_k = b0[1]
	if _sim.balls.size() > 1:
		var b1: Array = _ball_at(_sim.balls[1], t)
		ball2_angle = b1[0]
		ball2_radius_k = b1[1]
	queue_redraw()
	if _sim.t >= _sim.D:
		var sim: Dictionary = _sim
		_sim = {}
		_finish(sim)


## The staged last moment (teeter, rattle, overshoot), then the landing.
func _finish(sim: Dictionary) -> void:
	var pocket: int = sim.pocket
	var exact: float = wheel_rot + sim.balls[0].t_rel
	var seg: float = sim.balls[0].seg
	var tw := create_tween()
	tw.tween_interval(0.01)
	match sim.finish:
		"teeter":   # on the fret: a tremble, a breath, then over it goes
			tw.tween_method(func(v: float):
				wobble = v
				queue_redraw(), 1.0, 0.0, 0.55)
			tw.tween_property(self, "ball_angle", exact, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		"rattle":   # hops: next door, back past, next door again, then home, each with a clack
			var hops: Array = [seg, -seg, seg * 0.6, 0.0] if randf() < 0.5 else [-seg, seg, 0.0]
			for h in hops:
				tw.tween_property(self, "ball_angle", exact + h, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_callback(func():
					_bounces += 1
					bounce.emit(_bounces))
		"overshoot":   # rides one pocket past, hangs on the far fret, and rolls back in
			tw.tween_property(self, "ball_angle", exact - seg * 1.1, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(v: float):
				wobble = v
				queue_redraw(), 0.8, 0.0, 0.3)
			tw.tween_property(self, "ball_angle", exact, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		animating = false
		wobble = 0.0
		ball_angle = exact
		ball_radius_k = 0.6
		result = pocket
		result2 = sim.pocket2
		land = 1.0
		queue_redraw()
		spin_done.emit())


func _draw() -> void:
	if board == null:
		return
	var c := (size / 2.0).floor()
	var r: float = floor(min(size.x, size.y) / 2.0) - 2.0
	if r < 8.0:
		return
	_ensure_cache(r)
	var ts: Vector2 = _tex_bowl.get_size() / float(_k)   # a K-times finer texture, drawn at the same size
	draw_circle(c + Vector2(1, 2), r + 3.0, Color(0, 0, 0, 0.4), true, -1.0, false)   # its shadow on the table
	_lean(self, c, r)
	draw_texture_rect(_tex_bowl, Rect2(c - ts / 2.0, ts), false)
	draw_set_transform_matrix(_lean_xf(c, r) * Transform2D(wheel_rot, c))
	draw_texture_rect(_tex_rotor, Rect2(-ts / 2.0, ts), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The lean (the decisive-throw zoom and sway) as a transform about the wheel's centre.
func _lean_xf(c: Vector2, _r: float) -> Transform2D:
	if zoom == 1.0 and tilt == 0.0 and focus_k == 0.0:
		return Transform2D.IDENTITY
	# Zoom about a focus point (the centre, or towards the ball for a close-up) and keep it at the centre.
	var fp: Vector2 = c.lerp(_ball_lp, clampf(focus_k, 0.0, 1.0)) if _ball_lp != Vector2.ZERO else c
	return Transform2D(tilt, Vector2(zoom, zoom), 0.0, c - (fp * zoom).rotated(tilt))


func _lean(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_set_transform_matrix(_lean_xf(c, r))


## How many real screen pixels one canvas pixel of the wheel covers (the window's stretch times any
## scaling of the play area): the art density is matched to it.
func screen_scale() -> float:
	if not is_inside_tree():
		return 1.0
	var vp := get_viewport()
	return (vp.get_final_transform() * get_global_transform_with_canvas()).get_scale().x


## Re-paint the wheel when anything it shows changes (board, finish, size, crooked pockets).
func _ensure_cache(r: float) -> void:
	var look: Dictionary = P.finish_look(finish)
	# The classic chunky pixel wheel, on every screen: 1 art pixel per canvas pixel, nearest
	# filtering, the numbers as text on top. (force_k > 1, for tools only, paints a finer grid.)
	var k: int = force_k if force_k > 0 else 1
	var baked: bool = k >= 2 and r >= 30.0
	var base := "%s|%s|%s|%s|%d" % [board.def.get("name", ""), str(board.order), str(look), str(weights), int(r)]
	var key := "%s|%d|%s|%s" % [base, k, baked, WheelArt.PLATE_IN]
	if not _painted.has(key) and k > 1:
		# The fine wheel takes a while to paint (no threads on the web): show the classic one now
		# and paint the fine one a few rows a frame, swapping it in when it's done.
		if not _jobs.has(key):
			var job = WheelArt.new()
			job.begin(board, weights, look, r, baked, k)
			_jobs[key] = job
		_pending = key
		key = "%s|1|false|%s" % [base, WheelArt.PLATE_IN]
		k = 1
		baked = false
	if key == _cache_key and _tex_bowl != null:
		return
	_cache_key = key
	if not _painted.has(key):
		if _painted.size() >= 12:
			_painted.clear()
		_painted[key] = WheelArt.paint(board, weights, look, r, baked, k)
	_tex_bowl = _painted[key][0]
	_tex_rotor = _painted[key][1]
	_k = k
	_baked = baked
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if k > 1 else CanvasItem.TEXTURE_FILTER_NEAREST   # fine art: smooth as it turns
	if nums != null:
		nums.queue_redraw()


## Fine wheels being painted, a few rows a frame (key -> WheelArt painter), and the one this view waits for.
static var _jobs := {}
var _pending := ""


## Work on the fine wheel this view is waiting for: about 8 ms a frame, then swap it in.
func _paint_pending() -> void:
	if _pending == "":
		return
	var job = _jobs.get(_pending)
	if job == null:
		_pending = ""
		return
	var t0 := Time.get_ticks_usec()
	var done := false
	while not done and Time.get_ticks_usec() - t0 < 8000:
		done = job.step(6)
	if done:
		if _painted.size() >= 12:
			_painted.clear()
		_painted[_pending] = job.result
		_jobs.erase(_pending)
		_pending = ""
		_cache_key = ""
		queue_redraw()



func _wedge_on(ci: CanvasItem, c: Vector2, r0: float, r1: float, a0: float, a1: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 4
	for s2 in range(steps + 1):
		var a: float = lerp(a0, a1, float(s2) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r1)
	for s2 in range(steps, -1, -1):
		var a: float = lerp(a0, a1, float(s2) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r0)
	ci.draw_colored_polygon(pts, col)


## The wheel's numbers are in the game's own pixel face (Silkscreen, as on the felt), drawn as text
## at the screen's resolution: sharp as the wheel turns, and in keeping with the pixel art.
static func num_font() -> Font:
	if _numfont == null:
		if msdf_nums:
			# The game's pixel face, but as a distance field: sharp, even edges at any size and any
			# angle, drawn at the screen's own resolution (a rotated pixel font goes jagged).
			var f: FontFile = (load(P.FONT_PATH) as FontFile).duplicate()
			f.multichannel_signed_distance_field = true
			f.msdf_pixel_range = 8
			f.msdf_size = 48
			f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			_numfont = f
		else:
			_numfont = P.font()
	return _numfont


## How the numbers are drawn (wheelfx compares them): a distance-field font, and upright text.
static var msdf_nums := true
static var upright_nums := false


## The numbers round the plates, turning with the wheel and reading outwards. Sized to fit the
## narrowest plate: white, with a crisp shadow (no heavy outline).
func _draw_nums() -> void:
	if board == null or _baked:   # baked into the rotor as pixel digits
		return
	var c := (size / 2.0).floor()
	var r: float = floor(min(size.x, size.y) / 2.0) - 2.0
	if r < 20.0:
		return
	var n: int = board.order.size()
	var font: Font = num_font()
	var rm: float = r * (WheelArt.PLATE_IN + 0.855) / 2.0   # the middle of the number plates
	var narrow: float = TAU
	for i in range(n):
		narrow = minf(narrow, _seg(i))
	var arc: float = narrow * rm
	var widest := "88"
	for p in board.order:
		if board.label(p).length() > widest.length():
			widest = board.label(p)
	# As big as the narrowest plate allows: the widest label fits its arc, and the height fits the ring.
	var fs: int = 16
	var band: float = r * (0.855 - WheelArt.PLATE_IN)   # the plates' depth: the numbers' height fits it
	while fs > 4 and (font.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > arc * 0.92 or fs > band * 0.92):
		fs -= 1
	var lean := _lean_xf(c, r)
	for i in range(n):
		var a: float = pocket_angle(i)
		var txt: String = board.label(board.order[i])
		var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at: Vector2 = c + Vector2(cos(a), sin(a)) * rm
		nums.draw_set_transform_matrix(lean * Transform2D(0.0 if upright_nums else a + PI / 2.0, at))
		var o := Vector2(-w / 2.0, font.get_ascent(fs) * 0.5 - 0.5)
		nums.draw_string(font, o + Vector2(0.35, 0.45), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.8))   # a crisp shadow, for contrast
		nums.draw_string(font, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	nums.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The live layer, redrawn every frame on top of the cached wheel: highlights on the pockets,
## the result, the ball and its trail, the throw's flash and the landing rays.
func _draw_fg() -> void:
	if board == null:
		return
	var ci := fg
	var c := (size / 2.0).floor()
	var r: float = floor(min(size.x, size.y) / 2.0) - 2.0
	_lean(ci, c, r)
	var n: int = board.order.size()
	var glow := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 180.0)
	for i in range(n):
		var p: int = board.order[i]
		var seg := _seg(i)
		var a0 := pocket_angle(i) - seg / 2.0
		if p == result or p == result2:
			_wedge_on(ci, c, r * 0.57, r * 0.84, a0, a0 + seg, Color(1, 1, 0.85, 0.35 + 0.15 * glow))
		if p in arc:   # the Carousel's hot arc: a glowing gold band on the plates
			_wedge_on(ci, c, r * 0.80, r * 0.86, a0, a0 + seg, Color(P.K_GOLD, glow))
		elif p in next_arc:
			_wedge_on(ci, c, r * 0.82, r * 0.85, a0, a0 + seg, Color(P.K_GOLD, 0.3))
		if marks.has(p):
			var best: bool = marks[p] >= 2
			_wedge_on(ci, c, r * 0.862, r * (0.895 if best else 0.882), a0 + seg * 0.12, a0 + seg * 0.88, Color("#fff2b0") if best else P.K_GOLD)
		if p in highlight:
			_wedge_on(ci, c, r * 0.57, r * 0.86, a0, a0 + seg, Color(P.K_CYAN, 0.35))
		if _w(p) > 1.0:   # a crooked pocket: a gold band across its wide wedge
			_wedge_on(ci, c, r * 0.57, r * 0.61, a0, a0 + seg, P.K_GOLD)
	if result != -99:
		var font := P.title_font()
		var txt: String = board.label(result)
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
		var box := Rect2((c - Vector2(w / 2.0 + 3, 7)).floor(), Vector2(w + 6, 13))
		ci.draw_rect(box, P.pocket_of(board, result))
		ci.draw_rect(box, P.K_GOLD, false, 1.0)
		ci.draw_string(font, (c + Vector2(-w / 2.0, 4)).floor(), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.K_CREAM)
	_draw_ball_layer(ci, c, r)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The ball and everything moving with it: its trail, the throw's flash round the rim, the
## landing rays, a multi ball's extra balls, a Twin Ball's second ball and its result.
func _draw_ball_layer(ci: CanvasItem, c: Vector2, r: float) -> void:
	var shake_a: float = sin(Time.get_ticks_msec() / 22.0) * 0.012 * wobble
	var bp := (c + Vector2(cos(ball_angle + shake_a), sin(ball_angle + shake_a)) * r * ball_radius_k).floor()
	_ball_lp = c + Vector2(cos(ball_angle), sin(ball_angle)) * r * ball_radius_k
	_draw_trail(ci)
	if flick > 0.0:   # the throw: light running round the rim
		var fa: float = ball_angle + (1.0 - flick) * TAU * 1.2
		for i in range(6):
			var a0: float = fa - i * 0.09
			ci.draw_arc(c, r - 0.5, a0 - 0.09, a0, 3, Color(P.K_GOLD.lightened(0.4), flick * (1.0 - i / 6.0)), 2.0)
	if land > 0.0 and result != -99:   # the landing: rays out of the pocket
		var li: int = board.order.find(result)
		var la: float = pocket_angle(li)
		var lc := c + Vector2(cos(la), sin(la)) * r * 0.66
		for k in range(8):
			var ra: float = TAU * k / 8.0 + (1.0 - land) * 0.6
			ci.draw_line(lc + Vector2(cos(ra), sin(ra)) * 4.0, lc + Vector2(cos(ra), sin(ra)) * (5.0 + 14.0 * (1.0 - land)), Color(P.K_GOLD.lightened(0.3), land), 1.0)
		ci.draw_circle(lc, 6.0 * land, Color(1, 0.95, 0.7, 0.35 * land), true, -1.0, false)
	for l in lit:   # a multi ball's extra balls split off the landing ball and roll into their pockets
		var li2: int = board.order.find(l.pocket)
		if li2 < 0:
			continue
		var la2: float = pocket_angle(li2)
		var a: float = lerp_angle(ball_angle, la2, l.k)
		var lp := (c + Vector2(cos(a), sin(a)) * r * lerpf(ball_radius_k, 0.66, l.k)).floor()
		var seg := _seg(li2)
		_wedge_on(ci, c, r * 0.80, r * 0.86, la2 - seg / 2.0, la2 + seg / 2.0, Color(P.K_CYAN, 0.8 * l.k))
		ci.draw_circle(lp + Vector2(1, 1), 2.5, Color(0, 0, 0, 0.5), true, -1.0, false)
		Art.ball(ci, lp, 2.5, ball_kind if ball_kind in ["twin_balls", "triplets", "scatter"] else "ivory")
	ci.draw_circle(bp + Vector2(1, 1), 3.0, Color(0, 0, 0, 0.5), true, -1.0, false)
	if ball_kind == "ivory" and ball_eng == "":
		ci.draw_circle(bp, 3.0, P.K_CREAM, true, -1.0, false)
		ci.draw_circle(bp - Vector2(1, 1), 1.0, Color.WHITE, true, -1.0, false)
	else:
		Art.ball(ci, bp, 3.0, ball_kind if ball_kind not in ["twin_balls", "triplets", "scatter"] else "ivory", ball_eng, Time.get_ticks_msec() / 1000.0)
	if twin:   # the second ball is gold, so you can tell them apart
		var bp2 := (c + Vector2(cos(ball2_angle), sin(ball2_angle)) * r * ball2_radius_k).floor()
		ci.draw_circle(bp2 + Vector2(1, 1), 3.0, Color(0, 0, 0, 0.5), true, -1.0, false)
		ci.draw_circle(bp2, 3.0, P.K_GOLD, true, -1.0, false)
	if result2 != -99 and result2 != result:
		var font2 := P.title_font()
		var t2: String = board.label(result2)
		var w2 := font2.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
		var box2 := Rect2((c + Vector2(-w2 / 2.0 - 3, 9)).floor(), Vector2(w2 + 6, 13))
		ci.draw_rect(box2, P.pocket_of(board, result2))
		ci.draw_rect(box2, P.K_GOLD.lightened(0.3), false, 1.0)
		ci.draw_string(font2, (c + Vector2(-w2 / 2.0, 20)).floor(), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.K_GOLD)


## The ball's trail while it rolls, in its own colours: gold sparkles, a comet's streak,
## glass glints, a ghost's wisps; Ivory leaves a faint streak.
func _draw_trail(ci: CanvasItem) -> void:
	if trail.size() < 2:
		return
	var col := Color(1, 1, 1, 0.35)
	match ball_kind:
		"gold", "avalanche":
			col = Color(P.K_GOLD, 0.7)
		"comet":
			col = Color("#7fb8ff", 0.8)
		"glass", "prism":
			col = Color(0.75, 0.9, 1.0, 0.7)
		"ghost":
			col = Color(0.8, 0.85, 1.0, 0.45)
		"firework", "bomb":
			col = Color("#ff6b3d", 0.75)
		"rubber", "bouncing":
			col = Color("#ff8a3d", 0.6)
	if spot > 0.0:   # the spotlight moment: a long, hot trail that glows
		for i in range(1, trail.size()):
			var sk: float = 1.0 - float(i) / trail.size()
			ci.draw_circle(trail[i], 4.0 * sk + 1.0, Color(1.0, 0.8, 0.35, 0.35 * sk * spot), true, -1.0, false)
			ci.draw_circle(trail[i], 2.0 * sk + 0.5, Color(1.0, 0.95, 0.75, 0.8 * sk * spot), true, -1.0, false)
	var custom: String = str(P.trail.get("col", "")) if ball_kind == "ivory" else ""   # a Pawn Shop trail
	if custom != "":
		col = Color(custom, 0.8) if custom != "rainbow" else col
	var el: String = Art.ELEMENT.get(ball_eng, "")
	if el != "":   # an enchanted ball streaks in its element's colour, shedding sparks of it
		col = Color(Art.ELEMENT_COL[el], 0.85)
		for i in range(2, trail.size(), 2):
			var kk: float = 1.0 - float(i) / trail.size()
			var jit := Vector2(sin(i * 7.3 + Time.get_ticks_msec() * 0.02), cos(i * 5.1 + Time.get_ticks_msec() * 0.017)) * 2.5
			ci.draw_rect(Rect2((trail[i] + jit).round(), Vector2(1, 1)), Color(Art.ELEMENT_COL[el].lightened(0.4), kk))
	if custom != "" and P.trail.get("sparkle", false):   # a sparkling Pawn Shop trail sheds glints
		var sc: Color = Color(custom) if custom != "rainbow" else Color.WHITE
		for i in range(2, trail.size(), 2):
			var kk: float = 1.0 - float(i) / trail.size()
			var jit := Vector2(sin(i * 7.3 + Time.get_ticks_msec() * 0.02), cos(i * 5.1 + Time.get_ticks_msec() * 0.017)) * 2.5
			ci.draw_rect(Rect2((trail[i] + jit).round(), Vector2(1, 1)), Color(sc.lightened(0.45), kk))
	for i in range(1, trail.size()):
		var k: float = 1.0 - float(i) / trail.size()
		var tp: Vector2 = trail[i]
		if custom == "rainbow":
			col = Color.from_hsv(fmod(i * 0.11 + Time.get_ticks_msec() / 900.0, 1.0), 0.7, 1.0, 0.8)
		if ball_kind in ["gold", "glass", "prism", "firework", "avalanche"] and i % 2 == 0:
			ci.draw_rect(Rect2(tp.round() + Vector2(randi() % 3 - 1, randi() % 3 - 1), Vector2(1, 1)), Color(col, col.a * k))
		else:
			ci.draw_circle(tp, 2.2 * k + 0.5, Color(col, col.a * k * 0.7), true, -1.0, false)


## Pocket numbers. They ride with their pocket but stay upright: rotating 1px pixel-font strokes
## with nearest sampling garbles them, so upright text is the only way they stay crisp.
## Only drawn when the wheel is big enough for each number to fit inside its pocket.
