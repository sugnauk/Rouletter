extends SceneTree
## Paints the app icon: the game's own pixel-art roulette wheel (scenes/ui/wheel_art.gd, the
## Gilded finish) on a dark velvet ground under a warm lamp, with the ball on the rim. Drawn once at
## 128x128 in pixels, then scaled up crisp. Saves the icons the web build uses for the Home Screen
## (apple-touch-icon, the PWA icons) and the desktop app:
##   godot --headless --path . -s tools/make_icon.gd
##     -> assets/icon.png (512), assets/icon_180.png, assets/icon_144.png

const WheelArt := preload("res://scenes/ui/wheel_art.gd")
const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const P := preload("res://scenes/ui/palette.gd")

const N := 128


func _init() -> void:
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	# The ground: deep velvet, lit from above by a warm lamp (a soft pool, dithered in bands).
	var top := Color("#2a0f1a")
	var bottom := Color("#0b0e18")
	for y in range(N):
		for x in range(N):
			var c: Color = top.lerp(bottom, float(y) / N)
			var d: float = Vector2(x + 0.5 - N / 2.0, y + 0.5 - N * 0.42).length() / (N * 0.62)
			var glow: float = clampf(1.0 - d, 0.0, 1.0)
			var band: float = floor(glow * 4.0 + (0.5 if (x + y) % 2 == 0 else 0.0)) / 4.0
			c = c.lerp(Color("#5a2a1c"), band * 0.55)
			img.set_pixel(x, y, c)
	# A thin gold frame (inset, so the phone's rounded corners don't cut it).
	var gold := Color("#d4a64a")
	for i in range(N):
		for k in [5, N - 6]:
			if i >= 5 and i <= N - 6:
				img.set_pixel(i, k, gold.darkened(0.25))
				img.set_pixel(k, i, gold.darkened(0.25))
	# The wheel, in the Gilded finish, numbers left off (too small to read at icon size).
	var r := 52.0
	var tex: Array = WheelArt.paint(Board.new("european"), {}, P.finish_look(Content.FINISHES.gold_rim), r, false)
	var bowl: Image = tex[0].get_image()
	var rotor: Image = tex[1].get_image()
	var d0: int = bowl.get_width()
	var at := Vector2i((N - d0) / 2, (N - d0) / 2 + 2)
	# Its shadow on the velvet.
	for y in range(N):
		for x in range(N):
			var dd: float = Vector2(x + 0.5 - (at.x + d0 / 2.0 + 2), y + 0.5 - (at.y + d0 / 2.0 + 4)).length()
			if dd < r + 3.0:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.45))
	img.blend_rect(bowl, Rect2i(0, 0, d0, d0), at)
	img.blend_rect(rotor, Rect2i(0, 0, d0, d0), at)
	# The ball, resting on the track at the top right, with a highlight.
	var bc := Vector2(at.x + d0 / 2.0, at.y + d0 / 2.0) + Vector2(cos(-0.9), sin(-0.9)) * r * 0.91
	for y in range(N):
		for x in range(N):
			var p := Vector2(x + 0.5, y + 0.5)
			var dist: float = p.distance_to(bc)
			if dist <= 4.2:
				var lt: float = -((p.x - bc.x) + (p.y - bc.y)) / 6.0
				img.set_pixel(x, y, Color("#f4ead5").lerp(Color.WHITE, clampf(lt, 0.0, 1.0)).darkened(clampf(-lt * 0.5, 0.0, 0.4)))
			elif dist <= 5.2:
				img.set_pixel(x, y, Color("#1a1410"))
	for size in [[512, "res://assets/icon.png"], [180, "res://assets/icon_180.png"], [144, "res://assets/icon_144.png"]]:
		var out: Image = img.duplicate()
		out.resize(size[0], size[0], Image.INTERPOLATE_NEAREST if size[0] % N == 0 else Image.INTERPOLATE_LANCZOS)
		out.save_png(size[1])
		print("saved ", size[1])
	quit()
