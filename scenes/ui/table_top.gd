extends Control
## The casino table under the wheel and the felt: one cloth top (the equipped cloth, with the felt's
## fine nap and the lamp's pool of light), a wood edge in the wheel finish's tones, a padded leather
## armrest along the near side, and a recessed wooden well the wheel sits in. Pixel art, lit from the
## top left like the wheel. The betting layout is printed on this cloth (FeltView.on_table).

const P := preload("res://scenes/ui/palette.gd")
const FeltView := preload("res://scenes/ui/felt_view.gd")

var top := Rect2()          ## the table's cloth, edge included (screen coordinates)
var well := Vector3.ZERO    ## the wheel's well: centre x, centre y, radius (0: none)
var cloth := Color("#0f5233")
const EDGE := 3.0           ## the wood edge on the far side and the ends
const ARM := 7.0            ## the padded armrest on the near side


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The cloth inside the edge and armrest (where the lamp's light falls).
func cloth_rect() -> Rect2:
	return Rect2(top.position + Vector2(EDGE, EDGE), top.size - Vector2(EDGE * 2.0, EDGE + ARM))


func _draw() -> void:
	if top.size == Vector2.ZERO:
		return
	var L: Dictionary = P.finish_look()
	var wood := Color(L.wood)
	var dark := Color(L.dark)
	var metal := Color(L.metal) if L.style != "chrome" else Color(L.dark).lightened(0.3)
	var t := top
	# The wood edge: a dark outline, the wood with its lit top and shaded ends, a brass line inside.
	draw_rect(t, dark.darkened(0.5))
	draw_rect(t.grow(-1.0), wood)
	draw_rect(Rect2(t.position + Vector2(1, 1), Vector2(t.size.x - 2, 1)), wood.lightened(0.3))
	draw_rect(Rect2(t.position + Vector2(1, 1), Vector2(1, t.size.y - 2)), wood.lightened(0.15))
	draw_rect(Rect2(t.end.x - 2, t.position.y + 1, 1, t.size.y - 2), wood.darkened(0.3))
	var cr := cloth_rect()
	draw_rect(cr.grow(1.0), metal.darkened(0.15))
	# The cloth: the felt colour, its nap, and the lamp's pool of light.
	draw_rect(cr, cloth)
	draw_texture_rect(FeltView._nap_tile(), cr, true)
	draw_texture_rect(FeltView._lamp_tex(cr.size), cr, false)
	# The edge's shadow falls on the cloth along the far side.
	draw_rect(Rect2(cr.position, Vector2(cr.size.x, 1)), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(cr.position + Vector2(0, 1), Vector2(cr.size.x, 1)), Color(0, 0, 0, 0.15))
	if well.z > 0.0:
		_draw_well(Vector2(well.x, well.y), well.z, wood, dark, metal)
	_draw_armrest(Rect2(t.position.x, t.end.y - ARM, t.size.x, ARM), wood, dark)


## The wheel's well: a dark recess with a wooden lip, shaded on its top-left inside (it's sunk into
## the table) and lit on the bottom right, with a brass ring at the lip.
func _draw_well(c: Vector2, r: float, wood: Color, dark: Color, metal: Color) -> void:
	draw_circle(c, r + 5.0, dark.darkened(0.45), true, -1.0, false)
	draw_circle(c, r + 4.0, wood.darkened(0.15), true, -1.0, false)
	for k in range(96):   # the lip's light: shade on the top left, light on the bottom right
		var a: float = TAU * k / 96.0
		var lt: float = (cos(a) + sin(a)) / 1.4142
		var p := (c + Vector2(cos(a), sin(a)) * (r + 3.5)).floor()
		if lt > 0.35:
			draw_rect(Rect2(p, Vector2(1, 1)), wood.lightened(0.3))
		elif lt < -0.35:
			draw_rect(Rect2(p, Vector2(1, 1)), dark)
	draw_arc(c, r + 2.5, 0.0, TAU, 96, metal.darkened(0.2), 1.0, false)
	draw_circle(c, r + 2.0, Color(0, 0, 0, 0.75), true, -1.0, false)


## The padded leather armrest on the player's side: a rounded roll of dark leather with a
## highlight along its top, a row of stitches, and a wooden strip under it.
func _draw_armrest(a: Rect2, wood: Color, dark: Color) -> void:
	var leather := Color("#2a1a16")
	var tones := [leather.lightened(0.28), leather.lightened(0.14), leather, leather, leather.darkened(0.3), dark.darkened(0.5), wood.darkened(0.2)]
	for i in range(int(a.size.y)):
		draw_rect(Rect2(a.position.x, a.position.y + i, a.size.x, 1), tones[mini(i, tones.size() - 1)])
	draw_rect(Rect2(a.position, Vector2(a.size.x, 1)), Color(0, 0, 0, 0.6))   # where it meets the cloth
	# Stitches: a dashed line along the roll.
	var x := a.position.x + 3.0
	while x < a.end.x - 3.0:
		draw_rect(Rect2(x, a.position.y + 3, 2, 1), Color(leather.lightened(0.45), 0.8))
		x += 5.0
	# Ends: the roll is rounded off where it meets the side edges.
	for ex in [a.position.x, a.end.x - 1.0]:
		draw_rect(Rect2(ex, a.position.y + 1, 1, a.size.y - 2), Color(0, 0, 0, 0.5))
