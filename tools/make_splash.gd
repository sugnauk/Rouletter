extends Node
## Bakes the boot splash (res://assets/splash.png): the ROULETTER loading card on its own, on a
## transparent 640x360 canvas at one pixel per game unit. The same image is every loading
## screen before the game draws its own card:
##   - Godot's boot screen on every platform (project.godot boot_splash: fullsize, no filter, the
##     room's colour behind it). Fitting 640x360 to the window is exactly the game's own scale
##     (canvas_items, expand), on any screen shape, so the card sits where the game's opening
##     card then draws it and the hand-over doesn't move.
##   - the web loading page (export_presets.cfg head_include), which shows it as index.png over
##     the same room gradient, sized and placed by the same rule.
## Needs a real renderer:
##   godot --path . -- splash profile=user://smoke_profile.json

const Transition := preload("res://scenes/ui/transition.gd")
const SIZE := Vector2i(640, 360)   ## the play area: the game draws its opening card at this scale on every screen

var frames := 0
var vp: SubViewport
var card


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	card = Transition.new()
	card.bare = true
	vp.add_child(card)
	card.cover_then_reveal("ROULETTER", "The Gilded Ace")
	card.tip = "Shuffling the deck..."
	card.set_process(false)   # hold the card still: no fade, no timer


func _process(_delta: float) -> void:
	frames += 1
	card.position = Vector2.ZERO
	card.size = Vector2(SIZE)
	card.alpha = 1.0
	card.elapsed = 0.6
	card.queue_redraw()
	if frames == 10:
		var img := vp.get_texture().get_image()
		# Drawn over a clear viewport, soft pixels (the glow, the card's 94% face) come back
		# premultiplied: undo that so they blend over the room like the game's own card.
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c := img.get_pixel(x, y)
				if c.a > 0.0 and c.a < 1.0:
					img.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
		print("splash saved: ", img.save_png("res://assets/splash.png") == OK)
		get_tree().quit()
