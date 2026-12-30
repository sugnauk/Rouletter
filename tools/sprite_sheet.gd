extends SceneTree
## A contact sheet of every item picture (tools/item_pictures.py bakes them) and every felt chip
## at three sizes, for checking by eye.
##   godot --headless --path . -s tools/sprite_sheet.gd -- out=/some/dir [only=id,id] [scale=4]

const Art := preload("res://scenes/ui/art.gd")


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
	var ChipArt = load("res://scenes/ui/chip_art.gd")
	var ids: Array = Art.Pictures.ORDER.filter(func(id): return only.is_empty() or id in only)
	var side := 24 * sc
	var per_row := mini(16, ids.size())
	var img := Image.create((side + 4) * per_row, (side + 4) * int(ceil(ids.size() / float(per_row))), false, Image.FORMAT_RGBA8)
	img.fill(bg)
	for i in range(ids.size()):
		img.blend_rect(ChipArt.picture(ids[i], side)[0], Rect2i(0, 0, side, side), Vector2i(i % per_row, i / per_row) * (side + 4) + Vector2i(2, 2))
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
			var t: Texture2D = ChipArt.texture(id, rad, P.chip_color(id), Art.SPRITES[id], Art.SPRITE_COLOURS)
			var im: Image = t.get_image()
			var px: int = ChipArt.side(rad) * sc
			im.resize(px, px, Image.INTERPOLATE_NEAREST)
			img.blend_rect(im, Rect2i(0, 0, px, px), o + Vector2i(x, 0))
			x += px + sc
	var path: String = out.path_join("chips%s.png" % ("" if only.is_empty() else "_some"))
	img.save_png(path)
	print("saved ", path, " (", ids.size(), " chips)")
