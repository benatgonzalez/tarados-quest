class_name StageClearOverlay
extends CanvasLayer
const GameAudio := preload("res://src/autoload/audio_manager.gd")

## CPS-1 Medieval Stone & Brass Stage Clear Summary (layer = 32) showing Gold,
## Last Call Time Bonus, framed hero portraits, and Play Again / Char Select / Title.

signal play_again_requested()
signal char_select_requested()
signal title_requested()

const UI_THEME := preload("res://src/ui/arcade_ui_theme.gd")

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
var _tally_tween: Tween = null


func _ready() -> void:
	layer = 32
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(1920.0, 1080.0)
	bg.color = Color(0.03, 0.03, 0.07, 0.42)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)

	var box := UI_THEME.make_ninepatch_panel(
		Vector2(320.0, 76.0),
		Vector2(1280.0, 928.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.65
	)
	bg.add_child(box)

	var banner := UI_THEME.make_crimson_plaque(Vector2(240.0, 28.0), Vector2(800.0, 86.0), 0.46)
	box.add_child(banner)
	banner.add_child(UI_THEME.make_label(
		"STAGE 1 CLEAR!",
		Vector2(20.0, 10.0),
		Vector2(760.0, 66.0),
		48,
		Color(1.0, 0.90, 0.26, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		6,
		true
	))
	box.add_child(UI_THEME.make_label(
		"PLAZA DEL SOLAR LIBERATED  •  LAST CALL TALLY",
		Vector2(40.0, 122.0),
		Vector2(1200.0, 32.0),
		18,
		Color(0.86, 0.92, 1.0, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))
	box.add_child(UI_THEME.make_divider(Vector2(240.0, 154.0), 800.0, 32.0))

	# Tally Card
	var tally_box := UI_THEME.make_ninepatch_panel(
		Vector2(140.0, 192.0),
		Vector2(1000.0, 224.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.44
	)
	box.add_child(tally_box)

	var tally_rows: Array[Array] = [
		["COLLECTED GOLD", Color(0.95, 0.94, 0.90, 1.0)],
		["TIME REMAINING", Color(0.65, 0.92, 1.0, 1.0)],
		["LAST CALL TIME BONUS (x50)", Color(0.45, 1.0, 0.60, 1.0)],
		["TOTAL STAGE GOLD", Color(1.0, 0.90, 0.26, 1.0)],
	]
	for i: int in range(tally_rows.size()):
		var y: float = 22.0 + float(i) * 46.0
		var info := tally_rows[i]
		tally_box.add_child(UI_THEME.make_label(
			String(info[0]),
			Vector2(40.0, y),
			Vector2(560.0, 38.0),
			20 if i == 3 else 17,
			info[1] as Color,
			HORIZONTAL_ALIGNMENT_LEFT,
			4
		))
		var val_lbl := UI_THEME.make_label(
			"0",
			Vector2(600.0, y),
			Vector2(360.0, 38.0),
			22 if i == 3 else 19,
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
	_party_row.position = Vector2(120.0, 434.0)
	_party_row.size = Vector2(1040.0, 140.0)
	_party_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_party_row.add_theme_constant_override("separation", 18)
	box.add_child(_party_row)

	# Menu Rows
	_rows.clear()
	for i: int in range(ITEMS.size()):
		var ry: float = 594.0 + float(i) * 90.0
		var active_bg := UI_THEME.make_crimson_plaque(Vector2(260.0, ry), Vector2(760.0, 74.0), 0.42)
		box.add_child(active_bg)
		var idle_bg := UI_THEME.make_ninepatch_panel(Vector2(260.0, ry), Vector2(760.0, 74.0), UI_THEME.TEX_STONE_PANEL, 56, 0.38)
		box.add_child(idle_bg)

		var cursor := UI_THEME.make_cursor_arrow(Vector2(280.0, ry + 22.0), Vector2(54.0, 30.0))
		box.add_child(cursor)

		var lbl := UI_THEME.make_label(
			ITEMS[i],
			Vector2(344.0, ry + 11.0),
			Vector2(616.0, 52.0),
			22,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER,
			5
		)
		box.add_child(lbl)
		_rows.append({"active_bg": active_bg, "idle_bg": idle_bg, "cursor": cursor, "label": lbl})

	box.add_child(UI_THEME.make_label(
		"UP/DOWN: SELECT  •  ATK/START: CONFIRM",
		Vector2(40.0, 868.0),
		Vector2(1200.0, 34.0),
		16,
		Color(0.86, 0.88, 0.96, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))


func open_stage_clear(base_gold: int, remaining_seconds: int, time_bonus: int, total_gold: int, heroes: Array) -> void:
	_selected_idx = 0
	_open_guard_frames = 10
	_nav_cooldown = 0.0
	if _gold_val_lbl != null:
		_gold_val_lbl.text = "%05d G" % 0
	if _time_val_lbl != null:
		_time_val_lbl.text = "%d SEC" % remaining_seconds
	if _bonus_val_lbl != null:
		_bonus_val_lbl.text = "+%05d G" % 0
	if _total_val_lbl != null:
		_total_val_lbl.text = "%05d G" % 0

	var party_anim_targets: Array[Dictionary] = _rebuild_party_cards(heroes)
	_refresh_cursor()
	visible = true

	if _tally_tween != null and _tally_tween.is_valid():
		_tally_tween.kill()
	_tally_tween = create_tween()
	_tally_tween.tween_method(func(t: float) -> void:
		var k: float = clampf(t, 0.0, 1.0)
		if _gold_val_lbl != null:
			_gold_val_lbl.text = "%05d G" % int(roundf(float(base_gold) * k))
		if _time_val_lbl != null:
			var rem_cur: int = int(roundf(float(remaining_seconds) * (1.0 - k)))
			_time_val_lbl.text = "%d SEC" % rem_cur
		if _bonus_val_lbl != null:
			_bonus_val_lbl.text = "+%05d G" % int(roundf(float(time_bonus) * k))
		if _total_val_lbl != null:
			_total_val_lbl.text = "%05d G" % int(roundf(lerpf(float(base_gold), float(total_gold), k)))
		for entry: Dictionary in party_anim_targets:
			var d_lbl: Label = entry["deaths_lbl"] as Label
			var g_lbl: Label = entry["gold_lbl"] as Label
			var target_d: int = int(entry["deaths"])
			var target_g: int = int(entry["gold"])
			if d_lbl != null:
				d_lbl.text = "DEATHS: %d" % int(roundf(float(target_d) * k))
			if g_lbl != null:
				g_lbl.text = "GOLD: %05d G" % int(roundf(float(target_g) * k))
	, 0.0, 1.0, 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tally_tween.tween_callback(func() -> void:
		if _time_val_lbl != null:
			_time_val_lbl.text = "%d SEC" % remaining_seconds
		if _total_val_lbl != null:
			_total_val_lbl.text = "%05d G" % total_gold
	)


func _rebuild_party_cards(heroes: Array) -> Array[Dictionary]:
	var anim_targets: Array[Dictionary] = []
	if _party_row == null:
		return anim_targets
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
		var p_col: Color = UI_THEME.get_player_color(p)
		var card := UI_THEME.make_bordered_panel(Vector2.ZERO, Vector2(248.0, 138.0), p_col, UI_THEME.PANEL_BG, 3.0)
		card.custom_minimum_size = Vector2(248.0, 138.0)

		var tex: Texture2D = GameManager.get_cached_texture(String(hd["portrait_path"]))
		card.add_child(UI_THEME.make_portrait_box(tex, Vector2(12.0, 20.0), Vector2(92.0, 92.0), p_col))
		card.add_child(UI_THEME.make_label(
			"P%d %s" % [p + 1, String(hd["name"])],
			Vector2(112.0, 14.0),
			Vector2(126.0, 28.0),
			15,
			p_col,
			HORIZONTAL_ALIGNMENT_LEFT,
			4
		))
		var deaths_val: int = GameManager.get_player_deaths(p)
		var deaths_lbl := UI_THEME.make_label(
			"DEATHS: 0",
			Vector2(112.0, 46.0),
			Vector2(126.0, 26.0),
			14,
			Color(1.0, 0.56, 0.52, 1.0) if deaths_val > 0 else Color(0.75, 0.96, 0.78, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		)
		card.add_child(deaths_lbl)
		var gold_val: int = GameManager.get_player_gold(p)
		var gold_lbl := UI_THEME.make_label(
			"GOLD: 00000 G",
			Vector2(112.0, 74.0),
			Vector2(126.0, 26.0),
			13,
			Color(1.0, 0.90, 0.28, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		)
		card.add_child(gold_lbl)
		var armor_lv: int = int(hero_node.get("armor_level")) if (hero_node != null and is_instance_valid(hero_node) and hero_node.get("armor_level") != null) else 0
		card.add_child(UI_THEME.make_label(
			"ARMOR LV.%d" % armor_lv,
			Vector2(112.0, 102.0),
			Vector2(126.0, 24.0),
			13,
			Color(0.86, 0.90, 0.98, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))
		_party_row.add_child(card)
		anim_targets.append({
			"deaths_lbl": deaths_lbl,
			"gold_lbl": gold_lbl,
			"deaths": deaths_val,
			"gold": gold_val,
		})
	return anim_targets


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
			c.position.x = 280.0 + pulse_x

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
		(r["active_bg"] as Control).visible = sel
		(r["idle_bg"] as Control).visible = not sel
		(r["cursor"] as TextureRect).visible = sel
		(r["label"] as Label).modulate = Color(1.0, 0.92, 0.28, 1.0) if sel else Color(0.86, 0.86, 0.92, 0.92)
