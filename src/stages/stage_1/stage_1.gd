class_name Stage1
extends Node2D
const GameAudio := preload("res://src/autoload/audio_manager.gd")

## Stage 1: Timed Tavern Street (~24,972 px seamless 15-screen chain: Crucifix Monolith -> Rancheria -> Basilica -> Torre Salazar -> Santa Maria St -> City Hall -> Churruca Kaia Bridge -> Plaza del Solar Boss).

const STAGE_WIDTH: float = 24972.0
const WALKBOX_MIN_Y: float = 735.0
const WALKBOX_MAX_Y: float = 1008.0
const WALKBOX_PAD_X: float = 64.0
const STAGE_TIMER_SECONDS: float = 480.0

const FORJADOR_STATUE_TEX: Texture2D = preload("res://assets/sprites/bosses/el_forjador/master_idle.png")
const FUNDIDOR_STATUE_TEX: Texture2D = preload("res://assets/sprites/bosses/el_fundidor/master_idle.png")
const VICTOR_STATUE_TEX: Texture2D = preload("res://assets/sprites/bosses/victor_chavarri/master_idle.png")

const GRUNT_SCENE: PackedScene = preload("res://src/enemies/greybox_grunt.tscn")
const DEBUG_ENEMY_SCENES: Array[PackedScene] = [
	preload("res://src/enemies/jabber_male.tscn"),
	preload("res://src/enemies/drunk_thrower.tscn"),
	preload("res://src/enemies/jabber_female.tscn"),
	preload("res://src/enemies/knife_duelist.tscn"),
	preload("res://src/enemies/local_police.tscn"),
	preload("res://src/enemies/bosses/el_forjador.tscn"),
	preload("res://src/enemies/bosses/el_fundidor.tscn"),
	preload("res://src/enemies/bosses/victor_chavarri.tscn"),
]
const PICKUP_SCENE: PackedScene = preload("res://src/items/item_pickup.tscn")
const COFFEE_ITEM: ItemData = preload("res://data/items/coffee.tres")
const HERBAL_TEA_ITEM: ItemData = preload("res://data/items/herbal_tea.tres")
const KALIMOTXO_ITEM: ItemData = preload("res://data/items/kalimotxo.tres")
const NUBES_ITEM: ItemData = preload("res://data/items/nubes.tres")
const HERO_SCENES: Array[PackedScene] = [
	preload("res://src/heroes/nat/nat.tscn"),
	preload("res://src/heroes/jj/jj.tscn"),
	preload("res://src/heroes/ari/ari.tscn"),
	preload("res://src/heroes/osko/osko.tscn"),
]

const UI_THEME: GDScript = preload("res://src/ui/arcade_ui_theme.gd")
const PAUSE_OVERLAY_SCRIPT: GDScript = preload("res://src/ui/pause_overlay.gd")
const GAME_OVER_OVERLAY_SCRIPT: GDScript = preload("res://src/ui/game_over_overlay.gd")
const STAGE_CLEAR_OVERLAY_SCRIPT: GDScript = preload("res://src/ui/stage_clear_overlay.gd")

@export var skip_cutscenes: bool = false

var _active_hero_idx: int = 0
var _debug_enemy_idx: int = 0
var hero: FighterBase = null
var _heroes: Array[FighterBase] = [null, null, null, null]
var _drop_in_nav_cd: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _cam_min_x: float = 0.0
var _cam_max_x: float = STAGE_WIDTH
var _active_zone: EncounterZone = null
var _cam_tween: Tween = null
var _cutscene_active: bool = false
var _cutscene_tween: Tween = null
var _monument_root: Node2D = null
var _stage_cleared: bool = false
var _game_over: bool = false
var _low_timer_hurry_triggered: bool = false
var _last_district: String = ""
var _forjadores_statue_sprites: Array[Sprite2D] = []
var _victor_statue_sprite: Sprite2D = null

var _pause_overlay: CanvasLayer = null
var _game_over_overlay: CanvasLayer = null
var _stage_clear_overlay: CanvasLayer = null

@onready var camera: Camera2D = $Camera2D
@onready var street_layer: Node2D = $StreetLayer
@onready var walkable_bounds: Node2D = get_node_or_null("WalkableBounds") as Node2D
@onready var actors: Node2D = $Actors
@onready var encounter_zones: Node2D = $EncounterZones
@onready var hud: GreyboxHUD = $GreyboxHUD
@onready var boss_awaken_sfx: AudioStreamPlayer = $BossAwakenSfx
@onready var boss_flash_rect: ColorRect = $BossFlashLayer/FlashRect


func _ready() -> void:
	add_to_group("walkable_stage")
	GameManager.set_paused(false)
	HitstopManager.clear_effects()
	GameManager.ensure_standalone_fallback()
	GameAudio.get_instance(self)
	GameAudio.set_hurry_up(false)
	GameAudio.play_bgm(&"stage_1", 0.6, true)

	if camera != null:
		HitstopManager.register_camera(camera)
		camera.limit_left = 0
		camera.limit_right = int(STAGE_WIDTH)

	_spawn_session_heroes()
	_snap_props_to_walkable_bounds()
	_setup_overlays()

	if not GameManager.player_continue_expired.is_connected(_on_player_continue_expired):
		GameManager.player_continue_expired.connect(_on_player_continue_expired)
	if not GameManager.all_players_game_over.is_connected(_on_all_players_game_over):
		GameManager.all_players_game_over.connect(_on_all_players_game_over)

	if encounter_zones != null:
		for child: Node in encounter_zones.get_children():
			if child is EncounterZone:
				var zone: EncounterZone = child as EncounterZone
				zone.actors_container = actors
				zone.defer_boss_spawn_to_cutscene = (zone.is_boss_zone and not skip_cutscenes)
				zone.zone_locked.connect(_on_zone_locked)
				zone.zone_cleared.connect(_on_zone_cleared)
				zone.boss_awakened.connect(_on_boss_awakened)
				zone.boss_phase2_awakened.connect(_on_boss_phase2_awakened)

	_setup_monument_statues()
	_monument_root = get_node_or_null("StageWorld/MonumentStatues") as Node2D

	if hud != null:
		for p: int in range(GameManager.MAX_PLAYERS):
			if _heroes[p] != null:
				hud.bind_hero(_heroes[p], p)
		hud.set_legend_text(
			"Move:Stick/WASD  Atk:J/Z  Jmp:K/X  Pwr:L/C  Start:Pause/Join  Coin:5-8/Sel  F1-F6:Debug"
		)
		hud.start_stage_timer(STAGE_TIMER_SECONDS)
		hud.stage_timer_expired.connect(_on_stage_timer_expired)
		_update_district_label()
		if skip_cutscenes:
			hud.show_stage_banner("STAGE 1: TIMED TAVERN STREET", 2.8)
		else:
			_start_intro_cutscene()


func _spawn_session_heroes() -> void:
	var preplaced: FighterBase = actors.get_node_or_null("NatHero") as FighterBase
	var p1_slot: Dictionary = GameManager.get_slot(0)
	var p1_joined: bool = bool(p1_slot.get("joined", false))
	var p1_hero_id: StringName = StringName(p1_slot.get("hero_id", &"nat"))

	if preplaced != null:
		if p1_joined and p1_hero_id == &"nat":
			preplaced.player_index = 0
			_heroes[0] = preplaced
			hero = preplaced
			_active_hero_idx = 0
			_sync_hero_walkbox(preplaced)
		else:
			preplaced.remove_from_group("players")
			preplaced.queue_free()

	var spawn_offsets: Array[Vector2] = [
		Vector2(360.0, 820.0),
		Vector2(290.0, 885.0),
		Vector2(430.0, 775.0),
		Vector2(260.0, 785.0),
	]
	for p: int in range(GameManager.MAX_PLAYERS):
		if _heroes[p] != null:
			continue
		var slot: Dictionary = GameManager.get_slot(p)
		if not bool(slot.get("joined", false)):
			continue
		var hid: StringName = StringName(slot.get("hero_id", &"nat"))
		var spawned: FighterBase = _instantiate_hero(hid, p, spawn_offsets[p], true)
		_heroes[p] = spawned
		if hero == null:
			hero = spawned
			if p == 0:
				_active_hero_idx = maxi(0, GameManager.PLAYABLE_HERO_IDS.find(hid))


func _instantiate_hero(hero_id: StringName, player_idx: int, spawn_pos: Vector2, play_intro: bool) -> FighterBase:
	var scene_res: PackedScene = GameManager.get_hero_scene(hero_id)
	if scene_res == null:
		scene_res = HERO_SCENES[0]
	var inst: FighterBase = scene_res.instantiate() as FighterBase
	if inst == null:
		return null
	inst.set("player_index", player_idx)
	inst.set("play_intro_on_ready", play_intro)
	inst.position = spawn_pos
	actors.add_child(inst)
	_sync_hero_walkbox(inst)
	return inst


func _setup_overlays() -> void:
	_pause_overlay = PAUSE_OVERLAY_SCRIPT.new() as CanvasLayer
	add_child(_pause_overlay)
	_pause_overlay.connect("restart_requested", _on_restart_requested)
	_pause_overlay.connect("title_requested", _on_title_requested)

	_game_over_overlay = GAME_OVER_OVERLAY_SCRIPT.new() as CanvasLayer
	add_child(_game_over_overlay)
	_game_over_overlay.connect("retry_requested", _on_restart_requested)
	_game_over_overlay.connect("char_select_requested", _on_char_select_requested)
	_game_over_overlay.connect("title_requested", _on_title_requested)

	_stage_clear_overlay = STAGE_CLEAR_OVERLAY_SCRIPT.new() as CanvasLayer
	add_child(_stage_clear_overlay)
	_stage_clear_overlay.connect("play_again_requested", _on_restart_requested)
	_stage_clear_overlay.connect("char_select_requested", _on_char_select_requested)
	_stage_clear_overlay.connect("title_requested", _on_title_requested)


func _process(delta: float) -> void:
	if _stage_cleared or _game_over or GameManager.is_paused or _cutscene_active:
		return

	_handle_session_inputs(delta)
	GameManager.tick_continues(delta)
	if not _low_timer_hurry_triggered and hud != null and hud.has_method("get_time_remaining"):
		if float(hud.get_time_remaining()) <= 30.0:
			_low_timer_hurry_triggered = true
			GameAudio.set_hurry_up(true)

	var living: Array[FighterBase] = _get_living_heroes()
	if not living.is_empty():
		hero = living[0]
		var sum_x: float = 0.0
		for h: FighterBase in living:
			sum_x += h.position.x
		var avg_x: float = sum_x / float(living.size())
		if camera != null:
			camera.position.x = clampf(avg_x, _cam_min_x + 960.0, _cam_max_x - 960.0)
			camera.position.y = 540.0
		for h: FighterBase in living:
			_sync_hero_walkbox(h, living.size() >= 2)
		_sync_actor_walkboxes()
		_update_district_label()


func _get_living_heroes() -> Array[FighterBase]:
	var out: Array[FighterBase] = []
	for h: FighterBase in _heroes:
		if h != null and is_instance_valid(h):
			if h.health != null and h.health.is_dead():
				continue
			out.append(h)
	return out


func _handle_session_inputs(delta: float) -> void:
	if InputRouter.get_any_coin_just_pressed() >= 0:
		GameManager.insert_coin(1)
		GameAudio.play_sfx(&"coin_insert", 0.0, 0.0, 80)

	if InputRouter.is_pause_just_pressed():
		if _pause_overlay != null:
			_pause_overlay.open_pause()
		return

	for p: int in range(GameManager.MAX_PLAYERS):
		if _drop_in_nav_cd[p] > 0.0:
			_drop_in_nav_cd[p] = maxf(0.0, _drop_in_nav_cd[p] - delta)

		var slot: Dictionary = GameManager.get_slot(p)
		var joined: bool = bool(slot.get("joined", false))
		var dropping_in: bool = bool(slot.get("dropping_in", false))
		var cont_active: bool = bool(slot.get("continue_active", false))

		if dropping_in:
			var move_x: float = InputRouter.get_move_vector(p).x
			if _drop_in_nav_cd[p] <= 0.0:
				if move_x > 0.45 or InputRouter.is_action_just_pressed(p, "right"):
					_drop_in_nav_cd[p] = 0.18
					GameManager.cycle_midgame_drop_in(p, 1)
				elif move_x < -0.45 or InputRouter.is_action_just_pressed(p, "left"):
					_drop_in_nav_cd[p] = 0.18
					GameManager.cycle_midgame_drop_in(p, -1)
			if InputRouter.is_action_just_pressed(p, "attack") or InputRouter.is_action_just_pressed(p, "start"):
				var chosen_hid: StringName = GameManager.confirm_midgame_drop_in(p)
				if chosen_hid != &"":
					_spawn_drop_in_hero(p, chosen_hid)
			continue

		if cont_active:
			if InputRouter.is_action_just_pressed(p, "start") or InputRouter.is_action_just_pressed(p, "attack"):
				if GameManager.try_continue_player(p):
					var ko_hero: FighterBase = _heroes[p]
					if ko_hero != null and is_instance_valid(ko_hero) and ko_hero.has_method("revive_from_ko"):
						ko_hero.call("revive_from_ko")
			continue

		if not joined:
			if InputRouter.is_action_just_pressed(p, "start"):
				GameManager.start_midgame_drop_in(p)
			continue

		# Active, living player pressing Start opens Pause.
		if not bool(slot.get("is_ko", false)) and InputRouter.is_action_just_pressed(p, "start"):
			if _pause_overlay != null:
				_pause_overlay.open_pause()
			return


func _spawn_drop_in_hero(player_idx: int, hero_id: StringName) -> void:
	var old_h: FighterBase = _heroes[player_idx]
	if old_h != null and is_instance_valid(old_h):
		old_h.remove_from_group("players")
		old_h.queue_free()
	var center_x: float = camera.position.x if camera != null else 960.0
	var lane_offsets: Array[float] = [820.0, 880.0, 780.0, 930.0]
	var spawn_x: float = clampf(center_x + float(player_idx - 1) * 70.0, _cam_min_x + 120.0, _cam_max_x - 120.0)
	var spawn_pos := Vector2(spawn_x, lane_offsets[player_idx % lane_offsets.size()])
	var new_hero: FighterBase = _instantiate_hero(hero_id, player_idx, spawn_pos, false)
	if new_hero == null:
		return
	new_hero.invuln_timer = 2.4
	_heroes[player_idx] = new_hero
	if hud != null:
		hud.bind_hero(new_hero, player_idx)
	if new_hero.has_signal("status_popup"):
		new_hero.emit_signal("status_popup", "P%d JOINED!" % (player_idx + 1), UI_THEME.get_player_color(player_idx))


func _on_player_continue_expired(player_idx: int) -> void:
	if player_idx < 0 or player_idx >= _heroes.size():
		return
	var h: FighterBase = _heroes[player_idx]
	if h != null and is_instance_valid(h):
		h.visible = false
		h.remove_from_group("players")
		h.queue_free()
		_heroes[player_idx] = null
	if hud != null:
		hud.bind_hero(null, player_idx)


func _on_all_players_game_over() -> void:
	if _stage_cleared or _game_over:
		return
	_game_over = true
	GameAudio.set_hurry_up(false)
	GameAudio.play_bgm(&"game_over", 0.15, false)
	if hud != null:
		hud.stop_stage_timer()
	if _game_over_overlay != null:
		var gold_earned: int = hud.get_gold() if hud != null else GameManager.session_gold
		_game_over_overlay.open_game_over(gold_earned)


func _on_restart_requested() -> void:
	GameManager.restart_current_stage()


func _on_char_select_requested() -> void:
	GameManager.goto_character_select()


func _on_title_requested() -> void:
	GameManager.goto_title()


func get_walkbox_y_at(world_x: float) -> Vector2:
	if walkable_bounds != null and walkable_bounds.has_method("get_bounds_y"):
		return walkable_bounds.call("get_bounds_y", world_x) as Vector2
	return Vector2(WALKBOX_MIN_Y, WALKBOX_MAX_Y)


func _snap_props_to_walkable_bounds() -> void:
	if actors == null:
		return
	for child: Node in actors.get_children():
		if child is BreakableProp and not (child is SpawnDoor):
			var p := child as BreakableProp
			var bounds: Vector2 = get_walkbox_y_at(p.position.x)
			p.position.y = clampf(p.position.y, bounds.x + 8.0, bounds.y - 8.0)


func _sync_actor_walkboxes() -> void:
	if actors == null:
		return
	for child: Node in actors.get_children():
		if child is FighterBase and not child.is_in_group("players"):
			var f := child as FighterBase
			if f is BossEnemyBase and (f as BossEnemyBase).is_descending_from_statue:
				continue
			var bounds: Vector2 = get_walkbox_y_at(f.position.x)
			f.walkbox_min_y = bounds.x
			f.walkbox_max_y = bounds.y


func _sync_hero_walkbox(target_hero: FighterBase, clamp_to_viewport: bool = false) -> void:
	if target_hero == null:
		return
	var min_x: float = _cam_min_x + WALKBOX_PAD_X
	var max_x: float = _cam_max_x - WALKBOX_PAD_X
	if clamp_to_viewport and camera != null:
		min_x = maxf(min_x, camera.position.x - 960.0 + WALKBOX_PAD_X)
		max_x = minf(max_x, camera.position.x + 960.0 - WALKBOX_PAD_X)
	var y_bounds: Vector2 = get_walkbox_y_at(target_hero.position.x)
	target_hero.walkbox_min_x = min_x
	target_hero.walkbox_max_x = max_x
	target_hero.walkbox_min_y = y_bounds.x
	target_hero.walkbox_max_y = y_bounds.y


func _update_district_label() -> void:
	if hud == null or hero == null:
		return
	var x: float = hero.position.x
	var district: String = "CRUCIFIX MONOLITH"
	if x >= 23052.0:
		district = "PLAZA DEL SOLAR"
	elif x >= 19360.0:
		district = "CHURRUCA KAIA BRIDGE"
	elif x >= 17600.0:
		district = "CITY HALL COLONNADE"
	elif x >= 13216.0:
		district = "SANTA MARIA STREET"
	elif x >= 10360.0:
		district = "TORRE DE SALAZAR"
	elif x >= 6792.0:
		district = "BASILICA SANTA MARIA"
	elif x >= 3800.0:
		district = "PLAZA RANCHERIA"
	elif x >= 1900.0:
		district = "MONOLITH AVENUE"
	if district != _last_district:
		_last_district = district
		hud.set_zone_title(district)


func _tween_camera_limits(new_min_x: float, new_max_x: float) -> void:
	_cam_min_x = new_min_x
	_cam_max_x = new_max_x
	if camera == null:
		return
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = create_tween().set_parallel(true)
	_cam_tween.tween_property(camera, "limit_left", int(new_min_x), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_cam_tween.tween_property(camera, "limit_right", int(new_max_x), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_zone_locked(zone: EncounterZone) -> void:
	_active_zone = zone
	if hud != null:
		hud.set_zone_title(zone.zone_title)
	if zone.is_boss_zone and not skip_cutscenes:
		_start_boss_entrance_cutscene(zone)
		return
	_tween_camera_limits(zone.lock_min_x, zone.lock_max_x)
	for h: FighterBase in _get_living_heroes():
		_sync_hero_walkbox(h)


func _on_zone_cleared(zone: EncounterZone) -> void:
	if _active_zone == zone:
		_active_zone = null
	_tween_camera_limits(0.0, STAGE_WIDTH)
	for h: FighterBase in _get_living_heroes():
		_sync_hero_walkbox(h)
	if hud == null:
		return
	if zone.is_boss_zone:
		_stage_cleared = true
		GameAudio.set_hurry_up(false)
		GameAudio.play_bgm(&"stage_clear", 0.15, false)
		hud.stop_stage_timer()
		var base_gold: int = hud.get_gold()
		var rem_secs: int = int(ceilf(hud.get_time_remaining()))
		var time_bonus: int = rem_secs * 50
		hud.add_gold(time_bonus)
		var total_gold: int = hud.get_gold()
		hud.show_stage_banner("STAGE 1 CLEAR! LAST CALL BONUS +%d GOLD" % time_bonus, 6.0, Color(1.0, 0.92, 0.28, 1.0))
		for h: FighterBase in _get_living_heroes():
			if h.has_method("play_victory"):
				h.call("play_victory")
		var clear_tw: Tween = create_tween()
		clear_tw.tween_interval(1.6)
		clear_tw.tween_callback(func() -> void:
			if _stage_clear_overlay != null:
				_stage_clear_overlay.open_stage_clear(base_gold, rem_secs, time_bonus, total_gold, _heroes)
		)
	else:
		hud.show_go_arrow()


func _setup_monument_statues() -> void:
	if street_layer == null:
		return
	var monument_root := Node2D.new()
	monument_root.name = "MonumentStatues"
	# Far-right foreground granite pedestal of Plaza del Solar (v2_pano_13 bare pedestal top)
	monument_root.position = Vector2(24592.0, 588.0)
	street_layer.add_child(monument_root)

	var specs: Array[Dictionary] = [
		{
			"name": "VictorStatue",
			"tex": VICTOR_STATUE_TEX,
			"pos": Vector2(0.0, -52.0),
			"scale": Vector2(-1.08, 1.08),
			"tint": Color(0.80, 0.66, 0.30, 0.98),
			"is_victor": true,
			"bust_only": false,
		},
		{
			"name": "ForjadorStatue",
			"tex": FORJADOR_STATUE_TEX,
			"pos": Vector2(-62.0, 74.0),
			"scale": Vector2(0.92, 0.92),
			"tint": Color(0.58, 0.52, 0.38, 0.97),
			"is_victor": false,
			"bust_only": false,
		},
		{
			"name": "FundidorStatue",
			"tex": FUNDIDOR_STATUE_TEX,
			"pos": Vector2(66.0, 74.0),
			"scale": Vector2(-0.92, 0.92),
			"tint": Color(0.58, 0.52, 0.38, 0.97),
			"is_victor": false,
			"bust_only": false,
		},
	]
	for spec: Dictionary in specs:
		var sp := Sprite2D.new()
		sp.name = String(spec["name"])
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.texture = spec["tex"] as Texture2D
		sp.centered = false
		if bool(spec["bust_only"]):
			sp.region_enabled = true
			sp.region_rect = Rect2(20, 0, 148, 86)
			sp.offset = Vector2(-74, -86)
		else:
			sp.offset = Vector2(-96, -192)
		sp.position = spec["pos"] as Vector2
		sp.scale = spec["scale"] as Vector2
		sp.modulate = spec["tint"] as Color
		monument_root.add_child(sp)
		if bool(spec["is_victor"]):
			_victor_statue_sprite = sp
		else:
			_forjadores_statue_sprites.append(sp)


func _spawn_monument_dust_burst(world_pos: Vector2, burst_scale: float = 1.0) -> void:
	var dust_script: GDScript = preload("res://src/core/ground_dust.gd")
	var host: Node = actors if actors != null else self
	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(-48.0 * burst_scale, -26.0 * burst_scale),
		Vector2(48.0 * burst_scale, -26.0 * burst_scale),
		Vector2(0.0, -58.0 * burst_scale),
	]
	for off: Vector2 in offsets:
		var d: Node = dust_script.spawn(host, world_pos + off, true)
		if d is Node2D:
			(d as Node2D).z_index = 18


func _on_boss_awakened(_zone: EncounterZone) -> void:
	for sp: Sprite2D in _forjadores_statue_sprites:
		if sp != null and is_instance_valid(sp):
			_spawn_monument_dust_burst(sp.global_position + Vector2(0.0, -84.0), 1.05)
			sp.visible = false
	HitstopManager.add_shake(0.6)
	GameAudio.play_bgm(&"boss_arena", 0.5, true)
	GameAudio.duck_bgm(1.0, -8.0)
	if boss_awaken_sfx != null:
		boss_awaken_sfx.play()
	if boss_flash_rect != null:
		boss_flash_rect.color = Color(1.0, 0.78, 0.32, 0.55)
		var flash_tw: Tween = create_tween()
		flash_tw.tween_property(boss_flash_rect, "color:a", 0.0, 0.45)
	if hud != null:
		hud.show_stage_banner("CHÁVARRI & FORGERS", 3.0, Color(1.0, 0.74, 0.28, 1.0))


func _on_boss_phase2_awakened(_zone: EncounterZone) -> void:
	if _victor_statue_sprite != null and is_instance_valid(_victor_statue_sprite):
		_spawn_monument_dust_burst(_victor_statue_sprite.global_position + Vector2(0.0, -40.0), 1.25)
		_victor_statue_sprite.visible = false
	HitstopManager.add_shake(0.75)
	GameAudio.duck_bgm(1.2, -9.0)
	GameAudio.play_sfx(&"boss_victor_descend", 1.0, 0.0, 200)
	if boss_awaken_sfx != null:
		boss_awaken_sfx.play()
	if boss_flash_rect != null:
		boss_flash_rect.color = Color(1.0, 0.90, 0.38, 0.65)
		var flash_tw: Tween = create_tween()
		flash_tw.tween_property(boss_flash_rect, "color:a", 0.0, 0.55)
	if hud != null:
		hud.show_stage_banner("VÍCTOR CHÁVARRI DESCENDS!", 3.2, Color(1.0, 0.92, 0.32, 1.0))


func _on_stage_timer_expired() -> void:
	if _stage_cleared:
		return
	_low_timer_hurry_triggered = true
	GameAudio.set_hurry_up(true)
	if hud != null:
		hud.show_stage_banner("HURRY UP! LAST CALL!", 3.2, Color(1.0, 0.32, 0.24, 1.0))
	if encounter_zones != null:
		for child: Node in encounter_zones.get_children():
			if child is EncounterZone:
				(child as EncounterZone).set_hurry_up(true)


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_paused or _stage_cleared or _game_over:
		return
	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return

	if key_ev.physical_keycode == KEY_F1:
		_cycle_armor_level()
	elif key_ev.physical_keycode == KEY_F2:
		_set_full_mana()
	elif key_ev.physical_keycode == KEY_F3:
		_set_zero_mana()
	elif key_ev.physical_keycode == KEY_F4:
		_spawn_grunt_and_craving()
	elif key_ev.physical_keycode == KEY_F5 or key_ev.physical_keycode == KEY_TAB:
		_switch_active_hero()
	elif key_ev.physical_keycode == KEY_F6:
		_skip_active_zone()


func _switch_active_hero() -> void:
	if actors == null or HERO_SCENES.is_empty():
		return
	var p1_hero: FighterBase = _heroes[0] if (_heroes[0] != null and is_instance_valid(_heroes[0])) else hero
	var spawn_pos: Vector2 = p1_hero.position if p1_hero != null else Vector2(360.0, 820.0)
	var old_facing: int = p1_hero.facing if p1_hero != null else 1
	var prev_armor: int = int(p1_hero.get("armor_level")) if p1_hero != null else 0
	var prev_oc: float = float(p1_hero.get("overcharge_timer")) if p1_hero != null else 0.0
	if p1_hero != null and is_instance_valid(p1_hero):
		p1_hero.remove_from_group("players")
		p1_hero.queue_free()

	_active_hero_idx = (_active_hero_idx + 1) % HERO_SCENES.size()
	var next_hero: FighterBase = HERO_SCENES[_active_hero_idx].instantiate() as FighterBase
	if next_hero == null:
		return
	next_hero.set("player_index", 0)
	next_hero.position = spawn_pos
	next_hero.set("play_intro_on_ready", false)
	actors.add_child(next_hero)
	next_hero.set_facing(float(old_facing))
	if prev_armor > 0 and next_hero.has_method("apply_armor_level"):
		if prev_armor == 3:
			next_hero.set("overcharge_timer", maxf(prev_oc, 1.0))
		next_hero.call("apply_armor_level", prev_armor)
	_sync_hero_walkbox(next_hero)
	_heroes[0] = next_hero
	hero = next_hero
	var p1_slot: Dictionary = GameManager.get_slot(0)
	if not p1_slot.is_empty():
		p1_slot["hero_id"] = GameManager.PLAYABLE_HERO_IDS[_active_hero_idx]
		p1_slot["joined"] = true
		p1_slot["is_ko"] = false
		if int(p1_slot["lives"]) <= 0:
			p1_slot["lives"] = GameManager.DEFAULT_LIVES
	if hud != null:
		hud.bind_hero(next_hero, 0)
	if next_hero.has_signal("status_popup"):
		var label_name: String = String(next_hero.get("hero_id")).to_upper()
		next_hero.emit_signal("status_popup", "SWITCHED -> %s (TAB/F5)" % label_name, Color(0.95, 0.9, 0.4))


func _skip_active_zone() -> void:
	if _active_zone != null and is_instance_valid(_active_zone):
		_active_zone.force_clear()
		if hero != null and hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "ZONE UNLOCKED (F6)", Color(0.55, 0.95, 1.0))
		return
	if hero != null:
		hero.position.x = clampf(hero.position.x + 960.0, _cam_min_x + WALKBOX_PAD_X, _cam_max_x - WALKBOX_PAD_X)
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "WARP +960px (F6)", Color(0.55, 0.95, 1.0))


func _cycle_armor_level() -> void:
	if hero == null or not hero.has_method("apply_armor_level"):
		return
	var cur_lvl: int = int(hero.get("armor_level"))
	var next_lvl: int = (cur_lvl + 1) % 4
	if next_lvl == 3:
		hero.set("overcharge_timer", float(hero.get("overcharge_duration")))
		hero.call("apply_armor_level", 3)
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "LV.3 OVERCHARGE (DEBUG)", Color(1.0, 0.92, 0.25))
	else:
		hero.set("overcharge_timer", 0.0)
		hero.call("apply_armor_level", next_lvl)
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "ARMOR LV.%d (DEBUG)" % next_lvl, Color(1.0, 0.85, 0.35))


func _set_full_mana() -> void:
	if hero == null:
		return
	var hero_mana: ManaComponent = hero.get("mana") as ManaComponent
	if hero_mana != null:
		hero_mana.add_mana_percent(1.0)
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "MP 100% (DEBUG)", Color(0.45, 0.85, 1.0))


func _set_zero_mana() -> void:
	if hero == null:
		return
	var hero_mana: ManaComponent = hero.get("mana") as ManaComponent
	if hero_mana != null:
		hero_mana.reset()
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "MP 0% (DEBUG)", Color(0.95, 0.78, 0.45))


func _spawn_grunt_and_craving() -> void:
	if actors == null or hero == null:
		return
	var min_x: float = _cam_min_x + 96.0
	var max_x: float = _cam_max_x - 96.0
	var enemy_scene: PackedScene = DEBUG_ENEMY_SCENES[_debug_enemy_idx % DEBUG_ENEMY_SCENES.size()]
	_debug_enemy_idx += 1
	var grunt: FighterBase = enemy_scene.instantiate() as FighterBase
	if grunt != null:
		var grunt_dx: float = 288.0 if hero.position.x < (_cam_max_x - 360.0) else -288.0
		var spawn_x: float = clampf(hero.position.x + grunt_dx, min_x, max_x)
		var g_bounds: Vector2 = get_walkbox_y_at(spawn_x)
		grunt.position = Vector2(spawn_x, clampf(hero.position.y, g_bounds.x + 8.0, g_bounds.y - 8.0))
		actors.add_child(grunt)
		grunt.walkbox_min_x = min_x
		grunt.walkbox_max_x = max_x
		grunt.walkbox_min_y = g_bounds.x
		grunt.walkbox_max_y = g_bounds.y

	var cur_id: StringName = StringName(hero.get("hero_id"))
	var item_res: ItemData = COFFEE_ITEM
	if cur_id == &"osko":
		item_res = NUBES_ITEM
	elif cur_id == &"ari":
		item_res = KALIMOTXO_ITEM
	elif cur_id == &"jj":
		item_res = HERBAL_TEA_ITEM
	var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
	if pickup != null:
		pickup.item_data = item_res
		pickup.enable_despawn = false
		var item_dx: float = 126.0 if hero.position.x < (_cam_max_x - 200.0) else -126.0
		pickup.position = Vector2(clampf(hero.position.x + item_dx, min_x, max_x), hero.position.y)
		actors.add_child(pickup)

	if hero.has_signal("status_popup"):
		var craving_name: String = item_res.display_name.to_upper()
		var spawned_name: String = String(grunt.get("enemy_id")).to_upper() if grunt != null else "ENEMY"
		hero.emit_signal("status_popup", "SPAWNED %s + %s" % [spawned_name, craving_name], Color(0.6, 1.0, 0.6))


func _set_heroes_cutscene_locked(locked: bool, pose_idle: bool = true) -> void:
	for h: FighterBase in _get_living_heroes():
		h.set_physics_process(not locked)
		h.velocity = Vector2.ZERO
		if locked:
			if pose_idle and h.has_method("_play_anim"):
				h.call("_play_anim", &"idle")
		else:
			h.set("state", 1) # State.IDLE
			if h.has_method("_play_anim"):
				h.call("_play_anim", &"idle")


func _start_intro_cutscene() -> void:
	_cutscene_active = true
	if hud != null and hud.has_method("set_timer_paused"):
		hud.set_timer_paused(true)
	if camera != null:
		camera.limit_left = 0
		camera.limit_right = 1920
		camera.position = Vector2(960.0, 540.0)

	var living: Array[FighterBase] = _get_living_heroes()
	if living.is_empty():
		_cutscene_active = false
		if hud != null and hud.has_method("set_timer_paused"):
			hud.set_timer_paused(false)
		return

	var count: int = living.size()
	var center_x: float = 960.0
	var spacing: float = 96.0
	var start_target_x: float = center_x - float(count - 1) * spacing * 0.5
	var targets_x: Array[float] = []

	for i: int in range(count):
		var h: FighterBase = living[i]
		h.set_physics_process(false)
		h.velocity = Vector2.ZERO
		h.set_facing(1.0)
		h.position.x = -120.0 - float(i) * 90.0
		if h.has_method("_play_anim"):
			h.call("_play_anim", &"walk")
		targets_x.append(start_target_x + float(i) * spacing)

	if _cutscene_tween != null and _cutscene_tween.is_valid():
		_cutscene_tween.kill()
	_cutscene_tween = create_tween()
	_cutscene_tween.set_parallel(true)
	for i: int in range(count):
		var h: FighterBase = living[i]
		_cutscene_tween.tween_property(h, "position:x", targets_x[i], 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cutscene_tween.set_parallel(false)

	_cutscene_tween.tween_callback(func() -> void:
		for h: FighterBase in _get_living_heroes():
			h.set_facing(1.0)
			if h.has_method("play_victory"):
				h.call("play_victory")
	)
	_cutscene_tween.tween_interval(1.05)
	_cutscene_tween.tween_callback(func() -> void:
		if hud != null:
			hud.show_stage_banner("GO!", 1.2, Color(0.32, 1.0, 0.44, 1.0))
			hud.show_go_arrow()
	)
	_cutscene_tween.tween_interval(0.55)
	_cutscene_tween.tween_callback(func() -> void:
		_set_heroes_cutscene_locked(false)
		_cutscene_active = false
		if camera != null:
			camera.limit_right = int(STAGE_WIDTH)
		if hud != null and hud.has_method("set_timer_paused"):
			hud.set_timer_paused(false)
	)
	_cutscene_tween.tween_interval(0.85)
	_cutscene_tween.tween_callback(func() -> void:
		if hud != null and not _stage_cleared and not _game_over:
			hud.show_stage_banner("STAGE 1: TIMED TAVERN STREET", 2.4)
	)


func _start_boss_entrance_cutscene(zone: EncounterZone) -> void:
	_cutscene_active = true
	if hud != null and hud.has_method("set_timer_paused"):
		hud.set_timer_paused(true)
	_set_heroes_cutscene_locked(true, true)

	if camera != null:
		camera.limit_left = int(zone.lock_min_x)
		camera.limit_right = int(zone.lock_max_x)

	var pan_right_x: float = clampf(zone.lock_max_x - 960.0, zone.lock_min_x + 960.0, zone.lock_max_x - 960.0)
	var arena_center_x: float = clampf(zone.lock_min_x + 960.0, zone.lock_min_x + 960.0, zone.lock_max_x - 960.0)
	var living: Array[FighterBase] = _get_living_heroes()
	if not living.is_empty():
		var sum_x: float = 0.0
		for h: FighterBase in living:
			sum_x += h.position.x
		arena_center_x = clampf(sum_x / float(living.size()), zone.lock_min_x + 960.0, zone.lock_max_x - 960.0)

	if _cutscene_tween != null and _cutscene_tween.is_valid():
		_cutscene_tween.kill()
	_cutscene_tween = create_tween()

	if camera != null:
		_cutscene_tween.tween_property(camera, "position:x", pan_right_x, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cutscene_tween.tween_interval(0.55)

	# Monument trembles and billows dust while all 3 statues are still visible
	_cutscene_tween.tween_callback(func() -> void:
		HitstopManager.add_shake(0.55)
		if _monument_root != null:
			_spawn_monument_dust_burst(_monument_root.global_position + Vector2(-40.0, -70.0), 1.35)
			_spawn_monument_dust_burst(_monument_root.global_position + Vector2(40.0, -40.0), 1.25)
			var base_x: float = _monument_root.position.x
			var shake_tw: Tween = create_tween()
			for k: int in range(10):
				var off_x: float = 7.0 if (k % 2 == 0) else -7.0
				shake_tw.tween_property(_monument_root, "position:x", base_x + off_x, 0.07)
			shake_tw.tween_property(_monument_root, "position:x", base_x, 0.06)
	)
	_cutscene_tween.tween_interval(0.45)
	_cutscene_tween.tween_callback(func() -> void:
		if _monument_root != null:
			_spawn_monument_dust_burst(_monument_root.global_position + Vector2(0.0, -110.0), 1.45)
	)
	_cutscene_tween.tween_interval(0.55)

	# Forgers leap off the statue into the arena + big "CHÁVARRI & FORGERS" overlay
	_cutscene_tween.tween_callback(func() -> void:
		zone.begin_boss_encounter_after_intro()
	)
	_cutscene_tween.tween_interval(0.95)

	if camera != null:
		_cutscene_tween.tween_property(camera, "position:x", arena_center_x, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cutscene_tween.tween_callback(func() -> void:
		_cam_min_x = zone.lock_min_x
		_cam_max_x = zone.lock_max_x
		_set_heroes_cutscene_locked(false)
		for h: FighterBase in _get_living_heroes():
			_sync_hero_walkbox(h)
		_cutscene_active = false
		if hud != null and hud.has_method("set_timer_paused"):
			hud.set_timer_paused(false)
	)
