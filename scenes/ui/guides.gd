extends RefCounted
## The guides: Uncle Wei and Auntie Mei, a married pair of high rollers who've played every wheel
## in the house. He always bets black, she always bets red, they never stop arguing about it, and
## between them one of them wins every spin. Drawn as half-body pixel sprites on a 40x52 grid
## (scaled by `u`), for the coach bubble and their portraits. They breathe, blink, talk (mouths move
## while a line types out) and have moods:
##   smile | talk | wink | point (arm out, towards what's being explained) | surprised | no (palm up)
## `flip` mirrors a sprite, so either can stand on either side and still face the middle.

const WEI := "Uncle Wei"
const MEI := "Auntie Mei"
const BOTH := "Wei & Mei"

## Each guide's look.
const LOOKS := {
	"Uncle Wei": {"skin": "#e3b98a", "skin_d": "#b98b5e", "skin_l": "#f2d0a6", "hair": "#b9b9c0", "hair_l": "#e2e2e8",
		"coat": "#16151c", "coat_l": "#2e2c38", "shirt": "#2a2733", "trim": "#f2c14e", "chip": "#1a1a1a", "tag": "#f2c14e"},
	"Auntie Mei": {"skin": "#ebc39a", "skin_d": "#c0946a", "skin_l": "#f8d8b4", "hair": "#2a1c1a", "hair_l": "#7a6a6a",
		"coat": "#b8323a", "coat_l": "#d8545a", "shirt": "#f4ead5", "trim": "#f4ead5", "chip": "#c0392b", "tag": "#4fbf8f"},
}

const INK := Color("#0c0810")
const EYE_W := Color("#ffffff")
const GOLD := Color("#f2c14e")
const JADE := Color("#4fbf8f")
const PEARL := Color("#f6f1e6")
const LIP := Color("#a8424a")

const W := 40
const H := 52

static var _ci: CanvasItem
static var _o := Vector2.ZERO
static var _u := 1.0
static var _flip := false


static func tag_col(who: String) -> Color:
	return Color(LOOKS.get(who, LOOKS[WEI]).tag)


static func _px(x: float, y: float, w: float, h: float, col: Color) -> void:
	var xx: float = (W - x - w) if _flip else x
	_ci.draw_rect(Rect2(_o + Vector2(xx - W / 2.0, y - H) * _u, Vector2(w, h) * _u), col)


## Draw `who` with the bottom of the grid at `foot`, centred on x.
static func draw(ci: CanvasItem, who: String, foot: Vector2, u: float, mood: String = "smile", t: float = 0.0, talking: bool = false, flip: bool = false) -> void:
	_ci = ci
	_u = u
	_flip = flip
	var L: Dictionary = LOOKS.get(who, LOOKS[WEI])
	var bob: float = round(sin(t * 2.2 + (1.3 if who == MEI else 0.0)) * 0.6)   # breathing, out of step with each other
	_o = (foot + Vector2(0, bob * u)).round()
	if who == MEI:
		_mei_body(L, mood, t)
		_head(L, who, mood, t, talking)
		_mei_hair_front(L)
	else:
		_wei_body(L, mood, t)
		_head(L, who, mood, t, talking)
		_wei_hair_front(L)


# --- Bodies ----------------------------------------------------------------------------------

static func _torso(L: Dictionary) -> void:
	var coat := Color(L.coat)
	_px(5, 28, 30, 24, INK)
	_px(6, 29, 28, 23, coat)
	_px(7, 29, 4, 22, Color(L.coat_l))   # the lit shoulder
	_px(28, 30, 5, 21, coat.darkened(0.3))   # the shaded side
	# The neck.
	_px(17, 23, 6, 5, Color(L.skin_d))
	_px(18, 23, 4, 4, Color(L.skin))


static func _wei_body(L: Dictionary, mood: String, t: float) -> void:
	_torso(L)
	# An open-collared black silk shirt under the jacket, a thin gold chain, gold buttons.
	_px(15, 28, 10, 13, Color(L.shirt))
	_px(17, 28, 6, 2, Color(L.skin))     # the open collar
	_px(16, 30, 8, 1, GOLD)               # the chain
	_px(19, 31, 2, 1, GOLD)
	_px(13, 28, 3, 16, Color(L.coat_l))   # lapels
	_px(24, 28, 3, 16, Color(L.coat).darkened(0.25))
	for y in [43, 48]:
		_px(19, y, 2, 2, GOLD)
	# His left arm (screen left) holds a stack of black chips; a gold watch at the wrist.
	_px(3, 31, 5, 17, INK)
	_px(4, 32, 3, 15, Color(L.coat))
	_px(3, 45, 5, 2, GOLD)                # the watch
	_px(3, 47, 6, 5, Color(L.skin))
	for i in range(3):
		_px(0, 42 - i * 3, 8, 3, INK)
		_px(1, 42 - i * 3, 6, 2, Color("#3a3a46"))
		_px(2, 42 - i * 3, 1, 2, PEARL)
		_px(5, 42 - i * 3, 1, 2, PEARL)
	_arm(L, mood, t)


static func _mei_body(L: Dictionary, mood: String, t: float) -> void:
	_torso(L)
	# A red blazer over a cream blouse, a string of pearls, a gold brooch.
	_px(16, 28, 8, 12, Color(L.shirt))
	_px(14, 28, 3, 15, Color(L.coat_l))
	_px(23, 28, 3, 15, Color(L.coat).darkened(0.25))
	for i in range(5):
		_px(16 + i * 2, 29 + (1 if i in [1, 3] else (2 if i == 2 else 0)), 1, 1, PEARL)
	_px(10, 33, 2, 2, GOLD)               # the brooch
	# Her left arm holds a fan of red chips; a jade bangle at the wrist.
	_px(3, 31, 5, 17, INK)
	_px(4, 32, 3, 15, Color(L.coat))
	_px(3, 45, 5, 2, JADE)
	_px(3, 47, 6, 5, Color(L.skin))
	for i in range(3):
		_px(1 + i * 2, 41 - i, 4, 4, INK)
		_px(2 + i * 2, 42 - i, 2, 2, Color(L.chip))
	_arm(L, mood, t)


## The right arm: at rest, pointing, or a palm held up ("hold it").
static func _arm(L: Dictionary, mood: String, t: float) -> void:
	var coat := Color(L.coat)
	var skin := Color(L.skin)
	match mood:
		"point":
			var w: float = round(sin(t * 6.0) * 0.6)
			_px(32, 30 + w, 7, 5, INK)
			_px(33, 31 + w, 6, 3, coat)
			_px(37, 29 + w, 4, 5, skin)
			_px(39, 30 + w, 3, 2, skin)
		"no":
			var wag: float = round(sin(t * 12.0) * 0.8)
			_px(32, 24, 5, 10, INK)
			_px(33, 25, 3, 9, coat)
			_px(30 + wag, 15, 8, 10, INK)
			_px(31 + wag, 16, 6, 8, skin)
			for fx in [32, 34, 36]:
				_px(fx + wag, 16, 1, 3, Color(L.skin_d))
			_px(30 + wag, 20, 2, 2, skin)
		_:
			_px(32, 31, 5, 19, INK)
			_px(33, 32, 3, 18, coat)
			_px(32, 47, 6, 5, skin)


# --- Heads -----------------------------------------------------------------------------------

static func _head(L: Dictionary, who: String, mood: String, t: float, talking: bool) -> void:
	var skin := Color(L.skin)
	var skin_d := Color(L.skin_d)
	var hair := Color(L.hair)
	if who == MEI:   # her bob sits behind her face
		_px(9, 6, 22, 18, INK)
		_px(10, 7, 20, 17, hair)
	_px(12, 8, 16, 15, INK)
	_px(13, 8, 14, 15, skin)
	_px(13, 9, 3, 11, Color(L.skin_l))   # the lit cheek
	_px(25, 9, 2, 13, skin_d)            # the shaded side
	_px(14, 21, 12, 2, skin_d)           # the jaw
	if who == WEI:   # laugh lines and a touch of grey at the temples
		_px(14, 18, 1, 2, skin_d)
		_px(25, 18, 1, 2, skin_d)
	# Brows.
	var by := 12.0 if mood != "surprised" else 11.0
	var brow: Color = hair.darkened(0.35) if who == WEI else hair
	if mood == "no":
		_px(15, 13, 3, 1, brow)
		_px(22, 13, 3, 1, brow)
		_px(17, 12, 1, 1, brow)
		_px(22, 12, 1, 1, brow)
	else:
		_px(15, by, 3, 1, brow)
		_px(22, by, 3, 1, brow)
	# Eyes: blink every few seconds (out of step with each other); a wink closes the right one.
	var blink: bool = fmod(t + (1.7 if who == MEI else 0.0), 3.7) < 0.12
	_eye(15, 14, blink, mood == "surprised")
	if mood == "wink":
		_px(22, 15, 3, 1, INK)
		_px(21, 14, 1, 1, INK)
	else:
		_eye(22, 14, blink, mood == "surprised")
	if who == MEI:   # her glasses, on a gold chain
		for gx in [14, 21]:
			_px(gx, 13, 5, 1, INK)
			_px(gx, 17, 5, 1, INK)
			_px(gx, 13, 1, 5, INK)
			_px(gx + 4, 13, 1, 5, INK)
		_px(19, 14, 2, 1, INK)
		_px(13, 17, 1, 5, GOLD)
		_px(27, 17, 1, 5, GOLD)
	# The nose.
	_px(20, 16, 1, 3, skin_d)
	# The mouth.
	var lip: Color = LIP if who == MEI else skin_d.darkened(0.35)
	var open: bool = talking and fmod(t * 9.0, 2.0) < 1.0
	if mood == "surprised":
		_px(18, 19, 4, 3, INK)
	elif open:
		_px(17, 19, 6, 2, INK)
		_px(18, 20, 4, 1, Color("#d07070"))
	elif mood == "no":
		_px(17, 20, 6, 1, lip)
	else:   # a grin (his a wide cheeky one)
		var wide: int = 1 if who == WEI else 0
		_px(16 - wide, 19, 1, 1, lip)
		_px(17 - wide, 20, 6 + wide * 2, 1, lip)
		_px(23 + wide, 19, 1, 1, lip)
		if who == WEI:
			_px(18, 21, 4, 1, PEARL)   # teeth
	# Earrings for her: little jade drops.
	if who == MEI:
		_px(11, 18, 1, 2, JADE)
		_px(28, 18, 1, 2, JADE)


static func _eye(x: float, y: float, shut: bool, wide: bool) -> void:
	if shut:
		_px(x, y + 1, 3, 1, INK)
		return
	_px(x, y, 3, 3 if wide else 2, EYE_W)
	_px(x + 1, y, 2, 3 if wide else 2, INK)
	_px(x + 1, y, 1, 1, EYE_W)


static func _wei_hair_front(L: Dictionary) -> void:
	var hair := Color(L.hair)
	var hl := Color(L.hair_l)
	# Short silver hair, neatly side-parted.
	_px(12, 5, 16, 5, INK)
	_px(13, 6, 14, 4, hair)
	_px(13, 6, 5, 2, hl)
	_px(18, 6, 1, 3, hair.darkened(0.3))   # the parting
	_px(12, 9, 2, 6, hair)
	_px(26, 9, 2, 6, hair)


static func _mei_hair_front(L: Dictionary) -> void:
	var hair := Color(L.hair)
	var hl := Color(L.hair_l)
	# A short permed bob: curls along the top and a silver streak.
	_px(11, 5, 18, 5, INK)
	_px(12, 6, 16, 4, hair)
	for cx in [12, 15, 18, 21, 24, 27]:
		_px(cx, 5, 2, 1, hair)
	_px(14, 6, 2, 3, hl)
	_px(12, 9, 2, 8, hair)
	_px(26, 9, 2, 8, hair)
