extends RefCounted
const P := preload("res://scenes/ui/palette.gd")
## The casino around you, out of focus and quietly alive. Shared by the backdrop behind every
## screen (scenes/ui/backdrop.gd) and the home screen's live table (scenes/ui/table_scene.gd):
##   - bokeh: the lights of other tables and the bar, drifting and floating gently, breathing
##   - people passing: a soft dark silhouette walks by now and then, hiding lights as it goes
##   - far-table flashes: somewhere across the room a table's lights flare (someone won)
##   - glints: a brief four-point sparkle off brass
## `level` scales everything: 1 full (home), 0.5 calm (behind the table and Cage), 0 frozen.
## Fixed pools, no allocations per frame.

const MAX_PASSERS := 2
const FLAKES := 46

## The season dressing the room (Options > Seasonal: on by default): "winter" (1 Dec - 6 Jan:
## red, green and gold lights, snow drifting past), "halloween" (20 Oct - 2 Nov: orange and
## violet lights, falling leaves), "valentine" (8 - 14 Feb: pink lights), or "".
static var seasonal_on := true
var season := ""
var _season_t := 2.0
var flakes: Array = []     ## {x, y, v, sway, r}: snow or leaves, in front of the room


static func season_for(date: Dictionary) -> String:
	var m: int = int(date.get("month", 1))
	var d: int = int(date.get("day", 1))
	if (m == 12) or (m == 1 and d <= 6):
		return "winter"
	if (m == 10 and d >= 20) or (m == 11 and d <= 2):
		return "halloween"
	if m == 2 and d >= 8 and d <= 14:
		return "valentine"
	return ""


static func current_season() -> String:
	return season_for(Time.get_date_dict_from_system()) if seasonal_on else ""


const SEASON_COLS := {
	"winter": ["#ff4a4a", "#4ade80", "#ffd98a", "#f4f4ff", "#ffb347"],
	"halloween": ["#ff8a1f", "#a855f7", "#ffb347", "#ff8a1f", "#7c3aed"],
	"valentine": ["#ff6b8b", "#ff9ab0", "#ffd98a", "#ff4d79", "#ffc2d1"],
}

var t := 0.0
var bokeh: Array = []      ## {x, y, r, c, ph, vx, flash}
var passers: Array = []    ## {on, x, dir, speed, h, hat, tray}
var glint := {"on": false, "x": 0.0, "y": 0.0, "age": 0.0}
var _next_passer := 4.0
var _next_flash := 3.0
var _next_glint := 2.0
var rng := RandomNumberGenerator.new()


func _init(seed_v: int = 7, count: int = 34, top: float = 0.04, bottom: float = 0.7) -> void:
	rng.seed = seed_v
	var cols := [Color("#ffb347"), Color("#ff6b8b"), Color("#ffd98a"), Color("#ffb347"), Color("#7fb8ff")]
	for i in range(count):
		bokeh.append({"x": rng.randf(), "y": rng.randf_range(top, bottom), "r": rng.randf_range(4.0, 16.0),
			"c": cols[rng.randi() % cols.size()], "ph": rng.randf() * TAU, "vx": rng.randf_range(-0.012, 0.012), "flash": 0.0,
			"wp": rng.randf() * TAU, "wf": rng.randf_range(0.25, 0.45)})
	for i in range(MAX_PASSERS):
		passers.append({"on": false, "x": 0.0, "dir": 1.0, "speed": 0.04, "h": 0.3, "hat": false, "tray": false})
	for i in range(FLAKES):
		flakes.append({"x": rng.randf(), "y": rng.randf(), "v": rng.randf_range(0.02, 0.05), "sway": rng.randf() * TAU, "r": rng.randf_range(0.6, 1.6)})
	set_season(current_season())


## Dress the room for `s` ("" for the usual lights): the bokeh take the season's colours.
func set_season(s_in: String) -> void:
	season = s_in
	var cols: Array = SEASON_COLS.get(season, ["#ffb347", "#ff6b8b", "#ffd98a", "#ffb347", "#7fb8ff"])
	for i in range(bokeh.size()):
		bokeh[i].c = Color(cols[i % cols.size()])


## Move everything on by `delta` seconds at `level` (0 = frozen).
func update(delta: float, level: float) -> void:
	if level <= 0.0:
		return
	var d := delta * (0.6 + 0.4 * level)   # calm also moves a little slower
	t += d
	_season_t -= delta
	if _season_t <= 0.0:   # the Options switch (or midnight) can change the season
		_season_t = 2.0
		var want := current_season()
		if want != season:
			set_season(want)
	for b in bokeh:
		b.x = fposmod(b.x + b.vx * d, 1.0)
		b.flash = maxf(0.0, b.flash - d * 0.8)
	if season in ["winter", "halloween"]:
		for f in flakes:   # snow (or leaves) drifting down past the room
			f.y += f.v * d * (0.6 if season == "halloween" else 1.0)
			f.sway += d * 1.3
			if f.y > 1.02:
				f.y = -0.02
				f.x = rng.randf()
	# People walking past, out of focus.
	_next_passer -= d
	if _next_passer <= 0.0:
		_next_passer = rng.randf_range(6.0, 14.0) / maxf(0.35, level)
		for p in passers:
			if not p.on:
				p.on = true
				p.dir = 1.0 if rng.randf() < 0.5 else -1.0
				p.x = -0.12 if p.dir > 0.0 else 1.12
				p.speed = rng.randf_range(0.03, 0.055)
				p.h = rng.randf_range(0.26, 0.36)
				p.hat = rng.randf() < 0.45
				p.tray = rng.randf() < 0.3
				break
	for p in passers:
		if p.on:
			p.x += p.dir * p.speed * d
			if p.x < -0.2 or p.x > 1.2:
				p.on = false
	# A far table's lights flare: someone over there just won.
	_next_flash -= d
	if _next_flash <= 0.0:
		_next_flash = rng.randf_range(4.0, 9.0) / maxf(0.35, level)
		var b0: Dictionary = bokeh[rng.randi() % bokeh.size()]
		b0.flash = 1.0
		for b in bokeh:
			if b != b0 and absf(b.x - b0.x) < 0.06 and absf(b.y - b0.y) < 0.08:
				b.flash = 0.7
	# A glint off brass.
	_next_glint -= d
	if _next_glint <= 0.0:
		_next_glint = rng.randf_range(2.0, 5.0) / maxf(0.35, level)
		glint.on = true
		glint.x = rng.randf()
		glint.y = rng.randf_range(0.1, 0.6)
		glint.age = 0.0
	if glint.on:
		glint.age += d
		if glint.age > 0.6:
			glint.on = false


## Draw into `ci` over a `size` area. `s` scales pixel sizes (the home table renders bigger).
func draw_back(ci: CanvasItem, size: Vector2, level: float, s: float = 1.0) -> void:
	var a_mul: float = 0.55 + 0.45 * clampf(level, 0.0, 1.0)
	for b in bokeh:
		var breathe := 1.0 + 0.12 * sin(t * 0.9 + b.ph)
		var a: float = (0.07 + 0.04 * sin(t * 1.1 + b.ph) + 0.25 * b.flash) * a_mul
		# Each light wanders on its own slow loop: a float up and down, a sway side to side.
		var c := Vector2((b.x + 0.008 * sin(t * b.wf * 0.7 + b.wp)) * size.x, (b.y + 0.014 * sin(t * b.wf + b.wp)) * size.y)
		var r: float = b.r * s * breathe * (1.0 + 0.4 * b.flash)
		ci.draw_circle(c, r, Color(b.c, a * 0.6), true, -1.0, false)
		ci.draw_circle(c, r * 0.72, Color(b.c, a), true, -1.0, false)
		ci.draw_circle(c, r * 0.4, Color(b.c.lightened(0.2), a * 0.8), true, -1.0, false)
	draw_people(ci, size, level, s)


## Silhouettes walk in front of the lights (out of focus: soft layered edges).
func draw_people(ci: CanvasItem, size: Vector2, level: float, s: float = 1.0) -> void:
	var a_mul: float = 0.55 + 0.45 * clampf(level, 0.0, 1.0)
	for p in passers:
		if p.on:
			_passer(ci, size, p, a_mul, s)


func draw_front(ci: CanvasItem, size: Vector2, level: float, s: float = 1.0) -> void:
	var a_mul: float = 0.5 + 0.5 * clampf(level, 0.0, 1.0)
	if season in ["winter", "halloween"] and level > 0.0:
		var fa: float = (0.55 if season == "winter" else 0.7) * a_mul * (0.5 if P.LIGHT else 1.0)
		for f in flakes:
			var fp := Vector2((f.x + 0.012 * sin(f.sway)) * size.x, f.y * size.y).round()
			if season == "winter":
				var fr: float = maxf(1.0, round(f.r * s))
				ci.draw_rect(Rect2(fp, Vector2(fr, fr)), Color(0.95, 0.97, 1.0, fa * (0.5 + 0.3 * f.r)))
			else:   # a leaf: two pixels, turning as it falls
				var lc := Color("#c2410c") if f.r > 1.1 else Color("#d97706")
				var w: float = round(2.0 * s) if sin(f.sway * 2.0) > 0.0 else round(1.0 * s)
				ci.draw_rect(Rect2(fp, Vector2(maxf(1.0, w), maxf(1.0, round(s)))), Color(lc, fa))
	if glint.on:
		var g: float = sin(glint.age / 0.6 * PI)
		var c := Vector2(glint.x * size.x, glint.y * size.y).round()
		var col := Color(1.0, 0.92, 0.7, 0.8 * g * a_mul)
		var arm: float = maxf(1.0, round(3.0 * g * s))
		ci.draw_rect(Rect2(c - Vector2(arm, 0), Vector2(arm * 2 + 1, 1)), col)
		ci.draw_rect(Rect2(c - Vector2(0, arm), Vector2(1, arm * 2 + 1)), col)


## A passer-by: shoulders, head and maybe a hat or a waiter's tray, drawn soft (three layers).
func _passer(ci: CanvasItem, size: Vector2, p: Dictionary, a_mul: float, s: float) -> void:
	var h: float = p.h * size.y
	var x: float = p.x * size.x
	var base := size.y * 0.78
	var bob: float = absf(sin(t * 5.0 + p.x * 20.0)) * 2.0 * s   # a walking bob
	var col := Color(0.015, 0.01, 0.025)
	if P.LIGHT:   # a pale room: people pass as soft shadows, not black cut-outs
		a_mul *= 0.35
	for layer in range(3):
		var grow: float = (2 - layer) * 3.0 * s
		var a: float = (0.12 + layer * 0.1) * a_mul
		var top := base - h - bob
		# Body: a rounded capsule.
		var bw: float = h * 0.34 + grow
		ci.draw_rect(Rect2(x - bw / 2.0, top + h * 0.3, bw, h * 0.7 + grow), Color(col, a))
		ci.draw_circle(Vector2(x, top + h * 0.32), bw / 2.0, Color(col, a), true, -1.0, false)
		# Head.
		ci.draw_circle(Vector2(x, top + h * 0.12), h * 0.1 + grow * 0.5, Color(col, a), true, -1.0, false)
		if p.hat:
			ci.draw_rect(Rect2(x - h * 0.15 - grow * 0.5, top + h * 0.04, h * 0.3 + grow, h * 0.03 + 1), Color(col, a))
			ci.draw_rect(Rect2(x - h * 0.09, top - h * 0.04, h * 0.18, h * 0.09), Color(col, a))
		if p.tray:
			var tx: float = x + p.dir * h * 0.22
			ci.draw_rect(Rect2(tx - h * 0.12, top + h * 0.3, h * 0.24 + grow, h * 0.025 + 1), Color(col, a))
