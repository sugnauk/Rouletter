extends RefCounted
## Procedural pixel art: casino chips, item icons, plaques. Everything is drawn with integer
## rects/circles onto any CanvasItem, so it stays crisp at the 640x360 base resolution.

const P := preload("res://scenes/ui/palette.gd")


## A casino chip: rim with edge spots, inner inlay, optional icon or value.
static func chip(ci: CanvasItem, c: Vector2, rad: float, col: Color, kind: String = "", value: int = 0, frozen: bool = false) -> void:
	c = c.round()
	ci.draw_circle(c + Vector2(0, 1), rad, col.darkened(0.55), true, -1.0, false)
	ci.draw_circle(c, rad, col, true, -1.0, false)
	# Edge spots: the stripes every real chip has.
	var spots := 6 if rad >= 5.0 else 4
	for i in range(spots):
		var a := TAU * i / spots + PI / spots
		var p := (c + Vector2(cos(a), sin(a)) * (rad - 1.2)).round()
		var spot: Color = P.CREAM if col.get_luminance() < 0.75 else P.RED
		if kind != "" and kind != "bet":   # items have gold edge spots, money has cream ones
			spot = P.GOLD if col.get_luminance() < 0.6 else P.WOOD_DARK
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
		ci.draw_line(c - Vector2(rad, rad), c + Vector2(rad, rad), P.CYAN, 1.0, false)
		ci.draw_line(c + Vector2(-rad, rad), c + Vector2(rad, -rad), P.CYAN, 1.0, false)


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
	return P.CREAM


## Pixel sprites for items that used to be lettered tiles: 12 rows of 12 characters.
## Colours: see SPRITE_COLOURS ('.' is transparent).
const SPRITES := {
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
	"open_house": [".....rr.....", "....rrrr....", "...rrrrrr...", "..rrrrrrrr..", ".rrrrrrrrrr.", "..bbbbbbbb..", "..bwwbbyyb..", "..bwwbbyyb..", "..bbbbbyyb..", "..bbbbbyyb..", "..bbbbbyyb..", "yyyyyyyyyyyy"],
	"ivory_tower": [".....ww.....", "....wwww....", "....wkkw....", "....wwww....", "...wwwwww...", "...wwkkww...", "...wwwwww...", "...wwkkww...", "..wwwwwwww..", "..wwwkkwww..", "..wwwwwwww..", "dddddddddddd"],
	"standing_ovation": ["............", ".y...y...y..", "yyy.yyy.yyy.", ".y...y...y..", "............", "..pp.pp.pp..", ".pppppppppp.", ".pppppppppp.", "..pppppppp..", "..pp.pp.pp..", "..pp.pp.pp..", "............"],
	"house_odds": ["............", "GGGGGGGGGGGG", "GwwGGyyGGwwG", "GwwGGyyGGwwG", "GGGGGGGGGGGG", "GrrGGkkGGrrG", "GrrGGkkGGrrG", "GGGGGGGGGGGG", "....yyyy....", "...y....y...", "...y.yy.y...", "....yyyy...."],
	"odds_maker": ["............", "..yyyyyyyy..", ".yykkkkkkyy.", ".yk.rrrr.ky.", ".yk.r..r.ky.", ".yk.rrrr.ky.", ".yk.r..r.ky.", ".yk.r..r.ky.", ".yykkkkkkyy.", "..yyyyyyyy..", "....G..G....", "...GGGGGG..."],
	"keystone": ["....yyyy....", "...yggggy...", "..yggggggy..", "..ywwwwwwy..", "..yggggggy..", "..ywwwwwwy..", "..yggggggy..", "..ywwwwwwy..", "..yggggggy..", "..yyyyyyyy..", "............", "............"],
	"wind_up": ["............", "....kkkk....", "...k.yy.k...", "..k.y..y.k..", "..k.y.yy.k..", "..k..yy..k..", "...k....k...", "....kkkk....", ".....kk.....", "....kkkk....", "...kk..kk...", "............"],
	"high_rise": [".....y......", ".....k......", "....kkk.....", "....kwk.....", "...kkkkk....", "...kwkwk....", "...kkkkk....", "..kkwkwkk...", "..kkkkkkk...", "..kwkwkwk...", "..kkkkkkk...", "dddddddddddd"],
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
	"patron": ["............", "...kkkkkk...", "...kkkkkk...", "...kkkkkk...", "...kkkkkk...", "...rrrrrr...", "...kkkkkk...", "kkkkkkkkkkkk", ".kkkkkkkkkk.", "............", "............", "............"],
	"late_bloomer": ["....pppp....", "...pppppp...", "..ppyyyypp..", "..ppyyyypp..", "...pppppp...", "....pppp....", ".....GG.....", "..GG.GG.....", "...GGGG.....", ".....GG.....", ".....GG.....", "....bbbb...."],
	"veterans": ["..rr....rr..", "...rr..rr...", "....rrrr....", ".....rr.....", "....gggg....", "...gyyyyg...", "..gyyyyyyg..", "..gyywwyyg..", "..gyyyyyyg..", "...gyyyyg...", "....gggg....", "............"],
	"outside_connection": ["............", "..gggg......", ".g....g.....", ".g..gggggg..", ".g..g.g...g.", "..gggg.g..g.", ".......g..g.", ".......gggg.", "............", "............", "............", "............"],
	"inside_track": ["rrrrrrrrrrrr", "r..........r", "r.wwwwwwww.r", "r.w......w.r", "r.w.cccc.w.r", "r.w.cccc.w.r", "r.w.cccc.w.r", "r.w......w.r", "r.wwwwwwww.r", "r..........r", "rrrrrrrrrrrr", "............"],
	"colour_coded": ["....rrkk....", "..rrrrkkkk..", ".rrrrrkkkkk.", ".rrrrrkkkkk.", "rrrrrrkkkkkk", "rrrrrrkkkkkk", "rrrrrrkkkkkk", "rrrrrrkkkkkk", ".rrrrrkkkkk.", ".rrrrrkkkkk.", "..rrrrkkkk..", "....rrkk...."],
	"rainy_day": [".....c......", "...BBBBBB...", "..BBBBBBBB..", ".BBBBBBBBBB.", "BBBBBBBBBBBB", ".c...dd..c..", ".....dd.....", ".c...dd..c..", ".....dd.....", ".....dd.....", "...d.dd.....", "....dd......"],
}
const SPRITE_COLOURS := {"k": "#1a1410", "w": "#f4ead5", "g": "#b8862b", "y": "#f2c14e", "r": "#c0392b",
	"G": "#3fae5a", "c": "#5fd3d3", "v": "#b07ad9", "b": "#7a4e2a", "d": "#8a8a8a", "p": "#f4a3c0",
	"o": "#e9894a", "B": "#3f6fd1"}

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
}


## A small pixel icon (12x12 at scale 1). `tiny` = draw a 6x6 glyph for inside chips.
## Items icon() draws by hand (the rest come from SPRITES). Every item needs one or the other.
const DRAWN := [
	"ace", "bet", "black_cat", "black_tie", "bridge", "call_bets", "cash", "collector", "comped", "compounding", "cornerstone", "croupier",
	"crown", "dealer_signature", "diamond", "double_felt", "echo", "en_prison", "fat_box", "gilded", "gold_trim", "green_thumb", "hedge",
	"high_society", "hot", "hot_hand", "insurance", "jar", "kingmaker", "la_partage", "lamp", "last_call", "ledger", "link", "loan",
	"lucky_colour", "magnet", "magnetized", "mint", "mirror", "momentum", "penny", "perm", "pinned", "porch_light", "red_herring",
	"red_streak", "rent_control", "repeat_box", "reroll", "respin", "satin_gloves", "sentinel", "sevens", "signpost", "silk", "snowball",
	"spin", "split_decision", "spoke", "stack", "street_light", "sweet_spot", "thirteen", "tip_jar", "twin_square", "wheel_spoke",
	"wildcard_zero"
]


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
	if tiny:
		_tiny(ci, id, c)
		return
	var o := c - Vector2(6, 6) * s
	var R := func(x: int, y: int, w: int, h: int, col: Color):
		ci.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(w, h) * s), col)
	match id:
		"perm":
			chip(ci, c, 5.5 * s, P.GOLD)
			R.call(5, 4, 2, 4, P.WOOD_DARK)
			R.call(4, 5, 4, 2, P.WOOD_DARK)
		"bet":
			chip(ci, c, 5.5 * s, P.CREAM)
		"magnet":
			R.call(2, 2, 3, 7, P.RED)
			R.call(7, 2, 3, 7, P.RED)
			R.call(2, 8, 8, 3, P.RED)
			R.call(2, 2, 3, 2, P.CREAM)
			R.call(7, 2, 3, 2, P.CREAM)
		"compounding":
			R.call(5, 3, 2, 8, P.GOOD)
			R.call(3, 5, 6, 2, P.GOOD)
			R.call(4, 4, 4, 1, P.GOOD)
			R.call(5, 2, 2, 1, P.GOOD)
			R.call(2, 10, 8, 1, P.GOOD.darkened(0.3))
		"croupier":
			R.call(6, 1, 1, 8, P.WOOD)
			R.call(2, 8, 9, 2, P.LINE)
			for x in [2, 4, 6, 8, 10]:
				R.call(x, 10, 1, 2, P.LINE)
		"wildcard_zero":
			ci.draw_circle(c, 5 * s, Color("#2ec4b6"), false, 2.0 * s, false)
			R.call(5, 0, 2, 2, P.GOLD)
			R.call(5, 10, 2, 2, P.GOLD)
		"mint":
			ci.draw_circle(c, 5.5 * s, P.GOLD, true, -1.0, false)
			ci.draw_circle(c, 4.0 * s, P.GOLD.darkened(0.25), false, 1.0, false)
			R.call(5, 3, 2, 6, P.WOOD_DARK)
			R.call(4, 4, 4, 1, P.WOOD_DARK)
			R.call(4, 7, 4, 1, P.WOOD_DARK)
		"respin":
			ci.draw_arc(c, 4.5 * s, 0.6, TAU - 0.3, 14, P.CYAN, 2.0 * s, false)
			R.call(8, 1, 3, 3, P.CYAN)
		"ledger":
			R.call(2, 1, 8, 10, Color("#8a5a2b"))
			R.call(3, 2, 6, 8, P.CREAM)
			for y in [3, 5, 7]:
				R.call(4, y, 4, 1, P.DIM)
		"collector":
			for i in range(3):
				R.call(2, 8 - i * 3, 8, 2, [P.RED, P.CREAM, P.GOLD][i])
				R.call(2, 10 - i * 3, 8, 1, Color(0, 0, 0, 0.4))
		"gilded":
			R.call(1, 5, 10, 5, P.GOLD)
			R.call(3, 3, 6, 2, P.GOLD.lightened(0.3))
			R.call(2, 6, 2, 1, P.CREAM)
		"hot":
			R.call(4, 2, 4, 9, P.DANGER)
			R.call(2, 5, 8, 6, P.DANGER)
			R.call(4, 6, 4, 5, P.GOLD)
			R.call(5, 8, 2, 3, P.CREAM)
		"link":
			ci.draw_arc(c - Vector2(2.5, 0) * s, 3 * s, 0, TAU, 12, P.CYAN, 1.5 * s, false)
			ci.draw_arc(c + Vector2(2.5, 0) * s, 3 * s, 0, TAU, 12, P.CYAN, 1.5 * s, false)
		"double_felt":
			R.call(1, 4, 6, 6, P.FELT.lightened(0.3))
			R.call(5, 2, 6, 6, P.GOOD)
		"pinned":
			ci.draw_circle(c - Vector2(0, 2) * s, 3.5 * s, P.VIOLET, true, -1.0, false)
			R.call(5, 6, 2, 6, P.LINE)
		"la_partage":
			ci.draw_circle(c, 5 * s, P.CREAM, true, -1.0, false)
			R.call(6, 1, 5, 10, P.PANEL)
			R.call(6, 1, 1, 10, P.GOLD)
		"red_streak":
			for i in range(3):
				R.call(1 + i * 4, 8 - i * 3, 3, 3 + i * 3, P.RED.lightened(0.1 * i))
		"rent_control":
			R.call(2, 5, 8, 6, P.WOOD)
			R.call(3, 3, 6, 2, P.WOOD.lightened(0.2))
			R.call(5, 1, 2, 2, P.WOOD.lightened(0.2))
			R.call(5, 7, 2, 4, P.BLACK)
		"thirteen":
			ci.draw_circle(c, 5.5 * s, P.BLACK, true, -1.0, false)
			R.call(3, 4, 1, 4, P.GOLD)
			R.call(5, 4, 3, 1, P.GOLD)
			R.call(7, 5, 1, 1, P.GOLD)
			R.call(6, 6, 2, 1, P.GOLD)
			R.call(7, 7, 1, 1, P.GOLD)
			R.call(5, 8, 3, 1, P.GOLD)
		"en_prison":
			R.call(1, 1, 10, 10, P.PANEL_HI)
			for x in [2, 5, 8]:
				R.call(x, 1, 2, 10, P.DIM)
		"hot_hand":
			R.call(3, 4, 6, 7, Color("#d9a47a"))
			for x in [3, 5, 7]:
				R.call(x, 1, 2, 4, Color("#d9a47a"))
			R.call(9, 5, 2, 3, Color("#d9a47a"))
			R.call(2, 10, 8, 1, P.DANGER)
		"bridge":
			# Two squares joined across a line.
			R.call(1, 4, 4, 4, P.CREAM)
			R.call(7, 4, 4, 4, P.CREAM)
			R.call(4, 5, 4, 2, P.GOLD)
		"kingmaker":
			# A crown.
			R.call(2, 6, 8, 4, P.GOLD)
			R.call(2, 3, 2, 3, P.GOLD)
			R.call(5, 2, 2, 4, P.GOLD)
			R.call(8, 3, 2, 3, P.GOLD)
			R.call(5, 7, 2, 2, P.RED)
		"cornerstone":
			# A square with its four corners lit.
			R.call(2, 2, 8, 8, P.FELT.lightened(0.2))
			for p in [[1, 1], [9, 1], [1, 9], [9, 9]]:
				R.call(p[0], p[1], 2, 2, P.GOLD)
		"split_decision":
			# A square split down the middle.
			R.call(1, 3, 4, 6, P.RED)
			R.call(7, 3, 4, 6, P.BLACK.lightened(0.3))
			R.call(5, 2, 2, 8, P.GOLD)
		"momentum":
			# Three chevrons speeding up.
			for i in range(3):
				R.call(1 + i * 4, 3, 2, 2, P.CYAN.darkened(0.3 - i * 0.15))
				R.call(2 + i * 4, 5, 2, 2, P.CYAN.darkened(0.3 - i * 0.15))
				R.call(1 + i * 4, 7, 2, 2, P.CYAN.darkened(0.3 - i * 0.15))
		"street_light":
			R.call(5, 2, 2, 9, P.DIM)
			R.call(3, 1, 6, 2, P.DIM)
			R.call(3, 3, 2, 2, P.GOLD)
			R.call(1, 5, 4, 1, Color(P.GOLD, 0.5))
			R.call(3, 10, 6, 1, P.DIM)
		"red_herring":
			R.call(2, 4, 7, 4, P.RED)
			R.call(9, 3, 2, 6, P.RED.darkened(0.2))
			R.call(3, 5, 1, 1, P.CREAM)
		"jar":
			R.call(3, 2, 6, 1, P.WOOD)
			R.call(2, 3, 8, 8, Color("#6fa8c8"))
			R.call(3, 7, 6, 3, P.GOLD)
			R.call(3, 4, 1, 5, Color(1, 1, 1, 0.5))
		"hedge":
			for x in [1, 4, 7]:
				R.call(x, 3, 4, 7, P.GOOD.darkened(0.3))
			R.call(1, 9, 10, 2, P.WOOD)
		"wheel_spoke":
			ci.draw_arc(c, 4.5 * s, 0, TAU, 16, P.CREAM, 1.0 * s, false)
			R.call(5, 1, 2, 10, P.CREAM)
			R.call(1, 5, 10, 2, P.CREAM)
			R.call(5, 5, 2, 2, P.GOLD)
		"echo":
			for i in range(3):
				ci.draw_arc(c, (1.5 + i * 1.8) * s, 0, TAU, 14, Color(P.CYAN, 1.0 - i * 0.3), 1.0 * s, false)
		"ace":
			R.call(2, 1, 8, 10, P.CREAM)
			R.call(5, 3, 2, 2, P.BLACK)
			R.call(4, 5, 4, 2, P.BLACK)
			R.call(5, 7, 2, 2, P.BLACK)
			R.call(3, 2, 1, 1, P.BLACK)
		"tip_jar":
			R.call(3, 4, 6, 7, Color("#6fa8c8"))
			R.call(3, 3, 6, 1, P.WOOD)
			R.call(4, 7, 2, 2, P.GOLD)
			R.call(6, 8, 2, 2, P.GOLD.darkened(0.2))
			R.call(4, 1, 4, 2, P.GOOD)
		"green_thumb":
			R.call(5, 5, 2, 6, P.GOOD.darkened(0.3))
			R.call(2, 3, 4, 3, P.GOOD)
			R.call(6, 2, 4, 3, P.GOOD)
		"signpost":
			R.call(5, 3, 2, 8, P.WOOD)
			R.call(1, 2, 8, 2, P.GOLD.darkened(0.2))
			R.call(4, 5, 7, 2, P.GOLD.darkened(0.4))
		"diamond":
			R.call(5, 1, 2, 2, Color("#9ad7ff"))
			R.call(3, 3, 6, 2, Color("#9ad7ff"))
			R.call(2, 5, 8, 2, Color("#6cb6e8"))
			R.call(4, 7, 4, 2, Color("#4a90c8"))
			R.call(5, 9, 2, 2, Color("#4a90c8"))
		"magnetized":
			R.call(1, 1, 10, 10, P.FELT.lightened(0.2))
			R.call(3, 3, 2, 5, P.RED)
			R.call(7, 3, 2, 5, P.RED)
			R.call(3, 7, 6, 2, P.RED)
		"twin_square":
			R.call(1, 3, 4, 6, P.RED)
			R.call(7, 3, 4, 6, P.RED)
			R.call(5, 5, 2, 2, P.GOLD)
		"spoke":
			R.call(1, 1, 10, 10, P.FELT.lightened(0.2))
			ci.draw_arc(c, 3.5 * s, 0, TAU, 12, P.GOLD, 1.0 * s, false)
			R.call(5, 2, 2, 8, P.GOLD.darkened(0.3))
		"gold_trim":
			R.call(1, 3, 10, 6, P.FELT)
			ci.draw_rect(Rect2(o + Vector2(1, 3) * s, Vector2(10, 6) * s), P.GOLD, false, 1.0 * s)
		"fat_box":
			R.call(1, 2, 10, 8, P.FELT)
			R.call(3, 4, 6, 4, P.GOLD)
		"repeat_box":
			R.call(1, 3, 10, 6, P.FELT)
			R.call(3, 5, 2, 2, P.CREAM)
			R.call(7, 5, 2, 2, P.CREAM)
		"lucky_colour":
			R.call(1, 3, 5, 6, P.RED)
			R.call(6, 3, 5, 6, P.BLACK.lightened(0.3))
			R.call(5, 1, 2, 2, P.GOLD)
		"black_cat":
			# A sitting black cat with gold eyes.
			R.call(3, 4, 6, 7, Color("#141418"))
			R.call(3, 2, 2, 2, Color("#141418"))
			R.call(7, 2, 2, 2, Color("#141418"))
			R.call(4, 5, 1, 1, P.GOLD)
			R.call(7, 5, 1, 1, P.GOLD)
			R.call(9, 8, 2, 1, Color("#141418"))
			R.call(10, 6, 1, 2, Color("#141418"))
		"penny":
			ci.draw_circle(c, 4.5 * s, Color("#b87333"), true, -1.0, false)
			ci.draw_circle(c, 3.0 * s, Color("#d08a4a"), true, -1.0, false)
			R.call(5, 4, 2, 4, Color("#7a4a20"))
		"snowball":
			ci.draw_circle(c + Vector2(0, 1) * s, 4.5 * s, P.CREAM, true, -1.0, false)
			R.call(4, 4, 2, 1, Color.WHITE)
			R.call(3, 9, 6, 1, P.CYAN.darkened(0.3))
		"sentinel":
			# A shield with a zero on it.
			R.call(3, 2, 6, 6, P.GREEN)
			R.call(4, 8, 4, 2, P.GREEN)
			R.call(5, 10, 2, 1, P.GREEN)
			R.call(5, 4, 2, 3, P.CREAM)
			R.call(5, 5, 2, 1, P.GREEN)
		"crown":
			R.call(1, 7, 10, 3, P.GOLD)
			R.call(1, 4, 2, 3, P.GOLD)
			R.call(5, 3, 2, 4, P.GOLD)
			R.call(9, 4, 2, 3, P.GOLD)
			R.call(2, 9, 8, 1, P.CYAN)
		"lamp":
			R.call(4, 1, 4, 1, P.WOOD)
			R.call(3, 2, 6, 4, P.GOLD.lightened(0.2))
			R.call(5, 6, 2, 4, P.WOOD)
			R.call(3, 10, 6, 1, P.WOOD)
			R.call(1, 7, 1, 1, P.GOLD)
			R.call(10, 7, 1, 1, P.GOLD)
		"silk":
			for i in range(4):
				R.call(1 + i * 3, 2 + (i % 2), 2, 8, Color("#c08ad8").lightened(0.1 * i))
		"sweet_spot":
			ci.draw_circle(c, 5 * s, P.RED.lightened(0.2), false, 1.0 * s, false)
			ci.draw_circle(c, 3 * s, P.GOLD, false, 1.0 * s, false)
			R.call(5, 5, 2, 2, P.CREAM)
		"last_call":
			# A clock nearly at midnight.
			ci.draw_circle(c, 5 * s, P.CREAM, true, -1.0, false)
			ci.draw_circle(c, 4 * s, P.PANEL, true, -1.0, false)
			R.call(5, 2, 2, 4, P.CREAM)
			R.call(6, 5, 3, 1, P.RED)
		"comped":
			# A cocktail glass.
			R.call(1, 2, 10, 1, P.CREAM)
			R.call(2, 3, 8, 1, P.CYAN.darkened(0.2))
			R.call(3, 4, 6, 1, P.CYAN.darkened(0.2))
			R.call(4, 5, 4, 1, P.CYAN.darkened(0.2))
			R.call(5, 6, 2, 4, P.CREAM)
			R.call(3, 10, 6, 1, P.CREAM)
			R.call(8, 1, 2, 2, P.RED)
		"insurance":
			# An umbrella.
			R.call(2, 3, 8, 2, P.GOOD)
			R.call(1, 5, 10, 1, P.GOOD)
			R.call(5, 5, 1, 5, P.CREAM)
			R.call(4, 9, 1, 1, P.CREAM)
		"high_society":
			# A top hat.
			R.call(3, 2, 6, 6, Color("#141418"))
			R.call(3, 6, 6, 1, P.RED)
			R.call(1, 8, 10, 2, Color("#141418"))
		"black_tie":
			# A bow tie.
			R.call(1, 4, 4, 4, Color("#141418"))
			R.call(7, 4, 4, 4, Color("#141418"))
			R.call(5, 5, 2, 2, Color("#2a2a33"))
			R.call(2, 5, 1, 1, P.CREAM.darkened(0.4))
		"mirror":
			# A hand mirror: two halves of one number.
			R.call(2, 2, 8, 8, P.CYAN.darkened(0.2))
			R.call(3, 3, 3, 6, P.CREAM)
			R.call(6, 3, 3, 6, P.CYAN.lightened(0.4))
			R.call(5, 10, 2, 2, P.WOOD)
		"porch_light":
			# A lamp casting light to both sides.
			R.call(5, 1, 2, 2, P.WOOD)
			R.call(4, 3, 4, 4, P.GOLD)
			R.call(5, 7, 2, 4, P.WOOD)
			R.call(1, 4, 2, 1, P.GOLD.darkened(0.2))
			R.call(9, 4, 2, 1, P.GOLD.darkened(0.2))
			R.call(1, 6, 2, 1, P.GOLD.darkened(0.4))
			R.call(9, 6, 2, 1, P.GOLD.darkened(0.4))
		"sevens":
			# A gold 7.
			R.call(2, 2, 8, 2, P.GOLD)
			R.call(7, 4, 2, 2, P.GOLD)
			R.call(6, 6, 2, 2, P.GOLD)
			R.call(5, 8, 2, 3, P.GOLD)
		"satin_gloves":
			# A white glove.
			R.call(3, 5, 6, 6, P.CREAM)
			for i in range(4):
				R.call(3 + i * 2 - (1 if i == 0 else 0), 1 + (i % 2), 1 + (1 if i == 0 else 0), 4, P.CREAM)
			R.call(3, 9, 6, 1, P.DIM)
		"loan":
			# A banknote with an IOU stripe.
			R.call(1, 3, 10, 6, P.GOOD.darkened(0.3))
			R.call(2, 4, 8, 4, P.GOOD.darkened(0.1))
			R.call(4, 5, 4, 2, P.WOOD_DARK)
			R.call(1, 9, 10, 1, P.CYAN)
		"dealer_signature":
			R.call(2, 9, 9, 1, P.CREAM)
			for i in range(5):
				R.call(2 + i * 2, 6 - (i % 2) * 2, 2, 2, P.CREAM)
			R.call(9, 1, 2, 6, P.GOLD)
		"call_bets":
			ci.draw_arc(c, 5 * s, -PI, 0, 10, P.GOLD, 2.0 * s, false)
			R.call(5, 5, 2, 6, P.GOLD)
		"reroll":
			# Refresh symbol: an open circular arrow, arrowhead at the top right.
			ci.draw_arc(c, 4 * s, -PI * 0.1, PI * 1.5, 16, P.CREAM, 2.0 * s, false)
			var e := c + Vector2(0, -4) * s
			ci.draw_colored_polygon(PackedVector2Array([e + Vector2(0, -3) * s, e + Vector2(0, 3) * s, e + Vector2(3.5, 0) * s]), P.CREAM)
		"stack":
			for i in range(4):
				R.call(2, 9 - i * 2, 8, 2, [P.CREAM, P.RED, P.CREAM, P.RED][i])
		"cash":
			ci.draw_circle(c, 5.5 * s, P.GOLD, true, -1.0, false)
			R.call(5, 3, 2, 6, P.WOOD_DARK)
		"spin":
			ci.draw_circle(c, 4 * s, P.CREAM, true, -1.0, false)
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
				ci.draw_circle(c, 5 * s, P.CREAM, true, -1.0, false)


## A ball from the bag, in its own look, radius `r` at `c`. `eng` marks its engraving.
## `t` animates the shimmer (seconds). Plain Ivory is cream with a soft shine.
static func ball(ci: CanvasItem, c: Vector2, r: float, kind: String, eng: String = "", t: float = 0.0) -> void:
	if eng != "":   # enchanted: a halo in the enchant's rarity colour, breathing
		var er: String = preload("res://core/content.gd").ENCHANTS.get(eng, {}).get("rarity", "common")
		var hc: Color = {"common": P.VIOLET, "rare": P.CYAN, "legendary": P.GOLD}.get(er, P.VIOLET)
		var tt: float = Time.get_ticks_msec() / 1000.0 if t == 0.0 else t
		var br: float = 0.5 + 0.5 * sin(tt * 3.0 + c.x * 0.1)
		ci.draw_circle(c, r + 2.5 + br, Color(hc, 0.18 + 0.12 * br), true, -1.0, false)
		ci.draw_circle(c, r + 1.2, Color(hc, 0.35), true, -1.0, false)
	var base := Color("#f4ead5")
	var rim := Color("#9a8f80")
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
		# The shine, top left.
		ci.draw_circle(c - Vector2(r * 0.35, r * 0.35), maxf(0.8, r * 0.28), Color(1, 1, 1, 0.75 if kind != "ghost" else 0.4), true, -1.0, false)
	if eng != "":   # an engraving: a little gold band, and on big balls its own mark
		ci.draw_arc(c, r + 0.5, PI * 0.15, PI * 0.85, 8, P.GOLD, 1.0)
		if r >= 7.0:
			_eng_mark(ci, c, r, eng)
		else:
			ci.draw_rect(Rect2(c + Vector2(r * 0.45, r * 0.35), Vector2(2, 2)), P.GOLD.lightened(0.3))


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
			R.call(-2, -3, 5, 4, P.GOLD.darkened(0.2))
			R.call(-1, 1, 3, 1, P.GOLD.darkened(0.2))
			R.call(0, 2, 1, 1, P.GOLD.darkened(0.2))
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
			R.call(-2, -2, 4, 4, P.GOLD)
			R.call(-1, -1, 2, 2, P.GOLD.lightened(0.5))
		"lucky_zero":
			ci.draw_arc(c, 2.5 * u, 0, TAU, 10, P.GOOD, 1.0 * u)
		"straight_shooter":
			R.call(-3, 0, 7, 1, ink)
			R.call(2, -1, 1, 3, ink)
		"compound":   # Veteran: a little star medal
			R.call(0, -3, 1, 1, P.GOLD)
			R.call(-1, -2, 3, 1, P.GOLD)
			R.call(-3, -1, 7, 1, P.GOLD)
			R.call(-2, 0, 5, 1, P.GOLD)
			R.call(-2, 1, 2, 1, P.GOLD)
			R.call(1, 1, 2, 1, P.GOLD)
		"infinity":
			ci.draw_arc(c + Vector2(-1.5, 0) * u, 1.6 * u, 0, TAU, 8, P.GOLD, 1.0)
			ci.draw_arc(c + Vector2(1.5, 0) * u, 1.6 * u, 0, TAU, 8, P.GOLD, 1.0)
		"gilded_ball":
			R.call(-3, 1, 7, 2, P.GOLD)
		"fever":
			R.call(-1, -3, 2, 5, Color("#ff5d3d"))
			R.call(-2, 0, 4, 2, Color("#ffb347"))
		"echo":
			ci.draw_arc(c, 1.5 * u, 0, TAU, 8, P.CYAN, 1.0)
			ci.draw_arc(c, 3.0 * u, -0.8, 0.8, 6, P.CYAN, 1.0)
		"hex":
			R.call(-3, -3, 1, 1, P.VIOLET)
			R.call(2, -3, 1, 1, P.VIOLET)
			R.call(-1, -1, 2, 2, P.VIOLET)
			R.call(-3, 2, 1, 1, P.VIOLET)
			R.call(2, 2, 1, 1, P.VIOLET)
		"crowd":
			for dx in [-2, 0, 2]:
				R.call(dx, -1, 1, 2, ink)
		"royal":
			R.call(-3, 0, 7, 2, P.GOLD)
			R.call(-3, -2, 1, 2, P.GOLD)
			R.call(0, -3, 1, 3, P.GOLD)
			R.call(3, -2, 1, 2, P.GOLD)
		"jackpot_charm":
			R.call(-1, -3, 2, 6, P.GOLD)
			R.call(-3, -1, 6, 2, P.GOLD)


static func _tiny(ci: CanvasItem, id: String, c: Vector2) -> void:
	face(ci, id, c)


## An item's 5x5 felt-size picture (MINI), centred on `c`. Anything without one gets a dot.
static func face(ci: CanvasItem, id: String, c: Vector2, s: int = 1) -> void:
	var o := c.round() - (Vector2(5, 5) if s == 2 else Vector2(2, 2))
	if not MINI.has(id):
		ci.draw_rect(Rect2(o + Vector2(1, 1) * s, Vector2(3, 3) * s), P.CREAM)
		return
	var rows: Array = MINI[id]
	for y in range(5):
		var row: String = rows[y]
		for x in range(5):
			if row[x] != ".":
				ci.draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(s, s)), Color(SPRITE_COLOURS[row[x]]))


## A brass plaque background.
static var _rbox_cache := {}


## A rounded box drawn by hand: pixel-stepped corners (crisp, no blur), a fill (alpha 0 = none)
## and a border (alpha 0 = none). Styles are cached, so it's cheap to call every frame.
## The house card: a rounded dark plaque with a soft glow, an `accent` frame, a fine inner rule
## and a pip in each corner (red for hearts and diamonds, cream for spades and clubs). The
## loading card, the Cage's windows and the item cards all use it, so the game reads as one set.
static func card(ci: CanvasItem, r: Rect2, accent: Color, a: float = 1.0, radius: int = 6, pips: bool = true, fill: Color = Color(0.05, 0.03, 0.04, 0.94)) -> void:
	for g in range(3):
		rbox(ci, r.grow(5 - g * 2), Color(accent, 0.05 * a), Color(0, 0, 0, 0), radius + 2)
	rbox(ci, r, Color(fill, fill.a * a), Color(accent, 0.9 * a), radius)
	rbox(ci, r.grow(-3), Color(0, 0, 0, 0), Color(accent, 0.22 * a), maxi(2, radius - 2))
	ci.draw_rect(Rect2(r.position.x + radius, r.position.y + 1, r.size.x - radius * 2, 1), Color(1, 1, 1, 0.06 * a))
	if pips and r.size.x > 40 and r.size.y > 30:
		var at := [r.position + Vector2(7, 7), Vector2(r.end.x - 8, r.position.y + 7), Vector2(r.position.x + 7, r.end.y - 8), r.end - Vector2(8, 8)]
		for k in range(4):
			var pc: Color = P.RED if k in [1, 2] else P.CREAM
			ci.draw_rect(Rect2(at[k], Vector2(2, 2)), Color(pc, 0.6 * a))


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


## A plaque: dark lacquer with a brass hairline and brass corner studs (`dark` = deeper still).
static func plaque(ci: CanvasItem, r: Rect2, dark: bool = false) -> void:
	var base := Color("#100d14") if dark else Color("#1a1520")
	var brass := Color("#a07c42")
	rbox(ci, r, Color(0, 0, 0, 0.85), Color(0, 0, 0, 0), 4)
	rbox(ci, r.grow(-1), base, brass, 3)
	ci.draw_rect(Rect2(r.position + Vector2(4, 2), Vector2(r.size.x - 8, 1)), Color(1, 0.9, 0.7, 0.08))
	for p in [r.position + Vector2(3, 3), Vector2(r.end.x - 5, r.position.y + 3),
			Vector2(r.position.x + 3, r.end.y - 5), r.end - Vector2(5, 5)]:
		ci.draw_rect(Rect2(p, Vector2(2, 2)), P.GOLD.darkened(0.15))


## Text with a 1px drop shadow.
static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, col: Color, centered: bool = false) -> void:
	var p := pos
	if centered:
		p.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0
	p = p.round()
	ci.draw_string(font, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.7 * col.a))
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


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


# --- Table decor (Pawn Shop > TABLE DECOR, shown on the home screen's table) -------------------

const DECOR_COLS := {"k": "#141016", "w": "#f4efe6", "g": "#4caf50", "G": "#2e7d32", "r": "#d0343a", "R": "#8a1f24",
	"y": "#f2c14e", "Y": "#fff1a8", "b": "#9a6236", "B": "#5a3a1e", "o": "#ff8c2a", "c": "#bfe6ff", "C": "#5fa8d8",
	"p": "#ff8fb3", "t": "#c8643c", "T": "#8e4228"}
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
