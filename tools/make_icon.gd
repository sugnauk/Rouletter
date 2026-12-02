extends SceneTree
## Paints the app icon: an arcade-logo "R". It's italic and chunky, split diagonally red over black,
## trimmed in gold, with a deep 3D extrusion. A white ball on fire sits in the hole of its bowl like
## a gem, its leg kicks out in a swoosh, and it stands on black velvet under a red glow. It feels like
## roulette without being a wheel. Drawn at 128x128 in pixels, then scaled up crisp. Saves the icons the web
## build uses for the Home Screen (apple-touch-icon, the PWA icons) and the desktop app:
##   godot --headless --path . -s tools/make_icon.gd
##     -> assets/icon.png (512), assets/icon_180.png, assets/icon_144.png

const N := 128
const INK := Color("#120808")
const SLANT := 0.2          ## the italic lean (x shift per pixel of height)
const DEPTH := 6            ## the 3D extrusion, down and to the right

var img: Image


func _init() -> void:
	img = Image.create(N, N, false, Image.FORMAT_RGBA8)
	_background()
	_letter()
	for p in [Vector2i(14, 16), Vector2i(112, 18), Vector2i(118, 64), Vector2i(10, 62), Vector2i(36, 120)]:
		_sparkle(p)
	for size in [[512, "res://assets/icon.png"], [180, "res://assets/icon_180.png"], [144, "res://assets/icon_144.png"]]:
		var out: Image = img.duplicate()
		out.resize(size[0], size[0], Image.INTERPOLATE_NEAREST if size[0] % N == 0 else Image.INTERPOLATE_LANCZOS)
		out.save_png(size[1])
		print("saved ", size[1])
	quit()


func _put(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < N and y < N:
		img.set_pixel(x, y, c)


## Near-black velvet with a deep red glow behind the letter, in dithered bands.
func _background() -> void:
	var tones := [Color("#0a0607"), Color("#1a0808"), Color("#2e0b0e"), Color("#45101a"), Color("#5a0f14")]
	for y in range(N):
		for x in range(N):
			var d: float = Vector2(x + 0.5 - N * 0.5, y + 0.5 - N * 0.48).length() / (N * 0.62)
			var g: float = clampf(1.0 - d, 0.0, 1.0) * 4.0
			var i := int(g)
			if g - i > 0.6 and (x + y) % 2 == 0:
				i += 1
			img.set_pixel(x, y, tones[clampi(i, 0, 4)])


## The glyph, upright (before the slant): "" outside, "body" for the letter, "hole" for the bowl's
## counter (where the fiery ball sits).
func _glyph(x: float, y: float) -> String:
	var p := Vector2(x, y)
	var bowl_c := Vector2(68, 40)
	if p.distance_to(bowl_c) <= 12.5:
		return "hole"
	if x >= 22.0 and x <= 46.0 and y >= 14.0 and y <= 106.0:
		return "body"   # the stem
	if x >= 14.0 and x <= 54.0 and y >= 98.0 and y <= 108.0:
		return "body"   # its slab foot
	if (x >= 22.0 and x <= 68.0 and y >= 14.0 and y <= 66.0) or (p.distance_to(bowl_c) <= 26.0 and y <= 66.0):
		return "body"   # the bowl
	# The leg: slanting down to the baseline, then kicking out to the right in a swoosh.
	var t: float = (y - 60.0) / (108.0 - 60.0)
	if t >= 0.0 and t <= 1.0:
		var x0: float = lerpf(50.0, 72.0, t)
		var w: float = 24.0 + maxf(0.0, t - 0.72) * 70.0   # widening into the kick
		if x >= x0 and x <= x0 + w:
			return "body"
	return ""


## Which part of the slanted letter a screen pixel falls in.
func _at(x: int, y: int) -> String:
	var fy: float = y + 0.5
	return _glyph(x + 0.5 + (fy - 64.0) * SLANT, fy)


func _in(x: int, y: int) -> bool:
	return _at(x, y) == "body"


func _letter() -> void:
	var red := [Color("#6a1010"), Color("#9a1a1a"), Color("#c62828"), Color("#e04848"), Color("#ff8a7a")]
	var black := [Color("#0c0a0e"), Color("#18151c"), Color("#262230"), Color("#3a3446"), Color("#5a5068")]
	var gold := [Color("#7a4e12"), Color("#b07a1c"), Color("#e8b33e"), Color("#ffd86a"), Color("#fff4c0")]
	# The 3D extrusion: the letter repeated down-right in deepening shadow, then outlined.
	for k in range(DEPTH, 0, -1):
		for y in range(N):
			for x in range(N):
				if _in(x - k, y - k):
					img.set_pixel(x, y, Color("#3a0a10").darkened(float(k) / DEPTH * 0.5))
	for y in range(N):
		for x in range(N):
			if _in(x - DEPTH, y - DEPTH) and not _in(x - DEPTH - 1, y - DEPTH) and not _in(x, y):
				img.set_pixel(x, y, INK)
	# The face: split diagonally, red over black, bevelled, with a gold trim.
	for y in range(N):
		for x in range(N):
			if not _in(x, y):
				continue
			var tl := 0
			var br := 0
			for k in range(1, 4):
				if not _in(x - k, y) or not _in(x, y - k):
					tl = maxi(tl, 4 - k)
				if not _in(x + k, y) or not _in(x, y + k):
					br = maxi(br, 4 - k)
			var top: bool = y < 92.0 - 0.55 * (x - 10.0)   # the diagonal split
			var on_split: bool = absf(y - (92.0 - 0.55 * (x - 10.0))) < 1.2
			var c: Color
			if tl >= 2 or br >= 2:
				c = gold[4 if tl >= 3 else 3] if tl >= br else gold[1 if br >= 3 else 0]
			elif on_split:
				c = gold[2]   # a thin gold seam between the red and the black
			else:
				var ramp: Array = red if top else black
				var lt: float = 0.55 - float(x + y) / (2.0 * N)
				var i: int = clampi(int((lt + 0.5) * 3.0 + 1.0 + (0.4 if (x + y) % 2 == 0 else 0.0)), 0, 3)
				if tl == 1:
					i = 4
				elif br == 1:
					i = 0
				c = ramp[i]
			img.set_pixel(x, y, c)
	# The dark outline round the face.
	var src := img.duplicate()
	for y in range(N):
		for x in range(N):
			if _in(x, y):
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _in(x + d.x, y + d.y):
					img.set_pixel(x, y, INK)
					break
	# The hole: fire, with the ball at its heart.
	var flame := [Color("#fff4b0"), Color("#ffd04a"), Color("#ff8a2a"), Color("#e0401e"), Color("#8a1e1e")]
	var bc := Vector2(68.5 - (40.0 - 64.0) * SLANT, 40.5)   # the bowl's centre, slanted
	for y in range(N):
		for x in range(N):
			if _at(x, y) != "hole":
				continue
			var p := Vector2(x + 0.5, y + 0.5)
			var d: float = p.distance_to(bc) / 12.5
			var flick: float = 0.12 * sin((p.x - bc.x) * 1.3) - (p.y - bc.y) / 40.0
			var i: int = clampi(int((d + flick) * 4.5 + (0.45 if (x + y) % 2 == 0 else 0.0)), 0, 4)
			img.set_pixel(x, y, flame[i])
	var r := 7.0
	for y in range(N):
		for x in range(N):
			var q := Vector2(x + 0.5, y + 0.5)
			var dd: float = q.distance_to(bc + Vector2(0, 1))
			if dd <= r:
				var lt2: float = -((q.x - bc.x) + (q.y - bc.y - 1)) / (r * 1.4) + 0.25
				img.set_pixel(x, y, Color("#f4ead5").lerp(Color.WHITE, clampf(lt2, 0.0, 1.0) * 0.8).darkened(clampf(-lt2, 0.0, 1.0) * 0.5))
			elif dd <= r + 1.2 and _at(x, y) == "hole":
				img.set_pixel(x, y, Color("#8a1e1e"))
	_put(int(bc.x) - 2, int(bc.y) - 2, Color.WHITE)
	# Glints on the gold.
	for p in [Vector2i(30, 15), Vector2i(31, 15), Vector2i(30, 16), Vector2i(56, 15), Vector2i(57, 15)]:
		_put(p.x, p.y, Color.WHITE)


## A small gold pixel sparkle.
func _sparkle(p: Vector2i) -> void:
	for d in [Vector2i(0, -2), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(2, 0)]:
		_put(p.x + d.x, p.y + d.y, Color("#b07a1c"))
	for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		_put(p.x + d.x, p.y + d.y, Color("#ffd86a"))
	_put(p.x, p.y, Color("#fff4c0"))
