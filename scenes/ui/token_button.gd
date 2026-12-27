extends Button
## A square pixel token: an icon (or chip) on a little velvet tile, with an optional badge and
## price tag. Used for the rack, bet denominations, House Rules and shop stock.
## Hover text goes to `hover_target` (a Callable taking the String) instead of OS tooltips.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const DragGhost := preload("res://scenes/ui/drag_ghost.gd")

var icon_id := ""
var chip_value := 0          ## > 0: draw a denomination chip instead of an icon
var badge := ""
var price := ""
var price_kind := ""         ## "take": the tag reads as Take (the jar mark + number); "ball": it costs a ball for good
var ribbon := ""             ## optional dark ribbon across the top (the Pit Boss's BACK ROOM)
var no_ribbon := false       ## a small slot in a row (House Rules): the frame shows the rarity, no ribbon
var hover_text := ""
var selected := false
var dim := false
var rarity := "common"       ## "rare" (cyan frame) / "legendary" (shimmering gold frame) / "mythic" (prismatic)
var pick := false            ## Auntie Mei's pick: it fits the build the guides are steering you towards
var best := false            ## the coach's top buy for your build this visit (a gold BEST tag)
var mono := false            ## on a monochrome menu screen (the Casebook): grey, not warm, behind the icon
var level := 0               ## > 1: a "LV n" tag on the token
var hover_target: Callable
var hover_exit: Callable      ## optional: called when the pointer leaves
var long_pressed: Callable    ## optional: a touch held for half a second (instead of a press)
var drag_data = null          ## optional: dragging this token hands this to a drop target (rack -> felt)
var drag_started: Callable    ## optional: called when a drag begins
var drag_home: Callable       ## optional: the box (a global Rect2) it's dragged out of: the drag builds as it nears the edge
var drag_morph: Dictionary = {}   ## optional: what the dragged token turns into ({chip: kind} or {upgrade: id})
var lifted := false           ## being dragged: an empty slot shows where it came from
var bounce := 0.0             ## a squash-and-settle when it lands back in its slot
var wobble := false           ## a gentle bob (Cage stock you can afford: "buy me")
var art: Callable             ## optional: draws the token's picture instead of an icon (art.call(self, centre))
var stamp_at := -1.0          ## a sold item: when its SOLD stamp came down (-1: long ago)
var stamp_clock: Callable     ## ...on this clock (scenes/ui/cage_play.gd)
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
	if lifted:   # it's in your hand: just the empty slot, its outline marching
		var tl := Time.get_ticks_msec() / 1000.0
		Art.rbox(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 3)
		var per := 2.0 * (size.x + size.y)
		for k in range(int(per / 6.0)):
			var d: float = fmod(k * 6.0 + tl * 18.0, per)
			draw_rect(Rect2(_on_frame(d) - Vector2(1, 1), Vector2(2, 2)), Color(P.LINE, 0.45))
		return
	if bounce > 0.0:
		var bs: float = 1.0 + 0.18 * sin(bounce * 14.0) * bounce
		draw_set_transform(size / 2.0 * (1.0 - bs), 0.0, Vector2(bs, bs))
	var r := Rect2(Vector2.ZERO, size)
	var hot := is_hovered() and not disabled
	var bg: Color = (P.MONO_PANEL_HI if mono else P.PANEL_HI) if not selected else (P.GOLD.lightened(0.6) if P.LIGHT else Color("#3b2a12"))
	if hot:
		bg = bg.lightened(0.1)
	var line: Color = P.MONO_LINE if mono else P.LINE
	var border: Color = P.GOLD if selected else (line if hot else line.darkened(0.3 if mono else 0.55))
	var t := Time.get_ticks_msec() / 1000.0
	if rarity == "legendary" or rarity == "mythic":   # a soft halo just outside the token, breathing
		var hp: float = 0.5 + 0.5 * sin(t * 2.5)
		var hc: Color = P.GOLD if rarity == "legendary" else P.mythic()
		Art.rbox(self, r.grow(3), Color(hc, 0.10 + 0.10 * hp), Color(0, 0, 0, 0), 5)
		Art.rbox(self, r.grow(1.5), Color(hc, 0.12 + 0.12 * hp), Color(0, 0, 0, 0), 4)
	P.Chunk.block(get_canvas_item(), r, bg, bg.darkened(0.45), Color("#120b20") if not P.LIGHT else bg.darkened(0.6), 2.0, 3)
	if selected or hot:
		Art.rbox(self, r, Color(0, 0, 0, 0), border, 4)
	if rarity == "rare":   # a faint cyan wash behind the icon
		Art.rbox(self, r.grow(-2), Color(P.CYAN, 0.10), Color(0, 0, 0, 0), 2)
	elif rarity == "legendary" or rarity == "mythic":   # slowly turning light rays behind the icon
		var rc := Vector2(size.x / 2.0, (size.y - (8 if price != "" else 0)) / 2.0)
		var rl: float = minf(size.x, size.y) * 0.48
		for k in range(6):
			var a: float = t * 0.6 + k * TAU / 6.0
			var rcol: Color = P.GOLD if rarity == "legendary" else P.mythic(k / 6.0)
			draw_colored_polygon(PackedVector2Array([rc, rc + Vector2(cos(a - 0.16), sin(a - 0.16)) * rl, rc + Vector2(cos(a + 0.16), sin(a + 0.16)) * rl]), Color(rcol, 0.16))
	var c := Vector2(size.x / 2.0, (size.y - (8 if price != "" else 0)) / 2.0).round()
	if hot and not disabled:
		c.y -= 1
	elif wobble:
		c.y -= round(absf(sin(Time.get_ticks_msec() / 380.0 + get_index() * 1.3)) * 1.5)
	if chip_value > 0:
		Art.chip(self, c, min(size.x, size.y) * 0.36, Art.denom_color(chip_value))
		Art.text(self, P.font(), c + Vector2(0, 3), str(chip_value), P.FONT_SMALL, P.BLACK if chip_value < 5 else P.CREAM, true)
	elif art.is_valid():
		art.call(self, c)
	elif icon_id != "":
		Art.icon(self, icon_id, c, 1 if size.x < 34 else (3 if size.x >= 44 and size.y >= 44 and price == "" else 2))
	if badge != "":
		var w := P.font().get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var by: float = 5.0 if (ribbon_text(rarity) != "" and not no_ribbon) or ribbon != "" else 0.0   # under the rarity ribbon
		Art.rbox(self, Rect2(size.x - w - 4, by, w + 4, 9), P.RED, Color(0, 0, 0, 0), 2)
		draw_string(P.font(), Vector2(size.x - w - 2, by + 7), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_SMALL, P.CREAM)
	if price != "":
		Art.rbox(self, Rect2(1, size.y - 10, size.x - 2, 9), P.BLACK, Color(0, 0, 0, 0), 2)
		if price_kind == "take" and price != "SOLD":   # Take has its own mark, like the dollar sign
			var n: String = price.replace(" TAKE", "").replace(" TK", "")
			Art.take_amount(self, P.font(), Vector2(size.x / 2.0, size.y - 3), n, P.FONT_SMALL, P.VIOLET.lightened(0.25) if not dim else P.DIM, true)
		elif price_kind == "ball" and price != "SOLD":   # a ball, struck off for good
			var bc := Vector2(size.x / 2.0 - 6.0, size.y - 5.5)
			Art.ball(self, bc, 3.0, "ivory")
			Art.text(self, P.font(), Vector2(bc.x + 5.0, size.y - 3), "-1", P.FONT_SMALL, P.DANGER if not dim else P.DIM)
		elif price != "SOLD":   # (sold: the stamp says so)
			Art.text(self, P.font(), Vector2(size.x / 2.0, size.y - 3), price, P.FONT_SMALL, P.GOLD if not dim else P.DIM, true)
	var rib: String = ribbon if ribbon != "" else ("" if no_ribbon else ribbon_text(rarity))   # a custom ribbon (BACK ROOM) takes the rarity's place
	if level > 1:
		Art.text(self, P.font(), Vector2(3, 8 + (5 if rib != "" else 0)), "LV%d" % level, P.FONT_SMALL, P.GOOD)
	if rarity == "rare":
		_draw_rare(r, t)
	elif rarity == "legendary" or rarity == "mythic":
		_draw_legendary(r, t)
	if rib != "":
		_draw_ribbon(rib, P.VIOLET.lightened(0.2) if ribbon != "" else P.rarity_col(rarity))
	if pick or best:   # a jade PICK tag along the bottom edge, gently pulsing; gold for the BEST buy
		var pp: float = 0.5 + 0.5 * sin(t * 4.0)
		var tc: Color = P.GOLD if best else Color("#4fbf8f")
		var word: String = "BEST" if best else "PICK"
		Art.rbox(self, r.grow(1.0 + pp), Color(0, 0, 0, 0), Color(tc, 0.5 + 0.5 * pp), 4)
		var font := P.font()
		var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 6
		var tr := Rect2(floor((size.x - tw) / 2.0), size.y - (19 if price != "" else 9), tw, 9)
		Art.rbox(self, tr, tc, tc.lightened(0.6), 2)
		draw_string(font, tr.position + Vector2(3, 7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#0c2a1c") if not best else Color("#2a1a04"))
	if disabled or dim:
		Art.rbox(self, r.grow(-1), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 2)
	if price == "SOLD":
		_draw_sold()


## Seconds since the stamp came down (a long time, for one that's been there all along).
func _stamp_age() -> float:
	return stamp_clock.call() - stamp_at if stamp_at >= 0.0 and stamp_clock.is_valid() else 99.0


## A red rubber stamp across a sold item, a little crooked. A new one comes down hard.
func _draw_sold() -> void:
	var word: String = preload("res://core/lang.gd").tr_text("SOLD")
	var font := P.font()
	var fs: int = 8
	var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var k: float = clampf(_stamp_age() / 0.14, 0.0, 1.0)
	var sc: float = minf(1.3, (size.x - 2.0) / (w + 8.0)) * lerpf(2.6, 1.0, k * k)
	draw_set_transform(Vector2(size.x / 2.0, size.y * 0.46), -0.22, Vector2(sc, sc))
	var b := Rect2(-w / 2.0 - 4.0, -7.0, w + 8.0, 13.0)
	draw_rect(b, Color(0.08, 0.02, 0.02, 0.8 * k))
	draw_rect(b, Color(P.RED.lightened(0.15), k), false, 1.5)
	draw_string(font, Vector2(-w / 2.0, 3.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(P.RED.lightened(0.3), k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## The word on a token's rarity ribbon ("" for plain ones).
static func ribbon_text(r: String) -> String:
	return {"rare": "RARE", "legendary": "LEGENDARY", "mythic": "MYTHIC"}.get(r, "")


## A tab across the top edge naming the rarity. It may overhang a narrow token a little.
func _draw_ribbon(text: String, col: Color) -> void:
	var font := P.font()
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 6
	var x: float = floor((size.x - w) / 2.0)
	var rr := Rect2(x, -5, w, 9)
	Art.rbox(self, rr.grow(1), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), 2)
	Art.rbox(self, rr, col, col.lightened(0.4), 2)
	draw_string(font, Vector2(x + 3, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#120a06"))


## Rare: a double cyan frame, a gem at each corner, and a shine that sweeps across every 3s.
func _draw_rare(r: Rect2, t: float) -> void:
	Art.rbox(self, r.grow(-1), Color(0, 0, 0, 0), P.CYAN, 2)
	Art.rbox(self, r.grow(-3), Color(0, 0, 0, 0), Color(P.CYAN, 0.35), 2)
	for cp in [Vector2(2, 2), Vector2(size.x - 3, 2), Vector2(2, size.y - 3), Vector2(size.x - 3, size.y - 3)]:
		draw_colored_polygon(PackedVector2Array([cp + Vector2(0, -2), cp + Vector2(2, 0), cp + Vector2(0, 2), cp + Vector2(-2, 0)]), P.CYAN.lightened(0.5))
	var ph: float = fmod(t, 3.0) / 0.6   # the shine crosses in 0.6s, then rests
	if ph < 1.0:
		var x0: float = -size.y + ph * (size.x + size.y)
		for i in range(int(size.y) - 4):
			var y: float = 2 + i
			for dx in [0.0, 1.0, 2.0]:
				var x: float = x0 + (size.y - y) + dx
				if x > 2 and x < size.x - 2:
					draw_rect(Rect2(x, y, 1, 1), Color(1, 1, 1, 0.22 if dx == 1.0 else 0.1))


## Legendary: a gold frame that glows, filigree corners, and a sparkle with a trail walking the
## frame while little stars twinkle round it.
func _draw_legendary(r: Rect2, t: float) -> void:
	var g: Color = P.GOLD.lerp(P.CREAM, 0.5 + 0.5 * sin(t * 4.0)) if rarity != "mythic" else P.mythic()
	Art.rbox(self, r.grow(-1), Color(0, 0, 0, 0), g, 2, 2)
	for corner in [[Vector2(1, 1), Vector2(1, 1)], [Vector2(size.x - 2, 1), Vector2(-1, 1)], [Vector2(1, size.y - 2), Vector2(1, -1)], [Vector2(size.x - 2, size.y - 2), Vector2(-1, -1)]]:
		var o: Vector2 = corner[0]
		var d: Vector2 = corner[1]
		draw_rect(Rect2(o + Vector2(minf(0, d.x * 6), minf(0, d.y)), Vector2(6, 1)).abs(), Color("#fff1b0"))
		draw_rect(Rect2(o + Vector2(minf(0, d.x), minf(0, d.y * 6)), Vector2(1, 6)).abs(), Color("#fff1b0"))
		draw_rect(Rect2(o + d * 3 - Vector2(0.5, 0.5), Vector2(1, 1)), P.CREAM)
	var per := 2.0 * (size.x + size.y)
	for k in range(5):   # the sparkle and its trail
		var d: float = fmod(t * 60.0 - k * 3.0 + per, per)
		var p := _on_frame(d)
		var a: float = 1.0 - k * 0.2
		var sz: float = 3.0 if k == 0 else 1.0
		draw_rect(Rect2(p - Vector2(sz / 2.0, sz / 2.0), Vector2(sz, sz)), Color(1, 1, 1, a))
	for k in range(3):   # twinkling stars that blink in and out around the token
		var ph: float = fmod(t * 0.9 + k * 0.37, 1.0)
		var tw: float = sin(ph * PI)
		if tw < 0.2:
			continue
		var sp := _on_frame(fmod((k * 0.31 + floor(t * 0.9 + k * 0.37) * 0.53) * per, per))
		var col := Color(1, 0.95, 0.7, tw)
		draw_rect(Rect2(sp + Vector2(-2, 0), Vector2(5, 1)), col)
		draw_rect(Rect2(sp + Vector2(0, -2), Vector2(1, 5)), col)


func _on_frame(d: float) -> Vector2:
	if d < size.x:
		return Vector2(d, 0)
	if d < size.x + size.y:
		return Vector2(size.x - 1, d - size.x)
	if d < 2 * size.x + size.y:
		return Vector2(size.x - (d - size.x - size.y), size.y - 1)
	return Vector2(0, 2 * (size.x + size.y) - d)


## A copy of this token's look (for the one you drag, and the one that flies home).
func clone():
	var c = get_script().new(icon_id, size)
	for f in ["chip_value", "badge", "price", "price_kind", "ribbon", "no_ribbon", "rarity", "level", "art", "mono", "pick", "best", "selected", "dim"]:
		c.set(f, get(f))
	c.custom_minimum_size = size
	c.size = size
	return c


func _get_drag_data(_at: Vector2):
	if drag_data == null:
		return null
	_hold = -1.0
	var ghost = DragGhost.new()
	ghost.setup(self)
	set_drag_preview(ghost)
	lifted = true
	bounce = 0.0
	queue_redraw()
	_sfx("chip_remove", 1.3)
	var main = get_tree().root.get_node_or_null("Main")
	if main != null and main.has_method("buzz"):
		main.buzz("tick")
	if drag_started.is_valid():
		drag_started.call()
	return drag_data


func _notification(what: int) -> void:
	if what != NOTIFICATION_DRAG_END or not lifted:
		return
	lifted = false
	queue_redraw()
	if get_viewport() != null and not get_viewport().gui_is_drag_successful() and is_visible_in_tree():
		_fly_home()


## Let go somewhere it can't go: it flies back to its slot and settles with a bounce.
func _fly_home() -> void:
	var fl = clone()
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.top_level = true
	fl.z_index = 100
	add_child(fl)
	var gt: Transform2D = get_global_transform()
	var sc: Vector2 = gt.get_scale()
	fl.rotation = gt.get_rotation()
	fl.scale = sc * 1.15
	fl.position = DragGhost.last_center - size * sc * 1.15 / 2.0
	visible_body(false)
	var tw: Tween = fl.create_tween().set_parallel(true)
	tw.tween_property(fl, "position", gt.origin, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(fl, "scale", sc, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func():
		fl.queue_free()
		visible_body(true)
		bounce = 1.0
		_sfx("chip_place", 0.9))


## Hide the token's own drawing while its copy flies home (the slot outline shows instead).
func visible_body(on: bool) -> void:
	lifted = not on
	queue_redraw()


func _process(delta: float) -> void:
	if bounce > 0.0:
		bounce = maxf(0.0, bounce - delta * 2.2)
		queue_redraw()
	if lifted or _stamp_age() < 0.3:
		queue_redraw()
	if _hold >= 0.0:
		_hold += delta
		if _hold >= 0.5:
			_hold = -1.0
			if long_pressed.is_valid():
				long_pressed.call()
	if (rarity in ["rare", "legendary", "mythic"] or wobble or pick or best or Art.is_live_icon(icon_id)) and is_visible_in_tree() and P.ambient():
		queue_redraw()


## The Sfx autoload, looked up at run time (so this script also loads where autoloads don't exist).
func _sfx(cue: String, pitch: float = 1.0) -> void:
	var sfx = get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.play(cue, pitch)
