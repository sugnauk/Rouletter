extends RefCounted
## Fixed pixel-art palette and the shared UI theme (640x360 base resolution, no anti-aliasing).

## The play area's size: 640x360 landscape, 360x640 on a phone held upright (main sets these).
static var W := 640.0
static var H := 360.0
static var portrait := false

const BG := Color("#120c0a")
const PANEL := Color("#1f1511")      ## warm leather-and-mahogany, like the home screen (the felt stays green)
const PANEL_HI := Color("#30211a")
const FELT := Color("#0f5233")
const FELT_DARK := Color("#0a3a24")
const LINE := Color("#d6c38a")
const RED := Color("#b8262d")
const BLACK := Color("#1a1a22")
const GREEN := Color("#1e8a46")
const GOLD := Color("#f2c14e")
const POCKET_BLUE := Color("#2b59c3")
const POCKET_GOLD := Color("#c9a227")
const CREAM := Color("#f4ead5")
const DIM := Color("#9c8b76")        ## warm taupe for quiet text
const VIOLET := Color("#a061e8")
const CYAN := Color("#4cc9f0")
const WOOD := Color("#6b4426")
const WOOD_DARK := Color("#3b2414")
const DANGER := Color("#ff5d5d")
const LACQUER := Color("#150c10")      ## marquee button face
const GOOD := Color("#7ee081")

const CHIP_COLORS := {
	"bet": Color("#ece6d6"), "perm": GOLD, "magnet": Color("#e63946"), "compounding": Color("#80ed99"),
	"croupier": Color("#adb5bd"), "wildcard_zero": Color("#2ec4b6"), "mint": Color("#57cc99"),
	"respin": CYAN, "ledger": Color("#f4a261"), "collector": VIOLET,
	"bridge": Color("#cdb4db"), "kingmaker": Color("#ffd166"),
	"tower": Color("#9d4edd"), "block_captain": Color("#ff7f51"), "landlord": Color("#6b9080"), "packed_house": Color("#ef476f"),
	"compound": Color("#38b000"), "hinge": Color("#e0b84a"), "street_sign": Color("#3f6fd1"), "corner_post": Color("#d98c3f"), "six_shooter": Color("#8d99ae"), "landslide": Color("#caf0f8"), "jackpot_bell": Color("#ffb703"),
	"war_chest": Color("#b5651d"), "fractal": Color("#b388eb"),
	"mirror": Color("#90e0ef"), "porch_light": Color("#f6bd60"),
	"black_cat": Color("#4a4a5a"), "penny": Color("#d08a4a"), "snowball": Color("#7ec8f0"),
	"sentinel": Color("#2ec46a"), "crown": Color("#ffd166"),
	"street_light": Color("#e9c46a"), "red_herring": Color("#e76f51"), "jar": Color("#8ecae6"), "hedge": Color("#52b788"),
	"wheel_spoke": Color("#d4a373"), "echo": Color("#a2d2ff"), "ace": Color("#2b2d42"), "tip_jar": Color("#90be6d"),
	"green_thumb": Color("#38b000"), "signpost": Color("#bc8a5f"),
	"odd_fellow": Color("#e9c46a"), "even_keel": Color("#90e0ef"), "low_roller": Color("#80ed99"), "penthouse": Color("#f4a261"),
	"dozen_watch": Color("#cdb4db"), "pillar": Color("#a8dadc"), "night_owl": Color("#b5838d"), "piggy_bank": Color("#ffafcc"),
	"clover": Color("#38b000"), "doorbell": Color("#ffd166"), "prime_time": Color("#e76f51"), "square_deal": Color("#4cc9f0"),
	"teen_idol": Color("#ff8fab"), "fibonacci": Color("#c77dff"), "nickel": Color("#adb5bd"), "seventh_heaven": Color("#ffe066"),
	"last_digit": Color("#8ecae6"), "far_side": Color("#f28482"), "seedling": Color("#95d5b2"), "golden_goose": Color("#fcbf49"),
	"heart_of_gold": Color("#ef476f"), "spare_key": Color("#2ec4b6"),
	"even_stevens": Color("#b5179e"), "box_office": Color("#f77f00"), "coin_purse": Color("#a0522d"),
	"streak_rider": Color("#06d6a0"), "odds_maker": Color("#ffb703"), "keystone": Color("#8d99ae"),
	"tall_stack": Color("#7209b7"), "wind_up": Color("#c9a227"), "ivory_tower": Color("#d4a5ff"),
	"conductor": Color("#3a0ca3"), "relay": Color("#00b4d8"), "fuse": Color("#6d597a"),
	"spotlight": Color("#ffe066"), "crescendo": Color("#9d4edd"), "block_party": Color("#ff7b00"),
	"true_colours": Color("#d00000"), "amplifier": Color("#7b2cbf"),
	"deep_pockets": Color("#8d6e63"), "chip_leader": Color("#e07a5f"), "whale": Color("#3d5a80"), "full_felt": Color("#40916c"),
	"gallery": Color("#bc6c25"), "shopaholic": Color("#f28482"),
	"lightning_rod": Color("#ffe14d"), "gravity_well": Color("#3d2b8c"), "philosophers_stone": Color("#d81159"),
	"hall_of_mirrors": Color("#bde0fe"), "doppelganger": Color("#6c757d"), "open_house": Color("#ffb4a2"),
}

## Felt upgrades: the strip along a square's top edge, one colour each (the badge shows its picture).
const UPGRADE_COLORS := {
	"gilded": GOLD, "hot": DANGER, "link": CYAN, "double_felt": GOOD, "pinned": VIOLET,
	"diamond": Color("#9ad7ff"), "magnetized": RED, "twin_square": Color("#3aa6b9"), "spoke": Color("#d4a373"),
	"gold_trim": Color("#ffd166"), "fat_box": Color("#c08ad8"), "repeat_box": Color("#e0aaff"),
	"lucky_colour": Color("#38b000"), "lamp": Color("#ffb703"), "silk": Color("#ff8fab"),
	"sweet_spot": Color("#f77f00"), "cornerstone": Color("#b8862b"), "polish": Color("#5fd3d3"),
}

## Fonts (SIL Open Font License, see fonts/*-OFL.txt):
##   Silkscreen     - body text, pixel-exact at multiples of 8px
##   Press Start 2P - titles, pixel-exact at multiples of 8px
const FONT_PATH := "res://fonts/Silkscreen-Regular.ttf"
const TITLE_FONT_PATH := "res://fonts/PressStart2P-Regular.ttf"
const FONT_SMALL := 8
const FONT := 8
const FONT_BIG := 16
const FONT_HUGE := 24
## Options > Text size: the reading text (story, Options, the Casebook, item cards, hints) at
## SMALL 8px, MEDIUM 12px (the default) or LARGE 16px. Main sets it. The HUD and felt stay 8px.
static var text_level := 1
## The equipped table styles (Pawn Shop): Content.CLOTHS / FINISHES entries, or {} for the house look.
static var cloth: Dictionary = {}
static var finish: Dictionary = {}
static var chip_skin: Dictionary = {}   ## Content.CHIP_SKINS entry: betting chips' colours
static var trail: Dictionary = {}       ## Content.TRAILS entry: the plain ball's trail
static var lamp: Dictionary = {}        ## Content.LAMPS entry: the home table's lamp
static var ball_skin: Dictionary = {}   ## Content.BALL_SKINS entry: the plain ball's look
static var decor: Array = []            ## Content.DECOR ids out on the home table (up to DECOR_MAX)


## A wheel finish's look (the equipped one, or `f`), with the house mahogany and brass filling the
## gaps. The wheel and the felt's rail both read it, so they always match.
static func finish_look(f = null) -> Dictionary:
	var src: Dictionary = f if f != null else finish
	var d := {"style": "mahogany", "wood": "#5c2618", "dark": "#2a0f08", "metal": "#d4a64a", "metal_l": "#fff0b8", "accent": "#e0b45a"}
	for k in src:
		d[k] = src[k]
	if not src.has("metal") and src.has("turret"):
		d.metal = src.turret
	return d


## Reading text is Silkscreen at every size: the thin, clean face of the small labels, at 8px
## (SMALL), 12px (MEDIUM, the default) or 16px (LARGE). Titles keep Press Start 2P.
static func read_size() -> int:
	return [FONT, 12, 16][clampi(text_level, 0, 2)]


static func read_font() -> Font:
	return font()


## Give a Label or Button the reading text's font and size.
static func read_style(c: Control) -> void:
	c.add_theme_font_override("font", read_font())
	c.add_theme_font_size_override("font_size", read_size())


## 0 at SMALL, 0.5 at MEDIUM, 1 at LARGE: layouts blend between their small and large sizes.
static func text_k() -> float:
	return clampi(text_level, 0, 2) / 2.0

static var _font: FontFile
static var _title_font: FontFile


static func font() -> Font:
	if _font == null:
		_font = _pixel(FONT_PATH)
	return _font


static func title_font() -> Font:
	if _title_font == null:
		_title_font = _pixel(TITLE_FONT_PATH)
	return _title_font


static func _pixel(path: String) -> FontFile:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.generate_mipmaps = false
	return f


## A Take for display, short enough for the meter and the pills: 950, 12,400, 45.3K, 1.25M ... 4.20Dc.
static func num(x: float) -> String:
	return preload("res://core/num.gd").num(x)


static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func chip_color(kind: String) -> Color:
	return CHIP_COLORS.get(kind, CREAM)


## A cosy panel: a warm brass line inside a dark outer edge (a framed, finished look).
static func cosy(bg: Color, border: Color = Color("#8a6a3a"), margin: int = 3) -> StyleBoxFlat:
	var s := box(bg, border, 1, margin)
	s.shadow_color = Color(0, 0, 0, 0.75)
	s.shadow_size = 2
	return s


## A flat panel style: pixel-stepped rounded corners (no blur), `radius` pixels.
static func box(bg: Color, border: Color, width: int = 1, margin: int = 3, radius: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.corner_detail = 3
	s.content_margin_left = margin + 1
	s.content_margin_right = margin + 1
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	s.anti_aliasing = false
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = FONT
	t.set_font("normal_font", "RichTextLabel", font())
	t.set_font("bold_font", "RichTextLabel", font())
	# Buttons (scenes/ui/marquee_button.gd draws the trim, or a hero's bulbs, on top): warm
	# lacquer that glows a little on hover and dips into dark mahogany when pressed.
	t.set_stylebox("normal", "Button", box(Color("#1a100c"), Color("#1a100c"), 1, 4))
	t.set_stylebox("hover", "Button", box(Color("#2a1a12"), Color("#2a1a12"), 1, 4))
	t.set_stylebox("pressed", "Button", box(Color("#3a2414"), Color("#3a2414"), 1, 4))
	t.set_stylebox("disabled", "Button", box(Color("#0e0a0c"), Color("#2a2024"), 1, 4))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", Color("#ffe9a8"))
	t.set_color("font_disabled_color", "Button", DIM.darkened(0.3))
	t.set_color("font_outline_color", "Button", Color("#0a0608"))
	t.set_constant("outline_size", "Button", 0)
	t.set_color("font_color", "Label", CREAM)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, LINE.darkened(0.5)))
	t.set_stylebox("panel", "Panel", box(PANEL, LINE.darkened(0.5)))
	t.set_color("default_color", "RichTextLabel", CREAM)
	t.set_font_size("normal_font_size", "RichTextLabel", FONT_SMALL)
	t.set_font_size("bold_font_size", "RichTextLabel", FONT_SMALL)
	t.set_stylebox("background", "ProgressBar", box(BLACK, LINE.darkened(0.4)))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, GOLD, 0, 0))
	return t


## The menu screens (Casebook, Options, Credits): monochrome, near-black with grey lines, white
## text and gold headings. A screen sets `theme = P.mono_theme()` and draws `P.mono_bg()`
## behind itself; anything the theme doesn't name falls back to the game's own theme.
const MONO_BG := Color("#0b0b0d")
const MONO_PANEL := Color("#141418")
const MONO_PANEL_HI := Color("#1e1e24")
const MONO_LINE := Color("#3a3a44")
const MONO_TEXT := Color("#f4f4f0")
const MONO_DIM := Color("#8c8c96")
static var _mono: Theme = null


static func mono_theme() -> Theme:
	if _mono != null:
		return _mono
	var t := Theme.new()
	t.set_stylebox("normal", "Button", box(MONO_PANEL_HI, MONO_LINE, 1, 4))
	t.set_stylebox("hover", "Button", box(Color("#26262e"), GOLD.darkened(0.25), 1, 4))
	t.set_stylebox("pressed", "Button", box(Color("#2e2e36"), GOLD, 1, 4))
	t.set_stylebox("disabled", "Button", box(MONO_BG, Color("#24242a"), 1, 4))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", MONO_TEXT)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", GOLD.lightened(0.3))
	t.set_color("font_disabled_color", "Button", MONO_DIM.darkened(0.3))
	t.set_color("font_color", "Label", MONO_TEXT)
	t.set_stylebox("panel", "PanelContainer", box(MONO_PANEL, MONO_LINE))
	t.set_stylebox("panel", "Panel", box(MONO_PANEL, MONO_LINE))
	t.set_color("default_color", "RichTextLabel", MONO_TEXT)
	var grab := box(MONO_LINE, MONO_LINE, 0, 0, 2)
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 0, 0, 2))
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", box(MONO_DIM, MONO_DIM, 0, 0, 2))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(GOLD.darkened(0.2), GOLD.darkened(0.2), 0, 0, 2))
	_mono = t
	return t


## The menu screens' background: near-black, a faint lift at the top and a soft vignette. It
## covers the room behind (sized past the 640x360 frame for wide and tall windows).
static func mono_bg(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(-4000, -4000, 8640, 8360), MONO_BG)
	for i in range(6):
		ci.draw_rect(Rect2(-4000, i * 10.0, 8640, 10), Color(1, 1, 1, 0.012 * (6 - i)))
	for i in range(5):
		var g: float = 8.0 + i * 8.0
		ci.draw_rect(Rect2(-4000, H - g, 8640, g), Color(0, 0, 0, 0.06))


static func label(parent: Node, text: String, size: int = FONT, col: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	if size >= FONT_BIG:
		l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if parent != null:
		parent.add_child(l)
	return l


static func button(parent: Node, text: String, cb: Callable, size: Vector2 = Vector2(0, 0), font: int = FONT) -> Button:
	var b: Button = load("res://scenes/ui/marquee_button.gd").new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", font)
	b.pressed.connect(cb)
	if parent != null:
		parent.add_child(b)
	return b


## A text link (the home menu): cream text that turns gold, with a chip and an underline on hover.
static func link(parent: Node, text: String, cb: Callable, size: Vector2 = Vector2(0, 0), font: int = FONT) -> Button:
	var b := button(parent, text, cb, size, font)
	b.set("link", true)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 14
		b.add_theme_stylebox_override(st, e)
	b.add_theme_color_override("font_color", CREAM.darkened(0.05))
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", Color("#ffe9a8"))
	return b


static func place(c: Control, pos: Vector2, size: Vector2 = Vector2.ZERO) -> Control:
	c.position = pos
	if size != Vector2.ZERO:
		c.custom_minimum_size = size   # first, so a control can also shrink (portrait re-layouts)
		c.size = size
	return c


## A pocket's colour from its name ("red", "black", "blue", "gold", "green"; see Board.colour_of).
## Mythic: a prismatic colour that slowly shifts through the rainbow (`off` staggers it).
static func mythic(off: float = 0.0) -> Color:
	return Color.from_hsv(fposmod(Time.get_ticks_msec() / 6000.0 + off, 1.0), 0.55, 1.0)


## A rarity's colour: cyan rare, gold legendary, prismatic mythic (cream for common).
static func rarity_col(r: String) -> Color:
	match r:
		"rare":
			return CYAN
		"legendary":
			return GOLD
		"mythic":
			return mythic()
	return CREAM


static func pocket(name: String) -> Color:
	match name:
		"red":
			return RED
		"blue":
			return POCKET_BLUE
		"gold":
			return POCKET_GOLD
		"green":
			return GREEN
	return BLACK


## A pocket number's colour on a board (zeros green).
static func pocket_of(B, p: int) -> Color:
	return pocket(B.colour_of(p))
