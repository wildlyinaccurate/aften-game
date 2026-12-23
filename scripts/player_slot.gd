class_name PlayerSlot
extends RefCounted

enum Action { NONE, JUMP, SWITCH, SLOW, FETCH, TRICK, PAUSE, UP, DOWN, CONFIRM, FULLSCREEN }

const KEYBOARD := -1
const UNASSIGNED := -2
const DEAD_ZONE := 0.25
const TRIGGER := 0.5
const KEYS := {
	KEY_SPACE: Action.JUMP,
	KEY_TAB: Action.SWITCH,
	KEY_Q: Action.SLOW,
	KEY_E: Action.FETCH,
	KEY_F: Action.TRICK,
	KEY_ESCAPE: Action.PAUSE,
	KEY_UP: Action.UP,
	KEY_W: Action.UP,
	KEY_DOWN: Action.DOWN,
	KEY_S: Action.DOWN,
	KEY_ENTER: Action.CONFIRM,
	KEY_F11: Action.FULLSCREEN,
}
const BUTTONS := {
	JOY_BUTTON_A: Action.JUMP,
	JOY_BUTTON_LEFT_SHOULDER: Action.SWITCH,
	JOY_BUTTON_X: Action.SLOW,
	JOY_BUTTON_Y: Action.FETCH,
	JOY_BUTTON_B: Action.TRICK,
	JOY_BUTTON_START: Action.PAUSE,
	JOY_BUTTON_DPAD_UP: Action.UP,
	JOY_BUTTON_DPAD_DOWN: Action.DOWN,
}

var dog: TrailDog
var steam_deck := OS.has_feature("steam_deck")
var device := UNASSIGNED if steam_deck else KEYBOARD
var _vertical := 0
var _held: Dictionary[int, bool] = {}
var _axis := 0.0
var _trigger_held := false


func clear() -> void:
	_held.clear()
	_axis = 0.0
	_trigger_held = false
	_vertical = 0


func _use(id: int) -> void:
	if device != id:
		clear()
		device = id


func read(event: InputEvent) -> Action:
	if event is InputEventKey:
		if event.echo or (event.pressed and (event.meta_pressed or event.ctrl_pressed or event.alt_pressed)):
			return Action.NONE

		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode

		if event.pressed and (KEYS.has(key) or key in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_SHIFT]):
			_use(KEYBOARD)

		if device == KEYBOARD:
			_held[key] = event.pressed

			if event.pressed:
				return KEYS.get(key, Action.NONE)

	if event is InputEventJoypadButton:
		if event.pressed:
			_use(event.device)

		if device == event.device:
			_held[event.button_index] = event.pressed

			if event.pressed:
				return BUTTONS.get(event.button_index, Action.NONE)

	if event is InputEventJoypadMotion:
		return _stick(event)

	return Action.NONE


func _stick(event: InputEventJoypadMotion) -> Action:
	if event.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_TRIGGER_RIGHT]:
		return Action.NONE

	var value := event.axis_value
	var moving := value > TRIGGER if event.axis == JOY_AXIS_TRIGGER_RIGHT else absf(value) > DEAD_ZONE

	if moving:
		_use(event.device)

	if device != event.device:
		return Action.NONE

	match event.axis:
		JOY_AXIS_LEFT_X:
			_axis = signf(value) * maxf(0.0, (absf(value) - DEAD_ZONE) / (1.0 - DEAD_ZONE))
		JOY_AXIS_TRIGGER_RIGHT:
			_trigger_held = value > TRIGGER
		JOY_AXIS_LEFT_Y:
			var step := roundi(value)

			if step != _vertical:
				_vertical = step

				if step != 0:
					return Action.UP if step < 0 else Action.DOWN

	return Action.NONE


func direction() -> float:
	if device != KEYBOARD:
		var dpad := int(_held.get(JOY_BUTTON_DPAD_RIGHT, false)) - int(_held.get(JOY_BUTTON_DPAD_LEFT, false))

		return _axis if dpad == 0 else float(dpad)

	var right: bool = _held.get(KEY_D, false) or _held.get(KEY_RIGHT, false)
	var left: bool = _held.get(KEY_A, false) or _held.get(KEY_LEFT, false)

	return float(right) - float(left)


func running() -> bool:
	return _trigger_held if device != KEYBOARD else _held.get(KEY_SHIFT, false)


func holding_jump() -> bool:
	return _held.get(KEY_SPACE if device == KEYBOARD else JOY_BUTTON_A, false)
