extends Node

## Dynamically configures 1-4 player arcade inputs (keyboard P1/P2 + up to 4 USB gamepads).

signal pad_assignments_changed(connected_pads: Array[int])

const MAX_PLAYERS: int = 4
const STICK_DEADZONE: float = 0.35

const ACTION_SUFFIXES: Array[String] = [
	"left",
	"right",
	"up",
	"down",
	"attack",
	"jump",
	"power",
	"start",
	"coin",
]

var connected_pads: Array[int] = []
var player_pad_ids: Array[int] = [-1, -1, -1, -1]
var _exiting: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	var initial_pads: Array[int] = Input.get_connected_joypads()
	for i: int in range(mini(initial_pads.size(), MAX_PLAYERS)):
		player_pad_ids[i] = initial_pads[i]
	rebuild_input_map()


func _input(event: InputEvent) -> void:
	if _exiting:
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.physical_keycode == KEY_ESCAPE:
			_request_clean_exit()
			return

	for player_index: int in range(MAX_PLAYERS):
		if is_action_pressed(player_index, "start") and is_action_pressed(player_index, "coin"):
			_request_clean_exit()
			return

	if event is InputEventJoypadButton:
		var joy_ev: InputEventJoypadButton = event as InputEventJoypadButton
		if joy_ev.pressed:
			var dev: int = joy_ev.device
			if Input.is_joy_button_pressed(dev, JOY_BUTTON_START) and Input.is_joy_button_pressed(dev, JOY_BUTTON_BACK):
				_request_clean_exit()
				return


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		if not player_pad_ids.has(device):
			for i: int in range(MAX_PLAYERS):
				if player_pad_ids[i] == -1:
					player_pad_ids[i] = device
					break
	else:
		for i: int in range(MAX_PLAYERS):
			if player_pad_ids[i] == device:
				player_pad_ids[i] = -1
	rebuild_input_map()


func get_pad_for_player(player_index: int) -> int:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return -1
	return player_pad_ids[player_index]


func _request_clean_exit() -> void:
	if _exiting:
		return
	_exiting = true
	Engine.time_scale = 1.0
	get_tree().quit(0)


func rebuild_input_map() -> void:
	connected_pads = []
	for pad_id: int in Input.get_connected_joypads():
		connected_pads.append(pad_id)

	for i: int in range(MAX_PLAYERS):
		if player_pad_ids[i] != -1 and not connected_pads.has(player_pad_ids[i]):
			player_pad_ids[i] = -1

	for pad_id: int in connected_pads:
		if not player_pad_ids.has(pad_id):
			for i: int in range(MAX_PLAYERS):
				if player_pad_ids[i] == -1:
					player_pad_ids[i] = pad_id
					break

	for player_index: int in range(MAX_PLAYERS):
		for suffix: String in ACTION_SUFFIXES:
			var act: StringName = action_name(player_index, suffix)
			if InputMap.has_action(act):
				InputMap.action_erase_events(act)
			else:
				InputMap.add_action(act, STICK_DEADZONE)
			InputMap.action_set_deadzone(act, STICK_DEADZONE)

		_bind_keyboard_for_player(player_index)
		var joy_device: int = player_pad_ids[player_index]
		if joy_device >= 0:
			_bind_joypad_for_player(player_index, joy_device)

	pad_assignments_changed.emit(connected_pads)


func _bind_keyboard_for_player(player_index: int) -> void:
	if player_index == 0:
		_add_key(action_name(0, "left"), KEY_A)
		_add_key(action_name(0, "right"), KEY_D)
		_add_key(action_name(0, "up"), KEY_W)
		_add_key(action_name(0, "down"), KEY_S)
		_add_key(action_name(0, "attack"), KEY_J)
		_add_key(action_name(0, "attack"), KEY_Z)
		_add_key(action_name(0, "jump"), KEY_K)
		_add_key(action_name(0, "jump"), KEY_X)
		_add_key(action_name(0, "jump"), KEY_SPACE)
		_add_key(action_name(0, "power"), KEY_L)
		_add_key(action_name(0, "power"), KEY_C)
		_add_key(action_name(0, "start"), KEY_ENTER)
		_add_key(action_name(0, "coin"), KEY_5)
		_add_key(action_name(0, "coin"), KEY_BACKSPACE)
	elif player_index == 1:
		_add_key(action_name(1, "left"), KEY_LEFT)
		_add_key(action_name(1, "right"), KEY_RIGHT)
		_add_key(action_name(1, "up"), KEY_UP)
		_add_key(action_name(1, "down"), KEY_DOWN)
		_add_key(action_name(1, "attack"), KEY_COMMA)
		_add_key(action_name(1, "attack"), KEY_KP_1)
		_add_key(action_name(1, "jump"), KEY_PERIOD)
		_add_key(action_name(1, "jump"), KEY_KP_2)
		_add_key(action_name(1, "power"), KEY_SLASH)
		_add_key(action_name(1, "power"), KEY_KP_3)
		_add_key(action_name(1, "start"), KEY_KP_ENTER)
		_add_key(action_name(1, "coin"), KEY_6)
		_add_key(action_name(1, "coin"), KEY_KP_0)


func _bind_joypad_for_player(player_index: int, device_id: int) -> void:
	_add_joy_button(action_name(player_index, "left"), device_id, JOY_BUTTON_DPAD_LEFT)
	_add_joy_button(action_name(player_index, "right"), device_id, JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button(action_name(player_index, "up"), device_id, JOY_BUTTON_DPAD_UP)
	_add_joy_button(action_name(player_index, "down"), device_id, JOY_BUTTON_DPAD_DOWN)

	_add_joy_axis(action_name(player_index, "left"), device_id, JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis(action_name(player_index, "right"), device_id, JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis(action_name(player_index, "up"), device_id, JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis(action_name(player_index, "down"), device_id, JOY_AXIS_LEFT_Y, 1.0)

	_add_joy_button(action_name(player_index, "attack"), device_id, JOY_BUTTON_X)
	_add_joy_button(action_name(player_index, "attack"), device_id, JOY_BUTTON_B)
	_add_joy_button(action_name(player_index, "jump"), device_id, JOY_BUTTON_A)
	_add_joy_button(action_name(player_index, "power"), device_id, JOY_BUTTON_Y)
	_add_joy_button(action_name(player_index, "power"), device_id, JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button(action_name(player_index, "start"), device_id, JOY_BUTTON_START)
	_add_joy_button(action_name(player_index, "coin"), device_id, JOY_BUTTON_BACK)


func _add_key(act: StringName, keycode: Key) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(act, ev)


func _add_joy_button(act: StringName, device_id: int, button: JoyButton) -> void:
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.device = device_id
	ev.button_index = button
	InputMap.action_add_event(act, ev)


func _add_joy_axis(act: StringName, device_id: int, axis: JoyAxis, axis_value: float) -> void:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = device_id
	ev.axis = axis
	ev.axis_value = axis_value
	InputMap.action_add_event(act, ev)


func action_name(player_index: int, suffix: String) -> StringName:
	var idx: int = clampi(player_index, 0, MAX_PLAYERS - 1) + 1
	return StringName("p%d_%s" % [idx, suffix])


func get_move_vector(player_index: int) -> Vector2:
	var vec: Vector2 = Input.get_vector(
		action_name(player_index, "left"),
		action_name(player_index, "right"),
		action_name(player_index, "up"),
		action_name(player_index, "down")
	)
	return vec


func is_action_just_pressed(player_index: int, suffix: String) -> bool:
	return Input.is_action_just_pressed(action_name(player_index, suffix))


func is_action_pressed(player_index: int, suffix: String) -> bool:
	return Input.is_action_pressed(action_name(player_index, suffix))


func is_action_just_released(player_index: int, suffix: String) -> bool:
	return Input.is_action_just_released(action_name(player_index, suffix))
