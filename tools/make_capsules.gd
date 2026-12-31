extends Node
## Bakes the Steam store art into docs/store/art/: every capsule, the library hero and logo, and
## the page background. Each one is the home screen's live table (scenes/ui/table_scene.gd) caught
## just after the ball lands, rendered at one scene pixel per `px` screen pixels so it stays crisp
## pixel art, with the home screen's logo over it where Steam wants a logo.
## Needs a real renderer:
##   xvfb-run -a godot --path . -- capsules profile=user://capsules.json
## Steam's rules (partner.steamgames.com/doc/store/assets): the small capsule is mostly logo, the
## library hero has no text (the logo is a separate transparent image), and none of it shows
## review scores, prices, award badges or any words but the game's name (so no tagline).

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const TableScene := preload("res://scenes/ui/table_scene.gd")

const OUT := "res://docs/store/art"
const MOMENT := 9.0 + 5.4   ## the second round, the winner's payout sliding in

## name, final size, scene pixel size, logo centre (fraction of the picture, or null for none),
## logo width (fraction), portrait framing, how far to dim the scene.
## logo_px: draw the logo on its own finer grid, where the scene's is too coarse to fit it well.
const SPECS := [
	{"name": "header_capsule", "size": Vector2i(920, 430), "px": 2, "logo": Vector2(0.39, 0.4), "w": 0.68},
	{"name": "small_capsule", "size": Vector2i(462, 174), "px": 2, "logo": Vector2(0.5, 0.5), "w": 0.86, "dim": 0.35},
	{"name": "main_capsule", "size": Vector2i(1232, 706), "px": 3, "logo": Vector2(0.42, 0.38), "w": 0.76},
	{"name": "vertical_capsule", "size": Vector2i(748, 896), "px": 3, "logo": Vector2(0.5, 0.8), "w": 0.84, "tall": true},
	{"name": "library_capsule", "size": Vector2i(600, 900), "px": 3, "logo_px": 1, "logo": Vector2(0.5, 0.79), "w": 0.86, "tall": true},
	{"name": "library_hero", "size": Vector2i(3840, 1240), "px": 6, "logo": null},
	{"name": "page_background", "size": Vector2i(1438, 810), "px": 3, "logo": null, "dim": 0.55},
	{"name": "library_logo", "size": Vector2i(1280, 720), "px": 4, "logo": Vector2(0.5, 0.5), "w": 0.98, "bare": true},
]

var at := 0
var frames := 0
var vp: SubViewport
var logo_vp: SubViewport   ## only with logo_px


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_build()


func _build() -> void:
	var s: Dictionary = SPECS[at]
	var px: int = s.px
	var small := Vector2i(ceili(float(s.size.x) / px), ceili(float(s.size.y) / px))
	vp = SubViewport.new()
	vp.size = small
	vp.transparent_bg = s.get("bare", false)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	if not s.get("bare", false):
		var ts = TableScene.new()
		vp.add_child(ts)
		var tall: bool = s.get("tall", false)
		var frame := Rect2(Vector2.ZERO, Vector2(small))
		if tall:   # the wheel up top, the logo below it
			frame = Rect2(Vector2.ZERO, Vector2(small.x, small.y * 0.62))
		elif s.logo == null:   # no logo: the table in the middle of the picture
			frame = Rect2(Vector2(-small.x * 0.16, 0), Vector2(small))
		ts.fill(Vector2(small), frame, 1.0, tall)
		ts.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		ts.sway = 0.0
		ts.t = MOMENT
		ts._process(0.0)
		ts.set_process(false)
	var over := Control.new()
	over.size = Vector2(small)
	over.draw.connect(_draw_over.bind(over, s))
	if s.has("logo_px"):
		logo_vp = SubViewport.new()
		logo_vp.size = s.size / int(s.logo_px)
		logo_vp.transparent_bg = true
		logo_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		logo_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(logo_vp)
		over.size = Vector2(logo_vp.size)
		logo_vp.add_child(over)
	else:
		vp.add_child(over)
	frames = 0


func _draw_over(c: Control, s: Dictionary) -> void:
	var W: float = c.size.x
	var H: float = c.size.y
	var dim: float = s.get("dim", 0.0)
	if dim > 0.0:
		c.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, dim))
	if s.logo == null:
		return
	var u: float = maxf(1.0, floorf(W * s.w / 306.0 * 3.0 + 0.2)) / 3.0   # thirds keep Jersey 10 pixel-exact
	var centre := Vector2(W * s.logo.x, H * s.logo.y)
	Art.logo(c, centre, u, func(i: int): return roundf(sin(1.2 - i * 0.55) * 2.0 * u))


func _process(_delta: float) -> void:
	if vp == null:
		return
	frames += 1
	if frames < 6:
		return
	var s: Dictionary = SPECS[at]
	var img := vp.get_texture().get_image()
	if s.get("bare", false):
		_unmultiply(img)
	img.resize(img.get_width() * s.px, img.get_height() * s.px, Image.INTERPOLATE_NEAREST)
	img = img.get_region(Rect2i(Vector2i.ZERO, s.size))
	if logo_vp != null:
		var top := logo_vp.get_texture().get_image()
		_unmultiply(top)
		top.resize(top.get_width() * int(s.logo_px), top.get_height() * int(s.logo_px), Image.INTERPOLATE_NEAREST)
		top.convert(Image.FORMAT_RGBA8)
		img.convert(Image.FORMAT_RGBA8)
		img.blend_rect(top, Rect2i(Vector2i.ZERO, top.get_size()), Vector2i.ZERO)
		logo_vp.queue_free()
		logo_vp = null
	var path := OUT.path_join(s.name + ".png")
	print("capsule %s %dx%d: %s" % [s.name, img.get_width(), img.get_height(), "saved" if img.save_png(path) == OK else "FAILED"])
	vp.queue_free()
	vp = null
	at += 1
	if at >= SPECS.size():
		get_tree().quit()
	else:
		_build.call_deferred()


## Drawn over a clear viewport, soft pixels come back premultiplied (see make_splash.gd).
func _unmultiply(img: Image) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c.a < 1.0:
				img.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
