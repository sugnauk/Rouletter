extends Control
## The Cage in motion, drawn over the counter (scenes/screens/shop_screen.gd owns the real buttons).
##   open:  each window's shutter rolls up and the vendor pushes their goods out across the baize
##   flip:  a reroll turns every item over like a card: old face, back, new face
##   hand:  what you buy leaves the counter and flies to where it lives (rack, rule slots, felt)
##   close: NEXT TABLE rolls the shutters down
## Only pictures move: every token stays where the layout put it (Control.offset_transform, visual
## only), so clicks, drags and the guides' arrows are right from the first frame and nothing waits.
## The counter is rebuilt on every refresh, so all timing lives here and is put back on the new tokens.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Content := preload("res://core/content.gd")
const Guides := preload("res://scenes/ui/guides.gd")

const SHUTTER := 0.34     ## a shutter's roll, up or down
const PUSH := 0.32        ## an item's slide across the counter
const TURN := 0.42        ## an item turning over: old face, back, new face
const FLIGHT := 0.55      ## what you bought, on its way to you
const STAGGER := 0.07

var shop                  ## the Cage screen
var test := false         ## test runs skip the show (main.fast_ui) unless this is set
var mode := ""            ## "" at rest, "open", "flip" or "close"
var clock := 0.0
var starts: Dictionary = {}    ## stock index -> when its move begins
var old_faces: Dictionary = {} ## stock index -> {tok (a copy of the old item), rect}
var hands: Array = []          ## things in flight: {tok, from, t, kind, id, size}
var acts: Dictionary = {}      ## vendor -> [act, when]: see Guides.pose
var stamps: Dictionary = {}    ## stock index -> when it sold (the stamp comes down)
var pending := Callable()      ## runs once the goods are out (the sparkle on rare stock)
var cash_shown := -1.0
var _visit := ""
var _now := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Off with Room motion OFF, at the fastest speed, and in test runs.
func on() -> bool:
	return Guides.lively and (test or not shop.main.fast_ui) and shop.main.speed() < 2


## Waiting for the room to be seen: a screen change, or a pick-one box over the counter.
func _held() -> bool:
	var tr = shop.main.transition
	return (tr != null and tr.busy() and tr.stage != 3) or (shop.free_box != null and is_instance_valid(shop.free_box)) or shop.choice != null


## 0..1 through a move that begins at `start` and lasts `dur`.
static func part(c: float, start: float, dur: float) -> float:
	return clampf((c - start) / dur, 0.0, 1.0)


## Out fast, a touch too far, and back.
static func settle(k: float) -> float:
	var u: float = k - 1.0
	return 1.0 + 2.2 * u * u * u + 1.2 * u * u


## When each item starts, window by window: the far end of the counter first, so the vendor's arm
## never reaches over something already set down. `counts`: items per window -> [[start, ...], ...].
static func push_times(counts: Array) -> Array:
	var out := []
	for w in counts.size():
		var row := []
		for i in counts[w]:
			row.append(0.08 * w + 0.2 + STAGGER * (counts[w] - 1 - i))
		out.append(row)
	return out


func length() -> float:
	var last := 0.0
	for i in starts:
		last = maxf(last, starts[i])
	match mode:
		"open":
			return maxf(last + PUSH, 0.08 * shop.windows.size() + SHUTTER)
		"flip":
			return last + TURN
	return SHUTTER + 0.05 * shop.windows.size()


## The counter was just rebuilt: is this a new visit (open up), a reroll (turn over), or the same?
func built(run) -> void:
	var visit := "%d|%d|%d" % [run.run_seed, run.night, run.table_idx]
	if visit != _visit or mode == "close":   # (shut, and back again: the same run code, replayed)
		_visit = visit
		stamps.clear()
		acts.clear()
		cash_shown = run.cash
		_drop_faces()
		mode = "open" if on() else ""
		clock = 0.0
	elif not old_faces.is_empty() and mode != "flip":
		mode = "flip" if on() else ""
		clock = 0.0
		stamps.clear()
		if mode == "":
			_drop_faces()
	if mode in ["open", "flip"]:
		_plan()
	_apply()
	_apply.call_deferred()   # again once the row has laid its buttons out


func _plan() -> void:
	starts = {}
	var rows := []
	for w in shop.windows:
		rows.append(shop.stock_toks.filter(func(e): return shop.main.run.shop.stock[e[0]].vendor == w.vendor).map(func(e): return e[0]))
	if mode == "open":
		var times := push_times(rows.map(func(r): return r.size()))
		for w in rows.size():
			for i in rows[w].size():
				starts[rows[w][i]] = times[w][i]
	else:
		var n := 0
		for r in rows:
			for i in r:
				starts[i] = 0.045 * n
				n += 1


## About to reroll: keep a copy of what's on the counter, to turn over.
func remember() -> void:
	_drop_faces()
	mode = ""
	if not on():
		return
	for e in shop.stock_toks:
		if is_instance_valid(e[1]):
			var c = e[1].clone()
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.set_process(false)
			add_child(c)
			c.position = _rect_of(e[1]).position
			c.visible = false
			old_faces[e[0]] = {"tok": c, "rect": _rect_of(e[1])}


func _drop_faces() -> void:
	for i in old_faces:
		if is_instance_valid(old_faces[i].tok):
			old_faces[i].tok.queue_free()
	old_faces = {}


func forget() -> void:   # the reroll was refused
	_drop_faces()


func close() -> void:
	if on():
		mode = "close"
		clock = 0.0
		Sfx.play("drawer", 0.8)


func act(vendor: String, what: String) -> void:
	acts[vendor] = [what, _now]


## The pose of a vendor now: a reaction if they're having one, over a slow idle drift, and a look
## at whatever the pointer is on. {head, body, squash} in the figure's own pixels.
func vendor_pose(vendor: String, win: Rect2, eye: Vector2) -> Dictionary:
	if not Guides.lively:
		return Guides.pose("", -1.0)
	var a: Array = acts.get(vendor, ["", -9.0])
	var ps: Dictionary = Guides.pose(a[0], (_now - a[1]) / Guides.REACT if a[0] != "" else -1.0)
	var ph: float = float(hash(vendor) % 70) / 10.0
	ps.head += Vector2(0.9 * sin(_now * 0.6 + ph), 0.6 * sin(_now * 2.2 + ph))
	if not shop.main.touch_mode:
		var m: Vector2 = get_local_mouse_position()
		if win.has_point(m):
			ps.head += Vector2(clampf((m.x - eye.x) / 50.0, -1.0, 1.0) * 2.4, clampf((m.y - eye.y) / 40.0, -1.0, 1.0) * 1.4)
	return ps


## Sold: the stamp comes down on its slot.
func sold(i: int) -> void:
	stamps[i] = _now


## Stock item `i` was bought and is on its way: a chip to the rack, a rule to its slot, an upgrade
## to the felt, anything else to your build's line. Call before the counter is rebuilt.
func hand_over(i: int, item: Dictionary) -> void:
	if not on():
		return
	for e in shop.stock_toks:
		if e[0] == i and is_instance_valid(e[1]):
			var c = e[1].clone()
			c.price = ""
			c.badge = ""
			c.dim = false
			c.disabled = false
			c.pick = false
			c.best = false
			c.ribbon = ""
			c.no_ribbon = true
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.pivot_offset = c.size / 2.0
			c.z_index = 60
			add_child(c)
			var r := _rect_of(e[1])
			c.position = r.position
			hands.append({"tok": c, "from": r.get_center(), "t": 0.0, "kind": item.type, "id": item.id, "size": r.size, "to": null})
			return


## The sale fell through: it was never in your hands.
func take_back() -> void:
	if not hands.is_empty():
		hands.pop_back().tok.queue_free()


## The button something in flight will become once it lands (null: it has none).
func _dest_token(h: Dictionary):
	if h.kind == "chip":
		var live: Array = shop.rack.get_children().filter(func(c): return not c.is_queued_for_deletion())
		return live[-1] if not live.is_empty() else null
	if h.kind == "rule":
		for sc in shop.rule_slot_ctrls:
			if is_instance_valid(sc) and not sc.is_queued_for_deletion() and str(sc.get_meta("rule", "")) == h.id:
				return sc
	return null


func _dest(h: Dictionary) -> Vector2:
	var d = _dest_token(h)
	if d != null:
		return _rect_of(d).get_center()
	var inv: Transform2D = get_global_transform().affine_inverse()
	if h.kind in ["chip", "upgrade"]:
		return inv * (shop.felt_view.get_global_transform() * (shop.felt_view.size / 2.0))
	return inv * (shop.shop_rules.get_global_transform() * Vector2(20, 6))


func _rect_of(c: Control) -> Rect2:
	return get_global_transform().affine_inverse() * (c.get_global_transform() * Rect2(Vector2.ZERO, c.size))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_now += delta
	if mode != "" and (mode == "close" or not _held()):
		var was := clock
		clock += minf(delta, 0.05)   # (a hitch as the screen loads doesn't eat the show)
		_sounds(was)
		if mode != "close" and clock >= length():
			mode = ""
			starts = {}
			_drop_faces()
			if pending.is_valid():
				pending.call()
			pending = Callable()
		_apply()
	_step_hands(delta)
	var cash: float = shop.main.run.cash if shop.main.run != null else 0.0
	if cash_shown != cash:
		cash_shown = cash if not on() or cash_shown < 0.0 else move_toward(cash_shown, cash, delta * maxf(12.0, absf(cash - cash_shown) * 7.0))
		shop.cage_view.queue_redraw()
	queue_redraw()


func _sounds(was: float) -> void:
	if mode == "open" and was == 0.0:
		Sfx.play("drawer")
	for i in starts:
		var at: float = starts[i] + (PUSH * 0.6 if mode == "open" else TURN * 0.5)
		if was < at and clock >= at:
			Sfx.play("chip_place", (0.9 if mode == "open" else 1.25) + 0.04 * (i % 6))


## Put every token where the show has it this frame.
func _apply() -> void:
	for e in shop.stock_toks:
		var tok = e[1]
		if not is_instance_valid(tok):
			continue
		var i: int = e[0]
		tok.stamp_at = stamps.get(i, -1.0)
		tok.stamp_clock = func(): return _now
		tok.offset_transform_visual_only = true
		tok.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		var pos := Vector2.ZERO
		var sc := Vector2.ONE
		var a := 1.0
		if mode == "open" and starts.has(i):
			var k := part(clock, starts[i], PUSH)
			var s := settle(k)
			pos = (_origin(i) - _slot_centre(tok)) * (1.0 - s)
			sc = Vector2.ONE * lerpf(0.6, 1.0, clampf(k * 1.4, 0.0, 1.0))
			a = clampf(k * 5.0, 0.0, 1.0)
		elif mode == "flip" and starts.has(i):
			var k2 := part(clock, starts[i], TURN)
			sc.x = sin(clampf((k2 - 0.75) / 0.25, 0.0, 1.0) * PI / 2.0)
			a = 1.0 if sc.x > 0.01 else 0.0
			sc.x = maxf(sc.x, 0.02)
			pos.y = -5.0 * sin(k2 * PI)
		tok.offset_transform_enabled = pos != Vector2.ZERO or sc != Vector2.ONE
		tok.offset_transform_position = pos
		tok.offset_transform_scale = sc
		tok.modulate.a = a
	for i in old_faces:
		var f: Dictionary = old_faces[i]
		var k3 := part(clock, starts.get(i, 0.0), TURN) if mode == "flip" else 0.0
		var sx: float = cos(clampf(k3 / 0.25, 0.0, 1.0) * PI / 2.0)
		f.tok.visible = mode == "flip" and sx > 0.01
		f.tok.pivot_offset = f.rect.size / 2.0
		f.tok.scale = Vector2(maxf(sx, 0.02), 1.0)
		f.tok.position = f.rect.position + Vector2(0, -5.0 * sin(k3 * PI))


func _slot_centre(tok: Control) -> Vector2:
	return tok.position + tok.size / 2.0 + tok.get_parent().position


func _window(i: int) -> Rect2:
	for w in shop.windows:
		if w.vendor == shop.main.run.shop.stock[i].vendor:
			return w.rect
	return Rect2()


## Where an item comes from: the vendor's hands.
func _origin(i: int) -> Vector2:
	var al: Rect2 = shop._alcove(_window(i))
	return Vector2(al.get_center().x, al.end.y - 12.0)


func _step_hands(delta: float) -> void:
	for h in hands:
		h.t += delta
		var k: float = clampf(h.t / FLIGHT, 0.0, 1.0)
		var to: Vector2 = _dest(h)
		var d = _dest_token(h)
		if d != null:
			d.modulate.a = 0.0 if k < 1.0 else 1.0
		# Held up to you first, then away in an arc.
		var lift: float = clampf(k / 0.3, 0.0, 1.0)
		var go: float = clampf((k - 0.3) / 0.7, 0.0, 1.0)
		go = go * go * (3.0 - 2.0 * go)
		var at: Vector2 = (h.from + Vector2(0, 10.0 * sin(lift * PI / 2.0))).lerp(to, go) - Vector2(0, sin(go * PI) * 26.0)
		var end: float = clampf((d.size.x if d != null else 18.0) / h.size.x, 0.2, 1.2)
		h.tok.scale = Vector2.ONE * lerpf(lerpf(1.0, 1.3, sin(lift * PI / 2.0)), end, go)
		h.tok.rotation = 0.16 * sin(go * TAU)
		h.tok.position = at - h.tok.size / 2.0
		var fx = shop.main.fx
		if go > 0.0 and go < 1.0:
			fx.glint(fx.local(get_global_transform() * at), 1, Color(1, 0.93, 0.65), 5.0)
		if k >= 1.0:
			h.tok.queue_free()
			fx.ring(fx.local(get_global_transform() * to), P.K_GOLD)
			Sfx.play("chip_place", 1.1)
			if d != null and "bounce" in d:
				d.bounce = 1.0
	hands = hands.filter(func(h): return h.t < FLIGHT)


func _draw() -> void:
	if mode == "flip":
		for i in starts:   # the backs, between the two faces
			var k := part(clock, starts[i], TURN)
			if k <= 0.25 or k >= 0.75:
				continue
			var sx: float = sin((k - 0.25) / 0.5 * PI)
			for e in shop.stock_toks:
				if e[0] == i and is_instance_valid(e[1]):
					_back(Rect2(_slot_centre(e[1]) - e[1].size / 2.0 - Vector2(0, 5.0 * sin(k * PI)), e[1].size), sx)
	elif mode == "open":
		for w in shop.windows:
			_arm(w)
	if mode in ["open", "close"]:
		for wi in shop.windows.size():
			var u := part(clock, 0.08 * wi if mode == "open" else 0.05 * wi, SHUTTER)
			_shutter(shop.windows[wi].rect, 1.0 - u * u * (3.0 - 2.0 * u) if mode == "open" else settle(u) if u < 1.0 else 1.0)


## The back of a card: the house's crimson, a gold line and a diamond lattice.
func _back(r: Rect2, sx: float) -> void:
	var w: float = maxf(1.0, r.size.x * sx)
	var b := Rect2(r.get_center().x - w / 2.0, r.position.y, w, r.size.y)
	draw_rect(b, Color("#1a0a0c"))
	if w < 8.0:
		return
	draw_rect(b.grow(-1), Color("#7c1622"))
	draw_rect(b.grow(-3), P.K_GOLD.darkened(0.1), false, 1.0)
	for gy in 5:
		for gx in 3:
			var c := Vector2(b.position.x + w * (gx + 0.5 + 0.0) / 3.0, b.position.y + b.size.y * (gy + 0.5) / 5.0)
			var d := Vector2(2.5 * sx, 3.0)
			draw_colored_polygon(PackedVector2Array([c - Vector2(0, d.y), c + Vector2(maxf(d.x, 0.6), 0), c + Vector2(0, d.y), c - Vector2(maxf(d.x, 0.6), 0)]), Color(P.K_GOLD, 0.55))


## The vendor's arm behind whatever they're pushing out: a sleeve from their alcove, a cuff, a hand.
func _arm(w: Dictionary) -> void:
	var al: Rect2 = shop._alcove(w.rect)
	if al.size.y <= 50.0:   # only head and shoulders showing: no arm to see
		return
	var best := 0.0
	var tip := Vector2.ZERO
	for e in shop.stock_toks:
		if not is_instance_valid(e[1]) or not starts.has(e[0]) or shop.main.run.shop.stock[e[0]].vendor != w.vendor:
			continue
		var k := part(clock, starts[e[0]], PUSH)
		if k > 0.0 and k < 1.0 and starts[e[0]] >= best:   # the one just leaving their hand
			best = starts[e[0]]
			var c := _slot_centre(e[1])
			var reach: float = sin(clampf(k / 0.75, 0.0, 1.0) * PI)   # out with it, and back
			tip = Vector2(lerpf(al.end.x - 6.0, c.x - e[1].size.x / 2.0, reach), c.y + 6.0)
	if tip == Vector2.ZERO:
		return
	var lk: Dictionary = Guides._looks(Guides.recipe(Content.VENDORS[w.vendor].name))
	var sleeve: Color = _col(lk.get("coat", "#2a2430"), Color("#2a2430"))
	var skin: Color = _col(lk.get("skin", "#c68642"), Color("#c68642"))
	var from := Vector2(al.end.x - 8.0, al.end.y - 14.0)
	if tip.x <= from.x + 2.0:
		return
	var hand := Rect2(tip - Vector2(7, 5), Vector2(9, 10))
	draw_line(from, tip - Vector2(8, 0), Color("#0d0a0c"), 13.0)
	draw_line(from, tip - Vector2(8, 0), sleeve, 11.0)
	draw_line(from - Vector2(0, 3), tip - Vector2(8, 3), sleeve.lightened(0.15), 2.0)
	draw_rect(Rect2(hand.position - Vector2(3, 1), Vector2(4, 12)), P.K_CREAM)   # the cuff
	draw_rect(hand.grow(1), Color("#0d0a0c"))
	draw_rect(hand, skin)
	for i in 3:
		draw_rect(Rect2(hand.end.x - 4, hand.position.y + 2 + i * 3, 4, 1), skin.darkened(0.3))


static func _col(v, fallback: Color) -> Color:
	return v if v is Color else (Color(str(v)) if Color.html_is_valid(str(v)) else fallback)


## A window's roller shutter, `k` of the way down (1 shut): brass slats and a heavy foot.
func _shutter(w: Rect2, k: float) -> void:
	var h: float = (w.size.y - 4.0) * clampf(k, 0.0, 1.03)
	if h < 1.0:
		return
	var r := Rect2(w.position + Vector2(2, 2), Vector2(w.size.x - 4.0, minf(h, w.size.y - 4.0)))
	draw_rect(r, Color("#15100f"))
	var y: float = r.end.y - 5.0
	var n := 0
	while y > r.position.y:   # the slats hang from the foot, so they travel with it
		var top: float = maxf(r.position.y, y - 6.0)
		var c: Color = Color("#5a4630") if n % 2 == 0 else Color("#52402c")
		draw_rect(Rect2(r.position.x, top, r.size.x, y - top - 0.0), c)
		if y - 6.0 >= r.position.y:
			draw_rect(Rect2(r.position.x, y - 6.0, r.size.x, 1), Color("#8a6d45"))
			draw_rect(Rect2(r.position.x, y - 1.0, r.size.x, 1), Color("#241a14"))
		y -= 6.0
		n += 1
	draw_rect(Rect2(r.position.x, r.end.y - 5.0, r.size.x, 5), P.K_GOLD.darkened(0.25))
	draw_rect(Rect2(r.position.x, r.end.y - 5.0, r.size.x, 1), P.K_GOLD.lightened(0.2))
	draw_rect(Rect2(r.get_center().x - 9, r.end.y - 4.0, 18, 3), Color("#2a1c10"))   # the handle
