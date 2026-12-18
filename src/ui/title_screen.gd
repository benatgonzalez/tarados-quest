class_name TitleScreen
extends Control
const GameAudio := preload("res://src/autoload/audio_manager.gd")

## 1920x1080 1991 Capcom CPS-1 Title / Attract Screen with scrolling Portugalete panorama,
## PixelLab ornate heraldic banner, stone-and-brass panels, gauntlet cursor, and pixel fonts.

const UI_THEME := preload("res://src/ui/arcade_ui_theme.gd")
const CONTROLS_PANEL_SCRIPT := preload("res://src/ui/controls_reference_panel.gd")

const SKY_TEX: Texture2D = preload("res://assets/sprites/stages/stage_1_v2/v2_sky_town.png")
const MID_TEX: Texture2D = preload("res://assets/sprites/stages/stage_1_v2/v2_mid_town.png")
const PANO_TEXS: Array[Texture2D] = [
	preload("res://assets/sprites/stages/stage_1_v2/v2_pano_01.png"),
	preload("res://assets/sprites/stages/stage_1_v2/v2_pano_12.png"),
	preload("res://assets/sprites/stages/stage_1_v2/v2_pano_13.png"),
]
const CREST_TEX: Texture2D = preload("res://assets/sprites/items/portugalete_crest.png")

const MENU_ITEMS: Array[String] = [
	"START GAME",
	"CONTROLS & MOVESET",
	"QUIT GAME",
]

var _scroll_x: float = 0.0
var _selected_idx: int = 0
var _coin_warn_timer: float = 0.0
var _nav_cooldown: float = 0.0

var _mid_strip: Node2D = null
var _street_strip: Node2D = null
var _prompt_label: Label = null
var _credit_label: Label = null
var _pads_label: Label = null
var _menu_rows: Array[Dictionary] = []
var _controls_panel: ColorRect = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameManager.set_paused(false)
	HitstopManager.clear_effects()
	_build_ui()
	GameManager.credits_changed.connect(_on_credits_changed)
	InputRouter.pad_assignments_changed.connect(_on_pads_changed)
	_refresh_credits()
	_refresh_menu_cursor()
	_on_pads_changed(InputRouter.connected_pads)
	GameAudio.play_bgm(&"menu_theme", 0.5, true)


func _build_ui() -> void:
	var bg_base := ColorRect.new()
	bg_base.position = Vector2.ZERO
	bg_base.size = Vector2(1920.0, 1080.0)
	bg_base.color = Color(0.05, 0.04, 0.10, 1.0)
	add_child(bg_base)

	var sky := Sprite2D.new()
	sky.texture = SKY_TEX
	sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sky.centered = false
	sky.scale = Vector2(2.0, 2.0)
	add_child(sky)

	_mid_strip = Node2D.new()
	add_child(_mid_strip)
	for i: int in range(2):
		var mid := Sprite2D.new()
		mid.texture = MID_TEX
		mid.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mid.centered = false
		mid.scale = Vector2(2.0, 2.0)
		mid.position = Vector2(float(i) * 1920.0, -18.0)
		_mid_strip.add_child(mid)

	_street_strip = Node2D.new()
	add_child(_street_strip)
	for rep: int in range(2):
		for j: int in range(PANO_TEXS.size()):
			var sp := Sprite2D.new()
			sp.texture = PANO_TEXS[j]
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.centered = false
			sp.scale = Vector2(2.0, 2.0)
			sp.position = Vector2(float(rep * PANO_TEXS.size() + j) * 1920.0, 0.0)
			_street_strip.add_child(sp)

	var shade := ColorRect.new()
	shade.position = Vector2.ZERO
	shade.size = Vector2(1920.0, 1080.0)
	shade.color = Color(0.04, 0.03, 0.08, 0.50)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# Top stone-and-brass status strip
	var top_bar := UI_THEME.make_ninepatch_panel(Vector2(18.0, 10.0), Vector2(1884.0, 62.0), UI_THEME.TEX_STONE_PANEL, 56, 0.34)
	add_child(top_bar)
	top_bar.add_child(UI_THEME.make_label(
		"1-4P ARCADE CO-OP  •  KNIGHTS OF PORTUGALETE",
		Vector2(28.0, 12.0),
		Vector2(980.0, 38.0),
		18,
		Color(0.88, 0.90, 0.98, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	))

	var credit_box := UI_THEME.make_crimson_plaque(Vector2(1548.0, 7.0), Vector2(316.0, 48.0), 0.32)
	top_bar.add_child(credit_box)
	_credit_label = UI_THEME.make_label(
		"CREDIT 00",
		Vector2(10.0, 5.0),
		Vector2(296.0, 38.0),
		22,
		Color(1.0, 0.90, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	credit_box.add_child(_credit_label)

	# Portugalete Crest inside carved stone portrait frame above banner
	var crest_frame := UI_THEME.make_portrait_box(CREST_TEX, Vector2(896.0, 62.0), Vector2(124.0, 124.0))
	add_child(crest_frame)

	# Ornate PixelLab Title Banner (528x224 scaled 2x -> 1056x448)
	var banner := UI_THEME.make_pixel_texture(
		UI_THEME.TEX_TITLE_BANNER,
		Vector2(432.0, 114.0),
		Vector2(1056.0, 448.0),
		true
	)
	add_child(banner)

	banner.add_child(UI_THEME.make_label(
		"TARADOS QUEST",
		Vector2(180.0, 174.0),
		Vector2(696.0, 96.0),
		56,
		Color(1.0, 0.88, 0.24, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		7,
		true
	))

	var sub_plaque := UI_THEME.make_crimson_plaque(Vector2(510.0, 414.0), Vector2(900.0, 50.0), 0.34)
	add_child(sub_plaque)
	sub_plaque.add_child(UI_THEME.make_label(
		"TIMED TAVERN STREET  •  CAPCOM CPS-1 EDITION",
		Vector2(18.0, 6.0),
		Vector2(864.0, 38.0),
		18,
		Color(0.98, 0.92, 0.84, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))

	# 4 Hero Portrait Medallions flanking the Title Banner
	var defs: Array[Dictionary] = GameManager.get_hero_defs()
	var medallion_xs: Array[float] = [62.0, 238.0, 1522.0, 1698.0]
	for idx: int in range(4):
		var hd: Dictionary = defs[idx]
		var col: Color = hd["color"] as Color
		var p_box := UI_THEME.make_portrait_box(
			GameManager.get_cached_texture(String(hd["portrait_path"])),
			Vector2(medallion_xs[idx], 238.0),
			Vector2(156.0, 156.0),
			col
		)
		add_child(p_box)
		var tag_plaque := UI_THEME.make_ninepatch_panel(
			Vector2(medallion_xs[idx] + 8.0, 398.0),
			Vector2(140.0, 42.0),
			UI_THEME.TEX_STONE_PANEL,
			56,
			0.30
		)
		add_child(tag_plaque)
		tag_plaque.add_child(UI_THEME.make_label(
			String(hd["name"]),
			Vector2(6.0, 4.0),
			Vector2(128.0, 34.0),
			17,
			col,
			HORIZONTAL_ALIGNMENT_CENTER,
			4
		))

	# Blinking Coin / Press Start Prompt
	_prompt_label = UI_THEME.make_label(
		"INSERT COIN TO PLAY",
		Vector2(300.0, 548.0),
		Vector2(1320.0, 54.0),
		34,
		Color(1.0, 0.88, 0.25, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		6,
		true
	)
	add_child(_prompt_label)

	# Carved Stone & Brass Menu Plaque
	var menu_panel := UI_THEME.make_ninepatch_panel(
		Vector2(580.0, 616.0),
		Vector2(760.0, 314.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.56
	)
	add_child(menu_panel)
	menu_panel.add_child(UI_THEME.make_divider(Vector2(140.0, 22.0), 480.0, 26.0))

	_menu_rows.clear()
	for i: int in range(MENU_ITEMS.size()):
		var row_y: float = 56.0 + float(i) * 78.0
		var row_bg := UI_THEME.make_crimson_plaque(Vector2(52.0, row_y), Vector2(656.0, 68.0), 0.38)
		menu_panel.add_child(row_bg)

		var row_dim := UI_THEME.make_ninepatch_panel(Vector2(52.0, row_y), Vector2(656.0, 68.0), UI_THEME.TEX_STONE_PANEL, 56, 0.36)
		menu_panel.add_child(row_dim)

		var cursor := UI_THEME.make_cursor_arrow(Vector2(68.0, row_y + 18.0), Vector2(56.0, 31.0))
		menu_panel.add_child(cursor)

		var lbl := UI_THEME.make_label(
			MENU_ITEMS[i],
			Vector2(136.0, row_y + 10.0),
			Vector2(510.0, 48.0),
			24,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER,
			5
		)
		menu_panel.add_child(lbl)
		_menu_rows.append({"active_bg": row_bg, "idle_bg": row_dim, "cursor": cursor, "label": lbl})

	# Bottom Carved Stone Arcade Legend Bar
	var bottom_bar := UI_THEME.make_ninepatch_panel(
		Vector2(18.0, 976.0),
		Vector2(1884.0, 92.0),
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.40
	)
	add_child(bottom_bar)

	bottom_bar.add_child(UI_THEME.make_label(
		"COIN: 5/6/7/8/SELECT   •   START: ENTER/KP_ENTER/1-4/START   •   NAV: STICK/WASD/ARROWS",
		Vector2(30.0, 14.0),
		Vector2(1580.0, 32.0),
		16,
		Color(0.95, 0.92, 0.84, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	))
	bottom_bar.add_child(UI_THEME.make_label(
		"BATOCERA READY: EDIT config/controls.json  •  HOLD START+COIN TO EXIT",
		Vector2(30.0, 48.0),
		Vector2(1580.0, 28.0),
		14,
		Color(0.65, 0.86, 1.0, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		3
	))
	_pads_label = UI_THEME.make_label(
		"PADS: 0",
		Vector2(1620.0, 26.0),
		Vector2(232.0, 38.0),
		18,
		Color(0.55, 0.96, 0.65, 1.0),
		HORIZONTAL_ALIGNMENT_RIGHT,
		4
	)
	bottom_bar.add_child(_pads_label)

	_controls_panel = CONTROLS_PANEL_SCRIPT.new() as ColorRect
	add_child(_controls_panel)


func _process(delta: float) -> void:
	_scroll_x = fmod(_scroll_x + 72.0 * delta, 5760.0)
	if _mid_strip != null:
		_mid_strip.position.x = -roundf(fmod(_scroll_x * 0.45, 1920.0))
	if _street_strip != null:
		_street_strip.position.x = -roundf(_scroll_x)

	if _nav_cooldown > 0.0:
		_nav_cooldown = maxf(0.0, _nav_cooldown - delta)

	if _coin_warn_timer > 0.0:
		_coin_warn_timer = maxf(0.0, _coin_warn_timer - delta)

	_update_prompt_blink()
	_animate_active_cursor()
	_poll_inputs()


func _animate_active_cursor() -> void:
	var pulse_x: float = roundf(sin(float(Time.get_ticks_msec()) * 0.008) * 6.0)
	for i: int in range(_menu_rows.size()):
		var c: TextureRect = _menu_rows[i]["cursor"] as TextureRect
		if c != null and c.visible:
			c.position.x = 68.0 + pulse_x


func _update_prompt_blink() -> void:
	if _prompt_label == null:
		return
	var blink_on: bool = int(Time.get_ticks_msec() / 380) % 2 == 0
	if _coin_warn_timer > 0.0:
		var fast_blink: bool = int(Time.get_ticks_msec() / 110) % 2 == 0
		_prompt_label.text = "INSERT COIN FIRST! (5 / BACKSPACE / SELECT)"
		_prompt_label.modulate = Color(1.0, 0.28, 0.22, 1.0) if fast_blink else Color(1.0, 0.85, 0.25, 1.0)
		return
	if GameManager.credits <= 0:
		_prompt_label.text = "INSERT COIN TO PLAY"
		_prompt_label.modulate = Color(1.0, 0.88, 0.26, 1.0) if blink_on else Color(0.85, 0.32, 0.22, 0.45)
	else:
		_prompt_label.text = "PRESS START!"
		_prompt_label.modulate = Color(0.42, 1.0, 0.56, 1.0) if blink_on else Color(1.0, 0.90, 0.30, 0.72)


func _poll_inputs() -> void:
	var coin_p: int = InputRouter.get_any_coin_just_pressed()
	if coin_p >= 0:
		GameManager.insert_coin(1)
		GameAudio.play_sfx(&"coin_insert", 0.0, 0.0, 80)
		_coin_warn_timer = 0.0

	if _controls_panel != null and _controls_panel.visible:
		if InputRouter.is_pause_just_pressed() or InputRouter.get_any_start_just_pressed() >= 0:
			GameAudio.play_sfx(&"menu_back", 0.0, 0.02, 60)
			_controls_panel.call("close")
			return
		for p: int in range(InputRouter.MAX_PLAYERS):
			if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "jump"):
				GameAudio.play_sfx(&"menu_back", 0.0, 0.02, 60)
				_controls_panel.call("close")
				return
		return

	if InputRouter.is_pause_just_pressed():
		_selected_idx = MENU_ITEMS.size() - 1
		GameAudio.play_sfx(&"menu_move", -1.0, 0.03, 50)
		_refresh_menu_cursor()
		return

	if InputRouter.get_any_start_just_pressed() >= 0:
		GameAudio.play_sfx(&"menu_confirm", 0.0, 0.02, 60)
		_activate_menu_item(_selected_idx)
		return

	for p: int in range(InputRouter.MAX_PLAYERS):
		if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "jump"):
			GameAudio.play_sfx(&"menu_confirm", 0.0, 0.02, 60)
			_activate_menu_item(_selected_idx)
			return
		if _nav_cooldown <= 0.0:
			var move_y: float = InputRouter.get_move_vector(p).y
			if move_y > 0.5 or InputRouter.is_action_just_pressed(p, "down"):
				_selected_idx = (_selected_idx + 1) % MENU_ITEMS.size()
				_nav_cooldown = 0.20
				GameAudio.play_sfx(&"menu_move", -1.0, 0.03, 50)
				_refresh_menu_cursor()
				return
			elif move_y < -0.5 or InputRouter.is_action_just_pressed(p, "up"):
				_selected_idx = posmod(_selected_idx - 1, MENU_ITEMS.size())
				_nav_cooldown = 0.20
				GameAudio.play_sfx(&"menu_move", -1.0, 0.03, 50)
				_refresh_menu_cursor()
				return


func _activate_menu_item(idx: int) -> void:
	match idx:
		0:
			if GameManager.credits <= 0:
				_coin_warn_timer = 1.6
				return
			GameManager.goto_character_select()
		1:
			if _controls_panel != null:
				_controls_panel.call("open")
		2:
			InputRouter.request_quit()


func _refresh_menu_cursor() -> void:
	for i: int in range(_menu_rows.size()):
		var row: Dictionary = _menu_rows[i]
		var selected: bool = (i == _selected_idx)
		(row["active_bg"] as Control).visible = selected
		(row["idle_bg"] as Control).visible = not selected
		(row["cursor"] as TextureRect).visible = selected
		(row["label"] as Label).modulate = Color(1.0, 0.92, 0.30, 1.0) if selected else Color(0.84, 0.84, 0.90, 0.92)


func _on_credits_changed(_new_credits: int) -> void:
	_refresh_credits()


func _refresh_credits() -> void:
	if _credit_label != null:
		_credit_label.text = "CREDIT %02d" % GameManager.credits


func _on_pads_changed(pads: Array[int]) -> void:
	if _pads_label != null:
		_pads_label.text = "PADS: %d" % pads.size()
