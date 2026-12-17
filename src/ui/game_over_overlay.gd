class_name GameOverOverlay
extends CanvasLayer

## CPS-1 Game Over Summary Overlay (layer = 32) with unlimited Coin inserts, Retry, Char Select, and Title.

signal retry_requested()
signal char_select_requested()
signal title_requested()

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

	var box := ArcadeUITheme.make_bordered_panel(
		Vector2(480.0, 190.0),
		Vector2(960.0, 690.0),
		ArcadeUITheme.CRIMSON_BORDER,
		Color(0.06, 0.04, 0.10, 0.97),
		6.0
	)
	bg.add_child(box)

	box.add_child(ArcadeUITheme.make_label(
		"GAME OVER",
		Vector2(30.0, 28.0),
		Vector2(900.0, 88.0),
		78,
		Color(1.0, 0.28, 0.22, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		8
	))

	_gold_label = ArcadeUITheme.make_label(
		"TOTAL GOLD: 00000",
		Vector2(30.0, 134.0),
		Vector2(900.0, 44.0),
		30,
		Color(1.0, 0.88, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		5
	)
	box.add_child(_gold_label)

	_credit_label = ArcadeUITheme.make_label(
		"CREDIT 00  •  PRESS COIN TO INSERT CREDITS",
		Vector2(30.0, 184.0),
		Vector2(900.0, 38.0),
		22,
		Color(0.75, 0.92, 1.0, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	box.add_child(_credit_label)

	_warn_label = ArcadeUITheme.make_label(
		"",
		Vector2(30.0, 232.0),
		Vector2(900.0, 36.0),
		22,
		Color(1.0, 0.42, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	box.add_child(_warn_label)

	_rows.clear()
	for i: int in range(ITEMS.size()):
		var ry: float = 290.0 + float(i) * 96.0
		var row_bg := ColorRect.new()
		row_bg.position = Vector2(120.0, ry)
		row_bg.size = Vector2(720.0, 76.0)
		row_bg.color = Color(0.12, 0.08, 0.18, 0.92)
		box.add_child(row_bg)

		var cursor := ArcadeUITheme.make_label(
			"▶",
			Vector2(18.0, 12.0),
			Vector2(44.0, 52.0),
			32,
			Color(1.0, 0.88, 0.26, 1.0),
			HORIZONTAL_ALIGNMENT_CENTER,
			4
		)
		row_bg.add_child(cursor)

		var lbl := ArcadeUITheme.make_label(
			ITEMS[i],
			Vector2(66.0, 10.0),
			Vector2(610.0, 56.0),
			30,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER,
			5
		)
		row_bg.add_child(lbl)
		_rows.append({"bg": row_bg, "cursor": cursor, "label": lbl})

	box.add_child(ArcadeUITheme.make_label(
		"UP/DOWN: SELECT   •   ATK / START: CONFIRM   •   COIN: +1 CREDIT",
		Vector2(30.0, 618.0),
		Vector2(900.0, 40.0),
		19,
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

	if InputRouter.get_any_coin_just_pressed() >= 0:
		GameManager.insert_coin(1)
		_coin_warn_timer = 0.0
		if _warn_label != null:
			_warn_label.text = ""

	if InputRouter.get_any_start_just_pressed() >= 0:
		_activate(_selected_idx)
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
		(r["bg"] as ColorRect).color = Color(0.36, 0.12, 0.14, 0.96) if sel else Color(0.10, 0.08, 0.18, 0.86)
		(r["cursor"] as Label).visible = sel
		(r["label"] as Label).modulate = Color(1.0, 0.92, 0.28, 1.0) if sel else Color(0.86, 0.86, 0.92, 0.92)


func _on_credits_changed(new_credits: int) -> void:
	if _credit_label != null:
		_credit_label.text = "CREDIT %02d  •  PRESS COIN (5/6/7/8/SELECT) TO ADD CREDITS" % new_credits
