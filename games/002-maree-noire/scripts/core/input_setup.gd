class_name InputSetup
extends RefCounted
## The input map, built in code: physical keys (ZQSD and WASD alike), mouse,
## and a gamepad in the console shooter layout. Safe to call more than once.

## Physical keys, so ZQSD (AZERTY) and WASD (QWERTY) both work.
static func apply() -> void:
	var keys := {
		"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
		"jump": KEY_SPACE, "sprint": KEY_SHIFT, "reload": KEY_R, "weapon_1": KEY_1, "weapon_2": KEY_2, "pause": KEY_ESCAPE,
		# Quick swap where CS and Valorant put it (the A key on AZERTY).
		"weapon_swap": KEY_Q,
		"controls": KEY_TAB,
		"interact": KEY_E,
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = keys[action]
		InputMap.action_add_event(action, key)
	for pair: Array in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT],
			["weapon_next", MOUSE_BUTTON_WHEEL_DOWN], ["weapon_prev", MOUSE_BUTTON_WHEEL_UP]]:
		if InputMap.has_action(pair[0]):
			continue
		InputMap.add_action(pair[0])
		var button := InputEventMouseButton.new()
		button.button_index = pair[1]
		InputMap.action_add_event(pair[0], button)
	_gamepad()


## Gamepad, console shooter layout (docs/STANDARDS.md: Steam Deck needs the
## whole game playable with the default controller layout).
static func _gamepad() -> void:
	var axes := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
		"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
		"fire": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "aim": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	for action: String in axes:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		var motion := InputEventJoypadMotion.new()
		motion.axis = axes[action][0]
		motion.axis_value = axes[action][1]
		if not InputMap.action_has_event(action, motion):
			InputMap.action_add_event(action, motion)
	var buttons := {"jump": JOY_BUTTON_A, "reload": JOY_BUTTON_X, "weapon_swap": JOY_BUTTON_Y, "interact": JOY_BUTTON_B,
		"weapon_prev": JOY_BUTTON_LEFT_SHOULDER, "weapon_next": JOY_BUTTON_RIGHT_SHOULDER, "sprint": JOY_BUTTON_LEFT_STICK,
		"pause": JOY_BUTTON_START, "controls": JOY_BUTTON_BACK}
	for action: String in buttons:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[action]
		if not InputMap.action_has_event(action, button):
			InputMap.action_add_event(action, button)


# ---------------------------------------------------------------- rebinding

## Actions the player can move to another key or mouse button (Esc stays
## Pause, the wheel stays the weapon wheel, the gamepad keeps its layout).
const REBINDABLE := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "fire", "aim",
	"reload", "interact", "weapon_swap", "weapon_1", "weapon_2", "controls"]
const NAMES := {"move_forward": "Avancer", "move_back": "Reculer", "move_left": "Aller à gauche",
	"move_right": "Aller à droite", "jump": "Sauter", "sprint": "Sprinter", "fire": "Tirer", "aim": "Viser",
	"reload": "Recharger", "interact": "Utiliser, acheter", "weapon_swap": "Arme précédente",
	"weapon_1": "Arme 1", "weapon_2": "Arme 2", "controls": "Voir les commandes"}


## Keys whose name the system gives in English: their French name (the
## translation key), so a French keyboard reads "Espace", "Maj"...
const KEY_NAMES := {KEY_SPACE: "Espace", KEY_SHIFT: "Maj", KEY_TAB: "Tab", KEY_CTRL: "Ctrl", KEY_ALT: "Alt",
	KEY_ENTER: "Entrée", KEY_BACKSPACE: "Retour arrière", KEY_CAPSLOCK: "Verr. maj"}


## "k:<physical keycode>" or "m:<mouse button>"; "" for anything else.
static func encode(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		return "k:%d" % (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return "m:%d" % (event as InputEventMouseButton).button_index
	return ""


static func decode(code: String) -> InputEvent:
	var parts := code.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int() or int(parts[1]) <= 0:
		return null
	if parts[0] == "k":
		var key := InputEventKey.new()
		key.physical_keycode = int(parts[1]) as Key
		return key
	if parts[0] == "m":
		var button := InputEventMouseButton.new()
		button.button_index = int(parts[1]) as MouseButton
		return button
	return null


## The keyboard or mouse event of an action ("" codes are skipped).
static func current(action: String) -> String:
	for event in InputMap.action_get_events(action):
		var code := encode(event)
		if not code.is_empty():
			return code
	return ""


## Replaces the action's key or mouse button; the gamepad and the wheel stay.
static func bind(action: String, code: String) -> bool:
	var event := decode(code)
	if event == null or not REBINDABLE.has(action) or not InputMap.has_action(action):
		return false
	for old in InputMap.action_get_events(action):
		if not encode(old).is_empty():
			InputMap.action_erase_event(action, old)
	InputMap.action_add_event(action, event)
	return true


## Binds an action; an action already on that key takes this one's old key.
static func rebind(action: String, code: String) -> void:
	var before := current(action)
	for other: String in REBINDABLE:
		if other != action and current(other) == code and not before.is_empty():
			bind(other, before)
	bind(action, code)


static func apply_bindings(bindings: Dictionary) -> void:
	for action: Variant in bindings:
		if action is String and bindings[action] is String:
			bind(action, bindings[action])


## Back to the default keys (and the saved list forgotten by the caller).
static func reset() -> void:
	for action: String in REBINDABLE:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
	apply()


static func bindings() -> Dictionary:
	var out := {}
	for action: String in REBINDABLE:
		out[action] = current(action)
	return out


## What the player presses, in words, on their own keyboard.
static func label(action: String) -> String:
	var code := current(action)
	if code.begins_with("k:"):
		var key := int(code.substr(2)) as Key
		if KEY_NAMES.has(key):
			return Lang.t(KEY_NAMES[key])
		return GameSettings.key_label(key)
	if code.begins_with("m:"):
		match int(code.substr(2)):
			MOUSE_BUTTON_LEFT:
				return Lang.t("Clic gauche")
			MOUSE_BUTTON_RIGHT:
				return Lang.t("Clic droit")
			MOUSE_BUTTON_MIDDLE:
				return Lang.t("Clic milieu")
			var n:
				return Lang.t("Bouton %d") % n
	return "—"

