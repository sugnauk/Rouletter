extends StyleBox
## The solid, pressable block every button and raised panel is cut from: a dark outline, a face
## with a lit top edge, and a thick lip under it. `sunk` pushes the face down onto the lip.

var face := Color("#4a3d7a")
var lip := Color("#2c2350")
var line := Color("#120b20")
var depth := 3.0
var radius := 4
var sunk := false
var shine := 0.18     ## how bright the lit top edge is

static var _cache := {}


static func make(face_in: Color, depth_in: float = 3.0, radius_in: int = 4, margin: int = 4, sunk_in: bool = false):
	var s = new()
	s.face = face_in
	s.lip = face_in.darkened(0.42)
	s.line = Color("#120b20") if face_in.get_luminance() < 0.75 else face_in.darkened(0.6)
	s.depth = depth_in
	s.radius = radius_in
	s.sunk = sunk_in
	s.content_margin_left = margin + 1
	s.content_margin_right = margin + 1
	var give: float = depth_in - 1.0 if sunk_in else 0.0
	s.content_margin_top = maxf(0.0, margin - 1.0) + give
	s.content_margin_bottom = maxf(0.0, margin - 1.0) + depth_in - give
	return s


static func _flat(col: Color, r: int) -> StyleBoxFlat:
	var key := [col, r]
	var sb: StyleBoxFlat = _cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(r)
		sb.corner_detail = 3
		sb.anti_aliasing = false
		if _cache.size() > 400:
			_cache.clear()
		_cache[key] = sb
	return sb


func _draw(ci: RID, r: Rect2) -> void:
	block(ci, r, face, lip, line, depth, radius, sunk, shine)


## The block, drawn anywhere (Art.block uses it for panels drawn by hand).
static func block(ci: RID, r: Rect2, face_c: Color, lip_c: Color, line_c: Color, d: float, rad: int, down: bool = false, lit: float = 0.18) -> void:
	_flat(line_c, rad + 1).draw(ci, r)
	var i := r.grow(-1.0)
	var push: float = d - 1.0 if down else 0.0
	if d > 0.0 and not down:
		_flat(lip_c, rad).draw(ci, i)
	var f := Rect2(i.position + Vector2(0, push), Vector2(i.size.x, i.size.y - (d if not down else push)))
	_flat(face_c, rad).draw(ci, f)
	if lit > 0.0 and f.size.x > rad * 2.0:
		RenderingServer.canvas_item_add_rect(ci, Rect2(f.position + Vector2(rad - 1, 0), Vector2(f.size.x - rad * 2.0 + 2.0, 1)), Color(1, 1, 1, lit if not down else lit * 0.4))
