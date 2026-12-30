extends RefCounted
## Procedural pixel art: casino chips, item icons, plaques. Everything is drawn with integer
## rects/circles onto any CanvasItem, so it stays crisp at the 640x360 base resolution.

const P := preload("res://scenes/ui/palette.gd")
const ChipArt := preload("res://scenes/ui/chip_art.gd")
const Content := preload("res://core/content.gd")


## A casino chip: rim with edge spots, inner inlay, optional icon or value.
static func chip(ci: CanvasItem, c: Vector2, rad: float, col: Color, kind: String = "", value: int = 0, frozen: bool = false, shadow: bool = true) -> void:
	c = c.round()
	if kind != "" and kind != "bet" and rad >= 4.5 and SPRITES.has(kind) and SPRITES[kind].size() == 12 and col.a >= 0.99:
		_item_chip(ci, c, rad, col, kind, frozen, value, shadow)
		return
	ci.draw_circle(c + Vector2(0, 1), rad, col.darkened(0.55), true, -1.0, false)
	ci.draw_circle(c, rad, col, true, -1.0, false)
	# Edge spots: the stripes every real chip has.
	var spots := 6 if rad >= 5.0 else 4
	for i in range(spots):
		var a := TAU * i / spots + PI / spots
		var p := (c + Vector2(cos(a), sin(a)) * (rad - 1.2)).round()
		var spot: Color = P.K_CREAM if col.get_luminance() < 0.75 else P.RED
		if kind != "" and kind != "bet":   # items have gold edge spots, money has cream ones
			spot = P.K_GOLD if col.get_luminance() < 0.6 else P.K_WOOD_DARK
		ci.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), spot)
	var has_face: bool = kind != "" and kind != "bet" and MINI.has(kind) and rad >= 5.0
	var big: bool = rad >= 9.5   # big chips show their picture at double size
	var inlay: float = rad * (0.74 if big and has_face else 0.66)
	# An item's inlay is dark so its picture reads on any chip colour; a bet's stays light.
	ci.draw_circle(c, inlay, col.darkened(0.6) if has_face else col.darkened(0.18), true, -1.0, false)
	ci.draw_circle(c, inlay, col.lightened(0.35), false, 1.0, false)
	if has_face:
		face(ci, kind, c, 2 if big else 1)
	if frozen:
		ci.draw_line(c - Vector2(rad, rad), c + Vector2(rad, rad), P.K_CYAN, 1.0, false)
		ci.draw_line(c + Vector2(-rad, rad), c + Vector2(rad, -rad), P.K_CYAN, 1.0, false)


## A plain filled circle, from one shared picture: any number of them in a row is a single draw
## call, where draw_circle is one each (a crowded felt has hundreds).
static var _disc: Texture2D


static func disc(ci: CanvasItem, c: Vector2, rad: float, col: Color) -> void:
	if _disc == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for y in range(128):
			var half: float = sqrt(64.0 * 64.0 - pow(y + 0.5 - 64.0, 2.0))
			var x0: int = int(round(64.0 - half))
			img.fill_rect(Rect2i(x0, y, 128 - 2 * x0, 1), Color.WHITE)
		_disc = ImageTexture.create_from_image(img)
	ci.draw_texture_rect(_disc, Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2.0), false, col)


## A betting chip from the hand (inside red, outside blue, wild gold), drawn like a real casino
## chip: a dark outline so it stands off any square (red on red too), a little stack under it for
## bigger bets, the chip colour with six thick cream edge stripes, and a cream centre for the count.
static func bet_chip(ci: CanvasItem, c: Vector2, rad: float, col: Color, stack: int = 1, centre: float = 0.6) -> void:
	c = c.round()
	var under: int = clampi(stack - 1, 0, 2)
	for i in range(under, 0, -1):   # the chips below peek out underneath, a pixel each
		var q := c + Vector2(0, 2 * i)
		disc(ci, q, rad + 1.0, Color(0, 0, 0, 0.75))
		disc(ci, q, rad, col.darkened(0.35))
	disc(ci, c + Vector2(0, 2 * under + 1), rad + 1.0, Color(0, 0, 0, 0.45))
	disc(ci, c, rad + 1.0, Color("#0d0a0c"))   # outline
	disc(ci, c, rad, col)
	# Edge stripes: six short cream bars set into the rim.
	var stripes := 6 if rad >= 6.0 else 4
	var sw: float = maxf(1.0, round(rad * 0.28))
	for i in range(stripes):
		var a := TAU * i / stripes + PI / stripes
		var d := Vector2(cos(a), sin(a))
		ci.draw_line(c + d * (rad * 0.68), c + d * (rad - 0.5), P.K_CREAM, sw, false)
	var inlay: float = bet_inlay(rad, centre)
	disc(ci, c, inlay + 1.0, col.darkened(0.3))
	disc(ci, c, inlay, P.K_CREAM)


## The radius of a betting chip's cream centre.
static func bet_inlay(rad: float, centre: float = 0.6) -> float:
	return maxf(2.0, rad * centre)


## Lettering on a chip's centre (a bet's count, IN / OUT, +1): the biggest size from the
## reading size down to 8 that fits `max_w`, drawn at exactly that size, centred on its real
## height, on whole pixels, with no shadow (dark ink on cream).
static func chip_label(ci: CanvasItem, font: Font, c: Vector2, s: String, max_w: float, col: Color) -> void:
	var sz: int = maxi(P.label_size(), 8)
	while sz > 8 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
		sz -= 1 if sz <= 12 else 2
	var w: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var asc: float = font.get_ascent(sz)
	var h: float = asc + font.get_descent(sz)
	var p := Vector2(round(c.x - w / 2.0), round(c.y - h / 2.0 + asc))
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


## An item chip: its own painted texture (scenes/ui/chip_art.gd), a shadow under it, and the
## live bits on top (a mythic's colour-cycling rim, the frozen cross).
static func _item_chip(ci: CanvasItem, c: Vector2, rad: float, col: Color, kind: String, frozen: bool, level: int = 1, shadow: bool = true) -> void:
	# Painted at whole-pixel sizes up to 12 (a chip popping bigger just stretches the 12).
	var tr: float = clampf(round(rad), 5.0, 12.0)
	var sd: float = ChipArt.side(tr) * rad / tr
	var tex: Texture2D = ChipArt.texture(kind, tr, col, SPRITES[kind], SPRITE_COLOURS, level)
	if shadow:
		disc(ci, c + Vector2(0, 1), rad, Color(0, 0, 0, 0.45))
	ci.draw_texture_rect(tex, Rect2(c - Vector2(sd, sd) / 2.0, Vector2(sd, sd)), false)
	if Content.rarity_of(kind) == "mythic":
		var segs := 12
		for i in range(segs):
			var a0: float = TAU * i / segs
			ci.draw_arc(c, rad - 0.6, a0, a0 + TAU / segs, 3, Color(P.mythic(float(i) / segs), 0.85), 1.2, false)
	if frozen:
		ci.draw_line(c - Vector2(rad, rad), c + Vector2(rad, rad), P.K_CYAN, 1.0, false)
		ci.draw_line(c + Vector2(-rad, rad), c + Vector2(rad, -rad), P.K_CYAN, 1.0, false)


## Denomination colours like a real casino.
static func denom_color(v: int) -> Color:
	if not P.chip_skin.is_empty():   # a chip skin from the Pawn Shop
		var cols: Array = P.chip_skin.cols
		return Color(cols[3 if v >= 25 else (2 if v >= 10 else (1 if v >= 5 else 0))])
	if v >= 25:
		return Color("#2f9e44")
	if v >= 10:
		return Color("#1c7ed6")
	if v >= 5:
		return P.RED
	return P.K_CREAM


## Pixel sprites for items that used to be lettered tiles: 12 rows of 12 characters.
## Colours: see SPRITE_COLOURS ('.' is transparent).
const HdIcons := preload("res://scenes/ui/hd_icons.gd")
const SPRITES := {
	"cash": ["...kkkkkk...", "..kYyyyyyk..", ".kYyykkyyyk.", "kYyykyyyyygk", "kyyyykkyyygk", "kyyyyyykyygk", "kyyyykkyyygk", "kyyyyykyyygk", ".kyyyyyyygk.", "..kgyyyyggk.", "...kkkkkk...", "............"],
	"reroll": ["....kkkk.k..", "..kkwwwwkwk.", ".kwwkkkkwwk.", ".kwk...kwwwk", "kwk.....kkk.", "kwk.........", "kwk.....kwk.", "kwk.....kwk.", ".kwk...kwk..", ".kwwkkkkwk..", "..kkwwwwk...", "....kkkk...."],
	"stack": ["............", "..kkkkkkkk..", ".krrrrrrrrk.", ".kkkkkkkkkk.", ".krwrrwrrwk.", ".kkkkkkkkkk.", ".kwrrwrrwrk.", ".kkkkkkkkkk.", ".krwrrwrrwk.", ".kkkkkkkkkk.", "............", "............"],
	"perm": ["...kkkkkk...", ".kkwyyyywkk.", ".kyyyyyyyyk.", "kwyyOOOOyywk", "kyyOOYYOOyyk", "kyyOYYYYOyyk", "kyyOYYYYOyyk", "kyyOOYYOOyyk", "kwyyOOOOyywk", ".kgyyyyyygk.", ".kkwggggwkk.", "...kkkkkk..."],
	"magnet": [".c........c.", ".kkkk..kkkk.", ".kwwk..kwwk.", ".kwwk..kwwk.", ".krrk..krrk.", ".krrk..krrk.", ".krrk..krrk.", ".krrkkkkrrk.", ".krrrrrrrrk.", ".kRrrrrrrRk.", "..kRRRRRRk..", "...kkkkkk..."],
	"compounding": [".....kk.....", "....kGGk....", "...kGGGGk...", "..kGGGGGGk..", ".kkkGGGGkkk.", "...kGffGk...", "...kGffGk...", "..kkkkkkkk..", ".kyyyyyyyyk.", ".kggggggggk.", ".kyyyyyyyyk.", ".kkkkkkkkkk."],
	"croupier": ["..........kk", ".........kbk", "........kbk.", ".......kbk..", "......kbk...", ".....kbk....", ".kkkkbbkkkk.", ".kDDDDDDDDk.", ".kkkkkkkkkk.", "............", ".rrr.www.yyy", ".RRR.ddd.ggg"],
	"wildcard_zero": ["y..kkkkkk..y", ".kkGGGGGGkk.", ".kGGkkkkGGk.", "kGGkwwwwkGGk", "kGkwwkkwwkGk", "kGkwk..kwkGk", "kGkwk..kwkGk", "kGkwwkkwwkGk", "kGGkwwwwkGGk", ".kGGkkkkGGk.", ".kkGGGGGGkk.", "y..kkkkkk..y"],
	"mint": ["...kkkkkk...", ".kkyyyyyykk.", ".kyyyyOyyyk.", "kyyyyOOOyygk", "kyyyOyOyyygk", "kyyyyOOOyygk", "kyyyyyOyOygk", "kyyyyOOOyygk", "kyyyyyOyyygk", ".kgyyyyyygk.", ".kkggggggkk.", "...kkkkkk..."],
	"respin": ["...kkkkk.k..", "..kcccccvkck", ".kcCkkkkccck", "kcCk...kccck", "kcCk....kkk.", "kcCk........", "kcCk.....kk.", "kcCk....kcCk", ".kcCk..kcCk.", ".kccCkkCcck.", "..kkccccck..", "....kkkkk..."],
	"ledger": [".kkkkkkkkk..", ".kObbbbbbbk.", ".kObwwwwwwk.", ".kObwDDDDwk.", ".kObwwwwwwk.", ".kObwDDDwwk.", ".kObwwwwwwk.", ".kObwDDDDwk.", ".kObwwwwwwk.", ".kObwwwyywk.", ".kObbbbbbbk.", ".kkkkkkkkkk."],
	"collector": ["............", "..kkkkkkkk..", ".kyyyyyyyyk.", ".kggggggggk.", "..kkkkkkkk..", ".kwwwwwwwwk.", ".kddddddddk.", "..kkkkkkkk..", ".krrrrrrrrk.", ".kRRRRRRRRk.", "..kkkkkkkk..", ".....y.y.y.."],
	"bridge": ["............", "............", "....kkkk....", "..kkyyyykk..", ".kyyggggyyk.", "kygk....kgyk", "kwwk....kwwk", "kwwk....kwwk", "kwwk....kwwk", "kwwk.cc.kwwk", "kddkcccckddk", "kkkkkkkkkkkk"],
	"mirror": ["...kkkkkk...", "..kggggggk..", ".kglllllcgk.", ".kglWlllcgk.", ".kgllWllcgk.", ".kglllWlcgk.", ".kgllllWcgk.", ".kglllllcgk.", "..kggggggk..", "....kggk....", "...kggggk...", "..kkkkkkkk.."],
	"porch_light": [".....kk.....", "....kOOk....", "...kOOOOk...", "..kkkkkkkk..", "..kYYyyYYk..", ".YkYyyyyYkY.", "..kYyyyyYk..", "..kYYyyYYk..", "..kkkkkkkk..", "...kOOOOk...", "....kbbk....", "....kbbk...."],
	"black_cat": [".k.......k..", "kkk.....kkk.", "knnk...knnk.", "knnnkkknnnk.", "knynnnnnynk.", "knynnnnnynk.", "knnnnpnnnnk.", ".knnnnnnnk..", "..knnnnnk..k", ".knnnnnnnkkn", ".knnnnnnnnnk", "..kkkkkkkkk."],
	"penny": ["...kkkkkk...", ".kkooooookk.", ".koooOoooook", "kooooOOooobk", "koooOooOoobk", "koooOooooobk", "koooOooOoobk", "kooooOOooobk", "koooooOooobk", ".kbooooooobk", ".kkbbbbbbkk.", "...kkkkkk..."],
	"snowball": ["............", "....kkkk....", "..kkWWWWkk..", ".kWWWWWWllk.", ".kWWWWWlllk.", "kWWWWWWlllck", "kWWWWWlllcck", "kWWWllllccck", ".klllllccck.", ".kcllccccck.", "..kkccccck..", "....kkkk...."],
	"street_light": ["....kkkkk...", "...kDDDDDk..", "..kkkkkkkkk.", "...kYYYYk...", "..YYyyyyYY..", ".YY.kDk..YY.", "....kDk.....", "....kDk.....", "....kDk.....", "....kDk.....", "...kDDDk....", "..kkkkkkk..."],
	"red_herring": ["............", "............", "...kkkkkk..k", "..krrrrrrkkr", ".krwkrrrrrrk", ".krkkrrrrrrk", ".krrrrrrRkrk", "..krRrRrrkkr", "...kkkkkk..k", "............", "............", "............"],
	"jar": ["..kkkkkkkk..", "..kOOOOOOk..", "...kkkkkk...", "..kcccccck..", ".kcWcccccck.", ".kcWcyyycck.", ".kcWyyyyyck.", ".kcyyYyyyck.", ".kcyyyyyyck.", ".kcygyygyck.", ".kCCCCCCCCk.", "..kkkkkkkk.."],
	"hedge": ["..kkk.kkk...", ".kGGGkGGGk..", "kGGfGGGfGGk.", "kGfGGfGGfGkk", "kGGGfGGGGfGk", "kGfGGGfGfGGk", "kfGGfGGGGGfk", ".kGfGGGfGfk.", ".kkkkkkkkkk.", ".kbbObbObbk.", ".kOOOOOOOOk.", ".kkkkkkkkkk."],
	"wheel_spoke": ["...kkkkkk...", "..kwrkknwk..", ".kn.kwwk.rk.", "krk..kk..knk", "kwkk.kk.kkwk", "kkwwkyykwwkk", "kkwwkyykwwkk", "kwkk.kk.kkwk", "knk..kk..krk", ".kr.kwwk.nk.", "..kwnkkrwk..", "...kkkkkk..."],
	"echo": ["............", "..kkk..kkk..", ".kc..k..c.k.", "kc..kc...c.k", "kc.kc.ck.c.k", "kc.kcyyc.c.k", "kc.kcyyc.c.k", "kc.kc.ck.c.k", "kc..kc...c.k", ".kc..k..c.k.", "..kkk..kkk..", "............"],
	"ace": ["kkkkkkkkkk..", "kWnWWWWWWk..", "kWWWWWWWWk..", "kWWWWnWWWk..", "kWWWnnnWWk..", "kWWnnnnnWk..", "kWnnnnnnnk..", "kWnnnnnnnk..", "kWWWWnWWWk..", "kWWWnnnWWk..", "kWWWWWWnWk..", "kkkkkkkkkk.."],
	"tip_jar": ["....kkkk....", "...kwwwwk...", "..kkkkkkkk..", "..kOOOOOOk..", ".kcccccccck.", ".kcWcccccck.", ".kcWccyycck.", ".kcWcyyyyck.", ".kcyyyYyyck.", ".kcygyyygck.", ".kCCCCCCCCk.", "..kkkkkkkk.."],
	"green_thumb": ["......kk....", ".....kGGk...", "..kk.kGfGk..", ".kGGkkGGfk..", ".kGfGGkGk...", "..kGGfkk....", "...kkkbk....", "..kkkkbkkk..", ".kooooooook.", "..kooooook..", "..kobbbbok..", "...kkkkkk..."],
	"signpost": [".....kk.....", ".kkkkkkkkk..", ".kyyyyyyyyk.", ".kyOOOOyyyyk", ".kyyyyyyyyk.", ".kkkkkkkkk..", ".....kbk....", "..kkkkkkkkk.", ".kggggggggk.", "kggOOOOgggk.", ".kggggggggk.", "..kkkbkkkk.."],
	"sentinel": ["....kkkk....", "...kllllk...", "..klDlDllk..", "..kllllllk..", "..kkkkkkkk..", ".kGGGGGGGGk.", "kGGkkGGkkGGk", "kGkwwkkwwkGk", "kGkwkGGkwkGk", "kGGkwwwwkGGk", ".kGGkkkkGGk.", "..kkkkkkkk.."],
	"crown": ["............", "k....k....k.", "kk..kyk..kk.", "kyk.kyk.kyk.", "kyykyyykyyk.", "kyyyyyyyyyk.", "kyyryyBYyyk.", "kyyyyyyyyyk.", "kggggggggk..", "kwkwkwkwkwk.", "kwkwkwkwkwk.", "kkkkkkkkkkk."],
	"kingmaker": ["............", ".y...y...y..", "kyk.kyk.kyk.", "kyykyyykyyk.", "kyyyyyyyyyk.", "kyyYyyyYyyk.", "kyrYyBYyryk.", "kyyyyyyyyyk.", "kgggggggggk.", "kyYyYyYyYyk.", "kgggggggggk.", "kkkkkkkkkkk."],
	"gilded": ["kkkkkkkkkkkk", "kyyyyyyyyyyk", "kyGGGGGGGGyk", "kyGGkkkkGGyk", "kyGGkYYkGGyk", "kyGGGkYkGGyk", "kyGGGkYkGGyk", "kyGGGkYkGGyk", "kyGGkYYYkGyk", "kyGGGGGGGGyk", "kgggggggggk.", "kkkkkkkkkkk."],
	"hot": [".....k......", "....kok.....", "...koork..k.", "..korrok.kok", "..korrrokork", ".korryrrorrk", ".korryyrrrok", "korryYYyrrok", "koryYWWYyrok", "korryYYyyrok", ".korryyyrok.", "..kkkkkkkk.."],
	"link": ["............", "............", ".kkkk..kkkk.", "kccCCk.kccCk", "kck.kkkkk.ck", "kck.kcckk.ck", "kck.kcck.kck", "kck.kkkk.kck", "kcCCk..kCCck", ".kkkk..kkkk.", "............", "............"],
	"double_felt": ["kkkkkkk.....", "kGGGGGk.....", "kGfffGk.....", "kGfffGkkkkkk", "kGfffGkGGGGk", "kGGGGGkGfffk", "kkkkkkkGfffk", ".....kGfffGk", ".....kGGyGGk", ".....kGGGGGk", ".....kkkkkkk", "............"],
	"pinned": ["....kkkk....", "...kvvvvk...", "..kvWvvvVk..", "..kvvvvvVk..", "..kVvvvVVk..", "...kVVVVk...", "....kkkk....", ".....kk.....", ".....kd.....", ".....kd.....", "......d.....", "......d....."],
	"diamond": ["............", "...kkkkkk...", "..kWlcclck..", ".kWllcclcck.", "kkkkkkkkkkkk", ".kcWlcclcck.", "..kcWlclck..", "...kclcck...", "....kcck....", ".....kk.....", "............", "............"],
	"magnetized": ["kkkkkkkkkkkk", "kGGGGGGGGGGk", "kGkkkGGkkkGk", "kGkwkGGkwkGk", "kGkrkGGkrkGk", "kGkrkkkkrkGk", "kGkrrrrrrkGk", "kGGkkkkkkGGk", "kGcGGGGGGcGk", "kGGcGGGGcGGk", "kGGGGGGGGGGk", "kkkkkkkkkkkk"],
	"twin_square": ["kkkkk..kkkkk", "kGGGk..kGGGk", "kGyGk..kGyGk", "kGGGk..kGGGk", "kkkkk..kkkkk", "..c......c..", "...c....c...", "....c..c....", ".....cc.....", "....c..c....", "...c....c...", "..c......c.."],
	"spoke": ["kkkkkkkkkkkk", "kGGGGGGGGGGk", "kGGkkkkkkGGk", "kGkwwkkwwkGk", "kGkwkyykwkGk", "kGkkyyyykkGk", "kGkkyyyykkGk", "kGkwkyykwkGk", "kGkwwkkwwkGk", "kGGkkkkkkGGk", "kGGGGGGGGGGk", "kkkkkkkkkkkk"],
	"gold_trim": ["kkkkkkkkkkkk", "kyYyyyyyyYyk", "kyGGGGGGGGyk", "kyGfffffGGyk", "kyGfGGGfGGyk", "kyGfGGGfGGyk", "kyGfffffGGyk", "kyGGGGGGGGyk", "kyYyyyyyyYyk", "kgggggggggk.", "kkkkkkkkkkk.", "............"],
	"fat_box": ["............", "kkkkkkkkkkkk", "kGGGGGGGGGGk", "kGGkkkkkkGGk", "kGkyyyyyykGk", "kGkggggggkGk", "kGkyyyyyykGk", "kGkggggggkGk", "kGkyyyyyykGk", "kGGkkkkkkGGk", "kGGGGGGGGGGk", "kkkkkkkkkkkk"],
	"repeat_box": ["kkkkkkkkkkkk", "kGGGGGGGGGGk", "kGkkkkkkGGGk", "kGkwwwwwkGGk", "kGkwkkkwwkGk", "kGkwk.kkwkGk", "kGkwk..kwkGk", "kGkwwkkwwkGk", "kGkkwwwwkkGk", "kGGkkkkkkGGk", "kGGGGGGGGGGk", "kkkkkkkkkkkk"],
	"lucky_colour": ["kkkkkkkkkkkk", "krrrrrknnnnk", "krRrrrknnnnk", "krrrrrknnnnk", "krrrrrknnnnk", "kkkkkkkkkkkk", "....kyyk....", "...kyGGyk...", "..kyGyGGyk..", "..kyGGGGyk..", "...kyGGyk...", "....kkkk...."],
	"lamp": ["......Y.....", "....Y.Y.Y...", ".....YYY....", "......y.....", ".....kyk....", "....kgyyk...", ".kkkgyyyykk.", "kyyyyyyyyyyk", "kgyyyyyyyyk.", ".kggggggggk.", "...kkggkk...", "..kkkkkkkk.."],
	"silk": ["kkkkkkkkkkkk", "kpppppppppPk", "kpWpppppppPk", "kppWpppppPPk", "kpppWpppPPPk", "kppppppPPPPk", "kpppppPPPPPk", "kppppPPPPPPk", "kpppPPPPPPPk", "kPPPPPPPPPPk", "kyyyyyyyyyyk", "kkkkkkkkkkkk"],
	"sweet_spot": ["...kkkkkk...", "..krrrrrrk..", ".krrwwwwrrk.", "krrwrrrrwrrk", "krwrrwwrrwrk", "krwrwyywrwrk", "krwrwyywrwrk", "krwrrwwrrwrk", "krrwrrrrwrrk", ".krrwwwwrrk.", "..krrrrrrk..", "...kkkkkk..."],
	"polish": ["......W.....", ".....WYW....", "...kkkWkk...", ".kkrrrrrrkk.", "krrwrrrrwrrk", "krwwYYYYwwrk", "krrwYrrYwrrk", "kRrrwwwwrrRk", ".kRRRRRRRRk.", "..kkkkkkkk..", "...cccccc...", "..cCCCCCCc.."],
	"cornerstone": ["yyk......kyy", "yykkkkkkkkyy", "kkGGGGGGGGkk", ".kGGGGGGGGk.", ".kGGkkkkGGk.", ".kGGkwwkGGk.", ".kGGkwwkGGk.", ".kGGkkkkGGk.", ".kGGGGGGGGk.", "kkGGGGGGGGkk", "yykkkkkkkkyy", "yyk......kyy"],
	"la_partage": ["...kkkkk.d..", ".kkwwwwk....", ".kwwwwwk..d.", "kwwwwwwk....", "kwwwwGGk...d", "kwwwGwGk....", "kwwwGwGk...d", "kwwwwGGk....", "kwwwwwwk..d.", ".kwwwwwk....", ".kkwwwwk.d..", "...kkkkk...."],
	"red_streak": ["............", ".........kk.", "........krk.", "......kkrrk.", ".....krrrRk.", "....kkrrRk..", "...krrrRk...", "..kkrrRk....", ".krrrRk.....", "krrRRk......", "kRRkk.......", "kkk........."],
	"rent_control": [".....kk.....", "....kbbk....", "...kbbbbk...", "..kbbbbbbk..", ".kbbbbbbbbk.", "kkkkkkkkkkkk", ".kwwwwwwwwk.", ".kwkkwwkkwk.", ".kwkkwwkkwk.", ".kwwwOOwwwk.", ".kwwwOOwwwk.", ".kkkkkkkkkk."],
	"thirteen": ["...kkkkkk...", ".kknnnnnnkk.", ".knnnnnnnnk.", "knnynnyyynnk", "knyynnnnynnk", "knnynnyyynnk", "knnynnnnynnk", "knnynnnnynnk", "knyyynyyynnk", ".knnnnnnnnk.", ".kknnnnnnkk.", "...kkkkkk..."],
	"en_prison": ["kkkkkkkkkkkk", "kDkDkDkDkDkk", "kDkDkDkDkDkk", "kDkDkrrkkDkk", "kDkDkrrkkDkk", "kDkDkwwkkDkk", "kDkDkwwkkDkk", "kDkDkDkDkDkk", "kDkDkDkDkDkk", "kDkDkDkDkDkk", "kkkkkkkkkkkk", "............"],
	"hot_hand": ["..k.k.k.....", ".kskskskk...", ".kskskskk...", ".ksksksksk..", ".kssssssksk.", ".kssssssssk.", ".kssssssssk.", "..kssssssk..", "..kssssssk..", "...kkkkkk...", "..korrrrok..", "..kkkkkkkk.."],
	"dealer_signature": ["kkkkkkkkkk..", "kwwwwwwwwk..", "kwwwwwwwwk..", "kwBwwwwwwk..", "kwBBwBwBwk..", "kwBwBBwBBk..", "kwwwwwwBwk..", "kwDDDDDDwk..", "kwwwwwwwwk..", "kkkkkkkkkk.k", "..........kg", ".........kgk"],
	"split_decision": ["kkkkkkkkkkkk", "krrrrkknnnnk", "krRrrkknnnnk", "krrrrkknnnnk", "krrrkyykknnk", "krrrkyyyknnk", "krrrkyyyknnk", "krrrkyykknnk", "krrrrkknnnnk", "krrrrkknnnnk", "kkkkkkkkkkkk", "............"],
	"sevens": ["............", "kkkkkkkkkk..", "kyyyyyyyyk..", "kyYYYYYyyk..", "kkkkkkyyk...", ".....kyyk...", "....kyyk....", "....kyyk....", "...kyyk.....", "...kyyk.....", "...kggk.....", "...kkkk....."],
	"satin_gloves": ["..k.k.k.....", ".kwkwkwk....", ".kwkwkwk.k..", ".kwkwkwkkwk.", ".kwwwwwwkwk.", ".kwwwwwwwwk.", ".kwwwwwwwk..", ".kwwwwwwwk..", "..kwwwwwk...", "..kpppppk...", "..kPPPPPk...", "..kkkkkkk..."],
	"last_call": ["............", "kkkkkkkkkkk.", "kccccccccck.", ".kccccccck..", "..kcrccck...", "...kccck....", "....kck.....", ".....k......", ".....k......", ".....k......", "...kkkkk....", "..kkkkkkk..."],
	"comped": ["...........y", "..........y.", ".kkkkkkkkky.", ".kWccccccck.", ".kcWcccccck.", "..kcccccck..", "..kcccoock..", "...kccook...", "....kcck....", "....kcck....", "...kcccck...", "..kkkkkkkk.."],
	"insurance": [".....kk.....", "...kkBBkk...", "..kBBBBBBk..", ".kBBlBBBBBk.", "kBBlBBBBBBBk", "kkkkkkkkkkkk", ".....kk.....", ".....kk.....", ".....kk.....", ".....kk..k..", ".....kk.kk..", "......kkk..."],
	"high_society": ["....kkkk....", "...knnnnk...", "...knnnnk...", "...knnnnk...", "...knnnnk...", "..kkrrrrkk..", "kkkkkkkkkkkk", ".kkkkkkkkkk.", "............", "..kyk..kyk..", ".kyYyk.kyYk.", "..kyk..kyk.."],
	"black_tie": ["............", "kk........kk", "knkk....kknk", "knnnk..knnnk", "knnnnkknnnnk", "knnnnkknnnnk", "knnnk..knnnk", "knkk....kknk", "kk........kk", "............", "............", "............"],
	"momentum": ["............", "kk...kk...kk", "kck..kck..kc", "kcck.kcck.kc", ".kcck.kcck.k", "..kcck.kcck.", "..kcck.kcck.", ".kcck.kcck.k", "kcck.kcck.kc", "kck..kck..kc", "kk...kk...kk", "............"],
	"deep_pockets": ["............", "..bbbbbbbb..", ".bbbbbbbbbb.", ".bbgggggbbb.", ".bbg...gbbb.", ".bbgyyygbbb.", ".bbgyyygbbb.", ".bbgggggbbb.", ".bbbbbbbbbb.", ".bbbbbbbbbb.", "..bbbbbbbb..", "............"],
	"chip_leader": ["............", "....yyyy....", "...yrrrry...", "...rrrrrr...", "...wwwwww...", "...rrrrrr...", "...wwwwww...", "...rrrrrr...", "...wwwwww...", "...rrrrrr...", "...dddddd...", "............"],
	"whale": ["............", "..........B.", "........BB.B", "..BBBBBBBBB.", ".BBBBBBBBBB.", "BBwkBBBBBBBB", "BBBBBBBBBBB.", "BwwwwwwwwBB.", ".BwwwwwwwB..", "..BBBBBBB...", "............", "............"],
	"full_felt": ["GGGGGGGGGGGG", "GryGryGryGrG", "GGGGGGGGGGGG", "GyrGyrGyrGyG", "GGGGGGGGGGGG", "GryGryGryGrG", "GGGGGGGGGGGG", "GyrGyrGyrGyG", "GGGGGGGGGGGG", "GryGryGryGrG", "GGGGGGGGGGGG", "bbbbbbbbbbbb"],
	"gallery": ["gggggggggggg", "gwwwwgwwwwwg", "gwrrwgwBBBwg", "gwrrwgwBBBwg", "gwwwwgwwwwwg", "gggggggggggg", "gwwwwwgwwwwg", "gwGGGwgwyywg", "gwGGGwgwyywg", "gwwwwwgwwwwg", "gggggggggggg", "............"],
	"shopaholic": ["............", "...b....b...", "...b....b...", "..bbbbbbbb..", "..bppppppb..", "..bpwwwwpb..", "..bppppppb..", "..bpwwwwpb..", "..bppppppb..", "..bbbbbbbb..", "..y......y..", "............"],
	"compound": ["............", "....wwww....", "...wwwwww...", "..wwwwwwww..", "..wwwwwwpw..", "..wwwwwwww..", "...wwwwww...", "b.bwwwwwwb.b", "bbbbbbbbbbbb", ".bobobobobb.", "..bbbbbbbb..", "............"],
	"landslide": ["dd..........", "ddd.........", ".ddd...d....", "..dddd.dd...", "...ddddd....", "....bbbbb.d.", ".....bbbbbdd", "......bbbbb.", ".d.....bbbbb", "dd......bbbb", ".........bbb", "bbbbbbbbbbbb"],
	"jackpot_bell": [".....yy.....", "....yyyy....", "...yyyyyy...", "...ywyyyy...", "..yywyyyyy..", "..yyyyyyyy..", "..yyyyyyyy..", ".yyyyyyyyyy.", "gggggggggggg", ".....rr.....", ".....rr.....", "............"],
	"war_chest": ["............", "..y..y..y...", ".bbbbbbbbbb.", "bbgbbbbbbgbb", "bbgbbbbbbgbb", "gggggyyggggg", "bbgbbyybbgbb", "bbgbbbbbbgbb", "bbgbbbbbbgbb", "bbbbbbbbbbbb", ".k........k.", "............"],
	"fractal": [".....vv.....", "....v..v....", "....vvvv....", "...v....v...", "..vvv..vvv..", "..v.v..v.v..", ".vvvvvvvvvv.", ".v........v.", "vvv......vvv", "v.v.v..v.v.v", "vvvvvvvvvvvv", "............"],
	"hinge": ["............", "..dddd.dddd.", "..dkdd.ddkd.", "..dddd.dddd.", "..dddyydddd.", "..dddyydddd.", "..dddyydddd.", "..dddyydddd.", "..dddd.dddd.", "..dkdd.ddkd.", "..dddd.dddd.", "............"],
	"street_sign": ["............", "GGGGGGGGGGG.", "GwwGwGwwGwG.", "GGGGGGGGGGG.", ".....dd.....", "..BBBBBBBBB.", "..BwBwwBwwB.", "..BBBBBBBBB.", ".....dd.....", ".....dd.....", ".....dd.....", "....dddd...."],
	"corner_post": ["rrrrr..kkkkk", "rrrrr..kkkkk", "rrrrr..kkkkk", "rrrr.oo.kkkk", ".....oo.....", "....oooo....", ".....oo.....", "kkkk.oo.rrrr", "kkkkk..rrrrr", "kkkkk..rrrrr", "kkkkk..rrrrr", "............"],
	"six_shooter": ["....dddd....", "..dddddddd..", ".ddkddddkdd.", ".ddkddddkdd.", "dddddkkddddd", "dkddkkkkddkd", "dkddkkkkddkd", "dddddkkddddd", ".ddkddddkdd.", ".ddkddddkdd.", "..dddddddd..", "....dddd...."],
	"block_captain": ["............", "............", "...BBBBBB...", "..BBBBBBBB..", ".BBBByyBBBB.", ".BBBByyBBBB.", ".BBBBBBBBBB.", "kkkkkkkkkkk.", ".kkkk.......", "............", "............", "............"],
	"landlord": [".....GG.....", "....GGGG....", "...GGGGGG...", "..GGGGGGGG..", ".GGGGGGGGGG.", "..wwwwwwww..", "..wbbwwyww..", "..wbbwyyyw..", "..wwwwwyww..", "..wbbwwwww..", "..wbbwwwww..", "bbbbbbbbbbbb"],
	"packed_house": ["............", ".pp..pp..pp.", ".pp..pp..pp.", "pppppppppppp", "pppppppppppp", "..pp..pp..pp", "..pp..pp..pp", "pppppppppppp", "pppppppppppp", "pp..pp..pp..", "pp..pp..pp..", "............"],
	"tall_stack": ["............", "........y...", "..B.....B...", ".BBB...BBB..", ".BwB...BwB.B", ".BBB.B.BBBBB", ".BwBBBBBwBwB", "BBBBBwBBBBBB", "BwBBBBBBwBBB", "BBBBwBBBBBwB", "BBBBBBBBBBBB", "kkkkkkkkkkkk"],
	"doorbell": ["............", "..bbbbbbbb..", "..bggggggb..", "..bgbbbbgb..", "..bgbbbbgb..", "..bgbbbbgb..", "..bgbbbybb..", "..bgbbbbgb..", "..bgbbbbgb..", "..bgbbbbgb..", "..bbbbbbbb..", "dddddddddddd"],
	"night_owl": ["........w.w.", "........www.", "........wyw.", "........www.", "..bbbbbb.w..", "..bbbbbb.w..", "...bbbb.www.", "....dd......", "....dd......", "...dddd.....", "...d..d.....", "..dd..dd...."],
	"spare_key": ["...GGGGG....", "..GG...GG...", "..G.....G...", "..G.....G...", "..G.....G...", "..GG...GG...", "...GGGGG....", "............", "yy..........", "yyyyyyyyyy..", "yy......y.y.", "............"],
	"fuse": ["............", ".pp.p...r.rr", "ppppp...rrrr", ".ppppp.rrrrr", "pppp.p.r.rrr", ".pppp...rrr.", "..pp.....rr.", "...b.....b..", "...b.....b..", "...b.....b..", "...b.....b..", "............"],
	"perk_comp_card": ["............", "wwwwwwwwwwww", "wGGGGGGGGGGw", "wGyyGGGGGGGw", "wGyyGGGGGGGw", "wGGGGGGGGGGw", "wGGGGGyyyyGw", "wGGGGGGGGGGw", "wwwwwwwwwwww", "............", "............", "............"],
	"perk_house_credit": ["..wwwwwwww..", "..wkkkkkkw..", "..wwwwwwww..", "..wkkkkkww..", "..wwwwwwww..", "..wkkkwwww..", "..wwwwwwww..", "..wwwwwyyw..", "..wwwwyrry..", "..wwwwwyyw..", "..wwwwwwww..", "............"],
	"perk_wild_card": ["..kkkkkkkk..", ".kwwwwwwwwk.", ".kwvvwwvvwk.", ".kwvVvvVvwk.", ".kwwvVVvwwk.", ".kwwwvvwwwk.", ".kwwvVVvwwk.", ".kwvVvvVvwk.", ".kwvvwwvvwk.", ".kwwwwwwwwk.", "..kkkkkkkk..", "............"],
	"perk_vip_rack": ["............", "..r.r.B.B.w.", "..r.r.B.B.w.", "..r.r.B.B.w.", "bbbbbbbbbbbb", "byyyyyyyyyyb", "bykykyyykkyb", "byyyyyyyyyyb", "bbbbbbbbbbbb", "............", "............", "............"],
	"perk_patience": ["gggggggggggg", ".wwwwwwwwww.", "..wyyyyyyw..", "...wyyyyw...", "....wyyw....", ".....yy.....", ".....ww.....", "....w..w....", "...w.yy.w...", "..wyyyyyyw..", ".wwwwwwwwww.", "gggggggggggg"],
	"perk_loyalty_card": ["............", "pppppppppppp", "pkpkpkpkpppp", "pppppppppppp", "pwwwwwwwwwwp", "pwkkkkkkkkwp", "pwwwwwwwwwwp", "pppppppppppp", "............", "............", "............", "............"],
	"perk_high_roller_pass": ["...v....v...", "....v..v....", ".....vv.....", "....wwww....", "..yyyyyyyy..", "..ywwwwwwy..", "..ywkkkkwy..", "..ywwwwwwy..", "..ywkkwwwy..", "..ywwwwwwy..", "..yyyyyyyy..", "............"],
	"perk_night_cap": ["............", "..w......w..", "..w......w..", "..w......w..", "..woooooow..", "..woooooow..", "...woooow...", "....wwww....", ".....ww.....", ".....ww.....", "...wwwwww...", "............"],
	"perk_back_room": ["rrrrrrrrrrrr", "r..........r", "r.bbbbyyyy.r", "r.bbbbyyyy.r", "r.bbbbyyyy.r", "r.bbbbyyyy.r", "r.bbybyyyy.r", "r.bbbbyyyy.r", "r.bbbbyyyy.r", "r.bbbbyyyy.r", "r.bbbbyyyy.r", "yyyyyyyyyyyy"],
	"tower": ["....rrrr....", "....wwww....", "....BBBB....", "....rrrr....", "....wwww....", "....BBBB....", "....rrrr....", "....wwww....", "....BBBB....", "....rrrr....", "...dddddd...", "............"],
	"lightning_rod": [".......yy...", "......yy....", ".....yy.....", "....yyyyy...", ".......yy...", "......yy....", ".....yw.....", "....yy......", "...yy.......", "..yy........", "..y.........", "............"],
	"gravity_well": ["....vvvv....", "..vv....vv..", ".v..BBBB..v.", ".v.B....B.v.", "v.B..kk..B.v", "v.B.kkkk.B.v", "v.B.kkkk.B.v", "v.B..kk..B.v", ".v.B....B.v.", ".v..BBBB..v.", "..vv....vv..", "....vvvv...."],
	"philosophers_stone": ["............", "....rrrr....", "...rpwrrr...", "..rprrrrrr..", "..rrrrrrrr..", "..rrrrrrrr..", "...rrrrrr...", "....rrrr....", ".....rr.....", "..gggggggg..", "..gyyyyyyg..", "............"],
	"hall_of_mirrors": ["gggg....gggg", "gccg....gccg", "gwcg....gcwg", "gcwg....gwcg", "gccg....gccg", "gccg.yy.gccg", "gccg....gccg", "gccg....gccg", "gccg....gccg", "gggg....gggg", ".g........g.", "gggg....gggg"],
	"doppelganger": ["..ww....dd..", ".wwww..dddd.", ".wwww..dddd.", "..ww....dd..", ".wwww..dddd.", "wwwwwwdddddd", "wwwwwwdddddd", "wwwwwwdddddd", ".ww.ww.dd.dd", ".ww.ww.dd.dd", ".ww.ww.dd.dd", "............"],
	"grand_collection": ["kkkkkkkkkkkk", "kbbbbbbbbbbk", "kblllllllllk", "kbyYkrRkcCbk", "kblllllllllk", "kbbbbbbbbbbk", "kblllllllllk", "kbvVkyYkGGbk", "kblllllllllk", "kbbbbbbbbbbk", "kOOOOOOOOOOk", "kk........kk"],
	"open_house": [".....rr.....", "....rrrr....", "...rrrrrr...", "..rrrrrrrr..", ".rrrrrrrrrr.", "..bbbbbbbb..", "..bwwbbyyb..", "..bwwbbyyb..", "..bbbbbyyb..", "..bbbbbyyb..", "..bbbbbyyb..", "yyyyyyyyyyyy"],
	"ivory_tower": [".....ww.....", "....wwww....", "....wkkw....", "....wwww....", "...wwwwww...", "...wwkkww...", "...wwwwww...", "...wwkkww...", "..wwwwwwww..", "..wwwkkwww..", "..wwwwwwww..", "dddddddddddd"],
	"standing_ovation": ["............", ".y...y...y..", "yyy.yyy.yyy.", ".y...y...y..", "............", "..pp.pp.pp..", ".pppppppppp.", ".pppppppppp.", "..pppppppp..", "..pp.pp.pp..", "..pp.pp.pp..", "............"],
	"house_odds": ["............", "GGGGGGGGGGGG", "GwwGGyyGGwwG", "GwwGGyyGGwwG", "GGGGGGGGGGGG", "GrrGGkkGGrrG", "GrrGGkkGGrrG", "GGGGGGGGGGGG", "....yyyy....", "...y....y...", "...y.yy.y...", "....yyyy...."],
	"odds_maker": ["............", "..yyyyyyyy..", ".yykkkkkkyy.", ".yk.rrrr.ky.", ".yk.r..r.ky.", ".yk.rrrr.ky.", ".yk.r..r.ky.", ".yk.r..r.ky.", ".yykkkkkkyy.", "..yyyyyyyy..", "....G..G....", "...GGGGGG..."],
	"keystone": ["....yyyy....", "...yggggy...", "..yggggggy..", "..ywwwwwwy..", "..yggggggy..", "..ywwwwwwy..", "..yggggggy..", "..ywwwwwwy..", "..yggggggy..", "..yyyyyyyy..", "............", "............"],
	"wind_up": ["..kkk..kkk..", ".kdlldkdlldk", ".kldDdkdDdlk", ".kdlldkdlldk", "..kkkdddkkk.", ".....kdk....", ".....kdk....", "....kdddk...", ".....kdk....", "....kdddk...", ".....kyk....", "......k....."],
	"high_rise": [".....kk.....", "....kyyk....", "....kddk....", "...kdddDk...", "...kdydDk...", "...kdddDk...", "..kddydyDk..", "..kdddddDk..", "..kdydydDk..", "..kdddddDk..", "..kdyddyDk..", "kkkkkkkkkkkk"],
	"encore": ["............", "..y......y..", "...y....y...", "....yyyy....", "...yGGGGy...", "..yGwwwwGy..", "..yGwwwwGy..", "...yGGGGy...", "....yyyy....", "...y....y...", "..y......y..", "............"],
	"second_wind": ["............", "..cccc......", ".c....c.....", "......c.....", "..ccccc.....", "...........c", "..cccccccccc", "...........c", "..cccccc....", ".c......c...", "..cccccc....", "............"],
	"even_stevens": ["....kkkk....", "..kkrrkkkk..", ".krrrrkkkkk.", ".krrrrkkkkk.", "krrrrrkkkkkk", "krrrrrkwkkkk", "krrrrwkkkkkk", "krrrrrkkkkkk", ".krrrrkkkkk.", ".krrrrkkkkk.", "..kkrrkkkk..", "....kkkk...."],
	"box_office": ["............", "yyyyyyyyyyyy", "yggggggggggy", "yg.kk.kk..gy", ".ygkk.kk.gy.", "..ygggggggy.", "..ygggggggy.", ".yg.yyyy.gy.", "yg..yyyy..gy", "yggggggggggy", "yyyyyyyyyyyy", "............"],
	"coin_purse": ["....bbbb....", "...b....b...", "..bbbbbbbb..", ".bbbbbbbbbb.", ".bbbyyyybbb.", "bbbyykkyybbb", "bbbyykyyybbb", "bbbyykkyybbb", "bbbbyyyybbbb", ".bbbbbbbbbb.", "..bbbbbbbb..", "............"],
	"streak_rider": ["............", "rr..kk..rr..", ".rr..kk..rr.", "..rr..kk..rr", "...rr..kk..r", "....rr..kk..", "....rr..kk..", "...rr..kk..r", "..rr..kk..rr", ".rr..kk..rr.", "rr..kk..rr..", "............"],
	"sals_whistle": ["............", "............", ".......dd...", "..ddddddwd..", ".dwwwwwwwd..", "dwwwwwwwwd..", "dwwkkwwwwd..", "dwwkkwwwwd..", ".dwwwwwwd...", "..dddddd....", "...r........", "..r........."],
	"oros_coin": ["....GGGG....", "..GGyyyyGG..", ".GyyGGGGyyG.", ".GyG....GyG.", "GyG..GG..GyG", "GyG.G..G.GyG", "GyG.G..G.GyG", "GyG..GG..GyG", ".GyG....GyG.", ".GyyGGGGyyG.", "..GGyyyyGG..", "....GGGG...."],
	"accountants_book": ["............", ".bbbbbbbbbb.", ".bwwwwwwwwkb", ".bwkkkkkkwkb", ".bwwwwwwwwkb", ".bwkkkkwwwkb", ".bwwwwwwwwkb", ".bwkkkkkkwkb", ".bwwwwwwyywb", ".bwwwwwwyywb", ".bbbbbbbbbbb", "............"],
	"velvet_rope": ["............", ".y........y.", "yyy......yyy", ".y........y.", ".yvv....vvy.", ".y.vvvvvv.y.", ".y........y.", ".y........y.", ".y........y.", ".y........y.", "yyy......yyy", "yyy......yyy"],
	"klines_watch": ["....dddd....", "...d....d...", "..dddddddd..", ".dkkkkkkkkd.", "dkkkwwwwkkkd", "dkkwwkwwwkkd", "dkkwwkkkwkkd", "dkkwwwwwwkkd", "dkkkwwwwkkkd", ".dkkkkkkkkd.", "..dddddddd..", "............"],
	"conductor": ["..........w.", ".........w..", "........w...", ".......w....", "......w.....", "..gg.w......", ".gyygg......", ".gyyyg......", ".gyyyg......", "..ggg.......", ".....rr.....", "....rrrr...."],
	"relay": ["............", ".cc.........", "cccc........", ".cc..c......", ".....cc.....", "cccccccc....", ".....cc.....", ".....c..cc..", ".......cccc.", "........cc..", "............", "............"],
	"spotlight": ["..kkkk......", ".kddddk.....", ".kdwwdk.....", "..kkkky.....", "......yy....", ".....yyyy...", "....yyyyyy..", "...yyyyyyyy.", "..yyyyyyyyyy", "..wwwwwwwwww", "..gggggggggg", "............"],
	"crescendo": ["..........v.", ".........vv.", "........vvv.", ".......vvvv.", "......vvvvv.", ".....vvvvvv.", "....vvvvvvv.", "...vvvvvvvv.", "..vvvvvvvvv.", ".vvvvvvvvvv.", "............", "w.w.w.w.w.w."],
	"block_party": ["..r..y..B...", ".rrr.yy.BB..", "..r..y..B...", "..k..k..k...", "..k..k..k...", "............", "gggggggggggg", "gwgwgwgwgwgw", "gggggggggggg", "............", "oooooooooooo", "............"],
	"true_colours": ["............", ".rrrrr.kkkk.", ".rrrrr.kkkk.", ".rrrrr.kkkk.", ".rrrrr.kkkk.", "............", "..rrrrrrrr..", "..rwwwwwwr..", "..rrrrrrrr..", "...r....r...", "...r....r...", "............"],
	"amplifier": ["kkkkkkkkkkkk", "kddddddddddk", "kd.kkkk...dk", "kd.kwwk.y.dk", "kd.kwwk..ydk", "kd.kkkk.y.dk", "kd........dk", "kdGGGGGGGGdk", "kd.G.G.G..dk", "kddddddddddk", "kkkkkkkkkkkk", "..k......k.."],
	"crowd_pleaser": ["............", ".w..w..w..w.", "www.www.www.", ".w..w..w..w.", "............", ".y.y.y.y.y.y", "............", "rrrrrrrrrrrr", "r..........r", "r.yyyyyyyy.r", "r..........r", "rrrrrrrrrrrr"],
	"purist": ["....wwww....", "..wwwwwwww..", ".wwkkkkkkww.", ".wwk....kww.", "wwk..rr..kww", "wwk.rrrr.kww", "wwk.rrrr.kww", "wwk..rr..kww", ".wwk....kww.", ".wwkkkkkkww.", "..wwwwwwww..", "....wwww...."],
	"high_stakes": ["............", "....rrrr....", "...rwrrwr...", "....rrrr....", "...bbbbbb...", "..bwbbbbwb..", "...bbbbbb...", "..gggggggg..", ".gywggggwyg.", "..gggggggg..", ".rrrrrrrrrr.", "............"],
	"odd_fellow": ["............", ".kkkkkkkkkk.", ".kwwwwwwwwk.", ".kwkkwwwwwk.", ".kwkkwwwwwk.", ".kwwwwkkwwk.", ".kwwwwkkwwk.", ".kwwwwwwkkk.", ".kwwwwwwkkk.", ".kwwwwwwwwk.", ".kkkkkkkkkk.", "............"],
	"even_keel": ["......k.....", "......kw....", "......kww...", "......kwww..", "......kwwww.", "......kwwwww", "......k.....", "bbbbbbbbbbbb", ".bbbbbbbbbb.", "..bbbbbbbb..", ".BBB.BBB.BBB", "BBBBBBBBBBBB"],
	"low_roller": ["....GGGG....", "....GGGG....", "....GGGG....", "....GGGG....", ".GGGGGGGGGG.", "..GGGGGGGG..", "...GGGGGG...", "....GGGG....", ".....GG.....", "............", "wwwwwwwwwwww", "dddddddddddd"],
	"penthouse": ["....yyyy....", "...kyyyyk...", "...kkkkkk...", "..kddddddk..", "..kdydydyk..", "..kddddddk..", "..kdydydyk..", "..kddddddk..", "..kdydydyk..", "..kddddddk..", "..kddkkddk..", "..kkkkkkkk.."],
	"dozen_watch": [".....gg.....", "....g..g....", "...gggggg...", "..gwwwwwwg..", ".gwwwkwwwwg.", ".gwwwkwwwwg.", ".gwwwkkkwwg.", ".gwwwwwwwwg.", ".gwwwwwwwwg.", "..gwwwwwwg..", "...gggggg...", "............"],
	"pillar": ["wwwwwwwwwwww", ".dddddddddd.", "..wwwwwwww..", "..wdwwdwwd..", "..wdwwdwwd..", "..wdwwdwwd..", "..wdwwdwwd..", "..wdwwdwwd..", "..wdwwdwwd..", "..wwwwwwww..", ".dddddddddd.", "wwwwwwwwwwww"],
	"piggy_bank": [".....kk.....", "...pppppp...", "..pppppppppp", ".pppkppppppp", "pppppppppppo", "pppppppppppo", ".ppppppppppp", "..pppppppp..", "..pp....pp..", "..pp....pp..", "............", "............"],
	"clover": ["...GG..GG...", "..GGGGGGGG..", "..GGGGGGGG..", "...GGGGGG...", ".GG..GG..GG.", "GGGGGGGGGGGG", "GGGGGGGGGGGG", ".GG..GG..GG.", "...GGGGGG...", ".....bb.....", "....bb......", "...bb......."],
	"prime_time": ["...k....k...", "....k..k....", ".....kk.....", "kkkkkkkkkkkk", "kccccccccdkk", "kcwcccccckrk", "kcccccccckkk", "kccccccccdkk", "kccccccccdkk", "kkkkkkkkkkkk", ".kk......kk.", "............"],
	"square_deal": ["cccccccccccc", "c..........c", "c.........Gc", "c........GGc", "c.......GG.c", "cG.....GG..c", "cGG...GG...c", "c.GG.GG....c", "c..GGG.....c", "c...G......c", "c..........c", "cccccccccccc"],
	"teen_idol": ["....dddd....", "...dwdwdd...", "...ddwdwd...", "...dwdwdd...", "....dddd....", ".....kk.....", ".....pp.....", ".....pp.....", ".....pp.....", ".....pp.....", "....kkkk....", "............"],
	"fibonacci": ["...vvvvvv...", "..v......v..", ".v..vvvv..v.", "v..v....v..v", "v.v..vv..v.v", "v.v.v..v.v.v", "v.v.v.v..v.v", "v.v..v..v..v", "v..v...v...v", ".v..vvv...v.", "..v......v..", "...vvvvvv..."],
	"nickel": ["....dddd....", "..dddddddd..", ".ddwwwwwwdd.", ".dwwkkkkwwd.", "ddwwkwwwwwdd", "ddwwkkkwwwdd", "ddwwwwwkwwdd", "ddwwwwwkwwdd", ".dwwkkkwwwd.", ".ddwwwwwwdd.", "..dddddddd..", "....dddd...."],
	"seventh_heaven": ["...yyyyyy...", "..y......y..", "...yyyyyy...", "............", "...kkkkkk...", ".......kk...", "......kk....", "..www.kkwww.", ".wwwwkkwwwww", "wwwwwkkwwwww", "wwwwwwwwwwww", ".wwwwwwwwww."],
	"last_digit": [".kkkkkkkkkk.", ".kccccccccck", ".kcckkkccck.", ".kcccckccck.", ".kccccccccck", ".kkkkkkkkkk.", ".kwkwkwkwkk.", ".kkkkkkkkkk.", ".kwkwkwkwkk.", ".kkkkkkkkkk.", ".kwkwkwkyyk.", ".kkkkkkkkkk."],
	"far_side": ["....bbbb....", "..bbrrkrbb..", ".bkr....rkb.", ".br......rb.", "br...gg...rb", "bk..gwwg..kb", "br..gwwg..rb", "br...gg...kb", ".bk......rb.", ".brk....krb.", "..bbrrkrbb..", "....bbbb...."],
	"seedling": ["............", "...GG..GG...", "..GGGG.GGGG.", "..GGGGGGGG..", "...GGGGGG...", ".....GG.....", ".....GG.....", ".....GG.....", "...bbbbbb...", "..bbbbbbbb..", "..bbbbbbbb..", "...bbbbbb..."],
	"golden_goose": ["....yyyy....", "...yyyyyy...", "..yyyywyyy..", "..yyywwyyy..", ".yyyyywyyyy.", ".yyyyyyyyyy.", ".yyyyyyyyyy.", ".gyyyyyyyyg.", "..gyyyyyyg..", "..ggyyyygg..", "...gggggg...", "............"],
	"heart_of_gold": ["............", ".ggg....ggg.", "gyyyg..gyyyg", "gywyyggyyyyg", "gywyyyyyyyyg", "gyyyyyyyyyyg", ".gyyyyyyyyg.", "..gyyyyyyg..", "...gyyyyg...", "....gyyg....", ".....gg.....", "............"],
	"zero_tolerance": ["...GGGGGG...", "..GG....GG..", ".GG......GG.", ".G....rr..G.", "GG...rr...GG", "GG..rr....GG", "GG.rr.....GG", "G.rr.......G", ".rr......GG.", "rr......GG..", "..GGGGGGG...", "............"],
	"bankroll": ["............", "..GGGGGGGG..", ".GwwwwwwwwG.", "GGGGGGGGGGGG", "GGGGrrrGGGGG", "GGGGrrrGGGGG", "GGGGGGGGGGGG", ".GwwwwwwwwG.", "..GGGGGGGG..", "............", "............", "............"],
	"compound_interest": ["...........y", "..........yy", ".........y.y", "..........y.", ".........G..", ".......G.G..", ".....G.G.G..", ".....G.G.G..", "...G.G.G.G..", ".G.G.G.G.G..", ".G.G.G.G.G..", "dddddddddddd"],
	"double_down": ["..rrrrrrrr..", ".rrwrrrrwrr.", ".rrrwwwwrrr.", "..rrrrrrrr..", "..wwwwwwww..", "..rrrrrrrr..", ".rrwrrrrwrr.", ".rrrwwwwrrr.", "..rrrrrrrr..", "..wwwwwwww..", "............", "............"],
	"corner_office": ["GGGGG.GGGGG.", "GwwwG.GwwwG.", "GwwwG.GwwwG.", "GwwwG.GwwwG.", "GGGGGyGGGGG.", ".....yy.....", "GGGGGyGGGGG.", "GwwwG.GwwwG.", "GwwwG.GwwwG.", "GwwwG.GwwwG.", "GGGGG.GGGGG.", "............"],
	"big_spender": ["....bbbb....", ".....bb.....", "....bbbb....", "...bbbbbb...", "..bbbyybbb..", ".bbbyybbbbb.", ".bbbbyybbbb.", ".bbbbbyybbb.", ".bbbbyybbbb.", "..bbbbbbbb..", "...bbbbbb...", "............"],
	"soft_touch": ["....kk......", "...kWwk.....", "...kWwk.....", "...kWwk.....", "...kWwkkk...", "...kWwkwwkk.", ".kkkWwkwwkwk", "kwwkWwwwwwwk", "kwwwwwwwwwwk", ".kwwwwwwwwk.", "..kyyyyyyk..", "..kkkkkkkk.."],
	"thumb_on_the_rail": ["............", "....kkk.....", "...koook....", "...koOok....", "...koookkk..", "..kooooooOk.", "..kooooooOk.", "..kkoooookk.", "kkkkkkkkkkkk", "kyyyyyyyyyyk", "kgggggggggk.", "kkkkkkkkkkkk"],
	"cool_head": ["...kkkkkk...", "..kcccccck..", ".kkkkkkkkkk.", "..kwwwwwwk..", "..kkkwkkkk..", "..kckwkckk..", "..kwwwwwwk..", "..kwwwwwwk..", "..kwwkkwwk..", "...kwwwwk...", "....kkkk....", ".c..c...c..c"],
	"patron": ["..kkkkkkkk..", "..knnnnnnk..", "..knNnnnnk..", "..knNnnnnk..", "..knnnnnnk..", "..kyyyyyyk..", "kkkkkkkkkkkk", "knnnnnnnnnnk", "kkkkkkkkkkkk", "....kcck....", "...kcCkck...", "....kkk....."],
	"late_bloomer": ["....pppp....", "...pppppp...", "..ppyyyypp..", "..ppyyyypp..", "...pppppp...", "....pppp....", ".....GG.....", "..GG.GG.....", "...GGGG.....", ".....GG.....", ".....GG.....", "....bbbb...."],
	"veterans": ["..rr....rr..", "...rr..rr...", "....rrrr....", ".....rr.....", "....gggg....", "...gyyyyg...", "..gyyyyyyg..", "..gyywwyyg..", "..gyyyyyyg..", "...gyyyyg...", "....gggg....", "............"],
	"outside_connection": ["............", "..gggg......", ".g....g.....", ".g..gggggg..", ".g..g.g...g.", "..gggg.g..g.", ".......g..g.", ".......gggg.", "............", "............", "............", "............"],
	"inside_track": ["rrrrrrrrrrrr", "r..........r", "r.wwwwwwww.r", "r.w......w.r", "r.w.cccc.w.r", "r.w.cccc.w.r", "r.w.cccc.w.r", "r.w......w.r", "r.wwwwwwww.r", "r..........r", "rrrrrrrrrrrr", "............"],
	"colour_coded": ["....rrkk....", "..rrrrkkkk..", ".rrrrrkkkkk.", ".rrrrrkkkkk.", "rrrrrrkkkkkk", "rrrrrrkkkkkk", "rrrrrrkkkkkk", "rrrrrrkkkkkk", ".rrrrrkkkkk.", ".rrrrrkkkkk.", "..rrrrkkkk..", "....rrkk...."],
	"rainy_day": [".....c......", "...BBBBBB...", "..BBBBBBBB..", ".BBBBBBBBBB.", "BBBBBBBBBBBB", ".c...dd..c..", ".....dd.....", ".c...dd..c..", ".....dd.....", ".....dd.....", "...d.dd.....", "....dd......"],
}
const SPRITE_COLOURS := {"k": "#1a1410", "w": "#f4ead5", "g": "#b8862b", "y": "#f2c14e", "r": "#c0392b",
	"G": "#3fae5a", "c": "#5fd3d3", "v": "#b07ad9", "b": "#7a4e2a", "d": "#8a8a8a", "p": "#f4a3c0",
	"o": "#e9894a", "B": "#3f6fd1",
	"W": "#ffffff", "Y": "#fff2b0", "R": "#7d2418", "f": "#1f6b36", "C": "#2f8f9a", "V": "#6b3f99",
	"O": "#4e3018", "D": "#4a4a4a", "l": "#c9d6e3", "P": "#c0507a", "N": "#24366e", "s": "#e0b088", "n": "#2a2238"}

## 5x5 felt-size pictures: the face of every chip and the badge of every felt upgrade, so each
## placed item reads at a glance (a smaller echo of its 12x12 icon). Colours: SPRITE_COLOURS.
const MINI := {
	"deep_pockets": ["bbbbb", "bgggb", "bgygb", "bgggb", "bbbbb"],
	"chip_leader": [".yyy.", ".rrr.", ".www.", ".rrr.", ".ddd."],
	"whale": ["...B.", "BBBB.", "BwBBB", "Bwwww", ".BBB."],
	"full_felt": ["GGGGG", "GrGyG", "GGGGG", "GyGrG", "GGGGG"],
	"gallery": ["ggggg", "grgBg", "ggggg", "gGgyg", "ggggg"],
	"shopaholic": [".b.b.", "bbbbb", "bpwpb", "bpppb", "y...y"],
	"lightning_rod": ["..yy.", ".yy..", "yyyy.", "..yy.", ".y..."],
	"gravity_well": [".vvv.", "vBBBv", "vBkBv", "vBBBv", ".vvv."],
	"philosophers_stone": [".rrr.", "rwrrr", "rrrrr", ".rrr.", "ggggg"],
	"hall_of_mirrors": ["gg.gg", "cw.wc", "cc.cc", "cc.cc", "gg.gg"],
	"doppelganger": [".w.d.", "wwddd", "wwddd", "w.d.d", "....."],
	"open_house": ["..r..", ".rrr.", "rrrrr", ".bby.", ".bby."],
	"grand_collection": ["bbbbb", "bylrb", "bbbbb", "bcyvb", "bbbbb"],
	"perm": ["..y..", "..y..", "yyyyy", "..y..", "..y.."],
	"tower": [".rrr.", ".www.", ".BBB.", ".rrr.", ".www."],
	"block_captain": ["o.o.o", ".ooo.", "ooyoo", ".ooo.", "o.o.o"],
	"landlord": ["..G..", ".GGG.", "GGGGG", ".GyG.", ".GyG."],
	"packed_house": ["p.p.p", "ppppp", "pwpwp", "ppppp", "p.p.p"],
	"magnet": ["w...w", "r...r", "r...r", "rrrrr", ".rrr."],
	"compounding": ["..G..", ".GGG.", "G.G.G", "..G..", "..G.."],
	"croupier": ["..b..", "..b..", "..b..", "ddddd", "d.d.d"],
	"wildcard_zero": [".ccc.", "c...c", "c.y.c", "c...c", ".ccc."],
	"mint": [".yyy.", "yykyy", "yyyyy", "yykyy", ".yyy."],
	"respin": [".ccc.", "c...c", "c..cc", "c...c", ".cc.."],
	"ledger": ["bbbbb", "bwwwb", "bkkwb", "bwwwb", "bbbbb"],
	"collector": [".....", "rrrrr", "wwwww", "yyyyy", "....."],
	"bridge": [".....", "ww.ww", "wwyww", "ww.ww", "....."],
	"mirror": ["cc.ww", "cc.ww", "cc.ww", ".....", "..b.."],
	"porch_light": ["..b..", ".yyy.", "yyyyy", ".yyy.", "..b.."],
	"black_cat": ["d...d", "ddddd", "dydyd", "ddddd", ".ddd."],
	"penny": [".ooo.", "ooboo", "ooboo", "ooboo", ".ooo."],
	"snowball": ["w.w.w", ".www.", "wwcww", ".www.", "w.w.w"],
	"street_light": [".ddd.", ".dyd.", "..d..", "..d..", ".ddd."],
	"red_herring": [".....", ".rr.r", "rwrrr", ".rr.r", "....."],
	"jar": [".bbb.", "c...c", "cyyyc", "cyyyc", "ccccc"],
	"hedge": [".....", "G.G.G", "GGGGG", "GGGGG", "bbbbb"],
	"wheel_spoke": [".www.", "w.w.w", "wwyww", "w.w.w", ".www."],
	"echo": ["ccccc", "c...c", "c.c.c", "c...c", "ccccc"],
	"ace": ["wwwww", "wwkww", "wkkkw", "wwkww", "wwwww"],
	"tip_jar": ["..G..", ".bbb.", "c.y.c", "cyyyc", "ccccc"],
	"green_thumb": ["GG.GG", ".GGG.", "..G..", "..G..", ".bbb."],
	"signpost": [".yyyy", "..b..", "yyyy.", "..b..", "..b.."],
	"sentinel": ["GGGGG", "GwwwG", "GwGwG", ".GwG.", "..G.."],
	"crown": [".....", "y.y.y", "yyyyy", "yrcry", "yyyyy"],
	"even_stevens": [".rdd.", "rrddd", "rrddd", "rrddd", ".rdd."],
	"box_office": [".....", "yyyyy", "yk.ky", "yyyyy", "....."],
	"coin_purse": ["..b..", ".bbb.", "bbybb", "bbybb", ".bbb."],
	"streak_rider": ["r.r.r", ".w.w.", "r.r.r", ".w.w.", "r.r.r"],
	"odds_maker": ["yyyyy", "yrrry", "yr.ry", "yrrry", "yyyyy"],
	"keystone": ["yyyyy", "ywwwy", ".ygy.", ".ywy.", "..y.."],
	"tall_stack": ["...B.", ".B.BB", "BBBBB", "BwBwB", "BBBBB"],
	"wind_up": [".ddd.", "d.y.d", ".ddd.", "..d..", ".ddd."],
	"ivory_tower": ["..w..", ".www.", ".wkw.", ".www.", "wwwww"],
	"odd_fellow": ["wwwww", "wkwww", "wwkww", "wwwkw", "wwwww"],
	"even_keel": ["..w..", "..ww.", "..www", "bbbbb", ".bbb."],
	"low_roller": ["..G..", "..G..", "GGGGG", ".GGG.", "..G.."],
	"penthouse": ["..y..", ".ddd.", ".dyd.", ".ddd.", ".dyd."],
	"dozen_watch": [".ggg.", "gwkwg", "gwkkg", "gwwwg", ".ggg."],
	"pillar": ["wwwww", ".w.w.", ".w.w.", ".w.w.", "wwwww"],
	"night_owl": ["bbb.w", "bbb.w", ".d.ww", ".d...", "d.d.."],
	"piggy_bank": [".pp..", "ppppp", "pkppp", "ppppo", "p..p."],
	"clover": [".G.G.", "GGGGG", ".GGG.", "..b..", ".b..."],
	"doorbell": [".bbb.", ".bgb.", ".bgy.", ".bgb.", "ddddd"],
	"prime_time": ["d...d", ".d.d.", "ccccc", "cwccc", "ccccc"],
	"square_deal": ["ccccc", "c..Gc", "G.G.c", "cG..c", "ccccc"],
	"teen_idol": [".ddd.", ".ddd.", "..d..", "..p..", ".ppp."],
	"fibonacci": ["vvvvv", "v...v", "v.v.v", "v.vvv", "v...."],
	"nickel": [".ddd.", "dwwwd", "dwddd", "dddwd", ".ddd."],
	"seventh_heaven": ["yyyyy", "...y.", "..y..", ".y...", ".y..."],
	"last_digit": [".c.c.", "ccccc", ".c.c.", "ccccc", ".c.c."],
	"far_side": [".bbb.", "b...r", "b.G.b", "r...b", ".bbb."],
	"seedling": [".G.G.", "..G..", "..G..", ".bbb.", ".bbb."],
	"golden_goose": [".yyy.", "yywyy", "yyyyy", "yyyyy", ".ggg."],
	"heart_of_gold": ["yy.yy", "yyyyy", "yyyyy", ".yyy.", "..y.."],
	"spare_key": ["GGG..", "G.G..", "GGG..", "yyyyy", "y..y."],
	"conductor": ["....w", "...w.", "..w..", ".yy..", "yyy.."],
	"relay": ["cc...", "..c..", "ccccc", "..c..", "...cc"],
	"fuse": ["pp.rr", "pp.rr", ".p.r.", ".b.b.", ".b.b."],
	"spotlight": [".k...", "..y..", ".yyy.", "yyyyy", "wwwww"],
	"crescendo": ["....v", "...vv", "..vvv", ".vvvv", "vvvvv"],
	"block_party": ["r.y.B", "k.k.k", ".....", "ggggg", "ooooo"],
	"true_colours": ["rr.kk", "rr.kk", ".....", "rrrrr", "r...r"],
	"amplifier": ["kkkkk", "kw.yk", "kw.yk", "kGGGk", "kkkkk"],
	"kingmaker": ["..y..", ".yyy.", "..y..", ".yyy.", "yyyyy"],
	"compound": [".www.", "wwwww", "wwwpw", "bbbbb", ".bbb."],
	"hinge": ["yy.yy", "y...y", "y.c.y", "y...y", "yy.yy"],
	"street_sign": ["BBBBB", "BwwwB", "BBBBB", "..d..", "..d.."],
	"corner_post": ["yy.yy", "yy.yy", "..o..", "yy.yy", "yy.yy"],
	"six_shooter": [".kkk.", "kd.dk", "k.r.k", "kd.dk", ".kkk."],
	"landslide": ["..w..", ".www.", ".wcw.", "wwwww", "wcwcw"],
	"jackpot_bell": ["..y..", ".yyy.", ".yyy.", "yyyyy", "..o.."],
	"war_chest": ["ooooo", "oyyyo", "ooooo", "oyyyo", "ooooo"],
	"fractal": ["vvvvv", "v.v.v", "vvvvv", "v.v.v", "vvvvv"],
	"gilded": [".....", ".yyy.", "yyyyy", "yywyy", "yyyyy"],
	"hot": ["..r..", ".rr..", ".ryr.", "ryyyr", ".rrr."],
	"link": [".....", "cc.cc", "c.c.c", "cc.cc", "....."],
	"double_felt": ["GGG..", "G.GGG", "GGG.G", "..G.G", "..GGG"],
	"pinned": [".vvv.", ".vvv.", "..v..", "..d..", "..d.."],
	"diamond": ["..c..", ".ccc.", "ccwcc", ".ccc.", "..c.."],
	"magnetized": ["GGGGG", "GrGrG", "GrGrG", "GrrrG", "GGGGG"],
	"twin_square": ["rr.rr", "rr.rr", "..y..", "rr.rr", "rr.rr"],
	"spoke": ["y.y.y", ".yyy.", "yy.yy", ".yyy.", "y.y.y"],
	"gold_trim": ["yyyyy", "yGGGy", "yGGGy", "yGGGy", "yyyyy"],
	"fat_box": ["vvvvv", "vyyyv", "vyyyv", "vyyyv", "vvvvv"],
	"repeat_box": ["vvvvv", "vwvwv", "vvvvv", "vwvwv", "vvvvv"],
	"lucky_colour": ["..y..", "rr.dd", "rr.dd", "rr.dd", "....."],
	"lamp": [".yyy.", "yyyyy", "..b..", "..b..", ".bbb."],
	"silk": ["vpvpv", "vpvpv", "vpvpv", "vpvpv", "vpvpv"],
	"sweet_spot": ["rrrrr", "ryyyr", "rywyr", "ryyyr", "rrrrr"],
	"cornerstone": ["y...y", ".GGG.", ".GGG.", ".GGG.", "y...y"],
	"polish": ["...W.", ".rrr.", "rwYwr", ".rrr.", "cccc."],
}


## A small pixel icon (12x12 at scale 1). `tiny` = draw a 6x6 glyph for inside chips.
## Items icon() draws by hand (the rest come from SPRITES). Every item needs one or the other.
const DRAWN := [
	"bet", "cash", "loan", "reroll", "spin", "stack"
]


## An icon that animates (an enchanted ball): whatever shows it keeps redrawing.
static func is_live_icon(id: String) -> bool:
	return id.begins_with("eng:") or (id.begins_with("ball:") and id.count(":") >= 2)


## An item's 24x24 picture: hand-painted where there is one, else its 12x12 sprite brought up to
## the same standard (scenes/ui/hd_icons.gd). Null for the few drawn by hand below (bet, loan, spin).
static func hd_texture(id: String) -> Texture2D:
	if HdIcons.has(id):
		return HdIcons.texture(id)
	if SPRITES.has(id) and SPRITES[id].size() == 12:
		return HdIcons.sprite_texture(id, SPRITES[id], SPRITE_COLOURS)
	return null


static func has_picture(id: String) -> bool:
	return SPRITES.has(id) or id in DRAWN


static func icon(ci: CanvasItem, id: String, c: Vector2, s: int = 1, tiny: bool = false) -> void:
	c = c.round()
	if id.begins_with("ball:"):   # "ball:<kind>" or, enchanted, "ball:<kind>:<enchant>"
		var bp: PackedStringArray = id.substr(5).split(":")
		ball(ci, c, 4.5 * s, bp[0], bp[1] if bp.size() > 1 else "")
		return
	if id.begins_with("eng:"):
		ball(ci, c, 4.5 * s, "ivory", id.substr(4))
		return
	if id.begins_with("trick:"):   # Tricks are cards, not chips
		trick_card(ci, id.substr(6), c, s)
		return
	if tiny:
		_tiny(ci, id, c)
		return
	var o := c - Vector2(6, 6) * s
	# The detailed 24x24 version, drawn at the 12x12 size: twice the detail on any window 2x or
	# more (which is every window bigger than the 640x360 canvas).
	if Content.CHIPS.has(id):   # a chip's picture, as sharp as the chip itself
		var side := Vector2(14, 14) * s   # (it fills a circle, so it can be a little bigger than the square ones)
		ci.draw_texture_rect(ChipArt.picture(id, int(side.x) * ChipArt.px())[2], Rect2(c - side / 2.0, side), false)
		return
	var hd: Texture2D = hd_texture(id)
	if hd != null:
		ci.draw_texture_rect(hd, Rect2(o, Vector2(12, 12) * s), false)
		return
	if SPRITES.has(id):
		var rows: Array = SPRITES[id]
		for y in range(12):
			var row: String = rows[y]
			for x in range(12):
				if row[x] != ".":
					ci.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(s, s)), Color(SPRITE_COLOURS[row[x]]))
		return
	var R := func(x: int, y: int, w: int, h: int, col: Color):
		ci.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(w, h) * s), col)
	match id:
		"bet":
			chip(ci, c, 5.5 * s, P.K_CREAM)
		"loan":
			# A banknote with an IOU stripe.
			R.call(1, 3, 10, 6, P.K_GOOD.darkened(0.3))
			R.call(2, 4, 8, 4, P.K_GOOD.darkened(0.1))
			R.call(4, 5, 4, 2, P.K_WOOD_DARK)
			R.call(1, 9, 10, 1, P.K_CYAN)
		"reroll":
			# Refresh symbol: an open circular arrow, arrowhead at the top right.
			ci.draw_arc(c, 4 * s, -PI * 0.1, PI * 1.5, 16, P.K_CREAM, 2.0 * s, false)
			var e := c + Vector2(0, -4) * s
			ci.draw_colored_polygon(PackedVector2Array([e + Vector2(0, -3) * s, e + Vector2(0, 3) * s, e + Vector2(3.5, 0) * s]), P.K_CREAM)
		"stack":
			for i in range(4):
				R.call(2, 9 - i * 2, 8, 2, [P.K_CREAM, P.RED, P.K_CREAM, P.RED][i])
		"cash":
			ci.draw_circle(c, 5.5 * s, P.K_GOLD, true, -1.0, false)
			R.call(5, 3, 2, 6, P.K_WOOD_DARK)
		"spin":
			ci.draw_circle(c, 4 * s, P.K_CREAM, true, -1.0, false)
			ci.draw_circle(c - Vector2(1, 1) * s, 1.5 * s, Color.WHITE, true, -1.0, false)
		_:
			if SPRITES.has(id):
				var rows: Array = SPRITES[id]
				for y in range(12):
					var row: String = rows[y]
					for x in range(12):
						var ch := row[x]
						if ch != ".":
							R.call(x, y, 1, 1, Color(SPRITE_COLOURS[ch]))
			else:
				ci.draw_circle(c, 5 * s, P.K_CREAM, true, -1.0, false)


## Every enchantment belongs to an element, and its ball wears that element, animated: on the
## wheel as it spins, in the bag, on the Cage counter and on its card.
const ELEMENT := {
	"on_fire": "fire", "fever": "fire", "red_lacquer": "fire",
	"chalk": "frost", "weighted": "frost", "horseshoe": "frost",
	"number": "storm", "straight_shooter": "storm", "jackpot_charm": "storm", "seam": "storm",
	"black_lacquer": "shadow", "hex": "shadow",
	"midas": "gold", "golden_touch": "gold", "gilded_ball": "gold", "royal": "gold", "crest": "gold",
	"rabbit": "nature", "kiss": "nature", "lucky_zero": "nature", "seven": "nature",
	"oiled": "water", "echo": "water",
	"infinity": "arcane", "compound": "arcane", "crowd": "arcane",
}
const ELEMENT_COL := {"fire": Color("#ff8a3d"), "frost": Color("#9ee7ff"), "storm": Color("#ffe66b"), "shadow": Color("#9b5de5"),
	"gold": Color("#f2c14e"), "nature": Color("#6fd36f"), "water": Color("#4fb3ff"), "arcane": Color("#d07aff")}
const ELEMENT_NAME := {"fire": "FIRE", "frost": "FROST", "storm": "STORM", "shadow": "SHADOW", "gold": "GOLD",
	"nature": "NATURE", "water": "WATER", "arcane": "ARCANE"}


## A pixel (u x u), snapped to the grid so the effects stay crisp.
static func _px(ci: CanvasItem, p: Vector2, u: float, col: Color, w: float = 1.0, h: float = 1.0) -> void:
	ci.draw_rect(Rect2((p / u).floor() * u, Vector2(w, h) * u), col)


## A cheap repeatable "random" in 0..1 from two numbers.
static func _hash(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


## One element's animation around a ball: `front` false draws what sits behind the ball, true
## what crosses in front of it. Pixel sizes grow with the ball, so a small wheel ball still reads.
static func _element(ci: CanvasItem, c: Vector2, r: float, el: String, t: float, front: bool) -> void:
	var u: float = maxf(1.0, round(r / 6.0))
	var R: float = maxf(r, 3.5)
	match el:
		"fire":
			if not front:
				ci.draw_circle(c, R * 1.25, Color("#ff5a1f", 0.22 + 0.08 * sin(t * 7.0)), true, -1.0, false)
				var n := 7
				for layer in range(3):
					var col: Color = [Color("#c0392b"), Color("#ff8a3d"), Color("#ffd75a")][layer]
					var shrink: float = 1.0 - 0.28 * layer
					for i in range(n):
						var a: float = PI + PI * (i + 0.5) / n
						var ph: float = t * (9.0 + i * 1.3) + i * 2.1 + layer
						var h: float = R * (0.9 + 0.55 * (0.5 + 0.5 * sin(ph)) + (0.35 if i == n / 2 else 0.0)) * shrink
						var bp: Vector2 = c + Vector2(cos(a), sin(a)) * R * 0.75 * shrink
						var tip: Vector2 = bp + Vector2(sin(ph * 0.7) * R * 0.25, -h)
						var w: float = R * 0.42 * shrink
						ci.draw_colored_polygon(PackedVector2Array([bp + Vector2(-w, 0), tip, bp + Vector2(w, 0)]), Color(col, 0.92))
			else:
				for i in range(4):   # embers drifting up
					var f: float = fposmod(t * (0.9 + 0.2 * i) + i * 0.27, 1.0)
					var x: float = sin(t * 3.0 + i * 1.9) * R * 0.7
					_px(ci, c + Vector2(x, -R * (0.6 + 2.0 * f)), u, Color("#ffd75a" if i % 2 == 0 else "#ff8a3d", 1.0 - f))
		"frost":
			if not front:
				ci.draw_circle(c, R * 1.35, Color("#9ee7ff", 0.16 + 0.06 * sin(t * 2.0)), true, -1.0, false)
				for i in range(6):   # ice shards orbiting slowly
					var a: float = TAU * i / 6.0 + t * 0.6
					var p: Vector2 = c + Vector2(cos(a), sin(a)) * R * 1.45
					var col := Color("#e8fbff") if i % 2 == 0 else Color("#7fd4f5")
					_px(ci, p - Vector2(0, u), u, col, 1, 3)
					_px(ci, p - Vector2(u, 0), u, col, 3, 1)
			else:
				ci.draw_arc(c, r - 0.5, PI * 1.05, PI * 1.6, 8, Color("#e8fbff", 0.9), 1.0, false)   # a frosted rim
				for i in range(5):   # snow falling past
					var f: float = fposmod(t * 0.45 + i * 0.21, 1.0)
					var x: float = (_hash(i, 3.0) - 0.5) * R * 2.6 + sin(t * 2.0 + i) * u
					_px(ci, c + Vector2(x, -R * 1.6 + f * R * 3.2), u, Color("#ffffff", 0.9 * sin(f * PI)))
				var tw: float = 0.5 + 0.5 * sin(t * 6.0)   # a twinkle
				_px(ci, c + Vector2(R * 0.3, -R * 0.2), u, Color("#ffffff", tw))
		"storm":
			if not front:
				var pulse: float = 0.5 + 0.5 * sin(t * 11.0)
				ci.draw_circle(c, R * 1.3, Color("#5b7cff", 0.16 + 0.12 * pulse), true, -1.0, false)
			else:
				var k: float = floor(t * 9.0)   # a new bolt every few frames
				for b in range(2):
					if _hash(k, b) < 0.45:
						continue
					var a: float = _hash(k, b + 7.0) * TAU
					var p: Vector2 = c + Vector2(cos(a), sin(a)) * R * 0.9
					var d: Vector2 = Vector2(cos(a), sin(a))
					var col := Color("#fff7b0") if b == 0 else Color("#9fd8ff")
					for seg in range(4):   # a zigzag running outward
						var side := Vector2(-d.y, d.x) * (u if seg % 2 == 0 else -u)
						var q: Vector2 = p + d * u * 2.0 + side
						ci.draw_line(p, q, col, u, false)
						p = q
				if _hash(k, 9.0) > 0.8:   # now and then the whole ball flashes
					ci.draw_circle(c, r, Color(1, 1, 0.8, 0.35), true, -1.0, false)
		"shadow":
			if not front:
				ci.draw_circle(c, R * 1.4, Color("#1a0626", 0.45), true, -1.0, false)
				for i in range(8):   # wisps spiralling in
					var f: float = fposmod(t * 0.5 + i / 8.0, 1.0)
					var a: float = TAU * i / 8.0 + f * 2.5
					var d: float = R * (2.0 - 1.1 * f)
					_px(ci, c + Vector2(cos(a), sin(a)) * d, u, Color("#9b5de5", 0.9 * sin(f * PI)), 2, 1)
			else:
				for i in range(3):   # dark smoke rising off the top
					var f: float = fposmod(t * 0.6 + i * 0.33, 1.0)
					_px(ci, c + Vector2(sin(t * 2.0 + i * 2.0) * R * 0.5, -R * (0.8 + 1.4 * f)), u, Color("#3b1650", 0.85 * (1.0 - f)), 2, 2)
				var eye: float = 1.0 if fmod(t, 3.0) < 2.85 else 0.0   # a violet glint that blinks
				_px(ci, c + Vector2(R * 0.15, 0), u, Color("#e0a0ff", eye))
		"gold":
			if not front:
				for i in range(8):   # slowly turning rays
					var a: float = TAU * i / 8.0 + t * 0.5
					var tip: Vector2 = c + Vector2(cos(a), sin(a)) * R * (1.9 + 0.2 * sin(t * 3.0 + i))
					var sd: Vector2 = Vector2(-sin(a), cos(a)) * R * 0.28
					ci.draw_colored_polygon(PackedVector2Array([c + sd, tip, c - sd]), Color("#f2c14e", 0.35))
				ci.draw_circle(c, R * 1.2, Color("#ffd75a", 0.25), true, -1.0, false)
			else:
				for i in range(3):   # glitter
					var k: float = floor(t * 3.0 + i * 0.37)
					var a: float = _hash(k, i) * TAU
					var p: Vector2 = c + Vector2(cos(a), sin(a)) * R * (0.9 + 0.7 * _hash(k, i + 5.0))
					var tw: float = sin(fposmod(t * 3.0 + i * 0.37, 1.0) * PI)
					_px(ci, p, u, Color("#fff2b0", tw))
					_px(ci, p + Vector2(-u, 0), u, Color("#f2c14e", tw * 0.7), 3, 1)
					_px(ci, p + Vector2(0, -u), u, Color("#f2c14e", tw * 0.7), 1, 3)
		"nature":
			if not front:
				ci.draw_circle(c, R * 1.3, Color("#6fd36f", 0.15 + 0.05 * sin(t * 2.0)), true, -1.0, false)
			for i in range(4):   # leaves and a petal circling, passing in front and behind
				var a: float = TAU * i / 4.0 + t * 1.3
				var p: Vector2 = c + Vector2(cos(a) * R * 1.5, sin(a) * R * 0.6 - R * 0.2)
				if (sin(a) > 0.0) != front:
					continue
				var col := Color("#ff9ec4") if i == 0 else (Color("#6fd36f") if i % 2 == 1 else Color("#3fae5a"))
				_px(ci, p, u, col, 2, 1)
				_px(ci, p + Vector2(u, -u), u, col.darkened(0.2))
		"water":
			if not front:
				var w: float = 0.5 + 0.5 * sin(t * 4.0)
				ci.draw_arc(c, R * (1.3 + 0.15 * w), 0, TAU, 20, Color("#4fb3ff", 0.5), u, false)
				ci.draw_circle(c, R * 1.2, Color("#1f6fb3", 0.22), true, -1.0, false)
			else:
				for i in range(4):   # bubbles rising and wobbling
					var f: float = fposmod(t * 0.7 + i * 0.25, 1.0)
					var p: Vector2 = c + Vector2(sin(t * 4.0 + i * 1.7) * R * 0.4 + (i - 1.5) * R * 0.4, R * 0.6 - f * R * 2.4)
					var br: float = u * (1.0 + (i % 2))
					ci.draw_arc(p, br, 0, TAU, 8, Color("#bfe8ff", 0.9 * (1.0 - f)), 1.0, false)
		"arcane":
			if not front:
				ci.draw_circle(c, R * 1.3, Color("#7a2fd0", 0.2 + 0.08 * sin(t * 3.0)), true, -1.0, false)
				for i in range(10):   # a rune ring turning
					var a: float = TAU * i / 10.0 - t * 0.8
					_px(ci, c + Vector2(cos(a), sin(a)) * R * 1.6, u, Color("#d07aff", 0.75), 1 + i % 2, 1)
			for i in range(3):   # stars on a tilted orbit, in front on the near side
				var a: float = TAU * i / 3.0 + t * 2.0
				if (sin(a) > 0.0) != front:
					continue
				var p: Vector2 = c + Vector2(cos(a) * R * 1.55, sin(a) * R * 0.55)
				_px(ci, p, u, Color("#ffffff"))
				_px(ci, p + Vector2(-u, 0), u, Color("#f0c8ff", 0.8), 3, 1)
				_px(ci, p + Vector2(0, -u), u, Color("#f0c8ff", 0.8), 1, 3)


## A ball from the bag, in its own look, radius `r` at `c`. `eng` marks its engraving.
## `t` animates the shimmer (seconds). Plain Ivory is cream with a soft shine.
static func ball(ci: CanvasItem, c: Vector2, r: float, kind: String, eng: String = "", t: float = 0.0, skin = null) -> void:
	var el: String = ELEMENT.get(eng, "")
	var tt: float = (Time.get_ticks_msec() / 1000.0 if t == 0.0 else t) + c.x * 0.013   # balls side by side don't move in step
	if el != "":   # enchanted: its element, alive behind the ball
		_element(ci, c, r, el, tt, false)
	var base := Color("#f4ead5")
	var rim := Color("#9a8f80")
	# A Pawn Shop ball skin dresses the plain ball (pass `skin` to draw a particular one).
	var sk: Dictionary = (skin if skin is Dictionary else P.ball_skin) if kind == "ivory" else {}
	if not sk.is_empty():
		base = Color(sk.base)
		rim = Color(sk.rim)
		if sk.get("mark", "") == "glow":   # a soft halo, breathing
			var g: float = 0.5 + 0.5 * sin(tt * 3.0)
			ci.draw_circle(c, r + 1.5 + g, Color(Color(sk.line), 0.18 + 0.12 * g), true, -1.0, false)
	match kind:
		"gold":
			base = Color("#f2c14e")
			rim = Color("#8a6414")
		"glass":
			base = Color(0.75, 0.9, 1.0, 0.55)
			rim = Color("#9ad0e8")
		"lucky":
			base = Color("#4caf6a")
			rim = Color("#1f5a30")
		"bouncing":
			base = Color("#ff8a3d")
			rim = Color("#8a3a10")
		"rubber":
			base = Color("#c0392b")
			rim = Color("#5a1410")
		"comet":
			base = Color("#7fb8ff")
			rim = Color("#2a4a8a")
		"twin_balls", "triplets", "scatter":
			base = Color("#f4ead5")
		"cue":
			base = Color("#ffffff")
			rim = Color("#8a8a8a")
		"mirror_ball":
			base = Color("#c6ccd8")
			rim = Color("#5a6070")
		"piggy":
			base = Color("#f5a0b8")
			rim = Color("#8a3a54")
		"avalanche":
			base = Color("#e8f4ff")
			rim = Color("#7a9ab8")
		"ripple":
			base = Color("#3ab0b8")
			rim = Color("#145a60")
		"prism":
			base = Color("#e0d0ff")
			rim = Color("#6a4aa0")
		"chain":
			base = Color("#9aa0aa")
			rim = Color("#3a4048")
		"thief":
			base = Color("#2a2a36")
			rim = Color("#0c0c12")
		"ghost":
			base = Color(0.85, 0.9, 1.0, 0.45)
			rim = Color(0.6, 0.7, 0.9, 0.6)
		"popcorn":
			base = Color("#ffe9a8")
			rim = Color("#b8862a")
		"firework":
			base = Color("#ff4fa3")
			rim = Color("#7a1440")
		"bomb":
			base = Color("#1a1a22")
			rim = Color("#000000")
		"splitter":
			base = Color("#1e8a46")
			rim = Color("#0c3a1c")
		"relay":
			base = Color("#f4ead5")
			rim = Color("#3a7ad8")
	if kind in ["twin_balls", "triplets", "scatter"]:
		var n: int = {"twin_balls": 2, "triplets": 3, "scatter": 5}[kind]
		var rr: float = r * (0.62 if n == 2 else (0.52 if n == 3 else 0.4))
		for i in range(n):
			var a: float = TAU * i / n - PI / 2.0
			var pc := c + Vector2(cos(a), sin(a)) * (r - rr)
			ci.draw_circle(pc, rr, rim, true, -1.0, false)
			ci.draw_circle(pc, rr - 0.8, base, true, -1.0, false)
			ci.draw_circle(pc - Vector2(rr * 0.3, rr * 0.3), maxf(0.7, rr * 0.3), Color(1, 1, 1, 0.8), true, -1.0, false)
	else:
		if kind == "comet":   # a tail streaming off to the left
			for i in range(4):
				ci.draw_circle(c - Vector2(r * (0.8 + i * 0.6), -r * 0.1 * i), r * (0.7 - i * 0.14), Color(base, 0.35 - i * 0.07), true, -1.0, false)
		ci.draw_circle(c, r, rim, true, -1.0, false)
		ci.draw_circle(c, r - 1.0, base, true, -1.0, false)
		match kind:
			"glass":   # cracks
				ci.draw_line(c + Vector2(-r * 0.2, -r * 0.6), c + Vector2(r * 0.1, 0), Color(1, 1, 1, 0.8), 1.0)
				ci.draw_line(c + Vector2(r * 0.1, 0), c + Vector2(-r * 0.1, r * 0.5), Color(1, 1, 1, 0.6), 1.0)
			"bomb":   # a fuse with a spark
				ci.draw_rect(Rect2(c + Vector2(r * 0.3, -r - 2), Vector2(1, 3)), Color("#c0a070"))
				ci.draw_rect(Rect2(c + Vector2(r * 0.3 - 1, -r - 3), Vector2(2, 2)), Color("#ffd98a") if fmod(t * 6.0, 1.0) < 0.6 else Color("#ff6b3d"))
			"chain":
				ci.draw_arc(c, r * 0.55, 0.0, TAU, 10, Color("#3a4048"), 1.0)
			"ripple":
				ci.draw_arc(c, r * 0.55, 0.0, TAU, 10, Color(1, 1, 1, 0.45), 1.0)
			"prism":
				for i in range(3):
					var pa: float = TAU * i / 3.0 + t
					ci.draw_rect(Rect2((c + Vector2(cos(pa), sin(pa)) * r * 0.45).round(), Vector2(1, 1)), [Color("#ff6b8b"), Color("#7fb8ff"), Color("#ffd98a")][i])
			"lucky":
				ci.draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), Color("#d8ffd0"))
			"piggy":
				ci.draw_rect(Rect2(c + Vector2(-1, -r * 0.6), Vector2(3, 1)), rim)
			"firework":
				ci.draw_rect(Rect2(c - Vector2(0, r * 0.5), Vector2(1, r)), Color("#ffd98a"))
				ci.draw_rect(Rect2(c - Vector2(r * 0.5, 0), Vector2(r, 1)), Color("#ffd98a"))
			"thief":
				ci.draw_rect(Rect2(c + Vector2(-r * 0.6, -1), Vector2(r * 1.2, 2)), Color("#c0392b"))
			"cue":
				ci.draw_circle(c, r * 0.35, Color("#c0392b"), true, -1.0, false)
			"splitter":   # a seam down the middle, ready to crack
				ci.draw_rect(Rect2(c + Vector2(0, -r + 1), Vector2(1, r * 2 - 2)), Color("#f4ead5"))
			"relay":   # a baton stripe
				ci.draw_rect(Rect2(c + Vector2(-r + 1, -1), Vector2(r * 2 - 2, 2)), Color("#3a7ad8"))
		if not sk.is_empty():
			_skin_mark(ci, c, r, sk)
		# The shine, top left.
		ci.draw_circle(c - Vector2(r * 0.35, r * 0.35), maxf(0.8, r * 0.28), Color(1, 1, 1, 0.75 if kind != "ghost" else 0.4), true, -1.0, false)
	if el != "":   # ...and in front of it
		_element(ci, c, r, el, tt, true)
	if eng != "":   # an engraving: a little band in its element's colour, and on big balls its own mark
		ci.draw_arc(c, r + 0.5, PI * 0.15, PI * 0.85, 8, ELEMENT_COL.get(el, P.K_GOLD), 1.0)
		if r >= 7.0:
			_eng_mark(ci, c, r, eng)
		else:
			ci.draw_rect(Rect2(c + Vector2(r * 0.45, r * 0.35), Vector2(2, 2)), P.K_GOLD.lightened(0.3))


## An engraving's mark, cut into a big ball (Cage tokens, the bag picker).
static func _eng_mark(ci: CanvasItem, c: Vector2, r: float, eng: String) -> void:
	var u: float = maxf(1.0, round(r / 7.0))
	var R := func(x: float, y: float, w: float, h: float, col: Color):
		ci.draw_rect(Rect2((c + Vector2(x, y) * u).round(), Vector2(w, h) * u), col)
	var ink := Color("#5a3a14")
	match eng:
		"number":
			ci.draw_string(P.font(), (c + Vector2(-5, 3) * u).round(), "#", HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * u), ink)
		"seven":
			R.call(-2, -3, 5, 1, Color("#b8262d"))
			R.call(1, -2, 1, 2, Color("#b8262d"))
			R.call(0, 0, 1, 3, Color("#b8262d"))
		"red_lacquer":
			ci.draw_circle(c, r - 1.5, Color(P.RED, 0.85), true, -1.0, false)
		"black_lacquer":
			ci.draw_circle(c, r - 1.5, Color(0.08, 0.08, 0.1, 0.9), true, -1.0, false)
		"chalk":
			R.call(-3, -1, 6, 2, Color("#6aa8e0"))
			R.call(-2, 1, 3, 1, Color("#6aa8e0", 0.6))
		"rabbit":
			R.call(-1, -1, 3, 3, Color("#d6c8b0"))
			R.call(-2, -3, 1, 2, Color("#d6c8b0"))
			R.call(1, -3, 1, 2, Color("#d6c8b0"))
		"horseshoe":
			R.call(-3, -3, 1, 5, ink)
			R.call(2, -3, 1, 5, ink)
			R.call(-2, 2, 4, 1, ink)
		"crest":
			R.call(-2, -3, 5, 4, P.K_GOLD.darkened(0.2))
			R.call(-1, 1, 3, 1, P.K_GOLD.darkened(0.2))
			R.call(0, 2, 1, 1, P.K_GOLD.darkened(0.2))
		"kiss":
			R.call(-3, -1, 2, 2, Color("#d0304a"))
			R.call(1, -1, 2, 2, Color("#d0304a"))
			R.call(-2, 1, 4, 1, Color("#d0304a"))
			R.call(-1, 2, 2, 1, Color("#d0304a"))
		"oiled":
			R.call(0, -3, 1, 1, Color("#c08a20"))
			R.call(-1, -2, 3, 2, Color("#c08a20"))
			R.call(-1, 0, 3, 2, Color("#e0a830"))
		"seam":
			R.call(0, -4, 1, 8, ink)
			R.call(-1, -1, 1, 1, ink)
			R.call(1, 1, 1, 1, ink)
		"weighted":
			R.call(-3, -1, 7, 3, Color("#4a4f58"))
			R.call(-2, 0, 5, 1, Color("#9aa0aa"))
		"golden_touch", "midas":
			R.call(-2, -2, 4, 4, P.K_GOLD)
			R.call(-1, -1, 2, 2, P.K_GOLD.lightened(0.5))
		"lucky_zero":
			ci.draw_arc(c, 2.5 * u, 0, TAU, 10, P.K_GOOD, 1.0 * u)
		"straight_shooter":
			R.call(-3, 0, 7, 1, ink)
			R.call(2, -1, 1, 3, ink)
		"compound":   # Veteran: a little star medal
			R.call(0, -3, 1, 1, P.K_GOLD)
			R.call(-1, -2, 3, 1, P.K_GOLD)
			R.call(-3, -1, 7, 1, P.K_GOLD)
			R.call(-2, 0, 5, 1, P.K_GOLD)
			R.call(-2, 1, 2, 1, P.K_GOLD)
			R.call(1, 1, 2, 1, P.K_GOLD)
		"infinity":
			ci.draw_arc(c + Vector2(-1.5, 0) * u, 1.6 * u, 0, TAU, 8, P.K_GOLD, 1.0)
			ci.draw_arc(c + Vector2(1.5, 0) * u, 1.6 * u, 0, TAU, 8, P.K_GOLD, 1.0)
		"gilded_ball":
			R.call(-3, 1, 7, 2, P.K_GOLD)
		"fever":
			R.call(-1, -3, 2, 5, Color("#ff5d3d"))
			R.call(-2, 0, 4, 2, Color("#ffb347"))
		"on_fire":   # a little flame
			R.call(-1, -3, 2, 1, Color("#ffd75a"))
			R.call(-2, -2, 3, 2, Color("#ff8a3d"))
			R.call(-2, 0, 4, 2, Color("#c0392b"))
		"echo":
			ci.draw_arc(c, 1.5 * u, 0, TAU, 8, P.K_CYAN, 1.0)
			ci.draw_arc(c, 3.0 * u, -0.8, 0.8, 6, P.K_CYAN, 1.0)
		"hex":
			R.call(-3, -3, 1, 1, P.K_VIOLET)
			R.call(2, -3, 1, 1, P.K_VIOLET)
			R.call(-1, -1, 2, 2, P.K_VIOLET)
			R.call(-3, 2, 1, 1, P.K_VIOLET)
			R.call(2, 2, 1, 1, P.K_VIOLET)
		"crowd":
			for dx in [-2, 0, 2]:
				R.call(dx, -1, 1, 2, ink)
		"royal":
			R.call(-3, 0, 7, 2, P.K_GOLD)
			R.call(-3, -2, 1, 2, P.K_GOLD)
			R.call(0, -3, 1, 3, P.K_GOLD)
			R.call(3, -2, 1, 2, P.K_GOLD)
		"jackpot_charm":
			R.call(-1, -3, 2, 6, P.K_GOLD)
			R.call(-3, -1, 6, 2, P.K_GOLD)


static func _tiny(ci: CanvasItem, id: String, c: Vector2) -> void:
	face(ci, id, c)


## A rectangle's border from four filled strips, which draw together with other fills in one call
## (an unfilled draw_rect is a call of its own).
static func outline(ci: CanvasItem, r: Rect2, col: Color, width: float = 1.0) -> void:
	var o: Rect2 = r.grow(width / 2.0)
	ci.draw_rect(Rect2(o.position, Vector2(o.size.x, width)), col)
	ci.draw_rect(Rect2(o.position.x, o.end.y - width, o.size.x, width), col)
	ci.draw_rect(Rect2(o.position.x, o.position.y + width, width, o.size.y - 2.0 * width), col)
	ci.draw_rect(Rect2(o.end.x - width, o.position.y + width, width, o.size.y - 2.0 * width), col)


## A felt upgrade's badge: its HD picture (12x12 on the canvas) on a dark tile with a coloured
## frame, its top left at `pos`. Falls back to the 5x5 face where there's no picture.
static func badge(ci: CanvasItem, id: String, pos: Vector2, frame: Color) -> void:
	pos = pos.floor()
	ci.draw_rect(Rect2(pos - Vector2(1, 1), Vector2(14, 14)), Color(P.BLACK, 0.85))
	outline(ci, Rect2(pos - Vector2(1, 1), Vector2(14, 14)), frame)
	var hd: Texture2D = hd_texture(id)
	if hd != null:
		ci.draw_texture_rect(hd, Rect2(pos, Vector2(12, 12)), false)
	else:
		face(ci, id, pos + Vector2(6, 6))


## An item's 5x5 felt-size picture (MINI), centred on `c`. Anything without one gets a dot.
static func face(ci: CanvasItem, id: String, c: Vector2, s: int = 1) -> void:
	var o := c.round() - (Vector2(5, 5) if s == 2 else Vector2(2, 2))
	if not MINI.has(id):
		ci.draw_rect(Rect2(o + Vector2(1, 1) * s, Vector2(3, 3) * s), P.K_CREAM)
		return
	var rows: Array = MINI[id]
	for y in range(5):
		var row: String = rows[y]
		for x in range(5):
			if row[x] != ".":
				ci.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(s, s)), Color(SPRITE_COLOURS[row[x]]))


## A brass plaque background.
## The biggest size, from `size` down in 2px steps (never under `floor_size`), at which every
## string in `texts` fits in `max_w`: text that follows Options > Text size, in a box that can't grow.
static func fit_size(font: Font, texts: Array, size: int, max_w: float, floor_size: int = 8) -> int:
	var s: int = size
	while s > floor_size:
		var ok := true
		for t in texts:
			if font.get_string_size(str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > max_w:
				ok = false
				break
		if ok:
			return s
		s -= 2
	return floor_size


static var _rbox_cache := {}


## A rounded box drawn by hand: pixel-stepped corners (crisp, no blur), a fill (alpha 0 = none)
## and a border (alpha 0 = none). Styles are cached, so it's cheap to call every frame.
## The house card: a rounded dark plaque with a soft glow, an `accent` frame, a fine inner rule
## and a pip in each corner (red for hearts and diamonds, cream for spades and clubs). The
## loading card, the Cage's windows and the item cards all use it, so the game reads as one set.
static func card(ci: CanvasItem, r: Rect2, accent: Color, a: float = 1.0, radius: int = 6, pips: bool = true, fill = null) -> void:
	if fill == null:
		fill = P.CARD_FILL
	var big: bool = r.size.y > 24.0
	rbox(ci, Rect2(r.position + Vector2(0, 2), r.size).grow(1), Color(0.03, 0.01, 0.06, 0.55 * a), Color(0, 0, 0, 0), radius + 1)   # its shadow
	rbox(ci, r, Color(accent, 0.95 * a), Color(0, 0, 0, 0), radius)   # the coloured edge...
	if big:
		rbox(ci, Rect2(r.position.x, r.end.y - radius * 2.0, r.size.x, radius * 2.0), Color(accent.darkened(0.35), a), Color(0, 0, 0, 0), radius)
	rbox(ci, Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 6 if big else 4)), Color(fill, fill.a * a), Color(0, 0, 0, 0), maxi(2, radius - 1))   # ...and the face
	ci.draw_rect(Rect2(r.position.x + radius, r.position.y + 2, r.size.x - radius * 2, 1), Color(1, 1, 1, 0.10 * a))
	if pips and r.size.x > 40 and r.size.y > 30 and P.DRESS == "hatch" and fill.a > 0.5:
		_hatch(ci, r.grow(-4), Color(1, 1, 1, 0.022 * a))   # Noir: the fine diagonal of a card back
	if pips and r.size.x > 40 and r.size.y > 30 and P.DRESS == "fans":
		for k in range(4):   # Velvet: an art-deco fan in each corner
			var corner: Vector2 = [r.position + Vector2(4, 4), Vector2(r.end.x - 5, r.position.y + 4), Vector2(r.position.x + 4, r.end.y - 5), r.end - Vector2(5, 5)][k]
			_fan(ci, corner, Vector2(1.0 if k in [0, 2] else -1.0, 1.0 if k in [0, 1] else -1.0), Color(accent, 0.7 * a))
	elif pips and r.size.x > 40 and r.size.y > 30 and P.DRESS == "pips":
		var at := [r.position + Vector2(7, 7), Vector2(r.end.x - 8, r.position.y + 7), Vector2(r.position.x + 7, r.end.y - 8), r.end - Vector2(8, 8)]
		var light: bool = fill.get_luminance() > 0.5
		for k in range(4):
			var pc: Color = P.RED if k in [1, 2] else (P.BLACK if light else P.K_CREAM)
			ci.draw_rect(Rect2(at[k], Vector2(2, 2)), Color(pc, 0.6 * a))


## Fine 45-degree hairlines every 4px across `r` (a card back's weave).
static func _hatch(ci: CanvasItem, r: Rect2, col: Color) -> void:
	var w: float = r.size.x
	var h: float = r.size.y
	var d := 0.0
	while d < w + h:
		# The line x - y = d - h, clipped to the rect.
		var x0: float = maxf(0.0, d - h)
		var x1: float = minf(w, d)
		if x1 > x0:
			ci.draw_line(r.position + Vector2(x0, h - (d - x0)) .round(), r.position + Vector2(x1, h - (d - x1)).round(), col, 1.0, false)
		d += 4.0


## An art-deco corner fan: three stepped quarter arcs opening away from the corner.
static func _fan(ci: CanvasItem, corner: Vector2, dir: Vector2, col: Color) -> void:
	for k in range(3):
		var rr: float = 3.0 + k * 3.0
		for i in range(8):
			var t: float = i / 7.0 * PI / 2.0
			ci.draw_rect(Rect2((corner + Vector2(cos(t) * rr * dir.x, sin(t) * rr * dir.y)).floor(), Vector2(1, 1)), Color(col, col.a * (1.0 - k * 0.25)))


## Give a Panel the house card look (instead of a flat stylebox).
static func card_panel(panel: Control, accent: Color, pips: bool = true) -> void:
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.draw.connect(func(): card(panel, Rect2(Vector2.ZERO, panel.size), accent, 1.0, 6, pips))


static func rbox(ci: CanvasItem, r: Rect2, fill: Color, border: Color, radius: int = 3, width: int = 1) -> void:
	var key := "%s|%s|%d|%d" % [fill.to_html(), border.to_html(), radius, width]
	var sb: StyleBoxFlat = _rbox_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fill
		sb.draw_center = fill.a > 0.0
		sb.border_color = border
		sb.set_border_width_all(width if border.a > 0.0 else 0)
		sb.set_corner_radius_all(radius)
		sb.corner_detail = 3
		sb.anti_aliasing = false
		if _rbox_cache.size() > 512:
			_rbox_cache.clear()
		_rbox_cache[key] = sb
	sb.draw(ci.get_canvas_item(), r)


## Like rbox, but each corner has its own radius (x top-left, y top-right, z bottom-right,
## w bottom-left): the felt rounds only the outside corners of its shape.
static func rbox_corners(ci: CanvasItem, r: Rect2, fill: Color, border: Color, radii: Vector4, width: int = 1) -> void:
	var key := "c|%s|%s|%s|%d" % [fill.to_html(), border.to_html(), str(radii), width]
	var sb: StyleBoxFlat = _rbox_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fill
		sb.draw_center = fill.a > 0.0
		sb.border_color = border
		sb.set_border_width_all(width if border.a > 0.0 else 0)
		sb.corner_radius_top_left = int(radii.x)
		sb.corner_radius_top_right = int(radii.y)
		sb.corner_radius_bottom_right = int(radii.z)
		sb.corner_radius_bottom_left = int(radii.w)
		sb.corner_detail = 4
		sb.anti_aliasing = false
		if _rbox_cache.size() > 512:
			_rbox_cache.clear()
		_rbox_cache[key] = sb
	sb.draw(ci.get_canvas_item(), r)


## A plaque: a solid block of the panel colour (`dark`: a deeper, sunk tray for meters).
static func plaque(ci: CanvasItem, r: Rect2, dark: bool = false) -> void:
	var base: Color = (P.PANEL.darkened(0.25) if dark else P.PANEL) if P.theme_id != "mahogany" else (Color("#100d14") if dark else Color("#1a1520"))
	P.Chunk.block(ci.get_canvas_item(), r, base, base.darkened(0.4), Color("#120b20"), 0.0 if dark else 2.0, 4)


## Text with a 1px drop shadow.
## Small (8px) text follows Options > Text size: see P.label_size().
static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, col: Color, centered: bool = false) -> void:
	if size == P.FONT:
		size = P.label_size()
	text8(ci, font, pos, preload("res://core/lang.gd").tr_text(s), size, col, centered)


## Text at exactly `size`, whatever the Text size option says.
static func text8(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, col: Color, centered: bool = false) -> void:
	var p := pos
	if centered:
		p.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0
	p = p.round()
	# Dark ink (a light theme) gets a faint light drop instead of the black shadow.
	var drop: Color = Color(1, 1, 1, 0.35 * col.a) if col.get_luminance() < 0.3 and P.LIGHT else Color(0, 0, 0, 0.7 * col.a)
	ci.draw_string(font, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, drop)
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## The Take mark: Take's money sign. A little glass jar half full of violet, with a gold lid,
## sized to a line of text `h` tall with its top-left at `pos`. Returns its width.
static func take_mark(ci: CanvasItem, pos: Vector2, h: float, col: Color = P.VIOLET) -> float:
	var u: float = maxf(1.0, round(h / 8.0))
	var bw: float = 6.0 * u
	var bh: float = 6.0 * u
	var body := Rect2((pos + Vector2(0, h - bh)).round(), Vector2(bw, bh))
	ci.draw_rect(body.grow(u), Color(0, 0, 0, 0.6 * col.a))
	ci.draw_rect(body, Color(0.75, 0.9, 1.0, 0.22 * col.a))
	ci.draw_rect(Rect2(body.position.x, body.position.y + 2.0 * u, bw, bh - 2.0 * u), col)
	ci.draw_rect(Rect2(body.position.x + u, body.position.y + 2.0 * u, u, bh - 3.0 * u), Color(col.lightened(0.45), col.a))
	ci.draw_rect(Rect2(body.position.x - u, body.position.y - 2.0 * u, bw + 2.0 * u, u + 1.0), Color(P.GOLD, col.a))
	return bw + 2.0 * u


## A Take amount drawn like money: the Take mark, then the number. `pos` is the text baseline
## (as Art.text). Returns the width drawn.
static func take_amount(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, col: Color = P.VIOLET, centered: bool = false, mark_col: Color = Color(0, 0, 0, 0)) -> float:
	if size == P.FONT:   # the label size follows the Text size option, as Art.text does
		size = P.label_size()
	var h: float = digit_h(font, size)
	var mw: float = take_mark_w(font, size)
	var tw: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x: float = pos.x - (mw + tw) / 2.0 if centered else pos.x
	take_mark(ci, Vector2(x, pos.y - h), h, col if mark_col.a <= 0.0 else mark_col)
	text8(ci, font, Vector2(x + mw, pos.y), s, size, col)
	return mw + tw


## How tall a capital or digit stands in `font` at `size` (what reads as the line's height).
static func digit_h(font: Font, size: int) -> float:
	return round(clampf(font.get_ascent(size) * 0.8, size * 0.6, size * 1.4))


## How wide the Take jar beside an amount at `size` is (its gap included).
static func take_mark_w(font: Font, size: int) -> float:
	return maxf(1.0, round(digit_h(font, size) / 8.0)) * 8.0 + 1.0


## The baseline that sets a line of `font` at `size` visually centred on `mid_y` (capitals and
## digits: their tops and the baseline sit equally either side of it).
static func baseline_for(font: Font, size: int, mid_y: float) -> float:
	return round(mid_y + digit_h(font, size) / 2.0)


## The logo: every letter on its own roulette pocket, red and black in turn, with one green zero
## for the O. `u` scales it (1 = 34 px a letter); `at` gives each tile its own lift (the home
## screen's slow wave). Keep `u` a multiple of a third so the lettering stays pixel-exact.
static func logo(ci: CanvasItem, centre: Vector2, u: float = 1.0, lift := Callable()) -> void:
	var word := "ROULETTER"
	var pitch: float = roundf(34.0 * u)
	var tile := Vector2(pitch - maxf(1.0, roundf(u)), roundf(40.0 * u))
	var x0: float = roundf(centre.x - pitch * word.length() / 2.0)
	var y0: float = roundf(centre.y - tile.y / 2.0)
	var font := P.title_font()
	var size: int = maxi(8, int(roundf(24.0 * u / 8.0)) * 8)
	var lip: float = maxf(2.0, roundf(4.0 * u))
	for i in range(word.length()):
		var face: Color = P.GREEN if i == 1 else (P.RED if i % 2 == 0 else Color("#3a3358"))
		var r := Rect2(Vector2(x0 + i * pitch, y0 + (float(lift.call(i)) if lift.is_valid() else 0.0)), tile)
		rbox(ci, Rect2(r.position + Vector2(roundf(2.0 * u), lip), tile), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), int(maxf(2.0, 5.0 * u)))
		P.Chunk.block(ci.get_canvas_item(), r, face, face.darkened(0.45), Color("#120b20"), lip, int(maxf(2.0, 5.0 * u)), false, 0.4)
		var w: float = font.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at := Vector2(roundf(r.get_center().x - w / 2.0), baseline_for(font, size, r.get_center().y - lip / 2.0) + roundf(2.0 * u))
		ci.draw_string(font, at + Vector2(0, maxf(1.0, roundf(2.0 * u))), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.5))
		ci.draw_string(font, at, word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("#fff3d0"))


## Centred neon lettering in the title font with a soft glow. `on` < 1 dims it (flicker).
static func neon(ci: CanvasItem, centre: Vector2, s: String, size: int, col: Color, alpha: float = 1.0, on: float = 1.0) -> void:
	var font := P.title_font()
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := (centre - Vector2(w / 2.0, -size / 2.0)).round()
	var lit: Color = col.lerp(col.darkened(0.7), 1.0 - on)
	if on > 0.5:
		for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			ci.draw_string(font, p + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, 0.18 * alpha * on))
	ci.draw_string(font, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.6 * alpha))
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(lit, alpha))


## A ball skin's markings over the ball body (see Content.BALL_SKINS).
static func _skin_mark(ci: CanvasItem, c: Vector2, r: float, sk: Dictionary) -> void:
	var line := Color(sk.get("line", "#ffffff"))
	match sk.get("mark", ""):
		"stripe":
			ci.draw_rect(Rect2(c + Vector2(-r + 1, -maxf(1.0, r * 0.3)), Vector2(r * 2 - 2, maxf(1.0, r * 0.6))), Color(line, 0.85))
		"eight":   # a white spot with an 8 (just a dot on small balls)
			ci.draw_circle(c, maxf(0.8, r * 0.45), line, true, -1.0, false)
			if r >= 6.0:
				ci.draw_circle(c - Vector2(0, r * 0.12), r * 0.13, Color("#1a1a1e"), false, 1.0, false)
				ci.draw_circle(c + Vector2(0, r * 0.14), r * 0.16, Color("#1a1a1e"), false, 1.0, false)
		"veins":
			ci.draw_line(c + Vector2(-r * 0.7, -r * 0.2), c + Vector2(r * 0.1, r * 0.1), Color(line, 0.7), 1.0)
			ci.draw_line(c + Vector2(r * 0.1, r * 0.1), c + Vector2(r * 0.5, r * 0.6), Color(line, 0.5), 1.0)
		"glow":
			ci.draw_circle(c, maxf(0.7, r * 0.35), Color(line, 0.6), true, -1.0, false)
	if sk.has("sheen"):
		ci.draw_circle(c + Vector2(r * 0.25, r * 0.25), maxf(0.7, r * 0.4), Color(Color(sk.sheen), 0.45), true, -1.0, false)


# --- Table decor (Pawn Shop > TABLE DECOR, shown on the home screen's table) -------------------

const DECOR_COLS := {"k": "#141016", "w": "#f4efe6", "g": "#4caf50", "G": "#2e7d32", "r": "#d0343a", "R": "#8a1f24",
	"y": "#f2c14e", "Y": "#fff1a8", "b": "#9a6236", "B": "#5a3a1e", "o": "#ff8c2a", "c": "#bfe6ff", "C": "#5fa8d8",
	"p": "#ff8fb3", "t": "#c8643c", "T": "#8e4228", "s": "#c9d1dc", "S": "#6a7080", "v": "#b98cff", "V": "#5a3a9a"}
const DECOR_ART := {
	"fern": ["....g..g....", "..g.gg.g.g..", ".g.gGgGg.g..", "..gGggGgg...", ".g.gGggG.g..", "...ggGgg....",
		"....gGg.....", "..tttttttt..", "..TttttttT..", "...tttttt...", "...TttttT...", "....tttt...."],
	"cactus": [".....GG.....", "....GgGG....", "..G.GgGG....", "..GGGgGG.G..", "...GGgGGGG..", ".....gGG....",
		".....gGG....", "...rrrrrr...", "...RrrrrR...", "....rrrr....", "....RrrR....", "............"],
	"duck": ["............", "............", "......yyy...", ".....yyyky..", ".....yyyyyoo", ".....yyyy...",
		".yy.yyyyyy..", ".yyyyyyyyyy.", "..yyyyyyyyy.", "...yyyyyyy..", "....YYYYY...", "............"],
	"cocktail": [".........r..", "..cccccccc..", "..cpppppcc..", "...cpppcc...", "....cppc....", ".....cc.....",
		".....cc.....", ".....cc.....", ".....cc.....", "....cccc....", "...cccccc...", "............"],
	"dice": ["............", "............", ".rrrrr......", ".rwrrr......", ".rrrrr.rrrrr", ".rrrwr.rwrwr",
		".rrrrr.rrrrr", ".RRRRR.rwrwr", ".......rrrrr", ".......RRRRR", "............", "............"],
	"lucky_cat": [".w.....w....", ".ww...ww..w.", ".wwwwwww..w.", ".wkwwwkw.ww.", ".wwwpwww.w..", ".wwwwwww.w..",
		"..rryrr..w..", "..wwwwwwww..", "..wwyyyww...", "..wwyyyww...", "..wwwwwww...", "..BBBBBBB..."],
	"lucky_cat_down": [".w.....w....", ".ww...ww....", ".wwwwwww....", ".wkwwwkw....", ".wwwpwww....", ".wwwwwww.ww.",
		"..rryrr.ww..", "..wwwwwwww..", "..wwyyyww...", "..wwyyyww...", "..wwwwwww...", "..BBBBBBB..."],
	"teddy": [".bb.....bb..", ".bBbbbbbBb..", "..bbbbbbb...", "..bkbbbkb...", "..bbbBbbb...", "..bbBBBbb...",
		"...rrrrr....", "..bbbbbbbb..", ".bbbBBBbbbb.", ".bbbBBBbbbb.", "..bbbbbbbb..", "..bb....bb.."],
	"panda": [".kk.....kk..", ".kkwwwwwkk..", "..wwwwwww...", ".wkkwwwkkw..", ".wkwwwwwkw..", ".wwwwkwwww..",
		"..wwwwwww...", ".kkwwwwwkk..", "kkkwwwwwkkk.", "kkkwwwwwkkk.", ".kkwwwwwkk..", "..kk...kk..."],
	"fishbowl": ["............", "...cccccc...", "..c......c..", ".c.CCCCCC.c.", ".cCCCCCCCCc.", ".cCCCCCCCCc.",
		".cCCCCCCCCc.", ".cCCCCCCCCc.", ".cCCCCCgCCc.", "..cCCCgGCc..", "...cccccc...", "............"],
	"trophy": [".YYYYYYYY...", "yyyyyyyyyyy.", "y.yyyyyyy.y.", "y.yyYyyyy.y.", ".yyyyyyyyy..", "...yyyyy....",
		"....yyy.....", ".....y......", "....yyy.....", "...BBBBB....", "...ByyyB....", "...BBBBB...."],
	"horseshoe": ["............", "..ss....ss..", ".sSs....sSs.", ".ss......ss.", ".ss......ss.", ".ss......ss.",
		".sss....sss.", "..ssSssSss..", "...ssssss...", "............", "..BBBBBBBB..", ".BBBBBBBBBB."],
	"potted_clover": ["...gg..gg...", "..gGgggGgg..", "..ggGggGg...", "...gggggg...", "..gGgggGgg..", "..gggg.ggg..",
		"......g.....", ".....g......", "...tttttt...", "...TttttT...", "....tttt....", "............"],
	"money_plant": ["...y...y....", "..yYy.yYy...", "...yg.gy.y..", ".y..ggg.yYy.", "yYy.gGg..y..", ".y.g.g.g....",
		"...gGgGg....", "....ggg.....", "..tttttttt..", "..TttttttT..", "...tttttt...", "....TTTT...."],
	"crystal_ball": ["....vvvv....", "..vvVvvvvv..", ".vvVcvvvvvv.", ".vVcvvvVvvv.", ".vvvvvvvvVv.", ".vvvvvVvvvv.",
		"..vvvvvvvv..", "...vvvvvv...", "..yyyyyyyy..", ".yYyyyyyyYy.", ".BBBBBBBBBB.", "............"],
	"champagne": ["....wY......", "....GG......", "....GG......", "...GGGG.....", "..sGGGGs....", ".sscGGcss...",
		".sccccccs...", ".scccccsc...", ".sSssSssS...", ".ssssssss...", "..SSSSSS....", "............"],
	"slot_machine": ["...rrrrrr...", "..rRrrrrRr.k", "..rwwwwwwr.k", "..rwrwrwrr.k", "..rwwwwwwr.r", "..rrrrrrrr.k",
		"..ryyyyyyr.k", "..rrrrrrrrkk", "..RRRRRRRR..", "..RyyyyyyR..", "..RRRRRRRR..", "............"],
}


## A table decoration as a 12x12 pixel sprite centred on `c`, each pixel `s` across. `t` animates
## it: the lucky cat waves, the goldfish does laps, the duck bobs, the fern sways.
static func decor(ci: CanvasItem, id: String, c: Vector2, s: float, t: float = 0.0) -> void:
	var key := id
	if id == "lucky_cat" and fmod(t, 0.8) > 0.4:
		key = "lucky_cat_down"
	if not DECOR_ART.has(key):
		return
	var rows: Array = DECOR_ART[key]
	var o: Vector2 = (c - Vector2(6, 6) * s).round()
	if id == "duck":
		o.y += round(sin(t * 2.2) * s)
	var px := maxf(1.0, round(s))
	for y in range(12):
		var row: String = rows[y]
		var dx := 0.0
		if id == "fern" and y < 7:   # the fronds sway, the pot stays put
			dx = round(sin(t * 1.6 + y * 0.4) * (7 - y) * 0.12) * s
		for x in range(12):
			var ch: String = row[x]
			if ch != ".":
				ci.draw_rect(Rect2(o + Vector2(x * s + dx, y * s), Vector2(px, px)), Color(DECOR_COLS[ch]))
	if id == "fishbowl":   # the goldfish swims to and fro inside the bowl
		var fx: float = 5.0 + sin(t * 0.9) * 2.5
		var right: bool = cos(t * 0.9) > 0.0
		var fy: float = 5.0 + round(sin(t * 2.0) * 0.5)
		for p in ([[0, 0], [1, 0], [0, 1], [1, 1], [-1 if right else 2, 0], [-1 if right else 2, 1]]):
			var col: Color = Color("#ff8c2a") if p[0] in [0, 1] else Color("#ffb347")
			ci.draw_rect(Rect2(o + Vector2((fx + p[0]) * s, (fy + p[1]) * s), Vector2(px, px)), col)


## A Trick: a small playing card (cream face, violet border, a corner pip) with its glyph.
static func trick_card(ci: CanvasItem, id: String, c: Vector2, s: float = 1.0) -> void:
	var w: float = 9.0 * s
	var h: float = 12.0 * s
	var r := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h))
	ci.draw_rect(Rect2(r.position + Vector2(s, s), r.size), Color(0, 0, 0, 0.45))
	ci.draw_rect(r, Color("#a061e8"))
	var face := r.grow(-maxf(1.0, s))
	ci.draw_rect(face, Color("#f4ead5"))
	var ink := Color("#5a2a8a")
	var red := Color("#b8262d")
	ci.draw_rect(Rect2(face.position + Vector2(s * 0.5, s * 0.5), Vector2(s, s)), red)   # the corner pip
	var g := face.get_center() + Vector2(0, s * 0.5)
	var u: float = s
	match id:
		"tell":   # an eye
			var pts := PackedVector2Array()
			for i in range(16):
				var a: float = TAU * i / 16.0
				pts.append(g + Vector2(cos(a) * 3.2 * u, sin(a) * 1.8 * u))
			ci.draw_colored_polygon(pts, ink)
			ci.draw_circle(g, 1.2 * u, Color("#f4ead5"))
			ci.draw_circle(g, 0.7 * u, red)
		"sleeve":   # two wild chips
			ci.draw_circle(g + Vector2(-1.3, 0.8) * u, 1.8 * u, ink)
			ci.draw_circle(g + Vector2(1.3, -0.8) * u, 1.8 * u, red)
			ci.draw_circle(g + Vector2(1.3, -0.8) * u, 0.7 * u, Color("#f4ead5"))
		"hot":   # a flame over a square
			ci.draw_rect(Rect2(g + Vector2(-3.0, 0.5) * u, Vector2(6.0, 3.0) * u), ink)
			var fl := PackedVector2Array([g + Vector2(-2.2, 0.5) * u, g + Vector2(-1.6, -2.2) * u, g + Vector2(-0.6, -1.0) * u,
				g + Vector2(0.2, -3.6) * u, g + Vector2(1.2, -1.2) * u, g + Vector2(1.8, -2.4) * u, g + Vector2(2.2, 0.5) * u])
			ci.draw_colored_polygon(fl, Color("#ff7a2e"))
			ci.draw_circle(g + Vector2(0.0, -0.2) * u, 0.9 * u, Color("#ffd166"))
		"double":   # two stacked pips: x2
			ci.draw_rect(Rect2(g + Vector2(-2.5, -3.0) * u, Vector2(3.0, 3.0) * u), red)
			ci.draw_rect(Rect2(g + Vector2(-0.5, 0.0) * u, Vector2(3.0, 3.0) * u), ink)
		"second":   # a ball and its echo
			ci.draw_circle(g + Vector2(-1.2, 0.6) * u, 1.6 * u, Color(ink, 0.45))
			ci.draw_circle(g + Vector2(1.0, -0.6) * u, 1.6 * u, ink)
			ci.draw_circle(g + Vector2(0.6, -1.0) * u, 0.5 * u, Color("#f4ead5"))
		_:
			ci.draw_circle(g, 1.5 * u, ink)
