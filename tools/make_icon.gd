extends SceneTree
## Paints the app icon: a chunky pixel "R", split red and black like roulette pockets and trimmed in
## gold, with a white ball on fire streaking in like a comet, on black velvet under a red glow. It
## feels like roulette without being a wheel. Drawn at 128x128 in pixels, then scaled up crisp. Saves the icons
## the web build uses for the Home Screen (apple-touch-icon, the PWA icons) and the desktop app:
##   godot --headless --path . -s tools/make_icon.gd
##     -> assets/icon.png (512), assets/icon_180.png, assets/icon_144.png

const N := 128
const INK := Color("#120808")

var img: Image


func _init() -> void:
	img = Image.create(N, N, false, Image.FORMAT_RGBA8)
	_background()
	_letter()
	_comet(Vector2(104, 100), 9.5)
	for p in [Vector2i(18, 18), Vector2i(108, 20), Vector2i(116, 52), Vector2i(14, 70), Vector2i(60, 118)]:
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
			var d: float = Vector2(x + 0.5 - N * 0.46, y + 0.5 - N * 0.48).length() / (N * 0.62)
			var g: float = clampf(1.0 - d, 0.0, 1.0) * 4.0
			var i := int(g)
			if g - i > 0.6 and (x + y) % 2 == 0:
				i += 1
			img.set_pixel(x, y, tones[clampi(i, 0, 4)])


## The R: which part a point is in ("" outside, "bowl" red, "stem" black, "leg" black).
func _part(x: float, y: float) -> String:
	var p := Vector2(x, y)
	# The counter (the hole in the bowl).
	var hole: bool = (x >= 44.0 and x <= 68.0 and y >= 34.0 and y <= 52.0) or p.distance_to(Vector2(68, 43)) <= 9.0
	if x >= 20.0 and x <= 44.0 and y >= 14.0 and y <= 112.0:
		return "stem"
	var bowl: bool = ((x >= 44.0 and x <= 70.0 and y >= 14.0 and y <= 72.0) or p.distance_to(Vector2(70, 43)) <= 29.0) and x >= 44.0 and y <= 72.0
	if bowl and not hole:
		return "bowl"
	# The leg: a slanted bar from under the bowl to the baseline.
	var t: float = (y - 66.0) / (112.0 - 66.0)
	if t >= 0.0 and t <= 1.0:
		var x0: float = lerpf(48.0, 70.0, t)
		if x >= x0 and x <= x0 + 25.0:
			return "leg"
	return ""


## Is (x, y) inside the letter?
func _in(x: int, y: int) -> bool:
	return _part(x + 0.5, y + 0.5) != ""


## The letter: red bowl, black stem and leg, each bevelled, edged in gold, outlined dark.
func _letter() -> void:
	var red := [Color("#6a1010"), Color("#9a1a1a"), Color("#c62828"), Color("#e04848"), Color("#ff8a7a")]
	var black := [Color("#0c0a0e"), Color("#18151c"), Color("#262230"), Color("#3a3446"), Color("#5a5068")]
	var gold := [Color("#7a4e12"), Color("#b07a1c"), Color("#e8b33e"), Color("#ffd86a"), Color("#fff4c0")]
	for y in range(N):
		for x in range(N):
			var part: String = _part(x + 0.5, y + 0.5)
			if part == "":
				continue
			# How near the edge, and which side: count outside pixels to the top-left and bottom-right.
			var tl := 0
			var br := 0
			for k in range(1, 4):
				if not _in(x - k, y) or not _in(x, y - k):
					tl = maxi(tl, 4 - k)
				if not _in(x + k, y) or not _in(x, y + k):
					br = maxi(br, 4 - k)
			var c: Color
			if tl >= 2 or br >= 2:   # the gold trim (2 px), lit top-left, shaded bottom-right
				c = gold[4 if tl >= 3 else 3] if tl >= br else gold[1 if br >= 3 else 0]
			else:
				var ramp: Array = red if part == "bowl" else black
				var lt: float = 0.55 - float(x + y) / (2.0 * N)   # light from the top left
				var i: int = clampi(int((lt + 0.5) * 3.0 + 1.0 + (0.4 if (x + y) % 2 == 0 else 0.0)), 0, 3)
				if tl == 1:
					i = 4
				elif br == 1:
					i = 0
				c = ramp[i]
			img.set_pixel(x, y, c)
	# A glint on the bowl, and the dark outline round everything.
	for p in [Vector2i(52, 20), Vector2i(53, 20), Vector2i(52, 21), Vector2i(26, 20), Vector2i(26, 21)]:
		_put(p.x, p.y, Color.WHITE)
	var src := img.duplicate()
	for y in range(N):
		for x in range(N):
			if _in(x, y):
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _in(x + d.x, y + d.y):
					img.set_pixel(x, y, INK)
					break


## The ball on fire, streaking in from the top right: a flame tail, then the ball.
func _comet(c: Vector2, r: float) -> void:
	var dir := Vector2(1.0, -1.25).normalized()   # the tail streams back up and to the right
	var flame := [Color("#fff4b0"), Color("#ffd04a"), Color("#ff8a2a"), Color("#e0401e"), Color("#8a1e1e")]
	for y in range(N):
		for x in range(N):
			var p := Vector2(x + 0.5, y + 0.5) - c
			var along: float = p.dot(dir)
			var side: float = absf(p.dot(dir.orthogonal()))
			var width: float = r * (1.15 - along / 60.0) + 1.5 * sin(along * 0.5)
			if along > 0.0 and along < 56.0 and side < width:
				var heat: float = along / 56.0 + side / (width * 2.2)
				var i: int = clampi(int(heat * 5.0 + (0.45 if (x + y) % 2 == 0 else 0.0)), 0, 4)
				if not _in(x, y):
					img.set_pixel(x, y, flame[i])
	# The ball: ivory, lit top-left, outlined.
	for y in range(N):
		for x in range(N):
			var q := Vector2(x + 0.5, y + 0.5)
			var d: float = q.distance_to(c)
			if d <= r:
				var lt: float = -((q.x - c.x) + (q.y - c.y)) / (r * 1.4) + 0.25
				var col := Color("#f4ead5").lerp(Color.WHITE, clampf(lt, 0.0, 1.0) * 0.8).darkened(clampf(-lt, 0.0, 1.0) * 0.5)
				img.set_pixel(x, y, col)
			elif d <= r + 1.3:
				img.set_pixel(x, y, INK)
	_put(int(c.x) - 3, int(c.y) - 4, Color.WHITE)
	_put(int(c.x) - 4, int(c.y) - 3, Color.WHITE)


## A small gold pixel sparkle.
func _sparkle(p: Vector2i) -> void:
	for d in [Vector2i(0, -2), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(2, 0)]:
		_put(p.x + d.x, p.y + d.y, Color("#b07a1c"))
	for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		_put(p.x + d.x, p.y + d.y, Color("#ffd86a"))
	_put(p.x, p.y, Color("#fff4c0"))
