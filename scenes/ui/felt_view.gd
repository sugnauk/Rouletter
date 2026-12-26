extends Control
## Pixel felt: draws every exposed bet area for the run's board, the chips on it, upgrades,
## hover and target highlights, and hit flashes. Emits clicks; it never changes run state itself.

signal bet_clicked(key: String, button: int)
signal bet_hovered(key: String)
signal bet_held(key: String)
signal rack_dropped(index: int, key: String)   ## a rack chip was dragged onto a spot
signal stock_dropped(index: int, key: String)  ## a Cage counter item was dragged onto a spot (drag to buy)        ## touch: a long press on a square

const P := preload("res://scenes/ui/palette.gd")
const Board := preload("res://core/board.gd")
const Placing := preload("res://scenes/ui/placing.gd")
const Preview := preload("res://core/preview.gd")
const Content := preload("res://core/content.gd")
const Art := preload("res://scenes/ui/art.gd")
const WheelArt := preload("res://scenes/ui/wheel_art.gd")
const UpgradeCloth := preload("res://scenes/ui/upgrade_cloth.gd")

const GRID_W := 288.0
const ROW_H := 22.0
const STRIP_H := 15.0
const ZERO_W := 20.0
const COL_W := 22.0
## The vertical felt (portrait): numbers run down the screen in three roomy columns.
const VGRID_LEN := 264.0
const VROW_H := 48.0
const VSTRIP_H := 30.0
const VZERO_W := 22.0
const VCOL_W := 20.0
var vertical := false
var grid_len := GRID_W
var row_h := ROW_H
var strip_h := STRIP_H
var zero_w := ZERO_W
var col_w := COL_W

var run
var rects: Dictionary = {}
var line_rects: Dictionary = {}  ## splits, streets, corners, six-lines: small zones on the felt lines
var hover_key: String = ""
var targets: Array = []          ## keys to highlight (upgrade placement)
## Placing a chip: where it may go (thin gold outline), where its twin sits (green: it'll level
## up), and the chip itself drawn as a ghost under the pointer.
var legal: Dictionary = {}
var best_key := ""                ## while placing: the spot that adds the most Take (a star; see Placing)
var best_job: Dictionary = {}     ## that spot being worked out, a slice a frame
var twins: Dictionary = {}
var ghost: String = ""
var ghost_col: Color = P.K_GOLD
var flashes: Dictionary = {}     ## key -> seconds left
var held_bets: Array = []        ## copies of the bets on the felt as the ball was thrown, shown through the count
var win_glow: Dictionary = {}    ## key -> seconds left: the winning spot keeps glowing after the spin
var pops: Dictionary = {}        ## key -> seconds left (chip placed)
var falls: Dictionary = {}       ## key -> seconds left (a chip dropped here, still falling)
const FALL := 0.36
var fall_bet: Dictionary = {}    ## key -> true: the falling chip is a bet
var nears: Dictionary = {}       ## key -> seconds left (near miss shudder)
var floaters: Array = []         ## {text, pos, t, col}
var _ambient_t := 0.0
var _legend_sig := -1
var _legend := false
var lit: Dictionary = {}         ## multi-ball throws: straight key -> {n, share, t} (numbered rings)
var cell_w: float = 24.0
var preview: Dictionary = {}     ## key -> Color: squares lit by a hover preview (what fires / where a chip pays)
var ring_keys: Dictionary = {}
var pinned: Dictionary = {}      ## pinned bet keys (a small pin on their chips)   ## bet keys that could clear the table on a hit (gold ring on their chips)
var marks := false               ## colour-blind aid: a diamond on every red square
var fit := Vector2.ZERO          ## the box the felt grows to fill (screen axes); ZERO = base size
## The shine: every SHINE_EVERY seconds a faint band of light sweeps across the cloth from the top
## left to the bottom right, and rare and legendary chips glimmer as it passes over them (the star
## of the effect: you see the sweep mostly as the glints rippling along the diagonal). Between
## sweeps legendary chips keep a slow gold aura and the odd twinkle. A big win (flare_sweep) sends
## an extra sweep with brighter glints. All of it is drawn on a light overlay (shine_layer) above
## the felt, so the busy felt itself is never redrawn for it.
const SHINE_EVERY := 7.0
const SHINE_SWEEP := 1.5
const SHINE_W := 30.0
const GLINT_TAIL := 150.0        ## how far behind the band a glint fades out (about 0.3 s of afterglow)
var shine := true                ## off: no sweep, glints or aura (main turns it off with Room motion OFF)
var shine_t := randf() * SHINE_EVERY
var flare := 0.0                 ## 1 right after a big win, fading over its sweep: bigger, brighter glints
var shine_layer: Control
var odds_layer: Control
var odds_on := false             ## the odds view: chance and payout tags on every bet (see set_odds)
var _shine_s := -INF             ## where the band's centre line is this frame (x + y, felt pixels); -INF when idle
var _shine_env := 0.0            ## the band's fade in and out over its sweep
var _glint_spots: Array = []     ## shown rare and legendary chips: {p, rad, leg, ph}, refreshed on each felt redraw
var _aura_tick := 0.0


const ZONE := 8.0               ## width of the clickable strip on a felt line (mouse)
const ZONE_TOUCH := 12.0        ## ...and on touch screens, where fingers need more room
const HOLD_TIME := 0.45         ## touch: holding a square this long opens its edit menu

var zone := ZONE
var press_key := ""             ## touch: square under the finger, pending tap vs hold
var press_t := 0.0


## This wheel's felt and rail colours (each wheel has its own table skin).
var felt_col: Color = P.FELT
var rail_col: Color = P.K_WOOD
var trim_col: Color = P.K_GOLD     ## the felt's printed lines
var weave: String = "plain"     ## the cloth's pattern on the zero and outside boxes
static var _weaves: Dictionary = {}
var round_corners: Dictionary = {}   ## key -> Vector4 radii (tl, tr, br, bl) for the felt's outer corners
const CORNER_R := 5.0


func _enter_tree() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # the cloth weave tiles
	if top_layer == null:
		for spec in [["ClothLayer", "_draw_cloth"], ["PrintLayer", "_draw_print"], ["TopLayer", "_draw_top"], ["AirLayer", "_draw_air"], ["LiveLayer", "_draw_live"]]:
			var l := Control.new()
			l.name = spec[0]
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.set_anchors_preset(Control.PRESET_FULL_RECT)
			l.draw.connect(Callable(self, spec[1]))
			add_child(l)
			set(spec[0].to_snake_case(), l)
	if shine_layer == null:
		shine_layer = Control.new()
		shine_layer.name = "ShineLayer"
		shine_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shine_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		shine_layer.draw.connect(_draw_shine)
		add_child(shine_layer)
	if odds_layer == null:
		odds_layer = Control.new()
		odds_layer.name = "OddsLayer"
		odds_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		odds_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		odds_layer.draw.connect(_draw_odds)
		odds_layer.visible = odds_on or not tell.is_empty() or hot != ""
		add_child(odds_layer)


## The odds view (the table's % button, or O): every bet on the felt gets a tag with its chance
## of hitting this spin and what it pays. With no bets down, the outside boxes show theirs.
func set_odds(on: bool) -> void:
	odds_on = on
	if odds_layer != null:
		odds_layer.visible = on or not tell.is_empty() or hot != ""
		odds_layer.queue_redraw()


## A bet's chance of winning on one throw: its numbers' share of the wheel (crooked pockets weigh more).
func bet_chance(key: String) -> float:
	var B = run.felt.board
	if not B.has_bet(key):
		return 0.0
	var q := 0.0
	for n in B.bet(key).numbers:
		q += run.felt.pocket_chance(n)
	return q


## "2.7%", "18%": one decimal under 10%.
static func pct_text(q: float) -> String:
	var v: float = q * 100.0
	return ("%.1f%%" % v) if v < 9.95 else ("%d%%" % int(round(v)))


## "35:1", "1.5:1".
static func pay_text(x: float) -> String:
	return ("%d:1" % int(round(x))) if absf(x - round(x)) < 0.05 else ("%.1f:1" % x)


## The Tell's lit numbers (cyan frames): the ball lands in one of them.
var tell: Array = []:
	set(v):
		if v != tell:
			tell = v
			if odds_layer != null:
				odds_layer.visible = odds_on or not tell.is_empty() or hot != ""
				odds_layer.queue_redraw()


## Hot Square (a Trick): the spot paying x3 this spin, framed in flame orange.
var hot: String = "":
	set(v):
		if v != hot:
			hot = v
			if odds_layer != null:
				odds_layer.visible = odds_on or not tell.is_empty() or hot != ""
				odds_layer.queue_redraw()


func _draw_odds() -> void:
	if run == null or rects.is_empty():
		return
	var l := odds_layer
	for p in tell:
		var tr: Rect2 = rects.get("S%d" % int(p), Rect2())
		if tr.size != Vector2.ZERO:
			l.draw_rect(tr.grow(-1), Color(P.K_CYAN, 0.22))
			l.draw_rect(tr.grow(-1), P.K_CYAN, false, 2.0)
	if hot != "":
		var hr: Rect2 = rects.get(hot, line_rects.get(hot, Rect2()))
		if hr.size != Vector2.ZERO:
			var flame := Color("#ff7a2e")
			l.draw_rect(hr.grow(-1), Color(flame, 0.25))
			l.draw_rect(hr.grow(-1), flame, false, 2.0)
			# Tag in the bottom-right corner, clear of the number and the chip.
			# Drawn after the Tell frames so a heated Tell number still reads as hot.
			var label := "x%d" % int(Content.HOT_SQUARE_MULT)
			var tw: float = ceilf(P.title_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
			var tag := Rect2(hr.end - Vector2(tw + 4, 10), Vector2(tw + 3, 9))
			l.draw_rect(tag, flame)
			Art.text8(l, P.title_font(), tag.position + Vector2(1.5, 7), label, 8, Color("#1a0d06"))
	if not odds_on:
		return
	var font := P.font()
	var fs: int = P.FONT_SMALL
	var keys: Array = []
	for c in run.felt.chips:
		if c.is_bet() and c.bet not in keys:
			keys.append(c.bet)
	if keys.is_empty():
		for k in rects:
			if not Board.is_straight(k) and run.felt.board.has_bet(k):
				keys.append(k)
	for k in keys:
		var r: Rect2 = rects.get(k, line_rects.get(k, Rect2()))
		if r.size == Vector2.ZERO:
			continue
		var t := "%s %s" % [pct_text(bet_chance(k)), pay_text(run.felt.payout_of(k))]
		var tw: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var h: float = float(fs) + 2.0
		# Under the chip on a number; on the bottom edge of an outside box (clear of its label);
		# centred on a line zone (a split or corner is tiny).
		var cy: float = r.get_center().y
		if line_rects.has(k) and not rects.has(k):
			pass
		elif Board.is_straight(k):
			cy = r.end.y - h / 2.0 - 1.0
		elif r.size.y > r.size.x:   # a tall (portrait) box: its label sits at the bottom
			cy = r.position.y + h / 2.0 + 2.0
		else:
			cy = r.end.y
		var pr := Rect2(Vector2(round(r.get_center().x - tw / 2.0 - 2.0), round(cy - h / 2.0)), Vector2(ceil(tw) + 4.0, h))
		l.draw_rect(pr, Color(0, 0, 0, 0.78))
		l.draw_rect(Rect2(pr.position, Vector2(pr.size.x, 1)), Color(P.K_GOLD, 0.6))
		l.draw_string(font, Vector2(pr.position.x + 2.0, pr.end.y - 2.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, P.K_CREAM)


## A big win: a sweep right now, with flaring glints (and the timer starts over from it).
func flare_sweep() -> void:
	if not shine:
		return
	shine_t = 0.0
	flare = 1.0


func layout() -> void:
	var wd: Dictionary = run.felt.board.def
	var cl: Dictionary = P.cloth if not P.cloth.is_empty() else wd   # an equipped cloth re-covers the felt
	felt_col = Color(cl.get("felt", "#0f5233"))
	rail_col = Color(wd.get("rail", "#7a5a2a"))
	trim_col = Color(cl.get("trim", "#f2c14e"))
	weave = cl.get("weave", "plain")
	rects.clear()
	line_rects.clear()
	# Landscape: numbers run left to right. Vertical (portrait screens): the same layout is built
	# with roomier sizes, then turned on its side so numbers run top to bottom, outside boxes on the left.
	grid_len = VGRID_LEN if vertical else GRID_W
	row_h = VROW_H if vertical else ROW_H
	strip_h = VSTRIP_H if vertical else STRIP_H
	zero_w = VZERO_W if vertical else ZERO_W
	col_w = VCOL_W if vertical else COL_W
	var B = run.felt.board
	if fit != Vector2.ZERO:
		# Grow to fill the box the screen gave us. The box is in screen axes; a vertical felt is
		# built on its side, so its long axis is the box's height.
		var box: Vector2 = Vector2(fit.y, fit.x) if vertical else fit
		var bw: float = zero_w + grid_len + col_w
		var bh: float = row_h * 3.0 + strip_h * 2.0
		var sx: float = box.x / bw
		var sy: float = minf(box.y / bh, sx * 1.4)   # squares can grow taller, but not into slivers
		grid_len = floor(grid_len * sx)
		zero_w = floor(zero_w * sx)
		col_w = floor(col_w * sx)
		row_h = floor(row_h * sy)
		strip_h = floor(strip_h * sy)
	cell_w = floor(grid_len / B.cols)   # small boards (the Mini wheel's 4 columns) widen to fill the same space
	var grid_w: float = cell_w * B.cols
	var nz: int = B.zeros.size()
	var zh: float = row_h * 3.0 / nz
	for i in range(nz):
		rects[Board.straight_key(B.zeros[i])] = Rect2(0, i * zh, zero_w, zh)
	for n in range(1, B.numbers + 1):
		var x: float = zero_w + Board.grid_col(n) * cell_w
		var y: float = (2 - Board.grid_row(n)) * row_h
		rects[Board.straight_key(n)] = Rect2(x, y, cell_w, row_h)
	for r in range(3):
		rects["COL%d" % (r + 1)] = Rect2(zero_w + grid_w, (2 - r) * row_h, col_w, row_h)
	var y2 := row_h * 3.0
	var nd: int = B.dozens
	for d in range(nd):
		rects["DOZ%d" % (d + 1)] = Rect2(zero_w + d * grid_w / nd, y2, grid_w / nd, strip_h)
	var evens: Array = ["LOW", "EVEN"] + B.colour_keys() + ["ODD", "HIGH"]
	var ne: int = evens.size()
	for i in range(ne):
		rects[evens[i]] = Rect2(zero_w + i * grid_w / ne, y2 + strip_h, grid_w / ne, strip_h)
	_layout_lines(B, cell_w)
	var h: float = y2 + strip_h * 2.0
	custom_minimum_size = Vector2(zero_w + grid_w + col_w, h).ceil()
	if vertical:
		_turn(h)
	size = custom_minimum_size
	_find_corners()
	_rail_parts = []
	queue_redraw()


## Which corners of which squares are the outside corners of the whole felt (they get rounded).
## A corner is outside when nothing of the felt lies just beyond it: left/right, up/down or
## diagonally. Shared edges and inner (concave) corners stay square.
func _find_corners() -> void:
	round_corners.clear()
	var all: Array = rects.values()
	var outside := func(pt: Vector2) -> bool:
		for o in all:
			if o.has_point(pt):
				return false
		return true
	for k in rects:
		var r: Rect2 = rects[k]
		var e := 1.5
		var tl: bool = outside.call(r.position + Vector2(-e, e)) and outside.call(r.position + Vector2(e, -e)) and outside.call(r.position + Vector2(-e, -e))
		var trp := Vector2(r.end.x, r.position.y)
		var tr: bool = outside.call(trp + Vector2(e, e)) and outside.call(trp + Vector2(-e, -e)) and outside.call(trp + Vector2(e, -e))
		var br: bool = outside.call(r.end + Vector2(e, -e)) and outside.call(r.end + Vector2(-e, e)) and outside.call(r.end + Vector2(e, e))
		var blp := Vector2(r.position.x, r.end.y)
		var bl: bool = outside.call(blp + Vector2(-e, -e)) and outside.call(blp + Vector2(e, e)) and outside.call(blp + Vector2(-e, e))
		if tl or tr or br or bl:
			round_corners[k] = Vector4(CORNER_R if tl else 0.0, CORNER_R if tr else 0.0, CORNER_R if br else 0.0, CORNER_R if bl else 0.0)


## A cell-shaped rectangle: square, or rounded on the felt's outside corners.
## A small repeating tile for a cloth weave (white on clear; drawn tinted and faint). Clean,
## regular patterns only: pinstripe, double_pinstripe, diamond, dots, checks, fans, chevrons.
static func _weave_tile(name: String) -> Texture2D:
	if _weaves.has(name):
		return _weaves[name]
	var S := 12
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	for y in range(S):
		for x in range(S):
			var a := 0.0
			match name:
				"pinstripe":
					a = 1.0 if x == 0 else 0.0
				"double_pinstripe":
					a = 1.0 if x == 0 or x == 2 else 0.0
				"diamond":
					a = 1.0 if absi(x - 6) + absi(y - 6) == 6 else 0.0
				"dots":
					a = 1.0 if (x == 2 and y == 2) or (x == 8 and y == 8) else 0.0
				"checks":
					a = 0.45 if (x / 6 + y / 6) % 2 == 0 else 0.0
				"fans":
					var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(6, 12))
					a = 1.0 if (d > 2.5 and d < 3.5) or (d > 5.5 and d < 6.5) else 0.0
				"chevrons":
					a = 1.0 if (y + absi(x - 6)) % 6 == 0 else 0.0
			if a > 0.0:
				img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex := ImageTexture.create_from_image(img)
	_weaves[name] = tex
	return tex


func _cell(r: Rect2, k: String, fill: Color, border: Color = Color(0, 0, 0, 0), width: int = 1) -> void:
	if round_corners.has(k):
		Art.rbox_corners(_ci, r, fill, border, round_corners[k], width)
		return
	if fill.a > 0.0:
		_ci.draw_rect(r, fill)
	if border.a > 0.0:
		Art.outline(_ci, r, border, float(width))


## Turn the landscape layout on its side: landscape x runs down the screen, and the rows read
## left to right with the outside boxes on the left (like a real table seen from the end).
func _turn(h: float) -> void:
	for d in [rects, line_rects]:
		for k in d:
			var r: Rect2 = d[k]
			d[k] = Rect2(h - r.end.y, r.position.x, r.size.y, r.size.x)
	custom_minimum_size = Vector2(custom_minimum_size.y, custom_minimum_size.x)


## Clickable zones on the lines between squares: corners where four squares meet, splits on an
## edge, streets / six-lines on the edge against the dozens strip, and zero splits.
func _layout_lines(B, cw: float) -> void:
	zone = ZONE_TOUCH if DisplayServer.is_touchscreen_available() else ZONE
	if vertical:   # the upright felt has room for fatter split / corner zones
		zone = maxf(zone, 14.0)
	var hz := zone / 2.0
	var floor_y := row_h * 3.0
	for c in range(B.cols):
		var b := c * 3 + 1
		var x0: float = zero_w + c * cw
		var xr: float = x0 + cw
		_zone("ST%d" % b, Rect2(x0 + hz, floor_y - hz, cw - zone, zone))
		if c < B.cols - 1:
			_zone("LN%d" % b, Rect2(xr - hz, floor_y - hz, zone, zone))
			for r in range(3):
				var top: float = (2 - r) * row_h
				_zone("SP%d_%d" % [b + r, b + r + 3], Rect2(xr - hz, top + hz, zone, row_h - zone))
				if r < 2:
					_zone("CO%d" % (b + r), Rect2(xr - hz, top - hz, zone, zone))
		for r in range(2):
			var edge: float = (2 - r) * row_h
			_zone("SP%d_%d" % [b + r, b + r + 1], Rect2(x0 + hz, edge - hz, cw - zone, zone))
	# Zero splits sit on the boundary between the zeros and the first column, one slot per zero.
	var nz: int = B.zeros.size()
	for i in range(nz):
		for j in range(3):
			var top: float = (2 - j) * row_h
			var slot: float = row_h / nz
			_zone("SP%d_%d" % [B.zeros[i], j + 1], Rect2(zero_w - hz, top + i * slot + (hz if nz == 1 else 0.0), zone, slot - (zone if nz == 1 else 0.0)))


func _zone(key: String, r: Rect2) -> void:
	if run.felt.board.has_bet(key):
		line_rects[key] = r


## An outside-box strip (thin, so chips sit to one side of its label).
func _is_strip(r: Rect2) -> bool:
	return r.size.x <= strip_h + 1.0 if vertical else r.size.y <= strip_h + 1.0


func rect_of(k: String) -> Rect2:
	if line_rects.has(k):
		return line_rects[k]
	return rects.get(k, Rect2(size / 2.0, Vector2.ZERO))


## Any legendary chip on the felt (rechecked only when the chips change).
func _has_legendary() -> bool:
	var n: int = run.felt.chips.size() * 1000 + run.felt.next_id
	if n != _legend_sig:
		_legend_sig = n
		_legend = run.felt.perm_chips().any(func(c): return Content.rarity_of(c.kind) == "legendary")
	return _legend


func flash(key: String, t: float = 0.8) -> void:
	flashes[key] = t


## The winning spot: a gold pulse and border that lingers for `t` seconds (or until the next spin).
func glow_win(key: String, t: float = 6.0) -> void:
	win_glow[key] = t
	queue_redraw()


func near(key: String) -> void:
	nears[key] = 0.5


func pop(key: String) -> void:
	pops[key] = 0.25
	redraw_chips()


## The chips changed but the cloth under them didn't: repaint just the chips' layers.
func redraw_chips() -> void:
	for l in [top_layer, air_layer, live_layer]:
		if l != null:
			l.queue_redraw()


func _moving(k: String) -> bool:
	return falls.has(k) or pops.has(k)


## A chip put down on `key`: it falls onto the felt from above, bounces once and settles.
## Only what was put down moves: the bet chips (`is_bet`), or the items.
func drop(key: String, is_bet: bool = false) -> void:
	falls[key] = FALL if shine else 0.0   # (Room motion OFF: it's just there)
	fall_bet[key] = is_bet
	redraw_chips()


## How high a falling chip is (0 on the felt .. 1 where it's let go), `u` 0..1 through its fall.
static func fall_height(u: float) -> float:
	if u < 0.45:
		return 1.0 - pow(u / 0.45, 2.0)
	if u < 0.8:   # the bounce
		var b: float = (u - 0.45) / 0.35
		return 0.28 * 4.0 * b * (1.0 - b)
	var c: float = clampf((u - 0.8) / 0.2, 0.0, 1.0)
	return 0.06 * 4.0 * c * (1.0 - c)


## Light the pockets a multi-ball throw scored ({pocket, share} each, landing pocket first).
func show_lit(list: Array, secs: float = 4.0) -> void:
	lit = {}
	if list.size() < 2:
		return
	for i in range(list.size()):
		var k := Board.straight_key(list[i].pocket)
		if not lit.has(k):
			lit[k] = {"n": i + 1, "share": list[i].share, "t": secs}
	queue_redraw()


func float_text(key: String, text: String, col: Color = P.K_GOLD) -> void:
	var r: Rect2 = rect_of(key)
	floaters.append({"text": text, "pos": r.get_center(), "t": 1.2, "col": col})


## The chips on `k`. While drawing, from an index built at the start of the draw (a busy felt
## asks for every square, several times, on each redraw); otherwise straight from the felt.
var _slow_tick := false
var _index := {}
var _drawing := false


func _chips_at(k: String) -> Array:
	if run == null:
		return []
	if _drawing:
		return _index.get(k, [])
	return run.felt.chips_on(k)


var _sets := {}      ## kind -> how many of it are down, counted once per redraw


func _build_index() -> void:
	_index = {}
	_sets = {}
	for c in run.felt.chips:
		if not c.is_bet() and not _sets.has(c.kind):
			_sets[c.kind] = run.felt.set_size(c.kind)
	for c in run.felt.chips:
		if not _index.has(c.bet):
			_index[c.bet] = []
		_index[c.bet].append(c)
	# The bets you threw with stay in view while the spin is counted (the rules have already
	# taken them back to the stack or swept them off): winners sit there until the count ends.
	for c in held_bets:
		if not _index.has(c.bet):
			_index[c.bet] = []
		if not _index[c.bet].any(func(o): return o.is_bet()):
			_index[c.bet].append(c)


var _has_upgrade_art := false   ## an upgrade's cloth is on show (it moves: keep redrawing)


func _process(delta: float) -> void:
	if not best_job.is_empty() and not best_job.has("done") and Preview.frame_left() > 0:
		var bt := Time.get_ticks_usec()
		var found: bool = Placing.step_best(best_job, Preview.frame_left())
		Preview.spend(bt)
		if found:
			best_key = str(best_job.done) if legal.has(str(best_job.done)) else ""
			if live_layer != null:
				live_layer.queue_redraw()
	# Ambient shimmer (glowing legal spots, fresh chips, gold rings, legendary chips) only needs
	# about 20 redraws a second; a busy felt is costly to draw every frame.
	_ambient_t -= delta
	if _ambient_t <= 0.0:
		_ambient_t = 0.05
		# Only the thin layers move: the cloth and the chips under them stay as drawn.
		if _has_upgrade_art and cloth_layer != null:
			cloth_layer.queue_redraw()
		if (ghost != "" and hover_key != "") or not legal.is_empty() or not twins.is_empty() or not _live_spots.is_empty() \
				or not win_glow.is_empty() or not lit.is_empty() or not flashes.is_empty() or not floaters.is_empty():
			if live_layer != null:
				live_layer.queue_redraw()
	shine_t += delta
	if shine_t >= SHINE_EVERY:
		shine_t -= SHINE_EVERY
	flare = maxf(0.0, flare - delta / (SHINE_SWEEP * 1.3))
	var sweeping: bool = shine and shine_t < SHINE_SWEEP + GLINT_TAIL / 500.0 and is_visible_in_tree()
	if sweeping:
		var k: float = clampf(shine_t / SHINE_SWEEP, 0.0, 1.0)
		_shine_env = sin(PI * k)
		k = k * k * (3.0 - 2.0 * k)   # eases in and out, like light catching the cloth
		# Past the far corner by the tail, so the last glints fade out behind it.
		_shine_s = lerpf(-SHINE_W, size.x + size.y + SHINE_W, k) + maxf(0.0, shine_t - SHINE_SWEEP) * 500.0
		shine_layer.queue_redraw()
	elif _shine_s != -INF:
		_shine_s = -INF
		shine_layer.queue_redraw()
	elif shine and is_visible_in_tree() and _glint_spots.any(func(g): return g.leg):
		_aura_tick -= delta   # legendary aura: a slow pulse, about 15 redraws a second (the overlay only)
		if _aura_tick <= 0.0:
			_aura_tick = 0.066
			shine_layer.queue_redraw()
	if press_key != "":
		press_t += delta
		if press_t >= HOLD_TIME:
			bet_held.emit(press_key)
			press_key = ""
	var live := false
	for k in lit.keys():
		lit[k].t -= delta
		live = true
		if lit[k].t <= 0.0:
			lit.erase(k)
	for d in [flashes, win_glow]:
		for k in d.keys():
			d[k] -= delta
			live = true
			if d[k] <= 0.0:
				d.erase(k)
	var dirty := false
	for k in nears.keys():   # a near-miss shudder moves the felt itself
		nears[k] -= delta
		dirty = true
		if nears[k] <= 0.0:
			nears.erase(k)
	for d in [pops, falls]:   # a chip falling or popping moves on its own layer, then settles with the rest
		for k in d.keys():
			d[k] -= delta
			if air_layer != null:
				air_layer.queue_redraw()
			if d[k] <= 0.0:
				d.erase(k)
				redraw_chips()
	for f in floaters:
		f.t -= delta
		f.pos.y -= delta * 14.0
		live = true
	floaters = floaters.filter(func(f): return f.t > 0.0)
	if dirty:
		queue_redraw()
	elif live and live_layer != null:
		live_layer.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var k := key_at(event.position)
		if k != hover_key:
			hover_key = k
			bet_hovered.emit(k)
			queue_redraw()
	elif event is InputEventMouseButton and DisplayServer.is_touchscreen_available() and event.button_index == MOUSE_BUTTON_LEFT:
		# Touch: a tap bets, a long hold opens the bet's edit menu (there's no right button or Shift).
		var k := key_at(event.position)
		if event.pressed:
			press_key = k
			press_t = 0.0
		elif press_key != "":
			if k == press_key:
				bet_clicked.emit(k, MOUSE_BUTTON_LEFT)
			press_key = ""
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		var k := key_at(event.position)
		if k != "":
			bet_clicked.emit(k, event.button_index)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hover_key != "":
		hover_key = ""
		bet_hovered.emit("")
		queue_redraw()


func key_at(pos: Vector2) -> String:
	for k in line_rects:
		if line_rects[k].has_point(pos):
			return k
	for k in rects:
		if rects[k].has_point(pos):
			return k
	return ""


func _draw() -> void:
	_has_upgrade_art = false
	if run == null or rects.is_empty():
		return
	_build_index()
	_glint_spots = []
	_live_spots = []
	for l in [cloth_layer, top_layer, air_layer, live_layer, shine_layer, odds_layer]:
		if l != null:
			l.queue_redraw()   # the layers above follow the cloth (the chips may have moved)
	_drawing = true
	_ci = self
	_draw_felt()
	_drawing = false
	var sig := _print_key()
	if sig != _print_sig:
		_print_sig = sig
		print_layer.queue_redraw()


## The felt is drawn in layers, so a crowded late-game felt isn't repainted for every glow:
##   this node    the rail and each square's cloth (redrawn when the felt changes)
##   cloth_layer  the moving cloth of felt upgrades (redrawn about 20 times a second)
##   print_layer  printed lines, numbers, names and badges (redrawn only when they change)
##   top_layer    the chips (redrawn with the felt)
##   air_layer    the squares whose chips are falling or popping, until they settle
##   live_layer   what pulses: legal spots, fresh chips, gold rings, the winning spot, lit balls,
##                flashes, floating numbers and the placing ghost (cheap; redrawn on its own)
##   shine_layer  the light sweep and the rare chips' glints
var cloth_layer: Control
var print_layer: Control             ## lines, numbers, names and badges: redrawn only when one of them changes
var top_layer: Control
var air_layer: Control               ## chips falling or popping: only their squares are redrawn as they move
var live_layer: Control
var _ci: CanvasItem = self          ## the layer being drawn right now
var _cell_r := {}                   ## key -> the square's rect as drawn this frame (a near miss shudders it)
var _cell_bg := {}                  ## key -> its cloth colour
var _live_spots: Array = []         ## chips that pulse on the live layer: {p, rad, ring, fresh}


func _draw_felt() -> void:
	var B = run.felt.board
	# The felt is a cut-out cloth shape, framed by a wooden rail in the wheel's own finish.
	_draw_rail()
	var bounds := _bounds()
	var covered := {}
	if hover_key != "" and B.has_bet(hover_key) and B.is_line_bet(hover_key):
		for n in B.bet(hover_key).numbers:
			covered[Board.straight_key(n)] = true
	_cell_r = {}
	_cell_bg = {}
	for k in rects:
		var r: Rect2 = rects[k]
		var bg: Color = felt_col
		if Board.is_straight(k):
			bg = P.pocket_of(B, Board.straight_number(k))
		elif not run.can_bet_on(k):
			bg = felt_col.darkened(0.3)
		if k == hover_key:
			bg = bg.lightened(0.18)
		elif covered.has(k):
			bg = bg.lightened(0.14)
		if k in targets:
			bg = bg.lerp(P.K_CYAN, 0.45)
		if preview.has(k):
			bg = bg.lerp(preview[k], 0.8)
		if legal.has(k) or twins.has(k):
			bg = bg.lerp(P.K_GOOD if twins.has(k) else P.K_GOLD, 0.16)   # the pulse is on the live layer
		if nears.has(k):
			bg = bg.lerp(P.K_DANGER, 0.5 * nears[k] / 0.5)
			r.position.x += round(sin(nears[k] * 60.0) * 1.5)
		_cell_r[k] = r
		_cell_bg[k] = bg
		# Clean cloth: one flat colour, a faint sheen along the top edge and a soft shade along the
		# bottom, then the felt's printed lines in gold. The colour fills the whole square, right
		# under its line, so no seam shows through at a browser's fractional scale.
		_cell(r, k, bg)
	# Each kind of paint goes over the whole felt before the next: the same picture many times in a
	# row costs the graphics card one draw call, taking turns costs one each.
	var lamp := _lamp_tex(bounds.size)
	var nap := _nap_tile()
	for k in _cell_r:   # rich cloth: a fine pixel nap...
		var cn: Rect2 = _cell_r[k].grow(-2.0)
		if cn.size.x > 2 and cn.size.y > 2:
			draw_texture_rect(nap, cn, true)
	for k in _cell_r:   # ...and the lamp's pool of light over the middle of the table
		var cl: Rect2 = _cell_r[k].grow(-2.0)
		if cl.size.x > 2 and cl.size.y > 2:
			draw_texture_rect_region(lamp, cl, Rect2(cl.position - bounds.position, cl.size))
	for k in _cell_r:
		var bg: Color = _cell_bg[k]
		var inner: Rect2 = _cell_r[k].grow(-1.0)
		var rc: Vector4 = round_corners.get(k, Vector4.ZERO)
		# Engraved: the printed line casts a 1px groove on its lit side, and the square's own
		# bevel shades its far edges.
		draw_rect(Rect2(inner.position + Vector2(rc.x, 0), Vector2(inner.size.x - rc.x - rc.y, 1)), bg.darkened(0.35))
		draw_rect(Rect2(inner.position + Vector2(0, rc.x + 1), Vector2(1, inner.size.y - rc.x - rc.w - 1)), bg.darkened(0.28))
		draw_rect(Rect2(inner.position + Vector2(rc.x + 1, 1), Vector2(inner.size.x - rc.x - rc.y - 2, 1)), bg.lightened(0.12))
		draw_rect(Rect2(inner.position.x + rc.w, inner.end.y - 1, inner.size.x - rc.w - rc.z, 1), bg.darkened(0.18))
		draw_rect(Rect2(inner.end.x - 1, inner.position.y + rc.y + 1, 1, inner.size.y - rc.y - rc.z - 2), bg.darkened(0.14))
	for k in _cell_r:
		var bg: Color = _cell_bg[k]
		var inner: Rect2 = _cell_r[k].grow(-1.0)
		if weave != "plain" and (not Board.is_straight(k) or Board.straight_number(k) <= 0):
			var m: float = 2.0 + (CORNER_R if round_corners.has(k) else 0.0)
			var wr := inner.grow(-m)
			if wr.size.x > 2 and wr.size.y > 2:
				draw_texture_rect(_weave_tile(weave), wr, true, Color(bg.lightened(0.5), 0.22))
		if _upgrade_of(k) not in ["", "polish"]:
			_has_upgrade_art = true


## A square's felt upgrade ("" for none).
func _upgrade_of(k: String) -> String:
	if Board.is_straight(k):
		return run.felt.square_upgrades.get(Board.straight_number(k), "")
	return run.felt.bet_upgrades.get(k, "")


## The moving cloth of felt upgrades: each re-cloths its box with its own woven pattern and a
## little life. Its own layer, so only these squares are repainted as they move.
func _draw_cloth() -> void:
	if run == null or _cell_r.is_empty():
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	for k in _cell_r:
		var up := _upgrade_of(k)
		if up == "" or up == "polish":
			continue
		var lk: String = ("s%d" % Board.straight_number(k)) if Board.is_straight(k) else "b" + k
		var m2: float = 1.0 + (CORNER_R if round_corners.has(k) else 0.0)
		UpgradeCloth.paint(cloth_layer, _cell_r[k].grow(-1.0).grow(-m2), up, _cell_bg[k], int(run.felt.upgrade_levels.get(lk, 1)), now)


## Printed lines, names, upgrade badges and the chips: everything that sits on the cloth and
## only changes when the felt does.
func _draw_print() -> void:
	if run == null or _cell_r.is_empty():
		return
	_ci = print_layer
	_build_index()
	_drawing = true
	var B = run.felt.board
	var font := P.font()
	var arc: Array = run.felt.arc_pockets()
	var next_arc: Array = run.felt.arc_pockets(1)
	for k in _cell_r:   # the printed lines first, all together (see _draw_felt)
		_cell(_cell_r[k], k, Color(0, 0, 0, 0), Color(trim_col, 0.9))
	for k in _cell_r:
		var r: Rect2 = _cell_r[k]
		var text := ""
		var fsize := P.FONT_SMALL
		if Board.is_straight(k):
			text = B.label(Board.straight_number(k))
			fsize = P.FONT
		else:
			text = _outside_name(k)
		var up := _upgrade_of(k)
		if marks and Board.is_straight(k) and B.is_red(Board.straight_number(k)):
			var m := (r.position + Vector2(3, r.size.y - 4)).floor()
			_ci.draw_rect(Rect2(m + Vector2(1, 0), Vector2(1, 3)), P.K_CREAM)
			_ci.draw_rect(Rect2(m + Vector2(0, 1), Vector2(3, 1)), P.K_CREAM)
		# The upgrade's badge: its own picture on a dark tile, in a corner clear of the label.
		if up != "":
			# (numbers: the left edge, between the number and the chips; boxes: the top right)
			var bp: Vector2 = r.position + Vector2(2, floor(r.size.y / 2.0) - 9) if Board.is_straight(k) else Vector2(r.end.x - 14, r.position.y + 2)
			Art.badge(_ci, up, bp, _upgrade_color(up))
		if Board.is_straight(k):
			var sn := Board.straight_number(k)
			if run.felt.weight(sn) > 1:   # Crooked Wheel: a fat pocket
				_ci.draw_rect(Rect2(r.end - Vector2(12, 8), Vector2(11, 7)), P.K_GOLD)
				_ci.draw_string(font, r.end - Vector2(11, 2), "x%d" % run.felt.weight(sn), HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_SMALL, P.K_WOOD_DARK)
			if sn in arc:   # Carousel: inside the hot arc (and, faintly, where it goes next)
				_ci.draw_rect(Rect2(r.position.x + 1, r.end.y - 3, r.size.x - 2, 2), P.K_GOLD)
			elif sn in next_arc:
				_ci.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), Color(P.K_GOLD, 0.45))
		# Box names follow the text size (Options, phones) when the box has room for them.
		for cand in ([] if Board.is_straight(k) else [P.label_size(), 12, 8]):
			if cand <= P.label_size() and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, cand).x <= r.size.x - 4.0 and r.size.y >= cand + 4.0:
				fsize = cand
				break
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var ty: float = r.position.y + (8.0 if Board.is_straight(k) else r.size.y - 4.0)
		var tcol: Color = P.K_CREAM if run.can_bet_on(k) or Board.is_straight(k) else P.K_DIM
		if B.has_bet(k) and B.bet(k).type in Board.COLOURS and run.can_bet_on(k):   # a colour box reads in its colour
			tcol = P.pocket(B.bet(k).type).lightened(0.45 if B.bet(k).type != "black" else 0.6)
		var tx: float = floor(r.get_center().x - tw / 2.0)
		if not Board.is_straight(k) and _is_strip(r) and not _chips_at(k).is_empty():
			tx = r.position.x + 3.0  # make room for the chips on the right of a strip
		if Board.is_straight(k) and r.size.y >= (22.0 if P.label_size() > P.FONT else 30.0) and r.size.x >= 18.0:
			var z: int = 3 if r.size.y >= 34.0 and r.size.x >= 26.0 else 2
			_digits(text, Vector2(floor(r.get_center().x), r.position.y + 3.0), z, tcol)   # the wheel's own numerals
		else:
			_ci.draw_string(font, Vector2(tx, floor(ty) + 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0, 0, 0, 0.6))
			_ci.draw_string(font, Vector2(tx, floor(ty)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, tcol)
	_paint_digits()
	_drawing = false
	_ci = self


## What the printed layer shows, as a number: it's repainted only when this changes. Text and
## badges are the dearest things on the felt, and hardly ever move.
var _print_sig := 0


func _print_key() -> int:
	var B = run.felt.board
	var bits: Array = [_cell_r, run.felt.square_upgrades, run.felt.bet_upgrades, marks, P.label_size(), P.font().get_instance_id(),
		run.felt.arc_pockets(), run.felt.arc_pockets(1), trim_col, B.get_instance_id(), preload("res://core/lang.gd").current()]
	for k in _cell_r:
		if Board.is_straight(k):
			bits.append(run.felt.weight(Board.straight_number(k)))
		else:   # (a strip's name moves over for its chips, and dims when the box is shut)
			bits.append([run.can_bet_on(k), _index.has(k)])
	return bits.hash()


## The chips, over the printed cloth.
func _draw_top() -> void:
	if run == null or _cell_r.is_empty():
		return
	_ci = top_layer
	_build_index()
	_drawing = true
	var font := P.font()
	_glint_spots = []
	_live_spots = []
	var held := not legal.is_empty() or not twins.is_empty()   ## placing something: dim where it can't go
	for k in _cell_r:
		if not _moving(k):
			_plan_chips(k, _cell_r[k])
	_paint_chips(font)
	if held:
		for k in _cell_r:
			if not legal.has(k) and not twins.has(k):
				_cell(_cell_r[k], k, Color(0, 0, 0, 0.55))
	_draw_line_zones(font)
	_drawing = false
	_ci = self
	if live_layer != null:
		live_layer.queue_redraw()
	if shine_layer != null:
		shine_layer.queue_redraw()


## The squares whose chips are in the air or popping.
func _draw_air() -> void:
	if run == null or _cell_r.is_empty() or (falls.is_empty() and pops.is_empty()):
		return
	_ci = air_layer
	_build_index()
	_drawing = true
	var glints := _glint_spots.duplicate()   # (they glint once they've settled)
	var spots := _live_spots.duplicate()
	for k in _cell_r:
		if _moving(k):
			_plan_chips(k, _cell_r[k])
	_paint_chips(P.font())
	_glint_spots = glints
	_live_spots = spots
	_drawing = false
	_ci = self


## Everything that pulses, on its own thin layer over the chips: redrawing it costs a few dozen
## rectangles, not the whole felt.
func _draw_live() -> void:
	if run == null or _cell_r.is_empty():
		return
	_ci = live_layer
	var ci: CanvasItem = live_layer
	var font := P.font()
	var ms: float = Time.get_ticks_msec()
	var glow := 0.6 + 0.4 * sin(ms / 160.0)
	for k in _cell_r:
		var r: Rect2 = _cell_r[k]
		if twins.has(k) or legal.has(k):
			var lc: Color = P.K_GOOD if twins.has(k) else P.K_GOLD
			_cell(r.grow(-1.0), k, Color(lc, 0.08 * glow), Color(lc, glow), 2)
		if flashes.has(k):
			_cell(r.grow(-1.0), k, Color(P.K_GOLD, clampf(flashes[k], 0.0, 0.7) * 0.6))
		if win_glow.has(k):   # the winning spot keeps a soft gold pulse after the spin
			var wa: float = clampf(win_glow[k] / 0.6, 0.0, 1.0)
			var pulse: float = 0.6 + 0.4 * sin(ms / 150.0)
			_cell(r.grow(-1.0), k, Color(P.K_GOLD, wa * (0.14 + 0.1 * pulse)))
			ci.draw_rect(r.grow(-1.0), Color(P.K_GOLD, wa * pulse), false, 2.0)
			ci.draw_rect(r.grow(1.0), Color(P.K_CREAM, wa * pulse * 0.5), false, 1.0)
	if best_key != "" and legal.has(best_key):   # the best spot for what you're placing: a cream rim and a star
		var br: Rect2 = _cell_r.get(best_key, line_rects.get(best_key, Rect2()))
		if br.size != Vector2.ZERO:
			ci.draw_rect(br.grow(1.0), Color(P.K_CREAM, 0.55 + 0.45 * glow), false, 2.0)
			var sc := br.position + Vector2(br.size.x - 3.0, 3.0)
			var pts := PackedVector2Array()
			for j in range(10):
				var rr: float = 3.2 if j % 2 == 0 else 1.4
				var an: float = -PI / 2.0 + j * PI / 5.0
				pts.append(sc + Vector2(cos(an), sin(an)) * rr)
			ci.draw_colored_polygon(pts, Color(P.K_CREAM, 0.7 + 0.3 * glow))
	for k in line_rects:
		var r: Rect2 = line_rects[k]
		if legal.has(k) or twins.has(k):
			var lc2: Color = P.K_GOOD if twins.has(k) else P.K_GOLD
			ci.draw_rect(r, Color(lc2, 0.35 * glow))
			ci.draw_rect(r, Color(lc2, glow), false, 1.0)
		if flashes.has(k):
			ci.draw_rect(r, Color(P.K_GOLD, clampf(flashes[k], 0.0, 0.7)))
	for sp in _live_spots:
		if sp.ring:   # could clear the table on a hit: a slow gold ring
			var g := 0.5 + 0.5 * sin(ms / 160.0)
			ci.draw_arc(sp.ring_p, sp.rad + 2.5, 0, TAU, 18, Color(P.K_GOLD, 0.5 + 0.5 * g), 1.0, false)
		for fp in sp.fresh:   # placed since the last spin: still provisional, so a dashed cyan ring
			for a in range(8):
				var ang: float = a * TAU / 8.0 + ms / 900.0
				ci.draw_rect(Rect2((fp + Vector2(cos(ang), sin(ang)) * (sp.rad + 2.0)).floor(), Vector2(1, 1)), P.K_CYAN)
	_draw_ghost(font)
	# Multi-ball throws: each pocket a ball lit gets a numbered ring (1 = where it landed).
	for k in lit:
		if not rects.has(k):
			continue
		var lr: Rect2 = rects[k]
		var l: Dictionary = lit[k]
		var la: float = clampf(l.t, 0.0, 1.0)
		var lc3: Color = P.K_GOLD if l.n == 1 else P.K_CYAN
		var pulse2: float = 0.6 + 0.4 * sin(ms / 90.0)
		_cell(lr.grow(-1.0), k, Color(lc3, 0.12 * la), Color(lc3, la * pulse2), 2)
		var tag: String = str(l.n)
		var tp := Vector2(lr.end.x - 7, lr.position.y + 1).floor()
		ci.draw_rect(Rect2(tp, Vector2(7, 8)), Color(P.BLACK, 0.85 * la))
		ci.draw_string(font, tp + Vector2(1, 7), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_SMALL, Color(lc3, la))
	for f in floaters:
		var fa: float = clampf(f.t, 0.0, 1.0)
		var w := font.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x
		var pos: Vector2 = (f.pos - Vector2(w / 2.0, 0)).floor()
		ci.draw_string(font, pos + Vector2(1, 1), f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT, Color(0, 0, 0, fa))
		ci.draw_string(font, pos, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT, Color(f.col, fa))
	_ci = self


## The felt's outline as a few big rectangles: squares that share a whole edge merge, until none
## do (a standard felt comes out as the number block and the outside strips).
func _merged() -> Array:
	var out: Array = []
	for k in rects:
		out.append(rects[k])
	var merged := true
	while merged:
		merged = false
		for i in range(out.size()):
			for j in range(i + 1, out.size()):
				var a: Rect2 = out[i]
				var b: Rect2 = out[j]
				var join := false
				if is_equal_approx(a.position.y, b.position.y) and is_equal_approx(a.size.y, b.size.y) and (is_equal_approx(a.end.x, b.position.x) or is_equal_approx(b.end.x, a.position.x)):
					join = true
				elif is_equal_approx(a.position.x, b.position.x) and is_equal_approx(a.size.x, b.size.x) and (is_equal_approx(a.end.y, b.position.y) or is_equal_approx(b.end.y, a.position.y)):
					join = true
				if join:
					out[i] = a.merge(b)
					out.remove_at(j)
					merged = true
					break
			if merged:
				break
	return out


func _bounds() -> Rect2:
	var b := Rect2()
	var first := true
	for k in rects:
		b = rects[k] if first else b.merge(rects[k])
		first = false
	return b


## The rail: a wooden frame round the felt's cut-out shape, in the equipped wheel finish's tones,
## lit from the top left like the wheel: a dark outline, a lit and a shaded bevel, the wood, a
## brass inlay line, then a strip of shadowed cloth where the felt meets it.
func _draw_rail() -> void:
	var L: Dictionary = P.finish_look()
	var wood := Color(L.wood)
	var dark := Color(L.dark)
	var metal := Color(L.metal) if L.style != "chrome" else Color(L.dark).lightened(0.3)
	if _rail_parts.is_empty():   # the felt's outline only changes with its layout
		var all: Array = rects.values()
		for m in _merged():
			_rail_parts.append([m, _outer_corners(m, all)])
	# [grow, offset, colour]: drawn layer by layer across every part, so the joins vanish.
	var layers := [
		[6.0, Vector2(0, 2), Color(0, 0, 0, 0.4)],
		[6.0, Vector2.ZERO, dark.darkened(0.5)],
		[4.0, Vector2(1, 1), wood.darkened(0.4)],
		[4.0, Vector2(-1, -1), wood.lightened(0.3)],
		[3.0, Vector2.ZERO, wood],
		[2.0, Vector2.ZERO, metal.darkened(0.1)],
		[1.0, Vector2.ZERO, felt_col.darkened(0.45)],
	]
	for l in layers:
		for part in _rail_parts:
			var m: Rect2 = part[0]
			var g: float = l[0]
			var rv: Vector4 = part[1]
			var rr := Vector4(rv.x + g if rv.x > 0 else 0.0, rv.y + g if rv.y > 0 else 0.0, rv.z + g if rv.z > 0 else 0.0, rv.w + g if rv.w > 0 else 0.0)
			var gr: Rect2 = m.grow(g)
			gr.position += l[1]
			Art.rbox_corners(self, gr, l[2], Color(0, 0, 0, 0), rr, 1)
	# A dithered sheen along the rail's lit top edge.
	for part in _rail_parts:
		var mr: Rect2 = part[0]
		if mr.position.y <= 0.5:
			draw_texture_rect(_dots_tile(), Rect2(mr.position.x + CORNER_R, mr.position.y - 4.0, mr.size.x - CORNER_R * 2.0, 1), true, wood.lightened(0.5))


## The rounded (outside) corners of a merged part of the felt.
func _outer_corners(r: Rect2, all: Array) -> Vector4:
	var outside := func(pt: Vector2) -> bool:
		for o in all:
			if o.has_point(pt):
				return false
		return true
	var e := 1.5
	var tl: bool = outside.call(r.position + Vector2(-e, -e)) and outside.call(r.position + Vector2(-e, e)) and outside.call(r.position + Vector2(e, -e))
	var trp := Vector2(r.end.x, r.position.y)
	var tr: bool = outside.call(trp + Vector2(e, -e)) and outside.call(trp + Vector2(e, e)) and outside.call(trp + Vector2(-e, -e))
	var br: bool = outside.call(r.end + Vector2(e, e)) and outside.call(r.end + Vector2(e, -e)) and outside.call(r.end + Vector2(-e, e))
	var blp := Vector2(r.position.x, r.end.y)
	var bl: bool = outside.call(blp + Vector2(-e, e)) and outside.call(blp + Vector2(-e, -e)) and outside.call(blp + Vector2(e, e))
	return Vector4(CORNER_R if tl else 0.0, CORNER_R if tr else 0.0, CORNER_R if br else 0.0, CORNER_R if bl else 0.0)


static var _nap: Texture2D
static var _dots: Texture2D
var _rail_parts: Array = []   ## [merged rect, corner radii] for the rail, rebuilt on layout


## Every other pixel lit (for dithered highlights): a 2x1 tile.
static func _dots_tile() -> Texture2D:
	if _dots == null:
		var img := Image.create(2, 1, false, Image.FORMAT_RGBA8)
		img.set_pixel(0, 0, Color.WHITE)
		img.set_pixel(1, 0, Color(1, 1, 1, 0))
		_dots = ImageTexture.create_from_image(img)
	return _dots
static var _lamps := {}


## The cloth's nap: an 8x8 tile of faint light and dark flecks, tiled over every square.
static func _nap_tile() -> Texture2D:
	if _nap == null:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in range(8):
			for x in range(8):
				var h: float = fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
				if h < 0.16:
					img.set_pixel(x, y, Color(0, 0, 0, 0.08))
				elif h > 0.88:
					img.set_pixel(x, y, Color(1, 1, 1, 0.05))
		_nap = ImageTexture.create_from_image(img)
	return _nap


## The lamp's pool of light: brighter over the middle of the felt, darker towards the rail, in
## three dithered bands (pixel art, no blur). One texture per felt size.
static func _lamp_tex(sz: Vector2) -> Texture2D:
	var w := maxi(1, int(ceil(sz.x)))
	var h := maxi(1, int(ceil(sz.y)))
	var key := Vector2i(w, h)
	if _lamps.has(key):
		return _lamps[key]
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var tones := [Color(1, 0.95, 0.8, 0.07), Color(0, 0, 0, 0), Color(0, 0, 0, 0.1), Color(0, 0, 0, 0.2)]
	for y in range(h):
		for x in range(w):
			var dx: float = (x + 0.5 - w / 2.0) / (w / 2.0)
			var dy: float = (y + 0.5 - h * 0.45) / (h / 2.0)
			var d: float = sqrt(dx * dx * 0.8 + dy * dy * 0.7) * 2.4
			var i := int(d)
			if d - i > 0.75 and (x + y) % 2 == 0:
				i += 1
			var c: Color = tones[clampi(i, 0, 3)]
			if c.a > 0.0:
				img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	if _lamps.size() > 8:
		_lamps.clear()
	_lamps[key] = tex
	return tex


## Numbers in the wheel's own 3x5 pixel numerals, at `z`x, centred on `top`, with a drop shadow.
## They all come from one little picture and go down together, so a whole felt of them is one draw.
static var _numerals: Texture2D
static var _numeral_x := {}
var _digit_plan: Array = []     ## [character's x in the picture, where, colour]


func _digits(s: String, top: Vector2, z: int, col: Color) -> void:
	if _numerals == null:
		var keys: Array = WheelArt.DIGITS.keys()
		var img := Image.create(keys.size() * 4, 5, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for i in range(keys.size()):
			_numeral_x[keys[i]] = i * 4
			for ry in range(5):
				for gx in range(3):
					if (WheelArt.DIGITS[keys[i]][ry] >> (2 - gx)) & 1 == 1:
						img.set_pixel(i * 4 + gx, ry, Color.WHITE)
		_numerals = ImageTexture.create_from_image(img)
	var x0: float = top.x - floor((s.length() * 4 - 1) * z / 2.0)
	for i in range(s.length()):
		if _numeral_x.has(s[i]):
			_digit_plan.append([_numeral_x[s[i]], Rect2(x0 + i * 4 * z, top.y, 3 * z, 5 * z), col])


func _paint_digits() -> void:
	for d in _digit_plan:
		var h: float = d[1].size.y / 5.0
		_ci.draw_texture_rect_region(_numerals, Rect2(d[1].position + Vector2(0, maxf(1.0, floorf(h / 2.0))), d[1].size), Rect2(d[0], 0, 3, 5), Color(0, 0, 0, 0.55))
	for d in _digit_plan:
		_ci.draw_texture_rect_region(_numerals, d[1], Rect2(d[0], 0, 3, 5), d[2])
	_digit_plan = []


## Is pixel `px` inside one of `r`'s rounded corners (the cut-away part)?
func _in_round_corner(px: Vector2, r: Rect2, rc: Vector4) -> bool:
	var rr := CORNER_R + 1.0
	if rc.x > 0.0 and px.x < r.position.x + rr and px.y < r.position.y + rr:
		return true
	if rc.y > 0.0 and px.x > r.end.x - rr and px.y < r.position.y + rr:
		return true
	if rc.z > 0.0 and px.x > r.end.x - rr and px.y > r.end.y - rr:
		return true
	if rc.w > 0.0 and px.x < r.position.x + rr and px.y > r.end.y - rr:
		return true
	return false


## The chip being placed, drawn faintly where it would land (or a red cross where it can't).
func _draw_ghost(font: Font) -> void:
	if ghost == "" or hover_key == "":
		return
	var r: Rect2 = rect_of(hover_key)
	var c := r.get_center().floor()
	if legal.has(hover_key) or twins.has(hover_key):
		var pulse := 0.55 + 0.25 * sin(Time.get_ticks_msec() / 120.0)
		_ci.draw_circle(c, 7.0, Color(0, 0, 0, 0.35), true, -1.0, false)
		Art.chip(_ci, c, 6.0, Color(ghost_col, pulse), ghost)
		if twins.has(hover_key):
			_ci.draw_string(font, c + Vector2(-16, -9), "LEVEL UP", HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size(), P.K_GOOD)
	else:
		_ci.draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), P.K_DANGER, 2.0)
		_ci.draw_line(c + Vector2(-4, 4), c + Vector2(4, -4), P.K_DANGER, 2.0)


## Drag a chip from the rack (or an item off the Cage counter) onto the felt.
func _can_drop_data(at: Vector2, data) -> bool:
	if not (data is Dictionary and (data.has("rack") or data.has("stock"))):
		return false
	var k := key_at(at)
	if k != hover_key:
		hover_key = k
		bet_hovered.emit(k)
	queue_redraw()
	return k != ""


func _drop_data(at: Vector2, data) -> void:
	if data.has("stock"):
		stock_dropped.emit(int(data.stock), key_at(at))
	else:
		rack_dropped.emit(int(data.rack), key_at(at))


func _draw_line_zones(font: Font) -> void:
	for k in line_rects:
		var r: Rect2 = line_rects[k]
		if k == hover_key:
			_ci.draw_rect(r, Color(P.K_GOLD, 0.45))
			_ci.draw_rect(r, P.K_GOLD, false, 1.0)
		elif preview.has(k):
			_ci.draw_rect(r, Color(preview[k], 0.85))
	for k in line_rects:
		_plan_chips(k, line_rects[k])
	_paint_chips(font)


## A bet's chip colour, the same as the hand's chips in the tray: red for inside bets, blue for
## outside ones, gold when every chip on it came from the wild (ANY) chips.
func _bet_col(k: String) -> Color:
	var ty: String = "inside"
	if run != null and run.has_method("bet_type"):
		ty = run.bet_type(k)
		var t = run.get("table")
		if t is Dictionary:
			var sp: Dictionary = t.get("spent", {}).get(k, {})
			if int(sp.get("wild", 0)) > 0 and int(sp.get(ty, 0)) == 0:
				ty = "wild"
	return P.HAND_COL.get(ty, P.HAND_COL.inside)


## Chips on a bet area: a bet stack (count printed on the chip) and up to two permanent chips,
## fanned out so counts never fight the square's own label.
## Planned here, square by square, then painted together by _paint_chips: every shadow, every face,
## every mark, every number (alike things in a row cost the graphics card far less than in turns).
var _plan_shadows: Array = []   ## [centre, radius, alpha]
var _plan_faces: Array = []     ## {e, p, rad, line, k}


func _plan_chips(k: String, r: Rect2) -> void:
	var chips: Array = _chips_at(k)
	if chips.is_empty():
		return
	var bet_total := 0
	var perms := []
	for c in chips:
		if c.is_bet():
			bet_total += c.value
		else:
			perms.append(c)
	var entries := []
	if bet_total > 0:
		entries.append({"col": _bet_col(k), "kind": "bet", "value": bet_total, "frozen": false})
	# Up to three chips show (the bet counts as one); the rest are a "+N" tag.
	var shown: int = mini(perms.size(), 3 - entries.size())
	if perms.size() > shown:
		shown -= 1   # the last slot becomes a "+N" token
	var hidden: int = perms.size() - shown
	for c in perms.slice(0, shown):
		entries.append({"col": P.chip_color(c.kind), "kind": c.kind, "value": c.value, "frozen": c.id == run.felt.frozen_id, "mod": c.mod,
			"fresh": run.fresh.has(str(c.id)), "set": _sets.get(c.kind, 0)})
	if hidden > 0:
		entries.append({"col": P.BLACK, "kind": "more", "value": hidden, "frozen": false})
	var is_line := line_rects.has(k)
	# Chips grow with the squares (a bigger felt shows bigger faces).
	var side: float = minf(r.size.x, r.size.y)
	var rad: float = 6.0 if is_line else clampf(floor(side * (0.30 if Board.is_straight(k) else 0.42)), 6.0, 13.0)
	var n := entries.size()
	if n > 1 and not is_line:
		# Several chips share the square: smaller, so every face stays in view.
		rad = maxf(5.0, minf(floor((r.size.x + 4.0 - 3.0 * (n - 1)) / (n + 1.0)), rad - 1.0))
	var air: float = fall_height(1.0 - falls[k] / FALL) if falls.has(k) else 0.0   # the newest chip's height
	var fell_bet: bool = fall_bet.get(k, false)
	var pop_k: float = 1.0 + pops.get(k, 0.0) * 1.6
	# Each chip overlaps the one before it by no more than its rim, so every face is visible.
	var spacing := rad + 3.0 if n > 1 else 0.0
	if is_line:
		spacing = 6.0
	var first: Vector2   # centre of the first chip; the rest fan out to the right
	if is_line:
		first = r.get_center() - Vector2((n - 1) * spacing / 2.0, 0)
	elif Board.is_straight(k):
		first = Vector2(r.get_center().x - (n - 1) * spacing / 2.0, r.end.y - rad - 1.0)
	elif _is_strip(r):
		first = Vector2(r.end.x - rad - 1.0 - (n - 1) * spacing, r.get_center().y)  # strips: chips hug the right edge
	else:
		first = Vector2(r.get_center().x - (n - 1) * spacing / 2.0, r.position.y + rad + 1.0)  # columns: chips above the label
	var fp := first.floor()
	var spot := {"ring": ring_keys.has(k), "ring_p": fp, "rad": rad, "fresh": []}
	if pinned.has(k):
		_ci.draw_rect(Rect2(fp + Vector2(rad - 2, -rad - 5), Vector2(1, 4)), P.K_CREAM)
		_ci.draw_circle(fp + Vector2(rad - 1.5, -rad - 5), 1.8, P.RED, true, -1.0, false)
	# Soft shadows first (down and to the right, away from the lamp), so no shadow falls on a chip.
	for i in range(n):
		var h0: float = air if (entries[i].kind == "bet") == fell_bet else 0.0
		var sp0 := (first + Vector2(i * spacing, 0)).floor()
		var sr: float = rad * (pop_k - 0.1 * h0)
		sp0 += Vector2(4.0, 6.0) * h0   # in the air, its shadow slides away from under it
		_plan_shadows.append([sp0 + Vector2(1.0, 1.5), sr + 0.5, 0.22])
		_plan_shadows.append([sp0 + Vector2(1.5, 2.5), sr, 0.18])
	for i in range(n):
		var e: Dictionary = entries[i]
		var h1: float = air if (e.kind == "bet") == fell_bet else 0.0
		var scale: float = pop_k + 0.45 * h1
		var p := (first + Vector2(i * spacing, 0) + Vector2(-3.0, -13.0) * h1).floor()
		_plan_faces.append({"e": e, "p": p, "rad": rad, "big": rad * scale, "line": is_line, "k": k})
		if e.kind not in ["bet", "more"]:
			_plan_shadows.append([p.round() + Vector2(0, 1), rad * scale, 0.45])
		if e.get("fresh", false):
			spot.fresh.append(p)   # its dashed cyan ring turns on the live layer
	if spot.ring or not spot.fresh.is_empty():
		_live_spots.append(spot)


func _paint_chips(font: Font) -> void:
	# Soft shadows first, so no shadow falls on a chip.
	for sh in _plan_shadows:
		Art.disc(_ci, sh[0], sh[1], Color(0, 0, 0, sh[2]))
	for f in _plan_faces:
		var e: Dictionary = f.e
		if e.kind == "more":   # more chips than fit: hover the square for all of them
			Art.disc(_ci, f.p, f.rad, Color("#120c0a"))
			_ci.draw_arc(f.p, f.rad, 0, TAU, 16, P.K_GOLD, 1.0, false)
		elif e.kind == "bet":
			Art.bet_chip(_ci, f.p, f.big, e.col, e.value, 0.66 if f.line else 0.6)
		else:
			Art.chip(_ci, f.p, f.big, e.col, e.kind, e.value, e.frozen, false)   # its level shows on its rim
	for f in _plan_faces:   # small marks
		var e: Dictionary = f.e
		if e.kind in ["bet", "more"]:
			continue
		var p: Vector2 = f.p
		var rad: float = f.rad
		if e.get("mod", "") != "":
			# A refined chip: a small diamond on its rim (cyan Focused, green Steady).
			var mc: Color = P.K_CYAN if e.mod == "focused" else P.K_GOOD
			var mp := p + Vector2(-rad, -rad + 1)
			_ci.draw_colored_polygon(PackedVector2Array([mp + Vector2(0, -2), mp + Vector2(2, 0), mp + Vector2(0, 2), mp + Vector2(-2, 0)]), mc)
		if e.get("set", 0) > 1:
			# Part of a set: a little green link of pips under its left rim, one per copy (max 3).
			for si in range(mini(3, e.set)):
				_ci.draw_rect(Rect2(p + Vector2(-rad + si * 3.0, rad - 1.0), Vector2(2, 2)), P.K_GOOD)
		# Shine (not on a bet: its count sits there), and a slow gold halo on legendary chips.
		_ci.draw_rect(Rect2(p + Vector2(-rad * 0.5, -rad * 0.6), Vector2(2, 1)), Color(1, 1, 1, 0.55))
		var rar := Content.rarity_of(e.kind)   # rare and legendary chips glimmer on the shine overlay
		if rar in ["rare", "legendary", "mythic"]:
			_glint_spots.append({"p": p, "rad": f.big, "leg": rar != "rare", "myth": rar == "mythic", "ph": float(hash(f.k + e.kind) % 1000) / 1000.0})
	for f in _plan_faces:   # numbers last, so no chip covers another's
		var e: Dictionary = f.e
		var v: int = e.value
		if e.kind == "more":
			var mt := "+%d" % v
			_ci.draw_string(font, f.p + Vector2(-floor(font.get_string_size(mt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x / 2.0), 3), mt, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_SMALL, P.K_GOLD)
		elif e.kind == "bet":
			# The count sits on the chip's cream centre, in the chip's own colour, darkened.
			var inl: float = Art.bet_inlay(f.big, 0.66 if f.line else 0.6)
			Art.chip_label(_ci, font, f.p, str(v) if v < 100 else "99+", 2.0 * inl, Color(e.col).darkened(0.45))
		elif v > 1:
			# An item's level sits on its rim, so the picture on its face stays clear.
			_tiny(font, f.p + Vector2(f.rad - 3, f.rad + 2), str(v) if v < 100 else "99+")
	_plan_shadows = []
	_plan_faces = []


## The shine overlay: the faint band on the cloth, then each rare or legendary chip's glimmer
## (and, between sweeps, the legendary aura).
func _draw_shine() -> void:
	if run == null:
		return
	var ci: CanvasItem = shine_layer
	var now: float = Time.get_ticks_msec() / 1000.0
	# Lightning Rod: the struck numbers crackle with a yellow frame and a little bolt.
	for sn in run.felt.struck:
		var sk := Board.straight_key(sn)
		if rects.has(sk):
			var sr: Rect2 = rects[sk]
			var fl: float = 0.55 + 0.45 * absf(sin(now * 7.0 + sn))
			ci.draw_rect(sr.grow(-1.0), Color(1.0, 0.88, 0.3, 0.85 * fl), false, 2.0)
			var bc: Vector2 = sr.position + Vector2(sr.size.x - 5.0, 4.0)
			ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(1, -3), bc + Vector2(-2, 1), bc + Vector2(0, 1), bc + Vector2(-1, 4), bc + Vector2(2, 0), bc + Vector2(0, 0)]), Color(1.0, 0.95, 0.5, fl))
	if not shine:
		return
	if _shine_s != -INF and _shine_env > 0.01:
		for k in rects:
			_shine_cell(ci, k, rects[k])
	for g in _glint_spots:
		var k := 0.0
		if _shine_s != -INF:
			var d: float = _shine_s - (g.p.x + g.p.y)   # > 0 once the band has passed
			k = clampf(1.0 + d / (SHINE_W * 0.6), 0.0, 1.0) if d < 0.0 else clampf(1.0 - d / GLINT_TAIL, 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
		if g.leg:
			_aura(ci, g, now)
		if k > 0.01:
			_glint(ci, g, k, d_of(g))


## How far past the chip the band's centre is (felt pixels, along x + y).
func d_of(g: Dictionary) -> float:
	return _shine_s - (g.p.x + g.p.y)


## The band on one square: a wide haze and a narrow core, faint, drawn as 2px diagonal-stepped rows
## clipped to the square and kept out of its rounded corners.
func _shine_cell(ci: CanvasItem, k: String, r: Rect2) -> void:
	var lo: float = r.position.x + r.position.y
	var hi: float = r.end.x + r.end.y
	if _shine_s + SHINE_W < lo or _shine_s - SHINE_W > hi:
		return
	var rc: Vector4 = round_corners.get(k, Vector4.ZERO)   # tl, tr, br, bl
	for layer in [[SHINE_W, 0.025], [SHINE_W * 0.3, 0.05]]:
		var half: float = layer[0] / 2.0
		var col := Color(1.0, 0.94, 0.78, layer[1] * _shine_env * (1.0 + 0.6 * flare))
		var y: float = r.position.y
		while y < r.end.y:
			var left: float = r.position.x
			var right: float = r.end.x
			if y < r.position.y + rc.x: left += rc.x
			if y < r.position.y + rc.y: right -= rc.y
			if y + 2.0 > r.end.y - rc.z: right -= rc.z
			if y + 2.0 > r.end.y - rc.w: left += rc.w
			var x0: float = maxf(left, _shine_s - half - y)
			var x1: float = minf(right, _shine_s + half - y)
			if x1 > x0:
				ci.draw_rect(Rect2(x0, y, x1 - x0, minf(2.0, r.end.y - y)), col)
			y += 2.0


## A chip catching the light (`k` 0..1, `d` how far the band's centre is past it):
## a streak of light across its face where the band crosses, a bright rim on the lit side and a
## four-point star that grows with the light. Rare: silver-white. Legendary: gold, bigger, with a
## warm halo and a second twinkle. A big win's flare makes it all bigger and brighter.
func _glint(ci: CanvasItem, g: Dictionary, k: float, d: float) -> void:
	var p: Vector2 = g.p
	var rad: float = g.rad
	var leg: bool = g.leg
	var big: float = 1.0 + 0.6 * flare
	var col: Color = Color(0.92, 0.95, 1.0) if not leg else P.K_GOLD.lerp(P.K_CREAM, 0.35)
	if g.get("myth", false):
		col = P.mythic(g.ph)
	if leg:
		ci.draw_circle(p, rad + 4.0 * big, Color(col if g.get("myth", false) else P.K_GOLD, 0.16 * k), true, -1.0, false)
	# The streak: the band's centre line crossing the face (x + y = band), clipped to the chip.
	var o: float = -d / 2.0   # the line is p + (o, o) + t(1, -1)
	var dist: float = absf(o) * sqrt(2.0)
	if dist < rad - 1.0:
		var half: float = sqrt(rad * rad - dist * dist) - 1.0
		var c0: Vector2 = p + Vector2(o, o)
		var dir := Vector2(0.7071, -0.7071)
		ci.draw_line(c0 - dir * half, c0 + dir * half, Color(1, 1, 1, 0.45 * k), 2.0)
		ci.draw_line(c0 - dir * half * 0.6, c0 + dir * half * 0.6, Color(1, 1, 1, 0.55 * k), 1.0)
	# The rim on the side the light comes from (top left).
	ci.draw_arc(p, rad + 0.5, PI * 0.9, PI * 1.6, 10, Color(col, 0.85 * k), 1.5 if not leg else 2.0, false)
	# The star.
	var c: Vector2 = (p + Vector2(-rad * 0.35, -rad * 0.45)).floor()
	var arm: float = floor(k * (4.5 if not leg else 6.0) * big)
	if arm >= 1.0:
		ci.draw_rect(Rect2(c.x - arm, c.y, arm * 2.0 + 1.0, 1), Color(1, 1, 1, 0.95 * k))
		ci.draw_rect(Rect2(c.x, c.y - arm, 1, arm * 2.0 + 1.0), Color(1, 1, 1, 0.95 * k))
		var soft: float = floor(arm * 0.5)
		ci.draw_rect(Rect2(c.x - soft, c.y - 1, soft * 2.0 + 1.0, 3), Color(col, 0.35 * k))
		ci.draw_rect(Rect2(c.x - 1, c.y - soft, 3, soft * 2.0 + 1.0), Color(col, 0.35 * k))
		for dd in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
			ci.draw_rect(Rect2(c + dd, Vector2(1, 1)), Color(1, 1, 1, 0.5 * k))
	ci.draw_rect(Rect2(c.x - 1, c.y - 1, 3, 3), Color(col, k))
	if leg and k > 0.4:   # a second, smaller twinkle on the far side
		var c2: Vector2 = (p + Vector2(rad * 0.45, rad * 0.2)).floor()
		var a2: float = floor(3.0 * big * (k - 0.4) / 0.6) + 1.0
		ci.draw_rect(Rect2(c2.x - a2, c2.y, a2 * 2.0 + 1.0, 1), Color(1, 1, 1, (k - 0.4) * 1.6))
		ci.draw_rect(Rect2(c2.x, c2.y - a2, 1, a2 * 2.0 + 1.0), Color(1, 1, 1, (k - 0.4) * 1.6))


## Between sweeps, a legendary chip breathes: a slow gold ring around it (its own phase), and now
## and then a small star twinkles on it.
func _aura(ci: CanvasItem, g: Dictionary, now: float) -> void:
	var pulse: float = 0.5 + 0.5 * sin(now * TAU / 2.5 + g.ph * TAU)
	ci.draw_arc(g.p, g.rad + 2.0, 0, TAU, 20, Color(P.mythic(g.ph) if g.get("myth", false) else P.K_GOLD, 0.12 + 0.28 * pulse), 2.0, false)
	var period: float = 3.0 + 3.0 * g.ph
	var tw: float = fposmod(now + g.ph * 11.0, period)
	if tw < 0.35:
		var a: float = sin(PI * tw / 0.35)
		var c: Vector2 = (g.p + Vector2(rad_off(g), -g.rad * 0.5)).floor()
		var arm: float = floor(1.0 + 2.0 * a)
		ci.draw_rect(Rect2(c.x - arm, c.y, arm * 2.0 + 1.0, 1), Color(1, 1, 1, 0.9 * a))
		ci.draw_rect(Rect2(c.x, c.y - arm, 1, arm * 2.0 + 1.0), Color(1, 1, 1, 0.9 * a))


func rad_off(g: Dictionary) -> float:
	return g.rad * (0.5 if g.ph > 0.5 else -0.3)


func _coin(p: Vector2, rad: float, col: Color, frozen: bool) -> void:
	_ci.draw_circle(p + Vector2(0, 1), rad, col.darkened(0.5), true, -1.0, false)
	_ci.draw_circle(p, rad, col, true, -1.0, false)
	_ci.draw_circle(p, rad - 1.5, col.lightened(0.25), false, 1.0, false)
	if frozen:
		_ci.draw_line(p - Vector2(rad, rad), p + Vector2(rad, rad), P.K_CYAN, 1.0, false)
		_ci.draw_line(p + Vector2(-rad, rad), p + Vector2(rad, -rad), P.K_CYAN, 1.0, false)


func _tiny(font: Font, p: Vector2, s: String) -> void:
	_ci.draw_string(font, p.floor() + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_SMALL, Color(0, 0, 0, 0.8))
	_ci.draw_string(font, p.floor(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, P.FONT_SMALL, P.K_CREAM)


func _upgrade_color(up: String) -> Color:
	return P.UPGRADE_COLORS.get(up, P.K_CREAM)


func _outside_name(k: String) -> String:
	var B = run.felt.board
	match k:
		"COL1", "COL2", "COL3":
			return "2:1"
		"DOZ1", "DOZ2", "DOZ3", "DOZ4":
			var t: int = B.numbers / B.dozens
			var d := int(k.substr(3)) - 1
			return "%d-%d" % [d * t + 1, (d + 1) * t]
		"LOW":
			return "1-%d" % (B.numbers / 2)
		"HIGH":
			return "%d-%d" % [B.numbers / 2 + 1, B.numbers]
	if B.has_bet(k) and B.is_line_bet(k):
		var names := []
		for n in B.bet(k).numbers:
			names.append(B.label(n))
		var kind: String = {"split": "Split", "street": "Street", "corner": "Corner", "line": "Line"}[B.bet(k).type]
		return "%s %s" % [kind, "/".join(names)]
	return k.capitalize()


## Centre of a bet area in global coordinates (respects zoom and the centred frame).
func key_global(k: String) -> Vector2:
	return get_global_transform() * key_center(k)


## Centre of a bet area in this control's coordinates (for FX).
func key_center(k: String) -> Vector2:
	return rect_of(k).get_center()


## One-line description of a bet area for the status bar.
func describe(k: String) -> String:
	if k == "":
		return ""
	var B = run.felt.board
	var b: Dictionary = B.bet(k)
	var payout: float = run.felt.payout_of(k)
	for om in _chips_at(k):   # an Odds Maker shortens the odds on its box
		if om.kind == "odds_maker":
			payout += Content.ODDS_STEP * om.value
	var ptxt := str(int(payout)) if is_equal_approx(payout, round(payout)) else "%.2f" % payout
	var hw := 0
	for p in b.numbers:
		hw += run.felt.weight(p)
	var s := "%s  pays %s:1, hits %d in %d" % [B.label(Board.straight_number(k)) if Board.is_straight(k) else _outside_name(k), ptxt,
		hw, run.felt.total_weight()]
	if B.def.get("twin", false):
		s += " per ball"
	var up := ""
	if Board.is_straight(k):
		up = run.felt.square_upgrades.get(Board.straight_number(k), "")
	else:
		up = run.felt.bet_upgrades.get(k, "")
	if up != "":
		s += "  |  " + Content.UPGRADES[up].name
	for c in _chips_at(k):
		s += "  |  %s%s x%d%s" % ["" if c.flaw == "" else Content.FLAWS[c.flaw].name + " ", "Bet" if c.is_bet() else Content.CHIPS[c.kind].name, c.value,
			(" (%d stacked)" % c.copies) if c.copies > 1 else ""]
	if not Board.is_straight(k) and not B.is_line_bet(k) and not run.can_bet_on(k):
		s += "  (closed)"
	return s


