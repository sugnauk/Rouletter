extends SceneTree
## A contact sheet of every item picture, the flat 12x12 sprite beside its 24x24 HD version, both
## blown up 4x (one HD pixel = 2 screen pixels at the game's usual 2x), and every felt chip at
## three sizes, for checking by eye.
##   godot --headless --path . -s tools/sprite_sheet.gd -- out=/some/dir [only=id,id] [scale=4]

const Art := preload("res://scenes/ui/art.gd")
const HdIcons := preload("res://scenes/ui/hd_icons.gd")


func _init() -> void:
	var out := "user://"
	var only: Array = []
	var sc := 4
	var bg := Color("#2a2320")   ## `bg=#888888`: a light backdrop shows dark fringes
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
		elif a.begins_with("scale="):
			sc = int(a.substr(6))
		elif a.begins_with("bg="):
			bg = Color(a.substr(3))
	var ids: Array = []
	for id in Art.SPRITES:
		if Art.SPRITES[id].size() == 12 and (only.is_empty() or id in only):
			ids.append(id)
	var cell := Vector2i(24 * sc * 2 + 3 * sc, 24 * sc + 2 * sc)
	var per_row := 6 if only.is_empty() else mini(6, ids.size())
	var rows_n := int(ceil(ids.size() / float(per_row)))
	var img := Image.create(cell.x * per_row, cell.y * rows_n, false, Image.FORMAT_RGBA8)
	img.fill(bg)
	for i in range(ids.size()):
		var id: String = ids[i]
		var o := Vector2i((i % per_row) * cell.x, (i / per_row) * cell.y) + Vector2i(sc, sc)
		# The old flat sprite, each pixel 2*sc.
		var rows: Array = Art.SPRITES[id]
		for y in range(12):
			for x in range(12):
				if rows[y][x] != ".":
					img.fill_rect(Rect2i(o + Vector2i(x, y) * 2 * sc, Vector2i(2 * sc, 2 * sc)), Color(Art.SPRITE_COLOURS[rows[y][x]]))
		var hd: Image = HdIcons.texture(id).get_image() if HdIcons.has(id) else HdIcons.paint_sprite(rows, Art.SPRITE_COLOURS)
		var big := hd.duplicate()
		big.resize(24 * sc, 24 * sc, Image.INTERPOLATE_NEAREST)
		img.blend_rect(big, Rect2i(0, 0, 24 * sc, 24 * sc), o + Vector2i(24 * sc + sc, 0))
	var path: String = out.path_join("sprites%s.png" % ("" if only.is_empty() else "_some"))
	img.save_png(path)
	print("saved ", path, " (", ids.size(), " items)")
	_chips(out, only, sc)
	quit()


## The felt chips: every item chip at three felt sizes (11, 8 and 6), at `sc` x the canvas.
func _chips(out: String, only: Array, sc: int) -> void:
	var ChipArt = load("res://scenes/ui/chip_art.gd")
	var P = load("res://scenes/ui/palette.gd")
	var ids: Array = []
	for id in load("res://core/content.gd").CHIPS:
		if only.is_empty() or id in only:
			ids.append(id)
	var cell := Vector2i(54, 26) * sc
	var per_row := 8
	var img := Image.create(cell.x * per_row, cell.y * int(ceil(ids.size() / float(per_row))), false, Image.FORMAT_RGBA8)
	img.fill(Color("#1f5a3a"))
	for i in range(ids.size()):
		var id: String = ids[i]
		var o := Vector2i((i % per_row) * cell.x, (i / per_row) * cell.y) + Vector2i(sc, sc)
		var x := 0
		for rad in [11.0, 8.0, 6.0]:
			var t: Texture2D = ChipArt.texture(id, rad, P.chip_color(id), Art.SPRITES[id], Art.SPRITE_COLOURS, Art.hd_texture(id))
			var im: Image = t.get_image()
			var px: int = ChipArt.side(rad) * sc
			im.resize(px, px, Image.INTERPOLATE_NEAREST)
			img.blend_rect(im, Rect2i(0, 0, px, px), o + Vector2i(x, 0))
			x += px + sc
	var path: String = out.path_join("chips%s.png" % ("" if only.is_empty() else "_some"))
	img.save_png(path)
	print("saved ", path, " (", ids.size(), " chips)")
