extends Control
## Something free, offered in the Cage: the night's free chip, the "balls to spare" bonus, the
## Enforcer's stash. A centred box over a dimmed room holds the choices. A tap reads one; drag one
## OUT of the box (drop it anywhere outside) to take it. Nothing is taken by accident.
##   FreePick.open(parent, main, key, title, options, on_take(i), on_skip)
##   options: [{icon, head, name, line, card (InfoCard dict), rarity}]

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Token := preload("res://scenes/ui/token_button.gd")

var main
var key := ""                 ## what this box offers (the screen reopens it only when this changes)
var on_take: Callable
var on_skip: Callable
var box: Panel
var held := false             ## a choice is being dragged: the box's edge glows
var t := 0.0


static func open(parent: Control, main_ref, key_in: String, title: String, options: Array, take: Callable, skip: Callable = Callable()):
	var fp = load("res://scenes/ui/free_pick.gd").new()
	fp.main = main_ref
	fp.key = key_in
	fp.on_take = take
	fp.on_skip = skip
	fp.z_index = 40
	parent.add_child(fp)
	fp._build(title, options)
	return fp


func close() -> void:
	if main != null:
		main.hide_card()
	queue_free()


func _build(title: String, options: Array) -> void:
	P.place(self, Vector2.ZERO, Vector2(P.W, P.H))
	mouse_filter = Control.MOUSE_FILTER_STOP   # the room under it waits
	var col_w := 92.0
	var bw: float = minf(P.W - 24.0, maxf(240.0, options.size() * (col_w + 10.0) + 30.0))
	var bh: float = 172.0 if P.portrait else 158.0
	box = Panel.new()
	Art.card_panel(box, P.GOLD)
	P.place(box, ((Vector2(P.W, P.H) - Vector2(bw, bh)) / 2.0).floor(), Vector2(bw, bh))
	add_child(box)
	var tl := P.label(box, title, P.FONT, P.GOLD)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	P.place(tl, Vector2(0, 8), Vector2(bw, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	P.place(row, Vector2(0, 26), Vector2(bw, bh - 54))
	box.add_child(row)
	for i in range(options.size()):
		var o: Dictionary = options[i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.custom_minimum_size = Vector2(col_w, 0)
		row.add_child(col)
		var h := P.label(col, str(o.get("head", "")), P.FONT_SMALL, P.CYAN)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var tok = Token.new(str(o.get("icon", "")), Vector2(46, 46))
		tok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tok.rarity = str(o.get("rarity", "common"))
		tok.drag_data = {"free": i}
		tok.drag_started = func(): held = true
		var card: Dictionary = o.get("card", {})
		tok.hover_target = func(_s):
			if not card.is_empty():
				main.card_near(tok, card)
		tok.hover_exit = main.hide_card
		tok.pressed.connect(func(): tok.hover_target.call(tok))   # a tap reads it
		col.add_child(tok)
		var n := P.label(col, str(o.get("name", "")), P.FONT_SMALL, P.CREAM)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(col_w, 0)
		var ln := P.label(col, str(o.get("line", "")), P.FONT_SMALL, P.DIM)
		ln.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ln.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ln.custom_minimum_size = Vector2(col_w, 0)
		ln.max_lines_visible = 2
	var foot := P.label(box, "Drag one out of the box to take it.", P.FONT_SMALL, P.GOOD.lerp(P.CREAM, 0.4))
	P.place(foot, Vector2(10, bh - 20), Vector2(bw - 90, 12))
	if on_skip.is_valid():
		var sk := P.button(box, "No thanks", func():
			var cb := on_skip
			close()
			cb.call(), Vector2(70, 16), P.FONT_SMALL)
		P.place(sk, Vector2(bw - 78, bh - 22))


## The box's rect in this overlay's space.
func box_rect() -> Rect2:
	return Rect2(box.position, box.size) if box != null else Rect2()


## Drops are taken only outside the box (dropped back inside, it snaps home).
func _can_drop_data(at: Vector2, data) -> bool:
	return data is Dictionary and data.has("free") and not box_rect().has_point(at)


func _drop_data(at: Vector2, data) -> void:
	take(int(data.free), at)


## Take choice `i` (what a drop outside the box does), then close.
func take(i: int, at: Vector2 = Vector2(-1, -1)) -> void:
	held = false
	var cb := on_take
	if main != null and at.x >= 0.0:
		main.fx.burst(main.fx.local(get_global_transform() * at), 26, [P.GOLD, P.CREAM, P.GOOD], 130.0)
	close()
	if cb.is_valid():
		cb.call(i)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		held = false


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2(-400, -400), Vector2(P.W + 800, P.H + 800)), Color(0.02, 0.01, 0.03, 0.62))
	if held:   # holding one: the box's edge glows, and the room says where to let go
		var glow: float = 0.55 + 0.45 * sin(t * 7.0)
		var r := box_rect().grow(3.0)
		Art.rbox(self, r, Color(0, 0, 0, 0), Color(P.GOOD, glow), 6, 2)
		Art.text(self, P.font(), Vector2(P.W / 2.0, r.end.y + 16), "LET GO OUTSIDE THE BOX TO TAKE IT", 8, Color(P.GOOD, 0.6 + 0.4 * glow), true)
