extends Control
## The nudge: the ball has landed, and a few pockets either side of it are in reach. One cell a
## pocket, in wheel order, each with what the spin would score there (balls, rules and Tricks
## counted) and what it costs. Tap a cell to send the ball there; the one it's in leaves it be.
##   Left / Right  move along    SPIN or Enter  take it    Esc  leave the ball where it is
## The table screen opens it only when a pocket in reach scores more (run_table.gd: nudge_worth).

signal picked(d: int)

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Controls := preload("res://core/controls.gd")

const GUARD := 0.25   ## a tap meant to hurry the wheel mustn't make the choice

var main
var board
var options: Array = []
var left := 0                  ## nudges in hand
var sel := 0                   ## the cell that's lit (an index into options)
var on_show: Callable          ## called with the pocket the lit cell means, so the wheel and felt can mark it
var t := 0.0
var _cells: Array = []         ## Rect2 per option
var _done := false


func _init() -> void:
	z_index = 30
	mouse_filter = Control.MOUSE_FILTER_STOP


func open(main_ref, board_in, options_in: Array, left_in: int, rect: Rect2) -> void:
	main = main_ref
	board = board_in
	options = options_in
	left = left_in
	P.place(self, rect.position, rect.size)
	var n: int = options.size()
	var gap := 2.0
	var top: float = _head_h()
	var w: float = minf(64.0, (size.x - 12.0 - gap * (n - 1)) / n)
	var x: float = floor((size.x - w * n - gap * (n - 1)) / 2.0)
	for i in n:
		_cells.append(Rect2(floor(x + i * (w + gap)), top, floor(w), size.y - top - 6.0))
		if options[i].d == 0:
			sel = i
	_show()


func _head_h() -> float:
	return 9.0 + P.label_size()


func _show() -> void:
	if on_show.is_valid():
		on_show.call(int(options[sel].pocket))
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _choose(i: int) -> void:
	if _done or t < GUARD:
		return
	_done = true
	picked.emit(int(options[i].d))


func _at(p: Vector2) -> int:
	for i in _cells.size():
		if _cells[i].grow(1.0).has_point(p):
			return i
	return -1


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var i := _at(e.position)
		if i >= 0 and i != sel:
			sel = i
			_show()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			var j := _at(e.position)
			if j >= 0:
				sel = j
				_show()
				_choose(j)
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			leave()
	accept_event()


## The cell that scores most, for the coach's pointer.
func best_cell() -> Rect2:
	var b := 0
	for i in options.size():
		if options[i].take > options[b].take:
			b = i
	return get_global_transform() * _cells[b]


## Not this time: the ball stays where it fell.
func leave() -> void:
	for i in options.size():
		if options[i].d == 0:
			_choose(i)


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or main.dialogue.is_open() or main.pause.visible:
		return
	if not (e is InputEventKey and e.pressed):
		return
	var was := sel
	match e.keycode:
		KEY_LEFT, KEY_A:
			sel = maxi(0, sel - 1)
		KEY_RIGHT, KEY_D:
			sel = mini(options.size() - 1, sel + 1)
		KEY_ENTER, KEY_KP_ENTER:
			if not e.echo:
				_choose(sel)
		KEY_ESCAPE:
			leave()
		_:
			if Controls.action_of(e) != "spin":
				return
			if not e.echo:
				_choose(sel)
	if sel != was:
		Sfx.play("tick")
		_show()
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var f := P.font()
	var tf := P.title_font()
	var ls: float = P.label_size()
	Art.card(self, Rect2(Vector2.ZERO, size), P.K_GOLD, 1.0, 6, false, Color(0.05, 0.03, 0.04, 0.96))
	Art.text(self, f, Vector2(size.x / 2.0, 5.0 + ls), "NUDGE THE BALL?  %d LEFT" % left, P.FONT_SMALL, P.K_GOLD, true)
	var here: Dictionary = {}
	for o in options:
		if o.d == 0:
			here = o
	for i in options.size():
		var o: Dictionary = options[i]
		var r: Rect2 = _cells[i]
		var on: bool = i == sel
		var better: bool = o.d != 0 and (o.take > here.take + 0.5 or (o.take >= here.take and o.cash > here.cash))
		var edge: Color = P.GOOD if o.pays else (P.K_GOLD if better else P.K_DIM)
		if on:
			edge = P.K_CREAM
		Art.card(self, r, edge, 1.0 if on or better or o.pays or o.d == 0 else 0.55, 4, false, Color(0.12, 0.08, 0.09, 1.0) if not on else Color(0.22, 0.15, 0.12, 1.0))
		var cx: float = r.get_center().x
		# The pocket, in its own colour.
		var nh: float = clampf(r.size.y * 0.34, 14.0, 26.0)
		var pl := Rect2(r.position.x + 3, r.position.y + 3, r.size.x - 6, nh)
		draw_rect(pl, P.pocket_of(board, o.pocket))
		var lab: String = board.label(o.pocket)
		var ns: int = Art.fit_size(tf, [lab], int(nh * 0.7), pl.size.x - 4.0, 8)
		Art.text(self, tf, Vector2(cx, Art.baseline_for(tf, ns, pl.get_center().y + 2.0)), lab, ns, P.K_CREAM, true)
		# What it scores there.
		var y: float = pl.end.y + ls + 3.0
		var worth: String = "+" + P.num_short(o.take) if o.take > 0.0 else "0"
		var ws: int = Art.fit_size(f, [worth], 8, r.size.x - 4.0, 6)
		Art.text(self, f, Vector2(cx, y), worth, ws, P.GOOD if o.pays else (P.K_GOLD if better else P.K_DIM.lightened(0.2)), true)
		y += ls + 2.0
		var more := "PAYS" if o.pays else ("+$%d" % o.cash if o.cash > 0 else ("LV +%d" % o.grown if o.grown > 0 else ""))
		if more != "" and y < r.end.y - 5.0:
			Art.text(self, f, Vector2(cx, y), more, Art.fit_size(f, [more], 8, r.size.x - 4.0, 6), P.GOOD if o.pays else P.K_CREAM, true)
		# What it costs: a pip a nudge; the ball sits on the pocket it's in.
		if o.d == 0:
			Art.ball(self, Vector2(cx, r.end.y - 5.0), 3.0, "ivory")
		else:
			var c: int = absi(o.d)
			for q in c:
				draw_circle(Vector2(cx + (q - (c - 1) / 2.0) * 6.0, r.end.y - 5.0), 2.0, P.K_GOLD if better or on else P.K_DIM)
