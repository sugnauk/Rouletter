extends Control
## Screen-space effects layer: pixel particles (coin bursts, chip confetti), banners and stamps.
## Sits above the screens and below the dialogue box; never takes input.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Guides := preload("res://scenes/ui/guides.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")

## Particles live in packed arrays, updated in place (swap-remove, no per-frame allocation) and
## drawn in one batch through a MultiMesh: thousands cost about what a few hundred used to.
var quiet := false   ## trailer clips and store shots: no notices in the corner
var _pp := PackedVector2Array()      ## position
var _pv := PackedVector2Array()      ## velocity
var _pl := PackedFloat32Array()      ## life left (s)
var _ps := PackedFloat32Array()      ## size (px)
var _pg := PackedFloat32Array()      ## gravity scale (1 falls, 0 floats: glints and trails)
var _pc := PackedColorArray()
var _parts_mm: MultiMeshInstance2D   ## square particles
var _chips_mm: MultiMeshInstance2D   ## flying / dropping chips, one textured quad each
var _chip_xf := PackedFloat32Array() ## this frame's chips: [x, y, r, (colour)] gathered in _process
var _chip_cols := PackedColorArray()
var _buf := PackedFloat32Array()
var quality := 1.0                   ## particle count scale (Options > Particles; phones default lower)
var banners: Array = []   ## {text, col, t, dur, y, size}
## The hit callouts: words that land one per beat, each slamming in on top of the last, the older
## ones stepping down beneath it. They age in real time (slow-mo doesn't stretch them) and leave
## together once the count is done (callouts_done).
var callq: Array = []      ## waiting to land: {text, col, size, style, tag}
var away := false          ## off the table (the menus): a count still running there keeps its words and coins to itself
var callouts: Array = []   ## landed, oldest first: {..., t, vd (shown depth)}
var call_beat := 0.16      ## seconds between landings (the table sets it shorter at Fastest)
var _call_gap := 0.0
var _call_end := -1.0      ## once set: seconds the stack holds after the last word lands
var _call_fade := 0.0      ## 0..1 as the whole stack fades out
var _call_life := 0.0      ## since the last word was added (a safety: it never hangs about)
const CALL_Y := 100.0      ## where the top word sits (in 360-high screen units)
const CALL_KEEP := 4       ## words visible in the stack: the newest big, the ones it beat small beneath it
var stamps: Array = []    ## {text, col, t, dur}
var flyers: Array = []    ## {from, to, mid, col, t, dur, size} chips arcing into a target
var texts: Array = []     ## {text, pos, col, t, dur} small floating labels anywhere
var tally: Dictionary = {}  ## {title, rows: [[label, value, col]], t, dur, shown}
var flash_a := 0.0
var toasts: Array = []    ## {title, sub, t, dur} Feat notifications sliding in at the top
var quips: Array = []     ## {who, lines, t, dur}: a character's one-liner in the corner, one at a time, never blocking
var beams: Array = []     ## {from, to, col, t, dur} a spotlight from the wheel to the felt
var drops: Array = []     ## {to, col, t, dur, h} payout chips falling onto a winning square
var rakes: Array = []     ## {pts, to, t, dur} the magic rake sweeping losing chips off the felt
var rings: Array = []     ## {p, col, t, dur} a ring of sparks (level-ups)
var rolls: Array = []     ## {from, to, kind, t, dur} a ball rolling somewhere (into the bag)
var edge_a := 0.0         ## a pulse round the screen edge (the last ball)
var edge_col := Color(0.9, 0.2, 0.2)
var finale                ## how a table ends: PAID and BUSTED, full screen (scenes/ui/finale.gd)
var corner_k := 0.0       ## someone watching from the bottom-left corner (0 hidden .. 1 shown)
var corner_who := "Uncle Wei"
var corner_text := "Fingers crossed."


func _ready() -> void:
	finale = preload("res://scenes/ui/finale.gd").new()
	add_child(finale)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parts_mm = _batch(_square_mesh(), null)
	_chips_mm = _batch(_square_mesh(), _chip_texture())


## A MultiMesh layer behind this node's own drawing (banners and text stay on top).
func _batch(mesh: Mesh, tex: Texture2D) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = MAX_PARTS
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance2D.new()
	mi.multimesh = mm
	mi.texture = tex
	mi.show_behind_parent = true
	add_child(mi)
	return mi


static func _square_mesh() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	return q


## A tiny casino chip (9x9): rim, face and a light centre, tinted per chip.
static func _chip_texture() -> Texture2D:
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	for y in range(9):
		for x in range(9):
			var d := Vector2(x - 4, y - 4).length()
			if d <= 4.3:
				var v: float = 0.55 if d > 3.2 else (1.0 if d > 1.6 else 1.25)
				if d > 3.2 and (x + y) % 3 == 0:
					v = 1.25   # the edge spots of a real chip
				img.set_pixel(x, y, Color(minf(v, 1.0), minf(v, 1.0), minf(v, 1.0), 1.0) if v <= 1.0 else Color(1, 1, 1, 1))
	return ImageTexture.create_from_image(img)


## Particle budget, scaled by `quality`. Phones running the web build stay smooth through coin
## rain and jackpots (the batched draw is what lets this be four times the old 360).
const MAX_PARTS := 1500
const MAX_FLYERS := 200


func _room(n: int) -> int:
	return clampi(int(ceil(n * quality)), 0, maxi(0, int(MAX_PARTS * clampf(quality, 0.3, 1.0)) - _pp.size()))


func _spawn(p: Vector2, v: Vector2, col: Color, life: float, size: float, grav: float = 1.0) -> void:
	_pp.append(p)
	_pv.append(v)
	_pl.append(life)
	_ps.append(size)
	_pg.append(grav)
	_pc.append(col)


func part_count() -> int:
	return _pp.size()


func burst(pos: Vector2, n: int, cols: Array = [P.K_GOLD, P.K_CREAM], speed: float = 110.0) -> void:
	n = _room(n)
	for i in range(n):
		var a := randf() * TAU
		var sp := randf_range(0.35, 1.0) * speed
		_spawn(pos, Vector2(cos(a), sin(a) - 0.9) * sp, cols[i % cols.size()], randf_range(0.6, 1.1), 2.0 if randf() < 0.7 else 3.0)


func coin_rain(n: int) -> void:
	n = _room(n)
	for i in range(n):
		_spawn(Vector2(randf() * P.W, randf_range(-60, -4)), Vector2(randf_range(-15, 15), randf_range(40, 120)),
			[P.K_GOLD, P.K_GOLD.lightened(0.3), P.K_CREAM][i % 3], 2.4, 3.0)


## Glints: bright specks that float up and twinkle out (a chip scoring, a win landing).
func glint(pos: Vector2, n: int, col: Color = Color(1, 0.97, 0.8), spread: float = 10.0) -> void:
	n = _room(n)
	for i in range(n):
		_spawn(pos + Vector2(randf_range(-spread, spread), randf_range(-spread, spread) * 0.6), Vector2(randf_range(-8, 8), randf_range(-38, -12)),
			col if i % 3 != 0 else Color(1, 1, 1), randf_range(0.35, 0.7), 1.0 if randf() < 0.6 else 2.0, 0.0)


## A coin spill: a fountain of gold that tumbles out of a winning spot, bigger for bigger wins.
func coin_spill(pos: Vector2, power: float) -> void:
	if away:
		return
	var n: int = _room(int(12 + 10 * power))
	for i in range(n):
		var a: float = randf_range(-PI * 0.85, -PI * 0.15)
		var sp: float = randf_range(60.0, 110.0 + 25.0 * power)
		_spawn(pos, Vector2(cos(a), sin(a)) * sp, [P.K_GOLD, P.K_GOLD.lightened(0.35), Color("#c9952f"), P.K_CREAM][i % 4], randf_range(0.7, 1.3), 2.0 if i % 3 else 3.0)
	glint(pos, int(4 + 2 * power), Color(1, 0.95, 0.7), 8.0)


## Chips clattering onto a stack: a little ring of chips' worth of sparks thrown sideways.
func clatter(pos: Vector2, col: Color, n: int = 10) -> void:
	n = _room(n)
	for i in range(n):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_spawn(pos + Vector2(0, 2), Vector2(side * randf_range(30, 80), randf_range(-70, -30)), col if i % 3 else P.K_CREAM, randf_range(0.3, 0.55), 2.0)


## style: "" (plain), "wave" (letters ride a wave, shimmering), "legendary" (the works: rainbow
## letters slamming in from three times the size, bobbing, outlined and glowing, shedding sparks).
func banner(text: String, col: Color, dur: float = 1.1, y: float = 120.0, size: int = 16, style: String = "") -> void:
	banners.append({"text": text, "col": col, "t": 0.0, "dur": dur, "y": y, "size": size, "style": style})


## A hit callout: queued, then slammed in on top of the stack on the next free beat.
## opts.replace: a tag; a word with the same tag (waiting or landed) is replaced, and the new one
## re-slams on top (the running multiplier).
func callout(text: String, col: Color, size: int = 16, style: String = "", opts: Dictionary = {}) -> void:
	if away:
		return
	var tag: String = opts.get("replace", "")
	if tag != "":
		callq = callq.filter(func(c): return c.tag != tag)
		callouts = callouts.filter(func(c): return c.tag != tag)
	callq.append({"text": text, "col": col, "size": size, "style": style, "tag": tag, "t": 0.0, "vd": 0.0})
	_call_end = -1.0
	_call_fade = 0.0
	_call_life = 0.0


## The count is over: the stack holds `hold` seconds after its last word lands, then fades as one.
func callouts_done(hold: float) -> void:
	_call_end = hold


## Wait (up to `cap` seconds) for every queued callout to land.
func wait_callouts(cap: float = 1.5) -> void:
	var waited := 0.0
	while not callq.is_empty() and waited < cap:
		await get_tree().process_frame
		waited += get_process_delta_time() / maxf(0.01, Engine.time_scale)


func clear_stamps() -> void:
	stamps.clear()


func clear_callouts() -> void:
	callq.clear()
	callouts.clear()
	_call_end = -1.0
	_call_fade = 0.0


func _step_callouts(delta: float) -> void:
	if callq.is_empty() and callouts.is_empty():
		return
	var rd: float = delta / maxf(0.01, Engine.time_scale)   # real time
	_call_gap -= rd
	_call_life += rd
	if not callq.is_empty() and _call_gap <= 0.0:
		var c: Dictionary = callq.pop_front()
		callouts.append(c)
		if callouts.size() > CALL_KEEP + 2:
			callouts.pop_front()
		_call_gap = call_beat * (0.55 if callq.size() > 3 else 1.0)   # a backlog lands quicker
		burst(Vector2(P.W / 2.0, CALL_Y * P.H / 360.0 - c.size * 0.5), 6 + c.size / 4, [c.col, P.K_CREAM], 90.0)
	var n := callouts.size()
	for i in range(n):
		var c: Dictionary = callouts[i]
		c.t += rd
		c.vd = lerpf(c.vd, float(n - 1 - i), 1.0 - exp(-rd * 16.0))
	if callq.is_empty() and not callouts.is_empty():
		if _call_end < 0.0 and _call_life > 6.0:
			_call_end = 0.0
		if _call_end >= 0.0:
			if _call_end > 0.0:
				_call_end = maxf(0.0, _call_end - rd)
			else:
				_call_fade += rd / 0.3
				if _call_fade >= 1.0:
					clear_callouts()


## The callout stack: the newest word is big and lands hard; the ones before it drop beneath as
## small lines, each clear of the next, so the climb reads as a ladder and never as a pile.
func _draw_callouts(font: Font) -> void:
	var n := callouts.size()
	var base_y: float = CALL_Y * P.H / 360.0
	# Each word's line, from the newest down, by how deep it's shown.
	for i in range(n):
		var c: Dictionary = callouts[i]
		var d: float = c.vd
		if d > CALL_KEEP - 0.5:
			continue
		var a: float = clampf(1.0 - 0.2 * d, 0.0, 1.0) * (1.0 - _call_fade)
		var big: int = _fit({"text": c.text, "size": c.size})
		var step: float = clampf(d, 0.0, 1.0)
		var y: float = base_y + (d * 13.0 + 3.0 * step if d >= 1.0 else 16.0 * step)
		var top: bool = i == n - 1
		if c.style != "" and top:   # the top title keeps its wave / legendary dress
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_draw_fancy({"text": c.text, "col": c.col, "size": c.size, "style": c.style, "y": y * 360.0 / P.H,
				"t": minf(c.t, 0.5) if _call_fade <= 0.0 else 0.8 + 0.2 * _call_fade, "dur": 100.0 if _call_fade <= 0.0 else 1.0}, font)
			continue
		var size: int = big if top else 8
		var sc := 1.0
		if top and c.t < 0.18:   # the slam: in big, squashing as it lands
			var k: float = c.t / 0.18
			sc = lerpf(2.0, 1.0, 1.0 - pow(1.0 - k, 3.0)) - 0.08 * sin(k * PI)
		elif not top:   # beaten: it shrinks into its line
			sc = lerpf(maxf(1.0, big / 8.0), 1.0, step)
		var w: float = font.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_set_transform(Vector2(P.W / 2.0, y - size * 0.4), 0.0, Vector2(sc, sc))
		var pos := Vector2(-w / 2.0, size * 0.4)
		var plate := Rect2(pos + Vector2(-8, -size - 4), Vector2(w + 16, size + 12)) if top else Rect2(pos + Vector2(-6, -size - 1), Vector2(w + 12, size + 4))
		draw_rect(plate, Color(0, 0, 0, 0.7 * a))
		if top:
			draw_rect(Rect2(plate.position, Vector2(plate.size.x, 1)), Color(c.col, 0.6 * a))
			draw_rect(Rect2(plate.position + Vector2(0, plate.size.y - 1), Vector2(plate.size.x, 1)), Color(c.col, 0.6 * a))
		draw_string(font, pos + Vector2(2, 2) * (1.0 if top else 0.5), c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, a))
		var col: Color = c.col
		if top and c.t < 0.06:
			col = Color.WHITE   # a flash on the letters as it lands
		draw_string(font, pos, c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func stamp(text: String, col: Color, dur: float = 1.4) -> void:
	stamps.append({"text": text, "col": col, "t": 0.0, "dur": dur})


## Chips arcing from `from` to `to` (e.g. from a winning square into the Take meter).
## A point in global (viewport) coordinates, in this layer's own coordinates.
func local(global_pt: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * global_pt


func fly(from: Vector2, to: Vector2, col: Color, n: int = 4) -> void:
	n = mini(n, MAX_FLYERS - flyers.size())
	for i in range(n):
		var mid := (from + to) / 2.0 + Vector2(randf_range(-40, 40), randf_range(-70, -30))
		flyers.append({"from": from, "to": to, "mid": mid, "col": col, "t": -i * 0.05, "dur": randf_range(0.4, 0.55), "size": 3})


## A small label that floats up from `pos`.
func pop_text(pos: Vector2, text: String, col: Color = P.K_GOLD, dur: float = 0.9) -> void:
	texts.append({"text": text, "pos": pos, "col": col, "t": 0.0, "dur": dur})


## A notification card at the top of the screen (Feats).
func toast(title: String, sub: String, col = null) -> void:
	if quiet:
		return
	toasts.append({"title": title, "sub": sub, "t": -0.6 * toasts.size(), "dur": 2.6 if col == null else 3.4, "col": col})
	Sfx.play("feat")


## A full-screen white flash (big moments).
func flash(alpha: float = 0.6) -> void:
	flash_a = maxf(flash_a, alpha)


## A centred reward card whose rows tick in one by one with a coin sound each.
func show_tally(title: String, rows: Array, dur: float = 2.6) -> void:
	tally = {"title": title, "rows": rows, "t": 0.0, "dur": dur, "shown": 0}


## A spotlight cone from `from` (the wheel) widening onto `to` (the winning square).
func beam(from: Vector2, to: Vector2, col: Color = Color(1, 0.92, 0.6), dur: float = 0.6) -> void:
	beams.append({"from": from, "to": to, "col": col, "t": 0.0, "dur": dur})


## Payout chips dropping out of the air onto `to`, landing one on another into a little stack.
func chip_drop(to: Vector2, n: int, col: Color = P.K_GOLD) -> void:
	n = mini(clampi(n, 1, 8), MAX_FLYERS - drops.size())
	for i in range(n):
		drops.append({"to": to, "col": col, "t": -i * 0.07, "dur": 0.32, "h": i, "n": n})


## The magic rake: it glides in, sweeps across the losing spots `pts` and drags their chips off
## towards `to` (the wheel). Glowing faintly gold, with no one holding it.
func rake(pts: Array, to: Vector2) -> void:
	if pts.is_empty():
		return
	var sorted := pts.duplicate()
	sorted.sort_custom(func(a, b): return a.x < b.x)
	rakes.append({"pts": sorted, "to": to, "t": 0.0, "dur": 0.55 + 0.08 * sorted.size()})


## A ring of sparks bursting out of `p`.
func ring(p: Vector2, col: Color = P.K_CYAN) -> void:
	rings.append({"p": p, "col": col, "t": 0.0, "dur": 0.5})


## The big "go" buttons' press: sparks and coins burst out of `rect` (global coordinates), two
## rings go out and the screen flashes a little.
func hero_pop(rect: Rect2, cols: Array = [P.K_GOLD, P.K_CREAM, Color(1, 1, 1)]) -> void:
	var c: Vector2 = local(rect.get_center())
	var half: float = local(rect.end).x - c.x
	for k in range(5):
		burst(c + Vector2(lerpf(-half, half, k / 4.0), 0), 8, cols, 150.0)
	coin_spill(c, 1.5)
	ring(c, P.K_GOLD)
	ring(c + Vector2(-half * 0.6, 0), P.K_CREAM)
	ring(c + Vector2(half * 0.6, 0), P.K_CREAM)
	flash(0.12)


## A ball (Art.ball `kind`) rolling from `from` to `to`, hopping as it goes.
func roll(from: Vector2, to: Vector2, kind: String, dur: float = 0.6) -> void:
	rolls.append({"from": from, "to": to, "kind": kind, "t": 0.0, "dur": dur})


## A pulse round the edge of the screen (called again to keep it going).
func edge_pulse(col: Color, a: float = 0.5) -> void:
	edge_col = col
	edge_a = maxf(edge_a, a)


func busy() -> bool:
	return not _pp.is_empty() or not banners.is_empty() or not stamps.is_empty() or not tally.is_empty() or not callouts.is_empty() or not callq.is_empty()


## Someone says a line from the bottom-left corner: their portrait slides in with a speech bubble
## for a few seconds. Play never stops for it; later quips wait their turn.
func quip(who: String, text: String) -> void:
	if quips.size() >= 3:
		return
	quips.append({"who": who, "text": text, "t": 0.0, "dur": 2.4 + 0.035 * text.length()})


## Break `text` into lines at most `w` wide; the first starts `indent` in.
static func wrap_lines(font: Font, text: String, w: float, size: int, indent: float = 0.0) -> Array:
	var lines: Array = []
	var cur := ""
	for word in text.split(" "):
		var trial: String = word if cur == "" else cur + " " + word
		var room: float = w - (indent if lines.is_empty() else 0.0)
		if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
			lines.append(cur)
			cur = word
		else:
			cur = trial
	lines.append(cur)
	return lines


func skip_quip() -> void:
	if not quips.is_empty():
		quips[0].t = maxf(quips[0].t, quips[0].dur - 0.25)


const QUIP_W := 200.0
var quip_fit: Callable   ## the screen on show says where a bubble may go: {w, inline}, or {} for the usual


func _process(delta: float) -> void:
	if not quips.is_empty():
		quips[0].t += delta
		if quips[0].t >= quips[0].dur:
			quips.pop_front()
			queue_redraw()
		elif quips[0].t < 0.4 or quips[0].t > quips[0].dur - 0.4 or P.ambient():   # it slides in and out smoothly, then just breathes
			queue_redraw()
	_step_parts(delta)
	_step_callouts(delta)
	for b in banners:
		b.t += delta
		if b.get("style", "") == "legendary" and b.t > 0.15 and randf() < 0.9:
			# Sparks shed from the letters as they bob.
			var bw: float = P.title_font().get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fit(b)).x
			var sp := Vector2(P.W / 2.0 + randf_range(-bw / 2.0, bw / 2.0), b.y * P.H / 360.0 - randf() * _fit(b))
			burst(sp, 2, [Color.from_hsv(randf(), 0.7, 1.0), P.K_GOLD, P.K_CREAM], 90.0)
	banners = banners.filter(func(b): return b.t < b.dur)
	for s in stamps:
		s.t += delta
	stamps = stamps.filter(func(s): return s.t < s.dur)
	for f in flyers:
		f.t += delta
		if f.t >= f.dur and not f.has("done"):
			f.done = true
			burst(f.to, 3, [f.col, P.K_CREAM], 50.0)
		elif f.t > 0.0 and randf() < 0.7 * quality:   # a sparkle trail behind each flying chip
			_spawn(_flyer_pos(f) + Vector2(randf_range(-1, 1), randf_range(-1, 1)), Vector2(randf_range(-6, 6), randf_range(-6, 6)),
				f.col.lightened(0.4) if randf() < 0.6 else Color(1, 1, 1), randf_range(0.2, 0.4), 1.0, 0.0)
	flyers = flyers.filter(func(f): return f.t < f.dur)
	for x in texts:
		x.t += delta
	texts = texts.filter(func(x): return x.t < x.dur)
	flash_a = maxf(0.0, flash_a - delta * 2.6)
	edge_a = maxf(0.0, edge_a - delta * 1.2)
	for arr in [beams, drops, rakes, rings, rolls]:
		for x in arr:
			x.t += delta
	beams = beams.filter(func(x): return x.t < x.dur)
	for d in drops:
		if d.t >= d.dur and not d.has("done"):
			d.done = true
			burst(d.to - Vector2(0, d.h * 2), 2, [d.col, P.K_CREAM], 40.0)
	drops = drops.filter(func(x): return x.t < x.dur + 0.5)
	rakes = rakes.filter(func(x): return x.t < x.dur + 0.35)
	rings = rings.filter(func(x): return x.t < x.dur)
	rolls = rolls.filter(func(x): return x.t < x.dur)
	for x in toasts:
		x.t += delta
	toasts = toasts.filter(func(x): return x.t < x.dur)
	if not tally.is_empty():
		tally.t += delta
		var due := mini(tally.rows.size(), int((tally.t - 0.25) / 0.24) + 1) if tally.t > 0.25 else 0
		while tally.shown < due:
			tally.shown += 1
			Sfx.play("cash", 1.0 + 0.08 * tally.shown)
		if tally.t >= tally.dur:
			tally = {}
	_gather_chips()
	_upload()
	# Nothing alive: no redraw at all (idle frames cost nothing).
	if busy_any():
		queue_redraw()
	elif _was_busy:
		queue_redraw()   # one last frame to clear what was drawn
	_was_busy = busy_any()


var _was_busy := true


func busy_any() -> bool:
	return finale.kind != "" or not (banners.is_empty() and callouts.is_empty() and callq.is_empty() and stamps.is_empty() and flyers.is_empty() and texts.is_empty() and tally.is_empty()
		and toasts.is_empty() and quips.is_empty() and beams.is_empty() and drops.is_empty() and rakes.is_empty()
		and rings.is_empty() and rolls.is_empty()) or flash_a > 0.0 or edge_a > 0.0 or corner_k > 0.01


## Move every particle and drop the dead ones (swap with the last: order doesn't matter).
func _step_parts(delta: float) -> void:
	var i := 0
	var n := _pp.size()
	var g: float = 260.0 * delta
	while i < n:
		var life: float = _pl[i] - delta
		var v: Vector2 = _pv[i]
		v.y += g * _pg[i]
		var p: Vector2 = _pp[i] + v * delta
		if life <= 0.0 or p.y > 380.0 * P.H / 360.0:
			n -= 1
			_pp[i] = _pp[n]
			_pv[i] = _pv[n]
			_pl[i] = _pl[n]
			_ps[i] = _ps[n]
			_pg[i] = _pg[n]
			_pc[i] = _pc[n]
			continue
		_pl[i] = life
		_pv[i] = v
		_pp[i] = p
		i += 1
	if n != _pp.size():
		_pp.resize(n)
		_pv.resize(n)
		_pl.resize(n)
		_ps.resize(n)
		_pg.resize(n)
		_pc.resize(n)


## Fill the two MultiMesh buffers in one go each (Transform2D as 8 floats, then the colour).
func _upload() -> void:
	var n := mini(_pp.size(), MAX_PARTS)   # a few spawn paths skip the budget: never write past the batch
	var mm: MultiMesh = _parts_mm.multimesh
	mm.visible_instance_count = n
	if n > 0:
		if _buf.size() != MAX_PARTS * 12:
			_buf.resize(MAX_PARTS * 12)
		var buf := _buf
		var k := 0
		for i in range(n):
			var s: float = _ps[i]
			var p: Vector2 = _pp[i].round()
			var c: Color = _pc[i]
			buf[k] = s
			buf[k + 3] = p.x + s * 0.5
			buf[k + 5] = s
			buf[k + 7] = p.y + s * 0.5
			buf[k + 8] = c.r
			buf[k + 9] = c.g
			buf[k + 10] = c.b
			buf[k + 11] = c.a * clampf(_pl[i] / 0.4, 0.0, 1.0)
			k += 12
		_buf = buf
		mm.buffer = buf
	var cn: int = _chip_cols.size()
	var cm: MultiMesh = _chips_mm.multimesh
	cm.visible_instance_count = cn
	if cn > 0:
		var cb := PackedFloat32Array()
		cb.resize(MAX_PARTS * 12)
		for i in range(cn):
			var k2 := i * 12
			var r: float = _chip_xf[i * 3 + 2] * 2.0 + 1.0
			var c2: Color = _chip_cols[i]
			cb[k2] = r
			cb[k2 + 3] = round(_chip_xf[i * 3])
			cb[k2 + 5] = r
			cb[k2 + 7] = round(_chip_xf[i * 3 + 1])
			cb[k2 + 8] = c2.r
			cb[k2 + 9] = c2.g
			cb[k2 + 10] = c2.b
			cb[k2 + 11] = c2.a
		cm.buffer = cb


## Where every flying, dropping and raked chip is this frame, for the chip batch.
func _gather_chips() -> void:
	_chip_xf = PackedFloat32Array()
	_chip_cols = PackedColorArray()
	for d in drops:
		if d.t < 0.0:
			continue
		var k: float = clampf(d.t / d.dur, 0.0, 1.0)
		var land: Vector2 = d.to - Vector2(0, d.h * 2)
		_add_chip(land - Vector2(0, 70.0 * (1.0 - k * k)) if d.t <= d.dur else land, 3.0, d.col)
	for f in flyers:
		if f.t < 0.0:
			continue
		_add_chip(_flyer_pos(f), 3.0, f.col)


func _add_chip(p: Vector2, r: float, col: Color) -> void:
	if _chip_cols.size() >= MAX_PARTS:
		return
	_chip_xf.append(p.x)
	_chip_xf.append(p.y)
	_chip_xf.append(r)
	_chip_cols.append(col)


func _flyer_pos(f: Dictionary) -> Vector2:
	var k: float = clampf(f.t / f.dur, 0.0, 1.0)
	k = k * k
	return f.from.lerp(f.mid, k).lerp(f.mid.lerp(f.to, k), k)


func _draw() -> void:
	if edge_a > 0.0:
		for i in range(5):
			var ea: float = edge_a * (0.35 - i * 0.065)
			var w: float = 4.0 + i * 4.0
			draw_rect(Rect2(0, 0, P.W, w), Color(edge_col, ea))
			draw_rect(Rect2(0, P.H - w, P.W, w), Color(edge_col, ea))
			draw_rect(Rect2(0, 0, w, P.H), Color(edge_col, ea))
			draw_rect(Rect2(P.W - w, 0, w, P.H), Color(edge_col, ea))
	for b in beams:
		var k: float = b.t / b.dur
		var a: float = 0.28 * (1.0 - k) * minf(1.0, b.t / 0.08)
		var d: Vector2 = (b.to - b.from).normalized().orthogonal()
		draw_colored_polygon(PackedVector2Array([b.from + d * 2.0, b.from - d * 2.0, b.to - d * 14.0, b.to + d * 14.0]), Color(b.col, a))
		draw_circle(b.to, 12.0, Color(b.col, a * 0.7), true, -1.0, false)
	# (Particles, flying chips and dropping chips draw in the MultiMesh batches behind this.)
	for r in rakes:
		_draw_rake(r)
	for g in rings:
		var k: float = g.t / g.dur
		for i in range(10):
			var a: float = TAU * i / 10.0
			var rp: Vector2 = g.p + Vector2(cos(a), sin(a)) * (4.0 + 16.0 * k)
			draw_rect(Rect2(rp.round(), Vector2(2, 2)), Color(g.col, 1.0 - k))
	for r in rolls:
		var k: float = clampf(r.t / r.dur, 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - k, 2.0)
		var p: Vector2 = r.from.lerp(r.to, e) - Vector2(0, absf(sin(k * PI * 3.0)) * 10.0 * (1.0 - k))
		draw_circle(p + Vector2(1, 2), 4.0, Color(0, 0, 0, 0.35), true, -1.0, false)
		Art.ball(self, p, 4.0, r.kind)
	var font := P.title_font()
	for b in banners:
		if b.get("style", "") != "":
			_draw_fancy(b, font)
			continue
		var k: float = b.t / b.dur
		var a := 1.0 if k < 0.75 else (1.0 - k) / 0.25
		var size: int = b.size * (2 if b.t < 0.08 else 1)
		var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var pos := Vector2(P.W / 2.0 - w / 2.0, b.y * P.H / 360.0 - k * 10.0).round()
		draw_rect(Rect2(pos + Vector2(-6, -size - 3), Vector2(w + 12, size + 9)), Color(0, 0, 0, 0.55 * a))
		draw_string(font, pos + Vector2(2, 2), b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, a))
		draw_string(font, pos, b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(b.col, a))
	for s in stamps:
		var k: float = s.t / s.dur
		var a := 1.0 if k < 0.8 else (1.0 - k) / 0.2
		var size := 48 if s.t < 0.06 else (32 if s.t < 0.12 else 24)
		var w := font.get_string_size(s.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var box := Rect2(Vector2(P.W / 2.0 - w / 2.0 - 12, P.H / 2.0 - size / 2.0 - 10), Vector2(w + 24, size + 20)).abs()
		box.position = box.position.round()
		draw_rect(box, Color(0, 0, 0, 0.7 * a))
		draw_rect(box, Color(s.col, a), false, 3.0)
		draw_rect(box.grow(-5), Color(s.col, a * 0.6), false, 1.0)
		draw_string(font, Vector2(P.W / 2.0 - w / 2.0, P.H / 2.0 + size / 2.0 - 2).round(), s.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(s.col, a))
	var small := P.font()
	for x in texts:
		var k: float = x.t / x.dur
		var a := 1.0 if k < 0.7 else (1.0 - k) / 0.3
		var w := small.get_string_size(x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
		var pos: Vector2 = (x.pos - Vector2(w / 2.0, k * 18.0)).round()
		draw_string(small, pos + Vector2(1, 1), x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size(), Color(0, 0, 0, a))
		draw_string(small, pos, x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size(), Color(x.col, a))
	if not tally.is_empty():
		_draw_tally(font, small)
	if corner_k > 0.01:
		var e: float = 1.0 - pow(1.0 - corner_k, 3.0)
		var pr: Rect2 = _corner_figure(corner_who, e, 0.0, "smile", false)
		var bw: float = small.get_string_size(corner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x + 10
		var cls: int = P.label_size()
		var bub := Rect2(pr.end.x + 4, pr.position.y + 6, bw, cls + 6)
		Art.rbox(self, bub, Color(0.05, 0.03, 0.02, 0.9 * e), Color(P.K_GOLD, e), 3)
		draw_string(small, bub.position + Vector2(5, cls + 2), corner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, cls, Color(P.K_CREAM, e))
	if not quips.is_empty():
		_draw_quip(quips[0], small)
	var ty := 30.0
	var ls: int = P.label_size()   # toasts follow Options > Text size: the card grows to fit
	for x in toasts:
		if x.t < 0.0:
			continue
		var k: float = x.t / x.dur
		var slide: float = clampf(x.t / 0.18, 0.0, 1.0) * (1.0 if k < 0.85 else (1.0 - k) / 0.15)
		var tsz: int = Art.fit_size(small, [x.title, x.sub], ls, P.W - 48.0)
		var tw: float = maxf(small.get_string_size(x.title, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x, small.get_string_size(x.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x)
		var bw: float = clampf(tw + 32.0, 162.0, P.W - 16.0)
		var bh: float = 2.0 * tsz + 10.0
		var box := Rect2(P.W - 8.0 - bw, ty - (bh - 2.0) * (1.0 - slide), bw, bh).abs()
		box.position = box.position.round()
		var tc: Color = P.K_VIOLET if x.get("col") == null else x.col
		P.Chunk.block(get_canvas_item(), box, Color(tc.darkened(0.72), slide), Color(tc.darkened(0.3), slide), Color(0.07, 0.04, 0.12, slide), 2.0, 4, false, 0.3 * slide)
		draw_string(small, box.position + Vector2(24, tsz + 3), x.title, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, Color(P.K_GOLD if x.get("col") == null else tc.lightened(0.45), slide))
		draw_string(small, box.position + Vector2(24, 2 * tsz + 5), x.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, Color(P.K_CREAM, slide))
		if x.get("col") == null:
			draw_circle(box.position + Vector2(12, bh / 2.0), 7, Color(P.K_GOLD, slide), true, -1.0, false)
			draw_string(small, box.position + Vector2(9, bh / 2.0 + 3.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.K_WOOD_DARK, slide))
		else:   # a little jar filling with spare Take
			var jar := Rect2(box.position + Vector2(7, bh / 2.0 - 7.0), Vector2(10, 13))
			draw_rect(jar.grow(1), Color(P.K_WOOD_DARK, slide))
			draw_rect(jar, Color(0.75, 0.9, 1.0, 0.25 * slide))
			var fill: float = clampf(x.t / 0.6, 0.0, 1.0) * 0.8
			draw_rect(Rect2(jar.position.x, jar.end.y - jar.size.y * fill, jar.size.x, jar.size.y * fill), Color(tc.lightened(0.2), slide))
			draw_rect(Rect2(jar.position.x - 1, jar.position.y - 2, jar.size.x + 2, 2), Color(P.K_GOLD, slide))
		ty += bh + 4.0
	if not callouts.is_empty():
		_draw_callouts(font)
	if flash_a > 0.0:
		draw_rect(Rect2(-4000, -4000, 8640, 8360), Color(1, 0.97, 0.88, flash_a))


## A banner's size, shrunk until its text fits across the screen (portrait is narrow).
func _fit(b: Dictionary) -> int:
	var size: int = b.size
	var font := P.title_font()
	while size > 8 and font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > P.W - 24:
		size -= 8
	return size


## The big titles: each letter on its own, riding a wave. Legendary letters cycle the rainbow,
## slam in from three times their size, wear a dark outline and a gold glow.
func _draw_fancy(b: Dictionary, font: Font) -> void:
	var legend: bool = b.style == "legendary"
	var k: float = b.t / b.dur
	var a: float = 1.0 if k < 0.8 else (1.0 - k) / 0.2
	var base: int = _fit(b)
	var slam: float = 1.0
	if legend and b.t < 0.25:
		slam = lerpf(3.0, 1.0, ease(b.t / 0.25, 0.4))
	elif b.t < 0.08:
		slam = 1.6
	var size: int = int(round(base * slam / 8.0)) * 8
	size = maxi(8, size)
	var w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x: float = P.W / 2.0 - w / 2.0
	var y: float = b.y * P.H / 360.0 - (0.0 if legend else k * 6.0)
	var now: float = Time.get_ticks_msec() / 1000.0
	if legend:   # a dark band behind it, pulsing gold at the edges
		var band := Rect2(Vector2(0, y - size - 10), Vector2(P.W, size + 22))
		draw_rect(band, Color(0, 0, 0, 0.7 * a))
		var pulse: float = 0.5 + 0.5 * sin(now * 9.0)
		draw_rect(Rect2(band.position, Vector2(P.W, 2)), Color(P.K_GOLD, a * (0.5 + 0.5 * pulse)))
		draw_rect(Rect2(band.position + Vector2(0, band.size.y - 2), Vector2(P.W, 2)), Color(P.K_GOLD, a * (0.5 + 0.5 * pulse)))
	else:
		draw_rect(Rect2(Vector2(x - 8, y - size - 4), Vector2(w + 16, size + 12)), Color(0, 0, 0, 0.6 * a))
	for i in range(b.text.length()):
		var ch: String = b.text[i]
		var cw: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var bob: float = sin(now * (9.0 if legend else 6.0) + i * 0.7) * (size * (0.18 if legend else 0.08))
		var p := Vector2(x, y + bob).round()
		var col: Color = b.col
		if legend:
			col = Color.from_hsv(fmod(now * 0.9 + i * 0.08, 1.0), 0.75, 1.0)
		else:
			col = b.col.lerp(P.K_CREAM, 0.35 * (0.5 + 0.5 * sin(now * 7.0 + i * 0.9)))
		if legend:
			for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(2, 2)]:
				draw_string(font, p + o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, a))
			draw_string(font, p + Vector2(0, 1), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(P.K_GOLD, 0.6 * a))
		else:
			draw_string(font, p + Vector2(2, 2), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, a))
		draw_string(font, p, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, a))
		x += cw


## Where the figure in the bottom-left corner stands.
static func corner_foot() -> Vector2:
	return Vector2(30.0, P.H + 14.0)


## Someone standing in at the bottom-left corner: their full-body sprite slides up from the edge,
## waist-up, breathing and (while `talking`) mouthing the words. Returns the head-and-shoulders box
## a speech bubble sits beside.
func _corner_figure(who: String, e: float, lift: float, mood: String, talking: bool, t: float = 0.0) -> Rect2:
	var u: float = 1.15
	var s: float = u * 52.0 / Guides.H
	var foot := Vector2(30.0 - 70.0 * (1.0 - e), P.H + 14.0 - lift)
	var now: float = Time.get_ticks_msec() / 1000.0
	if lift > 0.0:   # standing above someone: a little shadow to stand on
		draw_rect(Rect2(foot.x - 18.0, foot.y - 16.0, 36, 3), Color(0, 0, 0, 0.35 * e))
	Guides.draw(self, who, foot, u, mood, now if not talking else t, talking)
	var top: float = foot.y - Guides.H * s
	return Rect2(Vector2(foot.x - 20.0, top + 4.0 * s), Vector2(40, 40))


func _draw_quip(q: Dictionary, small: Font) -> void:
	var k: float = q.t
	var e: float = clampf(k / 0.25, 0.0, 1.0) * clampf((q.dur - k) / 0.25, 0.0, 1.0)
	e = 1.0 - pow(1.0 - e, 3.0)
	var fit: Dictionary = quip_fit.call() if quip_fit.is_valid() else {}
	var lift: float = 58.0 if corner_k > 0.01 else fit.get("lift", 0.0)   # sit above the guide watching the last ball
	var pr: Rect2 = _corner_figure(q.who, e, lift, "talk" if k < 1.1 else "smile", k < 1.1, k)
	# The bubble stays clear of the screen's buttons: narrow and tall in the table's left column,
	# wide and low (the name on the first line) along the Cage's hint line.
	var ls: int = P.label_size()
	var name_s: String = q.who.to_upper()
	var inline: bool = fit.get("inline", false)
	var name_w: float = small.get_string_size(name_s + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x
	var lines: Array = wrap_lines(small, q.text, fit.get("w", QUIP_W), ls, name_w if inline else 0.0)
	if inline and lines.size() > 2:   # a long one: smaller type, so it stays under the buttons
		ls = P.FONT_SMALL
		name_w = small.get_string_size(name_s + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x
		lines = wrap_lines(small, q.text, fit.get("w", QUIP_W), ls, name_w)
	var w: float = name_w if not inline else 0.0
	for i in range(lines.size()):
		w = maxf(w, small.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x + (name_w if inline and i == 0 else 0.0))
	var step: float = ls + (1.0 if inline else 2.0)
	var h: float = 6.0 + step * (lines.size() + (0 if inline else 1))
	var bub := Rect2(pr.end.x + 6, (P.H - 2.0 if inline else pr.end.y) - h, w + 12, h)
	Art.rbox(self, bub, Color(0.05, 0.03, 0.02, 0.96 * e), Color(P.K_GOLD, e), 3)
	draw_colored_polygon(PackedVector2Array([Vector2(bub.position.x, bub.end.y - 10), Vector2(bub.position.x - 6, bub.end.y - 4), Vector2(bub.position.x, bub.end.y - 4)]), Color(P.K_GOLD, e))
	draw_string(small, bub.position + Vector2(6, ls + 2), name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, Color(P.K_GOLD, e))
	for i in range(lines.size()):
		var at := Vector2(6.0 + (name_w if inline and i == 0 else 0.0), ls + 2 + step * (i if inline else i + 1))
		draw_string(small, bub.position + at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, ls, Color(P.K_CREAM, e))


func _draw_tally(font: Font, small: Font) -> void:
	var k: float = tally.t / tally.dur
	var a := clampf(tally.t / 0.15, 0.0, 1.0) * (1.0 if k < 0.85 else (1.0 - k) / 0.15)
	var ls: int = P.label_size()
	var step: float = ls + 5.0
	var bw := 240.0
	for r in tally.rows:   # wide enough for the longest row at this text size
		bw = maxf(bw, small.get_string_size(r[0] + "    " + r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x + 20.0)
	bw = minf(bw, P.W - 16.0)
	var h: float = 2.0 * ls + 14.0 + tally.rows.size() * step
	var box := Rect2(P.W / 2.0 - bw / 2.0, P.H * 200.0 / 360.0 - h / 2.0, bw, h).abs()
	box.position = box.position.round()
	draw_rect(box, Color(0.04, 0.03, 0.02, 0.92 * a))
	draw_rect(box, Color(P.K_GOLD, a), false, 2.0)
	var tw := font.get_string_size(tally.title, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
	draw_string(font, Vector2(P.W / 2.0 - tw / 2.0, box.position.y + ls + 8).round(), tally.title, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, Color(P.K_GOLD, a))
	for i in range(tally.shown):
		var r: Array = tally.rows[i]
		var y: float = box.position.y + 2.0 * ls + 16.0 + i * step
		draw_string(small, Vector2(box.position.x + 10, y), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, ls, Color(P.K_DIM, a))
		var vw := small.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x
		draw_string(small, Vector2(box.end.x - 10 - vw, y), r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, ls, Color(r[2], a))
		if r.size() > 3 and r[3] == "take":   # a Take amount carries the Take mark, as cash carries its $
			var mh: float = round(ls * 0.72)
			Art.take_mark(self, Vector2(box.end.x - 12 - vw - maxf(1.0, round(mh / 8.0)) * 8.0, y - mh), mh, Color(P.VIOLET, a))


## The magic rake: a gold-glowing T of light. It glides in from the left, sweeps across each
## losing spot in turn, and the chips it passes slide off towards the wheel.
func _draw_rake(r: Dictionary) -> void:
	var pts: Array = r.pts
	var k: float = clampf(r.t / r.dur, 0.0, 1.0)
	var x0: float = pts[0].x - 30.0
	var x1: float = pts[-1].x + 20.0
	var y: float = 0.0
	for p in pts:
		y += p.y
	y /= pts.size()
	var hx: float = lerpf(x0, x1, k)
	var fade: float = 1.0 if r.t < r.dur else maxf(0.0, 1.0 - (r.t - r.dur) / 0.35)
	var head := Vector2(hx, y + 6.0)
	var glow := Color(P.K_GOLD.lightened(0.3), 0.8 * fade)
	# The handle trails up and back; the head is a bar across the felt.
	draw_line(head, head + Vector2(-26, -34), Color(P.K_WOOD.lightened(0.2), 0.9 * fade), 2.0)
	draw_line(head, head + Vector2(-26, -34), Color(glow, 0.25 * fade), 4.0)
	draw_rect(Rect2(head - Vector2(1, 9), Vector2(3, 18)), Color(P.K_WOOD.lightened(0.35), fade))
	draw_rect(Rect2(head - Vector2(2, 10), Vector2(5, 20)), Color(glow, 0.3 * fade), false, 1.0)
	draw_rect(Rect2((head + Vector2(-26, -34)).round() - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 0.85, fade))
	for i in range(3):
		draw_rect(Rect2((head + Vector2(-4 - i * 7 - fmod(r.t * 40.0, 7.0), randf_range(-8, 8))).round(), Vector2(1, 1)), Color(P.K_GOLD, 0.6 * fade))
	# The chips: still on their spot until the rake reaches them, then swept towards the wheel.
	for p in pts:
		var reached: float = clampf((hx - p.x + 6.0) / 30.0, 0.0, 1.0)
		if reached >= 1.0 and r.t > r.dur:
			continue
		var cp: Vector2 = p.lerp(r.to, reached * reached)
		_chip_dot(cp, 3.0 * (1.0 - reached * 0.6), Color(P.K_CREAM, 1.0 - reached * 0.8))


func _chip_dot(p: Vector2, rad: float, col: Color) -> void:
	draw_circle(p.round() + Vector2(0, 1), rad, col.darkened(0.5), true, -1.0, false)
	draw_circle(p.round(), rad, col, true, -1.0, false)
	draw_circle(p.round(), rad * 0.5, col.lightened(0.3), true, -1.0, false)
