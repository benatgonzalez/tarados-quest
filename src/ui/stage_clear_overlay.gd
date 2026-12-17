class_name StageClearOverlay
extends CanvasLayer

## CPS-1 Stage Clear Victory Summary (layer = 32) showing Gold, Last Call Time Bonus,
## surviving heroes, and Play Again / Character Select / Title options.

signal play_again_requested()
signal char_select_requested()
signal title_requested()

const ITEMS: Array[String] = [
	"PLAY AGAIN",
	"CHARACTER SELECT",
	"RETURN TO TITLE",
]

var _selected_idx: int = 0
var _nav_cooldown: float = 0.0
var _open_guard_frames: int = 0
var _rows: Array[Dictionary] = []

var _gold_val_lbl: Label = null
var _time_val_lbl: Label = null
var _bonus_val_lbl: Label = null
var _total_val_lbl: Label = null
var _party_row: HBoxContainer = null


func _ready() -> void:
	layer = 32
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(1920.0, 1080.0)
	bg.color = Color(0.03, 0.03, 0.07, 0.78)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)

	var box := ArcadeUITheme.make_bordered_panel(
		Vector2(360.0, 110.0),
		Vector2(1200.0, 860.0),
		ArcadeUITheme.GOLD_BORDER,
		Color(0.06, 0.05, 0.13, 0.97),
		6.0
	)
	bg.add_child(box)

	box.add_child(ArcadeUITheme.make_label(
		"STAGE 1 CLEAR!",
		Vector2(40.0, 24.0),
		Vector2(1120.0, 74.0),
		64,
		Color(1.0, 0.90, 0.26, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		7
	))
	box.add_child(ArcadeUITheme.make_label(
		"PLAZA DEL SOLAR LIBERATED  •  LAST CALL TALLY",
		Vector2(40.0, 100.0),
		Vector2(1120.0, 34.0),
		22,
		Color(0.86, 0.92, 1.0, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))

	# Tally Card
	var tally_box := ArcadeUITheme.make_bordered_panel(
		Vector2(120.0, 154.0),
		Vector2(960.0, 232.0),
		Color(0.55, 0.44, 0.20, 1.0),
		Color(0.08, 0.07, 0.16, 0.95),
		3.0
	)
	box.add_child(tally_box)

	var tally_rows: Array[Array] = [
		["COLLECTED GOLD", Color(0.95, 0.94, 0.90, 1.0)],
		["TIME REMAINING", Color(0.65, 0.92, 1.0, 1.0)],
		["LAST CALL TIME BONUS (x50)", Color(0.45, 1.0, 0.60, 1.0)],
		["TOTAL STAGE GOLD", Color(1.0, 0.90, 0.26, 1.0)],
	]
	for i: int in range(tally_rows.size()):
		var y: float = 18.0 + float(i) * 50.0
		var info := tally_rows[i]
		tally_box.add_child(ArcadeUITheme.make_label(
			String(info[0]),
			Vector2(36.0, y),
			Vector2(540.0, 40.0),
			26 if i == 3 else 22,
			info[1] as Color,
			HORIZONTAL_ALIGNMENT_LEFT,
			4
		))
		var val_lbl := ArcadeUITheme.make_label(
			"0",
			Vector2(580.0, y),
			Vector2(344.0, 40.0),
			28 if i == 3 else 24,
			info[1] as Color,
			HORIZONTAL_ALIGNMENT_RIGHT,
			4
		)
		tally_box.add_child(val_lbl)
		match i:
			0: _gold_val_lbl = val_lbl
			1: _time_val_lbl = val_lbl
			2: _bonus_val_lbl = val_lbl
			3: _total_val_lbl = val_lbl

	# Party Summary Row
	_party_row = HBoxContainer.new()
	_party_row.position = Vector2(120.0, 408.0)
	_party_row.size = Vector2(960.0, 128.0)
	_party_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_party_row.add_theme_constant_override("separation", 20)
	box.add_child(_party_row)

	# Menu Rows
	_rows.clear()
	for i: int in range(ITEMS.size()):
		var ry: float = 556.0 + float(i) * 82.0
		var row_bg := ColorRect.new()
		row_bg.position = Vector2(240.0, ry)
		row_bg.size = Vector2(720.0, 68.0)
		row_bg.color = Color(0.12, 0.10, 0.20, 0.90)
		box.add_child(row_bg)

		var cursor := ArcadeUITheme.make_label(
			"▶",
			Vector2(18.0, 10.0),
			Vector2(44.0, 48.0),
			30,
			Color(1.0, 0.88, 0.26, 1.0),
			HORIZONTAL_ALIGNMENT_CENTER,
			4
		)
		row_bg.add_child(cursor)

		var lbl := ArcadeUITheme.make_label(
			ITEMS[i],
			Vector2(66.0, 8.0),
			Vector2(600.0, 52.0),
			28,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER,
			5
		)
		row_bg.add_child(lbl)
		_rows.append({"bg": row_bg, "cursor": cursor, "label": lbl})

	box.add_child(ArcadeUITheme.make_label(
		"UP/DOWN: SELECT   •   ATK / START: CONFIRM",
		Vector2(40.0, 808.0),
		Vector2(1120.0, 36.0),
		19,
		Color(0.86, 0.88, 0.96, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))


func open_stage_clear(base_gold: int, remaining_seconds: int, time_bonus: int, total_gold: int, heroes: Array) -> void:
	_selected_idx = 0
	_open_guard_frames = 10
	_nav_cooldown = 0.0
	if _gold_val_lbl != null:
		_gold_val_lbl.text = "%05d G" % base_gold
	if _time_val_lbl != null:
		_time_val_lbl.text = "%d SEC" % remaining_seconds
	if _bonus_val_lbl != null:
		_bonus_val_lbl.text = "+%05d G" % time_bonus
	if _total_val_lbl != null:
		_total_val_lbl.text = "%05d G" % total_gold

	_rebuild_party_cards(heroes)
	_refresh_cursor()
	visible = true


func _rebuild_party_cards(heroes: Array) -> void:
	if _party_row == null:
		return
	for c: Node in _party_row.get_children():
		c.queue_free()

	for p: int in range(GameManager.MAX_PLAYERS):
		var slot: Dictionary = GameManager.get_slot(p)
		if not bool(slot.get("joined", false)) and p >= heroes.size():
			continue
		var hero_node: Node = heroes[p] if p < heroes.size() else null
		if not bool(slot.get("joined", false)) and (hero_node == null or not is_instance_valid(hero_node)):
			continue
		var hid: StringName = StringName(slot.get("hero_id", &"nat"))
		if hero_node != null and is_instance_valid(hero_node) and hero_node.get("hero_id") != null:
			hid = StringName(hero_node.get("hero_id"))
		var hd: Dictionary = GameManager.get_hero_def(hid)
		var card := ArcadeUITheme.make_bordered_panel(
			Vector2.ZERO,
			Vector2(216.0, 124.0),
			ArcadeUITheme.get_player_color(p),
			Color(0.08, 0.07, 0.16, 0.95),
			3.0
		)
		card.custom_minimum_size = Vector2(216.0, 124.0)
		var tex: Texture2D = GameManager.get_cached_texture(String(hd["portrait_path"]))
		card.add_child(ArcadeUITheme.make_pixel_texture(tex, Vector2(10.0, 14.0), Vector2(88.0, 88.0)))
		card.add_child(ArcadeUITheme.make_label(
			"P%d %s" % [p + 1, String(hd["name"])],
			Vector2(106.0, 14.0),
			Vector2(102.0, 32.0),
			20,
			ArcadeUITheme.get_player_color(p),
			HORIZONTAL_ALIGNMENT_LEFT,
			4
		))
		var lives_val: int = int(slot.get("lives", 3))
		card.add_child(ArcadeUITheme.make_label(
			"LIVES x%d" % lives_val,
			Vector2(106.0, 48.0),
			Vector2(102.0, 28.0),
			17,
			Color(0.96, 0.94, 0.88, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))
		var armor_lv: int = int(hero_node.get("armor_level")) if (hero_node != null and is_instance_valid(hero_node) and hero_node.get("armor_level") != null) else 0
		card.add_child(ArcadeUITheme.make_label(
			"ARMOR LV.%d" % armor_lv,
			Vector2(106.0, 76.0),
			Vector2(102.0, 28.0),
			16,
			Color(1.0, 0.86, 0.30, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))
		_party_row.add_child(card)


func _process(delta: float) -> void:
	if not visible:
		return
	if _open_guard_frames > 0:
		_open_guard_frames -= 1
		return
	if _nav_cooldown > 0.0:
		_nav_cooldown = maxf(0.0, _nav_cooldown - delta)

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
	visible = false
	HitstopManager.clear_effects()
	GameManager.set_paused(false)
	match idx:
		0:
			play_again_requested.emit()
		1:
			char_select_requested.emit()
		2:
			title_requested.emit()


func _refresh_cursor() -> void:
	for i: int in range(_rows.size()):
		var r: Dictionary = _rows[i]
		var sel: bool = (i == _selected_idx)
		(r["bg"] as ColorRect).color = Color(0.32, 0.18, 0.10, 0.96) if sel else Color(0.11, 0.09, 0.19, 0.85)
		(r["cursor"] as Label).visible = sel
		(r["label"] as Label).modulate = Color(1.0, 0.92, 0.28, 1.0) if sel else Color(0.86, 0.86, 0.92, 0.92)
