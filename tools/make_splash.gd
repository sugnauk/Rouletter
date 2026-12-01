extends Node
## Renders the boot splash (res://assets/splash.png): the ROULETTER loading card the game opens
## on, drawn tall (640x1386, a phone held upright) so on a phone it fills the screen and the game's own card takes over
## from it without a visible change. Runs inside the game (autoloads available); needs a real
## renderer:
##   godot --path . --resolution 640x1386 -- splash profile=user://smoke_profile.json
## With `wide` it renders the landscape card instead (tools/splash_wide.gd, 640x360 drawn, saved
## 3x as res://assets/splash_wide.png) for laptops and phones held sideways:
##   godot --path . --resolution 640x360 -- splash wide profile=user://smoke_profile.json

const Transition := preload("res://scenes/ui/transition.gd")
const SIZE := Vector2(640, 1386)   ## a phone held upright, in game units (the play area stays 640 wide)

var frames := 0
var card


var wide := false


func _ready() -> void:
	wide = "wide" in OS.get_cmdline_user_args()
	if wide:
		card = load("res://tools/splash_wide.gd").new()
		var wl := CanvasLayer.new()
		wl.layer = 100
		wl.add_child(card)
		add_child(wl)
		return
	card = Transition.new()
	var layer := CanvasLayer.new()
	layer.layer = 100
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(holder)
	holder.add_child(card)
	add_child(layer)
	card.cover_then_reveal("ROULETTER", "The Gilded Ace  -  1974")
	card.tip = "Shuffling the deck..."
	card.set_process(false)   # hold the card still: no fade, no timer


func _process(_delta: float) -> void:
	frames += 1
	if wide:
		_wide()
		return
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.position = ((get_viewport().get_visible_rect().size - SIZE) / 2.0).floor()
	card.size = SIZE
	card.alpha = 1.0
	card.elapsed = 0.6
	card.amb.update(0.05, 1.0)
	card.queue_redraw()
	if frames == 30:
		var img := get_viewport().get_texture().get_image()
		var vs := get_viewport().get_visible_rect().size
		var scale: float = img.get_width() / vs.x
		var crop := Rect2i((card.position * scale).round(), (SIZE * scale).round())
		img = img.get_region(crop)
		img.resize(int(SIZE.x), int(SIZE.y), Image.INTERPOLATE_NEAREST)
		print("splash saved: ", img.save_png("res://assets/splash.png") == OK)
		get_tree().quit()


func _wide() -> void:
	var sz := Vector2(640, 360)
	var vs := get_viewport().get_visible_rect().size
	card.position = ((vs - sz) / 2.0).floor()
	card.size = sz
	card.amb.update(0.05, 1.0)
	card.queue_redraw()
	if frames == 30:
		var img := get_viewport().get_texture().get_image()
		var scale: float = img.get_width() / vs.x
		img = img.get_region(Rect2i((card.position * scale).round(), (sz * scale).round()))
		img.resize(640, 360, Image.INTERPOLATE_NEAREST)
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
		print("wide splash saved: ", img.save_png("res://assets/splash_wide.png") == OK)
		get_tree().quit()
