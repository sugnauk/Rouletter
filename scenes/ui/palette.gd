extends RefCounted
## Fixed pixel-art palette and the shared UI theme (640x360 base resolution, no anti-aliasing).

## The play area's size: 640x360 landscape, 360x640 on a phone held upright (main sets these).
static var W := 640.0
static var H := 360.0
static var portrait := false
const MAX_LONG := 800.0   ## the play area's long side grows up to this on long phones (640 at least)


## The fixed-size play area (640x360, or 360x640 upright) that screens without a fluid layout
## keep, centred in the frame; the frame itself (W x H) can be longer on long phones.
static func base() -> Vector2:
	return Vector2(360, 640) if portrait else Vector2(640, 360)

## --- UI themes (Options > Theme) -----------------------------------------------------------
## The colours of the interface: panels, lines, text and buttons, and the room behind them.
## The game itself (felt, wheel, chips, balls, portraits, the count and the loading cards) keeps
## its own fixed colours: those files use the K_ constants below, which never change.
const THEMES := {
	"showtime": {"name": "SHOWTIME", "room_top": "#171030", "room_low": "#2b1238", "lamp": "#ffd9a0",
		"panel": "#2a2048", "panel_hi": "#372b5e", "line": "#8c7bc4", "text": "#fff7e6", "dim": "#ab9fd0",
		"gold": "#ffc93c", "good": "#62e07f", "cyan": "#3fc1ff", "danger": "#ff5468", "violet": "#b87bff",
		"wood": "#4a3a7a", "wood_dark": "#1c1433", "btn": "#50428a", "btn_hover": "#6654a8",
		"btn_pressed": "#40346f", "btn_off": "#2a2245", "btn_off_line": "#352b57", "brass": "#6a5aa6",
		"card": "#231a3eFA", "menu_bg": "#191230", "menu_panel": "#2a2048", "menu_hi": "#372b5e",
		"menu_line": "#5b4c94", "menu_dim": "#ab9fd0", "accent": "#e8364f", "dress": "plain", "light": false},
	"noir": {"name": "NOIR", "room_top": "#09090b", "room_low": "#141013", "lamp": "#fff0d8",
		"panel": "#121214", "panel_hi": "#1d1d21", "line": "#d9d0b8", "text": "#f1ebdc", "dim": "#8f8b84",
		"gold": "#e8c063", "good": "#7ee081", "cyan": "#4cc9f0", "danger": "#ff5d5d", "violet": "#a061e8",
		"wood": "#2e2925", "wood_dark": "#18161a", "btn": "#141416", "btn_hover": "#222226",
		"btn_pressed": "#2c2a2e", "btn_off": "#0b0b0c", "btn_off_line": "#222226", "brass": "#6e6a60",
		"card": "#0b0b0dF2", "menu_bg": "#0a0a0b", "menu_panel": "#131315", "menu_hi": "#1d1d21",
		"menu_line": "#3a3a40", "menu_dim": "#8d8a84", "accent": "#b8262d", "dress": "hatch", "light": false},
	"baize": {"name": "GREEN BAIZE", "room_top": "#06100c", "room_low": "#0c1a12", "lamp": "#e8ffd8",
		"panel": "#0b231a", "panel_hi": "#123426", "line": "#c9a45a", "text": "#efe7d2", "dim": "#8f9a86",
		"gold": "#e8c063", "good": "#7ee081", "cyan": "#4cc9f0", "danger": "#ff5d5d", "violet": "#a061e8",
		"wood": "#4a3020", "wood_dark": "#26180e", "btn": "#0c2219", "btn_hover": "#143528",
		"btn_pressed": "#1b4232", "btn_off": "#07120d", "btn_off_line": "#1a2a22", "brass": "#8a6a3a",
		"card": "#08140fF2", "menu_bg": "#050c09", "menu_panel": "#0b1c15", "menu_hi": "#12291f",
		"menu_line": "#2e4a3a", "menu_dim": "#8f9a86", "accent": "#b8262d", "dress": "pips", "light": false},
	"velvet": {"name": "VELVET", "room_top": "#0c0507", "room_low": "#1c070c", "lamp": "#ffd8c0",
		"panel": "#2a0b12", "panel_hi": "#3a111a", "line": "#c8a050", "text": "#f3e6cf", "dim": "#a48c78",
		"gold": "#e6c06a", "good": "#7ee081", "cyan": "#4cc9f0", "danger": "#ff6b6b", "violet": "#b07ae8",
		"wood": "#5c2618", "wood_dark": "#2a0f08", "btn": "#24090f", "btn_hover": "#36101a",
		"btn_pressed": "#1f5a40", "btn_off": "#12060a", "btn_off_line": "#2a1418", "brass": "#9a7a3a",
		"card": "#170509F2", "menu_bg": "#0d0507", "menu_panel": "#1c080d", "menu_hi": "#2a0c14",
		"menu_line": "#4a2a24", "menu_dim": "#a48c78", "accent": "#1f6a4a", "dress": "fans", "light": false},
	"mahogany": {"name": "CLASSIC", "room_top": "#0b0e18", "room_low": "#1a0a10", "lamp": "#ffc273",
		"panel": "#1f1511", "panel_hi": "#30211a", "line": "#d6c38a", "text": "#f4ead5", "dim": "#9c8b76",
		"gold": "#f2c14e", "good": "#7ee081", "cyan": "#4cc9f0", "danger": "#ff5d5d", "violet": "#a061e8",
		"wood": "#6b4426", "wood_dark": "#3b2414", "btn": "#1a100c", "btn_hover": "#2a1a12",
		"btn_pressed": "#3a2414", "btn_off": "#0e0a0c", "btn_off_line": "#2a2024", "brass": "#8a6a3a",
		"card": "#0d080aF0", "menu_bg": "#0b0b0d", "menu_panel": "#141418", "menu_hi": "#1e1e24",
		"menu_line": "#3a3a44", "menu_dim": "#8c8c96", "accent": "#b8262d", "dress": "pips", "light": false},
	"ivory": {"name": "IVORY", "room_top": "#efe7d6", "room_low": "#d8cab0", "lamp": "#fff8e8",
		"panel": "#f6efe0", "panel_hi": "#e9dfc8", "line": "#6a5230", "text": "#2a2119", "dim": "#7a6a56",
		"gold": "#8f6410", "good": "#2e8a3a", "cyan": "#1f7fa8", "danger": "#c0392b", "violet": "#7a3cc0",
		"wood": "#b89870", "wood_dark": "#8a6a48", "btn": "#efe6d2", "btn_hover": "#e4d6b8",
		"btn_pressed": "#d8c7a2", "btn_off": "#e6dfd0", "btn_off_line": "#cfc4ae", "brass": "#a08458",
		"card": "#f7f1e4F7", "menu_bg": "#efe8d8", "menu_panel": "#f7f1e4", "menu_hi": "#ebe2cf",
		"menu_line": "#c4b49a", "menu_dim": "#7a6a56", "accent": "#b8262d", "dress": "plain", "light": true},
}
const THEME_ORDER := ["showtime", "noir", "baize", "velvet", "mahogany", "ivory"]
const DEFAULT_THEME := "showtime"

## The house colours the game world is drawn in, whatever the theme.
const K_CREAM := Color("#f4ead5")
const K_GOLD := Color("#f2c14e")
const K_DIM := Color("#9c8b76")
const K_LINE := Color("#d6c38a")
const K_PANEL := Color("#1f1511")
const K_PANEL_HI := Color("#30211a")
const K_WOOD := Color("#6b4426")
const K_WOOD_DARK := Color("#3b2414")
const K_GOOD := Color("#7ee081")
const K_CYAN := Color("#4cc9f0")
const K_DANGER := Color("#ff5d5d")
const K_VIOLET := Color("#a061e8")

const Chunk := preload("res://scenes/ui/chunk_box.gd")
const FELT := Color("#0f5233")
const FELT_DARK := Color("#0a3a24")
const RED := Color("#e0303f")
const BLACK := Color("#1d1a2b")
## The hand's betting chips, in the tray and on the felt: inside red, outside blue, wild gold.
const HAND_COL := {"inside": Color("#c0392b"), "outside": Color("#3f6fd1"), "wild": Color("#e8b33e")}
const GREEN := Color("#22a35a")
const POCKET_BLUE := Color("#2b59c3")
const POCKET_GOLD := Color("#c9a227")

## The current theme's colours (apply_theme sets them; these are Noir's).
static var theme_id := DEFAULT_THEME
static var LIGHT := false            ## a light theme: dark text on pale panels
static var DRESS := "hatch"           ## the house card's ornament: hatch, pips, fans or plain
static var BG := Color("#0a0a0b")
static var PANEL := Color("#121214")
static var PANEL_HI := Color("#1d1d21")
static var LINE := Color("#d9d0b8")
static var CREAM := Color("#f1ebdc")   ## the theme's text colour (cream on the dark themes)
static var DIM := Color("#8f8b84")     ## quiet text
static var GOLD := Color("#e8c063")    ## headings, prices, the lit choice
static var GOOD := K_GOOD
static var CYAN := K_CYAN
static var DANGER := K_DANGER
static var VIOLET := K_VIOLET
static var WOOD := Color("#2e2925")
static var WOOD_DARK := Color("#18161a")
static var ACCENT := RED              ## the theme's one accent (card red; emerald for Velvet)
static var BRASS := Color("#6e6a60")  ## an everyday button's trim
static var CARD_FILL := Color("#0b0b0dF2")
static var ROOM_TOP := Color("#09090b")
static var ROOM_LOW := Color("#141013")
static var LAMP := Color("#fff0d8")
static var BTN := {}
static var MONO_BG := Color("#0a0a0b")
static var MONO_PANEL := Color("#131315")
static var MONO_PANEL_HI := Color("#1d1d21")
static var MONO_LINE := Color("#3a3a40")
static var MONO_TEXT := Color("#f1ebdc")
static var MONO_DIM := Color("#8d8a84")


## Switch the interface to a theme (an id in THEMES; anything else is Noir). Screens built after
## this pick it up; main rebuilds the UI when the player changes it.
static func apply_theme(id: String) -> void:
	if not THEMES.has(id):
		id = DEFAULT_THEME
	theme_id = id
	var t: Dictionary = THEMES[id]
	LIGHT = bool(t.light)
	DRESS = str(t.dress)
	PANEL = Color(t.panel)
	PANEL_HI = Color(t.panel_hi)
	LINE = Color(t.line)
	CREAM = Color(t.text)
	DIM = Color(t.dim)
	GOLD = Color(t.gold)
	GOOD = Color(t.good)
	CYAN = Color(t.cyan)
	DANGER = Color(t.danger)
	VIOLET = Color(t.violet)
	WOOD = Color(t.wood)
	WOOD_DARK = Color(t.wood_dark)
	ACCENT = Color(t.accent)
	BRASS = Color(t.brass)
	CARD_FILL = Color(t.card)
	ROOM_TOP = Color(t.room_top)
	ROOM_LOW = Color(t.room_low)
	LAMP = Color(t.lamp)
	BG = Color(t.menu_bg)
	BTN = {"normal": Color(t.btn), "hover": Color(t.btn_hover), "pressed": Color(t.btn_pressed),
		"off": Color(t.btn_off), "off_line": Color(t.btn_off_line)}
	MONO_BG = Color(t.menu_bg)
	MONO_PANEL = Color(t.menu_panel)
	MONO_PANEL_HI = Color(t.menu_hi)
	MONO_LINE = Color(t.menu_line)
	MONO_TEXT = CREAM
	MONO_DIM = Color(t.menu_dim)
	_mono = null


## --- Amounts in item text ---------------------------------------------------------------------
## Every item's description colours what it pays: money gold, multipliers pink, Take green.
static func money_col() -> Color:
	return GOLD


static func mult_col() -> Color:
	return Color("#b0307e") if LIGHT else Color("#ff7ad9")


static func take_col() -> Color:
	return Color("#2e8a3a") if LIGHT else Color("#7ee081")


static var _re_money: RegEx
static var _re_mult: RegEx
static var _re_num: RegEx


## `text` split into words, each with its colour: [[word, Color], ...] (`base` for plain words).
## Money: anything with $ and a number. Multipliers: x1.5, x3, (x2), and signed decimals like
## +0.5. Take: a number followed by the word Take (both words coloured).
static func amount_words(text: String, base: Color) -> Array:
	if _re_money == null:
		_re_money = RegEx.create_from_string("\\$\\d")
		_re_mult = RegEx.create_from_string("^[(]?[x×]\\d|^[+-]\\d+\\.\\d")
		_re_num = RegEx.create_from_string("^[(]?[+-]?\\d[\\d,.]*[%KMB]?[)]?[,.;:]?$")
	var words: PackedStringArray = text.split(" ")
	var out := []
	var i := 0
	while i < words.size():
		var w: String = words[i]
		var nxt: String = words[i + 1] if i + 1 < words.size() else ""
		var col: Color = base
		if _re_money.search(w) != null:
			col = money_col()
		elif _re_mult.search(w) != null:
			col = mult_col()
		elif _re_num.search(w) != null and nxt.to_lower().begins_with("take"):
			out.append([w, take_col()])
			out.append([nxt, take_col()])
			i += 2
			continue
		out.append([w, col])
		i += 1
	return out


## A RichTextLabel for amount_bbcode text: no scrolling or selection, the small font, wraps.
static func rich(parent: Node, col: Color) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.scroll_active = false
	r.selection_enabled = false
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_theme_color_override("default_color", col)
	r.add_theme_font_override("normal_font", font())
	r.add_theme_font_size_override("normal_font_size", FONT_SMALL)
	parent.add_child(r)
	return r


## The same, as BBCode for a RichTextLabel.
static func amount_bbcode(text: String, base: Color) -> String:
	var parts := []
	for line in text.split("\n"):
		var ws := []
		for pr in amount_words(line, base):
			var w: String = str(pr[0]).replace("[", "[lb]")
			ws.append(w if pr[1] == base else "[color=#%s]%s[/color]" % [(pr[1] as Color).to_html(false), w])
		parts.append(" ".join(ws))
	return "\n".join(parts)


## A theme's name for Options.
static func theme_name(id: String) -> String:
	return str(THEMES.get(id, THEMES[DEFAULT_THEME]).name)


## Text that stands out against the theme's panels (gold lifted on dark themes, deepened on light).
static func bright(c: Color, k: float = 0.3) -> Color:
	return c.darkened(k) if LIGHT else c.lightened(k)


## A quiet shade behind something (a dark wash on dark themes, a soft one on light).
static func shade(a: float) -> Color:
	return Color(0.35, 0.27, 0.18, a * 0.5) if LIGHT else Color(0, 0, 0, a)

const CHIP_COLORS := {
	"bet": Color("#ece6d6"), "perm": K_GOLD, "magnet": Color("#b3123c"), "compounding": Color("#80ed99"),
	"croupier": Color("#adb5bd"), "wildcard_zero": Color("#2ec4b6"), "mint": Color("#57cc99"),
	"respin": K_CYAN, "ledger": Color("#f4a261"), "collector": K_VIOLET,
	"bridge": Color("#cdb4db"), "kingmaker": Color("#b3202e"),
	"tower": Color("#9d4edd"), "block_captain": Color("#ff7f51"), "landlord": Color("#6b9080"), "packed_house": Color("#ef476f"),
	"compound": Color("#38b000"), "hinge": Color("#5b8296"), "street_sign": Color("#3f6fd1"), "corner_post": Color("#d98c3f"), "six_shooter": Color("#8d99ae"), "landslide": Color("#caf0f8"), "jackpot_bell": Color("#a63a8c"),
	"war_chest": Color("#b5651d"), "fractal": Color("#b388eb"),
	"mirror": Color("#90e0ef"), "porch_light": Color("#f6bd60"),
	"black_cat": Color("#c9742e"), "penny": Color("#d08a4a"), "snowball": Color("#7ec8f0"),
	"sentinel": Color("#2ec46a"), "crown": Color("#2f5fd0"),
	"street_light": Color("#e9c46a"), "red_herring": Color("#e76f51"), "jar": Color("#8ecae6"), "hedge": Color("#52b788"),
	"wheel_spoke": Color("#d4a373"), "echo": Color("#a2d2ff"), "ace": Color("#2b2d42"), "tip_jar": Color("#90be6d"),
	"green_thumb": Color("#38b000"), "signpost": Color("#bc8a5f"),
	"odd_fellow": Color("#e9c46a"), "even_keel": Color("#90e0ef"), "low_roller": Color("#80ed99"), "penthouse": Color("#f4a261"),
	"dozen_watch": Color("#cdb4db"), "pillar": Color("#a8dadc"), "night_owl": Color("#b5838d"), "piggy_bank": Color("#ffafcc"),
	"clover": Color("#38b000"), "doorbell": Color("#ffd166"), "prime_time": Color("#e76f51"), "square_deal": Color("#4cc9f0"),
	"teen_idol": Color("#ff8fab"), "fibonacci": Color("#c77dff"), "nickel": Color("#adb5bd"), "seventh_heaven": Color("#ffe066"),
	"last_digit": Color("#8ecae6"), "far_side": Color("#f28482"), "seedling": Color("#95d5b2"), "golden_goose": Color("#3f8fb5"),
	"heart_of_gold": Color("#ef476f"), "spare_key": Color("#2ec4b6"),
	"even_stevens": Color("#b5179e"), "box_office": Color("#f77f00"), "coin_purse": Color("#a0522d"),
	"streak_rider": Color("#06d6a0"), "odds_maker": Color("#8a4fbf"), "keystone": Color("#8d99ae"),
	"tall_stack": Color("#7209b7"), "wind_up": Color("#c9a227"), "ivory_tower": Color("#d4a5ff"),
	"conductor": Color("#3a0ca3"), "relay": Color("#00b4d8"), "fuse": Color("#6d597a"),
	"spotlight": Color("#ffe066"), "crescendo": Color("#9d4edd"), "block_party": Color("#ff7b00"),
	"true_colours": Color("#d00000"), "amplifier": Color("#7b2cbf"),
	"deep_pockets": Color("#8d6e63"), "chip_leader": Color("#e07a5f"), "whale": Color("#3d5a80"), "full_felt": Color("#40916c"),
	"gallery": Color("#bc6c25"), "shopaholic": Color("#f28482"),
	"lightning_rod": Color("#4338a8"), "gravity_well": Color("#3d2b8c"), "philosophers_stone": Color("#d81159"),
	"hall_of_mirrors": Color("#bde0fe"), "doppelganger": Color("#6c757d"), "open_house": Color("#ffb4a2"), "grand_collection": Color("#e9c46a"),
}

## Felt upgrades: the strip along a square's top edge, one colour each (the badge shows its picture).
const UPGRADE_COLORS := {
	"gilded": K_GOLD, "hot": K_DANGER, "link": K_CYAN, "double_felt": K_GOOD, "pinned": K_VIOLET,
	"diamond": Color("#9ad7ff"), "magnetized": RED, "twin_square": Color("#3aa6b9"), "spoke": Color("#d4a373"),
	"gold_trim": Color("#ffd166"), "fat_box": Color("#c08ad8"), "repeat_box": Color("#e0aaff"),
	"lucky_colour": Color("#38b000"), "lamp": Color("#ffb703"), "silk": Color("#ff8fab"),
	"sweet_spot": Color("#f77f00"), "cornerstone": Color("#b8862b"), "polish": Color("#5fd3d3"),
}

## Fonts (SIL Open Font License, see fonts/*-OFL.txt):
##   Silkscreen - body text, pixel-exact at multiples of 8px, a pixel tighter between letters
##   Jersey 10  - titles, scores and multipliers. fonts/Jersey10Rouletter-Regular.ttf is Jersey 10
##                re-gridded (unitsPerEm 600) so a font pixel is a screen pixel at 8, 16 and 24px
const FONT_PATH := "res://fonts/Silkscreen-Regular.ttf"
const TITLE_FONT_PATH := "res://fonts/Jersey10Rouletter-Regular.ttf"
## Options > Readable font: Atkinson Hyperlegible (Braille Institute, SIL OFL) for the reading
## text, with letters drawn to be hard to mix up (b d p q, I l 1, O 0). Titles keep Jersey 10.
const READABLE_FONT_PATH := "res://fonts/AtkinsonHyperlegible-Regular.ttf"
const FONT_SMALL := 8
const MARGIN := 8.0   ## the screen's outer margin (panels and buttons stop this far from the edge)
const GUTTER := 8.0   ## the gap between neighbouring panels


## The top bar shared by the Cage and the table: the line its plaque, money, track and buttons
## are centred on, and the height of its buttons. `dy`: how much taller small text is than 8px.
static func header_mid(dy: float) -> float:
	return 13.0 + dy / 2.0


static func header_btn_h(dy: float) -> float:
	return 16.0 + dy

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
static var lounge: Array = []           ## Content.LOUNGE ids furnishing the home room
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
## (SMALL), 12px (MEDIUM, the default) or 16px (LARGE). Titles, scores and multipliers use Jersey 10.
static func read_size() -> int:
	return [FONT, 12, 16][clampi(text_level, 0, 2)]


static func read_font() -> Font:
	return font()


## Give a Label or Button the reading text's font and size.
static func read_style(c: Control) -> void:
	c.add_theme_font_override("font", read_font())
	c.add_theme_font_size_override("font_size", read_size())


## On a phone (a touch screen): small text never drops to 8px. Main sets it at start.
static var touch := false


## The small label text (HUD labels, prices, tags, box headings). It follows Options > Text size,
## one real step per setting, with a floor on a phone, where 8px is too small to read:
##   desktop          SMALL 8,  MEDIUM 10, LARGE 12
##   phone upright    SMALL 10, MEDIUM 12, LARGE 16
##   phone sideways   SMALL 10, MEDIUM 12, LARGE 14 (rows are tight there)
## Art.text and P.label turn every 8px size into this; Art.text8 is for the few marks that must
## stay 8 (wheel numerals, tiny tags).
static func label_size() -> int:
	var lv: int = clampi(text_level, 0, 2)
	var sz: int
	if touch:
		sz = [10, 12, 16 if portrait else 14][lv]
	else:
		sz = [FONT, 10, 12][lv]
	return mini(sz, 12) if menu_cap else sz


## The menu screens (title, wheel select, Pawn Shop, Casebook, results) are fixed layouts: their
## small text stops at 12px. Main sets this for the screen on show.
static var menu_cap := false


## The ambient tick: true on about 30 frames a second, the same answer for every caller in a frame.
## Slow shimmer (rare chips, lamps, motes, breathing rings) redraws only on these frames, so a busy
## late-game screen isn't repainted 60+ times a second for light that barely moves. Anything
## counting, dragged or tweened still redraws every frame.
const AMBIENT_HZ := 30.0
static var _amb_frame := -1
static var _amb_ok := true
static var _amb_next := 0.0


static func ambient() -> bool:
	var f: int = Engine.get_process_frames()
	if f != _amb_frame:
		_amb_frame = f
		var now: float = Time.get_ticks_msec() / 1000.0
		_amb_ok = now >= _amb_next
		if _amb_ok:
			_amb_next = maxf(_amb_next + 1.0 / AMBIENT_HZ, now - 0.5 / AMBIENT_HZ)
	return _amb_ok


## How much the hands-on pieces grow: rack and rule chips, the Cage's tokens, the bag.
##   desktop  1.0, 1.0, 1.25 at LARGE
##   phone    upright 1.25, 1.25, 1.5; sideways 1.0, 1.0, 1.25
static func ui_k() -> float:
	var big: bool = text_level >= 2
	if touch and portrait:
		return 1.5 if big else 1.25
	return 1.25 if big else 1.0


## Extra drop for a label's baseline at the bigger size (rows built for 8px text).
static func label_dy() -> float:
	return float(label_size() - FONT) * 0.5


## 0 at SMALL, 0.5 at MEDIUM, 1 at LARGE: layouts blend between their small and large sizes.
static func text_k() -> float:
	return clampi(text_level, 0, 2) / 2.0

static var _font: FontVariation
static var _title_font: FontFile
static var _readable_font: FontFile
static var readable := false   ## Options > Readable font is on


static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_set_face()
	return _font


## Swap the reading text's face in place: every label, button and theme holds this one
## FontVariation, so changing its base font changes them all at once.
static func set_readable(on: bool) -> void:
	readable = on
	if _font != null:
		_set_face()


static func _set_face() -> void:
	if readable:
		if _readable_font == null:
			_readable_font = load(READABLE_FONT_PATH)
			_readable_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			_readable_font.hinting = TextServer.HINTING_LIGHT
		_font.base_font = _readable_font
		_font.spacing_glyph = 0
	else:
		_font.base_font = _pixel(FONT_PATH)
		_font.spacing_glyph = -1   # Silkscreen's own spacing is airy: a pixel less reads more refined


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


## A Take for display, every digit: 950, 12,400, 1,000,000 (short form past a quadrillion).
static func num(x: float) -> String:
	return preload("res://core/num.gd").num(x)


## The compact form for tight slots: 453.0K, 1.25M ... 4.20Dc.
static func num_short(x: float) -> String:
	return preload("res://core/num.gd").short(x)


## `x` in full if it fits `w` pixels at `size`, else the short form.
static func num_fit(x: float, w: float, size: int = -1, prefix: String = "", suffix: String = "") -> String:
	var full: String = prefix + num(x) + suffix
	if font().get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size() if size < 0 else size).x <= w:
		return full
	return prefix + num_short(x) + suffix


static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func chip_color(kind: String) -> Color:
	return CHIP_COLORS.get(kind, K_CREAM)


## A cosy panel: a warm brass line inside a dark outer edge (a framed, finished look).
static func cosy(bg: Color, border = null, margin: int = 3) -> StyleBoxFlat:
	var s := box(bg, BRASS if border == null else border, 1, margin)
	s.shadow_color = shade(0.75)
	s.shadow_size = 2
	return s


## A flat panel style: pixel-stepped rounded corners (no blur), `radius` pixels.
static func box(bg: Color, border: Color, width: int = 1, margin: int = 3, radius: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	if width > 0 and border.a > 0.0:   # a thicker foot: panels stand on the table
		s.border_width_bottom = width + 1
	s.corner_detail = 3
	s.content_margin_left = margin + 1
	s.content_margin_right = margin + 1
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	s.anti_aliasing = false
	return s


## The four faces of an everyday button (chunk_box.gd): raised, lit, pushed in, and flat when off.
static func _blocks(t: Theme, normal: Color, hover: Color, pressed: Color, off: Color) -> void:
	t.set_stylebox("normal", "Button", Chunk.make(normal, 2.0, 3))
	t.set_stylebox("hover", "Button", Chunk.make(hover, 2.0, 3))
	t.set_stylebox("pressed", "Button", Chunk.make(pressed, 2.0, 3, 4, true))
	var o = Chunk.make(off, 0.0, 3)
	o.shine = 0.0
	t.set_stylebox("disabled", "Button", o)


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = FONT
	t.set_font("normal_font", "RichTextLabel", font())
	t.set_font("bold_font", "RichTextLabel", font())
	# Buttons (scenes/ui/marquee_button.gd draws the trim, or a hero's bulbs, on top): warm
	# lacquer that glows a little on hover and dips into dark mahogany when pressed.
	_blocks(t, BTN.normal, BTN.hover, BTN.pressed, BTN.off)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", bright(GOLD, 0.35))
	t.set_color("font_disabled_color", "Button", DIM.lightened(0.3) if LIGHT else DIM.darkened(0.3))
	t.set_color("font_outline_color", "Button", Color("#0a0608"))
	t.set_constant("outline_size", "Button", 0)
	t.set_color("font_color", "Label", CREAM)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, LINE.darkened(0.5)))
	t.set_stylebox("panel", "Panel", box(PANEL, LINE.darkened(0.5)))
	t.set_color("default_color", "RichTextLabel", CREAM)
	t.set_font_size("normal_font_size", "RichTextLabel", FONT_SMALL)
	t.set_font_size("bold_font_size", "RichTextLabel", FONT_SMALL)
	t.set_stylebox("background", "ProgressBar", box(PANEL_HI.darkened(0.1) if LIGHT else BLACK, LINE.darkened(0.4)))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, GOLD, 0, 0))
	return t


## The menu screens (Casebook, Options, Credits): monochrome, near-black with grey lines, white
## text and gold headings. A screen sets `theme = P.mono_theme()` and draws `P.mono_bg()`
## behind itself; anything the theme doesn't name falls back to the game's own theme.
static var _mono: Theme = null


static func mono_theme() -> Theme:
	if _mono != null:
		return _mono
	var t := Theme.new()
	_blocks(t, BTN.normal, BTN.hover, BTN.pressed, BTN.off)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", MONO_TEXT)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", bright(GOLD))
	t.set_color("font_disabled_color", "Button", MONO_DIM.lightened(0.3) if LIGHT else MONO_DIM.darkened(0.3))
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
	ci.draw_rect(Rect2(-4000, -4000, 8640, 8360), Color(MONO_BG, 1.0 if LIGHT else 0.62))   # (the room turns behind)
	for i in range(6):
		ci.draw_rect(Rect2(-4000, i * 10.0, 8640, 10), Color(1, 1, 1, 0.012 * (6 - i)) if not LIGHT else Color(1, 1, 1, 0.08 * (6 - i) / 6.0))
	for i in range(5):
		var g: float = 8.0 + i * 8.0
		ci.draw_rect(Rect2(-4000, H - g, 8640, g), shade(0.06))


static func label(parent: Node, text: String, size: int = FONT, col = null) -> Label:
	if col == null:
		col = CREAM
	var l := Label.new()
	l.text = text
	if size >= FONT_BIG:
		l.add_theme_font_override("font", title_font())
	if size == FONT:   # small text follows Options > Text size (main re-sizes the group)
		l.add_to_group("label_text")
		size = label_size()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if parent != null:
		parent.add_child(l)
	return l


## How tall a label's text runs at its current size and width (wrapped lines included).
static func label_h(l: Label) -> float:
	var n: int = maxi(1, l.get_line_count())
	return n * l.get_line_height() + (n - 1) * l.get_theme_constant("line_spacing")


## Shrink a label's text, from its normal size down to 8, until it fits `h` (its own height when
## -1). Small labels start from the Text size option's size; others from the size they were made at.
static func fit_label(l: Label, h: float = -1.0) -> void:
	if not l.has_meta("fit_base"):
		l.set_meta("fit_base", l.get_theme_font_size("font_size"))
	var sz: int = label_size() if l.is_in_group("label_text") else int(l.get_meta("fit_base"))
	var room: float = l.size.y if h < 0.0 else h
	l.add_theme_font_size_override("font_size", sz)
	while sz > 8 and label_h(l) > room + 0.5:
		sz -= 1
		l.add_theme_font_size_override("font_size", sz)


static func button(parent: Node, text: String, cb: Callable, size: Vector2 = Vector2(0, 0), font: int = FONT) -> Button:
	var b: Button = load("res://scenes/ui/marquee_button.gd").new()
	b.fit_text = font == FONT   # small button text grows with the text size, as far as the button allows
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", font)
	b.pressed.connect(cb)
	if parent != null:
		parent.add_child(b)
	return b


## The four gold faces of a "go" button (SPIN, NEXT TABLE, NEW RUN): the brightest thing on screen.
static func gold_faces(b: Button) -> void:
	for st in ["normal", "hover", "pressed"]:
		var c = Chunk.make(Color({"normal": "#ffb52e", "hover": "#ffc95c", "pressed": "#e89a1c"}[st]), 4.0, 5, 4, st == "pressed")
		c.shine = 0.55
		b.add_theme_stylebox_override(st, c)
	var o = Chunk.make(BTN.off, 0.0, 5)
	o.shine = 0.0
	b.add_theme_stylebox_override("disabled", o)
	b.add_theme_color_override("font_disabled_color", DIM.darkened(0.25))


## A tab: the open one is a solid gold block, the others plain.
static func tab(b: Button, on: bool) -> void:
	b.set("pulse", false)
	b.set("accent", GOLD)
	for st in ["normal", "hover", "pressed"]:
		if on:
			b.add_theme_stylebox_override(st, Chunk.make(Color("#ffb52e"), 2.0, 3))
		else:
			b.remove_theme_stylebox_override(st)
	for col in ["font_color", "font_hover_color", "font_pressed_color"]:
		if on:
			b.add_theme_color_override(col, K_WOOD_DARK)
		else:
			b.remove_theme_color_override(col)


## Paint a button by what it does: "red" to clear or sell, "blue" to look, "green" to go on.
static func role(b: Button, name: String) -> void:
	var c := Color({"red": "#d63a4c", "blue": "#2f7fe0", "green": "#2fa860", "gold": "#e89a1c"}[name])
	if LIGHT:
		c = c.lightened(0.25)
	b.add_theme_stylebox_override("normal", Chunk.make(c, 2.0, 3))
	b.add_theme_stylebox_override("hover", Chunk.make(c.lightened(0.15), 2.0, 3))
	b.add_theme_stylebox_override("pressed", Chunk.make(c.darkened(0.12), 2.0, 3, 4, true))
	for col in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(col, Color.WHITE)


## The one gold "go" button on a screen (or back to a plain one).
static func gold_button(b: Button, on: bool) -> void:
	b.set("hero", on)
	b.set("marquee", not on)
	if on:
		gold_faces(b)
	else:
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.remove_theme_stylebox_override(st)
	for col in ["font_color", "font_hover_color", "font_pressed_color"]:
		if on:
			b.add_theme_color_override(col, K_WOOD_DARK)
		else:
			b.remove_theme_color_override(col)
	b.queue_redraw()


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
	b.add_theme_color_override("font_pressed_color", bright(GOLD, 0.35))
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
