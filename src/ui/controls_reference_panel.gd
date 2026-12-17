class_name ControlsReferencePanel
extends ColorRect

## Reusable 1920x1080 CPS-1 medieval stone-and-brass arcade moveset & Batocera bindings modal.

signal closed()

const UI_THEME := preload("res://src/ui/arcade_ui_theme.gd")


func _init() -> void:
	position = Vector2.ZERO
	size = Vector2(1920.0, 1080.0)
	color = Color(0.02, 0.02, 0.05, 0.86)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_build_ui()


func _build_ui() -> void:
	var frame := UI_THEME.make_ninepatch_panel(
		Vector2(150.0, 72.0),
		Vector2(1620.0, 936.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.65
	)
	add_child(frame)

	var header_banner := UI_THEME.make_crimson_plaque(Vector2(280.0, 28.0), Vector2(1060.0, 66.0), 0.42)
	frame.add_child(header_banner)
	header_banner.add_child(UI_THEME.make_label(
		"ARCADE CONTROLS & MOVESET",
		Vector2(20.0, 8.0),
		Vector2(1020.0, 50.0),
		32,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		5,
		true
	))

	frame.add_child(UI_THEME.make_divider(Vector2(360.0, 98.0), 900.0, 34.0))

	# Left column: 3-button moveset
	var left_box := UI_THEME.make_ninepatch_panel(
		Vector2(48.0, 138.0),
		Vector2(746.0, 704.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.45
	)
	frame.add_child(left_box)
	left_box.add_child(UI_THEME.make_label(
		"3-BUTTON COMBAT SCHEME",
		Vector2(26.0, 22.0),
		Vector2(694.0, 36.0),
		20,
		Color(1.0, 0.86, 0.32, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))
	left_box.add_child(UI_THEME.make_divider(Vector2(120.0, 58.0), 506.0, 24.0))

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
		var y: float = 94.0 + float(i) * 58.0
		var row := moves[i]
		left_box.add_child(UI_THEME.make_chevron(true, Vector2(24.0, y + 12.0), Vector2(20.0, 20.0)))
		left_box.add_child(UI_THEME.make_label(
			String(row[0]),
			Vector2(50.0, y),
			Vector2(256.0, 44.0),
			15,
			Color(0.55, 0.92, 1.0, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))
		left_box.add_child(UI_THEME.make_label(
			String(row[1]),
			Vector2(310.0, y),
			Vector2(414.0, 44.0),
			15,
			Color(0.95, 0.94, 0.92, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))

	# Right column: 1-4P Batocera / Keyboard bindings
	var right_box := UI_THEME.make_ninepatch_panel(
		Vector2(826.0, 138.0),
		Vector2(746.0, 704.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.45
	)
	frame.add_child(right_box)
	right_box.add_child(UI_THEME.make_label(
		"1-4P BINDINGS (GAMEPADS & KEYBOARD)",
		Vector2(26.0, 22.0),
		Vector2(694.0, 36.0),
		20,
		Color(1.0, 0.86, 0.32, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))
	right_box.add_child(UI_THEME.make_divider(Vector2(120.0, 58.0), 506.0, 24.0))

	var bindings: Array[Array] = [
		["USB GAMEPAD (P1-P4)", "Stick/D-Pad: Move  X/B: Atk  A: Jump  Y/R1: Power\nStart: Start/Pause  Back/Select: Insert Coin", Color(1.0, 0.9, 0.45, 1.0)],
		["PLAYER 1 KEYBOARD", "Move: WASD  Atk: J/Z  Jump: K/X/Space\nPower: L/C  Start: Enter/1  Coin: 5/Backspace", UI_THEME.get_player_color(0)],
		["PLAYER 2 KEYBOARD", "Move: Arrows  Atk: ,/KP1  Jump: ./KP2\nPower: //KP3  Start: KP_Enter/2  Coin: 6/KP0", UI_THEME.get_player_color(1)],
		["PLAYER 3 KEYBOARD", "Move: T F G H  Atk: R  Jump: Y  Power: U\nStart: 3  Coin: 7", UI_THEME.get_player_color(2)],
		["PLAYER 4 KEYBOARD", "Move: KP 8/4/5/6  Atk: KP7  Jump: KP9  Power: KP+\nStart: 4  Coin: 8", UI_THEME.get_player_color(3)],
		["BATOCERA OVERRIDE", "Edit config/controls.json (or place controls.json\nnext to binary) to remap any key/button.", Color(0.75, 0.88, 0.98, 1.0)],
	]
	for i: int in range(bindings.size()):
		var y: float = 94.0 + float(i) * 98.0
		var b := bindings[i]
		right_box.add_child(UI_THEME.make_label(
			String(b[0]),
			Vector2(28.0, y),
			Vector2(690.0, 26.0),
			17,
			b[2] as Color,
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))
		right_box.add_child(UI_THEME.make_label(
			String(b[1]),
			Vector2(28.0, y + 28.0),
			Vector2(690.0, 58.0),
			14,
			Color(0.92, 0.92, 0.95, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))

	frame.add_child(UI_THEME.make_label(
		"PRESS ATTACK / START / ESC TO CLOSE",
		Vector2(40.0, 858.0),
		Vector2(1540.0, 44.0),
		20,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	closed.emit()
