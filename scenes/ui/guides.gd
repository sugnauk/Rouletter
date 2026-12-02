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
	"Uncle Wei": {"skin": "#e6b98e", "skin_l": "#f6d4ae", "skin_d": "#c08c5e", "skin_dd": "#8f6040",
		"hair": "#1e1a1e", "hair_l": "#4a4450", "hair_d": "#0c0a0c", "brow": "#181214", "iris": "#2a1c16",
		"coat": "#1f2a48", "coat_l": "#36477a", "coat_d": "#10172a", "shirt": "#f1efe9", "shirt_l": "#ffffff",
		"vest": "#7a1e2c", "vest_l": "#a8323e", "vest_d": "#4e1019", "tie": "#22305a", "pipe": "#c0303e",
		"trim": "#f2c14e", "chip": "#202026", "chip_edge": "#f4ead5", "lip": "#a8665a", "tag": "#f2c14e"},
	"Auntie Mei": {"skin": "#efc6a2", "skin_l": "#fbdfc4", "skin_d": "#c99670", "skin_dd": "#9c6a48",
		"hair": "#1e1416", "hair_l": "#4e3a3e", "hair_d": "#0c0608", "brow": "#20161a", "iris": "#2a1a14",
		"coat": "#1a181e", "coat_l": "#34303a", "coat_d": "#0c0b0f", "shirt": "#1a181e", "shirt_l": "#34303a",
		"vest": "#e9e2d4", "vest_l": "#fbf8f0", "vest_d": "#b8ae9c",
		"trim": "#f2c14e", "chip": "#c0392b", "chip_edge": "#f4ead5", "lip": "#c8283a", "tag": "#4fbf8f"},
}

static var _cache := {}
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
	var key := "%s|%s|%s|%s" % [who, mood, blink, open]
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

## Shoulders and torso in a jacket: rounded shoulders, lit from the top left, a fold or two.
static func _torso() -> void:
	var tones := [col("coat_d"), col("coat"), col("coat").darkened(0.18), col("coat_l")]
	_blob(28, 74, 27, 30, tones, 0.3, 43, 72)
	for y in range(52, 72):   # folds
		if y % 7 < 4:
			_put(13 + (y - 52) / 6, y, col("coat_d"))
			_put(42 - (y - 52) / 6, y, col("coat_d"))


static func _neck() -> void:
	_rect(23, 35, 10, 10, col("skin_d"))
	_rect(24, 35, 7, 9, col("skin"))
	_rect(23, 35, 10, 2, col("skin_dd"))   # the shadow under the jaw


static func _head() -> void:
	var tones := [col("skin_dd"), col("skin"), col("skin_d"), col("skin_l")]
	# A face: an oval that narrows to the chin.
	for y in range(9, 40):
		var ny: float = (y + 0.5 - 24.0) / 14.5
		if absf(ny) > 1.0:
			continue
		var rx: float = 10.5 * sqrt(1.0 - ny * ny) * (1.0 - (0.22 * ny * ny if ny > 0.0 else 0.0))
		for x in range(int(28 - rx) - 1, int(28 + rx) + 2):
			var nx: float = (x + 0.5 - 28.0) / maxf(1.0, rx)
			if absf(nx) > 1.0:
				continue
			_put(x, y, _tone(tones, -0.5 * nx - 0.4 * ny + 0.42))
	# Ears.
	for side in [-1, 1]:
		var ex: int = 28 + side * 11
		_blob(ex, 25, 2.2, 3.6, tones, 0.2 * -side)
		_put(ex, 25, col("skin_dd"))


## Eyes, brows, nose and mouth for a mood.
static func _face(mood: String, blink: bool, open: bool, brow_col: Color, thick: bool, lip: Color, teeth: bool) -> void:
	var wide: bool = mood == "surprised"
	# Brows.
	for side in [-1, 1]:
		var bx: int = 28 + side * 5 - 2
		var by: int = 19 - (1 if wide else 0)
		for i in range(5):
			var yy: int = by
			if mood == "no":   # knitted: inner ends down
				yy += 1 if (side == -1 and i >= 3) or (side == 1 and i <= 1) else 0
			elif i == 0 or i == 4:
				yy += 1   # a gentle arch
			_put(bx + i, yy, brow_col)
			if thick:
				_put(bx + i, yy + 1, brow_col.darkened(0.15))
	# Eyes: a lash line, the white, the iris with a glint, and a soft lower lid.
	for side in [-1, 1]:
		var ex: int = 28 + side * 5 - 2
		var ey: int = 23
		var closed: bool = blink or (mood == "wink" and side == 1)
		if closed:
			for i in range(5):
				_put(ex + i, ey + 1 + (1 if i in [0, 4] else 0) * (-1 if mood == "wink" and side == 1 else 0), INK)
			continue
		for i in range(5):
			_put(ex + i, ey - (1 if wide else 0), INK)                       # lash line
		for i in range(1, 4):
			_put(ex + i, ey + 1, EYE_W)
			_put(ex + i, ey + 2, EYE_W)
			if wide:
				_put(ex + i, ey, EYE_W)
		var ix: int = ex + (2 if side == -1 else 1)                       # the iris, 2x2, looking a touch inward
		_rect(ix, ey + 1, 2, 2, col("iris"))
		_put(ix, ey + 1, Color(1, 1, 1, 0.95))                              # the glint
		_put(ex, ey + 1, col("skin_d"))
		_put(ex + 4, ey + 1, col("skin_d"))
		for i in range(1, 4):
			_put(ex + i, ey + 3, col("skin_d"))                                # the lower lid's shadow
	# Nose: a shaded side, a lit tip, two nostrils.
	for y in range(24, 30):
		_put(29, y, col("skin_d"))
	_put(28, 29, col("skin_l"))
	_put(27, 30, col("skin_dd"))
	_put(30, 30, col("skin_dd"))
	_put(28, 30, col("skin_d"))
	# Mouth.
	var my := 33
	if wide:
		_rect(26, my - 1, 4, 4, INK)
		_rect(27, my, 2, 2, Color("#7a2a2a"))
	elif open:
		_rect(24, my, 8, 3, INK)
		_rect(25, my + 1, 6, 2, Color("#7a2a2a"))
		if teeth:
			_rect(25, my, 6, 1, EYE_W)
		_rect(25, my - 1, 6, 1, lip)
		_rect(25, my + 3, 6, 1, lip.lightened(0.15))
	elif mood == "no":
		_rect(24, my, 8, 1, lip.darkened(0.25))
		_rect(25, my + 1, 6, 1, lip)
	else:   # a smile, corners up
		_put(23, my - 1, lip.darkened(0.3))
		_rect(24, my, 8, 1, lip.darkened(0.3))
		_put(32, my - 1, lip.darkened(0.3))
		if teeth:
			_rect(25, my + 1, 6, 1, EYE_W)
		_rect(25, my + 1 + (1 if teeth else 0), 6, 1, lip)
	# Cheeks: a warm flush.
	for side in [-1, 1]:
		_put(28 + side * 7, 29, col("skin").lerp(Color("#e07a6a"), 0.35))
		_put(28 + side * 7 - side, 29, col("skin").lerp(Color("#e07a6a"), 0.2))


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


# --- Uncle Wei: a navy suit with red piping, a burgundy waistcoat, a tie, a styled black quiff ---

static func _wei(mood: String, blink: bool, open: bool) -> void:
	var sleeve := [col("coat_d"), col("coat"), col("coat").darkened(0.15), col("coat_l")]
	_torso()
	# Between the lapels: the burgundy waistcoat, the white shirt and collar, a navy tie.
	for y in range(43, 72):
		var hw: int = 4 + (y - 43) / 6
		for x in range(28 - hw, 28 + hw):
			var vx: float = (x + 0.5 - 28.0) / maxf(1.0, hw)
			_put(x, y, col("vest_l") if vx < -0.45 else (col("vest_d") if vx > 0.45 else col("vest")))
	for y in range(43, 56):   # the shirt front in the waistcoat's V
		var sw: int = maxi(0, 4 - (y - 43) / 3)
		_rect(28 - sw, y, sw * 2, 1, col("shirt"))
	for y in range(44, 58):   # the tie
		var tw: int = 1 if y < 46 else 2
		_rect(28 - tw, y, tw * 2, 1, col("tie") if y % 4 else col("tie").lightened(0.2))
	_rect(26, 43, 5, 2, col("tie").darkened(0.2))   # the knot
	for k in [[21, 42], [22, 43], [23, 44], [34, 42], [33, 43], [32, 44]]:   # collar points
		_put(k[0], k[1], col("shirt_l"))
	for y in [50, 54, 58, 62]:   # waistcoat buttons
		_put(27, y, col("trim").darkened(0.2))
	for y in range(43, 72):   # lapels with red piping
		var hw2: int = 4 + (y - 43) / 6
		_put(28 - hw2 - 1, y, col("pipe"))
		_put(28 - hw2 - 2, y, col("coat_l"))
		_put(28 + hw2, y, col("pipe").darkened(0.25))
		_put(28 + hw2 + 1, y, col("coat_d"))
	_rect(37, 55, 4, 2, col("pipe"))   # a red pocket square
	_put(38, 54, col("pipe").lightened(0.2))
	_rect(17, 52, 2, 2, col("trim"))  # a gold lapel pin
	_neck()
	_head()
	# A styled black quiff: swept up and back at the front, short at the sides, a glossy highlight.
	var ht := [col("hair_d"), col("hair"), col("hair").lightened(0.05), col("hair_l")]
	for y in range(3, 21):
		for x in range(15, 42):
			var nx: float = (x + 0.5 - 28.5) / 13.0
			var ny: float = (y + 0.5 - 17.0) / 12.5
			var quiff: bool = y < 9 and x >= 19 and x <= 33 and (x - 19) * 0.55 + (9 - y) * 1.0 < 9.0
			if nx * nx + ny * ny > 1.0 and not quiff:
				continue
			if y > 12 and absf(nx) < 0.7 - (y - 12) * 0.03:   # the hairline
				continue
			var c2: Color = _tone(ht, -0.55 * nx - 0.7 * ny)
			if (x - 2 * y) % 5 == 0 and y < 14:
				c2 = c2.lightened(0.14)   # combed strands sweeping back
			_put(x, y, c2)
	for x in range(20, 30):   # the gloss along the quiff
		_put(x, 6 + absi(x - 24) / 3, col("hair_l").lightened(0.2))
	for side in [-1, 1]:   # neat short sides
		_rect(28 + side * 10 - (1 if side < 0 else 0), 15, 2, 6, col("hair").lightened(0.06))
	_face(mood, blink, open, col("brow"), true, col("lip"), true)
	_arm(mood, sleeve)
	_chips(62)
	_rect(4, 60, 9, 1, Color("#d8dde4"))   # a steel watch at his wrist
	_put(12, 60, Color("#ffffff"))


# --- Auntie Mei: long straight dark hair, a black shirt, a cream waistcoat, red lips -----------

static func _mei(mood: String, blink: bool, open: bool) -> void:
	var sleeve := [col("coat_d"), col("coat"), col("coat").darkened(0.1), col("coat_l")]
	var ht := [col("hair_d"), col("hair"), col("hair").lightened(0.05), col("hair_l")]
	# Long straight hair, down past her shoulders (behind everything else).
	for y in range(5, 66):
		var spread: float = 15.0 + minf(3.0, maxf(0.0, (y - 30) * 0.2))
		for x in range(int(28 - spread - 1), int(28 + spread + 2)):
			var nx: float = (x + 0.5 - 28.0) / spread
			if absf(nx) > 1.0:
				continue
			if y < 20:
				var ny: float = (y + 0.5 - 20.0) / 15.0
				if nx * nx + ny * ny > 1.0:
					continue
			if y > 44 and absf(nx) < 0.62:
				continue
			var c3: Color = _tone(ht, -0.5 * nx - 0.3)
			if (x * 5 + y / 6) % 11 == 0:
				c3 = c3.lightened(0.08)   # long straight strands
			_put(x, y, c3)
	_torso()
	# A black collared shirt under a cream waistcoat, two buttons.
	for y in range(43, 72):
		var vw: int = maxi(1, 4 - (y - 43) / 4)
		for x in range(2, 54):
			var nx2: float = (x + 0.5 - 28.0) / 26.0
			var ny2: float = (y + 0.5 - 74.0) / 30.0
			if nx2 * nx2 + ny2 * ny2 > 1.0:
				continue
			if absf(x + 0.5 - 28.0) < vw:
				continue   # the shirt shows down the middle
			if absf(x + 0.5 - 28.0) > 12.0 + (y - 43) * 0.12:
				continue   # the shoulders and sleeves stay black
			var vest := [col("vest_d"), col("vest"), col("vest").darkened(0.08), col("vest_l")]
			_put(x, y, _tone(vest, -0.55 * nx2 - 0.4 * ny2 + 0.3))
	for k in [[22, 43], [23, 44], [24, 45], [33, 43], [32, 44], [31, 45]]:   # the shirt's collar points
		_put(k[0], k[1], col("shirt_l"))
	for y in [58, 64]:
		_put(28 - (3 + (y - 43) / 2) - 2, y, col("vest_d"))   # buttons
	_neck()
	_head()
	# A side-swept fringe and hair framing the face.
	for y in range(8, 18):
		for x in range(17, 40):
			var nx: float = (x + 0.5 - 25.0) / 12.5
			var ny: float = (y + 0.5 - 8.0) / 9.5
			if nx * nx + ny * ny > 1.0 or (x > 31 and y > 12):
				continue
			var c4: Color = _tone(ht, -0.5 * nx - 0.4 * ny)
			if (x + 2 * y) % 5 == 0:
				c4 = c4.lightened(0.14)
			_put(x, y, c4)
	for side in [-1, 1]:
		for y in range(16, 40):
			_rect(28 + side * 11 - (2 if side < 0 else 0), y, 3, 1, col("hair") if y % 6 else col("hair_l"))
	_face(mood, blink, open, col("brow"), false, col("lip"), false)
	if not blink:   # eyeliner: a little wing at the outer corners
		_put(19, 22, INK)
		if mood != "wink":
			_put(37, 22, INK)
	for ex in [17, 39]:   # small gold earrings
		_put(ex, 28, col("trim"))
		_put(ex, 29, col("trim").lightened(0.3))
	_arm(mood, sleeve)
	_chips(62)
	_rect(4, 60, 9, 1, col("trim"))   # a gold bracelet
	_put(6, 60, col("trim").lightened(0.5))
