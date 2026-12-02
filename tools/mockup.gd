extends SceneTree
## Design mock-ups for the "card-room noir" restyle (not part of the game).
## Draws the same set of UI pieces in each candidate style, landscape (640x360) and portrait
## (360x640), at 2x with nearest sampling so the pixels stay honest, plus a font sheet.
##   xvfb-run godot --path . -s tools/mockup.gd -- out=<dir> fonts=<dir with extra .ttf>

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")

## Each style: colours and how panels are dressed.
const STYLES := {
	"A_green_baize": {
		"name": "A  GREEN BAIZE CLUB",
		"bg": "#050a08", "bg2": "#0c1a14", "glow": "#2f7a52",
		"panel": "#0b231a", "panel_hi": "#123426", "line": "#c9a45a", "line_dim": "#4a5a3e",
		"gold": "#e2bf6a", "text": "#efe7d2", "dim": "#8f9a86", "accent": "#b8262d", "accent2": "#e2bf6a",
		"dress": "pips"},
	"B_smoke_ivory": {
		"name": "B  SMOKE & IVORY",
		"bg": "#060607", "bg2": "#141416", "glow": "#3a3a40",
		"panel": "#111113", "panel_hi": "#1b1b1f", "line": "#e9e1cc", "line_dim": "#3a3a40",
		"gold": "#d9b45a", "text": "#f1ebdc", "dim": "#8d8a84", "accent": "#b8262d", "accent2": "#b8262d",
		"dress": "hatch"},
	"C_velvet_room": {
		"name": "C  VELVET BACK ROOM",
		"bg": "#070405", "bg2": "#1a080c", "glow": "#5a1420",
		"panel": "#2a0b12", "panel_hi": "#3a111a", "line": "#c8a050", "line_dim": "#5a3a24",
		"gold": "#e6c06a", "text": "#f3e6cf", "dim": "#a48c78", "accent": "#1f6a4a", "accent2": "#e6c06a",
		"dress": "velvet"},
}

var out_dir := "user://mockups"
var font_dir := ""
var extra_fonts := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.substr(4)
		elif a.begins_with("fonts="):
			font_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	for f in ["PixelifySans.ttf", "Micro5.ttf", "Jersey10.ttf", "VT323.ttf"]:
		var ff := _load_font(font_dir.path_join(f))
		if ff != null:
			extra_fonts[f] = ff
	_run.call_deferred()


func _run() -> void:
	for id in STYLES:
		for tall in [false, true]:
			await _render(Vector2(360, 640) if tall else Vector2(640, 360), _board.bind(STYLES[id], tall), "%s_%s.png" % [id, "portrait" if tall else "landscape"])
	await _render(Vector2(640, 520), _font_sheet, "fonts.png")
	print("MOCKUPS DONE: ", out_dir)
	quit()


## Draw `fn(ci, size)` into an offscreen viewport at 2x and save it.
func _render(sz: Vector2, fn: Callable, file: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(sz * 2.0)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	var c := Node2D.new()
	c.scale = Vector2(2, 2)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw.connect(func(): fn.call(c, sz))
	vp.add_child(c)
	root.add_child(vp)
	for i in range(6):
		c.queue_redraw()
		await process_frame
	var img := vp.get_texture().get_image()
	img.save_png(out_dir.path_join(file))
	vp.queue_free()
	await process_frame


# --- The board --------------------------------------------------------------------------------

func _board(ci: CanvasItem, sz: Vector2, st: Dictionary, tall: bool) -> void:
	_backdrop(ci, st, sz)
	var f := P.font()
	var tf := P.title_font()
	if not tall:
		# Header: the lockup left, Markers right.
		ci.draw_string(tf, Vector2(16, 30), "ROULETTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, C(st, "gold"))
		ci.draw_string(f, Vector2(16, 42), "THE GILDED ACE  -  1974", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "dim"))
		_markers(ci, st, Rect2(452, 14, 172, 22))
		_tabs(ci, st, Rect2(16, 52, 300, 16), 0)
		_panel(ci, st, Rect2(16, 76, 300, 160), true, "THE CAGE")
		for i in range(3):
			_item_card(ci, st, Rect2(30 + i * 94, 104, 82, 118), ["common", "rare", "legendary"][i], ["magnet", "kingmaker", "lightning_rod"][i], ["MAGNET", "KINGMAKER", "LIGHTNING ROD"][i], [4, 7, 12][i])
		_hud(ci, st, Rect2(330, 52, 294, 26))
		_dialogue(ci, st, Rect2(330, 86, 294, 78))
		_toast(ci, st, Rect2(330, 172, 294, 30))
		_button(ci, st, Rect2(16, 248, 300, 34), "NEW RUN", "primary")
		_button(ci, st, Rect2(16, 290, 146, 24), "CONTINUE", "secondary")
		_button(ci, st, Rect2(170, 290, 146, 24), "LOCKED", "disabled")
		_button(ci, st, Rect2(330, 214, 140, 20), "PAWN SHOP  >", "link")
		_button(ci, st, Rect2(484, 214, 140, 20), "CASEBOOK  >", "link")
		_swatches(ci, st, Rect2(330, 248, 294, 66))
		ci.draw_string(f, Vector2(16, 344), st.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "dim"))
	else:
		ci.draw_string(tf, Vector2(16, 34), "ROULETTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, C(st, "gold"))
		ci.draw_string(f, Vector2(16, 46), "THE GILDED ACE  -  1974", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "dim"))
		_markers(ci, st, Rect2(16, 56, 328, 22))
		_hud(ci, st, Rect2(16, 86, 328, 26))
		_tabs(ci, st, Rect2(16, 120, 328, 16), 0)
		_panel(ci, st, Rect2(16, 144, 328, 162), true, "THE CAGE")
		for i in range(3):
			_item_card(ci, st, Rect2(28 + i * 104, 172, 96, 122), ["common", "rare", "legendary"][i], ["magnet", "kingmaker", "lightning_rod"][i], ["MAGNET", "KINGMAKER", "LIGHTNING ROD"][i], [4, 7, 12][i])
		_dialogue(ci, st, Rect2(16, 316, 328, 84))
		_toast(ci, st, Rect2(16, 410, 328, 30))
		_button(ci, st, Rect2(16, 452, 328, 38), "NEW RUN", "primary")
		_button(ci, st, Rect2(16, 498, 160, 26), "CONTINUE", "secondary")
		_button(ci, st, Rect2(184, 498, 160, 26), "LOCKED", "disabled")
		_button(ci, st, Rect2(16, 532, 160, 20), "PAWN SHOP  >", "link")
		_button(ci, st, Rect2(184, 532, 160, 20), "CASEBOOK  >", "link")
		_swatches(ci, st, Rect2(16, 560, 328, 56))
		ci.draw_string(f, Vector2(16, 630), st.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "dim"))


static func C(st: Dictionary, k: String, a: float = 1.0) -> Color:
	return Color(Color(st[k]), a)


## The room: a vertical gradient, a lamp glow from above, smoke for B, and a vignette.
func _backdrop(ci: CanvasItem, st: Dictionary, sz: Vector2) -> void:
	var steps := 24
	for i in range(steps):
		var k: float = float(i) / (steps - 1)
		ci.draw_rect(Rect2(0, sz.y * i / steps, sz.x, sz.y / steps + 1), C(st, "bg2").lerp(C(st, "bg"), k))
	# The lamp: stacked soft discs (pixel-stepped).
	var lc := Vector2(sz.x * 0.5, -sz.y * 0.05)
	for r in range(12, 0, -1):
		ci.draw_circle(lc, sz.x * 0.06 * r, C(st, "glow", 0.022), true, -1.0, false)
	if st.dress == "hatch":   # drifting smoke
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for i in range(40):
			var p := Vector2(rng.randf() * sz.x, rng.randf() * sz.y)
			ci.draw_circle(p, 20 + rng.randf() * 50, Color(1, 1, 1, 0.012), true, -1.0, false)
	for i in range(6):   # vignette
		var g: float = 6.0 + i * 6.0
		ci.draw_rect(Rect2(0, 0, sz.x, g), Color(0, 0, 0, 0.05))
		ci.draw_rect(Rect2(0, sz.y - g, sz.x, g), Color(0, 0, 0, 0.06))
		ci.draw_rect(Rect2(0, 0, g, sz.y), Color(0, 0, 0, 0.04))
		ci.draw_rect(Rect2(sz.x - g, 0, g, sz.y), Color(0, 0, 0, 0.04))


## A panel in the style's dress. `hero` panels get the full ornament and a heading.
func _panel(ci: CanvasItem, st: Dictionary, r: Rect2, hero: bool = false, title: String = "") -> void:
	ci.draw_rect(r.grow(2), Color(0, 0, 0, 0.5))   # drop
	match st.dress:
		"pips":
			Art.rbox(ci, r, C(st, "panel"), C(st, "line_dim"), 3)
			# felt grain
			for y in range(int(r.position.y) + 2, int(r.end.y) - 2, 2):
				ci.draw_rect(Rect2(r.position.x + 2, y, r.size.x - 4, 1), Color(0, 0, 0, 0.08))
			Art.rbox(ci, r.grow(-3), Color(0, 0, 0, 0), C(st, "line", 0.55 if hero else 0.3), 2)
			if hero:
				var suits := ["S", "H", "D", "C"]
				var at := [r.position + Vector2(8, 8), Vector2(r.end.x - 13, r.position.y + 8), Vector2(r.position.x + 8, r.end.y - 13), r.end - Vector2(13, 13)]
				for k in range(4):
					_suit(ci, at[k], suits[k], C(st, "accent") if suits[k] in ["H", "D"] else C(st, "text", 0.85))
		"hatch":
			Art.rbox(ci, r, C(st, "panel"), C(st, "line_dim"), 2)
			# a card back: fine diagonal hatch inside an inset border
			var inner := r.grow(-5)
			for x in range(int(inner.position.x - inner.size.y), int(inner.end.x), 4):
				var a := Vector2(x, inner.end.y)
				var b := Vector2(x + inner.size.y, inner.position.y)
				# clip by hand: walk the line in pixel steps inside `inner`
				for s in range(0, int(inner.size.y), 1):
					var p := a + Vector2(s, -s)
					if inner.has_point(p):
						ci.draw_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.025))
			Art.rbox(ci, inner, Color(0, 0, 0, 0), C(st, "line", 0.35 if hero else 0.2), 1)
			if hero:
				ci.draw_rect(Rect2(r.position.x + 5, r.position.y + 5, 2, 2), C(st, "accent"))
				ci.draw_rect(Rect2(r.end.x - 7, r.end.y - 7, 2, 2), C(st, "accent"))
		"velvet":
			Art.rbox(ci, r, C(st, "panel"), C(st, "line"), 3)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(r.position.x * 7 + r.position.y)
			for i in range(int(r.size.x * r.size.y / 18)):
				var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
				ci.draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(1, 1, 1, 0.03) if rng.randf() < 0.5 else Color(0, 0, 0, 0.12))
			# shading: light from above
			for i in range(8):
				ci.draw_rect(Rect2(r.position.x + 1, r.position.y + 1 + i * 2, r.size.x - 2, 2), Color(1, 1, 1, 0.012 * (8 - i)))
			Art.rbox(ci, r.grow(-3), Color(0, 0, 0, 0), C(st, "line", 0.5), 2)
			if hero:
				for k in range(4):
					var corner: Vector2 = [r.position + Vector2(4, 4), Vector2(r.end.x - 4, r.position.y + 4), Vector2(r.position.x + 4, r.end.y - 4), r.end - Vector2(4, 4)][k]
					var sx: float = 1.0 if k in [0, 2] else -1.0
					var sy: float = 1.0 if k in [0, 1] else -1.0
					_fan(ci, corner, Vector2(sx, sy), C(st, "gold"))
	if title != "":
		_heading(ci, st, Vector2(r.position.x + 14, r.position.y + 18), r.size.x - 28, title)


## A heading with the style's rule under it.
func _heading(ci: CanvasItem, st: Dictionary, at: Vector2, w: float, text: String) -> void:
	var f := P.font()
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	match st.dress:
		"pips":
			var cx: float = at.x + w / 2.0
			ci.draw_string(f, Vector2(cx - tw / 2.0, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "gold"))
			ci.draw_rect(Rect2(at.x, at.y + 4, w / 2.0 - 5, 1), C(st, "line", 0.6))
			ci.draw_rect(Rect2(cx + 5, at.y + 4, w / 2.0 - 5, 1), C(st, "line", 0.6))
			_diamond(ci, Vector2(cx, at.y + 4), 3, C(st, "accent"))
		"hatch":
			ci.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "text"))
			ci.draw_rect(Rect2(at.x, at.y + 4, 18, 1), C(st, "accent"))
			ci.draw_rect(Rect2(at.x + 20, at.y + 4, w - 20, 1), C(st, "line", 0.15))
		"velvet":
			var cx: float = at.x + w / 2.0
			ci.draw_string(f, Vector2(cx - tw / 2.0, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "gold"))
			ci.draw_rect(Rect2(cx - tw / 2.0 - 30, at.y + 3, 24, 1), C(st, "line"))
			ci.draw_rect(Rect2(cx - tw / 2.0 - 30, at.y + 5, 24, 1), C(st, "line", 0.5))
			ci.draw_rect(Rect2(cx + tw / 2.0 + 6, at.y + 3, 24, 1), C(st, "line"))
			ci.draw_rect(Rect2(cx + tw / 2.0 + 6, at.y + 5, 24, 1), C(st, "line", 0.5))


func _markers(ci: CanvasItem, st: Dictionary, r: Rect2) -> void:
	_panel(ci, st, r)
	var f := P.font()
	ci.draw_circle(r.position + Vector2(13, r.size.y / 2.0), 6, C(st, "gold"), true, -1.0, false)
	ci.draw_circle(r.position + Vector2(13, r.size.y / 2.0), 4, C(st, "gold").darkened(0.35), true, -1.0, false)
	ci.draw_string(f, r.position + Vector2(24, r.size.y / 2.0 + 3), "MARKERS", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "dim"))
	ci.draw_string(f, r.position + Vector2(78, r.size.y / 2.0 + 3), "12", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "gold"))
	var bar := Rect2(r.position + Vector2(98, r.size.y / 2.0 - 2), Vector2(r.size.x - 106, 4))
	ci.draw_rect(bar, Color(0, 0, 0, 0.5))
	ci.draw_rect(Rect2(bar.position, Vector2(bar.size.x * 0.6, 4)), C(st, "gold", 0.85))


func _tabs(ci: CanvasItem, st: Dictionary, r: Rect2, on: int) -> void:
	var f := P.font()
	var names := ["UNLOCKS", "STYLES", "GOALS"]
	var w: float = (r.size.x - 8) / 3.0
	for i in range(3):
		var tr := Rect2(r.position.x + i * (w + 4), r.position.y, w, r.size.y)
		var sel: bool = i == on
		match st.dress:
			"hatch":
				ci.draw_string(f, Vector2(tr.position.x + (w - f.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) / 2.0, tr.end.y - 5), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "text") if sel else C(st, "dim"))
				ci.draw_rect(Rect2(tr.position.x, tr.end.y - 1, w, 1), C(st, "accent") if sel else C(st, "line_dim"))
			_:
				Art.rbox(ci, tr, C(st, "panel_hi") if sel else C(st, "panel", 0.7), C(st, "line") if sel else C(st, "line_dim"), 2)
				ci.draw_string(f, Vector2(tr.position.x + (w - f.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) / 2.0, tr.end.y - 5), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "gold") if sel else C(st, "dim"))
				if sel and st.dress == "pips":
					_diamond(ci, Vector2(tr.get_center().x, tr.end.y), 2, C(st, "accent"))


## A Cage card: frame by rarity, the chip, its name and price.
func _item_card(ci: CanvasItem, st: Dictionary, r: Rect2, rarity: String, kind: String, nm: String, price: int) -> void:
	var f := P.font()
	var rc: Color = {"common": C(st, "line_dim").lightened(0.2), "rare": Color("#5fb6d8"), "legendary": C(st, "gold")}[rarity]
	match st.dress:
		"pips":   # a playing card: cream inner face
			Art.rbox(ci, r, Color("#0a120e"), rc, 3)
			Art.rbox(ci, r.grow(-3), C(st, "panel_hi"), Color(rc, 0.4), 2)
		"hatch":
			Art.rbox(ci, r, C(st, "bg"), rc, 2)
			Art.rbox(ci, r.grow(-3), Color(0, 0, 0, 0), Color(rc, 0.35), 1)
		"velvet":
			Art.rbox(ci, r, Color("#140608"), rc, 3)
			Art.rbox(ci, r.grow(-2), Color(0, 0, 0, 0), Color(rc, 0.45), 2)
	if rarity == "legendary":
		for g in range(3):
			Art.rbox(ci, r.grow(2 + g * 2), Color(0, 0, 0, 0), Color(rc, 0.12 - g * 0.035), 4)
	# rarity tag
	var tag: String = rarity.to_upper()
	var tw: float = f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	ci.draw_string(f, Vector2(r.position.x + (r.size.x - tw) / 2.0, r.position.y + 13), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, rc)
	# the chip
	var cc := Vector2(r.get_center().x, r.position.y + r.size.y * 0.44)
	ci.draw_circle(cc + Vector2(0, 3), 15, Color(0, 0, 0, 0.4), true, -1.0, false)
	Art.chip(ci, cc, 14, P.chip_color(kind), kind)
	# name
	var nw: float = f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	ci.draw_string(f, Vector2(r.position.x + (r.size.x - nw) / 2.0, r.end.y - 24), nm, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 6, 8, C(st, "text"))
	# price plate
	var pt := "$%d" % price
	var pw: float = f.get_string_size(pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10
	var pr := Rect2(r.get_center().x - pw / 2.0, r.end.y - 16, pw, 11)
	Art.rbox(ci, pr, C(st, "gold") if st.dress != "hatch" else C(st, "bg2"), C(st, "gold").darkened(0.3) if st.dress != "hatch" else C(st, "gold"), 2)
	ci.draw_string(f, pr.position + Vector2(5, 9), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#120a06") if st.dress != "hatch" else C(st, "gold"))


func _hud(ci: CanvasItem, st: Dictionary, r: Rect2) -> void:
	_panel(ci, st, r)
	var f := P.font()
	var y: float = r.get_center().y + 3
	ci.draw_string(f, Vector2(r.position.x + 10, y), "TAKE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "dim"))
	ci.draw_string(f, Vector2(r.position.x + 40, y), "0 / 8", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "text"))
	ci.draw_string(f, Vector2(r.position.x + 96, y), "NEED", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "dim"))
	ci.draw_string(f, Vector2(r.position.x + 126, y), "8", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "accent") if st.dress != "velvet" else C(st, "gold"))
	ci.draw_string(f, Vector2(r.position.x + 150, y), "$4", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "gold"))
	for i in range(6):   # balls left
		var bc := Vector2(r.end.x - 70 + i * 10, r.get_center().y)
		ci.draw_circle(bc, 3, C(st, "text") if i < 4 else C(st, "line_dim"), true, -1.0, false)


func _dialogue(ci: CanvasItem, st: Dictionary, r: Rect2) -> void:
	_panel(ci, st, r)
	var f := P.font()
	var pr := Rect2(r.position + Vector2(8, 8), Vector2(r.size.y - 16, r.size.y - 16))
	Art.rbox(ci, pr.grow(1), Color(0, 0, 0, 0.5), C(st, "line", 0.6), 2)
	Portraits.draw(ci, "Auntie Mei", pr)
	var x: float = pr.end.x + 10
	# name plate
	var nm := "AUNTIE MEI"
	var nw: float = f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10
	Art.rbox(ci, Rect2(x, r.position.y + 8, nw, 11), C(st, "accent", 0.9) if st.dress != "velvet" else C(st, "accent"), Color(0, 0, 0, 0), 2)
	ci.draw_string(f, Vector2(x + 5, r.position.y + 17), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "text"))
	var lines := ["Every $5 you keep earns $1", "after each table, up to $5.", "That's interest."]
	for i in range(lines.size()):
		ci.draw_string(f, Vector2(x, r.position.y + 32 + i * 11), lines[i].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x - 8, 8, C(st, "text"))


func _toast(ci: CanvasItem, st: Dictionary, r: Rect2) -> void:
	var f := P.font()
	Art.rbox(ci, r, Color(0, 0, 0, 0.75), C(st, "gold"), 3)
	Art.rbox(ci, r.grow(-2), Color(0, 0, 0, 0), C(st, "gold", 0.3), 2)
	_suit(ci, r.position + Vector2(9, r.size.y / 2.0 - 2.5), "S", C(st, "gold"))
	ci.draw_string(f, r.position + Vector2(22, 13), "FEAT: HIGH ROLLER", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "gold"))
	ci.draw_string(f, r.position + Vector2(22, 24), "+2 MARKERS", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "text"))


func _button(ci: CanvasItem, st: Dictionary, r: Rect2, text: String, kind: String) -> void:
	var f := P.font()
	var tf := P.title_font()
	var big: bool = kind == "primary"
	var fnt: Font = tf if big else f
	var fs: int = 16 if big else 8
	var tw: float = fnt.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var tp := Vector2(r.position.x + (r.size.x - tw) / 2.0, r.get_center().y + (6 if big else 3))
	match kind:
		"primary":
			match st.dress:
				"pips":
					Art.rbox(ci, r, C(st, "panel_hi"), C(st, "gold"), 3, 2)
					Art.rbox(ci, r.grow(-4), Color(0, 0, 0, 0), C(st, "gold", 0.35), 2)
					_suit(ci, Vector2(r.position.x + 12, r.get_center().y - 2.5), "S", C(st, "gold"))
					_suit(ci, Vector2(r.end.x - 17, r.get_center().y - 2.5), "H", C(st, "accent"))
				"hatch":
					Art.rbox(ci, r, C(st, "gold"), C(st, "gold").lightened(0.3), 2)
					ci.draw_rect(Rect2(r.position.x + 2, r.end.y - 3, r.size.x - 4, 1), Color(0, 0, 0, 0.25))
				"velvet":
					Art.rbox(ci, r, C(st, "accent").darkened(0.2), C(st, "gold"), 3, 2)
					Art.rbox(ci, r.grow(-3), Color(0, 0, 0, 0), C(st, "gold", 0.5), 2)
					_fan(ci, r.position + Vector2(5, 5), Vector2(1, 1), C(st, "gold"))
					_fan(ci, r.end - Vector2(5, 5), Vector2(-1, -1), C(st, "gold"))
			ci.draw_string(fnt, tp + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.5))
			ci.draw_string(fnt, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#140c06") if st.dress == "hatch" else C(st, "text"))
		"secondary":
			Art.rbox(ci, r, C(st, "panel"), C(st, "line", 0.7), 2)
			ci.draw_string(fnt, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, C(st, "text"))
		"disabled":
			Art.rbox(ci, r, Color(0, 0, 0, 0.4), C(st, "line_dim", 0.6), 2)
			ci.draw_string(fnt, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, C(st, "dim", 0.5))
		"link":
			ci.draw_string(fnt, Vector2(r.position.x + 12, r.get_center().y + 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, C(st, "text"))
			_diamond(ci, Vector2(r.position.x + 4, r.get_center().y), 2, C(st, "accent2"))
			ci.draw_rect(Rect2(r.position.x + 12, r.get_center().y + 6, f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 1), C(st, "line", 0.35))


## The style's palette as labelled swatches.
func _swatches(ci: CanvasItem, st: Dictionary, r: Rect2) -> void:
	var f := P.font()
	var keys := ["bg", "panel", "panel_hi", "line", "gold", "text", "dim", "accent"]
	var w: float = r.size.x / keys.size()
	for i in range(keys.size()):
		var sr := Rect2(r.position.x + i * w + 2, r.position.y, w - 4, r.size.y - 14)
		ci.draw_rect(sr, C(st, keys[i]))
		ci.draw_rect(sr, Color(1, 1, 1, 0.15), false, 1.0)
		ci.draw_string(f, Vector2(sr.position.x, r.end.y - 3), keys[i].replace("panel_hi", "hi").to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - 2, 8, C(st, "dim"))


# --- Ornaments --------------------------------------------------------------------------------

## A 5x5 card suit. S spade, H heart, D diamond, C club.
func _suit(ci: CanvasItem, at: Vector2, s: String, col: Color) -> void:
	var rows: Array = {
		"S": ["..#..", ".###.", "#####", "#####", "..#.."],
		"H": [".#.#.", "#####", "#####", ".###.", "..#.."],
		"D": ["..#..", ".###.", "#####", ".###.", "..#.."],
		"C": [".###.", "#####", "#####", "..#..", ".###."],
	}[s]
	for y in range(5):
		for x in range(5):
			if rows[y][x] == "#":
				ci.draw_rect(Rect2(at.floor() + Vector2(x, y), Vector2(1, 1)), col)


func _diamond(ci: CanvasItem, c: Vector2, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		var w: int = r - absi(dy)
		ci.draw_rect(Rect2(c.x - w, c.y + dy, w * 2 + 1, 1), col)


## An art-deco corner fan: three stepped arcs from the corner.
func _fan(ci: CanvasItem, corner: Vector2, dir: Vector2, col: Color) -> void:
	for k in range(3):
		var rr: float = 3.0 + k * 3.0
		for a in range(0, 10):
			var t: float = a / 9.0 * PI / 2.0
			var p := corner + Vector2(cos(t) * rr * dir.x, sin(t) * rr * dir.y)
			ci.draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(col, 0.9 - k * 0.25))


# --- Font sheet -------------------------------------------------------------------------------

func _load_font(path: String) -> Font:
	var ff := FontFile.new()
	if ff.load_dynamic_font(path) != OK:
		return null
	ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	ff.hinting = TextServer.HINTING_NONE
	ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return ff


func _font_sheet(ci: CanvasItem, sz: Vector2) -> void:
	var st: Dictionary = STYLES.A_green_baize
	_backdrop(ci, st, sz)
	var sk := P.font()
	var ps := P.title_font()
	var tight := FontVariation.new()
	tight.base_font = sk
	tight.spacing_glyph = -1
	tight.spacing_space = -1
	var rows := [
		["1  SILKSCREEN (TODAY)", sk, sk, 8, 8, true, 0],
		["2  SILKSCREEN, TUNED (TIGHTER TRACKING)", tight, tight, 8, 8, true, -1],
		["3  PRESS START 2P + SILKSCREEN (TODAY'S PAIRING)", ps, sk, 16, 8, true, 0],
	]
	for extra in [["4  PIXELIFY SANS", "PixelifySans.ttf", 16, 10], ["5  MICRO 5 (COMPACT LABELS)", "Micro5.ttf", 20, 10], ["6  JERSEY 10 (TITLES) + PIXELIFY (BODY)", "Jersey10.ttf", 20, 10], ["7  VT323 (TERMINAL)", "VT323.ttf", 20, 16]]:
		if not extra_fonts.has(extra[1]):
			continue
		var ff: Font = extra_fonts[extra[1]]
		var body: Font = ff
		if extra[1] == "Jersey10.ttf" and extra_fonts.has("PixelifySans.ttf"):
			body = extra_fonts["PixelifySans.ttf"]
		rows.append([extra[0], ff, body, extra[2], extra[3], false, 0])
	var y := 16.0
	for row in rows:
		var r := Rect2(12, y, sz.x - 24, 66)
		Art.rbox(ci, r, C(st, "panel"), C(st, "line_dim"), 3)
		ci.draw_string(sk, Vector2(r.position.x + 8, r.position.y + 11), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C(st, "dim"))
		var tfnt: Font = row[1]
		var bfnt: Font = row[2]
		var caps: bool = row[5]
		var title: String = "ROULETTER" if caps else "Rouletter"
		ci.draw_string(tfnt, Vector2(r.position.x + 8, r.position.y + 34), title, HORIZONTAL_ALIGNMENT_LEFT, -1, row[3], C(st, "gold"))
		var tw: float = tfnt.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, row[3]).x
		ci.draw_string(tfnt, Vector2(r.position.x + 20 + tw, r.position.y + 34), "TAKE 1.25M / 2.00M", HORIZONTAL_ALIGNMENT_LEFT, -1, row[3], C(st, "text"))
		var body_t: String = "Every $5 you keep earns $1 after each table, up to $5. That's interest."
		if caps:
			body_t = body_t.to_upper()
		ci.draw_string(bfnt, Vector2(r.position.x + 8, r.position.y + 54), body_t, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16, row[4], C(st, "text"))
		y += 70.0
