extends RefCounted
## The wheel as pixel art: the bowl (which stays still) and the rotor (which turns), each painted
## pixel by pixel into a small image at 1x and drawn with nearest filtering, so every pixel is
## crisp. Hand-picked tone ramps light everything from the top left; highlights are dithered,
## not blended; the numbers are a 3x5 pixel font mapped round the plates; each finish (Content.
## FINISHES, via P.finish_look) has its own decoration stamped on top. Painted once per wheel,
## finish and size; WheelView caches the textures and turns the rotor.

const P := preload("res://scenes/ui/palette.gd")

## A 3x5 pixel digit font: each digit is five rows of three bits.
const DIGITS := {
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [7, 1, 7, 4, 7], "3": [7, 1, 3, 1, 7], "4": [5, 5, 7, 1, 1],
	"5": [7, 4, 7, 1, 7], "6": [7, 4, 7, 5, 7], "7": [7, 1, 1, 2, 2], "8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 7],
}

## A bigger 4x6 pixel digit font: six rows of four bits. The wheel uses it wherever every pocket
## has the room (most wheels at table size), so the numbers read on a phone.
const DIGITS_BIG := {
	"0": [6, 9, 9, 9, 9, 6], "1": [2, 6, 2, 2, 2, 7], "2": [6, 9, 1, 2, 4, 15], "3": [14, 1, 6, 1, 1, 14], "4": [2, 6, 10, 15, 2, 2],
	"5": [15, 8, 14, 1, 1, 14], "6": [6, 8, 14, 9, 9, 6], "7": [15, 1, 2, 2, 4, 4], "8": [6, 9, 6, 9, 9, 6], "9": [6, 9, 9, 7, 1, 6],
}

## Where the number plates start (as a fraction of the radius): the plates run from here out to the
## rotor's band, the pocket's back and floor below. A lower value means bigger plates and numbers.
static var PLATE_IN := 0.68

var img: Image
var D := 0
var C := 0.0


## Paint both layers: returns [bowl texture, rotor texture]. `r` is the wheel's outer radius in
## pixels; both images are square (D x D) with the wheel's centre in the middle.
## `digits`: bake the pocket numbers into the rotor in pixels. WheelView draws them as
## high-definition text on top instead (sharp at the screen's own resolution, so they read on a
## phone), so it paints the plates bare.
var digits := true
## The art's density: K art pixels per screen-canvas pixel. 1 is the classic chunky wheel; 2 or 3
## paint the same wheel on a finer pixel grid (still hard-edged, ramped and dithered), so on a
## phone the frets, the numbers and the shine stay legible. Draw the textures at 1/K size.
var K := 1


static func paint(board, weights: Dictionary, look: Dictionary, r: float, with_digits: bool = true, k: int = 1) -> Array:
	var w = load("res://scenes/ui/wheel_art.gd").new()
	w.begin(board, weights, look, r, with_digits, k)
	while not w.step(1 << 20):
		pass
	return w.result


## A painter that works a few rows at a time (`step`), so a big, fine wheel can be painted over
## several frames without a hitch (the web build has no threads). begin(), then step() each
## frame until it returns true; `result` is then [bowl texture, rotor texture].
var result: Array = []
var _phase := 0      ## 0 the bowl's rows, 1 the rotor's rows, 2 done
var _row := 0
var _board
var _weights: Dictionary
var _look: Dictionary
var _r := 0.0
var _bowl_img: Image


func begin(board, weights: Dictionary, look: Dictionary, r: float, with_digits: bool = true, k: int = 1) -> void:
	K = maxi(1, k)
	_r = r * K
	D = int(ceil(_r)) * 2 + 8 * K
	C = D / 2.0
	digits = with_digits
	_board = board
	_weights = weights
	_look = look
	_phase = 0
	_row = 0
	_bowl_setup(look, _r)


## Paint up to `rows` more rows. True once both layers are done (and `result` is set).
func step(rows: int) -> bool:
	while rows > 0 and _phase < 2:
		var y1: int = mini(D, _row + rows)
		if _phase == 0:
			_bowl_rows(_row, y1)
		else:
			_rotor_rows(_row, y1)
		rows -= y1 - _row
		_row = y1
		if _row >= D:
			if _phase == 0:
				_bowl_img = _bowl_finish()
				_rotor_setup(_board, _weights, _look, _r)
			else:
				result = [ImageTexture.create_from_image(_bowl_img), ImageTexture.create_from_image(_rotor_finish())]
			_phase += 1
			_row = 0
	return _phase >= 2


## A decoration pixel: a K x K block at art offset (ox, oy) from (bx, by), so the small stamped
## details (gems, knobs, studs) keep their size and chunky shape at any density.
func _blk(bx: int, by: int, ox: int, oy: int, col: Color) -> void:
	for yy in range(K):
		for xx in range(K):
			_put(bx + ox * K + xx, by + oy * K + yy, col)


# --- Helpers ---------------------------------------------------------------------------------

func _new() -> Image:
	var im := Image.create(D, D, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	return im


func _put(x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < D and y < D:
		img.set_pixel(x, y, col)


## Light from the top left: +1 facing it, -1 facing away.
static func _light(dx: float, dy: float, d: float) -> float:
	return -(dx + dy) / (maxf(0.001, d) * 1.4142)


## A tone ramp [deep shade, shade, base, light, highlight] for a colour.
static func _ramp(c: Color) -> Array:
	return [c.darkened(0.55), c.darkened(0.28), c, c.lightened(0.22), c.lightened(0.45)]


static func _pick(ramp: Array, light: float, x: int, y: int) -> Color:
	# Banded light with a checker dither between bands: pixel-art shading, no blending.
	var t: float = clampf((light + 1.0) * 2.0, 0.0, 3.999)
	var i := int(t)
	var f: float = t - i
	if f > 0.8 and (x + y) % 2 == 0:
		i = mini(i + 1, 4)
	return ramp[i]


static func _hash(a: int, b: int) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


# --- The bowl --------------------------------------------------------------------------------

var _bw: Array
var _bdark: Color
var _bmetal: Array
var _bstyle := ""
var _bL: Dictionary


func _bowl_setup(L: Dictionary, r: float) -> void:
	img = _new()
	_bL = L
	_bw = _ramp(Color(L.wood))
	_bdark = Color(L.dark)
	_bmetal = _ramp(Color(L.metal))
	_bstyle = L.style


func _bowl_rows(y0: int, y1: int) -> void:
	var L: Dictionary = _bL
	var r: float = _r
	var wood: Array = _bw
	var dark: Color = _bdark
	var metal: Array = _bmetal
	var style: String = _bstyle
	for y in range(y0, y1):
		for x in range(D):
			var dx: float = x + 0.5 - C
			var dy: float = y + 0.5 - C
			var d: float = sqrt(dx * dx + dy * dy)
			var q: float = d / r
			if d > r + 2.0:
				continue
			var lt: float = _light(dx, dy, d)
			var col: Color
			if d > r:
				col = dark.darkened(0.55)                                    # the outline
			elif q > 0.965:                                                   # the rim
				col = _pick(wood, lt * 1.2, x, y)
				if style == "gilded" and _scroll(atan2(dy, dx), (q - 0.965) / 0.035, 30):
					col = Color(L.dark).lightened(0.1)
			elif q > 0.955:
				col = _pick(metal, lt, x, y) if style != "chrome" else dark   # a brass inlay line
			elif q > 0.865:                                                   # the ball track
				col = _pick(wood, lt * 0.55 - 0.15, x, y)
				if q > 0.9 and q < 0.925 and lt > 0.6 and (x + y) % 2 == 0:
					col = wood[3]                                             # its polished shine, dithered
				if style == "gilded" and _scroll(atan2(dy, dx), (q - 0.875) / 0.08, 36):
					col = Color(L.dark).lightened(0.15)
			else:
				col = dark.darkened(0.35)                                    # under the rotor
			_put(x, y, col)


func _bowl_finish() -> Image:
	var L: Dictionary = _bL
	var r: float = _r
	var style: String = _bstyle
	# The eight diamond deflectors: little cut gems on the track.
	for k in range(8):
		var a: float = TAU * k / 8.0 + PI / 8.0
		var px := int(round(C + cos(a) * r * 0.91))
		var py := int(round(C + sin(a) * r * 0.91))
		var gem := _ramp(Color(L.metal))
		if style == "gilded":
			gem = _ramp(Color("#d0284a") if k % 2 == 0 else Color("#2a5ad8"))
		for p in [[0, -2, 3], [-1, -1, 3], [0, -1, 4], [1, -1, 2], [-1, 0, 3], [0, 0, 2], [1, 0, 1], [-1, 1, 2], [0, 1, 1], [1, 1, 1], [0, 2, 0]]:
			_blk(px, py, p[0], p[1], gem[p[2]])
	return img


## Is (angle a, 0..1 across a band) on an engraved scroll? A running S-curve with curls.
static func _scroll(a: float, v: float, count: int) -> bool:
	var u: float = fposmod(a / TAU * count, 1.0)
	var curve: float = 0.5 + 0.32 * sin(u * TAU)
	return absf(v - curve) < 0.13 or (absf(u - 0.25) < 0.06 and v < 0.25) or (absf(u - 0.75) < 0.06 and v > 0.75)


# --- The rotor -------------------------------------------------------------------------------

var _ro: Dictionary = {}


func _rotor_setup(board, weights: Dictionary, L: Dictionary, r: float) -> void:
	img = _new()
	var order: Array = board.order
	var n: int = order.size()
	var total := 0.0
	for p in order:
		total += float(weights.get(p, 1))
	var starts := []   # each pocket's start angle (measured from straight up, clockwise)
	var acc := 0.0
	for p in order:
		starts.append(acc / total * TAU)
		acc += float(weights.get(p, 1))
	starts.append(TAU)
	var labels := []
	for p in order:
		labels.append(board.label(p))
	var wood := _ramp(Color(L.wood))
	var metal := _ramp(Color(L.metal))
	var style: String = L.style
	var text_col := Color("#fbf3e2")
	var t_mid: float = r * (PLATE_IN + 0.855) / 2.0   # the numbers' centre line (the middle of the plates)
	var widest := 1
	for s in labels:
		widest = maxi(widest, s.length())
	var narrowest: float = TAU
	for i in range(n):
		narrowest = minf(narrowest, starts[i + 1] - starts[i])
	# The big 4x6 digits wherever every plate has the room, else the small 3x5 ones; either at 2x
	# where the plates are wide (the Mini wheel).
	var big: bool = narrowest * t_mid >= widest * 5.0 - 1.0 and r * 0.175 >= 8.0
	var cw: float = 5.0 if big else 4.0   # a character's advance
	var chh: float = 6.0 if big else 5.0  # and height
	var dz: int = 2 if narrowest * t_mid >= widest * cw * 2.0 + 4.0 and r * 0.175 >= chh * 2.0 + 2.0 else 1
	# On a fine wheel the digits are sized per pocket: one size for every ordinary number, so a
	# lone "000" only shrinks itself. On the classic 1x wheel, one size for all.
	var dzs := []
	if K > 1:
		var fits := func(len_: int, d: int, arc: float) -> bool:
			return len_ * cw * d - d + 1.0 <= arc - 2.0 and chh * d + 2.0 <= r * 0.175
		# One size for every ordinary number (two digits wide), as big as the tightest plate allows...
		var base := 3
		for i in range(n):
			var arc: float = (starts[i + 1] - starts[i]) * t_mid
			while base > 1 and not fits.call(2, base, arc):
				base -= 1
		# ...and a longer label ("00", "000") only as small as it has to be.
		for i in range(n):
			var arc2: float = (starts[i + 1] - starts[i]) * t_mid
			var dzi: int = base
			while dzi > 1 and not fits.call(labels[i].length(), dzi, arc2):
				dzi -= 1
			dzs.append(dzi)
	else:
		for i in range(n):
			dzs.append(dz)
	_ro = {"board": board, "L": L, "order": order, "starts": starts, "labels": labels, "wood": wood, "metal": metal,
		"style": style, "text_col": text_col, "t_mid": t_mid, "big": big, "dz": dz, "dzs": dzs, "chh": chh}


func _rotor_rows(y0: int, y1: int) -> void:
	var board = _ro.board
	var L: Dictionary = _ro.L
	var r: float = _r
	var order: Array = _ro.order
	var starts: Array = _ro.starts
	var labels: Array = _ro.labels
	var wood: Array = _ro.wood
	var metal: Array = _ro.metal
	var style: String = _ro.style
	var text_col: Color = _ro.text_col
	var t_mid: float = _ro.t_mid
	var big: bool = _ro.big
	var chh: float = _ro.chh
	for y in range(y0, y1):
		for x in range(D):
			var dx: float = x + 0.5 - C
			var dy: float = y + 0.5 - C
			var d: float = sqrt(dx * dx + dy * dy)
			var q: float = d / r
			if q >= 0.865:
				continue
			var lt: float = _light(dx, dy, d)
			var a: float = fposmod(atan2(dy, dx) + PI / 2.0, TAU)   # from straight up, clockwise
			var col: Color
			if q >= 0.855:
				col = _pick(metal, lt, x, y)                                  # the rotor's outer band
			elif q >= 0.555:
				# Which pocket, and how far from its edges (in pixels along the arc).
				var i := _pocket_at(starts, a)
				var p: int = order[i]
				var pc: Color = P.pocket_of(board, p)
				var edge: float = minf(a - starts[i], starts[i + 1] - a) * d
				if edge < 0.75:
					col = metal[1] if q < 0.835 else metal[4]                  # a fret, its outer tip lit
				elif q >= PLATE_IN:
					col = pc.darkened(0.1)                                    # the number plate
					if q > 0.845:
						col = pc.lightened(0.2)                               # its lit top edge
					# The number, read outwards: map this pixel into its text box.
					var mid: float = (starts[i] + starts[i + 1]) / 2.0
					var dz: int = _ro.dzs[i]
					var u: float = (a - mid) * t_mid / dz
					var v: float = ((t_mid + chh * 0.5 * dz) - d) / dz   # 0 at the top of the digits (outer side)
					var o: float = 1.0 / dz
					if not digits:
						pass
					elif _text_at(labels[i], u, v, big):
						col = text_col
					elif _text_at(labels[i], u + o, v, big) or _text_at(labels[i], u - o, v, big) \
							or _text_at(labels[i], u, v + o, big) or _text_at(labels[i], u, v - o, big):
						col = pc.darkened(0.6)                                # a dark outline, so it reads on any colour
				elif q >= PLATE_IN - 0.01:
					col = metal[2]                                            # a fine line under the plates
				elif q >= PLATE_IN - 0.075:
					col = pc                                                   # the pocket's lit back
					if q < PLATE_IN - 0.06:
						col = pc.darkened(0.15)
				else:
					col = pc.darkened(0.45)                                   # the pocket's floor
			elif q >= 0.53:
				col = _pick(metal, lt, x, y)                                  # the inner metal ring
			else:
				col = _cone(style, wood, metal, L, q, a, lt, x, y, r)
			_put(x, y, col)


func _rotor_finish() -> Image:
	var L: Dictionary = _ro.L
	var r: float = _r
	var style: String = _ro.style
	var metal: Array = _ro.metal
	_cone_details(style, L, r)
	_turret(metal, style, r)
	return img


static func _pocket_at(starts: Array, a: float) -> int:
	var lo := 0
	var hi: int = starts.size() - 2
	while lo < hi:
		var m: int = (lo + hi + 1) / 2
		if starts[m] <= a:
			lo = m
		else:
			hi = m - 1
	return lo


## Is the text pixel at (u along the arc from the text's centre, v down from its top) lit?
## `big`: the 4x6 font (else the 3x5 one).
static func _text_at(s: String, u: float, v: float, big: bool = false) -> bool:
	var gw: int = 4 if big else 3
	var gh: float = 6.0 if big else 5.0
	if v < 0.0 or v >= gh:
		return false
	var adv: float = gw + 1.0
	var w: float = s.length() * adv - 1.0
	var ux: float = u + w / 2.0
	if ux < 0.0 or ux >= w:
		return false
	var ci := int(ux / adv)
	var gx := int(ux) - ci * int(adv)
	if gx >= gw or ci >= s.length():
		return false
	var rows: Array = (DIGITS_BIG if big else DIGITS).get(s[ci], [0, 0, 0, 0, 0, 0])
	return (rows[int(v)] >> (gw - 1 - gx)) & 1 == 1


static func _cone(style: String, wood: Array, metal: Array, L: Dictionary, q: float, a: float, lt: float, x: int, y: int, r: float) -> Color:
	# The bevel where the cone meets the ring: a lit lip and a shaded lip.
	if q > 0.49:
		return _pick(wood, lt * 1.3, x, y)
	match style:
		"rosewood":   # marquetry: light and dark wood sectors
			if q > 0.16:
				return _pick(wood, lt * 0.4 + (0.35 if int(a / TAU * 16.0) % 2 == 0 else -0.35), x, y)
		"chrome":     # turned steel: bands
			return _pick(wood, lt * 0.6 + (0.3 if int(q * 30.0) % 2 == 0 else -0.25), x, y)
		"gilded":
			var c := _pick(_ramp(Color(L.wood)), lt * 0.7, x, y)
			if q > 0.36 and q < 0.46 and _scroll(a - PI / 2.0, (q - 0.36) / 0.1, 18):
				return Color(L.dark).lightened(0.1)   # an engraved scroll band
			return c
	# Wood grain: radial strokes in three tones, with the light across the cone.
	var g: float = _hash(int(a / TAU * 64.0), 7)
	var base: Color = _pick(wood, lt * 0.5, x, y)
	if g < 0.3:
		return base.darkened(0.1)
	if g > 0.82:
		return base.lightened(0.08)
	return base


## Stamped decorations on the cone, by finish.
func _cone_details(style: String, L: Dictionary, r: float) -> void:
	var metal := _ramp(Color(L.metal))
	match style:
		"walnut", "mahogany":   # brass studs (mahogany: a fine brass inlay ring instead)
			if style == "walnut":
				for k in range(12):
					var a: float = TAU * k / 12.0
					var px := int(round(C + cos(a) * r * 0.41))
					var py := int(round(C + sin(a) * r * 0.41))
					_blk(px, py, 0, 0, metal[4])
					_blk(px, py, 1, 0, metal[2])
					_blk(px, py, 0, 1, metal[2])
					_blk(px, py, 1, 1, metal[0])
			else:
				_ring(r * 0.41, metal[3], metal[1])
		"ebony":   # mother-of-pearl dots and a pearl ring
			for k in range(12):
				var a2: float = TAU * k / 12.0
				var pearl := Color.from_hsv(fposmod(0.55 + k * 0.07, 1.0), 0.22, 1.0)
				var px2 := int(round(C + cos(a2) * r * 0.41))
				var py2 := int(round(C + sin(a2) * r * 0.41))
				_blk(px2, py2, 0, 0, pearl)
				_blk(px2, py2, 1, 0, pearl.darkened(0.15))
				_blk(px2, py2, 0, 1, pearl.darkened(0.25))
			_ring(r * 0.31, Color("#e8e4f4"), Color("#a8a4b4"))
		"gilded":   # a laurel ring: pairs of leaves round the cone
			var leaf := _ramp(Color(L.metal))
			var rr: float = r * 0.29
			for k in range(22):
				var a3: float = TAU * k / 22.0
				var cx: float = C + cos(a3) * rr
				var cy: float = C + sin(a3) * rr
				var tx: float = -sin(a3)
				var ty: float = cos(a3)
				for s in [-1.0, 1.0]:
					_put(int(round(cx + cos(a3) * s * 1.2)), int(round(cy + sin(a3) * s * 1.2)), leaf[3])
					_put(int(round(cx + cos(a3) * s * 1.2 + tx)), int(round(cy + sin(a3) * s * 1.2 + ty)), leaf[1])
				_put(int(round(cx)), int(round(cy)), leaf[4])


## A one-pixel ring at radius rr: lit on the top left, shaded on the bottom right.
func _ring(rr: float, lit: Color, shade: Color) -> void:
	var steps := int(TAU * rr * 1.5)
	for k in range(steps):
		var a: float = TAU * k / steps
		var px := int(round(C + cos(a) * rr - 0.5))
		var py := int(round(C + sin(a) * rr - 0.5))
		_put(px, py, lit if -(cos(a) + sin(a)) > 0.0 else shade)


## The turret: a cross of four arms with knobbed ends and a domed cap, in pixels.
func _turret(metal: Array, style: String, r: float) -> void:
	var arm: float = r * 0.3
	# The collar: a dark disc under the cap.
	var cr: float = maxf(3.0 * K, r * 0.12)
	for y in range(int(C - cr) - 1, int(C + cr) + 2):
		for x in range(int(C - cr) - 1, int(C + cr) + 2):
			var dx: float = x + 0.5 - C
			var dy: float = y + 0.5 - C
			if dx * dx + dy * dy <= cr * cr:
				_put(x, y, metal[0])
	for k in range(4):
		var a: float = PI / 4.0 + k * PI / 2.0
		var ux: float = cos(a)
		var uy: float = sin(a)
		var steps := int(arm)
		for s in range(steps + 1):   # a 2-unit bar with a lit edge
			var bx: float = C + ux * s
			var by: float = C + uy * s
			_blk(int(floor(bx)), int(floor(by)), 0, 0, metal[2])
			_blk(int(floor(bx)), int(floor(by)), 1, 0, metal[1])
			_blk(int(floor(bx)), int(floor(by)), 0, -1, metal[3])
		var kx := int(floor(C + ux * arm))
		var ky := int(floor(C + uy * arm))
		if style == "gilded":   # diamond finials
			for p in [[0, -2, 4], [-1, -1, 3], [0, -1, 3], [1, -1, 2], [-2, 0, 3], [-1, 0, 3], [0, 0, 2], [1, 0, 1], [2, 0, 1], [-1, 1, 2], [0, 1, 1], [1, 1, 0], [0, 2, 0]]:
				_blk(kx, ky, p[0], p[1], metal[p[2]])
		else:   # round knobs
			for p in [[-1, -1, 4], [0, -1, 3], [1, -1, 2], [-1, 0, 3], [0, 0, 2], [1, 0, 1], [-1, 1, 2], [0, 1, 1], [1, 1, 0]]:
				_blk(kx, ky, p[0], p[1], metal[p[2]])
	# The domed cap: a shaded disc with a highlight; a ruby on the Gilded wheel.
	var dr: float = maxf(2.5 * K, r * 0.075)
	for y in range(int(C - dr) - 1, int(C + dr) + 2):
		for x in range(int(C - dr) - 1, int(C + dr) + 2):
			var dx: float = x + 0.5 - C
			var dy: float = y + 0.5 - C
			var dd: float = sqrt(dx * dx + dy * dy)
			if dd <= dr:
				_put(x, y, _pick(metal, _light(dx, dy, maxf(dd, 0.5)) * minf(1.0, dd / dr) + 0.2, x, y))
	if style == "gilded":
		_put(int(C) - 1, int(C) - 1, Color("#ff6a80"))
		_put(int(C), int(C) - 1, Color("#d0284a"))
		_put(int(C) - 1, int(C), Color("#d0284a"))
		_put(int(C), int(C), Color("#8a1028"))
	else:
		_put(int(C) - 1, int(C) - 1, metal[4])
