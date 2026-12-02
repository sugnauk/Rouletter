extends RefCounted
## The guides: Uncle Wei and Auntie Mei, a married pair of high rollers who've played every wheel
## in the house. He always bets black, she always bets red, they never stop arguing about it, and
## between them one of them wins every spin.
##
## Each is a shaded pixel sprite on a 56x72 grid, painted pixel by pixel (rounded forms lit from the
## top left, three or four tones per material, a dark outline round the silhouette) into an image
## that's cached per pose. They breathe, blink, talk (mouths open while a line types out) and have
## moods: smile | talk | wink | point (arm out) | surprised | no (palm up).
## `draw(ci, who, foot, u, ...)` takes `u` on the old 40x52 scale, so callers keep their sizes.

const WEI := "Uncle Wei"
const MEI := "Auntie Mei"
const BOTH := "Wei & Mei"

const W := 56
const H := 72

const INK := Color("#1c1012")
const EYE_W := Color("#f4f1ec")

## Each guide's palette.
const LOOKS := {
	"Uncle Wei": {"skin": "#e4b68c", "skin_l": "#f5d3ad", "skin_d": "#c18d60", "skin_dd": "#8f6042",
		"hair": "#18151a", "hair_l": "#4a4452", "hair_d": "#09080a", "brow": "#141014", "iris": "#2c1d16",
		"coat": "#141418", "coat_l": "#30303a", "coat_d": "#07070a", "shirt": "#f2f0ea", "shirt_l": "#ffffff",
		"lapel": "#09090c", "lapel_l": "#40404c",
		"trim": "#f2c14e", "chip": "#202026", "chip_edge": "#f4ead5", "lip": "#a46658", "tag": "#f2c14e"},
	"Auntie Mei": {"skin": "#f0c9a6", "skin_l": "#fde3c9", "skin_d": "#cc9a74", "skin_dd": "#9e6c4a",
		"hair": "#1c1214", "hair_l": "#56404a", "hair_d": "#0a0507", "brow": "#2a1c1e", "iris": "#2e1c14",
		"coat": "#b8202e", "coat_l": "#e2485a", "coat_d": "#6e0e18", "scarf": "#f6f3ee", "scarf_d": "#cfc8c0", "scarf_l": "#ffffff",
		"trim": "#f2c14e", "chip": "#c0392b", "chip_edge": "#f4ead5", "lip": "#c4202f", "tag": "#4fbf8f"},
}

static var _cache := {}
## Uncle Wei's haircut: "side" (slick side part), "back" (slicked straight back), "crop" (short
## textured crop) or "silver" (the side part gone silver).
static var wei_hair := "side"
static var img: Image
static var L: Dictionary


static func tag_col(who: String) -> Color:
	return Color(LOOKS.get(who, LOOKS[WEI]).tag)


## Draw `who` with the bottom of the grid at `foot`, centred on x.
static func draw(ci: CanvasItem, who: String, foot: Vector2, u: float, mood: String = "smile", t: float = 0.0, talking: bool = false, flip: bool = false) -> void:
	var s: float = u * 52.0 / H   # the same height the old 40x52 figures stood
	var phase: float = 1.7 if who == MEI else 0.0
	var blink: bool = fmod(t + phase, 3.7) < 0.12
	var open: bool = talking and fmod(t * 9.0, 2.0) < 1.0
	var tex: Texture2D = texture(who, mood, blink, open)
	var bob: float = round(sin(t * 2.2 + phase * 0.8) * 0.6)   # breathing
	var size := Vector2(W, H) * s
	var pos := (foot - Vector2(size.x / 2.0, size.y) + Vector2(0, bob * s)).round()
	if flip:   # mirrored (callers draw guides untransformed, so the transform resets after)
		ci.draw_set_transform(pos + Vector2(size.x, 0), 0.0, Vector2(-1, 1))
		ci.draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		ci.draw_texture_rect(tex, Rect2(pos, size), false)


## One pose, painted once and kept.
static func texture(who: String, mood: String, blink: bool, open: bool) -> Texture2D:
	var key := "%s|%s|%s|%s|%s" % [who, mood, blink, open, wei_hair if who == WEI else ""]
	if _cache.has(key):
		return _cache[key]
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	L = LOOKS.get(who, LOOKS[WEI])
	if who == MEI:
		_mei(mood, blink, open)
	else:
		_wei(mood, blink, open)
	_outline()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


# --- Painting helpers ---------------------------------------------------------------------------

static func col(k: String) -> Color:
	return Color(L[k])


static func _put(x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		img.set_pixel(x, y, col)


static func _pix(x: int, y: int) -> Color:
	if x >= 0 and y >= 0 and x < W and y < H:
		return img.get_pixel(x, y)
	return Color(0, 0, 0, 0)


static func _rect(x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_put(xx, yy, col)


## A lit ellipse: four tones by how much each pixel faces the light (top left).
static func _blob(cx: float, cy: float, rx: float, ry: float, tones: Array, bias: float = 0.0, clip_y0: float = -99.0, clip_y1: float = 99.0) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		if y < clip_y0 or y > clip_y1:
			continue
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var nx: float = (x + 0.5 - cx) / rx
			var ny: float = (y + 0.5 - cy) / ry
			if nx * nx + ny * ny > 1.0:
				continue
			_put(x, y, _tone(tones, -0.62 * nx - 0.5 * ny + bias))


static func _tone(tones: Array, light: float) -> Color:
	if light > 0.55 and tones.size() > 3:
		return tones[3]
	if light > -0.05:
		return tones[1]
	if light > -0.5:
		return tones[2] if tones.size() > 2 else tones[1]
	return tones[0]


## A dark outline wherever the figure meets empty space.
static func _outline() -> void:
	var edge := []
	for y in range(H):
		for x in range(W):
			if _pix(x, y).a < 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if y + d.y < H and _pix(x + d.x, y + d.y).a < 0.5:   # (the bottom edge is the frame, no line)
					edge.append(Vector2i(x, y))
					break
	for p in edge:
		img.set_pixel(p.x, p.y, INK)


# --- The shared figure ---------------------------------------------------------------------------

## Shoulders and torso: rounded shoulders, lit from the top left, a fold or two.
static func _torso(top: int = 43) -> void:
	var tones := [col("coat_d"), col("coat"), col("coat").darkened(0.18), col("coat_l")]
	_blob(28, 74 - (43 - top), 27, 30 + (43 - top), tones, 0.3, top, 72)
	for y in range(52, 72):   # folds
		if y % 7 < 4:
			_put(13 + (y - 52) / 6, y, col("coat_d"))
			_put(42 - (y - 52) / 6, y, col("coat_d"))


## A neck that meets the collar: a little taper, the shadow the jaw casts, the neck muscles.
static func _neck() -> void:
	for y in range(33, 46):
		var hw: float = 4.6 + (y - 33) * 0.08
		for x in range(int(28 - hw), int(28 + hw) + 1):
			var nx: float = (x + 0.5 - 28.0) / hw
			_put(x, y, col("skin_d") if nx > 0.45 else col("skin"))
	for x in range(23, 34):   # the jaw's shadow
		_put(x, 36, col("skin_dd"))
		_put(x, 37, col("skin_d"))
	for y in range(39, 45):
		_put(25, y, col("skin_d"))
		_put(31, y, col("skin_d"))


## The face's half-width at each row, from the crown to the chin: a real head (temples,
## cheekbones, a jaw angle, a rounded chin), squarer for him, a softer V for her.
const HEAD_WEI := [[7, 0.0], [8, 5.0], [9, 7.5], [11, 9.2], [14, 10.0], [24, 10.6], [29, 10.0], [32, 8.8], [34, 7.0], [35.6, 4.8], [36.6, 2.6], [37.2, 0.0]]
const HEAD_MEI := [[7, 0.0], [8, 5.0], [9, 7.5], [11, 9.0], [14, 9.8], [23, 10.1], [27, 9.4], [30, 7.8], [32.5, 5.6], [34.6, 3.4], [35.8, 1.6], [36.3, 0.0]]


static func _hw(shape: Array, y: float) -> float:
	for i in range(1, shape.size()):
		if y <= shape[i][0]:
			var a: Array = shape[i - 1]
			var b: Array = shape[i]
			var k: float = (y - a[0]) / maxf(0.001, b[0] - a[0])
			return lerpf(a[1], b[1], clampf(k, 0.0, 1.0))
	return 0.0


static func _head(shape: Array) -> void:
	var tones := [col("skin_dd"), col("skin"), col("skin_d"), col("skin_l")]
	# Ears first, at eye-to-nose height.
	for side in [-1, 1]:
		var ex: int = 28 + side * 11
		_blob(ex, 25.5, 2.0, 3.4, tones, 0.25 * -side)
		_put(ex, 25, col("skin_dd"))
		_put(ex, 26, col("skin_d"))
	var top: float = shape[0][0]
	var bot: float = shape[shape.size() - 1][0]
	for y in range(int(top), int(ceil(bot)) + 1):
		var hw: float = _hw(shape, y + 0.5)
		if hw <= 0.3:
			continue
		var ny: float = (y + 0.5 - 22.0) / 15.0
		for x in range(int(floor(28 - hw)), int(ceil(28 + hw))):
			var nx: float = (x + 0.5 - 28.0) / hw
			if absf(nx) > 1.0:
				continue
			var light: float = -0.5 * nx - 0.3 * ny + 0.42
			if y >= 26 and y <= 31 and absf(nx) > 0.68:
				light -= 0.35   # the hollow under the cheekbone
			_put(x, y, _tone(tones, light))
	# Cheekbone and chin catch the light.
	_put(19, 26, col("skin_l"))
	_put(20, 26, col("skin_l"))
	_put(20, 27, col("skin_l"))
	_put(28, int(bot) - 1, col("skin_l"))
	_put(27, int(bot) - 1, col("skin_l").lerp(col("skin"), 0.5))


## Mirror a left-side x to the right side of the face.
static func _mx(x: int, side: int) -> int:
	return x if side < 0 else 55 - x


## Eyes, brows, nose and mouth for a mood. `pretty` adds her lashes, liner, crease and blush.
static func _face(mood: String, blink: bool, open: bool, pretty: bool) -> void:
	var wide: bool = mood == "surprised"
	var brow: Color = col("brow")
	var lip: Color = col("lip")
	# Brows: his straight, thick and low; hers fine with a soft arch.
	for side in [-1, 1]:
		for i in range(6):
			var x: int = _mx(19 + i, side)
			var y: int = 19 - (1 if wide else 0)
			if pretty:
				y -= 1 if i in [2, 3] else 0
				if i == 0 or i == 5:
					y += 1
			else:
				y += 1 if i == 0 else 0
			if mood == "no" and i >= 4:
				y += 1   # knitted
			if pretty and i == 5 and mood != "no":
				continue
			_put(x, y, brow)
			if not pretty:
				_put(x, y + 1, brow.lightened(0.08))
	# Eyes: almond-shaped, a heavier outer lash line, an iris with a pupil and a catch-light.
	for side in [-1, 1]:
		var closed: bool = blink or (mood == "wink" and side == 1)
		if closed:
			for i in range(5):
				var yy: int = 23 + (0 if i in [1, 2, 3] else 1)
				if mood == "wink" and side == 1:
					yy = 24 - (1 if i in [1, 2, 3] else 0)
				_put(_mx(20 + i, side), yy, INK)
			if pretty:
				_put(_mx(19, side), 23, INK)
			continue
		var t0: int = 22 - (1 if wide else 0)
		for i in range(5):   # the upper lash line, arching
			_put(_mx(20 + i, side), t0 + (1 if i == 4 else 0), INK)
		_put(_mx(20, side), t0 + 1, INK)   # the outer corner, heavier
		if pretty:
			_put(_mx(19, side), t0, INK)      # a little liner wing
		# The white, the iris (2 wide), the pupil and the glint.
		for i in range(1, 4):
			_put(_mx(20 + i, side), t0 + 1, EYE_W)
			if wide:
				_put(_mx(20 + i, side), t0 + 2, EYE_W)
		var ix: int = 22
		_put(_mx(ix, side), t0 + 1, col("iris"))
		_put(_mx(ix + 1, side), t0 + 1, col("iris").darkened(0.35))
		_put(_mx(ix, side), t0 + 2 + (1 if wide else 0), col("iris").lightened(0.12))
		_put(_mx(ix + 1, side), t0 + 2 + (1 if wide else 0), col("iris"))
		_put(_mx(ix + 1, side), t0 + 1, Color(1, 1, 1, 0.95))   # the catch-light
		_put(_mx(24, side), t0 + 2 + (1 if wide else 0), EYE_W.darkened(0.1))
		for i in range(1, 5):   # the lower lid
			_put(_mx(20 + i, side), t0 + 3 + (1 if wide else 0), col("skin_d"))
	# Nose: a lit bridge, a shaded side, the tip and the nostrils, a philtrum.
	for y in range(22, 28):
		_put(27, y, col("skin_l").lerp(col("skin"), 0.4))
		_put(29, y + 1, col("skin_d"))
	_put(27, 28, col("skin_l"))
	_put(28, 28, col("skin"))
	_put(29, 28, col("skin_d"))
	_put(26, 29, col("skin_dd"))
	_put(30, 29, col("skin_dd"))
	_put(27, 29, col("skin_d"))
	_put(28, 29, col("skin_d"))
	_put(29, 29, col("skin_d"))
	_put(28, 30, col("skin_d").lerp(col("skin"), 0.5))
	# The mouth.
	var my := 32
	if wide:
		_rect(27, my - 1, 3, 3, INK)
		_put(28, my, Color("#7a2a2a"))
	elif open:
		_rect(25, my, 7, 3, INK)
		_rect(26, my + 1, 5, 2, Color("#7a2a2a"))
		_rect(26, my, 5, 1, EYE_W)
		_rect(25, my - 1, 7, 1, lip if pretty else lip.darkened(0.15))
		_rect(26, my + 3, 5, 1, lip.lightened(0.1) if pretty else col("skin_d"))
	elif pretty:   # full red lips with a Cupid's bow and a gloss
		_put(26, my - 1, lip.darkened(0.1))
		_put(27, my - 1, lip)
		_put(29, my - 1, lip)
		_put(30, my - 1, lip.darkened(0.1))
		_rect(25, my, 7, 1, lip.darkened(0.35) if mood == "no" else lip.darkened(0.25))
		_rect(26, my + 1, 5, 1, lip)
		_put(28, my + 1, lip.lightened(0.35))
		if mood != "no":
			_put(24, my - 1, lip.darkened(0.4))   # the corners turn up
			_put(32, my - 1, lip.darkened(0.4))
	else:   # his: a confident half-smile, one corner higher
		_rect(25, my, 7, 1, lip.darkened(0.3))
		if mood != "no":
			_put(32, my - 1, lip.darkened(0.3))
			_put(31, my - 1, lip.darkened(0.1))
		_rect(26, my + 1, 5, 1, col("skin_d"))
	if pretty:   # a soft blush on the cheekbones
		for side in [-1, 1]:
			for x in [21, 22]:
				_put(_mx(x, side), 27, col("skin").lerp(Color("#ec7a80"), 0.4))
			_put(_mx(23, side), 28, col("skin").lerp(Color("#ec7a80"), 0.2))


## The right arm (screen right) for a mood: at the side, pointing out, or a palm held up.
static func _arm(mood: String, sleeve: Array) -> void:
	var skin := [col("skin_dd"), col("skin"), col("skin_d"), col("skin_l")]
	match mood:
		"point":
			_blob(46, 54, 7, 4, sleeve, 0.3)
			_blob(51, 52, 4, 3.2, skin, 0.2)
			_rect(53, 51, 3, 2, col("skin"))      # the finger
			_put(55, 51, col("skin_l"))
		"no":
			_blob(46, 50, 4, 9, sleeve, 0.3, 42, 72)
			_blob(46, 37, 4.5, 5.5, skin, 0.3)  # an open palm
			for fx in [43, 45, 47, 49]:
				_rect(fx, 30, 1, 4, col("skin"))
				_put(fx, 30, col("skin_l"))
			_rect(41, 37, 2, 3, col("skin"))      # the thumb
		_:
			_blob(47, 64, 5, 12, sleeve, 0.2, 52, 72)


## A stack of chips held low on the left (black for him, red for her).
static func _chips(y0: int) -> void:
	for i in range(4):
		var y: int = y0 - i * 2
		_rect(3, y, 10, 2, col("chip"))
		_rect(3, y, 10, 1, col("chip").lightened(0.25))
		for sx in [4, 8, 11]:
			_put(sx, y, col("chip_edge"))
	_blob(8, y0 + 4, 4.5, 3, [col("skin_dd"), col("skin"), col("skin_d"), col("skin_l")], 0.2)   # the hand under them


# --- Uncle Wei: a black jacket, a grey knit, a white shirt, a side-parted swept-back cut ---------

static func _wei(mood: String, blink: bool, open: bool) -> void:
	var sleeve := [col("coat_d"), col("coat"), col("coat").darkened(0.15), col("coat_l")]
	_torso(40)   # broad, high shoulders: a shorter neck
	# A white polo between the lapels: a soft knit, a short button placket.
	for y in range(41, 72):
		var hw: int = 4 + (y - 41) / 6
		for x in range(28 - hw, 28 + hw):
			var vx: float = (x + 0.5 - 28.0) / maxf(1.0, hw)
			_put(x, y, col("shirt_l") if vx < -0.35 else (col("shirt").darkened(0.1) if vx > 0.5 else col("shirt")))
	for y in range(41, 44):   # the open neck
		var tw: int = 2 - (y - 41)
		if tw > 0:
			_rect(28 - tw, y, tw * 2, 1, col("skin_d") if y == 41 else col("skin"))
	for y in range(43, 51):   # the placket and its buttons
		_put(28, y, col("shirt").darkened(0.15))
	_put(27, 45, Color("#c8c4bc"))
	_put(27, 48, Color("#c8c4bc"))
	for y in range(41, 72):   # black satin lapels on the dinner jacket, with a sheen
		var hw2: int = 4 + (y - 41) / 6
		_rect(28 - hw2 - 3, y, 3, 1, col("lapel"))
		_put(28 - hw2 - 2, y, col("lapel_l"))
		_rect(28 + hw2, y, 3, 1, col("lapel"))
		_put(28 + hw2, y, col("lapel_l").darkened(0.3))
	_rect(38, 55, 4, 2, col("shirt_l"))   # a white pocket square
	_put(39, 54, col("shirt_l"))
	_neck()
	_head(HEAD_WEI)
	_wei_hair(wei_hair)
	# A sharper jaw and cheekbones: a shadow line under the cheekbone and along the jaw, his right side.
	for y in range(28, 36):
		var jx: int = int(28 + _hw(HEAD_WEI, y + 0.5)) - 2
		_put(jx, y, col("skin_dd"))
	for y in range(27, 31):
		_put(18 + (y - 27) / 2, y, col("skin_d"))
	# The polo's soft collar, its points lying out over the lapels.
	for y in range(37, 43):
		var spread: int = (y - 37) / 2
		_rect(22 - spread, y, 3, 1, col("shirt_l"))
		_rect(32 + spread, y, 3, 1, col("shirt").darkened(0.08))
	_face(mood, blink, open, false)
	_age_lines()
	_arm(mood, sleeve)
	_chips(62)
	_rect(4, 60, 9, 1, col("trim"))   # a gold watch at his wrist
	_put(12, 60, col("trim").lightened(0.5))


## The years on his face: forehead lines, crow's feet, creases under the eyes, deep smile lines,
## a touch of softening along the jaw. Drawn in a soft skin shadow so they read as age, not dirt.
static func _age_lines() -> void:
	var ln := col("skin_d")
	var soft := col("skin").lerp(col("skin_d"), 0.55)
	for x in range(22, 35):   # two forehead lines
		if x % 4 != 0:
			_put(x, 14, soft)
		if x > 23 and x < 33 and x % 3 != 0:
			_put(x, 16, soft)
	for side in [-1, 1]:
		_put(_mx(18, side), 22, ln)   # crow's feet
		_put(_mx(18, side), 24, ln)
		_put(_mx(17, side), 23, soft)
		for x in [21, 22, 23]:      # the crease under each eye
			_put(_mx(x, side), 26, soft)
		_put(_mx(24, side), 29, ln)   # smile lines from the nose to the mouth
		_put(_mx(24, side), 30, ln)
		_put(_mx(23, side), 31, ln)
		_put(_mx(23, side), 32, soft)
		_put(_mx(22, side), 34, soft)   # a little softening at the jaw
	_put(28, 35, soft)   # the chin's crease


## His hair, in one of the styles (wei_hair). All of them sit low and close to the head.
static func _wei_hair(style: String) -> void:
	var h := col("hair")
	var hl := col("hair_l")
	var hd := col("hair_d")
	if style == "silver":   # silver, with darker roots at the part
		h = Color("#a4a4ae")
		hl = Color("#ebebf2")
		hd = Color("#62626e")
	var ht := [hd, h, h.lightened(0.05), hl]
	var tops := {}
	for y in range(4, 27):
		for x in range(14, 43):
			var dx: float = x + 0.5 - 28.0
			var nx: float = dx / 11.4
			var ny: float = (y + 0.5 - 15.5) / 10.5
			var side_back: bool = style == "back" and absf(dx) >= 9.5 and absf(dx) < 12.5 and y >= 15 and y <= 26
			if nx * nx + ny * ny > 1.0 and not side_back:
				continue
			# The hairline: where the forehead starts.
			var line: float = 12.5 + absf(dx) * 0.2
			match style:
				"side", "silver":
					line = 12.0 + (0.0 if dx > -4.0 else -0.8) + absf(dx) * 0.18
				"back":
					line = 11.2 + absf(dx) * 0.25
				"crop":   # a short ragged fringe
					line = 13.0 + (1.0 if int(x) % 3 == 0 else 0.0) + absf(dx) * 0.12
			if y >= line and absf(dx) < 9.0:
				continue
			if style == "crop" and y == 4 and int(x) % 2 == 0:
				continue   # a textured top edge
			if y > (26 if style == "back" else 22):
				continue
			var c2: Color = _tone(ht, -0.45 * nx - 0.6 * ny)
			match style:
				"side", "silver":   # combed from the part across to his right
					if x > 21 and (x - 2 * y) % 6 == 0:
						c2 = c2.lightened(0.12)
					elif x <= 21 and (x + 2 * y) % 6 == 0:
						c2 = c2.lightened(0.1)
				"back":   # combed straight back
					if int(x * 3) % 5 == 0:
						c2 = c2.lightened(0.12)
				"crop":   # choppy texture
					var k: int = (x * 7 + y * 3) % 5
					c2 = c2.lightened(0.14) if k == 0 else (c2.darkened(0.12) if k == 3 else c2)
			if absf(dx) >= 8.8 and y > 16 and style != "back":   # short at the sides, tapering to skin
				c2 = c2.lerp(col("skin_d"), clampf((y - 16) / (6.0 if style == "crop" else 8.0), 0.0, 0.65))
			_put(x, y, c2)
			if not tops.has(x):
				tops[x] = y
	# The gloss: a soft band just under the top of the head, brightest on the lit side.
	if style != "crop":
		for x in range(19, 34):
			if tops.has(x):
				var a: float = 1.0 - absf(x - 24.0) / 10.0
				_put(x, tops[x] + 1, h.lerp(hl, clampf(a, 0.2, 1.0)))
				if x > 20 and x < 28:
					_put(x, tops[x] + 2, h.lerp(hl, 0.5))
	if style in ["side", "silver"]:   # the part: a clean line on his left
		for y in range(6, 12):
			_put(21, y, (h.darkened(0.25) if style == "silver" else hd) if y < 8 else col("skin").lerp(h, 0.5))


# --- Auntie Mei: a red dress, a white silk scarf, gold and pearls --------------------------------

static func _mei(mood: String, blink: bool, open: bool) -> void:
	var dress := [col("coat_d"), col("coat"), col("coat").darkened(0.12), col("coat_l")]
	var ht := [col("hair_d"), col("hair"), col("hair").lightened(0.05), col("hair_l")]
	# Long glossy straight hair, behind everything else.
	for y in range(5, 64):
		var spread: float = 14.5 + minf(3.0, maxf(0.0, (y - 30) * 0.2))
		for x in range(int(28 - spread - 1), int(28 + spread + 2)):
			var nx: float = (x + 0.5 - 27.0) / spread
			if absf(nx) > 1.0:
				continue
			if y < 20:
				var ny: float = (y + 0.5 - 20.0) / 15.0
				if nx * nx + ny * ny > 1.0:
					continue
			if y > 42 and absf(nx) < 0.6:
				continue
			var c3: Color = _tone(ht, -0.5 * nx - 0.3)
			if (x * 5 + y / 6) % 11 == 0:
				c3 = c3.lightened(0.08)
			_put(x, y, c3)
	# A red dress, with a satin sheen.
	_blob(28, 74, 27, 30, dress, 0.3, 43, 72)
	for y in range(50, 72):
		if y % 5 == 0:
			_put(16 + (y - 50) / 5, y, col("coat_l"))   # a sheen line down the satin
	_neck()
	# A fluffy white stole draped round her shoulders: a deep, soft band of fur across both
	# shoulders and up round the back of her neck, scalloped at the edges, open at the front.
	var fur := [col("scarf_d"), col("scarf"), col("scarf").darkened(0.05), col("scarf_l")]
	for k in range(15):
		var a: float = PI * (0.02 + 0.96 * k / 14.0)
		var px: float = 28.0 - cos(a) * 19.0
		var py: float = 47.5 - sin(a) * 6.0
		if absf(px - 28.0) < 4.0:
			continue   # open at the throat
		_blob(px, py, 4.2, 3.6, fur, 0.35)
	for k in range(30):   # wisps along the top and bottom edges
		var a2: float = PI * (0.03 + 0.94 * k / 29.0)
		var ex: int = int(round(28.0 - cos(a2) * 19.0))
		if absf(ex - 28) < 5:
			continue
		var ey: int = int(round(47.5 - sin(a2) * 6.0))
		_put(ex, ey - 5 + (k % 2), col("scarf_l") if k % 3 else col("scarf"))
		_put(ex, ey + 4 - (k % 2), col("scarf") if k % 2 else col("scarf_d").lerp(col("scarf"), 0.5))
	for k in range(15):   # soft shading between the tufts
		var a3: float = PI * (0.05 + 0.92 * k / 14.0)
		var sx: int = int(round(28.0 - cos(a3) * 19.0))
		if absf(sx - 28) >= 5 and k % 2 == 0:
			_put(sx, int(round(47.5 - sin(a3) * 6.0)) + 2, col("scarf_d").lerp(col("scarf"), 0.35))
	_rect(35, 53, 3, 3, col("trim"))   # a gold brooch with a ruby
	_put(36, 54, Color("#e0283c"))
	_head(HEAD_MEI)
	# Curtain bangs parted a little left of centre, a sheen across the crown, hair framing her face.
	for y in range(7, 20):
		for x in range(16, 41):
			var nx: float = (x + 0.5 - 27.0) / 12.5
			var ny: float = (y + 0.5 - 8.5) / 9.5
			if nx * nx + ny * ny > 1.0:
				continue
			var edge: float = 11.0 + absf(x + 0.5 - 25.5) * 0.55   # the bangs part and sweep outwards
			if y > edge:
				continue
			var c4: Color = _tone(ht, -0.5 * nx - 0.4 * ny)
			if (x * 3 + y) % 7 == 0:
				c4 = c4.lightened(0.1)
			_put(x, y, c4)
	for x in range(18, 37):   # the crown's sheen
		_put(x, 8 + int(pow(absf(x - 27.0) / 4.0, 2.0) * 0.5), col("hair_l").lightened(0.15))
	_put(25, 9, col("skin_d"))   # the part
	_put(25, 10, col("skin_d"))
	for side in [-1, 1]:   # hair falling past her cheeks
		for y in range(15, 36):
			var x0: int = 28 + side * (11 if y < 28 else 12) - (2 if side < 0 else 0)
			_rect(x0, y, 3, 1, col("hair"))
			_put(x0 + (2 if side < 0 else 0), y, col("hair_l"))
	# One long lock over her right shoulder, in front.
	for y in range(34, 62):
		var x1: int = 38 + (y - 34) / 9
		_rect(x1, y, 4 - (1 if y > 54 else 0), 1, col("hair"))
		_put(x1 + 1, y, col("hair_l"))   # its sheen
	_face(mood, blink, open, true)
	for ex in [17, 39]:   # pearl drop earrings on gold
		_put(ex, 28, col("trim"))
		_put(ex, 29, Color("#f8f4ec"))
		_put(ex, 30, Color("#d8d2c6"))
	_arm(mood, dress)
	_chips(62)
	_rect(4, 60, 9, 1, col("trim"))   # a gold bracelet
	_put(6, 60, col("trim").lightened(0.5))
