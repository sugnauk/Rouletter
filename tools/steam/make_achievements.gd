extends SceneTree
## The Steam achievement set, made from the Feats: one achievement per Feat (API name FEAT_<ID>),
## with a 256x256 icon and its greyed "locked" twin, plus a CSV to copy into Steamworks.
## Each icon is a casino chip in its Feat group's colour with the group's mark in the middle,
## drawn at 64x64 in pixels and scaled up crisp.
##   godot --headless --path . -s tools/steam/make_achievements.gd
##     -> tools/steam/achievements.csv, tools/steam/achievement_icons/FEAT_*.png (+ _locked)

const Feats := preload("res://core/feats.gd")
const Platform := preload("res://core/platform.gd")

const N := 64
const OUT_DIR := "res://tools/steam/achievement_icons"

const GROUP_COL := {
	"Spins": Color("#c0392b"), "Tables": Color("#2e8b57"), "Enforcers": Color("#7d3c98"),
	"Runs": Color("#d4a017"), "Wheels": Color("#2e86c1"), "Challenges": Color("#3a3a46"),
}

## 8x8 marks, one per group ("#" = ink).
const MARKS := {
	"Spins": ["..####..", ".######.", "##.#####", "#.######", "########", "########", ".######.", "..####.."],
	"Tables": ["#######.", "#.#.#.#.", "#######.", "#.#.#.#.", "#######.", "#.#.#.#.", "#######.", "........"],
	"Enforcers": ["########", "#......#", "#.####.#", "#.####.#", "#.####.#", ".#.##.#.", "..#..#..", "...##..."],
	"Runs": ["...##...", "...##...", "########", ".######.", "..####..", ".##..##.", ".#....#.", "........"],
	"Wheels": ["..####..", ".#.##.#.", "#..##..#", "########", "########", "#..##..#", ".#.##.#.", "..####.."],
	"Challenges": ["#..##..#", "#..##..#", "##.##.##", "########", "########", "########", "........", "########"],
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var csv := ["api_name,display_name,description,group,hidden,icon,icon_locked"]
	for id in Feats.FEATS:
		var f: Dictionary = Feats.FEATS[id]
		var g: String = Feats.group_of(id)
		var api: String = Platform.achievement_name(id)
		var img := _chip(GROUP_COL[g], MARKS[g])
		_save(img, "%s/%s.png" % [OUT_DIR, api])
		_save(_locked(img), "%s/%s_locked.png" % [OUT_DIR, api])
		csv.append("%s,%s,%s,%s,0,%s.png,%s_locked.png" % [api, _q(f.name), _q(f.desc), g, api, api])
	var fa := FileAccess.open("res://tools/steam/achievements.csv", FileAccess.WRITE)
	fa.store_string("\n".join(csv) + "\n")
	fa.close()
	print("saved %d achievements" % Feats.FEATS.size())
	quit()


func _q(s: String) -> String:
	return "\"" + s.replace("\"", "\"\"") + "\""


func _save(img: Image, path: String) -> void:
	var out: Image = img.duplicate()
	out.resize(N * 4, N * 4, Image.INTERPOLATE_NEAREST)
	out.save_png(path)


## A chip: dark velvet ground, a rim in the group colour broken by eight white edge spots,
## a darker inner disc with a gold ring, and the group's mark in cream.
func _chip(col: Color, mark: Array) -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var c := Vector2(N / 2.0, N / 2.0)
	for y in range(N):
		for x in range(N):
			var p := Vector2(x + 0.5, y + 0.5)
			var d: float = p.distance_to(c)
			var a: float = fposmod(atan2(p.y - c.y, p.x - c.x) + PI / 8.0, TAU / 8.0)
			var px := Color("#120c14")
			if d <= 30.0:
				px = col.darkened(0.45)   # the rim's shadow edge
			if d <= 29.0:
				px = col
				if d >= 22.0 and a < 0.32:
					px = Color("#f2ead8")   # the edge spots
				if d >= 28.0:
					px = col.lightened(0.25)
			if d <= 21.0:
				px = Color("#d4a017")       # the gold ring
			if d <= 19.5:
				px = col.darkened(0.3)      # the inner disc
				if (x + y) % 2 == 0 and d > 17.5:
					px = col.darkened(0.4)
			img.set_pixel(x, y, px)
	var s := 3
	var o := Vector2i(N / 2 - 4 * s, N / 2 - 4 * s)
	for r in range(8):
		for k in range(8):
			if mark[r][k] == "#":
				for dy in range(s):
					for dx in range(s):
						img.set_pixel(o.x + k * s + dx + 1, o.y + r * s + dy + 1, Color(0, 0, 0, 0.45))   # drop shadow
	for r in range(8):
		for k in range(8):
			if mark[r][k] == "#":
				for dy in range(s):
					for dx in range(s):
						img.set_pixel(o.x + k * s + dx, o.y + r * s + dy, Color("#f2ead8"))
	return img


## Steam shows the locked icon before a player earns it: the same chip, grey and dim.
func _locked(img: Image) -> Image:
	var out: Image = img.duplicate()
	for y in range(N):
		for x in range(N):
			var p: Color = out.get_pixel(x, y)
			var v: float = p.get_luminance() * 0.55
			out.set_pixel(x, y, Color(v, v, v, p.a))
	return out
