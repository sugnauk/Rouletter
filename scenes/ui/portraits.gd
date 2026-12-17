extends RefCounted
## The cast list and their framed portraits. Each character is a recipe (CAST): suit, shirt, skin,
## hair and hair style, hat, extras, a backdrop colour and a `face` (warm, sly, stern, bored, grin).
## guides.gd paints every recipe as a full-body sprite like Uncle Wei and Auntie Mei; a portrait
## here is a head-and-shoulders crop of that sprite on a smoky backdrop.
## Unknown speakers fall back to a recipe seeded from their name.

const P := preload("res://scenes/ui/palette.gd")
const Guides := preload("res://scenes/ui/guides.gd")


## suit, shirt, skin index, hair colour, hair style, hat, extras, backdrop, face
const CAST := {
	"Mr. Vance": {"suit": "#14141c", "shirt": "#f4ead5", "skin": 4, "hair": "#9aa0a6", "hair_style": "slick",
		"extras": ["bowtie", "cigar", "lapels"], "bg": "#3b1020", "face": "sly"},
	"Lucky Lou": {"suit": "#6b4426", "shirt": "#d6c38a", "skin": 1, "hair": "#3b2414", "hat": "fedora", "hat_col": "#3d3d4a",
		"extras": ["stubble", "loose_tie", "toothpick", "lapels"], "bg": "#1f2a1f", "face": "grin"},
	"Abe": {"suit": "#5a4a3a", "shirt": "#d9cbb0", "skin": 4, "hair": "#cfcfcf", "hair_style": "bald",
		"extras": ["glasses", "beard", "cardigan"], "bg": "#2b2418", "face": "warm"},
	"Big Sal": {"suit": "#2b2b36", "shirt": "#e9e9e9", "skin": 2, "hair": "#1a1a1a", "hat": "fedora", "hat_col": "#1a1a22",
		"extras": ["scar", "wide", "tie", "lapels"], "bg": "#2a1414", "face": "stern"},
	"Cashier": {"suit": "#e9e3d3", "shirt": "#e9e3d3", "skin": 0, "hair": "#5a3b1e", "hair_style": "short",
		"extras": ["visor", "armband", "bowtie"], "bg": "#1c2a1f", "face": "bored"},
	"Pit Boss": {"suit": "#1c1c28", "shirt": "#f4ead5", "skin": 1, "hair": "#20140c", "hair_style": "slick",
		"extras": ["moustache", "tie", "lapels"], "bg": "#2a1018", "face": "stern"},
	"Loan Shark": {"suit": "#2e5266", "shirt": "#1a1a22", "skin": 2, "hair": "#101010", "hair_style": "slick",
		"extras": ["shades", "chain", "lapels"], "bg": "#10262e", "face": "grin"},
	"Fence": {"suit": "#4a4a3a", "shirt": "#7a7a66", "skin": 1, "hair": "#4a3020", "hat": "cap", "hat_col": "#5a5a48",
		"extras": ["collar", "stubble"], "bg": "#202018", "face": "sly"},
	"Dealer": {"suit": "#141414", "shirt": "#f4ead5", "skin": 3, "hair": "#111111", "hair_style": "short",
		"extras": ["vest", "bowtie"], "bg": "#13241a", "face": "warm"},
	"The Accountant": {"suit": "#4a4f58", "shirt": "#f4ead5", "skin": 4, "hair": "#6b6b6b", "hair_style": "thin",
		"extras": ["glasses", "tie", "lapels"], "bg": "#1c1f26", "face": "bored"},
	"Madame Oro": {"suit": "#1e8a46", "shirt": "#1e8a46", "skin": 0, "hair": "#f2c14e", "hair_style": "big",
		"extras": ["lips", "pearls", "earrings"], "bg": "#0e2a1a", "face": "sly"},
	"Vic \"The Rake\"": {"suit": "#3a2a4a", "shirt": "#d6c38a", "skin": 1, "hair": "#2a1a10", "hat": "fedora", "hat_col": "#2a1a2a",
		"extras": ["pinstripe", "toothpick", "lapels"], "bg": "#1e1426", "face": "sly"},
	"The Inspector": {"suit": "#2c3e50", "shirt": "#f4ead5", "skin": 4, "hair": "#3b2a1a", "hat": "cap", "hat_col": "#1f2d3a",
		"extras": ["badge", "moustache", "lapels"], "bg": "#14202a", "face": "stern"},
	"Velvet": {"suit": "#6a1b9a", "shirt": "#6a1b9a", "skin": 0, "hair": "#101010", "hair_style": "long",
		"extras": ["lips", "earrings", "pearls"], "bg": "#25102e", "face": "sly"},
	"The Duchess": {"suit": "#7b2d4a", "shirt": "#f4ead5", "skin": 4, "hair": "#e8e0d0", "hair_style": "big",
		"extras": ["pearls", "lips", "earrings"], "bg": "#2a1020", "face": "bored"},
	"Miss Tempo": {"suit": "#c0392b", "shirt": "#141414", "skin": 3, "hair": "#141414", "hair_style": "waves",
		"extras": ["lips", "bowtie"], "bg": "#201014", "face": "grin"},
	"The Timekeeper": {"suit": "#3e3424", "shirt": "#d9cbb0", "skin": 4, "hair": "#cfcfcf", "hair_style": "bald",
		"extras": ["glasses", "chain", "moustache"], "bg": "#1e1a12", "face": "stern"},
	"Countess Ilsa": {"suit": "#14141c", "shirt": "#5a1a6a", "skin": 4, "hair": "#e8e8f0", "hair_style": "long",
		"extras": ["lips", "earrings"], "bg": "#140e1e", "face": "sly"},
	"The Auditor": {"suit": "#2f3a2f", "shirt": "#f4ead5", "skin": 4, "hair": "#4a4a4a", "hair_style": "thin",
		"extras": ["glasses", "tie", "badge", "lapels"], "bg": "#141c14", "face": "bored"},
	"Silk Montague": {"suit": "#c9a227", "shirt": "#1a1a22", "skin": 1, "hair": "#2a1a10", "hair_style": "slick",
		"extras": ["moustache", "chain", "bowtie", "lapels"], "bg": "#2a2010", "face": "grin"},
	"Mr. Winter": {"suit": "#d9e2ec", "shirt": "#14141c", "skin": 4, "hair": "#f4f4f8", "hair_style": "short",
		"extras": ["shades", "tie", "lapels"], "bg": "#10202e", "face": "stern"},
	"Mr. Kline": {"suit": "#3d3d3d", "shirt": "#f4ead5", "skin": 4, "hair": "#bdbdbd", "hair_style": "thin",
		"extras": ["glasses", "tie", "lapels"], "bg": "#1f1f1f", "face": "bored"},
	"The Twins": {"suit": "#3a1a2a", "shirt": "#f4ead5", "skin": 0, "hair": "#e8c070", "hair_style": "bob",
		"extras": ["twins", "lips", "pearls"], "bg": "#2a0f1e", "face": "sly", "hair2": "#1a1010"},
	"The Mechanic": {"suit": "#3a4a5a", "shirt": "#3a4a5a", "skin": 2, "hair": "#2a1a10", "hat": "cap", "hat_col": "#8a2a1a",
		"extras": ["grease", "wrench", "collar", "stubble"], "bg": "#1a2026", "face": "grin"},
	"Tailor": {"suit": "#2f5a3a", "shirt": "#f4ead5", "skin": 3, "hair": "#3a2a1a", "hair_style": "short",
		"extras": ["vest", "glasses", "armband"], "bg": "#0e2a1a", "face": "warm"},
	"Ballmaker": {"suit": "#5a3a26", "shirt": "#e9dcc0", "skin": 2, "hair": "#cfcfcf", "hair_style": "thin",
		"extras": ["vest", "armband", "loupe", "moustache"], "bg": "#26180e", "face": "warm"},
	"The Juggler": {"suit": "#1f6a5a", "shirt": "#f4d03f", "skin": 1, "hair": "#7a2a14", "hair_style": "short",
		"extras": ["juggle", "bowtie", "lapels"], "bg": "#0e2420", "face": "grin"},
	"The Collector": {"suit": "#2a2236", "shirt": "#e9e3d3", "skin": 4, "hair": "#e8e8f0", "hair_style": "slick",
		"extras": ["loupe", "pearls", "lapels", "tie"], "bg": "#1a1424", "face": "sly"},
	"The Bookie": {"suit": "#4a3a1a", "shirt": "#e9dcc0", "skin": 1, "hair": "#3a2a14", "hat": "cap", "hat_col": "#2a3a1a",
		"extras": ["moustache", "vest", "armband"], "bg": "#1e1a0c", "face": "sly"},
	"The Sweeper": {"suit": "#1a1a22", "shirt": "#3a3a44", "skin": 3, "hair": "#141414", "hair_style": "slick",
		"extras": ["stubble", "collar", "shades"], "bg": "#0e1014", "face": "stern"},
	"The Cardsharp": {"suit": "#14301e", "shirt": "#f4ead5", "skin": 0, "hair": "#7a1a14", "hair_style": "short",
		"extras": ["bowtie", "lapels", "lips"], "bg": "#0c1e14", "face": "sly"},
	"The Ringmaster": {"suit": "#a01c24", "shirt": "#f4ead5", "skin": 4, "hair": "#3a2a1a", "hat": "top_hat", "hat_col": "#141418",
		"extras": ["moustache", "bowtie", "lapels", "braid"], "bg": "#2a0e10", "face": "grin"},
}

static var _ci: CanvasItem
static var _o := Vector2.ZERO
static var _u := 1.0


static func has(who: String) -> bool:
	return CAST.has(who) or who in [Guides.WEI, Guides.MEI, Guides.BOTH]


## One pixel-grid rectangle (48x48 grid coordinates).
static func _px(x: float, y: float, w: float, h: float, col: Color) -> void:
	var x0 := clampf(x, 0.0, 48.0)
	var y0 := clampf(y, 0.0, 48.0)
	var x1 := clampf(x + w, 0.0, 48.0)
	var y1 := clampf(y + h, 0.0, 48.0)
	if x1 <= x0 or y1 <= y0:
		return
	_ci.draw_rect(Rect2(_o + Vector2(x0, y0) * _u, Vector2(x1 - x0, y1 - y0) * _u), col)


## Is `who` blinking at time `t` (seconds)? A quick blink every few seconds, each face on its own beat.
static func blinking(who: String, t: float) -> bool:
	if t < 0.0:
		return false
	var period: float = 3.2 + float(absi(hash(who)) % 17) / 10.0
	return fmod(t + float(absi(hash(who)) % 100) / 37.0, period) < 0.13


## Is the mouth open at time `t` while talking? (About seven syllables a second.)
static func mouth_open(t: float, talking: bool) -> bool:
	return talking and t >= 0.0 and fmod(t * 7.0, 1.0) < 0.5


## Draw `who` into `r` (any size; square works best). With a time `t` (seconds, >= 0) the face
## lives: it blinks now and then, the mouth moves while `talking`, and `mood` (a line's mood,
## such as surprised or angry) shows on the face. Without one, the still smiling frame.
static func draw(ci: CanvasItem, who: String, r: Rect2, t: float = -1.0, talking: bool = false, mood: String = "smile") -> void:
	var bl: bool = blinking(who, t)
	var op: bool = mouth_open(t, talking)
	if mood in ["", "talk"]:
		mood = "smile"
	_ci = ci
	_o = r.position
	_u = r.size.x / 48.0
	if who == "Narrator":
		ci.draw_rect(r, P.BLACK)
		ci.draw_circle(r.get_center() - Vector2(0, _u * 3), 10 * _u, P.K_GOLD.darkened(0.4), true, -1.0, false)
		ci.draw_circle(r.get_center() - Vector2(0, _u * 3), 6.5 * _u, P.BLACK, true, -1.0, false)
		_px(21, 33, 6, 9, P.K_GOLD.darkened(0.5))
		ci.draw_rect(r, P.K_GOLD, false, 1.0)
		return
	# Everyone else: a head-and-shoulders crop of their full-body sprite (scenes/ui/guides.gd).
	var crop := Rect2(4, 2, 48, 48)
	if who in [Guides.WEI, Guides.MEI, Guides.BOTH]:
		_backdrop(Color("#2a1418") if who == Guides.MEI else Color("#14141c"))
	else:
		_backdrop(Color(Guides.recipe(who).get("bg", "#202028")))
	if who == Guides.BOTH:
		var half := Rect2(r.position, Vector2(r.size.x / 2.0, r.size.y))
		ci.draw_texture_rect_region(Guides.texture(Guides.WEI, mood, blinking(Guides.WEI, t), op), half, Rect2(18, 1, 20, 40))
		ci.draw_texture_rect_region(Guides.texture(Guides.MEI, mood, blinking(Guides.MEI, t), op), Rect2(half.position + Vector2(half.size.x, 0), half.size), Rect2(18, 1, 20, 40))
	elif "twins" in Guides.recipe(who).get("extras", []):
		# Two of them in one frame: the dark-haired one behind and to the right, the fair one in front.
		ci.draw_texture_rect_region(Guides.texture(who, mood, blinking(who + "2", t), op, 1), r, Rect2(Vector2(0, 0), crop.size))
		ci.draw_texture_rect_region(Guides.texture(who, mood, bl, op), r, Rect2(crop.position + Vector2(4, 0), crop.size))
	else:
		ci.draw_texture_rect_region(Guides.texture(who, mood, bl, op), r, crop)
	# A thin gold frame.
	ci.draw_rect(r, P.K_GOLD.darkened(0.1), false, 1.0)


## The backdrop: a smoky vertical gradient, a soft spotlight behind the head and two bokeh dots.
static func _backdrop(bg: Color) -> void:
	for i in range(8):
		_px(0, i * 6, 48, 6, bg.darkened(0.45 - i * 0.04))
	for i in range(4):
		_ci.draw_circle(_o + Vector2(24, 18) * _u, (19 - i * 4) * _u, Color(bg.lightened(0.35), 0.10 + i * 0.05), true, -1.0, false)
	_ci.draw_circle(_o + Vector2(7, 9) * _u, 2.5 * _u, Color(1, 0.8, 0.5, 0.12), true, -1.0, false)
	_ci.draw_circle(_o + Vector2(41, 13) * _u, 3.5 * _u, Color(1, 0.6, 0.7, 0.08), true, -1.0, false)


static func _fallback(who: String) -> Dictionary:
	var h := hash(who)
	var tint := Color.from_hsv(float(h % 360) / 360.0, 0.45, 0.45)
	return {"suit": tint.darkened(0.3).to_html(), "shirt": "#e9e3d3", "skin": h % 5, "hair": tint.darkened(0.6).to_html(),
		"hair_style": ["short", "slick", "thin", "long"][(h >> 4) % 4], "hat": "fedora" if (h >> 3) % 3 == 0 else "",
		"hat_col": tint.darkened(0.6).to_html(), "extras": ["lapels"], "bg": tint.darkened(0.5).to_html(), "face": "stern"}
