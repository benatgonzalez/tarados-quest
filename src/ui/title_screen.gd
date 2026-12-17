class_name TitleScreen
extends Control

## 1920x1080 1991 Capcom CPS-1 Title / Attract Screen with scrolling Portugalete panorama,
## unlimited Coin inserts, hero portrait medallions, and Controls Reference modal.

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
var _credit_panel: ColorRect = null
var _pads_label: Label = null
var _menu_rows: Array[Dictionary] = []
var _controls_panel: ControlsReferencePanel = null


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

	# Dark CPS-1 attract vignette over backdrop for crisp arcade typography
	var shade := ColorRect.new()
	shade.position = Vector2.ZERO
	shade.size = Vector2(1920.0, 1080.0)
	shade.color = Color(0.04, 0.03, 0.08, 0.52)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# Top status strip (1UP / CREDIT / PADS)
	var top_bar := ColorRect.new()
	top_bar.position = Vector2(0.0, 0.0)
	top_bar.size = Vector2(1920.0, 62.0)
	top_bar.color = Color(0.04, 0.04, 0.08, 0.85)
	add_child(top_bar)

	top_bar.add_child(ArcadeUITheme.make_label(
		"1-4P ARCADE CO-OP  •  OPENGL 3 COMPATIBILITY",
		Vector2(36.0, 12.0),
		Vector2(860.0, 38.0),
		22,
		Color(0.84, 0.88, 0.98, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	))

	_credit_panel = ArcadeUITheme.make_bordered_panel(
		Vector2(1560.0, 8.0),
		Vector2(324.0, 46.0),
		ArcadeUITheme.GOLD_BORDER,
		Color(0.08, 0.06, 0.14, 0.96),
		3.0
	)
	top_bar.add_child(_credit_panel)
	_credit_label = ArcadeUITheme.make_label(
		"CREDIT 00",
		Vector2(10.0, 4.0),
		Vector2(304.0, 38.0),
		26,
		Color(1.0, 0.90, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	_credit_panel.add_child(_credit_label)

	# Crest & Title Plaque
	var crest := ArcadeUITheme.make_pixel_texture(CREST_TEX, Vector2(888.0, 96.0), Vector2(144.0, 144.0))
	add_child(crest)

	var title_box := ArcadeUITheme.make_bordered_panel(
		Vector2(360.0, 252.0),
		Vector2(1200.0, 184.0),
		ArcadeUITheme.GOLD_BORDER,
		Color(0.06, 0.04, 0.11, 0.90),
		5.0
	)
	add_child(title_box)

	var inner_crimson := ColorRect.new()
	inner_crimson.position = Vector2(10.0, 10.0)
	inner_crimson.size = Vector2(1180.0, 164.0)
	inner_crimson.color = Color(0.24, 0.05, 0.08, 0.88)
	title_box.add_child(inner_crimson)

	title_box.add_child(ArcadeUITheme.make_label(
		"TARADOS QUEST",
		Vector2(20.0, 18.0),
		Vector2(1160.0, 96.0),
		84,
		Color(1.0, 0.88, 0.24, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		8
	))
	title_box.add_child(ArcadeUITheme.make_label(
		"KNIGHTS OF PORTUGALETE  •  TIMED TAVERN STREET",
		Vector2(20.0, 122.0),
		Vector2(1160.0, 42.0),
		26,
		Color(0.98, 0.92, 0.84, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		5
	))

	# 4 Hero Portrait Medallions flanking the screen
	var defs: Array[Dictionary] = GameManager.get_hero_defs()
	var medallion_xs: Array[float] = [96.0, 258.0, 1524.0, 1686.0]
	for idx: int in range(4):
		var hd: Dictionary = defs[idx]
		var col: Color = hd["color"] as Color
		var card := ArcadeUITheme.make_bordered_panel(
			Vector2(medallion_xs[idx], 266.0),
			Vector2(138.0, 174.0),
			col,
			Color(0.08, 0.06, 0.14, 0.94),
			4.0
		)
		add_child(card)
		var tex: Texture2D = GameManager.get_cached_texture(String(hd["portrait_path"]))
		card.add_child(ArcadeUITheme.make_pixel_texture(tex, Vector2(9.0, 9.0), Vector2(120.0, 120.0)))
		card.add_child(ArcadeUITheme.make_label(
			String(hd["name"]),
			Vector2(6.0, 134.0),
			Vector2(126.0, 32.0),
			20,
			col,
			HORIZONTAL_ALIGNMENT_CENTER,
			4
		))

	# Blinking Coin / Press Start Prompt
	_prompt_label = ArcadeUITheme.make_label(
		"INSERT COIN TO PLAY",
		Vector2(360.0, 466.0),
		Vector2(1200.0, 56.0),
		42,
		Color(1.0, 0.88, 0.25, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		6
	)
	add_child(_prompt_label)

	# Menu Buttons
	var menu_panel := ArcadeUITheme.make_bordered_panel(
		Vector2(620.0, 548.0),
		Vector2(680.0, 304.0),
		ArcadeUITheme.GOLD_BORDER,
		Color(0.05, 0.04, 0.10, 0.92),
		4.0
	)
	add_child(menu_panel)

	_menu_rows.clear()
	for i: int in range(MENU_ITEMS.size()):
		var row_y: float = 28.0 + float(i) * 84.0
		var row_bg := ColorRect.new()
		row_bg.position = Vector2(24.0, row_y)
		row_bg.size = Vector2(632.0, 68.0)
		row_bg.color = Color(0.14, 0.10, 0.22, 0.85)
		menu_panel.add_child(row_bg)

		var cursor := ArcadeUITheme.make_label(
			"▶",
			Vector2(14.0, 10.0),
			Vector2(44.0, 48.0),
			30,
			Color(1.0, 0.88, 0.24, 1.0),
			HORIZONTAL_ALIGNMENT_CENTER,
			4
		)
		row_bg.add_child(cursor)

		var lbl := ArcadeUITheme.make_label(
			MENU_ITEMS[i],
			Vector2(60.0, 8.0),
			Vector2(548.0, 52.0),
			32,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER,
			5
		)
		row_bg.add_child(lbl)
		_menu_rows.append({"bg": row_bg, "cursor": cursor, "label": lbl})

	# Bottom Arcade Legend Bar
	var bottom_bar := ColorRect.new()
	bottom_bar.position = Vector2(0.0, 996.0)
	bottom_bar.size = Vector2(1920.0, 84.0)
	bottom_bar.color = Color(0.04, 0.04, 0.08, 0.90)
	add_child(bottom_bar)

	bottom_bar.add_child(ArcadeUITheme.make_label(
		"COIN: 5 / 6 / 7 / 8 / BACK / SELECT    •    START: ENTER / KP_ENTER / 1-4 / START    •    NAV: STICK / WASD / ARROWS",
		Vector2(24.0, 10.0),
		Vector2(1580.0, 34.0),
		20,
		Color(0.92, 0.90, 0.84, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	))
	bottom_bar.add_child(ArcadeUITheme.make_label(
		"BATOCERA READY: EDIT config/controls.json OR HOLD START+COIN TO EXIT",
		Vector2(24.0, 44.0),
		Vector2(1580.0, 30.0),
		18,
		Color(0.62, 0.82, 0.98, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		3
	))
	_pads_label = ArcadeUITheme.make_label(
		"PADS: 0",
		Vector2(1640.0, 22.0),
		Vector2(248.0, 40.0),
		22,
		Color(0.55, 0.95, 0.65, 1.0),
		HORIZONTAL_ALIGNMENT_RIGHT,
		4
	)
	bottom_bar.add_child(_pads_label)

	_controls_panel = ControlsReferencePanel.new()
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
	_poll_inputs()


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
	# Allow any player slot to insert coins anytime on Title Screen.
	var coin_p: int = InputRouter.get_any_coin_just_pressed()
	if coin_p >= 0:
		GameManager.insert_coin(1)
		_coin_warn_timer = 0.0

	if _controls_panel != null and _controls_panel.visible:
		if InputRouter.is_pause_just_pressed() or InputRouter.get_any_start_just_pressed() >= 0:
			_controls_panel.close()
			return
		for p: int in range(InputRouter.MAX_PLAYERS):
			if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "jump"):
				_controls_panel.close()
				return
		return

	if InputRouter.is_pause_just_pressed():
		_selected_idx = MENU_ITEMS.size() - 1
		_refresh_menu_cursor()
		return

	# Pressing Start on any slot activates Start Game immediately if on Start Game, or confirms current item.
	if InputRouter.get_any_start_just_pressed() >= 0:
		if _selected_idx == 0:
			_activate_menu_item(0)
		else:
			_activate_menu_item(_selected_idx)
		return

	for p: int in range(InputRouter.MAX_PLAYERS):
		if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "jump"):
			_activate_menu_item(_selected_idx)
			return
		if _nav_cooldown <= 0.0:
			var move_y: float = InputRouter.get_move_vector(p).y
			if move_y > 0.5 or InputRouter.is_action_just_pressed(p, "down"):
				_selected_idx = (_selected_idx + 1) % MENU_ITEMS.size()
				_nav_cooldown = 0.20
				_refresh_menu_cursor()
				return
			elif move_y < -0.5 or InputRouter.is_action_just_pressed(p, "up"):
				_selected_idx = posmod(_selected_idx - 1, MENU_ITEMS.size())
				_nav_cooldown = 0.20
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
				_controls_panel.open()
		2:
			InputRouter.request_quit()


func _refresh_menu_cursor() -> void:
	for i: int in range(_menu_rows.size()):
		var row: Dictionary = _menu_rows[i]
		var selected: bool = (i == _selected_idx)
		(row["bg"] as ColorRect).color = Color(0.32, 0.14, 0.14, 0.96) if selected else Color(0.10, 0.08, 0.18, 0.80)
		(row["cursor"] as Label).visible = selected
		(row["label"] as Label).modulate = Color(1.0, 0.92, 0.30, 1.0) if selected else Color(0.84, 0.84, 0.90, 0.90)


func _on_credits_changed(_new_credits: int) -> void:
	_refresh_credits()


func _refresh_credits() -> void:
	if _credit_label != null:
		_credit_label.text = "CREDIT %02d" % GameManager.credits


func _on_pads_changed(pads: Array[int]) -> void:
	if _pads_label != null:
		_pads_label.text = "PADS: %d" % pads.size()
