extends Button
## A square pixel token: an icon (or chip) on a little velvet tile, with an optional badge and
## price tag. Used for the rack, bet denominations, House Rules and shop stock.
## Hover text goes to `hover_target` (a Callable taking the String) instead of OS tooltips.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")

var icon_id := ""
var chip_value := 0          ## > 0: draw a denomination chip instead of an icon
var badge := ""
var price := ""
var hover_text := ""
var selected := false
var dim := false
var rarity := "common"       ## "rare" (cyan frame) / "legendary" (shimmering gold frame)
var level := 0               ## > 1: a "LV n" tag on the token
var hover_target: Callable
var hover_exit: Callable      ## optional: called when the pointer leaves
var long_pressed: Callable    ## optional: a touch held for half a second (instead of a press)
var drag_data = null          ## optional: dragging this token hands this to a drop target (rack -> felt)
var drag_started: Callable    ## optional: called when a drag begins
var wobble := false           ## a gentle bob (Cage stock you can afford: "buy me")
var _hold := -1.0


func _init(id: String = "", sz: Vector2 = Vector2(24, 24)) -> void:
	icon_id = id
	custom_minimum_size = sz
	size = sz
	focus_mode = Control.FOCUS_NONE
	flat = true
	mouse_entered.connect(func():
		if hover_target.is_valid():
			hover_target.call(hover_text)
		queue_redraw())
	button_down.connect(func(): _hold = 0.0 if long_pressed.is_valid() else -1.0)
	button_up.connect(func(): _hold = -1.0)
	mouse_exited.connect(func():
		if hover_exit.is_valid():
			hover_exit.call()
		queue_redraw())


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var hot := is_hovered() and not disabled
	var bg: Color = P.PANEL_HI if not selected else Color("#3b2a12")
	if hot:
		bg = bg.lightened(0.1)
	var border: Color = P.GOLD if selected else (P.LINE if hot else P.LINE.darkened(0.55))
	Art.rbox(self, r, bg, border, 3)
	draw_rect(Rect2(3, 1, size.x - 6, 1), bg.lightened(0.2))
	var c := Vector2(size.x / 2.0, (size.y - (8 if price != "" else 0)) / 2.0).round()
	if hot and not disabled:
		c.y -= 1
	elif wobble:
		c.y -= round(absf(sin(Time.get_ticks_msec() / 380.0 + get_index() * 1.3)) * 1.5)
	if chip_value > 0:
		Art.chip(self, c, min(size.x, size.y) * 0.36, Art.denom_color(chip_value))
		Art.text(self, P.font(), c + Vector2(0, 3), str(chip_value), P.FONT_SMALL, P.BLACK if chip_value < 5 else P.CREAM, true)
	elif icon_id != "":
		Art.icon(self, icon_id, c, 1 if size.x < 34 else 2)
	if badge != "":
		var w := P.font().get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_SMALL).x
		Art.rbox(self, Rect2(size.x - w - 4, 0, w + 4, 9), P.RED, Color(0, 0, 0, 0), 2)
		draw_string(P.font(), Vector2(size.x - w - 2, 7), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_SMALL, P.CREAM)
	if price != "":
		Art.rbox(self, Rect2(1, size.y - 10, size.x - 2, 9), P.BLACK, Color(0, 0, 0, 0), 2)
		Art.text(self, P.font(), Vector2(size.x / 2.0, size.y - 3), price, P.FONT_SMALL, P.GOLD if not dim else P.DIM, true)
	if level > 1:
		Art.text(self, P.font(), Vector2(3, 8), "LV%d" % level, P.FONT_SMALL, P.GOOD)
	if rarity == "rare":
		Art.rbox(self, r.grow(-1), Color(0, 0, 0, 0), P.CYAN, 2)
		draw_rect(Rect2(3, 1, 3, 1), P.CYAN.lightened(0.5))
	elif rarity == "legendary":
		var t := Time.get_ticks_msec() / 1000.0
		Art.rbox(self, r.grow(-1), Color(0, 0, 0, 0), P.GOLD.lerp(P.CREAM, 0.5 + 0.5 * sin(t * 4.0)), 2)
		# A sparkle that walks around the frame.
		var per := 2.0 * (size.x + size.y)
		var d := fmod(t * 60.0, per)
		var p := Vector2(d, 0) if d < size.x else (Vector2(size.x - 1, d - size.x) if d < size.x + size.y else (Vector2(size.x - (d - size.x - size.y), size.y - 1) if d < 2 * size.x + size.y else Vector2(0, per - d)))
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color.WHITE)
	if disabled or dim:
		Art.rbox(self, r.grow(-1), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 2)


func _get_drag_data(_at: Vector2):
	if drag_data == null:
		return null
	_hold = -1.0
	var pv := Control.new()
	var id := icon_id
	pv.draw.connect(func():
		pv.draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.4), true, -1.0, false)
		Art.icon(pv, id, Vector2.ZERO, 1))
	set_drag_preview(pv)
	if drag_started.is_valid():
		drag_started.call()
	return drag_data


func _process(delta: float) -> void:
	if _hold >= 0.0:
		_hold += delta
		if _hold >= 0.5:
			_hold = -1.0
			if long_pressed.is_valid():
				long_pressed.call()
	if (rarity == "legendary" or wobble) and is_visible_in_tree():
		queue_redraw()
