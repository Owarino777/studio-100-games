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
