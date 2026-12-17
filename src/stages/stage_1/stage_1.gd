class_name Stage1
extends Node2D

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

var _active_hero_idx: int = 0
var _debug_enemy_idx: int = 0
var hero: FighterBase = null
var _cam_min_x: float = 0.0
var _cam_max_x: float = STAGE_WIDTH
var _active_zone: EncounterZone = null
var _cam_tween: Tween = null
var _stage_cleared: bool = false
var _last_district: String = ""
var _forjadores_statue_sprites: Array[Sprite2D] = []
var _victor_statue_sprite: Sprite2D = null

@onready var camera: Camera2D = $Camera2D
@onready var street_layer: Node2D = $StreetLayer
@onready var actors: Node2D = $Actors
@onready var encounter_zones: Node2D = $EncounterZones
@onready var hud: GreyboxHUD = $GreyboxHUD
@onready var boss_awaken_sfx: AudioStreamPlayer = $BossAwakenSfx
@onready var boss_flash_rect: ColorRect = $BossFlashLayer/FlashRect


func _ready() -> void:
	if camera != null:
		HitstopManager.register_camera(camera)
		camera.limit_left = 0
		camera.limit_right = int(STAGE_WIDTH)

	hero = actors.get_node_or_null("NatHero") as FighterBase
	if hero != null:
		_active_hero_idx = 0
		_sync_hero_walkbox(hero)

	if encounter_zones != null:
		for child: Node in encounter_zones.get_children():
			if child is EncounterZone:
				var zone: EncounterZone = child as EncounterZone
				zone.actors_container = actors
				zone.zone_locked.connect(_on_zone_locked)
				zone.zone_cleared.connect(_on_zone_cleared)
				zone.boss_awakened.connect(_on_boss_awakened)
				zone.boss_phase2_awakened.connect(_on_boss_phase2_awakened)

	_setup_monument_statues()

	if hud != null:
		if hero != null:
			hud.bind_hero(hero)
		hud.set_legend_text(
			"WASD:Move  J/Z:Atk  K/X:Jump  L/C:Power  F1:Armor  F2:MP100%  F3:MP0%  F4:Spawn  F5/Tab:Hero  F6:SkipZone"
		)
		hud.start_stage_timer(STAGE_TIMER_SECONDS)
		hud.stage_timer_expired.connect(_on_stage_timer_expired)
		hud.show_stage_banner("STAGE 1: TIMED TAVERN STREET", 2.8)
		_update_district_label()


func _process(_delta: float) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	_sync_hero_walkbox(hero)
	if camera != null:
		camera.position.x = clampf(hero.position.x, _cam_min_x + 960.0, _cam_max_x - 960.0)
		camera.position.y = 540.0
	_update_district_label()


func _sync_hero_walkbox(target_hero: FighterBase) -> void:
	if target_hero == null:
		return
	target_hero.walkbox_min_x = _cam_min_x + WALKBOX_PAD_X
	target_hero.walkbox_max_x = _cam_max_x - WALKBOX_PAD_X
	target_hero.walkbox_min_y = WALKBOX_MIN_Y
	target_hero.walkbox_max_y = WALKBOX_MAX_Y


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
	_tween_camera_limits(zone.lock_min_x, zone.lock_max_x)
	if hero != null:
		_sync_hero_walkbox(hero)
	if hud != null:
		hud.set_zone_title(zone.zone_title)


func _on_zone_cleared(zone: EncounterZone) -> void:
	if _active_zone == zone:
		_active_zone = null
	_tween_camera_limits(0.0, STAGE_WIDTH)
	if hero != null:
		_sync_hero_walkbox(hero)
	if hud == null:
		return
	if zone.is_boss_zone:
		_stage_cleared = true
		hud.stop_stage_timer()
		var time_bonus: int = int(ceilf(hud.get_time_remaining())) * 50
		hud.add_gold(time_bonus)
		hud.show_stage_banner("STAGE 1 CLEAR! LAST CALL BONUS +%d GOLD" % time_bonus, 6.0, Color(1.0, 0.92, 0.28, 1.0))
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
	if boss_awaken_sfx != null:
		boss_awaken_sfx.play()
	if boss_flash_rect != null:
		boss_flash_rect.color = Color(1.0, 0.78, 0.32, 0.55)
		var flash_tw: Tween = create_tween()
		flash_tw.tween_property(boss_flash_rect, "color:a", 0.0, 0.45)
	if hud != null:
		hud.show_stage_banner("LOS FERRONES AWAKEN!", 3.0, Color(1.0, 0.74, 0.28, 1.0))


func _on_boss_phase2_awakened(_zone: EncounterZone) -> void:
	if _victor_statue_sprite != null and is_instance_valid(_victor_statue_sprite):
		_spawn_monument_dust_burst(_victor_statue_sprite.global_position + Vector2(0.0, -40.0), 1.25)
		_victor_statue_sprite.visible = false
	HitstopManager.add_shake(0.75)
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
	if hud != null:
		hud.show_stage_banner("HURRY UP! LAST CALL!", 3.2, Color(1.0, 0.32, 0.24, 1.0))
	if encounter_zones != null:
		for child: Node in encounter_zones.get_children():
			if child is EncounterZone:
				(child as EncounterZone).set_hurry_up(true)


func _unhandled_input(event: InputEvent) -> void:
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
	var spawn_pos: Vector2 = hero.position if hero != null else Vector2(360.0, 820.0)
	var old_facing: int = hero.facing if hero != null else 1
	var prev_armor: int = int(hero.get("armor_level")) if hero != null else 0
	var prev_oc: float = float(hero.get("overcharge_timer")) if hero != null else 0.0
	if hero != null and is_instance_valid(hero):
		hero.queue_free()

	_active_hero_idx = (_active_hero_idx + 1) % HERO_SCENES.size()
	var next_hero: FighterBase = HERO_SCENES[_active_hero_idx].instantiate() as FighterBase
	if next_hero == null:
		return
	next_hero.position = spawn_pos
	next_hero.set("play_intro_on_ready", false)
	actors.add_child(next_hero)
	next_hero.set_facing(float(old_facing))
	if prev_armor > 0 and next_hero.has_method("apply_armor_level"):
		if prev_armor == 3:
			next_hero.set("overcharge_timer", maxf(prev_oc, 1.0))
		next_hero.call("apply_armor_level", prev_armor)
	_sync_hero_walkbox(next_hero)
	hero = next_hero
	if hud != null:
		hud.bind_hero(hero)
	if hero.has_signal("status_popup"):
		var label_name: String = String(hero.get("hero_id")).to_upper()
		hero.emit_signal("status_popup", "SWITCHED -> %s (TAB/F5)" % label_name, Color(0.95, 0.9, 0.4))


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
		grunt.position = Vector2(clampf(hero.position.x + grunt_dx, min_x, max_x), hero.position.y)
		actors.add_child(grunt)
		grunt.walkbox_min_x = min_x
		grunt.walkbox_max_x = max_x
		grunt.walkbox_min_y = WALKBOX_MIN_Y
		grunt.walkbox_max_y = WALKBOX_MAX_Y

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
