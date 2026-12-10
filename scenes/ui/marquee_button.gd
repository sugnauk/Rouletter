extends Button
## Every button made with Palette.button(). Two looks:
##   - everyday (the default): a warm lacquer face with a soft bevel and a thin brass trim that
##     warms to gold on hover, lifts a pixel with a small gold notch, and dips when pressed.
##   - marquee (`marquee = true`, the hero buttons only: NEW RUN, CONTINUE): a border of light
##     bulbs that glow warm, chase on hover and all flash when pressed.
## `pulse` makes the trim breathe slowly (the button you probably want next). Disabled buttons go dark.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")

const MIN_BULBS := Vector2(60, 18)
const BULB_GAP := 6.0
const BULB_ON := Color("#ffe9a8")
const BULB_WARM := Color("#c98a2e")
const BULB_OFF := Color("#3a2a1a")

var accent: Color = P.GOLD     ## trim / lit-bulb colour (a "hero" button can use another)
var pulse := false             ## the trim breathes gently even when not hovered
var marquee := false           ## light bulbs round the border (hero buttons only)
var link := false              ## a text link (the home menu): no face, a gold underline and chip on hover
var hero := false              ## the big "go" buttons (SPIN, NEXT TABLE): bulbs, a shine sweep, a glow, punch()
var hot_ready := false         ## a hero with everything set: bulbs chase, the shine speeds up, it bounces now and then
var _punch := 0.0              ## 1 just after punch(), fading: the face flashes white and every bulb lights
var _t := 0.0
var _flash := 0.0


var _hover_at := 0.0


func _t_hover() -> float:
	return _t - _hover_at


func _ready() -> void:
	mouse_entered.connect(func(): _hover_at = _t)
	button_down.connect(func():
		_flash = 1.0
		queue_redraw())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.0)
	if hero:
		_punch = maxf(0.0, _punch - delta * 3.0)
		pivot_offset = size / 2.0
		if _tw == null or not _tw.is_running():
			# A ready hero hops every few seconds to catch the eye.
			var ph: float = fmod(_t, 2.6)
			var hop: float = (sin(ph / 0.32 * PI) * 0.06) if hot_ready and not disabled and ph < 0.32 else 0.0
			scale = Vector2(1.0 + hop, 1.0 + hop)
		if _flash > 0.0 or _punch > 0.0 or P.ambient():   # the bulbs chase at 30 a second
			queue_redraw()
		return
	# Redraw only while something moves: a press flash, a pulse, hover, or a marquee's twinkle.
	if _flash > 0.0 or pulse or (marquee and (is_hovered() or int(_t * 8.0) % 4 == 0)) or (link and is_hovered()):
		queue_redraw()


## Small (8px) button text follows Options > Text size: the biggest size that fits the button.
var fit_text := false


func _fit_font() -> void:
	if hero and text != "":
		clip_text = true   # (so big text never stretches the button past its slot)
		# The biggest title size whose words fit across the face.
		var hf: Font = get_theme_font("font")
		var pick: int = 8
		for cand in [24, 20, 16, 14, 12, 10, 8]:
			if hf.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, cand).x <= size.x - 14.0 and hf.get_height(cand) <= size.y - 4.0:
				pick = cand
				break
		if get_theme_font_size("font_size") != pick:
			add_theme_font_size_override("font_size", pick)
			queue_redraw.call_deferred()
		return
	if not fit_text or text == "":
		return
	var f: Font = get_theme_font("font")
	var want: int = P.FONT
	for cand in [P.label_size(), 12]:
		if cand <= P.label_size() and cand > P.FONT and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, cand).x <= size.x - 6.0 and cand <= size.y:
			want = cand
			break
	if get_theme_font_size("font_size") != want:
		add_theme_font_size_override("font_size", want)
		queue_redraw.call_deferred()   # the label was already drawn this frame at the old size


var _tw: Tween = null


## The press: the button squashes, springs past full size and settles, flashing white.
func punch() -> void:
	_punch = 1.0
	_flash = 1.0
	pivot_offset = size / 2.0
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "scale", Vector2(0.86, 0.86), 0.05)
	_tw.tween_property(self, "scale", Vector2(1.14, 1.14), 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tw.tween_property(self, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


## A refused press: a quick no-no shake from side to side.
func refuse() -> void:
	if _tw != null:
		_tw.kill()
	var x0: float = position.x
	_tw = create_tween()
	for dx in [5.0, -5.0, 3.0, -3.0, 0.0]:
		_tw.tween_property(self, "position:x", x0 + dx, 0.04)


func _draw() -> void:
	_fit_font()
	var r := Rect2(Vector2.ZERO, size)
	if hero:
		_draw_hero(r)
		return
	var hot: bool = is_hovered() and not disabled
	var down: bool = button_pressed or _flash > 0.5
	if link:
		# Text link: on hover a chip slides up beside it and a gold underline draws across.
		if hot:
			var cy: float = floor(size.y / 2.0)
			var grow: float = clampf(_t_hover() * 6.0, 0.0, 1.0)
			draw_circle(Vector2(5, cy), 3.5, accent.darkened(0.5), true, -1.0, false)
			draw_circle(Vector2(5, cy - 1), 3.5, accent, true, -1.0, false)
			draw_circle(Vector2(5, cy - 1), 1.5, accent.darkened(0.35), true, -1.0, false)
			var tw: float = get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x
			draw_rect(Rect2(14, size.y - 3, floor(tw * grow), 1), accent)
		return
	if marquee:
		var trim: Color = BULB_OFF if disabled else (accent if hot or pulse else accent.darkened(0.45))
		if pulse and not hot and not disabled:
			trim = accent.darkened(0.45).lerp(accent, 0.5 + 0.5 * sin(_t * 3.0))
		Art.rbox(self, r, Color(0, 0, 0, 0), trim, 3)
		draw_rect(Rect2(3, 1, size.x - 6, 1), Color(1, 1, 1, 0.10 if not down else 0.0))
		draw_rect(Rect2(3, size.y - 2, size.x - 6, 1), Color(0, 0, 0, 0.35))
		if size.x >= MIN_BULBS.x and size.y >= MIN_BULBS.y:
			_draw_bulbs(r, hot)
		if _flash > 0.0 and not disabled:
			Art.rbox(self, r.grow(-1), Color(BULB_ON, 0.18 * _flash), Color(0, 0, 0, 0), 2)
		return
	# Everyday: soft bevel, brass trim warming to gold, a small notch when hovered.
	var trim2: Color = BULB_OFF if disabled else (accent if hot else P.BRASS)
	if pulse and not hot and not disabled:
		trim2 = P.BRASS.lerp(accent, 0.5 + 0.5 * sin(_t * 2.4))
	Art.rbox(self, r, Color(0, 0, 0, 0), trim2, 3)
	if not disabled:
		draw_rect(Rect2(3, 1, size.x - 6, 1), Color(1, 0.9, 0.7, 0.0 if down else (0.14 if hot else 0.07)))
		draw_rect(Rect2(3, size.y - 2, size.x - 6, 1), P.shade(0.45 if not down else 0.2))
	if hot and size.x >= 30.0:
		var cy: float = floor(size.y / 2.0)
		draw_rect(Rect2(3, cy - 2, 1, 5), accent)
		draw_rect(Rect2(4, cy - 1, 1, 3), accent)
		draw_rect(Rect2(5, cy, 1, 1), accent)
	if _flash > 0.0 and not disabled:
		Art.rbox(self, r.grow(-1), Color(accent, 0.14 * _flash), Color(0, 0, 0, 0), 2)


## A hero button: a breathing glow outside, a shine band sweeping across the face, a bright rim,
## and a border of bulbs (chasing when it's ready). The face itself is the caller's stylebox.
func _draw_hero(r: Rect2) -> void:
	var hot: bool = (is_hovered() or hot_ready) and not disabled
	if not disabled:
		var g: float = 0.5 + 0.5 * sin(_t * (5.0 if hot_ready else 2.5))
		for i in range(3):
			Art.rbox(self, r.grow(2.0 + i * 2.0), Color(0, 0, 0, 0), Color(accent, (0.30 - i * 0.09) * (0.4 + 0.6 * g) + 0.35 * _punch), 5 + i * 2)
		# The shine: a slanted white band crossing the face every couple of seconds.
		var period: float = 1.3 if hot_ready else 2.4
		var ph: float = fmod(_t, period) / 0.45
		if ph < 1.0:
			var x0: float = -size.y + ph * (size.x + size.y * 2.0)
			for k in range(int(size.y) - 4):
				var y: float = 2.0 + k
				var x: float = x0 + (size.y - y) * 0.6
				var w: float = 8.0
				var a: float = maxf(x, 2.0)
				var b: float = minf(x + w, size.x - 2.0)
				if b > a:
					draw_rect(Rect2(a, y, b - a, 1), Color(1, 1, 1, 0.22))
	var rim: Color = BULB_OFF if disabled else (accent.lightened(0.35) if hot else accent)
	Art.rbox(self, r, Color(0, 0, 0, 0), rim, 3)
	Art.rbox(self, r.grow(-1), Color(0, 0, 0, 0), Color(rim, 0.5), 3)
	draw_rect(Rect2(3, size.y, size.x - 6, 2), Color(0, 0, 0, 0.45))   # a drop shadow: it sits proud of the table
	if size.x >= MIN_BULBS.x and size.y >= MIN_BULBS.y:
		_draw_bulbs(r, hot)
	if _punch > 0.0:
		Art.rbox(self, r.grow(-1), Color(1, 1, 1, 0.55 * _punch), Color(0, 0, 0, 0), 3)


## Bulbs every few pixels round the border, chasing when hovered.
func _draw_bulbs(r: Rect2, hot: bool) -> void:
	var pts := []
	var inset := 2.0
	var x := inset + 1.0
	while x <= r.size.x - inset - 2.0:
		pts.append(Vector2(x, inset))
		x += BULB_GAP
	var y := inset + BULB_GAP
	while y <= r.size.y - inset - 2.0:
		pts.append(Vector2(r.size.x - inset - 1.0, y))
		y += BULB_GAP
	x = r.size.x - inset - 1.0 - BULB_GAP
	while x >= inset:
		pts.append(Vector2(x, r.size.y - inset - 1.0))
		x -= BULB_GAP
	y = r.size.y - inset - 1.0 - BULB_GAP
	while y >= inset + BULB_GAP:
		pts.append(Vector2(inset, y))
		y -= BULB_GAP
	var chase := int(_t * 14.0)
	var twinkle := int(_t * 2.0)
	for i in range(pts.size()):
		var col: Color
		if disabled:
			col = BULB_OFF
		elif _flash > 0.0 or _punch > 0.3:
			col = BULB_ON
		elif hot:
			col = BULB_ON if (i + chase) % 3 == 0 else BULB_WARM
		elif pulse:
			col = BULB_WARM.lerp(BULB_ON, 0.5 + 0.5 * sin(_t * 3.0 + i * 0.4))
		else:
			col = BULB_ON if (i * 7 + twinkle) % 23 == 0 else (BULB_WARM if i % 2 == 0 else BULB_WARM.darkened(0.45))
		draw_rect(Rect2(pts[i], Vector2(1, 1)), col)
		if col == BULB_ON:
			draw_rect(Rect2(pts[i] - Vector2(1, 1), Vector2(3, 3)), Color(col, 0.22))
