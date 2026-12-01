extends Control
## The landscape loading card (assets/splash_wide.png, for laptops and phones held sideways):
## the room after dark, ROULETTER in neon on the left, a big pixel roulette wheel on the right
## with the ball settling, and the felt running along the bottom. Drawn at 640x360; make_splash
## scales it up 3x.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Ambience := preload("res://scenes/ui/ambience.gd")

const ORDER := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1,
	20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const REDS := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]

var amb = Ambience.new(11, 26, 0.05, 0.9)


func _num_col(n: int) -> Color:
	return P.GREEN if n == 0 else (P.RED if n in REDS else Color("#1a1a22"))


func _draw() -> void:
	var W := size.x
	var H := size.y
	for i in range(12):
		var col := Color("#0b0e18").lerp(Color("#1a0a10"), i / 11.0)
		draw_rect(Rect2(0, floor(H * i / 12.0), W, ceil(H / 12.0) + 1), col)
	amb.draw_back(self, size, 1.0)
	amb.draw_front(self, size, 1.0)
	_felt(Rect2(0, 286, W, H - 286))
	_wheel(Vector2(472, 168), 118.0)
	# The title side.
	var tx := 190.0   # everything that matters sits inside a 16:10 crop (x 32..608): laptops crop the sides
	Art.neon(self, Vector2(tx, 120), "ROULETTER", 32, P.GOLD)
	Art.text(self, P.font(), Vector2(tx, 160), "THE GILDED ACE  -  1974", 8, P.CREAM, true)
	draw_rect(Rect2(tx - 80, 170, 160, 1), Color(P.GOLD, 0.4))
	Art.text(self, P.font(), Vector2(tx, 188), "A ROULETTE ROGUELIKE", 8, P.DIM.lightened(0.15), true)
	# A short stack of chips by the title, like a bet waiting on the rail.
	for i in range(4):
		Art.chip(self, Vector2(tx - 30 + i * 20, 226 - (i % 2) * 3), 8.0, [P.RED, P.GOLD, Color("#2b59c3"), P.CREAM][i])
	# Vignette top and bottom.
	for i in range(6):
		var va := 0.2 - i * 0.03
		draw_rect(Rect2(0, 0, W, (6 - i) * 6.0), Color(0, 0, 0, va))
		draw_rect(Rect2(0, H - (6 - i) * 6.0, W, (6 - i) * 6.0), Color(0, 0, 0, va))


## The felt along the bottom: a wooden rail, then the number grid running off the right edge.
func _felt(r: Rect2) -> void:
	draw_rect(Rect2(r.position.x, r.position.y - 6, r.size.x, 6), P.WOOD_DARK)
	draw_rect(Rect2(r.position.x, r.position.y - 6, r.size.x, 2), P.WOOD)
	draw_rect(r, P.FELT)
	for y in range(int(r.position.y), int(r.end.y), 2):   # the weave
		draw_rect(Rect2(r.position.x, y, r.size.x, 1), Color(P.FELT_DARK, 0.35))
	var cw := 26.0
	var ch := 20.0
	var top := r.position.y + 8.0
	var x0 := 68.0
	# The zero, then twelve columns of three.
	draw_rect(Rect2(x0 - cw, top, cw, ch * 3), P.GREEN)
	draw_rect(Rect2(x0 - cw, top, cw, ch * 3), P.LINE, false, 1.0)
	Art.text(self, P.font(), Vector2(x0 - cw / 2.0, top + ch * 1.5 + 3), "0", 8, P.CREAM, true)
	for c in range(12):
		for row in range(3):
			var n := c * 3 + (3 - row)
			var cell := Rect2(x0 + c * cw, top + row * ch, cw, ch)
			draw_rect(cell, P.LINE, false, 1.0)
			var dot := cell.get_center() + Vector2(0, -1)
			draw_circle(dot, 7.0, _num_col(n), true, -1.0, false)
			Art.text(self, P.font(), dot + Vector2(0, 3), str(n), 8, P.CREAM, true)
	# A few bets down.
	Art.chip(self, Vector2(x0 + 4 * cw, top + ch), 7.0, P.GOLD)
	Art.chip(self, Vector2(x0 + 7.5 * cw, top + 1.5 * ch), 7.0, P.RED)
	Art.chip(self, Vector2(x0 + 10 * cw, top + 2 * ch), 7.0, Color("#2b59c3"))


## A roulette wheel seen from above: the wooden bowl, the ball track, the pockets in wheel
## order, the cone and the gold turret, with the ball in a pocket.
func _wheel(c: Vector2, R: float) -> void:
	draw_circle(c + Vector2(0, 6), R + 8.0, Color(0, 0, 0, 0.45), true, -1.0, false)   # shadow
	draw_circle(c, R + 6.0, P.WOOD_DARK, true, -1.0, false)
	draw_circle(c, R + 2.0, P.WOOD, true, -1.0, false)
	draw_arc(c, R + 6.0, 0.0, TAU, 96, P.GOLD.darkened(0.35), 1.0)
	draw_circle(c, R - 4.0, Color("#2a1810"), true, -1.0, false)   # the ball track
	draw_arc(c, R - 4.0, 0.0, TAU, 96, Color(P.GOLD, 0.5), 1.0)
	var outer := R - 16.0
	var inner := R - 44.0
	var rot := -0.35
	var n := ORDER.size()
	for i in range(n):
		var a0: float = rot + TAU * i / n
		var a1: float = rot + TAU * (i + 1) / n
		var pts := PackedVector2Array()
		for k in range(4):
			var a: float = lerpf(a0, a1, k / 3.0)
			pts.append(c + Vector2(cos(a), sin(a)) * outer)
		for k in range(3, -1, -1):
			var a: float = lerpf(a0, a1, k / 3.0)
			pts.append(c + Vector2(cos(a), sin(a)) * inner)
		draw_colored_polygon(pts, _num_col(ORDER[i]))
		draw_line(c + Vector2(cos(a0), sin(a0)) * inner, c + Vector2(cos(a0), sin(a0)) * outer, P.GOLD.darkened(0.3), 1.0)
		# The number, upright along its pocket.
		var am: float = (a0 + a1) / 2.0
		var at: Vector2 = c + Vector2(cos(am), sin(am)) * (outer - 8.0)
		draw_set_transform(at, am + PI / 2.0, Vector2.ONE)
		var s := str(ORDER[i])
		var w: float = P.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(P.font(), Vector2(-w / 2.0, 3), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P.CREAM)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(c, outer, 0.0, TAU, 96, P.GOLD.darkened(0.2), 1.0)
	draw_arc(c, inner, 0.0, TAU, 96, P.GOLD.darkened(0.2), 1.0)
	# The cone: wood with gold spokes, and the turret.
	draw_circle(c, inner - 1.0, P.WOOD, true, -1.0, false)
	draw_circle(c, inner - 10.0, P.WOOD.lightened(0.08), true, -1.0, false)
	for k in range(4):
		var a: float = rot + k * PI / 2.0 + 0.2
		draw_line(c + Vector2(cos(a), sin(a)) * 8.0, c + Vector2(cos(a), sin(a)) * (inner - 6.0), P.GOLD.darkened(0.15), 3.0)
		draw_circle(c + Vector2(cos(a), sin(a)) * (inner - 6.0), 3.0, P.GOLD, true, -1.0, false)
	draw_circle(c, 10.0, P.GOLD.darkened(0.25), true, -1.0, false)
	draw_circle(c, 6.0, P.GOLD, true, -1.0, false)
	draw_circle(c + Vector2(-2, -2), 2.0, P.CREAM, true, -1.0, false)
	# Diamonds on the track, and the ball settled in 17's pocket with a short trail.
	for k in range(8):
		var a: float = k * TAU / 8.0 + 0.2
		var dc: Vector2 = c + Vector2(cos(a), sin(a)) * (R - 10.0)
		draw_colored_polygon(PackedVector2Array([dc + Vector2(0, -3), dc + Vector2(2, 0), dc + Vector2(0, 3), dc + Vector2(-2, 0)]), P.GOLD.darkened(0.1))
	var bi: int = ORDER.find(17)
	var ba: float = rot + TAU * (bi + 0.5) / n
	var bp: Vector2 = c + Vector2(cos(ba), sin(ba)) * (outer - 20.0)
	for k in range(6):
		var ta: float = ba - 0.06 * (k + 1)
		draw_circle(c + Vector2(cos(ta), sin(ta)) * (outer - 20.0 + k * 2.5), 3.5 - k * 0.5, Color(P.CREAM, 0.25 - k * 0.04), true, -1.0, false)
	draw_circle(bp + Vector2(1, 1), 4.0, Color(0, 0, 0, 0.5), true, -1.0, false)
	draw_circle(bp, 4.0, P.CREAM, true, -1.0, false)
	draw_circle(bp + Vector2(-1, -1), 1.5, Color.WHITE, true, -1.0, false)
