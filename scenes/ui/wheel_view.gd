extends Control
## Pixel wheel for any board: pockets in wheel order, a counter-rotating ball that skids and
## drops into its pocket. `spin_to(pocket)` animates and emits `spin_done`.

signal spin_done
signal fret(speed: float)          ## the ball clicked over a fret (speed 0..1, for the tick's pitch)
signal bounce(n: int)               ## the ball bounced as it dropped into the pockets

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")

var board = null
var result: int = -99
var idle_spin := false
var animating := false
var wheel_rot: float = 0.0
var ball_angle: float = -PI / 2.0
var ball_radius_k: float = 0.95   ## ball radius as a fraction of the outer rim
var weights: Dictionary = {}      ## Crooked Wheel: pocket -> width (wider wedges)
var arc: Array = []               ## Carousel: pockets in the hot arc (gold rim)...
var next_arc: Array = []          ## ...and where it goes after this spin (faint)
var highlight: Array = []         ## pockets lit in cyan (a hovered call bet's slice of the wheel)
var twin := false                 ## Twin Ball: a second ball
var result2: int = -99
var ball2_angle: float = PI / 2.0
var ball2_radius_k: float = 0.95
var ball_kind := "ivory"          ## the Ball Bag: the thrown ball's look (core/balls.gd)
var ball_eng := ""
var lit: Array = []               ## a multi ball's extra pockets: {pocket, k (0..1 split-off)}
var zoom := 1.0                   ## the decisive-throw lean: the wheel grows towards you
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


func _process(delta: float) -> void:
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


## Where `pocket` sits on screen (global coordinates), for effects that start at the wheel.
func pocket_global(pocket: int) -> Vector2:
	var c := (size / 2.0).floor()
	var r: float = floor(min(size.x, size.y) / 2.0) - 2.0
	var i: int = board.order.find(pocket) if board != null else -1
	if i < 0:
		return get_global_transform() * c
	var a := pocket_angle(i)
	return get_global_transform() * (c + Vector2(cos(a), sin(a)) * r * 0.75)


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
## `finish` stages the last moment:
##   "teeter"    stops on the fret just short of its pocket, trembles a beat, then tips in
##   "rattle"    hops between the neighbouring pockets two or three times before it settles
##   "overshoot" rides one pocket past, hangs, and rolls back in
func spin_to(pocket: int, duration: float = 1.9, pocket2: int = -99, finish: String = "") -> void:
	var teeter: bool = finish == "teeter"
	result = -99
	result2 = -99
	lit = []
	trail = []
	flick = 1.0
	_bounces = 0
	_last_rk = 0.95
	_rk_falling = false
	var end_rot := wheel_rot + TAU * 1.5 + randf() * TAU
	var exact := _ball_end(pocket, end_rot, ball_angle, 5.0)
	var half: float = _seg(board.order.find(pocket)) * 0.5
	var end_ball: float = exact + (half if teeter else 0.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "wheel_rot", end_rot, duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "ball_angle", end_ball, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ball_radius_k = 0.95
	var drop := create_tween()
	drop.tween_interval(duration * 0.6)
	drop.tween_property(self, "ball_radius_k", 0.6,duration * 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if pocket2 != -99:
		twin = true
		ball2_angle = ball_angle + PI
		var end2 := _ball_end(pocket2, end_rot, ball2_angle, 4.0)
		tw.tween_property(self, "ball2_angle", end2, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ball2_radius_k = 0.95
		var drop2 := create_tween()
		drop2.tween_interval(duration * 0.7)
		drop2.tween_property(self, "ball2_radius_k", 0.6, duration * 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	animating = true
	if teeter:
		# On the fret: a tremble, a breath, then over it goes.
		tw.chain().tween_method(func(v: float):
			wobble = v
			queue_redraw(), 1.0, 0.0, 0.55)
		tw.chain().tween_property(self, "ball_angle", exact, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	elif finish == "rattle":
		# Hops: next door, back past, next door again, then home. Each lands with a clack.
		var seg: float = _seg(board.order.find(pocket))
		var hops: Array = [seg, -seg, seg * 0.6, 0.0] if randf() < 0.5 else [-seg, seg, 0.0]
		for h in hops:
			tw.chain().tween_property(self, "ball_angle", exact + h, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.chain().tween_callback(func():
				_bounces += 1
				bounce.emit(_bounces))
	elif finish == "overshoot":
		# Rides one pocket past, hangs on the far fret, and rolls back in.
		var seg2: float = _seg(board.order.find(pocket))
		tw.chain().tween_property(self, "ball_angle", exact - seg2 * 1.1, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.chain().tween_method(func(v: float):
			wobble = v
			queue_redraw(), 0.8, 0.0, 0.3)
		tw.chain().tween_property(self, "ball_angle", exact, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func():
		animating = false
		wobble = 0.0
		result = pocket
		result2 = pocket2
		land = 1.0
		queue_redraw()
		spin_done.emit())


func _draw() -> void:
	if board == null:
		return
	var c := (size / 2.0).floor()
	var r: float = floor(min(size.x, size.y) / 2.0) - 2.0
	if zoom != 1.0 or tilt != 0.0:   # the lean: the wheel grows towards you, about its centre (and sways)
		draw_set_transform(c - (c * zoom).rotated(tilt), tilt, Vector2(zoom, zoom))
		draw_circle(c, r + 6.0, Color(P.GOLD, 0.18 * maxf(0.0, zoom - 1.0) / 0.15), true, -1.0, false)
	var n: int = board.order.size()
	var wood: Color = Color(P.finish.get("wood", P.WOOD.to_html()))   # an equipped finish re-woods the wheel
	var dark: Color = Color(P.finish.get("dark", P.WOOD_DARK.to_html()))
	var turret: Color = Color(P.finish.get("turret", P.GOLD.to_html()))
	draw_circle(c, r + 2.0, dark, true, -1.0, false)
	draw_circle(c, r, wood, true, -1.0, false)
	var glow := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 180.0)
	for i in range(n):
		var p: int = board.order[i]
		var seg := _seg(i)
		var a0 := pocket_angle(i) - seg / 2.0
		var col: Color = P.pocket_of(board, p)
		if p == result or p == result2:
			col = col.lightened(0.5)
		_wedge(c, r * 0.56, r * 0.93, a0, a0 + seg, col)
		if p in arc:   # the Carousel's hot arc: a glowing gold rim
			_wedge(c, r * 0.93, r * 1.0, a0, a0 + seg, Color(P.GOLD, glow))
		elif p in next_arc:
			_wedge(c, r * 0.95, r * 0.99, a0, a0 + seg, Color(P.GOLD, 0.3))
		if p in highlight:
			_wedge(c, r * 0.56, r * 1.0, a0, a0 + seg, Color(P.CYAN, 0.35))
		if _w(p) > 1.0:   # a crooked pocket: a gold band across its wide wedge
			_wedge(c, r * 0.56, r * 0.61, a0, a0 + seg, P.GOLD)
	# Frets between pockets.
	for i in range(n):
		var a := pocket_angle(i) - _seg(i) / 2.0
		draw_line((c + Vector2(cos(a), sin(a)) * r * 0.56).floor(), (c + Vector2(cos(a), sin(a)) * r * 0.93).floor(), P.LINE.darkened(0.3), 1.0, false)
	if r >= 70.0:
		_draw_numbers(c, r)
	draw_circle(c, r * 0.54, dark, true, -1.0, false)
	draw_circle(c, r * 0.42, wood, true, -1.0, false)
	# Turret: spokes that turn with the wheel.
	for k in range(4):
		var a := wheel_rot + k * PI / 2.0
		draw_line(c, (c + Vector2(cos(a), sin(a)) * r * 0.4).floor(), turret.darkened(0.2), 2.0, false)
	draw_circle(c, 4.0, turret, true, -1.0, false)
	if result != -99:
		var font := P.title_font()
		var txt: String = board.label(result)
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var box := Rect2((c - Vector2(w / 2.0 + 3, 7)).floor(), Vector2(w + 6, 13))
		draw_rect(box, P.pocket_of(board, result))
		draw_rect(box, P.GOLD, false, 1.0)
		draw_string(font, (c + Vector2(-w / 2.0, 4)).floor(), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.CREAM)
	var shake_a: float = sin(Time.get_ticks_msec() / 22.0) * 0.012 * wobble
	var bp := (c + Vector2(cos(ball_angle + shake_a), sin(ball_angle + shake_a)) * r * ball_radius_k).floor()
	_draw_trail()
	if flick > 0.0:   # the throw: light running round the rim
		var fa: float = ball_angle + (1.0 - flick) * TAU * 1.2
		for i in range(6):
			var a0: float = fa - i * 0.09
			draw_arc(c, r - 0.5, a0 - 0.09, a0, 3, Color(P.GOLD.lightened(0.4), flick * (1.0 - i / 6.0)), 2.0)
	if land > 0.0 and result != -99:   # the landing: rays out of the pocket
		var li: int = board.order.find(result)
		var la: float = pocket_angle(li)
		var lc := c + Vector2(cos(la), sin(la)) * r * 0.75
		for k in range(8):
			var ra: float = TAU * k / 8.0 + (1.0 - land) * 0.6
			draw_line(lc + Vector2(cos(ra), sin(ra)) * 4.0, lc + Vector2(cos(ra), sin(ra)) * (5.0 + 14.0 * (1.0 - land)), Color(P.GOLD.lightened(0.3), land), 1.0)
		draw_circle(lc, 6.0 * land, Color(1, 0.95, 0.7, 0.35 * land), true, -1.0, false)
	# A multi ball's extra balls: they split off the landing ball and roll into their pockets.
	for l in lit:
		var li: int = board.order.find(l.pocket)
		if li < 0:
			continue
		var la: float = pocket_angle(li)
		var a: float = lerp_angle(ball_angle, la, l.k)
		var lp := (c + Vector2(cos(a), sin(a)) * r * lerpf(ball_radius_k, 0.75, l.k)).floor()
		var seg := _seg(li)
		_wedge(c, r * 0.93, r * 1.0, la - seg / 2.0, la + seg / 2.0, Color(P.CYAN, 0.8 * l.k))
		draw_circle(lp + Vector2(1, 1), 2.5, Color(0, 0, 0, 0.5), true, -1.0, false)
		Art.ball(self, lp, 2.5, ball_kind if ball_kind in ["twin_balls", "triplets", "scatter"] else "ivory")
	draw_circle(bp + Vector2(1, 1), 3.0, Color(0, 0, 0, 0.5), true, -1.0, false)
	if ball_kind == "ivory" and ball_eng == "":
		draw_circle(bp, 3.0, P.CREAM, true, -1.0, false)
	else:
		Art.ball(self, bp, 3.0, ball_kind if ball_kind not in ["twin_balls", "triplets", "scatter"] else "ivory", ball_eng, Time.get_ticks_msec() / 1000.0)
	if twin:   # the second ball is gold, so you can tell them apart
		var bp2 := (c + Vector2(cos(ball2_angle), sin(ball2_angle)) * r * ball2_radius_k).floor()
		draw_circle(bp2 + Vector2(1, 1), 3.0, Color(0, 0, 0, 0.5), true, -1.0, false)
		draw_circle(bp2, 3.0, P.GOLD, true, -1.0, false)
	if result2 != -99 and result2 != result:
		var font2 := P.title_font()
		var t2: String = board.label(result2)
		var w2 := font2.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var box2 := Rect2((c + Vector2(-w2 / 2.0 - 3, 9)).floor(), Vector2(w2 + 6, 13))
		draw_rect(box2, P.pocket_of(board, result2))
		draw_rect(box2, P.GOLD.lightened(0.3), false, 1.0)
		draw_string(font2, (c + Vector2(-w2 / 2.0, 20)).floor(), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.GOLD)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The ball's trail while it rolls, in its own colours: gold sparkles, a comet's streak,
## glass glints, a ghost's wisps; Ivory leaves a faint streak.
func _draw_trail() -> void:
	if trail.size() < 2:
		return
	var col := Color(1, 1, 1, 0.35)
	match ball_kind:
		"gold", "avalanche":
			col = Color(P.GOLD, 0.7)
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
			draw_circle(trail[i], 4.0 * sk + 1.0, Color(1.0, 0.8, 0.35, 0.35 * sk * spot), true, -1.0, false)
			draw_circle(trail[i], 2.0 * sk + 0.5, Color(1.0, 0.95, 0.75, 0.8 * sk * spot), true, -1.0, false)
	var custom: String = str(P.trail.get("col", "")) if ball_kind == "ivory" else ""   # a Pawn Shop trail
	if custom != "":
		col = Color(custom, 0.8) if custom != "rainbow" else col
	var el: String = Art.ELEMENT.get(ball_eng, "")
	if el != "":   # an enchanted ball streaks in its element's colour, shedding sparks of it
		col = Color(Art.ELEMENT_COL[el], 0.85)
		for i in range(2, trail.size(), 2):
			var kk: float = 1.0 - float(i) / trail.size()
			var jit := Vector2(sin(i * 7.3 + Time.get_ticks_msec() * 0.02), cos(i * 5.1 + Time.get_ticks_msec() * 0.017)) * 2.5
			draw_rect(Rect2((trail[i] + jit).round(), Vector2(1, 1)), Color(Art.ELEMENT_COL[el].lightened(0.4), kk))
	for i in range(1, trail.size()):
		var k: float = 1.0 - float(i) / trail.size()
		var tp: Vector2 = trail[i]
		if custom == "rainbow":
			col = Color.from_hsv(fmod(i * 0.11 + Time.get_ticks_msec() / 900.0, 1.0), 0.7, 1.0, 0.8)
		if ball_kind in ["gold", "glass", "prism", "firework", "avalanche"] and i % 2 == 0:
			draw_rect(Rect2(tp.round() + Vector2(randi() % 3 - 1, randi() % 3 - 1), Vector2(1, 1)), Color(col, col.a * k))
		else:
			draw_circle(tp, 2.2 * k + 0.5, Color(col, col.a * k * 0.7), true, -1.0, false)


## Pocket numbers. They ride with their pocket but stay upright: rotating 1px pixel-font strokes
## with nearest sampling garbles them, so upright text is the only way they stay crisp.
## Only drawn when the wheel is big enough for each number to fit inside its pocket.
func _draw_numbers(c: Vector2, r: float) -> void:
	var font := P.font()
	var fs := P.FONT_SMALL
	for i in range(board.order.size()):
		var p: int = board.order[i]
		var a := pocket_angle(i)
		var txt: String = board.label(p)
		var mid := c + Vector2(cos(a), sin(a)) * r * 0.82
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := (mid + Vector2(-w / 2.0, 3.0)).round()
		draw_string(font, pos + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6))
		draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, P.CREAM)


func _wedge(c: Vector2, r0: float, r1: float, a0: float, a1: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 3
	for s in range(steps + 1):
		var a: float = lerp(a0, a1, float(s) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r1)
	for s in range(steps, -1, -1):
		var a: float = lerp(a0, a1, float(s) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r0)
	draw_colored_polygon(pts, col)
