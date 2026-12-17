class_name GameOverOverlay
extends CanvasLayer
const GameAudio := preload("res://src/autoload/audio_manager.gd")

## CPS-1 Medieval Stone & Crimson Game Over Overlay (layer = 32) with unlimited Coin inserts.

signal retry_requested()
signal char_select_requested()
signal title_requested()

const UI_THEME := preload("res://src/ui/arcade_ui_theme.gd")

const ITEMS: Array[String] = [
	"RETRY STAGE (1 CREDIT)",
	"CHARACTER SELECT",
	"RETURN TO TITLE",
]

var _selected_idx: int = 0
var _nav_cooldown: float = 0.0
var _open_guard_frames: int = 0
var _coin_warn_timer: float = 0.0
var _rows: Array[Dictionary] = []

var _gold_label: Label = null
var _credit_label: Label = null
var _warn_label: Label = null


func _ready() -> void:
	layer = 32
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GameManager.credits_changed.connect(_on_credits_changed)
	visible = false


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(1920.0, 1080.0)
	bg.color = Color(0.04, 0.01, 0.03, 0.84)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)

	var box := UI_THEME.make_ninepatch_panel(
		Vector2(440.0, 160.0),
		Vector2(1040.0, 750.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.65
	)
	bg.add_child(box)

	var banner := UI_THEME.make_crimson_plaque(Vector2(210.0, 32.0), Vector2(620.0, 104.0), 0.48)
	box.add_child(banner)
	banner.add_child(UI_THEME.make_label(
		"GAME OVER",
		Vector2(20.0, 12.0),
		Vector2(580.0, 80.0),
		58,
		Color(1.0, 0.30, 0.24, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		7,
		true
	))

	box.add_child(UI_THEME.make_divider(Vector2(220.0, 146.0), 600.0, 34.0))

	_gold_label = UI_THEME.make_label(
		"GOLD EARNED: 00000",
		Vector2(40.0, 188.0),
		Vector2(960.0, 44.0),
		24,
		Color(1.0, 0.88, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		5
	)
	box.add_child(_gold_label)

	_credit_label = UI_THEME.make_label(
		"CREDIT 00  •  PRESS COIN TO ADD CREDITS",
		Vector2(40.0, 236.0),
		Vector2(960.0, 36.0),
		17,
		Color(0.75, 0.92, 1.0, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	box.add_child(_credit_label)

	_warn_label = UI_THEME.make_label(
		"",
		Vector2(40.0, 278.0),
		Vector2(960.0, 34.0),
		18,
		Color(1.0, 0.42, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	box.add_child(_warn_label)

	_rows.clear()
	for i: int in range(ITEMS.size()):
		var ry: float = 330.0 + float(i) * 102.0
		var active_bg := UI_THEME.make_crimson_plaque(Vector2(140.0, ry), Vector2(760.0, 82.0), 0.42)
		box.add_child(active_bg)
		var idle_bg := UI_THEME.make_ninepatch_panel(Vector2(140.0, ry), Vector2(760.0, 82.0), UI_THEME.TEX_STONE_PANEL, 56, 0.38)
		box.add_child(idle_bg)

		var cursor := UI_THEME.make_cursor_arrow(Vector2(160.0, ry + 25.0), Vector2(54.0, 30.0))
		box.add_child(cursor)

		var lbl := UI_THEME.make_label(
			ITEMS[i],
			Vector2(224.0, ry + 13.0),
			Vector2(616.0, 56.0),
			23,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER,
			5
		)
		box.add_child(lbl)
		_rows.append({"active_bg": active_bg, "idle_bg": idle_bg, "cursor": cursor, "label": lbl})

	box.add_child(UI_THEME.make_label(
		"UP/DOWN: SELECT  •  ATK/START: CONFIRM  •  COIN: +1 CREDIT",
		Vector2(40.0, 670.0),
		Vector2(960.0, 38.0),
		15,
		Color(0.88, 0.88, 0.94, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))


func open_game_over(gold_total: int) -> void:
	_selected_idx = 0
	_open_guard_frames = 4
	_nav_cooldown = 0.0
	_coin_warn_timer = 0.0
	if _gold_label != null:
		_gold_label.text = "GOLD EARNED: %05d" % gold_total
	_on_credits_changed(GameManager.credits)
	_refresh_cursor()
	visible = true
	GameManager.set_paused(true)


func _process(delta: float) -> void:
	if not visible:
		return
	if _open_guard_frames > 0:
		_open_guard_frames -= 1
		return
	if _nav_cooldown > 0.0:
		_nav_cooldown = maxf(0.0, _nav_cooldown - delta)
	if _coin_warn_timer > 0.0:
		_coin_warn_timer = maxf(0.0, _coin_warn_timer - delta)
		if _coin_warn_timer <= 0.0 and _warn_label != null:
			_warn_label.text = ""

	var pulse_x: float = roundf(sin(float(Time.get_ticks_msec()) * 0.008) * 6.0)
	for r: Dictionary in _rows:
		var c: TextureRect = r["cursor"] as TextureRect
		if c.visible:
			c.position.x = 160.0 + pulse_x

	if InputRouter.get_any_coin_just_pressed() >= 0:
		GameManager.insert_coin(1)
		GameAudio.play_sfx(&"coin_insert", 0.0, 0.0, 80)
		_coin_warn_timer = 0.0
		if _warn_label != null:
			_warn_label.text = ""

	if InputRouter.get_any_start_just_pressed() >= 0:
		GameAudio.play_sfx(&"menu_confirm", 0.0, 0.02, 60)
		_activate(_selected_idx)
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
			if not GameManager.spend_credit():
				_coin_warn_timer = 1.6
				if _warn_label != null:
					_warn_label.text = "INSERT COIN FIRST TO RETRY!"
				return
			visible = false
			HitstopManager.clear_effects()
			GameManager.set_paused(false)
			retry_requested.emit()
		1:
			visible = false
			HitstopManager.clear_effects()
			GameManager.set_paused(false)
			char_select_requested.emit()
		2:
			visible = false
			HitstopManager.clear_effects()
			GameManager.set_paused(false)
			title_requested.emit()


func _refresh_cursor() -> void:
	for i: int in range(_rows.size()):
		var r: Dictionary = _rows[i]
		var sel: bool = (i == _selected_idx)
		(r["active_bg"] as Control).visible = sel
		(r["idle_bg"] as Control).visible = not sel
		(r["cursor"] as TextureRect).visible = sel
		(r["label"] as Label).modulate = Color(1.0, 0.92, 0.28, 1.0) if sel else Color(0.86, 0.86, 0.92, 0.92)


func _on_credits_changed(new_credits: int) -> void:
	if _credit_label != null:
		_credit_label.text = "CREDIT %02d  •  PRESS COIN (5/6/7/8/SELECT) TO ADD CREDITS" % new_credits
