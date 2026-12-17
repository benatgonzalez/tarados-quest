extends Node

## Dynamically configures 1-4 player arcade inputs (keyboard P1-P4 + up to 4 USB gamepads)
## and loads optional Batocera-friendly overrides from controls.json.

signal pad_assignments_changed(connected_pads: Array[int])

const MAX_PLAYERS: int = 4
const STICK_DEADZONE: float = 0.35
const PAUSE_ACTION: StringName = &"ui_pause"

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

const KEY_NAME_MAP: Dictionary = {
	"A": KEY_A, "B": KEY_B, "C": KEY_C, "D": KEY_D, "E": KEY_E, "F": KEY_F,
	"G": KEY_G, "H": KEY_H, "I": KEY_I, "J": KEY_J, "K": KEY_K, "L": KEY_L,
	"M": KEY_M, "N": KEY_N, "O": KEY_O, "P": KEY_P, "Q": KEY_Q, "R": KEY_R,
	"S": KEY_S, "T": KEY_T, "U": KEY_U, "V": KEY_V, "W": KEY_W, "X": KEY_X,
	"Y": KEY_Y, "Z": KEY_Z,
	"0": KEY_0, "1": KEY_1, "2": KEY_2, "3": KEY_3, "4": KEY_4,
	"5": KEY_5, "6": KEY_6, "7": KEY_7, "8": KEY_8, "9": KEY_9,
	"LEFT": KEY_LEFT, "RIGHT": KEY_RIGHT, "UP": KEY_UP, "DOWN": KEY_DOWN,
	"ENTER": KEY_ENTER, "SPACE": KEY_SPACE, "BACKSPACE": KEY_BACKSPACE,
	"ESCAPE": KEY_ESCAPE, "TAB": KEY_TAB,
	"COMMA": KEY_COMMA, "PERIOD": KEY_PERIOD, "SLASH": KEY_SLASH,
	"LCTRL": KEY_CTRL, "LALT": KEY_ALT, "LSHIFT": KEY_SHIFT,
	"KP_0": KEY_KP_0, "KP_1": KEY_KP_1, "KP_2": KEY_KP_2, "KP_3": KEY_KP_3,
	"KP_4": KEY_KP_4, "KP_5": KEY_KP_5, "KP_6": KEY_KP_6, "KP_7": KEY_KP_7,
	"KP_8": KEY_KP_8, "KP_9": KEY_KP_9, "KP_ENTER": KEY_KP_ENTER, "KP_ADD": KEY_KP_ADD,
}

const JOY_BUTTON_NAME_MAP: Dictionary = {
	"A": JOY_BUTTON_A,
	"B": JOY_BUTTON_B,
	"X": JOY_BUTTON_X,
	"Y": JOY_BUTTON_Y,
	"BACK": JOY_BUTTON_BACK,
	"SELECT": JOY_BUTTON_BACK,
	"GUIDE": JOY_BUTTON_GUIDE,
	"START": JOY_BUTTON_START,
	"LEFT_STICK": JOY_BUTTON_LEFT_STICK,
	"RIGHT_STICK": JOY_BUTTON_RIGHT_STICK,
	"LEFT_SHOULDER": JOY_BUTTON_LEFT_SHOULDER,
	"RIGHT_SHOULDER": JOY_BUTTON_RIGHT_SHOULDER,
	"DPAD_UP": JOY_BUTTON_DPAD_UP,
	"DPAD_DOWN": JOY_BUTTON_DPAD_DOWN,
	"DPAD_LEFT": JOY_BUTTON_DPAD_LEFT,
	"DPAD_RIGHT": JOY_BUTTON_DPAD_RIGHT,
}

var connected_pads: Array[int] = []
var player_pad_ids: Array[int] = [-1, -1, -1, -1]
var _controls_config: Dictionary = {}
var _exiting: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_controls_config = _load_controls_config()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	var initial_pads: Array[int] = Input.get_connected_joypads()
	for i: int in range(mini(initial_pads.size(), MAX_PLAYERS)):
		player_pad_ids[i] = initial_pads[i]
	rebuild_input_map()


func _input(event: InputEvent) -> void:
	if _exiting:
		return

	# Arcade cabinet clean exit: holding Start + Coin simultaneously on any player slot or joypad.
	for player_index: int in range(MAX_PLAYERS):
		if is_action_pressed(player_index, "start") and is_action_pressed(player_index, "coin"):
			request_quit()
			return

	if event is InputEventJoypadButton:
		var joy_ev: InputEventJoypadButton = event as InputEventJoypadButton
		if joy_ev.pressed:
			var dev: int = joy_ev.device
			if Input.is_joy_button_pressed(dev, JOY_BUTTON_START) and Input.is_joy_button_pressed(dev, JOY_BUTTON_BACK):
				request_quit()
				return


func request_quit() -> void:
	_request_clean_exit()


func _load_controls_config() -> Dictionary:
	var candidate_paths: Array[String] = []
	var exe_dir: String = OS.get_executable_path().get_base_dir()
	if not exe_dir.is_empty():
		candidate_paths.append(exe_dir.path_join("controls.json"))
	candidate_paths.append("user://controls.json")
	candidate_paths.append("res://config/controls.json")

	for path: String in candidate_paths:
		if FileAccess.file_exists(path):
			var text: String = FileAccess.get_file_as_string(path)
			var parsed: Variant = JSON.parse_string(text)
			if parsed is Dictionary:
				return parsed as Dictionary
	return {}


func reload_controls_config() -> void:
	_controls_config = _load_controls_config()
	rebuild_input_map()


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
	if get_tree() != null:
		get_tree().paused = false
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

	_rebuild_system_actions()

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


func _rebuild_system_actions() -> void:
	if InputMap.has_action(PAUSE_ACTION):
		InputMap.action_erase_events(PAUSE_ACTION)
	else:
		InputMap.add_action(PAUSE_ACTION)

	var sys_cfg: Dictionary = _controls_config.get("system", {}) as Dictionary
	var pause_keys: Array = sys_cfg.get("pause_keys", ["Escape"]) as Array
	if pause_keys.is_empty():
		_add_key(PAUSE_ACTION, KEY_ESCAPE)
	else:
		for key_str: Variant in pause_keys:
			var kc: int = _parse_key_name(String(key_str))
			if kc != KEY_NONE:
				_add_key(PAUSE_ACTION, kc as Key)


func _parse_key_name(name: String) -> int:
	var upper: String = name.strip_edges().to_upper()
	if KEY_NAME_MAP.has(upper):
		return int(KEY_NAME_MAP[upper])
	var found: Key = OS.find_keycode_from_string(name.strip_edges())
	return int(found)


func _parse_joy_button_name(name: String) -> int:
	var upper: String = name.strip_edges().to_upper()
	if JOY_BUTTON_NAME_MAP.has(upper):
		return int(JOY_BUTTON_NAME_MAP[upper])
	return -1


func _bind_keyboard_for_player(player_index: int) -> void:
	var players_cfg: Dictionary = _controls_config.get("players", {}) as Dictionary
	var p_key: String = "p%d" % (player_index + 1)
	var p_cfg: Dictionary = players_cfg.get(p_key, {}) as Dictionary
	var keys_cfg: Dictionary = p_cfg.get("keys", {}) as Dictionary

	if not keys_cfg.is_empty():
		var bound_any: bool = false
		for suffix: String in ACTION_SUFFIXES:
			var key_list: Variant = keys_cfg.get(suffix)
			if key_list is Array:
				for item: Variant in (key_list as Array):
					var kc: int = _parse_key_name(String(item))
					if kc != KEY_NONE:
						_add_key(action_name(player_index, suffix), kc as Key)
						bound_any = true
		if bound_any:
			return

	# Built-in fallback defaults when controls.json is absent or omits a player.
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
		_add_key(action_name(0, "start"), KEY_1)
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
		_add_key(action_name(1, "start"), KEY_2)
		_add_key(action_name(1, "coin"), KEY_6)
		_add_key(action_name(1, "coin"), KEY_KP_0)
	elif player_index == 2:
		_add_key(action_name(2, "left"), KEY_F)
		_add_key(action_name(2, "right"), KEY_H)
		_add_key(action_name(2, "up"), KEY_T)
		_add_key(action_name(2, "down"), KEY_G)
		_add_key(action_name(2, "attack"), KEY_R)
		_add_key(action_name(2, "jump"), KEY_Y)
		_add_key(action_name(2, "power"), KEY_U)
		_add_key(action_name(2, "start"), KEY_3)
		_add_key(action_name(2, "coin"), KEY_7)
	elif player_index == 3:
		_add_key(action_name(3, "left"), KEY_KP_4)
		_add_key(action_name(3, "right"), KEY_KP_6)
		_add_key(action_name(3, "up"), KEY_KP_8)
		_add_key(action_name(3, "down"), KEY_KP_5)
		_add_key(action_name(3, "attack"), KEY_KP_7)
		_add_key(action_name(3, "jump"), KEY_KP_9)
		_add_key(action_name(3, "power"), KEY_KP_ADD)
		_add_key(action_name(3, "start"), KEY_4)
		_add_key(action_name(3, "coin"), KEY_8)


func _bind_joypad_for_player(player_index: int, device_id: int) -> void:
	_add_joy_axis(action_name(player_index, "left"), device_id, JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis(action_name(player_index, "right"), device_id, JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis(action_name(player_index, "up"), device_id, JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis(action_name(player_index, "down"), device_id, JOY_AXIS_LEFT_Y, 1.0)

	var players_cfg: Dictionary = _controls_config.get("players", {}) as Dictionary
	var p_key: String = "p%d" % (player_index + 1)
	var p_cfg: Dictionary = players_cfg.get(p_key, {}) as Dictionary
	var joy_cfg: Dictionary = p_cfg.get("joy_buttons", {}) as Dictionary

	if not joy_cfg.is_empty():
		var bound_any: bool = false
		for suffix: String in ACTION_SUFFIXES:
			var btn_list: Variant = joy_cfg.get(suffix)
			if btn_list is Array:
				for item: Variant in (btn_list as Array):
					var btn: int = _parse_joy_button_name(String(item))
					if btn >= 0:
						_add_joy_button(action_name(player_index, suffix), device_id, btn as JoyButton)
						bound_any = true
		if bound_any:
			return

	_add_joy_button(action_name(player_index, "left"), device_id, JOY_BUTTON_DPAD_LEFT)
	_add_joy_button(action_name(player_index, "right"), device_id, JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button(action_name(player_index, "up"), device_id, JOY_BUTTON_DPAD_UP)
	_add_joy_button(action_name(player_index, "down"), device_id, JOY_BUTTON_DPAD_DOWN)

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


func is_pause_just_pressed() -> bool:
	return InputMap.has_action(PAUSE_ACTION) and Input.is_action_just_pressed(PAUSE_ACTION)


func get_any_coin_just_pressed() -> int:
	for i: int in range(MAX_PLAYERS):
		if is_action_just_pressed(i, "coin"):
			return i
	return -1


func get_any_start_just_pressed() -> int:
	for i: int in range(MAX_PLAYERS):
		if is_action_just_pressed(i, "start"):
			return i
	return -1
