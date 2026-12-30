extends Control
## A trailer close-up of one item: it drops in, lands with a ring, and its name, rarity and what
## it does (the game's own words) come up beside it. Only the trailer uses it.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Content := preload("res://core/content.gd")

var id := ""
var kind := ""
var rarity := ""
var title := ""
var lines: PackedStringArray = []
var tint := Color.WHITE
var t := 0.0


func show_item(item: String) -> void:
	id = item
	kind = id.get_slice(":", 1) if id.begins_with("ball:") else id
	var d: Dictionary = Content.BALLS[kind] if id.begins_with("ball:") else Content.CHIPS[kind]
	rarity = d.rarity if id.begins_with("ball:") else Content.rarity_of(kind)
	title = str(d.name).to_upper()
	tint = Color("#e052c8") if rarity == "mythic" else P.GOLD
	# The description, broken into lines that fit beside the item.
	var f: Font = P.title_font()
	var line := ""
	for w in str(d.desc).to_upper().split(" "):
		var next: String = w if line == "" else line + " " + w
		if f.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 350.0:
			lines.append(line)
			line = w
		else:
			line = next
	lines.append(line)
	size = Vector2(P.W, P.H)
	z_index = 200
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _in(from: float, length: float) -> float:
	return clampf((t - from) / length, 0.0, 1.0)


func _text(s: String, at: Vector2, sz: int, col: Color) -> void:
	draw_string(P.title_font(), at + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.7))
	draw_string(P.title_font(), at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _draw() -> void:
	var c := Vector2(138, 180)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#120a28"))
	for i in 14:   # slow rays behind the item
		var a: float = TAU * i / 14.0 + t * 0.35
		var col: Color = P.mythic(fposmod(i / 14.0 + t * 0.1, 1.0)) if rarity == "mythic" else tint
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 760.0, c + Vector2.from_angle(a + 0.2) * 760.0]), Color(col, 0.13))
	for i in 34:   # sparks drifting up
		var sx: float = fposmod(i * 97.3, 640.0)
		var sy: float = fposmod(i * 53.7 - t * (18.0 + i % 7 * 6.0), 360.0)
		draw_rect(Rect2(Vector2(sx, sy).round(), Vector2(2, 2)), Color(tint.lightened(0.4), 0.15 + 0.35 * absf(sin(t * 3.0 + i))))
	var fall: float = _in(0.0, 0.28)
	var hit: float = _in(0.28, 0.55)
	if hit > 0.0 and hit < 1.0:   # the ring it lands with
		draw_arc(c, 72.0 + 190.0 * hit, 0.0, TAU, 64, Color(tint.lightened(0.3), 1.0 - hit), 5.0 * (1.0 - hit) + 1.0)
	var squash: float = 1.0 + 0.14 * sin(hit * PI * 2.0) * (1.0 - hit) if hit > 0.0 else 1.0
	var at := c + Vector2(0, lerpf(-300.0, 0.0, fall * fall) + 4.0 * sin(t * 2.2) * hit)
	draw_set_transform(at, 0.0, Vector2(squash, 2.0 - squash))
	draw_circle(Vector2(0, 8), 72.0, Color(0, 0, 0, 0.35))
	if id.begins_with("ball:"):
		Art.ball(self, Vector2.ZERO, 60.0, kind, "", t + 0.01)
		for i in 12:   # rounder at this size: shade at the lower edge, light coming through
			draw_arc(Vector2.ZERO, 59.0 - i * 1.5, 0.1 + i * 0.03, PI * 0.95 - i * 0.03, 40, Color(0.05, 0.1, 0.3, 0.26 * (1.0 - i / 12.0)), 1.6)
		draw_arc(Vector2.ZERO, 46.0, PI * 0.15, PI * 0.42, 20, Color(1, 1, 1, 0.55), 5.0)
		draw_arc(Vector2.ZERO, 50.0, PI * 1.12, PI * 1.42, 20, Color(1, 1, 1, 0.8), 4.0)
		draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 72, Color(tint.lightened(0.5), 0.9), 2.0)
	else:
		Art.chip(self, Vector2.ZERO, 72.0, P.chip_color(kind), kind, 5)
	draw_set_transform(Vector2.ZERO)
	var x := 256.0
	var tag: float = _in(0.42, 0.18)
	if tag > 0.0:
		var word: String = rarity.to_upper() + ("  BALL" if id.begins_with("ball:") else "  CHIP")
		var tw: float = P.title_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_rect(Rect2(x, 98, (tw + 14.0) * tag, 24), tint)
		if tag >= 1.0:
			draw_string(P.title_font(), Vector2(x + 7, 119), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#120a28"))
	var slam: float = _in(0.55, 0.14)
	if slam > 0.0:
		var big: int = 48
		while P.title_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > 368.0:
			big -= 4
		_text(title, Vector2(x + (1.0 - slam) * 60.0, 174), big, Color(P.CREAM, slam))
	for i in lines.size():
		var show: float = _in(0.95 + i * 0.22, 0.2)
		if show > 0.0:
			_text(lines[i], Vector2(x, 204 + i * 24 + (1.0 - show) * 6.0), 16, Color(tint.lightened(0.35), show))
