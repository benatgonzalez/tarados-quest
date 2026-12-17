class_name PauseOverlay
extends CanvasLayer
const GameAudio := preload("res://src/autoload/audio_manager.gd")

## CPS-1 Medieval Stone & Brass Pause Overlay (layer = 30) with Gauntlet cursor & Controls modal.

signal resumed()
signal restart_requested()
signal title_requested()

const UI_THEME := preload("res://src/ui/arcade_ui_theme.gd")
const CONTROLS_PANEL_SCRIPT := preload("res://src/ui/controls_reference_panel.gd")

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
var _controls_panel: ColorRect = null


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.position = Vector2.ZERO
	_backdrop.size = Vector2(1920.0, 1080.0)
	_backdrop.color = Color(0.02, 0.02, 0.05, 0.74)
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_backdrop)

	var box := UI_THEME.make_ninepatch_panel(
		Vector2(560.0, 174.0),
		Vector2(800.0, 728.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.62
	)
	_backdrop.add_child(box)

	var hdr := UI_THEME.make_crimson_plaque(Vector2(170.0, 32.0), Vector2(460.0, 76.0), 0.44)
	box.add_child(hdr)
	hdr.add_child(UI_THEME.make_label(
		"PAUSED",
		Vector2(16.0, 8.0),
		Vector2(428.0, 58.0),
		44,
		Color(1.0, 0.90, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		6,
		true
	))

	box.add_child(UI_THEME.make_divider(Vector2(140.0, 118.0), 520.0, 32.0))

	_rows.clear()
	for i: int in range(ITEMS.size()):
		var ry: float = 166.0 + float(i) * 92.0
		var active_bg := UI_THEME.make_crimson_plaque(Vector2(66.0, ry), Vector2(668.0, 74.0), 0.40)
		box.add_child(active_bg)
		var idle_bg := UI_THEME.make_ninepatch_panel(Vector2(66.0, ry), Vector2(668.0, 74.0), UI_THEME.TEX_STONE_PANEL, 56, 0.36)
		box.add_child(idle_bg)

		var cursor := UI_THEME.make_cursor_arrow(Vector2(84.0, ry + 21.0), Vector2(54.0, 30.0))
		box.add_child(cursor)

		var lbl := UI_THEME.make_label(
			ITEMS[i],
			Vector2(148.0, ry + 11.0),
			Vector2(520.0, 52.0),
			22,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER,
			5
		)
		box.add_child(lbl)
		_rows.append({"active_bg": active_bg, "idle_bg": idle_bg, "cursor": cursor, "label": lbl})

	box.add_child(UI_THEME.make_label(
		"UP/DOWN: SELECT  •  ATK/START: CONFIRM  •  ESC: RESUME",
		Vector2(36.0, 650.0),
		Vector2(728.0, 42.0),
		15,
		Color(0.86, 0.88, 0.96, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))

	_controls_panel = CONTROLS_PANEL_SCRIPT.new() as ColorRect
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

	var pulse_x: float = roundf(sin(float(Time.get_ticks_msec()) * 0.008) * 6.0)
	for r: Dictionary in _rows:
		var c: TextureRect = r["cursor"] as TextureRect
		if c.visible:
			c.position.x = 84.0 + pulse_x

	if _controls_panel != null and _controls_panel.visible:
		if InputRouter.is_pause_just_pressed() or InputRouter.get_any_start_just_pressed() >= 0:
			_controls_panel.call("close")
			return
		for p: int in range(InputRouter.MAX_PLAYERS):
			if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "jump"):
				_controls_panel.call("close")
				return
		return

	if InputRouter.is_pause_just_pressed() or InputRouter.get_any_start_just_pressed() >= 0:
		GameAudio.play_sfx(&"menu_back", 0.0, 0.02, 60)
		close_pause()
		return

	for p: int in range(InputRouter.MAX_PLAYERS):
		if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "jump"):
			GameAudio.play_sfx(&"menu_confirm", 0.0, 0.02, 60)
			_activate(_selected_idx)
			return
		if _nav_cooldown <= 0.0:
			var move_y: float = InputRouter.get_move_vector(p).y
			if move_y > 0.5 or InputRouter.is_action_just_pressed(p, "down"):
				_selected_idx = (_selected_idx + 1) % ITEMS.size()
				_nav_cooldown = 0.18
				GameAudio.play_sfx(&"menu_move", -1.0, 0.03, 50)
				_refresh_cursor()
				return
			elif move_y < -0.5 or InputRouter.is_action_just_pressed(p, "up"):
				_selected_idx = posmod(_selected_idx - 1, ITEMS.size())
				_nav_cooldown = 0.18
				GameAudio.play_sfx(&"menu_move", -1.0, 0.03, 50)
				_refresh_cursor()
				return


func _activate(idx: int) -> void:
	match idx:
		0:
			close_pause()
		1:
			if _controls_panel != null:
				_controls_panel.call("open")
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
		(r["active_bg"] as Control).visible = sel
		(r["idle_bg"] as Control).visible = not sel
		(r["cursor"] as TextureRect).visible = sel
		(r["label"] as Label).modulate = Color(1.0, 0.92, 0.28, 1.0) if sel else Color(0.86, 0.86, 0.92, 0.92)
