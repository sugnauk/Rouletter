extends Node
## Controller play: the game is built for a mouse and fingers, so a pad drives an on-screen
## cursor that clicks, right-clicks, drags and scrolls exactly like a mouse (every screen works
## with it, the felt, drag-to-buy and the menus included), plus shortcuts for the common moves.
##
##   Left stick / D-pad  move the cursor        A  click (hold and move: drag)
##   Right stick         scroll                  B  take back (right-click); closes the menu / info
##   X  spin, next line      Y  rebet on/off     LB undo   RB clear bets
##   LT undo   RT game speed   START menu   SELECT/BACK run info   L3 shortcuts
## (the defaults: Options > Controls remaps every button but A and B; core/controls.gd)
##
## The cursor shows on the first pad input and hides when the mouse or a finger is used again.

const P := preload("res://scenes/ui/palette.gd")
const Controls := preload("res://core/controls.gd")

const DEADZONE := 0.18
const SPEED := 1.1        ## screen heights a second at full tilt
const DPAD_SPEED := 0.45  ## the D-pad: steady and precise
const SCROLL_EVERY := 0.09

var main
var active := false       ## the pad is what's being used (the cursor shows)
var pos := Vector2.ZERO   ## the cursor, in the root viewport's own (stretched canvas) coordinates
var _held_a := false
var _scroll_t := 0.0
var _layer: CanvasLayer
var _draw: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 120   # over everything, the CRT pass included
	add_child(_layer)
	_draw = Control.new()
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.visible = false
	_draw.draw.connect(_paint)
	_layer.add_child(_draw)
	pos = get_viewport().get_visible_rect().size / 2.0
	Input.joy_connection_changed.connect(func(_dev: int, on: bool):
		if main != null and main.fx != null:
			main.fx.toast("CONTROLLER CONNECTED" if on else "CONTROLLER DISCONNECTED", "Stick moves, A clicks, X spins, START menu" if on else ""))


func _process(delta: float) -> void:
	var stick := Vector2.ZERO
	var dpad := Vector2.ZERO
	var scroll := 0.0
	var pads: Array = Input.get_connected_joypads()
	if 0 not in pads:
		pads.append(0)   # (events fed in by tests arrive as device 0)
	for d in pads:
		var s := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if s.length() > stick.length():
			stick = s
		dpad += Vector2(float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)),
			float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)))
		var ry := Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)
		if absf(ry) > absf(scroll):
			scroll = ry
	var size: Vector2 = get_viewport().get_visible_rect().size
	var move := Vector2.ZERO
	if stick.length() > DEADZONE:
		var k: float = (stick.length() - DEADZONE) / (1.0 - DEADZONE)
		move = stick.normalized() * k * k * SPEED * size.y   # a curve: small tilts aim, full tilt flies
	if dpad != Vector2.ZERO:
		move += dpad.limit_length(1.0) * DPAD_SPEED * size.y
	if move != Vector2.ZERO:
		_wake()
		pos = (pos + move * delta).clamp(Vector2.ZERO, size - Vector2.ONE)
		_motion()
	# The right stick scrolls (a wheel notch every so often, faster the further it's pushed).
	_scroll_t -= delta
	if absf(scroll) > 0.4 and _scroll_t <= 0.0:
		_wake()
		_scroll_t = SCROLL_EVERY / absf(scroll)
		_mouse_button(MOUSE_BUTTON_WHEEL_DOWN if scroll > 0.0 else MOUSE_BUTTON_WHEEL_UP, true)
		_mouse_button(MOUSE_BUTTON_WHEEL_DOWN if scroll > 0.0 else MOUSE_BUTTON_WHEEL_UP, false)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()   # (the pad never reaches the built-in ui_ actions)
		_wake()
		_button(event.button_index, event.pressed)
	elif event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			_trigger(event.axis, event.axis_value)
		get_viewport().set_input_as_handled()
	elif active and (event is InputEventScreenTouch or (event is InputEventMouseMotion and event.position.distance_to(pos) > 2.0 \
			and Time.get_ticks_msec() - _warped_at > 200)):
		_sleep()   # a real mouse or finger took over (not the echo of our own pointer moves)


var _trig := {}


func _trigger(axis: int, v: float) -> void:
	var was: bool = _trig.get(axis, false)
	var on: bool = v > 0.6
	if on == was:
		return
	_trig[axis] = on
	if on:
		_wake()
		_press("lt" if axis == JOY_AXIS_TRIGGER_LEFT else "rt")


func _button(b: int, pressed: bool) -> void:
	if Controls.capturing and pressed and (b == JOY_BUTTON_B or Controls.pad_name(b) != ""):   # Options > Controls is waiting for a button (B cancels)
		if Controls.on_pad_capture.is_valid():
			Controls.on_pad_capture.call("" if b == JOY_BUTTON_B else Controls.pad_name(b))
		return
	match b:
		JOY_BUTTON_A:
			if pressed and not _held_a:
				_held_a = true
				_mouse_button(MOUSE_BUTTON_LEFT, true)
			elif not pressed and _held_a:
				_let_go()
		JOY_BUTTON_B:
			if not pressed:
				return
			if main != null and (main.pause.visible or (main.shortcuts != null and main.shortcuts.visible) or (main.info_panel != null and main.info_panel.visible)):
				_key(KEY_ESCAPE)   # back out of the menu / run info
			else:
				_mouse_button(MOUSE_BUTTON_RIGHT, true)
				_mouse_button(MOUSE_BUTTON_RIGHT, false)
		_:
			if pressed:
				_press(Controls.pad_name(b))


## A let go. Mid-drag, a stick held still never told the drop target the pointer is over it, so
## the cursor twitches a pixel first (a frame each way), then the button comes up.
func _let_go() -> void:
	if get_viewport().gui_is_dragging():
		pos += Vector2(1, 0)
		_motion()
		await get_tree().process_frame
		pos -= Vector2(1, 0)
		_motion()
		await get_tree().process_frame
	_held_a = false
	_mouse_button(MOUSE_BUTTON_LEFT, false)


func _wake() -> void:
	if active:
		return
	active = true
	_draw.visible = true
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_motion()


func _sleep() -> void:
	active = false
	_draw.visible = false
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _held_a:   # let go of anything being dragged
		_held_a = false
		_mouse_button(MOUSE_BUTTON_LEFT, false)


## Where the cursor is in window pixels: events fed to Input are in those, like a real mouse's.
func _window_pos() -> Vector2:
	return get_viewport().get_screen_transform() * pos


var _last_win := Vector2.ZERO
var _warped_at := -1000   ## ms: when the cursor last moved the real pointer

func _motion() -> void:
	var e := InputEventMouseMotion.new()
	e.position = _window_pos()
	e.global_position = e.position
	e.relative = e.position - _last_win   # (Godot starts a drag from how far the pointer has moved)
	e.screen_relative = e.relative
	_last_win = e.position
	_warped_at = Time.get_ticks_msec()
	Input.warp_mouse(e.position)   # (Godot picks a drag's drop target from where the real pointer is)
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if _held_a else 0
	Input.parse_input_event(e)
	_draw.queue_redraw()


func _mouse_button(b: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = pressed
	e.position = _window_pos()
	e.global_position = e.position
	e.button_mask = (MOUSE_BUTTON_MASK_LEFT if _held_a else 0)
	Input.warp_mouse(e.position)
	if b in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		e.factor = 1.0
	Input.parse_input_event(e)
	_draw.queue_redraw()


## A spare button or trigger: send the action it's bound to (Options > Controls).
func _press(button: String) -> void:
	if button == "":
		return
	if Controls.capturing:
		if Controls.on_pad_capture.is_valid():
			Controls.on_pad_capture.call(button)
		return
	var a: String = Controls.action_for_pad(button)
	if a == "":
		return
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = down
		Input.parse_input_event(e)


func _key(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)


## A gold arrow with a dark rim, sized to the window (the game is pixel art scaled up).
func _paint() -> void:
	var u: float = maxf(1.0, get_viewport().get_visible_rect().size.y / 360.0)
	var tip := pos
	var pts := PackedVector2Array([tip, tip + Vector2(0, 11) * u, tip + Vector2(3, 8) * u, tip + Vector2(5.5, 12.5) * u,
		tip + Vector2(7.5, 11.5) * u, tip + Vector2(5, 7.5) * u, tip + Vector2(9, 7.5) * u])
	var rim := PackedVector2Array()
	var c: Vector2 = tip + Vector2(4, 7) * u
	for p in pts:
		rim.append(p + (p - c).normalized() * 1.2 * u)
	_draw.draw_colored_polygon(rim, Color("#120d08"))
	_draw.draw_colored_polygon(pts, P.GOLD if not _held_a else P.CREAM)
