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
	if LOOKS.has(who):
		return Color(LOOKS[who].tag)
	return Color(recipe(who).bg).lightened(0.45)


static func is_guide(who: String) -> bool:
	return who in [WEI, MEI, BOTH]


## Everyone else's look (suit, shirt, skin, hair, hat, extras, face), from the cast list.
## The pitch of a speaker's talking blips: Wei low, Mei high, everyone else somewhere their own.
static func voice(who: String) -> float:
	if who == WEI or who == BOTH:
		return 1.45
	if who == MEI:
		return 1.75
	return 1.15 + float(absi(hash(who)) % 9) * 0.08


static func recipe(who: String) -> Dictionary:
	var pt = load("res://scenes/ui/portraits.gd")
	return pt.CAST.get(who, pt._fallback(who))


## Off with Options > Room motion OFF: figures blink and talk but hold still.
static var lively := true
const NECK := 40          ## the row the head ends at: it moves on its own above this
const REACT := 0.75       ## how long a reaction lasts (s)
## A change of mood plays a reaction: a start, a shake of the head, a nod.
const MOOD_ACT := {"surprised": "jolt", "angry": "shake", "sad": "slump", "wink": "nod", "point": "lean"}
static var _seen := {}    ## who, on which canvas -> {mood, act, at (s), t}


## Play `act` now for `who`, wherever `ci` draws them: "jolt", "shake", "nod", "lean", "slump" or "cheer".
static func react(ci: CanvasItem, who: String, act: String) -> void:
	var k := "%s|%d" % [who, ci.get_instance_id()]
	var m: Dictionary = _seen.get(k, {"mood": ""})
	_seen[k] = {"mood": m.mood, "act": act, "at": Time.get_ticks_msec() / 1000.0}


## Where the head and the body are for a moment of a reaction, in the figure's own pixels:
## {head: Vector2, body: Vector2, squash (1 = none)}. `k` runs 0..1 and ends at rest.
static func pose(act: String, k: float) -> Dictionary:
	var out := {"head": Vector2.ZERO, "body": Vector2.ZERO, "squash": 1.0}
	if k < 0.0 or k >= 1.0:
		return out
	var fade: float = 1.0 - k
	match act:
		"jolt":   # up off their heels, the head a beat ahead
			var up: float = sin(minf(1.0, k * 2.2) * PI)
			out.body = Vector2(0, -3.0 * up)
			out.head = Vector2(0, -2.0 * up)
			out.squash = 1.0 + 0.05 * up
		"shake":
			out.head = Vector2(2.4 * sin(k * TAU * 2.5) * fade, 1.0 * fade)
		"nod":
			out.head = Vector2(0, 2.4 * absf(sin(k * TAU)) * fade)
		"lean":
			var l: float = sin(k * PI)
			out.body = Vector2(2.0 * l, 0)
			out.head = Vector2(1.6 * l, 1.0 * l)
		"slump":
			var d: float = sin(k * PI)
			out.head = Vector2(0, 3.2 * d)
			out.squash = 1.0 - 0.05 * d
		"cheer":   # two hops, landing with a squash
			var h: float = absf(sin(k * TAU)) * (1.0 - 0.5 * k)
			out.body = Vector2(0, -6.0 * h)
			out.head = Vector2(0, -1.5 * h)
			out.squash = 0.94 + 0.1 * h
	return out


## Draw `who` with the bottom of the grid at `foot`, centred on x. The head rides on the body: it
## trails the breathing, nods along with speech, turns towards `look` (-1..1 each way) and reacts
## when the mood changes.
static func draw(ci: CanvasItem, who: String, foot: Vector2, u: float, mood: String = "smile", t: float = 0.0, talking: bool = false, flip: bool = false, look: Vector2 = Vector2.ZERO) -> void:
	var s: float = u * 52.0 / H   # the same height the old 40x52 figures stood
	var phase: float = 1.7 if who == MEI else float(hash(who) % 37) / 10.0
	var blink: bool = fmod(t + phase, 3.7) < 0.12
	var open: bool = talking and fmod(t * 9.0, 2.0) < 1.0
	var now: float = Time.get_ticks_msec() / 1000.0
	var key := "%s|%d" % [who, ci.get_instance_id()]
	var m: Dictionary = _seen.get(key, {})
	if m.is_empty() or m.mood != mood:
		if _seen.size() > 200:   # (canvases come and go)
			_seen.clear()
		m = {"mood": mood, "act": str(MOOD_ACT.get(mood, "nod")) if m.get("mood", "") != "" else "", "at": now}
		_seen[key] = m
	var ps: Dictionary = pose(m.act, (now - m.at) / REACT if m.act != "" else -1.0) if lively else pose("", -1.0)
	var breath: float = sin(t * 2.2 + phase * 0.8)
	var head: Vector2 = ps.head
	var body: Vector2 = ps.body
	var squash: float = ps.squash
	if lively:
		squash += 0.008 * breath
		head += Vector2(0.9 * sin(t * 0.53 + phase * 2.0), 0.5 * sin(t * 2.2 + phase * 0.8 - 0.9))   # an idle drift; the head trails the breath
		head += Vector2(2.6 * look.x, 1.4 * look.y)
		body.x += 0.8 * look.x
		if talking:   # they talk with their whole head
			head += Vector2(0.7 * sin(t * 3.1 + phase), -1.1 * absf(sin(t * 5.2 + phase)))
	if not is_guide(who) and "twins" in recipe(who).get("extras", []):   # The Twins: her sister stands just behind
		var tb: Texture2D = texture(who, mood, fmod(t + 2.1, 3.7) < 0.12, false, 1)
		_figure(ci, tb, foot + Vector2((-14.0 if not flip else 14.0) * s, -2.0 * s), s * 0.94, flip, Vector2(-head.x * 0.6, head.y), body * 0.7, squash)
	_figure(ci, texture(who, mood, blink, open), foot, s, flip, head, body, squash)


## A painted figure in two pieces: the body (stretched from the feet by `squash`), then the head
## over it, moved by `head`. The neck is in both, so no gap opens between them.
static func _figure(ci: CanvasItem, tex: Texture2D, foot: Vector2, s: float, flip: bool, head: Vector2, body: Vector2, squash: float) -> void:
	var w: float = W * s
	if flip:
		head.x = -head.x
		body.x = -body.x
	var at: Vector2 = (foot + body * s).round()
	var x: float = round(at.x - w / 2.0)
	var top: float = NECK - 4.0   # the body starts up inside the neck
	var bh: float = (H - top) * s * squash
	var neck_y: float = at.y - (H - NECK) * s * squash
	var hs: Vector2 = (head * s).round()
	var fx: float = -1.0 if flip else 1.0
	ci.draw_set_transform(Vector2(x + (w if flip else 0.0), at.y), 0.0, Vector2(fx, 1.0))
	ci.draw_texture_rect_region(tex, Rect2(0, -bh, w, bh), Rect2(0, top, W, H - top))
	ci.draw_set_transform(Vector2(x + (w if flip else 0.0) + hs.x, round(neck_y) + hs.y), 0.0, Vector2(fx, 1.0))
	ci.draw_texture_rect_region(tex, Rect2(0, -NECK * s, w, NECK * s), Rect2(0, 0, W, NECK))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## One pose, painted once and kept.
static func texture(who: String, mood: String, blink: bool, open: bool, variant: int = 0) -> Texture2D:
	var key := "%s|%s|%s|%s|%s|%d" % [who, mood, blink, open, wei_hair if who == WEI else "", variant]
	if _cache.has(key):
		return _cache[key]
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if who == MEI:
		L = LOOKS[MEI]
		_mei(mood, blink, open)
	elif who == WEI or who == BOTH:
		L = LOOKS[WEI]
		_wei(mood, blink, open)
	else:
		var d: Dictionary = recipe(who).duplicate()
		if variant == 1:
			d.hair = d.get("hair2", "#1a1010")
		L = _looks(d)
		_cast(d, mood, blink, open)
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


# --- The rest of the cast: the same figure, dressed from a recipe ------------------------------
# Everyone but the guides is a recipe in portraits.gd (CAST): suit, shirt, skin, hair and style,
# hat, extras and a face (warm | sly | stern | bored | grin). The painter below dresses the guides'
# figure (head, neck, torso, arm, the same lighting and outline) in it, so the whole cast matches.

const SKINS := ["#f1c27d", "#e0ac69", "#c68642", "#8d5524", "#ffdbac"]


## A recipe's palette, in the same keys the guides use.
static func _looks(d: Dictionary) -> Dictionary:
	var sk := Color(SKINS[clampi(int(d.get("skin", 0)), 0, SKINS.size() - 1)])
	var hr := Color(d.get("hair", "#20140c"))
	var suit := Color(d.get("suit", "#202028"))
	var shirt := Color(d.get("shirt", "#f4ead5"))
	var ex: Array = d.get("extras", [])
	var pretty: bool = "lips" in ex
	var light_hair: bool = hr.get_luminance() > 0.55
	return {"skin": sk, "skin_l": sk.lightened(0.2), "skin_d": sk.darkened(0.16), "skin_dd": sk.darkened(0.36),
		"hair": hr, "hair_l": hr.lightened(0.32) if not light_hair else hr.lightened(0.55), "hair_d": hr.darkened(0.42),
		"brow": hr.darkened(0.35) if not light_hair else hr.darkened(0.45), "iris": Color("#2c1d16"),
		"coat": suit, "coat_l": suit.lightened(0.24), "coat_d": suit.darkened(0.5),
		"shirt": shirt, "shirt_l": shirt.lightened(0.3),
		"lapel": suit.darkened(0.32), "lapel_l": suit.lightened(0.08),
		"trim": Color("#f2c14e"), "chip": Color(d.get("hat_col", "#c0392b")) if d.has("hat_col") else Color("#c0392b"),
		"chip_edge": Color("#f4ead5"), "lip": Color("#c4202f") if pretty else sk.darkened(0.32),
		"tag": Color(d.get("bg", "#202028")).lightened(0.45),
		"acc": Color(d.get("hat_col", "#7a1a24")) if d.has("hat_col") else suit.lightened(0.35).lerp(Color("#8a1a24"), 0.6)}


## How a recipe's face reads when the line gives no mood: grin and warm smile, stern and bored
## don't. (Moods from a line, like point or surprised, still win.)
static func _cast_mood(d: Dictionary, mood: String) -> String:
	if mood in ["", "talk", "smile"]:
		return "smile" if d.get("face", "") in ["warm", "grin", "sly"] else "talk"
	return mood


static func _cast(d: Dictionary, mood: String, blink: bool, open: bool) -> void:
	var ex: Array = d.get("extras", [])
	var pretty: bool = "lips" in ex
	var style: String = d.get("hair_style", "")
	var hat: String = d.get("hat", "")
	var face: String = d.get("face", "")
	var m: String = _cast_mood(d, mood)
	var sleeve := [col("coat_d"), col("coat"), col("coat").darkened(0.15), col("coat_l")]
	# 1. Long hair falls behind everything.
	if style in ["long", "waves", "big", "bob", "curls"]:
		_hair_back(style)
	# 2. The body: shoulders, the shirt between the lapels, the neckwear.
	_torso(43 if pretty else 40)
	_dress(d, ex, pretty)
	_neck()
	_collar_points(d, ex, pretty)
	if "collar" in ex:   # a turned-up collar round the neck
		for y in range(35, 43):
			var w2: int = 2 + (y - 35) / 3
			_rect(28 - 6 - w2, y, w2, 1, col("coat_l") if y < 38 else col("coat"))
			_rect(28 + 6, y, w2, 1, col("coat_d").lerp(col("coat"), 0.5))
	_neckwear(ex)
	# 3. The head and the hair on top.
	_head(HEAD_MEI if pretty else HEAD_WEI)
	if not pretty:
		for y in range(28, 36):   # a jaw line on the shaded side
			_put(int(28 + _hw(HEAD_WEI, y + 0.5)) - 2, y, col("skin_dd"))
	_hair_front(style, hat, pretty)
	# 4. The face for the mood, then the recipe's own expression.
	_face(m, blink, open, pretty)
	_cast_face(face, m, blink, open, pretty)
	if not pretty and (style in ["bald", "thin"] or Color(L.hair).get_luminance() > 0.6):
		_age_lines()
	_face_extras(ex, open)
	_hat(hat, d)
	# 5. The arm and what's in the hand.
	_arm(m, sleeve)
	if "armband" in ex:   # a sleeve garter on the right arm
		_rect(42, 60, 10, 2, col("trim").darkened(0.15))
		_rect(42, 60, 10, 1, col("trim"))
	if "juggle" in ex:
		for i in range(3):   # three balls in the air over the left hand
			var bc: Color = [Color("#e8483c"), Color("#f2c14e"), Color("#4fa3e8")][i]
			_blob(5 + i * 4, 42 - (i % 2) * 6, 2.2, 2.2, [bc.darkened(0.4), bc, bc.darkened(0.15), bc.lightened(0.4)])
		_blob(8, 64, 4.5, 3, [col("skin_dd"), col("skin"), col("skin_d"), col("skin_l")], 0.2)
	elif "wrench" in ex:
		_rect(5, 48, 2, 14, Color("#8a8f98"))
		_rect(5, 48, 1, 14, Color("#c8ccd4"))
		_rect(3, 45, 6, 3, Color("#8a8f98"))
		_put(5, 45, Color(0, 0, 0, 0))
		_put(5, 46, Color(0, 0, 0, 0))
		_blob(6, 62, 4.5, 3, [col("skin_dd"), col("skin"), col("skin_d"), col("skin_l")], 0.2)
	else:
		_chips(62)
	if pretty:
		_rect(4, 60, 9, 1, col("trim"))   # a bracelet
	if "grease" in ex:
		_put(20, 31, Color("#3a3028"))
		_put(21, 32, Color("#3a3028"))
		_put(46, 56, Color("#2a2420"))


## The shirt and jacket front: lapels and a shirt, a waistcoat, a cardigan's knit, a dress's
## neckline, pinstripes.
static func _dress(d: Dictionary, ex: Array, pretty: bool) -> void:
	var dress_like: bool = Color(d.get("shirt", "#fff")) == Color(d.get("suit", "#000"))
	if "pinstripe" in ex:
		for x in range(4, 54, 4):
			for y in range(44, 72):
				if _pix(x, y).a > 0.5 and y % 3 != 0:
					_put(x, y, col("coat_l").lerp(col("coat"), 0.45))
	if pretty and dress_like:   # a dress: a soft scooped neckline, no shirt
		for y in range(41, 48):
			var hw: int = 6 - (y - 41) * 6 / 7
			if hw > 0:
				_rect(28 - hw, y, hw * 2, 1, col("skin") if y < 46 else col("skin_d"))
		for y in range(46, 72):
			if y % 6 == 0:
				_put(17 + (y - 46) / 6, y, col("coat_l"))   # a satin sheen
		return
	var top: int = 43 if pretty else 41
	# The shirt in a V between the lapels.
	for y in range(top, 72):
		var hw: int = 4 + (y - top) / 6
		for x in range(28 - hw, 28 + hw):
			var vx: float = (x + 0.5 - 28.0) / maxf(1.0, hw)
			_put(x, y, col("shirt_l") if vx < -0.35 else (col("shirt").darkened(0.1) if vx > 0.5 else col("shirt")))
	if "vest" in ex:   # a waistcoat over the shirt, with gold buttons
		var vest: Color = col("coat").darkened(0.25) if col("coat").get_luminance() > 0.15 else Color("#5a1a24")
		for y in range(48, 72):
			var hw3: int = 4 + (y - top) / 6
			_rect(28 - hw3, y, hw3 - 1, 1, vest)
			_rect(29, y, hw3 - 1, 1, vest.darkened(0.15))
		for by in [52, 57, 62, 67]:
			_put(28, by, col("trim"))
	if "cardigan" in ex:   # knit: a ribbed texture, buttons, no lapels
		for y in range(44, 72):
			for x in range(2, 54):
				if _pix(x, y).a > 0.5 and absf(x - 28) > 4 + (y - top) / 6 and (x + y) % 3 == 0:
					_put(x, y, col("coat_l").lerp(col("coat"), 0.5))
		for by in [50, 56, 62, 68]:
			_put(28 - 4 - (by - top) / 6, by, Color("#d8c8a0"))
		return
	var lapels: bool = "lapels" in ex or ("tie" in ex or "bowtie" in ex)
	if lapels:
		for y in range(top, 72):
			var hw2: int = 4 + (y - top) / 6
			_rect(28 - hw2 - 3, y, 3, 1, col("lapel"))
			_put(28 - hw2 - 2, y, col("lapel_l"))
			_rect(28 + hw2, y, 3, 1, col("lapel"))
			_put(28 + hw2, y, col("lapel_l").darkened(0.3))
		_rect(38, 55, 4, 2, col("shirt_l"))   # a pocket square


## The shirt's collar points, over the neck's base (after `_neck`, as on Uncle Wei).
static func _collar_points(d: Dictionary, ex: Array, pretty: bool) -> void:
	if (pretty and Color(d.get("shirt", "#fff")) == Color(d.get("suit", "#000"))) or "cardigan" in ex or "collar" in ex:
		return
	for y in range(37, 43):
		var spread: int = (y - 37) / 2
		_rect(22 - spread, y, 3, 1, col("shirt_l"))
		_rect(32 + spread, y, 3, 1, col("shirt").darkened(0.08))
	if "tie" in ex or "bowtie" in ex:   # buttoned up: the shirt closes over the throat
		for y in range(39, 47):
			var hw: int = 3 + (y - 39) / 3
			for x in range(28 - hw, 28 + hw):
				_put(x, y, col("shirt_l") if x < 27 else (col("shirt").darkened(0.1) if x > 29 else col("shirt")))
		_rect(25, 39, 6, 1, col("shirt").darkened(0.2))   # the collar's fold line


## Ties, bow ties, pearls, a gold chain, a badge, braid.
static func _neckwear(ex: Array) -> void:
	var acc: Color = Color(L.acc)
	if "tie" in ex or "loose_tie" in ex:
		var loose: bool = "loose_tie" in ex
		var kx: int = 28 + (1 if loose else 0)
		var ky: int = 44 if loose else 41
		_rect(kx - 2, ky, 4, 3, acc)   # the knot
		_put(kx - 2, ky, acc.lightened(0.3))
		for y in range(ky + 3, 64):
			var w: int = 3 if y < 60 else 2
			var x0: int = kx - 1 + ((y - ky) / 8 if loose else 0)
			_rect(x0, y, w, 1, acc if y % 4 else acc.darkened(0.2))
			_put(x0, y, acc.lightened(0.2))
		if loose:   # the collar's open
			_put(27, 41, col("skin_d"))
			_put(28, 42, col("skin_d"))
	if "bowtie" in ex:
		var bc: Color = Color("#1a1a22") if col("shirt").get_luminance() > 0.4 else Color("#b8202e")
		_rect(23, 40, 4, 4, bc)
		_rect(29, 40, 4, 4, bc)
		_rect(27, 41, 2, 2, bc.lightened(0.25))
		_put(23, 40, bc.lightened(0.35))
		_put(29, 40, bc.lightened(0.35))
	if "pearls" in ex:
		for i in range(11):
			var a: float = PI * (0.15 + 0.7 * i / 10.0)
			var px: int = int(round(28.0 - cos(a) * 7.0))
			var py: int = int(round(41.0 + sin(a) * 4.0))
			_put(px, py, Color("#f8f4ec"))
			_put(px, py + 1, Color("#cfc8bc"))
	if "chain" in ex:   # a gold chain across the chest
		for i in range(14):
			var a2: float = PI * (0.1 + 0.8 * i / 13.0)
			_put(int(round(28.0 - cos(a2) * 9.0)), int(round(47.0 + sin(a2) * 6.0)), col("trim") if i % 2 else col("trim").darkened(0.3))
	if "badge" in ex:   # a gold star on the chest
		for p in [Vector2i(17, 54), Vector2i(16, 55), Vector2i(17, 55), Vector2i(18, 55), Vector2i(17, 56), Vector2i(15, 55), Vector2i(19, 55), Vector2i(16, 57), Vector2i(18, 57)]:
			_put(p.x, p.y, col("trim"))
		_put(17, 55, col("trim").lightened(0.5))
	if "braid" in ex:   # gold epaulettes and frogging
		for side in [-1, 1]:
			_rect(28 + side * 18 - 3, 43, 7, 2, col("trim"))
			_rect(28 + side * 18 - 3, 45, 7, 1, col("trim").darkened(0.3))
		for y in [50, 55, 60, 65]:
			_rect(18, y, 6, 1, col("trim"))
			_rect(32, y, 6, 1, col("trim"))


## Hair behind the head: long, waves, big, a bob, curls.
static func _hair_back(style: String) -> void:
	var ht := [col("hair_d"), col("hair"), col("hair").lightened(0.05), col("hair_l")]
	var bottom: int = {"long": 62, "waves": 52, "big": 41, "bob": 37, "curls": 40}[style]
	var wide: float = {"long": 14.5, "waves": 15.5, "big": 16.5, "bob": 13.5, "curls": 16.0}[style]
	for y in range(3, bottom):
		var spread: float = wide + (minf(3.0, maxf(0.0, (y - 30) * 0.2)) if style == "long" else 0.0)
		if style == "waves":
			spread += sin(y * 0.6) * 1.2
		if style in ["big", "curls", "bob"] and y > bottom - 6:   # rounded off at the bottom
			spread -= pow((y - (bottom - 6)) / 6.0, 2.0) * 5.0
		for x in range(int(28 - spread - 1), int(28 + spread + 2)):
			var nx: float = (x + 0.5 - 27.5) / spread
			if absf(nx) > 1.0:
				continue
			if y < 20:
				var ny: float = (y + 0.5 - 18.0) / (15.0 if style != "big" else 16.0)
				if nx * nx + ny * ny > 1.0:
					continue
			if y > 40 and absf(nx) < 0.6:
				continue
			var c3: Color = _tone(ht, -0.5 * nx - 0.3)
			if style == "curls" and (x * 3 + y * 5) % 7 == 0:
				c3 = c3.lightened(0.18)
			elif (x * 5 + y / 6) % 11 == 0:
				c3 = c3.lightened(0.08)
			_put(x, y, c3)


## Hair on top of the head for a style (under a hat it's kept short).
static func _hair_front(style: String, hat: String, pretty: bool) -> void:
	if hat != "" and style in ["", "short", "slick", "thin"]:
		_wei_hair("crop")
		return
	match style:
		"slick":
			_wei_hair("back")
		"short", "":
			_wei_hair("crop")
		"thin":   # receding: a high, shiny forehead, a few strands combed across the crown
			_wei_hair("side")
			var sk := [col("skin_dd"), col("skin"), col("skin_d"), col("skin_l")]
			for y in range(5, 14):
				for x in range(19, 38):
					var nx: float = (x + 0.5 - 28.0) / 9.0
					if absf(nx) > 1.0 - (13 - y) * 0.03 or _pix(x, y).a < 0.5:
						continue
					_put(x, y, _tone(sk, -0.5 * nx - 0.4 * (y - 9) / 5.0 + 0.3))
			for i in range(3):   # the comb-over
				for x in range(20, 35):
					var yy: int = 7 + i * 2 + (x - 20) / 6
					if _pix(x, yy).a > 0.5:
						_put(x, yy, col("hair") if x % 4 else col("hair_l"))
			_put(25, 8, Color(1, 1, 1, 0.7))
		"bald":   # a shining dome, a horseshoe of hair round the sides
			for y in range(16, 25):
				for x in [16, 17, 18, 38, 39, 40]:
					if _pix(x, y).a > 0.5 or y > 17:
						_put(x, y, col("hair") if (x + y) % 3 else col("hair_l"))
			_put(23, 9, Color(1, 1, 1, 0.9))
			_put(24, 9, col("skin_l").lightened(0.3))
			_put(24, 10, col("skin_l"))
		_:   # long, waves, big, bob, curls: a fringe on the forehead
			var ht := [col("hair_d"), col("hair"), col("hair").lightened(0.05), col("hair_l")]
			for y in range(5, 20):
				for x in range(15, 42):
					var nx: float = (x + 0.5 - 27.5) / (13.5 if style in ["big", "curls"] else 12.5)
					var ny: float = (y + 0.5 - 9.0) / 9.5
					if nx * nx + ny * ny > 1.0:
						continue
					var edge: float = (13.0 if style == "bob" else 11.0) + absf(x + 0.5 - 25.5) * (0.15 if style == "bob" else 0.55)
					if y > edge:
						continue
					var c4: Color = _tone(ht, -0.5 * nx - 0.4 * ny)
					if (x * 3 + y) % 7 == 0:
						c4 = c4.lightened(0.1)
					_put(x, y, c4)
			for side in [-1, 1]:   # hair past the cheeks
				for y in range(15, 34 if style != "bob" else 36):
					var x0: int = 28 + side * (11 if y < 28 else 12) - (2 if side < 0 else 0)
					_rect(x0, y, 3, 1, col("hair"))
					_put(x0 + (2 if side < 0 else 0), y, col("hair_l"))


## The recipe's expression on top of the mood's face: a sly raised brow, stern knitted brows,
## bored heavy lids, a toothy grin.
static func _cast_face(face: String, mood: String, blink: bool, open: bool, pretty: bool) -> void:
	if mood in ["surprised", "wink"]:
		return
	var brow: Color = col("brow")
	match face:
		"sly":
			for i in range(6):   # his right brow up a pixel
				_put(_mx(19 + i, 1), 18 - (1 if i in [2, 3] else 0), brow)
				_put(_mx(19 + i, 1), 19 + (1 if pretty else 0), col("skin"))
		"stern":
			for side in [-1, 1]:   # the inner ends pulled down
				_put(_mx(24, side), 20, brow)
				_put(_mx(23, side), 20, brow)
		"bored":
			if not blink:
				for side in [-1, 1]:   # heavy lids over the top of each eye
					for i in range(1, 5):
						_put(_mx(20 + i, side), 22, col("skin_d"))
						_put(_mx(20 + i, side), 23, col("skin_d").lerp(EYE_W, 0.3) if i < 4 else col("skin_d"))
	if face == "grin" and not open:   # a wide toothy grin
		_rect(24, 32, 9, 1, INK)
		_rect(25, 33, 7, 1, EYE_W)
		_rect(25, 34, 7, 1, INK)
		_put(23, 31, col("lip").darkened(0.3))
		_put(33, 31, col("lip").darkened(0.3))
	elif face in ["stern", "bored"] and not open and mood != "no":   # a flat line
		_rect(25, 32, 7, 1, col("lip").darkened(0.35))
		_rect(25, 31, 7, 1, col("skin"))
		_put(24, 31, col("skin"))
		_put(32, 31, col("skin"))
		_put(31, 31, col("skin"))


## Glasses, shades, a loupe, moustaches and beards, stubble, a scar, earrings, a cigar, a toothpick, a visor.
static func _face_extras(ex: Array, open: bool) -> void:
	var h := col("hair")
	if "stubble" in ex or "beard" in ex:
		for y in range(29, 38):
			for x in range(19, 38):
				var hw: float = _hw(HEAD_WEI, y + 0.5)
				if absf(x + 0.5 - 28.0) > hw or _pix(x, y).a < 0.5:
					continue
				if y >= 31 and y <= 34 and x >= 24 and x <= 32:
					continue   # round the mouth
				if "beard" in ex:
					_put(x, y, h if (x + y) % 3 else col("hair_l"))
				elif (x * 7 + y * 3) % 4 == 0 and absf(x + 0.5 - 28.0) > hw - 6.0:
					_put(x, y, col("skin_d").lerp(h, 0.45))
	if "moustache" in ex:
		_rect(24, 30, 9, 2, h)
		_rect(25, 30, 7, 1, col("hair_l"))
		_put(23, 31, h)
		_put(33, 31, h)
		_put(22, 32, h)
		_put(34, 32, h)
	if "scar" in ex:
		for i in range(6):
			_put(33 + i / 2, 21 + i, Color("#b0625a"))
	if "glasses" in ex:
		for side in [-1, 1]:
			var x0: int = _mx(19, side) if side < 0 else _mx(25, side)
			_rect(x0, 21, 7, 1, INK)
			_rect(x0, 26, 7, 1, INK)
			_rect(x0, 21, 1, 6, INK)
			_rect(x0 + 6, 21, 1, 6, INK)
			_put(x0 + 1, 22, Color(1, 1, 1, 0.55))
		_rect(26, 22, 4, 1, INK)
	if "shades" in ex:
		for side in [-1, 1]:
			var x1: int = _mx(19, side) if side < 0 else _mx(25, side)
			_rect(x1, 21, 7, 5, Color("#0a0a10"))
			_rect(x1, 21, 7, 1, Color("#2a2a34"))
			_put(x1 + 1, 22, Color("#8aa0c8"))
			_put(x1 + 2, 22, Color("#5a6a8a"))
		_rect(26, 22, 4, 1, Color("#0a0a10"))
	if "loupe" in ex:   # a jeweller's loupe over his left eye
		_blob(_mx(22, 1), 23.5, 3.5, 3.5, [Color("#3a2a10"), Color("#c9a227"), Color("#8a6a14"), Color("#f2d870")])
		_blob(_mx(22, 1), 23.5, 2.0, 2.0, [Color("#101820"), Color("#2a4a6a"), Color("#1a2a3a"), Color("#8ab0d8")])
	if "earrings" in ex or "chip_earring" in ex:
		for x in [17, 39]:
			_put(x, 28, col("trim"))
			_put(x, 29, col("trim").lightened(0.4))
			_put(x, 30, col("trim").darkened(0.2))
	if "cigar" in ex and not open:
		_rect(32, 32, 7, 2, Color("#6a4226"))
		_rect(32, 32, 7, 1, Color("#8a5a36"))
		_put(37, 32, Color("#c9a227"))
		_put(39, 32, Color("#ff7a2a"))
		_put(39, 33, Color("#c83a1a"))
		_put(40, 30, Color(0.85, 0.85, 0.9, 0.5))
		_put(41, 28, Color(0.85, 0.85, 0.9, 0.35))
		_put(40, 26, Color(0.85, 0.85, 0.9, 0.2))
	if "toothpick" in ex and not open:
		for i in range(5):
			_put(32 + i, 32 - i / 2, Color("#e0c890"))
	if "visor" in ex:   # a green dealer's eyeshade
		for x in range(15, 42):
			_put(x, 13, Color("#1e6a3a"))
			_put(x, 14, Color("#2e8a4a").lerp(Color(0, 0, 0, 0), 0.0))
			_put(x, 15, Color(0.18, 0.55, 0.3, 0.75))
		_rect(15, 12, 27, 1, Color("#0e3a1e"))


## Hats: a fedora, a flat cap, a top hat.
static func _hat(hat: String, d: Dictionary) -> void:
	if hat == "":
		return
	var hc := Color(d.get("hat_col", "#1a1a22"))
	var ht := [hc.darkened(0.45), hc, hc.darkened(0.15), hc.lightened(0.25)]
	match hat:
		"fedora":
			_blob(28, 8, 10.5, 6.5, ht, 0.1, 1, 11)
			_rect(19, 9, 19, 2, Color("#1a1210") if hc.get_luminance() > 0.12 else Color("#7a1a24"))   # the band
			for x in range(12, 45):   # the brim, tilted down a touch on the right
				var yb: int = 11 + (1 if x > 38 else 0)
				_put(x, yb, hc.lightened(0.15) if x < 28 else hc)
				_put(x, yb + 1, hc.darkened(0.3))
			for x in range(25, 31):   # the pinch on top
				_put(x, 2, hc.darkened(0.4))
		"cap":
			_blob(28, 10, 11.5, 5.5, ht, 0.1, 4, 13)
			for x in range(12, 30):   # the peak, out to his right
				_put(x, 13, hc.darkened(0.2))
				_put(x, 14, hc.darkened(0.45))
			_put(28, 5, hc.lightened(0.35))
		"top_hat":
			_rect(19, 0, 18, 11, hc)
			_rect(19, 0, 3, 11, hc.lightened(0.25))
			_rect(33, 0, 4, 11, hc.darkened(0.3))
			_rect(19, 8, 18, 2, Color("#a01c24"))   # the band
			for x in range(13, 44):
				_put(x, 11, hc.lightened(0.1))
				_put(x, 12, hc.darkened(0.4))
