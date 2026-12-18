class_name CharacterSelect
extends Control
const GameAudio := preload("res://src/autoload/audio_manager.gd")

## 1920x1080 1-4P Capcom CPS-1 Medieval Stone & Brass Character Select Screen.
## Uses PixelLab stone/crimson 9-slice panels, portrait frames, locked George crest,
## ornate dividers, chevron pickers, and pixel fonts.

const UI_THEME := preload("res://src/ui/arcade_ui_theme.gd")

const SELECT_TIMER_SECONDS: float = 30.0
const CARD_COUNT: int = 5

var _hero_cards: Array[Dictionary] = []
var _player_panels: Array[Dictionary] = []
var _player_cursor_idx: Array[int] = [0, 1, 2, 3]
var _player_nav_cd: Array[float] = [0.0, 0.0, 0.0, 0.0]

var _countdown: float = SELECT_TIMER_SECONDS
var _launching: bool = false
var _selected_stage_idx: int = 0

var _credit_label: Label = null
var _timer_label: Label = null
var _stage_label: Label = null
var _stage_sub_label: Label = null
var _banner_label: Label = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameManager.set_paused(false)
	HitstopManager.clear_effects()
	_build_ui()
	GameManager.credits_changed.connect(_on_credits_changed)
	GameManager.player_slot_changed.connect(_on_player_slot_changed)

	if GameManager.credits > 0 and not bool(GameManager.get_slot(0).get("joined", false)):
		GameManager.join_player_in_char_select(0)
	_sync_initial_cursors()
	_refresh_all()
	GameAudio.play_bgm(&"menu_theme", 0.35, true)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(1920.0, 1080.0)
	bg.color = Color(0.05, 0.04, 0.10, 1.0)
	add_child(bg)

	for band: int in range(6):
		var stripe := ColorRect.new()
		stripe.position = Vector2(0.0, float(band) * 180.0)
		stripe.size = Vector2(1920.0, 90.0)
		stripe.color = Color(0.07, 0.06, 0.14, 0.55)
		add_child(stripe)

	# Carved Stone Top Header
	var header := UI_THEME.make_ninepatch_panel(Vector2(18.0, 8.0), Vector2(1884.0, 82.0), UI_THEME.TEX_STONE_PANEL, 56, 0.40)
	add_child(header)

	header.add_child(UI_THEME.make_label(
		"SELECT YOUR HERO",
		Vector2(34.0, 12.0),
		Vector2(760.0, 56.0),
		38,
		Color(1.0, 0.88, 0.25, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		6,
		true
	))

	var timer_box := UI_THEME.make_crimson_plaque(Vector2(822.0, 11.0), Vector2(240.0, 60.0), 0.36)
	header.add_child(timer_box)
	_timer_label = UI_THEME.make_label(
		"TIME 30",
		Vector2(8.0, 5.0),
		Vector2(224.0, 50.0),
		28,
		Color(1.0, 0.90, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		5,
		true
	)
	timer_box.add_child(_timer_label)

	var credit_box := UI_THEME.make_crimson_plaque(Vector2(1548.0, 14.0), Vector2(316.0, 54.0), 0.34)
	header.add_child(credit_box)
	_credit_label = UI_THEME.make_label(
		"CREDIT 00",
		Vector2(10.0, 6.0),
		Vector2(296.0, 42.0),
		22,
		Color(1.0, 0.90, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	credit_box.add_child(_credit_label)

	# 5 Hero Cards Row
	var defs: Array[Dictionary] = GameManager.get_hero_defs()
	_hero_cards.clear()
	var card_w: float = 346.0
	var card_h: float = 478.0
	var gap: float = 22.0
	var start_x: float = (1920.0 - (float(CARD_COUNT) * card_w + float(CARD_COUNT - 1) * gap)) * 0.5
	for i: int in range(mini(CARD_COUNT, defs.size())):
		var hd: Dictionary = defs[i]
		var card_x: float = start_x + float(i) * (card_w + gap)
		var card := _build_hero_card(hd, Vector2(card_x, 102.0), Vector2(card_w, card_h))
		add_child(card["root"] as Control)
		_hero_cards.append(card)

	# Stage Selector Plaque with L/R Chevrons
	var stage_panel := UI_THEME.make_crimson_plaque(Vector2(260.0, 592.0), Vector2(1400.0, 78.0), 0.40)
	add_child(stage_panel)
	stage_panel.add_child(UI_THEME.make_chevron(false, Vector2(28.0, 22.0), Vector2(34.0, 34.0)))
	stage_panel.add_child(UI_THEME.make_chevron(true, Vector2(1338.0, 22.0), Vector2(34.0, 34.0)))
	_stage_label = UI_THEME.make_label(
		"STAGE 1: TIMED TAVERN STREET",
		Vector2(76.0, 8.0),
		Vector2(1248.0, 34.0),
		22,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	stage_panel.add_child(_stage_label)
	_stage_sub_label = UI_THEME.make_label(
		"PORTUGALETE DUSK  •  9 ZONES  •  BOSS: VICTOR CHAVARRI",
		Vector2(76.0, 42.0),
		Vector2(1248.0, 26.0),
		14,
		Color(0.92, 0.90, 0.96, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		3
	)
	stage_panel.add_child(_stage_sub_label)

	# Status Banner
	_banner_label = UI_THEME.make_label(
		"CHOOSE YOUR HERO AND PRESS ATTACK OR START TO LOCK IN",
		Vector2(120.0, 676.0),
		Vector2(1680.0, 34.0),
		18,
		Color(0.55, 0.96, 0.65, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	add_child(_banner_label)

	# 4 Bottom Player Join Panels
	_player_panels.clear()
	var p_w: float = 452.0
	var p_h: float = 264.0
	var p_gap: float = 16.0
	var p_start_x: float = (1920.0 - (4.0 * p_w + 3.0 * p_gap)) * 0.5
	for p: int in range(GameManager.MAX_PLAYERS):
		var px: float = p_start_x + float(p) * (p_w + p_gap)
		var panel_refs := _build_player_panel(p, Vector2(px, 718.0), Vector2(p_w, p_h))
		add_child(panel_refs["root"] as Control)
		_player_panels.append(panel_refs)

	# Bottom Arcade Control Legend
	var footer := UI_THEME.make_ninepatch_panel(Vector2(18.0, 994.0), Vector2(1884.0, 74.0), UI_THEME.TEX_STONE_PANEL, 56, 0.36)
	add_child(footer)
	footer.add_child(UI_THEME.make_label(
		"L/R: HERO  •  ATK/START: LOCK IN  •  JMP/PWR: BACK  •  COIN (5-8/SEL): +1 CREDIT  •  ESC: TITLE",
		Vector2(24.0, 16.0),
		Vector2(1836.0, 42.0),
		16,
		Color(0.95, 0.93, 0.86, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))


func _build_hero_card(hd: Dictionary, pos: Vector2, card_size: Vector2) -> Dictionary:
	var is_locked: bool = bool(hd.get("locked", false))
	var accent: Color = hd["color"] as Color
	var root := UI_THEME.make_ninepatch_panel(
		pos,
		card_size,
		UI_THEME.TEX_STONE_PANEL,
		56,
		0.48,
		Color(0.76, 0.78, 0.86, 1.0) if is_locked else Color.WHITE
	)

	var portrait_tex: Texture2D = UI_THEME.TEX_GEORGE_LOCKED if is_locked else GameManager.get_cached_texture(String(hd["portrait_path"]))
	var p_frame := UI_THEME.make_portrait_box(
		portrait_tex,
		Vector2(91.0, 24.0),
		Vector2(164.0, 164.0),
		Color(0.45, 0.50, 0.62, 1.0) if is_locked else accent
	)
	root.add_child(p_frame)

	root.add_child(UI_THEME.make_label(
		String(hd["name"]),
		Vector2(18.0, 192.0),
		Vector2(card_size.x - 36.0, 36.0),
		26,
		Color(0.68, 0.74, 0.84, 1.0) if is_locked else accent,
		HORIZONTAL_ALIGNMENT_CENTER,
		5
	))
	root.add_child(UI_THEME.make_label(
		String(hd["role"]),
		Vector2(18.0, 226.0),
		Vector2(card_size.x - 36.0, 24.0),
		15,
		Color(0.86, 0.88, 0.96, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	))
	root.add_child(UI_THEME.make_divider(Vector2(34.0, 250.0), card_size.x - 68.0, 22.0))

	var stat_vals: Array[int] = [2, 2, 2, 2]
	if is_locked:
		var raw: Array = hd.get("locked_stats", [3, 2, 1, 4]) as Array
		stat_vals = [int(raw[0]), int(raw[1]), int(raw[2]), int(raw[3])]
	else:
		var st: HeroStats = GameManager.get_hero_stats(StringName(hd["id"]))
		if st != null:
			stat_vals = [st.get_might(0), st.get_agility(0), st.get_arcana(0), st.get_vigor(0)]

	var stat_names: Array[String] = ["MIGHT", "AGIL", "ARCA", "VIGOR"]
	var stat_colors: Array[Color] = [
		Color(0.96, 0.36, 0.26, 1.0),
		Color(0.32, 0.90, 0.46, 1.0),
		Color(0.38, 0.78, 1.0, 1.0),
		Color(1.0, 0.82, 0.26, 1.0),
	]
	for s_idx: int in range(4):
		var sy: float = 278.0 + float(s_idx) * 28.0
		root.add_child(UI_THEME.make_label(
			stat_names[s_idx],
			Vector2(28.0, sy),
			Vector2(78.0, 22.0),
			14,
			Color(0.88, 0.88, 0.94, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT,
			3
		))
		var val: int = stat_vals[s_idx]
		for pip: int in range(6):
			var pip_outer := ColorRect.new()
			pip_outer.position = Vector2(114.0 + float(pip) * 33.0, sy + 4.0)
			pip_outer.size = Vector2(28.0, 15.0)
			pip_outer.color = Color(0.72, 0.56, 0.20, 1.0) if pip < val else Color(0.24, 0.22, 0.30, 1.0)
			root.add_child(pip_outer)

			var pip_inner := ColorRect.new()
			pip_inner.position = Vector2(2.0, 2.0)
			pip_inner.size = Vector2(24.0, 11.0)
			pip_inner.color = stat_colors[s_idx] if pip < val else Color(0.11, 0.10, 0.18, 1.0)
			pip_outer.add_child(pip_inner)

	var crav_tex: Texture2D = GameManager.get_cached_texture(String(hd["craving_icon_path"]))
	if crav_tex != null:
		root.add_child(UI_THEME.make_pixel_texture(crav_tex, Vector2(28.0, 396.0), Vector2(28.0, 28.0)))
	root.add_child(UI_THEME.make_label(
		"CRAVING: %s" % String(hd["craving_name"]),
		Vector2(62.0, 398.0),
		Vector2(256.0, 24.0),
		13,
		Color(0.96, 0.90, 0.72, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		3
	))
	root.add_child(UI_THEME.make_label(
		"ULT: %s" % String(hd["ult_name"]),
		Vector2(28.0, 426.0),
		Vector2(290.0, 24.0),
		13,
		Color(0.72, 0.88, 1.0, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		3
	))

	# Player cursor pills row at top of card
	var cursor_row := HBoxContainer.new()
	cursor_row.position = Vector2(16.0, 10.0)
	cursor_row.size = Vector2(card_size.x - 32.0, 26.0)
	cursor_row.add_theme_constant_override("separation", 6)
	root.add_child(cursor_row)
	var tag_labels: Array[Label] = []
	for p: int in range(GameManager.MAX_PLAYERS):
		var tag_bg := ColorRect.new()
		tag_bg.custom_minimum_size = Vector2(46.0, 24.0)
		tag_bg.color = UI_THEME.get_player_color(p)
		tag_bg.visible = false
		cursor_row.add_child(tag_bg)
		var tag_lbl := UI_THEME.make_label(
			"P%d" % (p + 1),
			Vector2(0.0, 0.0),
			Vector2(46.0, 24.0),
			14,
			Color(0.04, 0.04, 0.08, 1.0),
			HORIZONTAL_ALIGNMENT_CENTER,
			0
		)
		tag_bg.add_child(tag_lbl)
		tag_labels.append(tag_lbl)

	# Crimson overlay plaque for LOCKED or TAKEN
	var overlay := ColorRect.new()
	overlay.position = Vector2(14.0, 14.0)
	overlay.size = Vector2(card_size.x - 28.0, card_size.y - 28.0)
	overlay.color = Color(0.04, 0.04, 0.08, 0.56)
	overlay.visible = is_locked
	root.add_child(overlay)

	var lock_banner := UI_THEME.make_crimson_plaque(Vector2(22.0, 186.0), Vector2(card_size.x - 72.0, 82.0), 0.34)
	overlay.add_child(lock_banner)
	var overlay_lbl := UI_THEME.make_label(
		"LOCKED\nCOMING SOON" if is_locked else "TAKEN",
		Vector2(8.0, 8.0),
		Vector2(card_size.x - 88.0, 66.0),
		20,
		Color(0.84, 0.90, 1.0, 1.0) if is_locked else Color(1.0, 0.90, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	lock_banner.add_child(overlay_lbl)

	return {
		"root": root,
		"def": hd,
		"locked": is_locked,
		"tag_labels": tag_labels,
		"overlay": overlay,
		"overlay_lbl": overlay_lbl,
	}


func _build_player_panel(p_idx: int, pos: Vector2, p_size: Vector2) -> Dictionary:
	var p_col: Color = UI_THEME.get_player_color(p_idx)
	var root := UI_THEME.make_bordered_panel(pos, p_size, p_col, UI_THEME.PANEL_BG, 4.0)

	var header := UI_THEME.make_label(
		"PLAYER %d" % (p_idx + 1),
		Vector2(24.0, 16.0),
		Vector2(180.0, 30.0),
		19,
		p_col,
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	)
	root.add_child(header)

	var state_badge := UI_THEME.make_label(
		"OPEN",
		Vector2(220.0, 16.0),
		Vector2(208.0, 30.0),
		17,
		Color(1.0, 0.88, 0.28, 1.0),
		HORIZONTAL_ALIGNMENT_RIGHT,
		4
	)
	root.add_child(state_badge)

	var p_box := UI_THEME.make_portrait_box(null, Vector2(22.0, 56.0), Vector2(126.0, 126.0), p_col)
	root.add_child(p_box)
	var portrait: TextureRect = p_box.get_node("PortraitTexture") as TextureRect

	var hero_name := UI_THEME.make_label(
		"---",
		Vector2(158.0, 62.0),
		Vector2(272.0, 34.0),
		22,
		Color.WHITE,
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	)
	root.add_child(hero_name)

	var hero_role := UI_THEME.make_label(
		"",
		Vector2(158.0, 98.0),
		Vector2(272.0, 26.0),
		15,
		Color(0.84, 0.88, 0.96, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		3
	)
	root.add_child(hero_role)

	var chev_l := UI_THEME.make_chevron(false, Vector2(158.0, 146.0), Vector2(22.0, 22.0))
	var chev_r := UI_THEME.make_chevron(true, Vector2(404.0, 146.0), Vector2(22.0, 22.0))
	root.add_child(chev_l)
	root.add_child(chev_r)

	var hint_lbl := UI_THEME.make_label(
		"PRESS START TO JOIN",
		Vector2(182.0, 130.0),
		Vector2(220.0, 56.0),
		14,
		Color(1.0, 0.90, 0.30, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	root.add_child(hint_lbl)

	var footer_lbl := UI_THEME.make_label(
		"",
		Vector2(24.0, 204.0),
		Vector2(p_size.x - 48.0, 36.0),
		14,
		Color(0.75, 0.95, 0.75, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER,
		4
	)
	root.add_child(footer_lbl)

	return {
		"root": root,
		"state_badge": state_badge,
		"portrait": portrait,
		"hero_name": hero_name,
		"hero_role": hero_role,
		"chev_l": chev_l,
		"chev_r": chev_r,
		"hint": hint_lbl,
		"footer": footer_lbl,
	}


func _sync_initial_cursors() -> void:
	var defs: Array[Dictionary] = GameManager.get_hero_defs()
	for p: int in range(GameManager.MAX_PLAYERS):
		var s: Dictionary = GameManager.get_slot(p)
		var hid: StringName = StringName(s.get("hero_id", &"nat"))
		for idx: int in range(defs.size()):
			if StringName(defs[idx]["id"]) == hid:
				_player_cursor_idx[p] = idx
				break


func _process(delta: float) -> void:
	if _launching:
		return

	var coin_p: int = InputRouter.get_any_coin_just_pressed()
	if coin_p >= 0:
		GameManager.insert_coin(1)
		GameAudio.play_sfx(&"coin_insert", 0.0, 0.0, 80)

	if InputRouter.is_pause_just_pressed():
		GameAudio.play_sfx(&"menu_back", 0.0, 0.02, 80)
		_return_to_title_refund_unstarted()
		return

	for p: int in range(GameManager.MAX_PLAYERS):
		if _player_nav_cd[p] > 0.0:
			_player_nav_cd[p] = maxf(0.0, _player_nav_cd[p] - delta)
		_handle_player_input(p)

	if not GameManager.get_active_joined_indices().is_empty():
		_countdown = maxf(0.0, _countdown - delta)
		if _timer_label != null:
			var secs: int = ceili(_countdown)
			_timer_label.text = "TIME %02d" % secs
			_timer_label.modulate = Color(1.0, 0.30, 0.24, 1.0) if secs <= 5 else Color(1.0, 0.90, 0.28, 1.0)
		if _countdown <= 0.0:
			_force_lock_and_launch()

	_refresh_blinking_prompts()


func _handle_player_input(p: int) -> void:
	var slot: Dictionary = GameManager.get_slot(p)
	var joined: bool = bool(slot.get("joined", false))
	var ready: bool = bool(slot.get("ready", false))

	if not joined:
		if InputRouter.is_action_just_pressed(p, "start"):
			if GameManager.join_player_in_char_select(p):
				GameAudio.play_sfx(&"menu_confirm", 0.0, 0.02, 60)
				_sync_cursor_to_slot(p)
				_countdown = maxf(_countdown, 15.0)
				_refresh_all()
		return

	if ready:
		if InputRouter.is_action_just_pressed(p, "jump") or InputRouter.is_action_just_pressed(p, "power"):
			slot["ready"] = false
			GameAudio.play_sfx(&"menu_back", 0.0, 0.02, 60)
			_refresh_all()
		elif InputRouter.is_action_just_pressed(p, "start") and _all_joined_players_ready():
			GameAudio.play_sfx(&"menu_char_select", 0.5, 0.0, 120)
			_launch_selected_stage()
		return

	var defs: Array[Dictionary] = GameManager.get_hero_defs()
	var move_x: float = InputRouter.get_move_vector(p).x
	var step_dir: int = 0
	if _player_nav_cd[p] <= 0.0:
		if move_x > 0.45 or InputRouter.is_action_just_pressed(p, "right"):
			step_dir = 1
		elif move_x < -0.45 or InputRouter.is_action_just_pressed(p, "left"):
			step_dir = -1

	if step_dir != 0:
		_player_nav_cd[p] = 0.18
		_player_cursor_idx[p] = posmod(_player_cursor_idx[p] + step_dir, defs.size())
		GameAudio.play_sfx(&"menu_move", -1.0, 0.03, 50)
		var chosen_def: Dictionary = defs[_player_cursor_idx[p]]
		if not bool(chosen_def.get("locked", false)):
			slot["hero_id"] = StringName(chosen_def["id"])
		_refresh_all()

	if p == 0 and _player_nav_cd[p] <= 0.0:
		var move_y: float = InputRouter.get_move_vector(0).y
		if absf(move_y) > 0.55 or InputRouter.is_action_just_pressed(0, "up") or InputRouter.is_action_just_pressed(0, "down"):
			_player_nav_cd[0] = 0.22
			_selected_stage_idx = (_selected_stage_idx + 1) % GameManager.STAGES.size()
			GameAudio.play_sfx(&"menu_move", -1.0, 0.03, 50)
			_refresh_stage_banner()

	if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "start"):
		var cur_def: Dictionary = defs[_player_cursor_idx[p]]
		if bool(cur_def.get("locked", false)):
			return
		var target_id: StringName = StringName(cur_def["id"])
		if GameManager.is_hero_taken(target_id, p):
			return
		slot["hero_id"] = target_id
		slot["ready"] = true
		GameAudio.play_sfx(&"menu_char_select", 0.5, 0.0, 80)
		GameAudio.play_voice(StringName("voice_%s_select" % target_id), 0.5, 0.02, 200)
		_refresh_all()
		if _all_joined_players_ready():
			_launch_selected_stage()


func _sync_cursor_to_slot(p: int) -> void:
	var defs: Array[Dictionary] = GameManager.get_hero_defs()
	var hid: StringName = StringName(GameManager.get_slot(p).get("hero_id", &"nat"))
	for i: int in range(defs.size()):
		if StringName(defs[i]["id"]) == hid:
			_player_cursor_idx[p] = i
			return


func _all_joined_players_ready() -> bool:
	var any_joined: bool = false
	for p: int in range(GameManager.MAX_PLAYERS):
		var s: Dictionary = GameManager.get_slot(p)
		if bool(s.get("joined", false)):
			any_joined = true
			if not bool(s.get("ready", false)):
				return false
	return any_joined


func _force_lock_and_launch() -> void:
	var defs: Array[Dictionary] = GameManager.get_hero_defs()
	for p: int in range(GameManager.MAX_PLAYERS):
		var s: Dictionary = GameManager.get_slot(p)
		if not bool(s.get("joined", false)) or bool(s.get("ready", false)):
			continue
		var cur_def: Dictionary = defs[_player_cursor_idx[p]]
		var candidate: StringName = StringName(cur_def["id"])
		if bool(cur_def.get("locked", false)) or GameManager.is_hero_taken(candidate, p):
			candidate = GameManager.get_first_available_hero_id(p)
		s["hero_id"] = candidate
		s["ready"] = true
	_launch_selected_stage()


func _launch_selected_stage() -> void:
	if _launching:
		return
	_launching = true
	var err: Error = GameManager.goto_stage(&"stage_1")
	if err != OK:
		_launching = false
		if _banner_label != null:
			_banner_label.text = "FAILED TO LOAD STAGE (ERR %d)" % err
			_banner_label.modulate = Color(1.0, 0.3, 0.25, 1.0)


func _return_to_title_refund_unstarted() -> void:
	var refund: int = GameManager.get_active_joined_indices().size()
	if refund > 0:
		GameManager.insert_coin(refund)
	GameManager.goto_title()


func _refresh_all() -> void:
	_on_credits_changed(GameManager.credits)
	_refresh_stage_banner()
	_refresh_hero_cards()
	for p: int in range(GameManager.MAX_PLAYERS):
		_refresh_player_panel(p)


func _refresh_stage_banner() -> void:
	var st: Dictionary = GameManager.STAGES[_selected_stage_idx]
	if _stage_label != null:
		_stage_label.text = String(st["name"])
		_stage_label.modulate = Color(0.62, 0.68, 0.80, 1.0) if bool(st["locked"]) else Color(1.0, 0.88, 0.28, 1.0)
	if _stage_sub_label != null:
		_stage_sub_label.text = String(st["subtitle"])


func _refresh_hero_cards() -> void:
	for idx: int in range(_hero_cards.size()):
		var card: Dictionary = _hero_cards[idx]
		var hd: Dictionary = card["def"] as Dictionary
		var hid: StringName = StringName(hd["id"])
		var is_locked: bool = bool(card["locked"])
		var tags: Array = card["tag_labels"] as Array
		for p: int in range(GameManager.MAX_PLAYERS):
			var lbl: Label = tags[p] as Label
			var pill: ColorRect = lbl.get_parent() as ColorRect
			var joined: bool = bool(GameManager.get_slot(p).get("joined", false))
			pill.visible = joined and _player_cursor_idx[p] == idx

		var overlay: ColorRect = card["overlay"] as ColorRect
		var overlay_lbl: Label = card["overlay_lbl"] as Label
		if is_locked:
			overlay.visible = true
			overlay_lbl.text = "LOCKED\nCOMING SOON"
		else:
			var owner_p: int = -1
			for p: int in range(GameManager.MAX_PLAYERS):
				var s: Dictionary = GameManager.get_slot(p)
				if bool(s.get("joined", false)) and bool(s.get("ready", false)) and StringName(s.get("hero_id", &"")) == hid:
					owner_p = p
					break
			if owner_p >= 0:
				overlay.visible = true
				overlay_lbl.text = "LOCKED BY P%d" % (owner_p + 1)
			else:
				overlay.visible = false


func _refresh_player_panel(p: int) -> void:
	if p < 0 or p >= _player_panels.size():
		return
	var ui: Dictionary = _player_panels[p]
	var slot: Dictionary = GameManager.get_slot(p)
	var joined: bool = bool(slot.get("joined", false))
	var ready: bool = bool(slot.get("ready", false))
	var badge: Label = ui["state_badge"] as Label
	var portrait: TextureRect = ui["portrait"] as TextureRect
	var hname: Label = ui["hero_name"] as Label
	var hrole: Label = ui["hero_role"] as Label
	var chev_l: TextureRect = ui["chev_l"] as TextureRect
	var chev_r: TextureRect = ui["chev_r"] as TextureRect
	var hint: Label = ui["hint"] as Label
	var footer: Label = ui["footer"] as Label

	if not joined:
		badge.text = "OPEN SLOT"
		badge.modulate = Color(0.85, 0.72, 0.30, 1.0)
		portrait.texture = null
		chev_l.visible = false
		chev_r.visible = false
		hname.text = "JOIN CO-OP"
		hrole.text = "3 LIVES • 1 CREDIT"
		hint.text = "PRESS START TO JOIN!" if GameManager.credits > 0 else "INSERT COIN FIRST!"
		footer.text = "COIN: 5/6/7/8/SEL   START: 1-4/START"
		return

	var defs: Array[Dictionary] = GameManager.get_hero_defs()
	var cur_def: Dictionary = defs[_player_cursor_idx[p]]
	var is_locked_hero: bool = bool(cur_def.get("locked", false))
	var hid: StringName = StringName(cur_def["id"])
	var taken: bool = (not is_locked_hero) and GameManager.is_hero_taken(hid, p)

	portrait.texture = UI_THEME.TEX_GEORGE_LOCKED if is_locked_hero else GameManager.get_cached_texture(String(cur_def["portrait_path"]))
	hname.text = String(cur_def["name"])
	hrole.text = String(cur_def["role"])
	chev_l.visible = not ready
	chev_r.visible = not ready

	if ready:
		badge.text = "READY!"
		badge.modulate = Color(0.42, 1.0, 0.56, 1.0)
		hint.text = "LOCKED IN  •  3 LIVES"
		footer.text = "JUMP / POWER TO CHANGE"
	elif is_locked_hero:
		badge.text = "LOCKED"
		badge.modulate = Color(0.75, 0.80, 0.92, 1.0)
		hint.text = "COMING SOON!"
		footer.text = "PRESS L/R FOR ANOTHER HERO"
	elif taken:
		badge.text = "TAKEN"
		badge.modulate = Color(1.0, 0.42, 0.36, 1.0)
		hint.text = "PICKED BY OTHER"
		footer.text = "PRESS L/R FOR ANOTHER HERO"
	else:
		badge.text = "PICKING"
		badge.modulate = Color(1.0, 0.88, 0.28, 1.0)
		hint.text = "BROWSE HERO\nATK / START: LOCK"
		footer.text = "CRAVING: %s" % String(cur_def["craving_name"])


func _refresh_blinking_prompts() -> void:
	var blink: bool = int(Time.get_ticks_msec() / 360) % 2 == 0
	for p: int in range(_player_panels.size()):
		var slot: Dictionary = GameManager.get_slot(p)
		if not bool(slot.get("joined", false)):
			var hint: Label = _player_panels[p]["hint"] as Label
			if GameManager.credits > 0:
				hint.text = "PRESS START TO JOIN!"
				hint.modulate = Color(0.45, 1.0, 0.56, 1.0) if blink else Color(1.0, 0.90, 0.30, 0.55)
			else:
				hint.text = "INSERT COIN FIRST!"
				hint.modulate = Color(1.0, 0.86, 0.25, 1.0) if blink else Color(0.85, 0.32, 0.24, 0.45)
		else:
			(_player_panels[p]["hint"] as Label).modulate = Color.WHITE


func _on_credits_changed(new_credits: int) -> void:
	if _credit_label != null:
		_credit_label.text = "CREDIT %02d" % new_credits
	for p: int in range(GameManager.MAX_PLAYERS):
		if not bool(GameManager.get_slot(p).get("joined", false)):
			_refresh_player_panel(p)


func _on_player_slot_changed(_player_index: int) -> void:
	_refresh_all()
