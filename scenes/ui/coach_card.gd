extends Control
## Uncle Wei and Auntie Mei's card: a small note in a corner of the screen while they teach you
## (the guided first night, core/tutorial.gd, and the later lessons, core/lessons.gd). It never
## stops the game: nothing dims, clicks go through it (all but its own buttons), and it fades while
## you drag something. `main` hands it what to say every frame with sync(); {} puts it away.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Guides := preload("res://scenes/ui/guides.gd")

const INK := Color("#1a1410")
const PAPER := Color("#f8f0de")
const DO_COL := Color("#0c2a1c")
const DO_EDGE := Color("#4fbf8f")

signal pressed_ok
signal pressed_skip

var said := {}          ## what's showing: key, who, mood, title, goal, goals, text, do, button, skip
var ok_btn: Button
var skip_btn: Button
var box := Rect2()
var t := 0.0
var pop := 0.0          ## counts down as a new note pops in
var no := 0.0           ## counts down while a refused move shows
var no_text := ""
var bounce := 0.0       ## a nudge when a step has waited on you a while
var ticked := 0.0       ## counts down after a lesson is ticked off
var _sure := 0.0
var _lines: Array = []
var _do_lines: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	ok_btn = P.button(self, "GOT IT", func(): pressed_ok.emit(), Vector2(64, 16), P.FONT_SMALL)
	P.gold_button(ok_btn, true)
	skip_btn = P.button(self, "SKIP", _on_skip, Vector2(40, 12), P.FONT_SMALL)


## Two taps to skip, so one stray one doesn't.
func _on_skip() -> void:
	if _sure > 0.0:
		_sure = 0.0
		pressed_skip.emit()
		return
	_sure = 3.0
	_layout()


## Show `d` in `dock` (a rect of this layer; `top`: hang from its top edge, else stand on its foot).
func sync(d: Dictionary, dock: Rect2 = Rect2(), top: bool = false) -> void:
	if d.is_empty():
		if visible:
			visible = false
			said = {}
			no = 0.0
			_sure = 0.0
		return
	if d.get("key", "") != said.get("key", ""):
		pop = 0.25
		no = 0.0
		bounce = 0.0
		if int(d.get("goal", -1)) > int(said.get("goal", 99)):
			ticked = 1.2
	var changed: bool = d != said or dock != _dock or top != _top or not visible
	visible = true
	if changed:
		said = d.duplicate()
		_dock = dock
		_top = top
		_layout()


var _dock := Rect2()
var _top := false


## A move that isn't this step's: say so where you're already looking.
func refuse(text: String) -> void:
	if not visible or text == "":
		return
	no_text = text
	no = 2.6
	_layout()


static func wrap_words(text: String, font: Font, fs: int, w: float) -> Array:
	var out: Array = []
	var cur := ""
	for wd in text.split(" ", false):
		var trial: String = wd if cur == "" else cur + " " + wd
		if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			out.append(cur)
			cur = wd
		else:
			cur = trial
	if cur != "":
		out.append(cur)
	return out


const LEAD := 46.0    ## where the words start: the guide stands left of them


func _lh() -> float:
	return P.read_font().get_height(P.read_size()) + 2.0


func _layout() -> void:
	if said.is_empty() or ok_btn == null:
		return
	var f: Font = P.read_font()
	var fs: int = P.read_size()
	var w: float = _dock.size.x
	var tw: float = w - LEAD - 10.0
	_lines = wrap_words(str(said.get("text", "")), f, fs, tw)
	var todo: String = no_text if no > 0.0 else str(said.get("do", ""))
	_do_lines = wrap_words(todo, f, fs, tw - 12.0)
	ok_btn.visible = str(said.get("button", "")) != ""
	ok_btn.text = str(said.get("button", ""))
	P.place(ok_btn, Vector2.ZERO, Vector2(72, 17).max(ok_btn.get_combined_minimum_size()))   # (a button can be taller than asked)
	skip_btn.visible = bool(said.get("skip", true))
	skip_btn.text = "SURE?" if _sure > 0.0 else str(said.get("skip_text", "SKIP"))
	var h: float = _head() + _lines.size() * _lh() + 6.0
	if not _do_lines.is_empty():
		h += _do_lines.size() * _lh() + 7.0
	if ok_btn.visible:
		# Bottom right, clear of every line long enough to reach it (it's taller than a line).
		h += 8.0
		for i in _lines.size():
			if f.get_string_size(str(_lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > tw - ok_btn.size.x - 4.0:
				h = maxf(h, _head() + (i + 1) * _lh() + ok_btn.size.y + 10.0)
	h = maxf(h, 54.0)
	box = Rect2(_dock.position.x, _dock.position.y if _top else _dock.end.y - h, w, h).abs()
	box.position = box.position.round()
	var sw: float = maxf(40.0, P.font().get_string_size(skip_btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 12.0)
	P.place(skip_btn, Vector2.ZERO, Vector2(sw, _head() - 5.0))
	skip_btn.position = Vector2(box.end.x - skip_btn.size.x - 3.0, box.position.y + 2.0).round()
	ok_btn.position = (box.end - ok_btn.size - Vector2(5, 4)).round()
	queue_redraw()


func _head() -> float:
	return maxf(P.label_size() + 11.0, skip_btn.size.y + 4.0 if skip_btn != null else 0.0)


func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	pop = maxf(0.0, pop - delta)
	bounce = maxf(0.0, bounce - delta)
	ticked = maxf(0.0, ticked - delta)
	if _sure > 0.0:
		_sure -= delta
		if _sure <= 0.0:
			_layout()
	if no > 0.0:
		no -= delta
		if no <= 0.0:
			_layout()
	var faded: bool = get_viewport().gui_is_dragging()
	modulate.a = move_toward(modulate.a, 0.2 if faded else 1.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	if said.is_empty():
		return
	var off := Vector2.ZERO
	if no > 2.3:
		off.x = 3.0 * sin(no * 60.0)
	if bounce > 0.0:
		off.y = -3.0 * absf(sin(bounce * 9.0))
	var k: float = 1.0 - pop / 0.25
	var sc: float = 1.0 if pop <= 0.0 else lerpf(0.9, 1.0, 1.0 - pow(1.0 - k, 3.0)) + 0.04 * sin(k * PI)
	var c: Vector2 = box.get_center()
	draw_set_transform(c - c * sc + off, 0.0, Vector2(sc, sc))
	Art.rbox(self, Rect2(box.position + Vector2(2, 3), box.size), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), 6)
	Art.rbox(self, box, PAPER, INK, 6, 2)
	# The strip along the top: the lesson's name and the nine pips.
	var head: float = _head()
	var ls: int = P.label_size()
	var bar := Rect2(box.position + Vector2(2, 2), Vector2(box.size.x - 4.0, head - 3.0))
	Art.rbox(self, bar, Color("#2a1c33"), Color(0, 0, 0, 0), 4)
	var x: float = box.position.x + LEAD
	var title: String = str(said.get("title", ""))
	draw_string(P.font(), Vector2(x, bar.position.y + ls + 2.0).round(), title, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, P.GOLD)
	x += P.font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x + 9.0
	var goals: int = int(said.get("goals", 0))
	var at: int = int(said.get("goal", 0))
	if goals > 0 and x + goals * 7.0 < skip_btn.position.x - 4.0:
		for i in goals:
			var p := Vector2(x + i * 7.0, bar.get_center().y)
			if i < at:
				var fresh: bool = i == at - 1 and ticked > 0.0
				draw_circle(p, 2.5 + (3.0 * ticked if fresh else 0.0), P.GOOD)
			elif i == at:
				draw_circle(p, 2.5 + 0.6 * sin(t * 5.0), P.GOLD)
			else:
				draw_circle(p, 1.5, P.DIM)
	# The guide, standing in the corner of the card.
	var who: String = str(said.get("who", Guides.WEI))
	var mood: String = "no" if no > 0.0 else str(said.get("mood", "talk"))
	Guides.draw(self, who, Vector2(box.position.x + 24.0, box.end.y - 2.0), clampf(box.size.y / 64.0, 1.0, 1.25), mood, t, pop > 0.0 or no > 1.6, false)
	# Why, then what.
	var f: Font = P.read_font()
	var fs: int = P.read_size()
	var y: float = box.position.y + head + 1.0 + f.get_ascent(fs)
	for ln in _lines:
		draw_string(f, Vector2(box.position.x + LEAD, y).round(), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
		y += _lh()
	if not _do_lines.is_empty():
		var top: float = box.position.y + head + _lines.size() * _lh() + 3.0
		var pill := Rect2(box.position.x + LEAD - 4.0, top, box.size.x - LEAD - 2.0, _do_lines.size() * _lh() + 4.0)
		var bad: bool = no > 0.0
		Art.rbox(self, pill, Color("#4a1016") if bad else DO_COL, P.DANGER if bad else DO_EDGE.lerp(P.GOLD, 0.5 + 0.5 * sin(t * 4.0)), 3, 1)
		y = top + 2.0 + f.get_ascent(fs)
		for ln in _do_lines:
			draw_string(f, Vector2(pill.position.x + 6.0, y).round(), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffd9d9") if bad else Color("#d8f5e8"))
			y += _lh()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
