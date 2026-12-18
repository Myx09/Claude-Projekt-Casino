class_name InputConfig
extends RefCounted
## Legt alle Eingabe-Aktionen zur Laufzeit an: Tastatur (WASD/Pfeile/E), Gamepad und
## Bluetooth-DPads (die sich unter Android meist als Gamepad oder als Pfeiltasten melden).


static func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


static func _key_logical(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	return e


static func _joy(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


static func _axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e


static func _add(action: String, events: Array, deadzone: float = 0.3) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, deadzone)
	for ev: InputEvent in events:
		InputMap.action_add_event(action, ev)


static func setup() -> void:
	_add("move_up", [_key(KEY_W), _key(KEY_UP), _joy(JOY_BUTTON_DPAD_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add("move_down", [_key(KEY_S), _key(KEY_DOWN), _joy(JOY_BUTTON_DPAD_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add("move_left", [_key(KEY_A), _key(KEY_LEFT), _joy(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add("move_right", [_key(KEY_D), _key(KEY_RIGHT), _joy(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	# Interagieren: E, Enter/Leertaste (viele BT-DPads senden Enter), Gamepad A/X
	_add("interact", [_key(KEY_E), _key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE),
		_joy(JOY_BUTTON_A), _joy(JOY_BUTTON_X)])
	_add("pause", [_key(KEY_ESCAPE), _key(KEY_P), _joy(JOY_BUTTON_START), _key_logical(KEY_BACK)])
	# Menues: Gamepad-Buttons zusaetzlich zu den Godot-Standardaktionen
	_add("ui_accept", [_joy(JOY_BUTTON_A), _key(KEY_E)])
	_add("ui_cancel", [_joy(JOY_BUTTON_B), _key_logical(KEY_BACK), _joy(JOY_BUTTON_BACK)])
	_add("ui_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add("ui_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add("ui_up", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add("ui_down", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	# Schnelltasten in Spielmenues
	_add("chip_prev", [_key(KEY_Q), _joy(JOY_BUTTON_LEFT_SHOULDER)])
	_add("chip_next", [_key(KEY_R), _joy(JOY_BUTTON_RIGHT_SHOULDER)])
