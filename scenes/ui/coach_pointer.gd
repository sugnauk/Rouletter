extends Control
## While a guided step waits for you to do something, a pulsing gold frame and a bobbing arrow
## sit on the thing to touch. It never takes input: clicks go straight through to the game.
## `target`: a Callable returning that thing's global Rect2 (re-read every frame, so it follows
## relayouts), or an invalid Callable for none.

const P := preload("res://scenes/ui/palette.gd")

var target: Callable
var dialogue: Control   ## hidden while the guides are talking
var urge := 0.0        ## seconds of a bigger bounce (the step has waited on you a while)
var t := 0.0
var _r := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	t += delta
	urge = maxf(0.0, urge - delta)
	var r := Rect2()
	if target.is_valid() and not (dialogue != null and dialogue.visible):
		var g = target.call()
		if g is Rect2:
			r = (get_global_transform().affine_inverse() * g).grow(3.0)
	if r != _r or r.size != Vector2.ZERO:
		_r = r
		queue_redraw()


func _draw() -> void:
	if _r.size == Vector2.ZERO:
		return
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	draw_rect(_r.grow(pulse * 2.0), Color(P.GOLD, 0.55 + 0.45 * pulse), false, 2.0)
	# A little arrow bobbing above it (below it when it's at the top of the screen).
	var up: bool = _r.position.y > 30.0
	var tip := Vector2(_r.get_center().x, (_r.position.y - 3.0) if up else (_r.end.y + 3.0))
	var bob := (4.0 + (3.0 + 6.0 * minf(1.0, urge)) * sin(t * (6.0 + 6.0 * minf(1.0, urge)))) * (-1.0 if up else 1.0)
	tip.y += bob
	var d := Vector2(0, 1 if up else -1)
	draw_colored_polygon(PackedVector2Array([tip, tip - d * 8.0 + Vector2(6, 0), tip - d * 8.0 - Vector2(6, 0)]), P.GOLD)
	draw_line(tip - d * 8.0, tip - d * 16.0, P.GOLD, 3.0)
