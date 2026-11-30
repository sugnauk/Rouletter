extends Control
## Screen-space effects layer: pixel particles (coin bursts, chip confetti), banners and stamps.
## Sits above the screens and below the dialogue box; never takes input.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const Portraits := preload("res://scenes/ui/portraits.gd")

var parts: Array = []     ## {p, v, col, life, max, size}
var banners: Array = []   ## {text, col, t, dur, y, size}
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
var corner_k := 0.0       ## someone watching from the bottom-left corner (0 hidden .. 1 shown)
var corner_who := "Rosa"
var corner_text := "Fingers crossed."


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Particle budget: phones running the web build stay smooth through coin rain and jackpots.
const MAX_PARTS := 360
const MAX_FLYERS := 60


func burst(pos: Vector2, n: int, cols: Array = [P.GOLD, P.CREAM], speed: float = 110.0) -> void:
	n = mini(n, MAX_PARTS - parts.size())
	for i in range(n):
		var a := randf() * TAU
		var sp := randf_range(0.35, 1.0) * speed
		parts.append({"p": pos, "v": Vector2(cos(a), sin(a) - 0.9) * sp, "col": cols[i % cols.size()],
			"life": randf_range(0.6, 1.1), "max": 1.1, "size": 2 if randf() < 0.7 else 3})


func coin_rain(n: int) -> void:
	n = mini(n, MAX_PARTS - parts.size())
	for i in range(n):
		parts.append({"p": Vector2(randf() * P.W, randf_range(-60, -4)), "v": Vector2(randf_range(-15, 15), randf_range(40, 120)),
			"col": [P.GOLD, P.GOLD.lightened(0.3), P.CREAM][i % 3], "life": 2.4, "max": 2.4, "size": 3})


## style: "" (plain), "wave" (letters ride a wave, shimmering), "legendary" (the works: rainbow
## letters slamming in from three times the size, bobbing, outlined and glowing, shedding sparks).
func banner(text: String, col: Color, dur: float = 1.1, y: float = 120.0, size: int = 16, style: String = "") -> void:
	banners.append({"text": text, "col": col, "t": 0.0, "dur": dur, "y": y, "size": size, "style": style})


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
func pop_text(pos: Vector2, text: String, col: Color = P.GOLD, dur: float = 0.9) -> void:
	texts.append({"text": text, "pos": pos, "col": col, "t": 0.0, "dur": dur})


## A notification card at the top of the screen (Feats).
func toast(title: String, sub: String) -> void:
	toasts.append({"title": title, "sub": sub, "t": -0.6 * toasts.size(), "dur": 2.6})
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
func chip_drop(to: Vector2, n: int, col: Color = P.GOLD) -> void:
	n = clampi(n, 1, 8)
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
func ring(p: Vector2, col: Color = P.CYAN) -> void:
	rings.append({"p": p, "col": col, "t": 0.0, "dur": 0.5})


## A ball (Art.ball `kind`) rolling from `from` to `to`, hopping as it goes.
func roll(from: Vector2, to: Vector2, kind: String, dur: float = 0.6) -> void:
	rolls.append({"from": from, "to": to, "kind": kind, "t": 0.0, "dur": dur})


## A pulse round the edge of the screen (called again to keep it going).
func edge_pulse(col: Color, a: float = 0.5) -> void:
	edge_col = col
	edge_a = maxf(edge_a, a)


func busy() -> bool:
	return not parts.is_empty() or not banners.is_empty() or not stamps.is_empty() or not tally.is_empty()


## Someone says a line from the bottom-left corner: their portrait slides in with a speech bubble
## for a few seconds. Play never stops for it; later quips wait their turn.
func quip(who: String, text: String) -> void:
	if quips.size() >= 3:
		return
	var font := P.font()
	var lines: Array = []
	var cur := ""
	for w in text.split(" "):
		var trial: String = w if cur == "" else cur + " " + w
		if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > QUIP_W:
			lines.append(cur)
			cur = w
		else:
			cur = trial
	lines.append(cur)
	quips.append({"who": who, "lines": lines.slice(0, 3), "t": 0.0, "dur": 2.4 + 0.035 * text.length()})


func skip_quip() -> void:
	if not quips.is_empty():
		quips[0].t = maxf(quips[0].t, quips[0].dur - 0.25)


const QUIP_W := 200.0


func _process(delta: float) -> void:
	if not quips.is_empty():
		quips[0].t += delta
		if quips[0].t >= quips[0].dur:
			quips.pop_front()
		queue_redraw()
	for p in parts:
		p.v.y += 260.0 * delta
		p.p += p.v * delta
		p.life -= delta
	parts = parts.filter(func(p): return p.life > 0.0 and p.p.y < 380.0)
	for b in banners:
		b.t += delta
		if b.get("style", "") == "legendary" and b.t > 0.15 and randf() < 0.9:
			# Sparks shed from the letters as they bob.
			var bw: float = P.title_font().get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fit(b)).x
			var sp := Vector2(P.W / 2.0 + randf_range(-bw / 2.0, bw / 2.0), b.y * P.H / 360.0 - randf() * _fit(b))
			burst(sp, 2, [Color.from_hsv(randf(), 0.7, 1.0), P.GOLD, P.CREAM], 90.0)
	banners = banners.filter(func(b): return b.t < b.dur)
	for s in stamps:
		s.t += delta
	stamps = stamps.filter(func(s): return s.t < s.dur)
	for f in flyers:
		f.t += delta
		if f.t >= f.dur and not f.has("done"):
			f.done = true
			burst(f.to, 3, [f.col, P.CREAM], 50.0)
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
			burst(d.to - Vector2(0, d.h * 2), 2, [d.col, P.CREAM], 40.0)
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
	queue_redraw()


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
	for d in drops:
		if d.t < 0.0:
			continue
		var k: float = clampf(d.t / d.dur, 0.0, 1.0)
		var land: Vector2 = d.to - Vector2(0, d.h * 2)
		var p: Vector2 = land - Vector2(0, 70.0 * (1.0 - k * k))
		if d.t > d.dur:
			p = land
		_chip_dot(p, 3.0, d.col)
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
	for f in flyers:
		if f.t < 0.0:
			continue
		var k: float = clampf(f.t / f.dur, 0.0, 1.0)
		k = k * k
		var p: Vector2 = f.from.lerp(f.mid, k).lerp(f.mid.lerp(f.to, k), k)
		_chip_dot(p, 3.0, f.col)
	for p in parts:
		var a: float = clampf(p.life / 0.4, 0.0, 1.0)
		draw_rect(Rect2(p.p.round(), Vector2(p.size, p.size)), Color(p.col, a))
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
		var w := small.get_string_size(x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var pos: Vector2 = (x.pos - Vector2(w / 2.0, k * 18.0)).round()
		draw_string(small, pos + Vector2(1, 1), x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, a))
		draw_string(small, pos, x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(x.col, a))
	if not tally.is_empty():
		_draw_tally(font, small)
	if corner_k > 0.01:
		var e: float = 1.0 - pow(1.0 - corner_k, 3.0)
		var pr := Rect2(Vector2(6 - 50.0 * (1.0 - e), P.H - 46), Vector2(40, 40))
		draw_rect(pr.grow(2), Color(0, 0, 0, 0.5 * e))
		Portraits.draw(self, corner_who, pr)
		var bw: float = small.get_string_size(corner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10
		var bub := Rect2(pr.end.x + 4, pr.position.y + 6, bw, 14)
		Art.rbox(self, bub, Color(0.05, 0.03, 0.02, 0.9 * e), Color(P.GOLD, e), 3)
		draw_string(small, bub.position + Vector2(5, 10), corner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.CREAM, e))
	if not quips.is_empty():
		_draw_quip(quips[0], small)
	var ty := 30.0
	for x in toasts:
		if x.t < 0.0:
			continue
		var k: float = x.t / x.dur
		var slide: float = clampf(x.t / 0.18, 0.0, 1.0) * (1.0 if k < 0.85 else (1.0 - k) / 0.15)
		var box := Rect2(470, ty - 24.0 * (1.0 - slide), 162, 26).abs()
		box.position = box.position.round()
		draw_rect(box, Color(0.05, 0.03, 0.08, 0.92 * slide))
		draw_rect(box, Color(P.VIOLET, slide), false, 2.0)
		draw_string(small, box.position + Vector2(24, 11), x.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.GOLD, slide))
		draw_string(small, box.position + Vector2(24, 21), x.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.CREAM, slide))
		draw_circle(box.position + Vector2(12, 13), 7, Color(P.GOLD, slide), true, -1.0, false)
		draw_string(small, box.position + Vector2(9, 16), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.WOOD_DARK, slide))
		ty += 30.0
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
		draw_rect(Rect2(band.position, Vector2(P.W, 2)), Color(P.GOLD, a * (0.5 + 0.5 * pulse)))
		draw_rect(Rect2(band.position + Vector2(0, band.size.y - 2), Vector2(P.W, 2)), Color(P.GOLD, a * (0.5 + 0.5 * pulse)))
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
			col = b.col.lerp(P.CREAM, 0.35 * (0.5 + 0.5 * sin(now * 7.0 + i * 0.9)))
		if legend:
			for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(2, 2)]:
				draw_string(font, p + o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, a))
			draw_string(font, p + Vector2(0, 1), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(P.GOLD, 0.6 * a))
		else:
			draw_string(font, p + Vector2(2, 2), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, a))
		draw_string(font, p, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, a))
		x += cw


func _draw_quip(q: Dictionary, small: Font) -> void:
	var k: float = q.t
	var e: float = clampf(k / 0.25, 0.0, 1.0) * clampf((q.dur - k) / 0.25, 0.0, 1.0)
	e = 1.0 - pow(1.0 - e, 3.0)
	var lift: float = 50.0 if corner_k > 0.01 else 0.0   # sit above Rosa when she's watching the last ball
	var pr := Rect2(Vector2(6 - 50.0 * (1.0 - e), P.H - 46 - lift), Vector2(40, 40))
	draw_rect(pr.grow(2), Color(0, 0, 0, 0.55 * e))
	Portraits.draw(self, q.who, pr)
	var w := 0.0
	for ln in q.lines:
		w = maxf(w, small.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var h: float = 14.0 + 10.0 * q.lines.size()
	var bub := Rect2(pr.end.x + 6, pr.end.y - h, w + 12, h)
	Art.rbox(self, bub, Color(0.05, 0.03, 0.02, 0.92 * e), Color(P.GOLD, e), 3)
	draw_colored_polygon(PackedVector2Array([Vector2(bub.position.x, bub.end.y - 10), Vector2(bub.position.x - 6, bub.end.y - 4), Vector2(bub.position.x, bub.end.y - 4)]), Color(P.GOLD, e))
	draw_string(small, bub.position + Vector2(6, 10), q.who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.GOLD, e))
	for i in range(q.lines.size()):
		draw_string(small, bub.position + Vector2(6, 20 + 10 * i), q.lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.CREAM, e))


func _draw_tally(font: Font, small: Font) -> void:
	var k: float = tally.t / tally.dur
	var a := clampf(tally.t / 0.15, 0.0, 1.0) * (1.0 if k < 0.85 else (1.0 - k) / 0.15)
	var h: float = 30.0 + tally.rows.size() * 13.0
	var box := Rect2(P.W / 2.0 - 120, P.H * 200.0 / 360.0 - h / 2.0, 240, h).abs()
	box.position = box.position.round()
	draw_rect(box, Color(0.04, 0.03, 0.02, 0.92 * a))
	draw_rect(box, Color(P.GOLD, a), false, 2.0)
	var tw := font.get_string_size(tally.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_string(font, Vector2(P.W / 2.0 - tw / 2.0, box.position.y + 16).round(), tally.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.GOLD, a))
	for i in range(tally.shown):
		var r: Array = tally.rows[i]
		var y: float = box.position.y + 32.0 + i * 13.0
		draw_string(small, Vector2(box.position.x + 10, y), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(P.DIM, a))
		var vw := small.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(small, Vector2(box.end.x - 10 - vw, y), r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(r[2], a))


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
	var glow := Color(P.GOLD.lightened(0.3), 0.8 * fade)
	# The handle trails up and back; the head is a bar across the felt.
	draw_line(head, head + Vector2(-26, -34), Color(P.WOOD.lightened(0.2), 0.9 * fade), 2.0)
	draw_line(head, head + Vector2(-26, -34), Color(glow, 0.25 * fade), 4.0)
	draw_rect(Rect2(head - Vector2(1, 9), Vector2(3, 18)), Color(P.WOOD.lightened(0.35), fade))
	draw_rect(Rect2(head - Vector2(2, 10), Vector2(5, 20)), Color(glow, 0.3 * fade), false, 1.0)
	draw_rect(Rect2((head + Vector2(-26, -34)).round() - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 0.85, fade))
	for i in range(3):
		draw_rect(Rect2((head + Vector2(-4 - i * 7 - fmod(r.t * 40.0, 7.0), randf_range(-8, 8))).round(), Vector2(1, 1)), Color(P.GOLD, 0.6 * fade))
	# The chips: still on their spot until the rake reaches them, then swept towards the wheel.
	for p in pts:
		var reached: float = clampf((hx - p.x + 6.0) / 30.0, 0.0, 1.0)
		if reached >= 1.0 and r.t > r.dur:
			continue
		var cp: Vector2 = p.lerp(r.to, reached * reached)
		_chip_dot(cp, 3.0 * (1.0 - reached * 0.6), Color(P.CREAM, 1.0 - reached * 0.8))


func _chip_dot(p: Vector2, rad: float, col: Color) -> void:
	draw_circle(p.round() + Vector2(0, 1), rad, col.darkened(0.5), true, -1.0, false)
	draw_circle(p.round(), rad, col, true, -1.0, false)
	draw_circle(p.round(), rad * 0.5, col.lightened(0.3), true, -1.0, false)
