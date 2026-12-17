class_name ControlsReferencePanel
extends ColorRect

## Reusable 1920x1080 CPS-1 arcade moveset & 1-4P Batocera/PC input reference modal.

signal closed()


func _init() -> void:
	position = Vector2.ZERO
	size = Vector2(1920.0, 1080.0)
	color = Color(0.02, 0.02, 0.05, 0.86)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_build_ui()


func _build_ui() -> void:
	var frame := ArcadeUITheme.make_bordered_panel(
		Vector2(180.0, 90.0),
		Vector2(1560.0, 900.0),
		ArcadeUITheme.GOLD_BORDER,
		Color(0.06, 0.05, 0.12, 0.98),
		5.0
	)
	add_child(frame)

	frame.add_child(ArcadeUITheme.make_label(
		"ARCADE CONTROLS & MOVESET REFERENCE",
		Vector2(40.0, 24.0),
		Vector2(1480.0, 48.0),
		36,
		Color(1.0, 0.88, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		6
	))

	# Left column: 3-button moveset
	var left_box := ArcadeUITheme.make_bordered_panel(
		Vector2(36.0, 92.0),
		Vector2(730.0, 690.0),
		Color(0.45, 0.36, 0.18, 1.0),
		Color(0.08, 0.07, 0.15, 0.95),
		3.0
	)
	frame.add_child(left_box)
	left_box.add_child(ArcadeUITheme.make_label(
		"3-BUTTON COMBAT SCHEME (CABINET & GAMEPAD)",
		Vector2(20.0, 16.0),
		Vector2(690.0, 36.0),
		22,
		Color(1.0, 0.84, 0.32, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	))

	var moves: Array[Array] = [
		["8-WAY STICK / D-PAD", "Move & Z-Lane Depth (Double-tap L/R to Dash)"],
		["ATTACK (Tap Chain)", "3- or 4-Hit Basic Combo (Knockdown Finisher)"],
		["HOLD ATTACK (0.5s)", "Heavy / Ranged / Guard Break"],
		["DASH + ATTACK", "Forward, Forward + Attack Gap Closer"],
		["JUMP -> ATTACK", "Aerial Dive / Slash Attack"],
		["JUMP + ATTACK", "Simultaneous Rising Anti-Air"],
		["POWER (35%-99% MP)", "Special 'Get Off Me' 360 Knockback + i-Frames"],
		["TAP POWER (100% MP)", "Solo Ultimate Screen-Clearer"],
		["HOLD POWER (100% MP)", "Duo Ultimate Call-Out (2nd Hero at 100% Joins!)"],
		["START + COIN (HOLD)", "Instant Clean Exit (Cabinet / Batocera)"],
	]
	for i: int in range(moves.size()):
		var y: float = 68.0 + float(i) * 60.0
		var row := moves[i]
		left_box.add_child(ArcadeUITheme.make_label(
			String(row[0]),
			Vector2(20.0, y),
			Vector2(270.0, 48.0),
			18,
			Color(0.55, 0.92, 1.0, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			4
		))
		left_box.add_child(ArcadeUITheme.make_label(
			String(row[1]),
			Vector2(296.0, y),
			Vector2(416.0, 48.0),
			18,
			Color(0.95, 0.94, 0.92, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			4
		))

	# Right column: 1-4P Batocera / Keyboard bindings
	var right_box := ArcadeUITheme.make_bordered_panel(
		Vector2(794.0, 92.0),
		Vector2(730.0, 690.0),
		Color(0.45, 0.36, 0.18, 1.0),
		Color(0.08, 0.07, 0.15, 0.95),
		3.0
	)
	frame.add_child(right_box)
	right_box.add_child(ArcadeUITheme.make_label(
		"1-4 PLAYER BINDINGS (USB GAMEPADS + KEYBOARD)",
		Vector2(20.0, 16.0),
		Vector2(690.0, 36.0),
		22,
		Color(1.0, 0.84, 0.32, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	))

	var bindings: Array[Array] = [
		["USB GAMEPAD (P1-P4)", "Stick/D-Pad: Move   X/B: Atk   A: Jump   Y/R1: Power\nStart: Start/Pause   Back/Select: Insert Coin", Color(1.0, 0.9, 0.45, 1.0)],
		["PLAYER 1 KEYBOARD", "Move: WASD   Atk: J / Z   Jump: K / X / Space\nPower: L / C   Start: Enter / 1   Coin: 5 / Backspace", ArcadeUITheme.get_player_color(0)],
		["PLAYER 2 KEYBOARD", "Move: Arrows   Atk: , / KP1   Jump: . / KP2\nPower: / / KP3   Start: KP_Enter / 2   Coin: 6 / KP0", ArcadeUITheme.get_player_color(1)],
		["PLAYER 3 KEYBOARD", "Move: T F G H   Atk: R   Jump: Y   Power: U\nStart: 3   Coin: 7", ArcadeUITheme.get_player_color(2)],
		["PLAYER 4 KEYBOARD", "Move: KP 8/4/5/6   Atk: KP7   Jump: KP9   Power: KP+\nStart: 4   Coin: 8", ArcadeUITheme.get_player_color(3)],
		["BATOCERA OVERRIDE", "Edit config/controls.json (or place controls.json next\nto the Batocera binary) to remap any key/button.", Color(0.75, 0.88, 0.98, 1.0)],
	]
	for i: int in range(bindings.size()):
		var y: float = 68.0 + float(i) * 102.0
		var b := bindings[i]
		right_box.add_child(ArcadeUITheme.make_label(
			String(b[0]),
			Vector2(20.0, y),
			Vector2(690.0, 28.0),
			19,
			b[2] as Color,
			HORIZONTAL_ALIGNMENT_LEFT,
			4
		))
		right_box.add_child(ArcadeUITheme.make_label(
			String(b[1]),
			Vector2(20.0, y + 30.0),
			Vector2(690.0, 62.0),
			17,
			Color(0.92, 0.92, 0.95, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))

	frame.add_child(ArcadeUITheme.make_label(
		"PRESS ATTACK / START / ESC TO CLOSE",
		Vector2(40.0, 816.0),
		Vector2(1480.0, 48.0),
		24,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		5
	))


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	closed.emit()
