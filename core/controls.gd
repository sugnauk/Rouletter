extends RefCounted
## Remappable controls. Each action has keyboard keys and pad buttons; the player's changes are
## saved in the profile (settings.controls = {"keys": {action: [keycode]}, "pad": {action: [button]}},
## only what differs from the defaults) and put into InputMap when the game starts.
##
## The keyboard goes through InputMap. The pad doesn't: the pad drives an on-screen cursor
## (pad_cursor.gd), and its spare buttons send these actions as InputEventActions. A and B are
## kept for click and back; the D-pad and sticks move the cursor and scroll. Esc always backs out
## of a menu; F11, Enter and 1-3 (saved layouts) are fixed too.

## [id, name, default keys, default pad buttons]
const ACTIONS := [
	["spin", "Spin", [KEY_SPACE], ["x"]],
	["press", "Press your luck", [KEY_E], ["r3"]],
	["rebet", "Rebet on/off", [KEY_R], ["y"]],
	["undo", "Undo", [KEY_Z, KEY_BACKSPACE], ["lb", "lt"]],
	["clear", "Clear bets", [KEY_C], ["rb"]],
	["odds", "Odds view", [KEY_O], []],
	["log", "Spin log", [KEY_L], []],
	["speed", "Game speed", [KEY_F], ["rt"]],
	["run_info", "Run info", [KEY_TAB], ["back"]],
	["pause", "Menu", [KEY_ESCAPE], ["start"]],
	["shortcuts", "Shortcuts card", [KEY_F1], ["l3"]],
	["pin", "Pin a card", [KEY_P], []],
	["picture", "Save a picture", [KEY_F9], []],
	["crt", "CRT filter", [KEY_F2], []],
]

## The pad buttons an action can take, with the names shown for them.
const PAD := {"x": "X", "y": "Y", "lb": "LB", "rb": "RB", "lt": "LT", "rt": "RT",
	"back": "SELECT", "start": "START", "l3": "L3", "r3": "R3"}
const PAD_BUTTONS := {"x": JOY_BUTTON_X, "y": JOY_BUTTON_Y, "lb": JOY_BUTTON_LEFT_SHOULDER, "rb": JOY_BUTTON_RIGHT_SHOULDER,
	"back": JOY_BUTTON_BACK, "start": JOY_BUTTON_START, "l3": JOY_BUTTON_LEFT_STICK, "r3": JOY_BUTTON_RIGHT_STICK}

## Keys the player can't take: Esc (it cancels a rebind and backs out of menus), Enter, F11 and
## 1-3 (saved layouts).
const RESERVED := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F11, KEY_1, KEY_2, KEY_3, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]

static var keys := {}   ## action -> [keycode] in force
static var pad := {}    ## action -> [button name] in force
## A rebind is waiting for a key or button: the pad cursor hands its buttons to on_pad_capture.
static var capturing := false
static var on_pad_capture: Callable


static func ids() -> Array:
	return ACTIONS.map(func(a): return a[0])


static func info(id: String) -> Array:
	for a in ACTIONS:
		if a[0] == id:
			return a
	return []


## Read the saved changes (bad entries dropped) and put the result into InputMap.
static func load_from(saved) -> void:
	keys.clear()
	pad.clear()
	for a in ACTIONS:
		keys[a[0]] = (a[2] as Array).duplicate()
		pad[a[0]] = (a[3] as Array).duplicate()
	if saved is Dictionary:
		var sk = saved.get("keys", {})
		if sk is Dictionary:
			for id in sk:
				if keys.has(id) and sk[id] is Array:
					var got: Array = (sk[id] as Array).map(func(k): return int(k)).filter(func(k): return can_bind_key(k))
					if not got.is_empty():   # (the page can't empty an action: an empty list is a bad save)
						keys[id] = got
					if id == "pause" and not KEY_ESCAPE in keys[id]:
						keys[id].push_front(KEY_ESCAPE)
		var sp = saved.get("pad", {})
		if sp is Dictionary:
			for id in sp:
				if pad.has(id) and sp[id] is Array:
					pad[id] = (sp[id] as Array).map(func(b): return str(b)).filter(func(b): return PAD.has(b))
	apply()


static func apply() -> void:
	for a in ACTIONS:
		var id: String = a[0]
		if InputMap.has_action(id):
			InputMap.action_erase_events(id)
		else:
			InputMap.add_action(id)
		for k in keys.get(id, []):
			var e := InputEventKey.new()
			e.keycode = k
			InputMap.action_add_event(id, e)


## What to save: only the actions that differ from their defaults.
static func overrides() -> Dictionary:
	var out := {"keys": {}, "pad": {}}
	for a in ACTIONS:
		if keys.get(a[0], a[2]) != a[2]:
			out.keys[a[0]] = keys[a[0]].duplicate()
		if pad.get(a[0], a[3]) != a[3]:
			out.pad[a[0]] = pad[a[0]].duplicate()
	return out


static func reset() -> void:
	load_from({})


static func can_bind_key(code: int) -> bool:
	return code > 0 and not code in RESERVED


## Give `id` the key `code`. Whatever had it takes `id`'s old key in a swap, so nothing is left
## without a key. Returns the action that swapped ("" if none).
static func bind_key(id: String, code: int) -> String:
	if not keys.has(id) or not can_bind_key(code):
		return ""
	var old: Array = keys[id]
	var other := ""
	for o in keys:
		if o != id and code in keys[o]:
			other = o
			keys[o].erase(code)
			if not old.is_empty() and can_bind_key(old[0]) and not old[0] in keys[o]:
				keys[o].push_front(old[0])
	keys[id] = [KEY_ESCAPE, code] if id == "pause" else [code]   # Esc always opens the menu
	apply()
	return other


## Give `id` the pad button `b`, swapping like bind_key.
static func bind_pad(id: String, b: String) -> String:
	if not pad.has(id) or not PAD.has(b):
		return ""
	var old: Array = pad[id]
	var other := ""
	for o in pad:
		if o != id and b in pad[o]:
			other = o
			pad[o].erase(b)
			if not old.is_empty() and not old[0] in pad[o]:
				pad[o].push_front(old[0])
	pad[id] = [b]
	return other


## The action a pad button sends ("" for none).
static func action_for_pad(b: String) -> String:
	for a in ACTIONS:
		if b in pad.get(a[0], []):
			return a[0]
	return ""


## The pad button name for a JOY_BUTTON_* ("" if it's not one an action can take).
static func pad_name(button: int) -> String:
	for n in PAD_BUTTONS:
		if PAD_BUTTONS[n] == button:
			return n
	return ""


## The action this event fires, or "": a key bound in InputMap (not a held-down repeat), or an
## action sent by the pad. Actions are tried in order, so a key on two actions does the first.
static func action_of(event: InputEvent) -> String:
	if event is InputEventAction:
		return event.action if event.pressed and keys.has(event.action) else ""
	if event is InputEventKey and event.pressed and not event.echo:
		for a in ACTIONS:
			if InputMap.has_action(a[0]) and event.is_action_pressed(a[0], false, false):
				return a[0]
	return ""


static func key_name(code: int) -> String:
	match code:
		KEY_SPACE:
			return "Space"
		KEY_ESCAPE:
			return "Esc"
		KEY_BACKSPACE:
			return "Backspace"
	return OS.get_keycode_string(code)


## "Z / Backspace", or "-" when an action has none.
static func key_label(id: String) -> String:
	var ks: Array = keys.get(id, [])
	return "-" if ks.is_empty() else " / ".join(ks.map(func(k): return key_name(k)))


static func pad_label(id: String) -> String:
	var bs: Array = pad.get(id, [])
	return "-" if bs.is_empty() else " / ".join(bs.map(func(b): return PAD[b]))


## The keys line under Options > Gameplay, from what's bound now.
static func keys_text(fallback: String) -> String:
	if keys.is_empty():
		return fallback
	var k := func(id): return key_label(id)
	var b := func(id): return pad_label(id)
	return "F11 full screen. %s saves a picture. ? or %s lists every key. At the table: %s undo, %s rebet on/off, %s clear, %s spin, %s odds, 1-3 lay a saved layout (Ctrl+1-3 saves).\nController: stick moves the cursor, A click (hold to drag), B take back, %s spin, %s rebet on/off, %s undo, %s clear, %s speed, right stick scroll, %s shortcuts, %s menu." % [
		k.call("picture"), k.call("shortcuts"), k.call("undo"), k.call("rebet"), k.call("clear"), k.call("spin"), k.call("odds"),
		b.call("spin"), b.call("rebet"), b.call("undo"), b.call("clear"), b.call("speed"), b.call("shortcuts"), b.call("pause")]
