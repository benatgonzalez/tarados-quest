class_name ControlsReferencePanel
extends ColorRect

## Reusable 1920x1080 CPS-1 medieval stone-and-brass arcade moveset, Batocera bindings,
## and live Background Music / Sound Effects volume sliders.

signal closed()

const UI_THEME := preload("res://src/ui/arcade_ui_theme.gd")
const AUDIO_MGR_SCRIPT := preload("res://src/autoload/audio_manager.gd")

var _focus_idx: int = 0  # 0 = BGM, 1 = SFX, 2 = CLOSE
var _nav_cd: float = 0.0
var _step_cd: float = 0.0
var _open_guard_frames: int = 0
var _syncing_sliders: bool = false

var _bgm_slider: HSlider = null
var _sfx_slider: HSlider = null
var _bgm_val_lbl: Label = null
var _sfx_val_lbl: Label = null
var _bgm_row_highlight: Control = null
var _sfx_row_highlight: Control = null
var _close_btn_bg: Control = null
var _cursor: TextureRect = null


func _init() -> void:
	position = Vector2.ZERO
	size = Vector2(1920.0, 1080.0)
	color = Color(0.02, 0.02, 0.05, 0.86)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _build_ui() -> void:
	var frame := UI_THEME.make_ninepatch_panel(
		Vector2(150.0, 62.0),
		Vector2(1620.0, 956.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.65
	)
	add_child(frame)

	var header_banner := UI_THEME.make_crimson_plaque(Vector2(280.0, 26.0), Vector2(1060.0, 64.0), 0.42)
	frame.add_child(header_banner)
	header_banner.add_child(UI_THEME.make_label(
		"CONTROLS, MOVESET & AUDIO",
		Vector2(20.0, 7.0),
		Vector2(1020.0, 50.0),
		30,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		5,
		true
	))

	frame.add_child(UI_THEME.make_divider(Vector2(360.0, 94.0), 900.0, 30.0))

	# Left column: 3-button moveset
	var left_box := UI_THEME.make_ninepatch_panel(
		Vector2(48.0, 128.0),
		Vector2(746.0, 592.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.45
	)
	frame.add_child(left_box)
	left_box.add_child(UI_THEME.make_label(
		"3-BUTTON COMBAT SCHEME",
		Vector2(26.0, 18.0),
		Vector2(694.0, 32.0),
		19,
		Color(1.0, 0.86, 0.32, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))
	left_box.add_child(UI_THEME.make_divider(Vector2(120.0, 52.0), 506.0, 20.0))

	var moves: Array[Array] = [
		["8-WAY STICK / D-PAD", "Move & Z-Lane (Double-tap L/R to Dash)"],
		["ATTACK (TAP CHAIN)", "3- or 4-Hit Combo (Knockdown Finisher)"],
		["HOLD ATTACK (0.5S)", "Heavy / Ranged / Guard Break"],
		["DASH + ATTACK", "Forward, Forward + Attack Gap Closer"],
		["JUMP -> ATTACK", "Aerial Dive / Slash Attack"],
		["JUMP + ATTACK", "Simultaneous Rising Anti-Air"],
		["POWER (35%-99% MP)", "Special 'Get Off Me' 360 + i-Frames"],
		["TAP POWER (100% MP)", "Solo Ultimate Screen-Clearer"],
		["HOLD POWER (100%)", "Duo Ultimate Call-Out (2nd Hero Joins)"],
		["START + COIN (HOLD)", "Instant Clean Exit (Cabinet / Batocera)"],
	]
	for i: int in range(moves.size()):
		var y: float = 82.0 + float(i) * 48.0
		var row := moves[i]
		left_box.add_child(UI_THEME.make_chevron(true, Vector2(24.0, y + 10.0), Vector2(18.0, 18.0)))
		left_box.add_child(UI_THEME.make_label(
			String(row[0]),
			Vector2(48.0, y),
			Vector2(258.0, 38.0),
			14,
			Color(0.55, 0.92, 1.0, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))
		left_box.add_child(UI_THEME.make_label(
			String(row[1]),
			Vector2(310.0, y),
			Vector2(414.0, 38.0),
			14,
			Color(0.95, 0.94, 0.92, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))

	# Right column: 1-4P Batocera / Keyboard bindings
	var right_box := UI_THEME.make_ninepatch_panel(
		Vector2(826.0, 128.0),
		Vector2(746.0, 592.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.45
	)
	frame.add_child(right_box)
	right_box.add_child(UI_THEME.make_label(
		"1-4P BINDINGS (GAMEPADS & KEYBOARD)",
		Vector2(26.0, 18.0),
		Vector2(694.0, 32.0),
		19,
		Color(1.0, 0.86, 0.32, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))
	right_box.add_child(UI_THEME.make_divider(Vector2(120.0, 52.0), 506.0, 20.0))

	var bindings: Array[Array] = [
		["USB GAMEPAD (P1-P4)", "Stick/D-Pad: Move  X/B: Atk  A: Jump  Y/R1: Power\nStart: Start/Pause  Back/Select: Insert Coin", Color(1.0, 0.9, 0.45, 1.0)],
		["PLAYER 1 KEYBOARD", "Move: WASD  Atk: J/Z  Jump: K/X/Space\nPower: L/C  Start: Enter/1  Coin: 5/Backspace", UI_THEME.get_player_color(0)],
		["PLAYER 2 KEYBOARD", "Move: Arrows  Atk: ,/KP1  Jump: ./KP2\nPower: //KP3  Start: KP_Enter/2  Coin: 6/KP0", UI_THEME.get_player_color(1)],
		["PLAYER 3 KEYBOARD", "Move: T F G H  Atk: R  Jump: Y  Power: U\nStart: 3  Coin: 7", UI_THEME.get_player_color(2)],
		["PLAYER 4 KEYBOARD", "Move: KP 8/4/5/6  Atk: KP7  Jump: KP9  Power: KP+\nStart: 4  Coin: 8", UI_THEME.get_player_color(3)],
		["BATOCERA OVERRIDE", "Edit config/controls.json (or place controls.json\nnext to binary) to remap any key/button.", Color(0.75, 0.88, 0.98, 1.0)],
	]
	for i: int in range(bindings.size()):
		var y: float = 82.0 + float(i) * 82.0
		var b := bindings[i]
		right_box.add_child(UI_THEME.make_label(
			String(b[0]),
			Vector2(28.0, y),
			Vector2(690.0, 24.0),
			16,
			b[2] as Color,
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))
		right_box.add_child(UI_THEME.make_label(
			String(b[1]),
			Vector2(28.0, y + 24.0),
			Vector2(690.0, 50.0),
			13,
			Color(0.92, 0.92, 0.95, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))

	# Audio Volume Panel (BGM & SFX sliders)
	var audio_box := UI_THEME.make_ninepatch_panel(
		Vector2(48.0, 732.0),
		Vector2(1524.0, 118.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.40
	)
	frame.add_child(audio_box)
	audio_box.add_child(UI_THEME.make_label(
		"AUDIO VOLUME",
		Vector2(28.0, 10.0),
		Vector2(1468.0, 28.0),
		17,
		Color(1.0, 0.86, 0.32, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))

	# BGM Slider Block
	_bgm_row_highlight = UI_THEME.make_crimson_plaque(Vector2(28.0, 42.0), Vector2(716.0, 62.0), 0.32)
	audio_box.add_child(_bgm_row_highlight)
	audio_box.add_child(UI_THEME.make_label(
		"BACKGROUND MUSIC",
		Vector2(92.0, 46.0),
		Vector2(250.0, 54.0),
		15,
		Color(0.96, 0.94, 0.88, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		3
	))
	var bgm_built: Dictionary = _build_medieval_slider(audio_box, Vector2(346.0, 55.0), 286.0, Color(0.28, 0.74, 1.0, 1.0))
	_bgm_slider = bgm_built["slider"] as HSlider
	_bgm_slider.value_changed.connect(_on_bgm_slider_changed)
	_bgm_val_lbl = UI_THEME.make_label(
		"100%",
		Vector2(642.0, 46.0),
		Vector2(86.0, 54.0),
		16,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_RIGHT,
		3
	)
	audio_box.add_child(_bgm_val_lbl)

	# SFX Slider Block
	_sfx_row_highlight = UI_THEME.make_crimson_plaque(Vector2(780.0, 42.0), Vector2(716.0, 62.0), 0.32)
	audio_box.add_child(_sfx_row_highlight)
	audio_box.add_child(UI_THEME.make_label(
		"SOUND EFFECTS",
		Vector2(844.0, 46.0),
		Vector2(250.0, 54.0),
		15,
		Color(0.96, 0.94, 0.88, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		3
	))
	var sfx_built: Dictionary = _build_medieval_slider(audio_box, Vector2(1098.0, 55.0), 286.0, Color(1.0, 0.72, 0.22, 1.0))
	_sfx_slider = sfx_built["slider"] as HSlider
	_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	_sfx_val_lbl = UI_THEME.make_label(
		"100%",
		Vector2(1394.0, 46.0),
		Vector2(86.0, 54.0),
		16,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_RIGHT,
		3
	)
	audio_box.add_child(_sfx_val_lbl)

	# Close Button + Footer Hint
	_close_btn_bg = UI_THEME.make_crimson_plaque(Vector2(650.0, 864.0), Vector2(320.0, 54.0), 0.34)
	frame.add_child(_close_btn_bg)
	var close_btn := Button.new()
	close_btn.position = Vector2(650.0, 864.0)
	close_btn.size = Vector2(320.0, 54.0)
	close_btn.flat = true
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close)
	frame.add_child(close_btn)
	_close_btn_bg.add_child(UI_THEME.make_label(
		"CLOSE",
		Vector2(16.0, 6.0),
		Vector2(288.0, 42.0),
		20,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))

	frame.add_child(UI_THEME.make_label(
		"UP/DOWN: SELECT  •  L/R OR DRAG: VOLUME  •  ESC/START: CLOSE",
		Vector2(48.0, 872.0),
		Vector2(586.0, 38.0),
		13,
		Color(0.84, 0.88, 0.96, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		3
	))

	_cursor = UI_THEME.make_cursor_arrow(Vector2(88.0, 788.0), Vector2(46.0, 26.0))
	frame.add_child(_cursor)


func _build_medieval_slider(parent: Control, pos: Vector2, width: float, fill_col: Color) -> Dictionary:
	var bezel := UI_THEME.make_ninepatch_panel(
		Vector2(pos.x - 18.0, pos.y + 4.0),
		Vector2(width + 36.0, 28.0),
		UI_THEME.TEX_BAR_FRAME,
		46,
		0.74
	)
	var np: NinePatchRect = bezel.get_node("FrameNinePatch") as NinePatchRect
	if np != null:
		np.patch_margin_top = 8
		np.patch_margin_bottom = 9
	parent.add_child(bezel)

	var slider := HSlider.new()
	slider.position = pos
	slider.size = Vector2(width, 36.0)
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = 1.0
	slider.focus_mode = Control.FOCUS_NONE
	slider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var track_bg := StyleBoxFlat.new()
	track_bg.bg_color = Color(0.10, 0.07, 0.14, 0.96)
	track_bg.content_margin_top = 7.0
	track_bg.content_margin_bottom = 7.0

	var track_fill := StyleBoxFlat.new()
	track_fill.bg_color = fill_col
	track_fill.content_margin_top = 7.0
	track_fill.content_margin_bottom = 7.0

	slider.add_theme_stylebox_override("slider", track_bg)
	slider.add_theme_stylebox_override("grabber_area", track_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", track_fill)
	slider.add_theme_icon_override("grabber", UI_THEME.TEX_STAR_MEDIEVAL)
	slider.add_theme_icon_override("grabber_highlight", UI_THEME.TEX_STAR_MEDIEVAL)
	parent.add_child(slider)

	return {"slider": slider, "bezel": bezel}


func open() -> void:
	_focus_idx = 0
	_open_guard_frames = 2
	_nav_cd = 0.0
	_step_cd = 0.0
	_sync_from_game_manager()
	_refresh_focus()
	visible = true


func close() -> void:
	visible = false
	AUDIO_MGR_SCRIPT.play_sfx(&"menu_back", 0.0, 0.02, 60)
	closed.emit()


func _sync_from_game_manager() -> void:
	_syncing_sliders = true
	if _bgm_slider != null:
		_bgm_slider.value = GameManager.bgm_volume
	if _sfx_slider != null:
		_sfx_slider.value = GameManager.sfx_volume
	_syncing_sliders = false
	_update_value_labels()


func _update_value_labels() -> void:
	if _bgm_val_lbl != null:
		_bgm_val_lbl.text = "MUTE" if GameManager.bgm_volume <= 0.005 else "%d%%" % roundi(GameManager.bgm_volume * 100.0)
	if _sfx_val_lbl != null:
		_sfx_val_lbl.text = "MUTE" if GameManager.sfx_volume <= 0.005 else "%d%%" % roundi(GameManager.sfx_volume * 100.0)


func _on_bgm_slider_changed(new_val: float) -> void:
	if _syncing_sliders:
		return
	GameManager.set_bgm_volume(new_val)
	_update_value_labels()


func _on_sfx_slider_changed(new_val: float) -> void:
	if _syncing_sliders:
		return
	GameManager.set_sfx_volume(new_val)
	_update_value_labels()
	AUDIO_MGR_SCRIPT.play_sfx(&"menu_move", 0.0, 0.02, 75)


func _process(delta: float) -> void:
	if not visible:
		return
	if _open_guard_frames > 0:
		_open_guard_frames -= 1
		return
	if _nav_cd > 0.0:
		_nav_cd = maxf(0.0, _nav_cd - delta)
	if _step_cd > 0.0:
		_step_cd = maxf(0.0, _step_cd - delta)

	_animate_cursor()

	if InputRouter.is_pause_just_pressed() or InputRouter.get_any_start_just_pressed() >= 0:
		close()
		return

	for p: int in range(InputRouter.MAX_PLAYERS):
		if InputRouter.is_action_just_pressed(p, "jump"):
			close()
			return
		if InputRouter.is_action_just_pressed(p, "attack"):
			if _focus_idx == 2:
				close()
			else:
				_focus_idx = 2
				_refresh_focus()
			return

		var move: Vector2 = InputRouter.get_move_vector(p)
		if _nav_cd <= 0.0:
			if move.y > 0.5 or InputRouter.is_action_just_pressed(p, "down"):
				_focus_idx = (_focus_idx + 1) % 3
				_nav_cd = 0.18
				_refresh_focus()
				return
			elif move.y < -0.5 or InputRouter.is_action_just_pressed(p, "up"):
				_focus_idx = posmod(_focus_idx - 1, 3)
				_nav_cd = 0.18
				_refresh_focus()
				return

		if _focus_idx in [0, 1] and _step_cd <= 0.0:
			var step_dir: int = 0
			if move.x > 0.45 or InputRouter.is_action_just_pressed(p, "right"):
				step_dir = 1
			elif move.x < -0.45 or InputRouter.is_action_just_pressed(p, "left"):
				step_dir = -1
			if step_dir != 0:
				_step_cd = 0.11
				if _focus_idx == 0 and _bgm_slider != null:
					_bgm_slider.value = clampf(_bgm_slider.value + float(step_dir) * 0.05, 0.0, 1.0)
				elif _focus_idx == 1 and _sfx_slider != null:
					_sfx_slider.value = clampf(_sfx_slider.value + float(step_dir) * 0.05, 0.0, 1.0)
				return


func _refresh_focus() -> void:
	if _bgm_row_highlight != null:
		_bgm_row_highlight.visible = (_focus_idx == 0)
	if _sfx_row_highlight != null:
		_sfx_row_highlight.visible = (_focus_idx == 1)
	if _close_btn_bg != null:
		_close_btn_bg.modulate = Color(1.15, 1.15, 1.15, 1.0) if _focus_idx == 2 else Color(0.82, 0.82, 0.88, 0.90)


func _animate_cursor() -> void:
	if _cursor == null:
		return
	var bob: float = roundf(sin(float(Time.get_ticks_msec()) * 0.008) * 5.0)
	match _focus_idx:
		0:
			_cursor.position = Vector2(88.0 + bob, 792.0)
		1:
			_cursor.position = Vector2(840.0 + bob, 792.0)
		2:
			_cursor.position = Vector2(666.0 + bob, 878.0)
