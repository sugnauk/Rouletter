extends Control
## The end of the guided night: the nine lessons on one card, ticked off one by one, and the button
## that lets you loose. SPIN / Enter / a tap on the button closes it.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const Controls := preload("res://core/controls.gd")

signal closed

var goals: Array = []    ## [title, line] each
var foot := ""           ## the line under the list
var btn: Button
var t := 0.0
var _shown := 0
const EACH := 0.16


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	btn = P.button(self, "MY TURN", close, Vector2(120, 24))
	P.gold_button(btn, true)
	_place()


func _panel() -> Rect2:
	var need: float = 0.0
	for g in goals:
		need = maxf(need, _wide(g[1]))
	var w: float = P.W - 12.0 if P.portrait else clampf(_sub_x() + need + 14.0, 430.0, P.W - 12.0)
	var h: float = 62.0 + goals.size() * _row() + 30.0
	return Rect2(((Vector2(P.W, P.H) - Vector2(w, h)) / 2.0).round(), Vector2(w, h))


func _wide(s: String) -> float:
	return P.read_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, P.read_size()).x


## Where the lines start: past the widest title.
func _sub_x() -> float:
	var w := 0.0
	for g in goals:
		w = maxf(w, _wide(g[0]))
	return 30.0 + w + 14.0


func _row() -> float:
	var one: float = P.read_font().get_height(P.read_size()) + 4.0
	return minf(one * (2.0 if P.portrait else 1.0), (P.H - 100.0) / maxf(1.0, goals.size()))


func _place() -> void:
	var r := _panel()
	P.place(btn, Vector2(r.get_center().x - 60.0, r.end.y - 31.0), Vector2(120, 24))


func close() -> void:
	closed.emit()


func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]) or Controls.action_of(e) == "spin":
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	t += delta
	var n: int = clampi(int((t - 0.3) / EACH), 0, goals.size())
	if n > _shown:
		_shown = n
		Sfx.play("chip_place", 0.9 + 0.05 * n)
	_place()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-4000, -4000, 9000, 9000), Color(0, 0, 0, 0.62))
	var r := _panel()
	Art.rbox(self, Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 8)
	Art.rbox(self, r, Color("#f8f0de"), Color("#1a1410"), 8, 2)
	var ink := Color("#1a1410")
	Art.text(self, P.title_font(), Vector2(r.get_center().x, r.position.y + 22.0), "NIGHT ONE, DONE", 20, Color("#a8232f"), true)
	var f: Font = P.read_font()
	var fs: int = P.read_size()
	var row: float = _row()
	var two: bool = P.portrait
	var y: float = r.position.y + 32.0
	for i in goals.size():
		var on: bool = i < _shown
		var mid: float = y + (f.get_height(fs) + 2.0) / 2.0
		var tick := Vector2(r.position.x + 18.0, mid)
		draw_circle(tick, 5.0, P.GOOD.darkened(0.25) if on else Color(ink, 0.15))
		if on:
			draw_polyline(PackedVector2Array([tick + Vector2(-2.5, 0), tick + Vector2(-0.5, 2.5), tick + Vector2(3, -2.5)]), Color.WHITE, 1.5)
			var base: float = y + f.get_ascent(fs)
			draw_string(f, Vector2(r.position.x + 30.0, base).round(), str(goals[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#7a1a24"))
			var sub := Vector2(r.position.x + 30.0, base + f.get_height(fs)) if two else Vector2(r.position.x + _sub_x(), base)
			draw_string(f, sub.round(), str(goals[i][1]), HORIZONTAL_ALIGNMENT_LEFT, r.end.x - sub.x - 6.0, fs, ink)
		y += row
	draw_string(f, Vector2(r.position.x, y + 4.0 + f.get_ascent(fs)).round(), foot, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color("#7a5a10"))
	Guides.draw(self, Guides.WEI, Vector2(r.position.x + 30.0, r.end.y + 2.0), 1.15, "wink", t, false, false)
	Guides.draw(self, Guides.MEI, Vector2(r.end.x - 30.0, r.end.y + 2.0), 1.15, "smile", t + 0.6, false, true)
