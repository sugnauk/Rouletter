extends Control
## The night map: tonight's room of the Gilded Ace and its three tables. A marquee up top names the
## night and the room (its bulbs chase round the sign); a carpet runner links three booths, each a
## table seen from above with whoever runs it standing behind: the Dealer at the Floor and the High
## Roller, the Enforcer (bigger, in a red glow) at the boss. Paid tables are stamped PAID, skipped
## ones SKIPPED; your token waits by the next one. A Floor or High Roller table can be skipped for
## the small reward on its tag: PLAY or SKIP. It opens at the start of every night, before any
## table you could skip, and from the Cage's night track (to look). `done` runs when you PLAY.

const P := preload("res://scenes/ui/palette.gd")
const Controls := preload("res://core/controls.gd")
const Art := preload("res://scenes/ui/art.gd")
const Content := preload("res://core/content.gd")
const RoomArt := preload("res://scenes/ui/room_art.gd")
const Guides := preload("res://scenes/ui/guides.gd")

var main
var plan: Array = []
var title := ""
var room: Dictionary = {}
var t := 0.0
var done: Callable
var skipped_now := false          ## a table was skipped while the map was open
var stamp_t: Dictionary = {}      ## table idx -> when its SKIPPED stamp landed (for the thud)
var play_rect := Rect2()
var skip_rect := Rect2()
var overflows := 0                ## words that still didn't fit their box at the smallest size (smoke checks)


func setup(main_in) -> void:
	main = main_in
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)


func open(done_in: Callable = Callable()) -> void:
	done = done_in
	skipped_now = false
	stamp_t = {}
	_refresh()
	t = 0.0
	size = Vector2(P.W, P.H)
	position = Vector2.ZERO
	visible = true
	move_to_front()   # over the Cage's boxes and the guides' bubble
	set_process(true)
	Sfx.play("chip_place", 0.8)
	queue_redraw()


func _refresh() -> void:
	var run = main.run
	plan = run.night_plan()
	room = run.room()
	title = "NIGHT %d" % (run.night + 1)


func is_open() -> bool:
	return visible


## Can the table you're at be skipped from here?
func can_skip() -> bool:
	return main != null and main.run.can_skip()


func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	if skipped_now:   # the table you were headed for was skipped: go wherever the run is now
		done = Callable()
		main.route()
		return
	if done.is_valid():
		var d := done
		done = Callable()
		d.call()


func skip() -> void:
	if not can_skip():
		return
	var idx: int = main.run.table_idx
	if main.skip_table().is_empty():
		return
	skipped_now = true
	main.run.table.intro_seen = true   # this map stands in for the next table's
	stamp_t[idx] = t
	_refresh()


func _gui_input(e: InputEvent) -> void:
	var pressed: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if not pressed:
		return
	accept_event()
	if t < 0.3:   # a moment to land, so a stray tap doesn't skip it
		return
	var at: Vector2 = e.position
	if can_skip():
		if skip_rect.grow(4).has_point(at):
			skip()
		elif play_rect.grow(4).has_point(at):
			close()
	else:
		close()


func _unhandled_input(e: InputEvent) -> void:
	if visible and Controls.action_of(e) in ["spin", "pause"]:
		close()
		get_viewport().set_input_as_handled()
		return
	if not visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
		close()
		get_viewport().set_input_as_handled()
	elif e.keycode == KEY_S and can_skip():
		skip()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


# --- Layout ------------------------------------------------------------------------------------

## How much taller than 8px the text is: the marquee, ribbons and buttons grow by it.
func _grow() -> float:
	return float(P.label_size() - 8)


## The sign, measured from its words: the night's neon title, then the room's name.
func _sign_w() -> float:
	return minf(P.W - 24.0, 420.0)


func _title_size() -> int:
	return Art.fit_size(P.title_font(), [title], 24, _sign_w() - 30.0, 16)


func _cap(sz: int) -> float:
	return P.title_font().get_ascent(sz) - 3.0   # the letters' height, glow included


func _sign_h() -> float:
	return 6.0 + _cap(_title_size()) + 4.0 + P.label_size() + 8.0


## Where the booths start: under the sign, the goal bar, its line and the night's order.
func _top() -> float:
	return 6.0 + _sign_h() + 10.0 + _under_sign().size() * (P.label_size() + 4.0) + (P.label_size() + 4.0) / 2.0 + (8.0 if P.portrait else 12.0)


## The lines under the sign: the run's goal and the night's order, on one line when they fit.
func _under_sign() -> Array:
	var run = main.run
	var gl: String = ("GOAL MADE: PLAYING ON" if run.goal_reached() else "TAKE %s / %s" % [P.num_short(run.goal_progress()), P.num_short(run.goal_total())])
	var order := "Floor, then High Roller (pays more), then the Enforcer"
	if plan.size() == 3 and plan.all(func(e): return e.boss):
		order = "Three Enforcers tonight, one after another"
	order = order.to_upper()
	var one: String = gl + "   -   " + order
	if P.font().get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x <= P.W - 16.0:
		return [one]
	return [gl, order]


## Wide screens: how much of the full-size scene (dealer, table) a booth has room for, keeping
## the words' share as the text grows.
func _scale(r: Rect2) -> float:
	return clampf((r.size.y - _grow() * 6.0) / 212.0, 0.6, 1.0)


func _btn_h() -> float:
	return maxf(26.0 if not P.touch else 34.0, P.label_size() + 12.0)


## Room under the booths for PLAY / SKIP and the lines saying what skipping gives.
func _bottom() -> float:
	if main == null or not can_skip():
		return P.H - (P.label_size() + 26.0)
	return P.H - (_btn_h() + 18.0 + _why_lines(P.font()).size() * (P.label_size() + 2.0) + 4.0)


## What skipping the table you're at gives, wrapped to the screen (two lines at most).
func _why_lines(font: Font) -> Array:
	var run = main.run
	var ls: int = P.label_size()
	var gets: String = "Skip it for: " + run.skip_text(run.skip_reward())
	var cost: String = run.skip_cost_text()
	var lines: Array = _wrap(gets + " " + cost, font, P.W - 16.0, ls)
	if lines.size() > 2:   # each half on its own lines
		lines = _wrap(gets, font, P.W - 16.0, ls)
		lines.append_array(_wrap(cost, font, P.W - 16.0, ls))
	return lines.slice(0, 4)


## The largest size up to `hi` (down to 8) at which `s` fits `w`; counts it if even 8 is too wide.
func _fit(font: Font, s: String, hi: int, w: float) -> int:
	var sz: int = Art.fit_size(font, [s], hi, w)
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w + 0.5:
		overflows += 1
	return sz


## Baseline that centres text of size `sz` in a box from `y` of height `h`.
func _mid(font: Font, y: float, h: float, sz: int) -> float:
	return round(y + (h + font.get_ascent(sz) - font.get_descent(sz)) / 2.0)


## Booth `i`: side by side when wide (the boss a little bigger), stacked when the phone is upright.
func card_rect(i: int) -> Rect2:
	var top := _top()
	var bot := _bottom()
	if P.portrait:
		var gap := 14.0
		var h: float = (bot - top - gap * 2) / 3.0
		var w: float = minf(P.W - 24.0, 330.0)
		return Rect2(Vector2((P.W - w) / 2.0, top + i * (h + gap)), Vector2(w, h))
	var cw := 178.0
	var bw := 204.0
	var gap2 := 18.0
	var x0: float = (P.W - (cw * 2 + bw + gap2 * 2)) / 2.0
	var x: float = x0 + i * (cw + gap2)
	var lift: float = 8.0 if i == 2 else 0.0
	return Rect2(Vector2(x, top - lift), Vector2(bw if i == 2 else cw, bot - top + lift))


func _accent() -> Color:
	return Color(room.get("accent", "#ffd24a"))


# --- Drawing -----------------------------------------------------------------------------------

func _draw() -> void:
	if not visible:
		return
	overflows = 0
	var k: float = clampf(t / 0.2, 0.0, 1.0)
	var bg: Color = P.BG.lerp(Color(room.get("low", "#000000")), 0.35)
	draw_rect(Rect2(Vector2(-4000, -4000), Vector2(8640, 8360)), Color(bg, 0.97 * k))
	if RoomArt.has(room):   # the room itself, dimmed behind the booths
		var inv: Transform2D = get_global_transform_with_canvas().affine_inverse()
		var win: Rect2 = inv * Rect2(Vector2.ZERO, get_viewport_rect().size)
		RoomArt.draw(self, room, win.size, t, k, 1.0, win.position)
		draw_rect(win, Color(bg, (0.9 if P.LIGHT else 0.5) * k))
	var font := P.font()
	var tf := P.title_font()
	_marquee(font, tf, k)
	_runner(k)
	for i in range(plan.size()):
		_booth(i, plan[i], font, tf, k)
	_buttons(font, tf, k)


## The sign: a framed marquee with chasing bulbs, the night in neon and the room beneath.
func _marquee(font: Font, tf: Font, k: float) -> void:
	var w: float = _sign_w()
	var r := Rect2(Vector2((P.W - w) / 2.0, 6), Vector2(w, _sign_h()))
	var acc := _accent()
	Art.rbox(self, r, Color(Color("#120c08"), 0.96 * k), Color(P.GOLD.darkened(0.2), k), 6, 2)
	Art.rbox(self, r.grow(-5), Color(0, 0, 0, 0), Color(acc.darkened(0.3), 0.7 * k), 4, 1)
	# Bulbs round the frame, every third one lit and chasing.
	var n := int((r.size.x + r.size.y) * 2.0 / 12.0)
	for i in range(n):
		var p := _perimeter(r.grow(-2), float(i) / n)
		var lit: bool = (i + int(t * 8.0)) % 3 == 0
		draw_circle(p, 2.0, Color(Color("#fff2c0") if lit else Color("#5a4420"), k), true, -1.0, false)
		if lit:
			draw_circle(p, 4.0, Color(1.0, 0.85, 0.4, 0.18 * k), true, -1.0, false)
	var flick: float = 1.0 if fmod(t, 5.3) > 0.12 else 0.4
	var ts: int = _title_size()
	var base: float = r.position.y + 6.0 + _cap(ts)
	Art.neon(self, Vector2(P.W / 2.0, base - ts / 2.0), title, ts, P.GOLD, k, flick)
	var rn: String = str(room.get("name", "")).to_upper()
	Art.text8(self, font, Vector2(P.W / 2.0, r.end.y - 7.0), rn, _fit(font, rn, P.label_size(), r.size.x - 20.0), Color(acc, k), true)
	# The run's goal, as a thin bar under the sign.
	var run = main.run
	var bw: float = minf(r.size.x - 40.0, 300.0)
	var bar := Rect2(Vector2((P.W - bw) / 2.0, r.end.y + 6), Vector2(bw, 4))
	draw_rect(bar.grow(1), Color(0, 0, 0, 0.6 * k))
	var f: float = clampf(run.goal_progress() / maxf(1.0, run.goal_total()), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), Color(P.GOLD, k))
	# The run's goal, and the night's order in words: the tables pay more as you go, the Enforcer last.
	var ls: int = P.label_size()
	var y: float = bar.end.y + 2.0
	for ln in _under_sign():
		y += ls + (0.0 if y == bar.end.y + 2.0 else 4.0)
		Art.text8(self, font, Vector2(P.W / 2.0, y), ln, _fit(font, ln, ls, P.W - 16.0), Color(P.DIM.lerp(P.CREAM, 0.4), k), true)


## A point `f` (0..1) of the way round rect `r`, clockwise from the top left.
func _perimeter(r: Rect2, f: float) -> Vector2:
	var per: float = (r.size.x + r.size.y) * 2.0
	var d: float = f * per
	if d < r.size.x:
		return r.position + Vector2(d, 0)
	d -= r.size.x
	if d < r.size.y:
		return r.position + Vector2(r.size.x, d)
	d -= r.size.y
	if d < r.size.x:
		return r.end - Vector2(d, 0)
	d -= r.size.x
	return Vector2(r.position.x, r.end.y - d)


## The carpet runner the booths stand along, in the room's colour, with gold edging.
func _runner(k: float) -> void:
	var a := card_rect(0)
	var c := card_rect(2)
	var carpet: Color = Color(room.get("low", "#2a0e0e")).lightened(0.12)
	if P.portrait:
		var x: float = a.position.x + 52.0
		var rr := Rect2(Vector2(x - 12, a.position.y + 20), Vector2(24, c.end.y - a.position.y - 40))
		draw_rect(rr, Color(carpet, 0.9 * k))
		draw_rect(Rect2(rr.position, Vector2(2, rr.size.y)), Color(P.GOLD.darkened(0.3), k))
		draw_rect(Rect2(Vector2(rr.end.x - 2, rr.position.y), Vector2(2, rr.size.y)), Color(P.GOLD.darkened(0.3), k))
		return
	var y: float = a.position.y + 96.0 * _scale(a)
	var rh := Rect2(Vector2(a.position.x + 20, y - 9), Vector2(c.end.x - a.position.x - 40, 18))
	draw_rect(rh, Color(carpet, 0.9 * k))
	for i in range(int(rh.size.x / 14.0)):   # a woven diamond pattern down the middle
		var p := Vector2(rh.position.x + 7 + i * 14, y)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(3, 0), p + Vector2(0, 3), p + Vector2(-3, 0)]), Color(carpet.lightened(0.2), 0.7 * k))
	draw_rect(Rect2(rh.position, Vector2(rh.size.x, 2)), Color(P.GOLD.darkened(0.3), k))
	draw_rect(Rect2(Vector2(rh.position.x, rh.end.y - 2), Vector2(rh.size.x, 2)), Color(P.GOLD.darkened(0.3), k))


func _booth(i: int, e: Dictionary, font: Font, tf: Font, k: float) -> void:
	var r := card_rect(i)
	var slide: float = clampf((t - 0.08 * i) / 0.3, 0.0, 1.0)
	slide = 1.0 - pow(1.0 - slide, 3.0)
	r.position.y += (1.0 - slide) * 40.0
	var a: float = slide * k
	var boss: bool = e.boss
	var done_state: bool = e.state in ["cleared", "skipped"]
	var acc := _accent()
	var edge: Color = P.DANGER if boss else acc.darkened(0.35)
	var fill: Color = Color("#2a0e0e") if boss else P.PANEL.lerp(Color(room.get("top", "#000")), 0.35)
	if P.LIGHT:
		fill = Color("#f3d6d0") if boss else P.PANEL
	if e.state == "next" or e.state == "now":
		var pulse: float = 0.5 + 0.5 * sin(t * 5.0)
		Art.rbox(self, r.grow(3), Color(P.GOLD, 0.12 * pulse * a), Color(P.GOLD, (0.5 + 0.5 * pulse) * a), 6, 2)
	Art.rbox(self, r, Color(fill, 0.97 * a), Color(edge, a), 5, 2 if boss else 1)
	if boss:   # the boss's booth glows red from below
		for g in range(3):
			draw_rect(Rect2(r.position + Vector2(3, r.size.y * (0.55 + g * 0.15)), Vector2(r.size.x - 6, r.size.y * 0.15 - 3)), Color(P.DANGER, 0.05 * a))
	# The ribbon: which table of the night.
	var tag: String = ("TABLE %d: BOSS" % (i + 1)) if boss else "TABLE %d" % (i + 1)
	var tsz: int = _fit(font, tag, P.label_size(), r.size.x - 32.0)
	var tw: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz).x + 12
	var th: float = tsz + 4.0
	var rib := Rect2(Vector2(r.get_center().x - tw / 2.0 if not P.portrait else r.position.x + 10, r.position.y - th / 2.0), Vector2(tw, th))
	Art.rbox(self, rib, Color(P.DANGER if boss else P.WOOD_DARK, a), Color(P.GOLD if boss else acc.darkened(0.2), a), 3)
	Art.text8(self, font, Vector2(rib.get_center().x, _mid(font, rib.position.y, th, tsz)), tag, tsz, Color(P.CREAM, a), true)
	# The scene: whoever runs it, behind a table seen from above.
	var who: String = Content.ENFORCERS[e.enforcer].name if boss and e.enforcer != "" else "Dealer"
	var sc: float = _scale(r)
	var scene_c: Vector2 = Vector2(r.get_center().x, r.position.y + 92 * sc) if not P.portrait else Vector2(r.position.x + 62, r.position.y + r.size.y * 0.62)
	var u: float = (1.6 if boss else 1.45) * sc if not P.portrait else clampf(r.size.y / 100.0, 1.2, 2.0) * (1.1 if boss else 1.0)
	var rx_max: float = (r.size.x * 0.42) if not P.portrait else 56.0
	var tint := a * (0.45 if done_state else 1.0)
	_scene(scene_c, who, u, boss, tint, i, rx_max)
	# The words.
	if P.portrait:
		_words_wide(r, e, font, tf, a, who)
	else:
		_words_tall(r, e, font, tf, a, who)
	if e.get("skip", "") != "" and not done_state:
		_skip_tag(r, e, font, a * (1.0 if e.state in ["now", "next"] else 0.6))
	if e.state == "next" or e.state == "now":   # your token, on the runner beside it
		var tok: Vector2 = Vector2(r.position.x + 14, r.position.y + 96 * _scale(r)) if not P.portrait else Vector2(r.position.x + 14, scene_c.y - 30)
		tok.y += sin(t * 4.0) * 1.5
		Art.bet_chip(self, tok, 7.0, P.GOLD, 1, 0.6)
		Art.text(self, font, tok + Vector2(0, -10), "YOU", 8, Color(P.GOLD, a), true)
	if e.state == "cleared":
		_stamp(r, "PAID", Color("#c8302a"), a, 1.0)
	elif e.state == "skipped":
		var since: float = t - float(stamp_t.get(i, -10.0))
		var land: float = clampf(since / 0.22, 0.0, 1.0)
		_stamp(r, "SKIPPED", Color("#8aa4c8"), a * land, lerpf(2.2, 1.0, 1.0 - pow(1.0 - land, 3.0)))


## A dealer (or the boss) standing behind an oval table with a little wheel and a stack of chips.
func _scene(c: Vector2, who: String, u: float, boss: bool, a: float, i: int, rx_max: float) -> void:
	var rx: float = minf(40.0 * u, rx_max)
	var ry: float = minf(11.0 * u, rx * 0.32)
	# The figure first: the table covers them from the waist down.
	if a > 0.0:
		Guides.draw(self, who, c + Vector2(0, ry * 0.6), u, "smile", t + i * 1.3, false, i == 2 and not P.portrait)
	_ellipse(c + Vector2(0, 4), rx + 3, ry + 3, Color(0, 0, 0, 0.45 * a))               # its shadow
	_ellipse(c, rx + 3, ry + 3, Color(P.WOOD.lightened(0.15), a))                      # the rail
	_ellipse(c, rx, ry, Color(Color("#7a1414") if boss else Color("#1f6a3a"), a))       # the felt
	_ellipse(c + Vector2(0, -2), rx * 0.86, ry * 0.6, Color(1, 1, 1, 0.05 * a))         # its sheen
	var wc := c + Vector2(-rx * 0.5, 0)                                                 # the wheel
	draw_circle(wc, ry * 0.75, Color(P.WOOD.darkened(0.2), a), true, -1.0, false)
	for s in range(8):
		var ang: float = t * 1.5 + s * TAU / 8.0
		draw_line(wc, wc + Vector2(cos(ang), sin(ang) * 0.6) * ry * 0.65, Color(Color("#c8302a") if s % 2 == 0 else Color("#101010"), a), 2.0)
	draw_circle(wc, 2.0, Color(P.GOLD, a), true, -1.0, false)
	for s in range(3):                                                                    # a chip stack
		draw_circle(c + Vector2(rx * 0.5, -s * 2.0), 3.0 * minf(u, 1.5), Color(Color("#2a6cd0") if s % 2 else Color("#d03030"), a), true, -1.0, false)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for s in range(28):
		var ang: float = s * TAU / 28.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	draw_colored_polygon(pts, col)


## Wide screens: name, payment and notes under the scene.
func _words_tall(r: Rect2, e: Dictionary, font: Font, tf: Font, a: float, who: String) -> void:
	var sc: float = _scale(r)
	_words(Vector2(r.get_center().x, r.position.y + 116 * sc), r.size.x - 12.0, r.end.y, true, e, font, tf, a, who, 30.0 * sc)


## Upright phones: the scene at the left, the words beside it.
func _words_wide(r: Rect2, e: Dictionary, font: Font, tf: Font, a: float, who: String) -> void:
	var x: float = r.position.x + 128
	_words(Vector2(x, r.position.y + 6.0 + (P.label_size() + 4.0) / 2.0 + 2.0), r.end.x - x - 8.0, r.end.y, false, e, font, tf, a, who)


## Name, payment and notes from `at` (their centre when `centred`, else their left edge),
## `w` wide, ending above `bot` (and the SKIP tag). Each line shrinks to fit rather than spill.
func _words(at: Vector2, w: float, bot: float, centred: bool, e: Dictionary, font: Font, tf: Font, a: float, who: String, rise: float = 0.0) -> void:
	var nm: String = (who if e.boss else e.name).to_upper()
	var name_col := Color(P.GOLD if not e.boss else P.CREAM, a)
	var lines: Array = [nm]
	var nsz: int = Art.fit_size(tf, lines, 16, w)
	if tf.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x > w and nm.contains(" "):
		lines = _halves(nm)   # a long name goes on two lines
		nsz = Art.fit_size(tf, lines, 16, w)
	var ls: int = P.label_size()
	var pay_s: String = P.num_fit(e.target, w, ls, "PAY ")
	var psz: int = _fit(font, pay_s, ls, w)
	var head_h: float = lines.size() * (nsz * 0.65 + 6.0) + 4.0 + psz + 8.0
	var limit: float = bot - (_skip_h() + 14.0 if e.get("skip", "") != "" else 8.0)
	var notes: Array = _notes(e)
	var wrap_at := func(sz: int) -> Array:
		var out := []
		for line in notes:
			out.append_array(_wrap(line, font, w, sz))
		return out
	# Short of room, the words first rise (up to `rise`, over the table's lower half), then shrink.
	var wrapped: Array = wrap_at.call(ls)
	var y: float = at.y - clampf(at.y + head_h + wrapped.size() * (ls + 2.0) - limit, 0.0, rise)
	var sz: int = ls
	while y + head_h + wrapped.size() * (sz + 2.0) > limit and sz > 8:
		sz -= 2
		wrapped = wrap_at.call(sz)
	for ln in lines:
		if tf.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x > w + 0.5:
			overflows += 1
		Art.text8(self, tf, Vector2(at.x, y + nsz * 0.65), ln, nsz, name_col, centred)
		y += nsz * 0.65 + 6.0
	y += 4.0
	Art.text8(self, font, Vector2(at.x, y + psz), pay_s, psz, Color(P.GOLD, a), centred)
	y += psz + 8.0
	var col := Color(P.CREAM if not e.boss else (P.DANGER if P.LIGHT else Color("#ffb4a8")), a)
	for wl in wrapped:
		if y + sz + 2.0 > limit:
			overflows += 1
			return
		if font.get_string_size(wl, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w + 0.5:
			overflows += 1
		Art.text8(self, font, Vector2(at.x, y + sz), wl, sz, col, centred)
		y += sz + 2.0


## A name split at the space nearest its middle.
func _halves(s: String) -> Array:
	var best := -1
	for i in range(s.length()):
		if s[i] == " " and (best < 0 or absi(i - s.length() / 2) < absi(best - s.length() / 2)):
			best = i
	return [s.substr(0, best), s.substr(best + 1)]


func _skip_h() -> float:
	return P.label_size() + 6.0


## The reward for skipping this table: a round token with its icon and a short label.
func _skip_tag(r: Rect2, e: Dictionary, font: Font, a: float) -> void:
	var run = main.run
	var id: String = e.skip
	var label: String = "SKIP: " + run.skip_short(id, int(e.idx))
	var h: float = _skip_h()
	var room_w: float = r.size.x - 16.0
	var sz: int = _fit(font, label, P.label_size(), room_w - 30.0)
	var lw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var w: float = minf(lw + 30.0, room_w)
	var at := Vector2(r.get_center().x - w / 2.0, r.end.y - h - 8.0) if not P.portrait else Vector2(r.end.x - w - 8, r.end.y - h - 6.0)
	var box := Rect2(at, Vector2(w, h))
	Art.rbox(self, box, Color(Color("#0e1a2a"), 0.92 * a), Color(Color("#8aa4c8"), a), 8, 1)
	var ic := box.position + Vector2(9, h / 2.0)
	draw_circle(ic, 9.0, Color(Color("#8aa4c8"), a), true, -1.0, false)
	draw_circle(ic, 7.5, Color(Color("#18263a"), a), true, -1.0, false)
	if a > 0.5:
		Art.icon(self, Content.SKIP_REWARDS[id].icon, ic, 1)
	Art.text8(self, font, Vector2(box.position.x + 22, _mid(font, box.position.y, h, sz)), label, sz, Color(Color("#cfe0f8"), a))


func _stamp(r: Rect2, word: String, col: Color, a: float, sc: float) -> void:
	var tf := P.title_font()
	draw_set_transform(r.get_center(), deg_to_rad(-12.0), Vector2(sc, sc))
	var c := Color(col, 0.88 * a)
	var sw: float = tf.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var box := Rect2(Vector2(-sw / 2.0 - 8, -19), Vector2(sw + 16, 32))
	draw_rect(box, Color(0, 0, 0, 0.35 * a))
	draw_rect(box, c, false, 3.0)
	draw_string(tf, Vector2(-sw / 2.0, 8), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## PLAY and SKIP when the table you're at can be skipped; otherwise a tap carries on.
func _buttons(font: Font, tf: Font, k: float) -> void:
	play_rect = Rect2()
	skip_rect = Rect2()
	var y: float = _bottom() + (10.0 if not P.portrait else 12.0)
	if not can_skip():
		if t > 0.6:
			Art.text(self, font, Vector2(P.W / 2.0, P.H - 14), "tap to continue", 8, Color(P.DIM, 0.6 + 0.4 * sin(t * 4.0)), true)
		return
	var run = main.run
	var h: float = _btn_h()
	var gap := 12.0
	var ls: int = P.label_size()
	var skip_label: String = "SKIP: " + run.skip_short(run.skip_reward())
	var pw: float = 120.0 if P.W >= 340.0 else 100.0
	var sw: float = clampf(font.get_string_size(skip_label, HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x + 30.0, 140.0, P.W - 16.0 - pw - gap)
	var total: float = pw + gap + sw
	var x0: float = (P.W - total) / 2.0
	play_rect = Rect2(Vector2(x0, y), Vector2(pw, h))
	skip_rect = Rect2(Vector2(x0 + pw + gap, y), Vector2(sw, h))
	var pulse: float = 0.5 + 0.5 * sin(t * 4.0)
	Art.rbox(self, play_rect, Color(P.GOLD, k), Color(P.GOLD.lightened(0.3 * pulse), k), 5, 2)
	var psz: int = _fit(tf, "PLAY", maxi(16, ls), pw - 12.0)
	Art.text8(self, tf, Vector2(play_rect.get_center().x, _mid(tf, y, h, psz)), "PLAY", psz, Color(Color("#1a1008"), k), true)
	Art.rbox(self, skip_rect, Color(Color("#18263a"), k), Color(Color("#8aa4c8"), k), 5, 2)
	var ssz: int = _fit(font, skip_label, ls, sw - 12.0)
	Art.text8(self, font, Vector2(skip_rect.get_center().x, _mid(font, y, h, ssz)), skip_label, ssz, Color(Color("#cfe0f8"), k), true)
	# What skipping gives, on up to two lines.
	var wy: float = play_rect.end.y + 4.0
	for ln in _why_lines(font):
		var wsz: int = _fit(font, ln, ls, P.W - 16.0)
		wy += wsz + 2.0
		Art.text8(self, font, Vector2(P.W / 2.0, wy), ln, wsz, Color(P.DIM, k), true)


## What's known about a table: the Enforcer's twist, the table's condition and side job.
func _notes(e: Dictionary) -> Array:
	var out := []
	if e.boss and e.enforcer != "":
		out.append(Content.ENFORCERS[e.enforcer].desc)
		var nxt: String = main.run.next_enforcer()
		if main.run.challenge != "gauntlet" and nxt != "" and Content.ENFORCERS.has(nxt):
			out.append("Next night: %s" % Content.ENFORCERS[nxt].name)
	if e.condition != "" and Content.CONDITIONS.has(e.condition):
		out.append("Twist: " + Content.CONDITIONS[e.condition].name)
	if e.job != "" and Content.OBJECTIVES.has(e.job):
		out.append("Job: %s +$%d" % [Content.OBJECTIVES[e.job].name, Content.OBJECTIVES[e.job].cash])
	if e.state in ["next", "now"]:
		var g = main.ghost_gap()
		if g != null:
			out.append(("Ghost: $%s ahead of your best" if g >= 0.0 else "Ghost: $%s behind your best") % P.num(absf(g)))
	if out.is_empty() and e.state == "later" and not e.boss:
		out.append("Twist and job: ? (the Cage tells you)")
	return out


func _wrap(s: String, font: Font, w: float, sz: int = -1) -> Array:
	if sz < 0:
		sz = P.label_size()
	var out := []
	var line := ""
	for word in s.split(" "):
		var tryl: String = word if line == "" else line + " " + word
		if font.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w and line != "":
			out.append(line)
			line = word
		else:
			line = tryl
	if line != "":
		out.append(line)
	return out
