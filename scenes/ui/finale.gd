extends Control
## How a table ends, on a stage of its own. Never blocks play and never takes input.
##   paid: spotlights swing in and cross, towers of chips climb both sides (taller for a bigger
##         spin), streamers fall and the word lands a letter at a time. If an Enforcer was beaten
##         they're there under the light, shaking their head, and sink out of it.
##   bust: the lamps go off one after another, a last cone of light holds the word as it drops
##         letter by letter, the last letter hangs by a nail, and lets go.
## Everything is worked out from the time, so there's nothing to simulate or clean up. Lives in the
## effects layer, under its words and sparks (scenes/ui/fx.gd).

const P := preload("res://scenes/ui/palette.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const Lang := preload("res://core/lang.gd")

const LEN := {"paid": 1.6, "boss": 2.2, "bust": 2.3}   ## how long each lasts (s); "boss": paid, with an Enforcer beaten
const CHIP_COLS := ["#d8343c", "#2f6fd0", "#f2c14e", "#2f9e5b", "#8b5cf6"]

var kind := ""        ## "" nothing on
var word := ""
var power := 1.0      ## the winning spin against the payment (paid)
var who := ""         ## the beaten Enforcer
var lamp := Color("#ffd27a")
var t := 0.0
var length := 1.6
var _clicks := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	visible = false


func play(kind_in: String, word_in: String, power_in: float = 1.0, who_in: String = "", lamp_in: Color = Color("#ffd27a")) -> void:
	kind = kind_in
	word = Lang.tr_text(word_in)
	power = power_in
	who = who_in
	lamp = lamp_in
	t = 0.0
	length = LEN["boss" if kind == "paid" and who != "" else kind]
	_clicks = 0
	visible = true
	if who != "":
		Guides.react(self, who, "jolt")
	queue_redraw()


## Seconds until the word is on its way out (the table's summary waits for it).
func clear_after() -> float:
	return length - 0.35


func stop() -> void:
	kind = ""
	visible = false


func _process(delta: float) -> void:
	if kind == "":
		return
	var was := t
	t += delta / maxf(0.01, Engine.time_scale)   # real time: slow motion doesn't stretch it
	if kind == "bust" and _clicks < 3 and t >= 0.05 + 0.16 * _clicks:   # each lamp goes with a clunk
		_clicks += 1
		Sfx.play("chip_place", 0.55 - 0.08 * _clicks)
	if who != "" and was < 0.6 and t >= 0.6:
		Guides.react(self, who, "shake")
	if t >= length:
		stop()
	queue_redraw()


func _draw() -> void:
	if kind == "paid":
		_paid()
	elif kind == "bust":
		_bust()


## 0..1, up fast at the start and away at the end.
func _env(rise: float, fall: float) -> float:
	return clampf(t / rise, 0.0, 1.0) * clampf((length - t) / fall, 0.0, 1.0)


static func _bounce(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	if u < 0.55:
		return pow(u / 0.55, 2.0)
	if u < 0.85:
		var b: float = (u - 0.55) / 0.3
		return 1.0 - 0.16 * 4.0 * b * (1.0 - b)
	var c: float = (u - 0.85) / 0.15
	return 1.0 - 0.04 * 4.0 * c * (1.0 - c)


func _paid() -> void:
	var W: float = P.W
	var H: float = P.H
	var e := _env(0.18, 0.35)
	draw_rect(Rect2(-2000, -2000, W + 4000, H + 4000), Color(0.03, 0.01, 0.03, 0.5 * e))
	var mid := Vector2(W / 2.0, H * 0.47)
	# The spotlights swing in from the wings and meet on the word.
	var sw: float = 1.0 - pow(1.0 - clampf(t / 0.55, 0.0, 1.0), 3.0)
	for side in [-1.0, 1.0]:
		var src := Vector2(W / 2.0 + side * W * 0.46, -12.0)
		var aim: Vector2 = Vector2(W / 2.0 + side * W * 0.5, H).lerp(mid + Vector2(side * 14.0 * sin(t * 2.0), 20.0), sw)
		var d: Vector2 = (aim - src).normalized().orthogonal()
		for i in 3:
			var hw: float = 74.0 - i * 20.0
			draw_colored_polygon(PackedVector2Array([src + d * 5.0, src - d * 5.0, aim - d * hw, aim + d * hw]), Color(lamp, 0.07 * e))
		draw_circle(aim, 60.0, Color(lamp, 0.08 * e), true, -1.0, false)
	_towers(W, H)
	_streamers(W, H, e)
	if who != "":   # beaten: they take it in, and go down out of the light
		var gone: float = clampf((t - 1.3) / 0.6, 0.0, 1.0)
		var u: float = 2.9
		var foot := Vector2(W / 2.0, mid.y - 30.0 + 52.0 * u * 0.42 + gone * gone * 130.0)
		if gone < 1.0:
			Guides.draw(self, who, foot, u, "angry", t)
			draw_rect(Rect2(W / 2.0 - 90, mid.y - 6.0, 180, 90), Color(0.05, 0.02, 0.05, 0.75 * e))
		_letters(mid + Vector2(0, 52), P.K_GOLD, e)
	else:
		_letters(mid, P.K_GOLD, e)


## The word, a letter at a time: each falls in from above with a bounce, and leaves upwards.
func _letters(at: Vector2, col: Color, e: float) -> void:
	var font := P.title_font()
	var size: int = _fit_word(font, 64)
	var total: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x: float = at.x - total / 2.0
	var out: float = clampf((t - length + 0.35) / 0.35, 0.0, 1.0)
	for i in word.length():
		var ch := word[i]
		var w: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var u: float = (t - 0.12 - 0.07 * i) / 0.42
		if u > 0.0:
			var y: float = at.y + size * 0.36 - (1.0 - _bounce(u)) * 170.0 - out * out * 60.0
			y += 2.0 * sin(t * 6.0 - i * 0.7) * clampf(u - 1.0, 0.0, 1.0)
			var hit: float = clampf(1.0 - absf(u - 0.55) / 0.12, 0.0, 1.0)   # the squash as it lands
			draw_set_transform(Vector2(x + w / 2.0, y), 0.0, Vector2(1.0 + 0.2 * hit, 1.0 - 0.22 * hit))
			var o := Vector2(-w / 2.0, 0)
			draw_string(font, o + Vector2(3, 4), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.7 * e))
			for k in 4:
				draw_string(font, o + [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)][k], ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.2, 0.09, 0.02, e))
			var shine: float = clampf(1.0 - absf(fmod(t * 2.2, 2.4) * 4.0 - i) / 1.2, 0.0, 1.0)   # light runs along the word
			draw_string(font, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col.lerp(Color(1, 1, 0.92), maxf(shine, hit * 0.8)), e))
		x += w
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _fit_word(font: Font, size: int) -> int:
	while size > 16 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > P.W * 0.86:
		size -= 8
	return size


## Chips stacking up either side, side on: more and taller for a bigger spin.
func _towers(W: float, H: float) -> void:
	var cols: int = 2 if P.portrait else 4
	var out: float = clampf((t - length + 0.4) / 0.4, 0.0, 1.0)
	for side in [0, 1]:
		for c in cols:
			var n: int = 5 + int(power * 7.0) + (c * 5 + side * 3) % 6 - c * 2
			var grown: float = clampf((t - 0.1 - 0.06 * c) / 0.6, 0.0, 1.0) * n
			var x: float = 20.0 + c * 32.0
			if side == 1:
				x = W - x
			for i in mini(n, int(ceil(grown))):
				var fall: float = clampf(1.0 - (grown - i), 0.0, 1.0)   # the top chip is still dropping on
				var wob: float = round(sin(i * 2.1 + c) * 1.4 + sin(t * 5.0 + c) * i * 0.06)
				var y: float = H - 4.0 - i * 6.0 - fall * 40.0 + out * out * (H * 0.6)
				var col := Color(CHIP_COLS[(c + i / 4 + side) % CHIP_COLS.size()])
				draw_rect(Rect2(x - 14 + wob, y - 6, 28, 6), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(x - 13 + wob, y - 6, 26, 5), col)
				draw_rect(Rect2(x - 13 + wob, y - 6, 26, 1), col.lightened(0.35))
				for m in 3:
					draw_rect(Rect2(x - 10 + m * 8 + wob, y - 5, 4, 3), P.K_CREAM)


func _streamers(W: float, H: float, e: float) -> void:
	var n: int = 26 + int(power * 14.0)
	for i in n:
		var ft: float = t - 0.15 - 0.02 * (i % 17)
		if ft <= 0.0:
			continue
		var x: float = fposmod(i * 97.0, W) + sin(ft * 3.0 + i) * 14.0
		var y: float = -10.0 + ft * (150.0 + (i * 37) % 90)
		if y > H + 10.0:
			continue
		var turn: float = cos(ft * (6.0 + i % 5) + i)   # a paper ribbon turning over as it falls
		var col := Color([lamp, P.K_GOLD, P.K_CREAM, Color("#d8343c")][i % 4])
		draw_set_transform(Vector2(x, y), sin(ft * 2.0 + i) * 0.7, Vector2.ONE)
		draw_rect(Rect2(-1.5, -4.0 * absf(turn), 3, 8.0 * absf(turn) + 1.0), Color(col if turn > 0.0 else col.darkened(0.35), e))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _bust() -> void:
	var W: float = P.W
	var H: float = P.H
	var e: float = clampf((length - t) / 0.45, 0.0, 1.0)
	# Three lamps go out, one side to the other, then the middle.
	for i in 3:
		var a: float = clampf((t - 0.05 - 0.16 * i) / 0.05, 0.0, 1.0)
		if a > 0.0:
			var x: float = [0.0, W * 2.0 / 3.0, W / 3.0][i]
			var x0: float = -2000.0 if i == 0 else x
			var x1: float = W + 2000.0 if i == 1 else x + W / 3.0
			draw_rect(Rect2(x0, -2000, x1 - x0, H + 4000), Color(0.015, 0.01, 0.025, 0.86 * a * e))
	var on: float = clampf((t - 0.5) / 0.08, 0.0, 1.0) * e
	if on > 0.0 and fmod(t * 11.0, 9.0) < 0.5:   # the last bulb isn't well
		on *= 0.45
	var mid := Vector2(W / 2.0, H * 0.47)
	for i in 3:
		var hw: float = minf(W * 0.46, 190.0) - i * 26.0
		draw_colored_polygon(PackedVector2Array([Vector2(mid.x - 5, 0), Vector2(mid.x + 5, 0), Vector2(mid.x + hw, H * 0.72), Vector2(mid.x - hw, H * 0.72)]), Color(1.0, 0.85, 0.65, 0.055 * on))
	# Your chips slide off into the dark.
	for i in 18:
		var ft: float = t - 0.45 - 0.035 * i
		if ft > 0.0 and ft < 1.2:
			var p := Vector2(mid.x + ((i * 53) % 260) - 130.0 + ft * ((i * 29) % 90 - 45), H * 0.6 - 60.0 * ft + 420.0 * ft * ft)
			var flip: float = maxf(0.2, absf(cos(ft * 9.0 + i)))
			draw_set_transform(p, i * 0.6 + ft * 3.0, Vector2(1.0, flip))
			var col := Color(CHIP_COLS[i % CHIP_COLS.size()])
			draw_circle(Vector2.ZERO, 7.0, Color(col.darkened(0.3), e), true, -1.0, false)
			draw_circle(Vector2.ZERO, 3.5, Color(P.K_CREAM.darkened(0.25), e), true, -1.0, false)
	# The word: each letter drops and stays crooked; the last hangs by one corner, then lets go.
	var font := P.title_font()
	var size: int = _fit_word(font, 64)
	var x2: float = mid.x - font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0
	for i in word.length():
		var ch := word[i]
		var w: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var u: float = (t - 0.5 - 0.055 * i) / 0.4
		if u > 0.0:
			var y: float = mid.y - (1.0 - _bounce(u)) * 190.0
			var rot: float = 0.05 * sin(i * 2.3)
			var o := Vector2(-w / 2.0, size * 0.36)
			var at := Vector2(x2 + w / 2.0, y)
			if i == word.length() - 1 and u > 1.0:
				var ht: float = t - 0.5 - 0.055 * i - 0.4
				at = Vector2(x2, y - size * 0.3)   # its top left corner: the nail
				o = Vector2(0, size * 0.66)
				rot = 0.75 - 0.75 * exp(-ht * 3.0) * cos(ht * 12.0)
				if ht > 0.45:
					at.y += 500.0 * pow(ht - 0.45, 2.0)
			draw_set_transform(at, rot, Vector2.ONE)
			draw_string(font, o + Vector2(3, 4), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, e))
			draw_string(font, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(P.K_DANGER.darkened(0.15 * (1.0 - on)), e))
		x2 += w
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
