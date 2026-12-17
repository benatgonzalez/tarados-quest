class_name PauseOverlay
extends CanvasLayer

## CPS-1 Pause Menu Overlay (layer = 30) with Controls reference, Restart, Title, and Quit.
## Coordinates with GameManager & HitstopManager so Ultimate freeze-frames are preserved across pauses.

signal resumed()
signal restart_requested()
signal title_requested()

const ITEMS: Array[String] = [
	"RESUME",
	"CONTROLS & MOVESET",
	"RESTART STAGE",
	"RETURN TO TITLE",
	"QUIT GAME",
]

var _selected_idx: int = 0
var _nav_cooldown: float = 0.0
var _open_guard_frames: int = 0
var _rows: Array[Dictionary] = []
var _backdrop: ColorRect = null
var _controls_panel: ControlsReferencePanel = null


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.position = Vector2.ZERO
	_backdrop.size = Vector2(1920.0, 1080.0)
	_backdrop.color = Color(0.02, 0.02, 0.05, 0.72)
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_backdrop)

	var box := ArcadeUITheme.make_bordered_panel(
		Vector2(600.0, 210.0),
		Vector2(720.0, 640.0),
		ArcadeUITheme.GOLD_BORDER,
		Color(0.06, 0.05, 0.12, 0.96),
		5.0
	)
	_backdrop.add_child(box)

	box.add_child(ArcadeUITheme.make_label(
		"PAUSED",
		Vector2(24.0, 22.0),
		Vector2(672.0, 64.0),
		52,
		Color(1.0, 0.88, 0.26, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		6
	))

	_rows.clear()
	for i: int in range(ITEMS.size()):
		var ry: float = 112.0 + float(i) * 86.0
		var row_bg := ColorRect.new()
		row_bg.position = Vector2(36.0, ry)
		row_bg.size = Vector2(648.0, 70.0)
		row_bg.color = Color(0.12, 0.10, 0.20, 0.90)
		box.add_child(row_bg)

		var cursor := ArcadeUITheme.make_label(
			"▶",
			Vector2(16.0, 10.0),
			Vector2(44.0, 50.0),
			30,
			Color(1.0, 0.88, 0.26, 1.0),
			HORIZONTAL_ALIGNMENT_CENTER,
			4
		)
		row_bg.add_child(cursor)

		var lbl := ArcadeUITheme.make_label(
			ITEMS[i],
			Vector2(64.0, 8.0),
			Vector2(540.0, 54.0),
			30,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER,
			5
		)
		row_bg.add_child(lbl)
		_rows.append({"bg": row_bg, "cursor": cursor, "label": lbl})

	box.add_child(ArcadeUITheme.make_label(
		"UP/DOWN: SELECT   •   ATK / START: CONFIRM   •   ESC / START: RESUME",
		Vector2(20.0, 574.0),
		Vector2(680.0, 42.0),
		18,
		Color(0.84, 0.88, 0.96, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))

	_controls_panel = ControlsReferencePanel.new()
	_backdrop.add_child(_controls_panel)


func open_pause() -> void:
	_selected_idx = 0
	_open_guard_frames = 2
	_nav_cooldown = 0.0
	if _controls_panel != null:
		_controls_panel.visible = false
	_refresh_cursor()
	visible = true
	GameManager.set_paused(true)


func close_pause() -> void:
	if _controls_panel != null:
		_controls_panel.visible = false
	visible = false
	GameManager.set_paused(false)
	resumed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	if _open_guard_frames > 0:
		_open_guard_frames -= 1
		return
	if _nav_cooldown > 0.0:
		_nav_cooldown = maxf(0.0, _nav_cooldown - delta)

	if _controls_panel != null and _controls_panel.visible:
		if InputRouter.is_pause_just_pressed() or InputRouter.get_any_start_just_pressed() >= 0:
			_controls_panel.close()
			return
		for p: int in range(InputRouter.MAX_PLAYERS):
			if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "jump"):
				_controls_panel.close()
				return
		return

	if InputRouter.is_pause_just_pressed() or InputRouter.get_any_start_just_pressed() >= 0:
		close_pause()
		return

	for p: int in range(InputRouter.MAX_PLAYERS):
		if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "jump"):
			_activate(_selected_idx)
			return
		if _nav_cooldown <= 0.0:
			var move_y: float = InputRouter.get_move_vector(p).y
			if move_y > 0.5 or InputRouter.is_action_just_pressed(p, "down"):
				_selected_idx = (_selected_idx + 1) % ITEMS.size()
				_nav_cooldown = 0.18
				_refresh_cursor()
				return
			elif move_y < -0.5 or InputRouter.is_action_just_pressed(p, "up"):
				_selected_idx = posmod(_selected_idx - 1, ITEMS.size())
				_nav_cooldown = 0.18
				_refresh_cursor()
				return


func _activate(idx: int) -> void:
	match idx:
		0:
			close_pause()
		1:
			if _controls_panel != null:
				_controls_panel.open()
		2:
			visible = false
			HitstopManager.clear_effects()
			GameManager.set_paused(false)
			restart_requested.emit()
		3:
			visible = false
			HitstopManager.clear_effects()
			GameManager.set_paused(false)
			title_requested.emit()
		4:
			InputRouter.request_quit()


func _refresh_cursor() -> void:
	for i: int in range(_rows.size()):
		var r: Dictionary = _rows[i]
		var sel: bool = (i == _selected_idx)
		(r["bg"] as ColorRect).color = Color(0.32, 0.14, 0.14, 0.96) if sel else Color(0.11, 0.09, 0.19, 0.85)
		(r["cursor"] as Label).visible = sel
		(r["label"] as Label).modulate = Color(1.0, 0.92, 0.28, 1.0) if sel else Color(0.86, 0.86, 0.92, 0.92)
