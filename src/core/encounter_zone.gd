class_name EncounterZone
extends Area2D

## Arcade camera-lock combat trigger that locks camera & walkbounds, spawns waves (or Boss Duo), and signals GO! on clear.

signal zone_locked(zone: EncounterZone)
signal zone_cleared(zone: EncounterZone)
signal wave_started(zone: EncounterZone, wave_index: int)
signal boss_awakened(zone: EncounterZone)
signal boss_phase2_awakened(zone: EncounterZone)

const EL_FORJADOR_SCENE: PackedScene = preload("res://src/enemies/bosses/el_forjador.tscn")
const EL_FUNDIDOR_SCENE: PackedScene = preload("res://src/enemies/bosses/el_fundidor.tscn")
const VICTOR_CHAVARRI_SCENE: PackedScene = preload("res://src/enemies/bosses/victor_chavarri.tscn")

@export var zone_id: StringName = &"zone_1"
@export var zone_title: String = "TAVERN ZONE"
@export var trigger_x: float = 2760.0
@export var lock_min_x: float = 1920.0
@export var lock_max_x: float = 3840.0
@export var wave_enemy_counts: Array[int] = [2, 2]
@export var subwaves: Array[WaveSubwave] = []
@export var is_boss_zone: bool = false
@export var boss_duo_hp: int = 260
@export var boss_escort_count: int = 2
@export var enemy_scene: PackedScene = preload("res://src/enemies/greybox_grunt.tscn")
@export var boss_escort_scene: PackedScene = preload("res://src/enemies/jabber_male.tscn")
@export var monument_x: float = -1.0
@export var door_spawn_points: Array[Vector2] = []
@export var spawn_door_paths: Array[NodePath] = []
@export var defer_boss_spawn_to_cutscene: bool = false

var actors_container: Node2D = null
var is_active: bool = false
var is_cleared: bool = false

var _current_wave_idx: int = 0
var _wave_delay_timer: float = -1.0
var _alive_enemies: Array[Node] = []
var _pending_spawns: Array[Dictionary] = []
var _stagger_timer: float = 0.0
var _spawn_doors: Array[SpawnDoor] = []
var _hurry_up_active: bool = false
var _boss_phase: int = 0
var _boss_intro_pending: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_resolve_spawn_doors()


func _resolve_spawn_doors() -> void:
	_spawn_doors.clear()
	for door_path: NodePath in spawn_door_paths:
		var node: Node = get_node_or_null(door_path)
		if node is SpawnDoor:
			_spawn_doors.append(node as SpawnDoor)


func _physics_process(delta: float) -> void:
	if is_cleared:
		return

	if not is_active:
		if _has_player_crossed_trigger():
			_activate_zone()
		return

	if _boss_intro_pending:
		return

	if not _pending_spawns.is_empty():
		_stagger_timer -= delta
		if _stagger_timer <= 0.0:
			var spec: Dictionary = _pending_spawns.pop_front() as Dictionary
			_spawn_single_enemy(spec)
			_stagger_timer = _rng.randf_range(1.15, 2.35) if not _pending_spawns.is_empty() else 0.0

	_prune_alive_enemies()
	if not _alive_enemies.is_empty() or not _pending_spawns.is_empty():
		return

	if _wave_delay_timer < 0.0:
		if is_boss_zone:
			if _boss_phase == 1:
				_boss_phase = 2
				_wave_delay_timer = 0.65
			else:
				_complete_zone()
			return
		var total_waves: int = subwaves.size() if not subwaves.is_empty() else wave_enemy_counts.size()
		var next_wave: int = _current_wave_idx + 1
		if next_wave < total_waves:
			_wave_delay_timer = subwaves[next_wave].spawn_delay if (not subwaves.is_empty() and subwaves[next_wave] != null) else 0.55
		else:
			_complete_zone()
	else:
		_wave_delay_timer -= delta
		if _wave_delay_timer <= 0.0:
			_wave_delay_timer = -1.0
			if is_boss_zone and _boss_phase == 2:
				boss_phase2_awakened.emit(self)
				_spawn_victor_chavarri()
			else:
				_current_wave_idx += 1
				_spawn_wave(_current_wave_idx)


func _has_player_crossed_trigger() -> bool:
	if get_tree() == null:
		return false
	for node: Node in get_tree().get_nodes_in_group("players"):
		if node is Node2D and is_instance_valid(node):
			if (node as Node2D).global_position.x >= trigger_x:
				return true
	return false


func _activate_zone() -> void:
	is_active = true
	_current_wave_idx = 0
	_wave_delay_timer = -1.0
	zone_locked.emit(self)
	if is_boss_zone:
		_boss_phase = 1
		if defer_boss_spawn_to_cutscene:
			_boss_intro_pending = true
		else:
			boss_awakened.emit(self)
			_spawn_boss_duo()
	else:
		_spawn_wave(0)


func begin_boss_encounter_after_intro() -> void:
	if not _boss_intro_pending:
		return
	_boss_intro_pending = false
	boss_awakened.emit(self)
	_spawn_boss_duo()


func _spawn_wave(wave_idx: int) -> void:
	if actors_container == null:
		return
	var scenes_to_spawn: Array[PackedScene] = []
	if not subwaves.is_empty():
		if wave_idx >= subwaves.size() or subwaves[wave_idx] == null:
			return
		scenes_to_spawn = subwaves[wave_idx].enemy_scenes
	else:
		if enemy_scene == null or wave_idx >= wave_enemy_counts.size():
			return
		for _k: int in range(wave_enemy_counts[wave_idx]):
			scenes_to_spawn.append(enemy_scene)

	wave_started.emit(self, wave_idx)
	_pending_spawns.clear()
	_stagger_timer = 0.0
	for i in range(scenes_to_spawn.size()):
		var scene_res: PackedScene = scenes_to_spawn[i]
		if scene_res == null:
			continue
		_pending_spawns.append({"scene": scene_res, "index": i})

	# Spawn the first enemy immediately; subsequent enemies enter staggered randomly (1.15-2.35s)
	if not _pending_spawns.is_empty():
		var first_spec: Dictionary = _pending_spawns.pop_front() as Dictionary
		_spawn_single_enemy(first_spec)
		_stagger_timer = _rng.randf_range(1.15, 2.35) if not _pending_spawns.is_empty() else 0.0


func _spawn_single_enemy(spec: Dictionary) -> void:
	var scene_res: PackedScene = spec.get("scene") as PackedScene
	var i: int = int(spec.get("index", 0))
	if scene_res == null or actors_container == null:
		return
	if not _spawn_doors.is_empty() and (i % 2 == 1):
		var door: SpawnDoor = _spawn_doors[i % _spawn_doors.size()]
		if door != null and is_instance_valid(door):
			var ambusher: FighterBase = door.burst_open_and_spawn(
				scene_res, actors_container, lock_min_x, lock_max_x, _hurry_up_active
			)
			if ambusher != null:
				_alive_enemies.append(ambusher)
			return
	var enemy: FighterBase = scene_res.instantiate() as FighterBase
	if enemy == null:
		return
	var from_right: bool = (i % 2 == 0)
	var spawn_x: float = (lock_max_x + 48.0) if from_right else (lock_min_x - 48.0)
	var bounds: Vector2 = _get_walk_y_bounds(spawn_x)
	var spawn_pos: Vector2
	if not door_spawn_points.is_empty() and (i % 3 == 2):
		spawn_pos = door_spawn_points[i % door_spawn_points.size()]
		var dp_bounds: Vector2 = _get_walk_y_bounds(spawn_pos.x)
		spawn_pos.y = clampf(spawn_pos.y, dp_bounds.x + 6.0, dp_bounds.y - 12.0)
		bounds = dp_bounds
	else:
		var lane_span: float = maxf(24.0, bounds.y - bounds.x - 36.0)
		var lane_y: float = clampf(bounds.x + 14.0 + (float(i % 4) / 3.0) * lane_span + _rng.randf_range(-14.0, 14.0), bounds.x + 6.0, bounds.y - 16.0)
		spawn_pos = Vector2(spawn_x, lane_y)
	enemy.position = spawn_pos
	actors_container.add_child(enemy)
	enemy.walkbox_min_x = lock_min_x + 56.0
	enemy.walkbox_max_x = lock_max_x - 56.0
	enemy.walkbox_min_y = bounds.x
	enemy.walkbox_max_y = bounds.y
	enemy.set_facing(-1.0 if from_right else 1.0)
	if _hurry_up_active:
		if enemy.has_method("set_hurry_up"):
			enemy.call("set_hurry_up", true)
		else:
			enemy.move_speed_x = 346.0
	_alive_enemies.append(enemy)


func _spawn_boss_duo() -> void:
	if actors_container == null:
		return
	wave_started.emit(self, 0)
	var ped_x: float = monument_x if monument_x > 0.0 else (lock_max_x - 380.0)
	var arena_mid_x: float = lock_min_x + (ped_x - lock_min_x) * 0.56
	var specs: Array[Dictionary] = [
		{
			"scene": EL_FORJADOR_SCENE,
			"pedestal_pos": Vector2(ped_x - 62.0, 662.0),
			"land_pos": Vector2(arena_mid_x - 95.0, 774.0),
			"z_start": 160.0,
			"callout": "¡EL FORJADOR!",
			"color": Color(1.0, 0.72, 0.24, 1.0),
		},
		{
			"scene": EL_FUNDIDOR_SCENE,
			"pedestal_pos": Vector2(ped_x + 66.0, 662.0),
			"land_pos": Vector2(arena_mid_x + 150.0, 888.0),
			"z_start": 160.0,
			"callout": "¡EL FUNDIDOR!",
			"color": Color(0.45, 0.92, 0.85, 1.0),
		},
	]
	for spec: Dictionary in specs:
		var boss_scene: PackedScene = spec["scene"] as PackedScene
		if boss_scene == null:
			continue
		var boss: BossEnemyBase = boss_scene.instantiate() as BossEnemyBase
		if boss == null:
			continue
		boss.position = spec["pedestal_pos"] as Vector2
		actors_container.add_child(boss)
		var land_p: Vector2 = spec["land_pos"] as Vector2
		var b_bounds: Vector2 = _get_walk_y_bounds(land_p.x)
		land_p.y = clampf(land_p.y, b_bounds.x + 8.0, b_bounds.y - 12.0)
		boss.walkbox_min_x = lock_min_x + 64.0
		boss.walkbox_max_x = lock_max_x - 64.0
		boss.walkbox_min_y = b_bounds.x
		boss.walkbox_max_y = b_bounds.y
		if _hurry_up_active:
			boss.set_hurry_up(true)
		boss.begin_pedestal_drop(
			spec["pedestal_pos"] as Vector2,
			land_p,
			float(spec["z_start"]),
			0.92,
			String(spec["callout"]),
			spec["color"] as Color
		)
		_alive_enemies.append(boss)

	var escort_res: PackedScene = boss_escort_scene if boss_escort_scene != null else enemy_scene
	for i in range(boss_escort_count):
		var escort: FighterBase = escort_res.instantiate() as FighterBase
		if escort == null:
			continue
		var from_right: bool = (i % 2 == 0)
		var spawn_x: float = (lock_max_x + 48.0) if from_right else (lock_min_x - 48.0)
		var e_bounds: Vector2 = _get_walk_y_bounds(spawn_x)
		var lane_y: float = clampf(e_bounds.x + 12.0 if i == 0 else e_bounds.y - 48.0, e_bounds.x + 6.0, e_bounds.y - 12.0)
		escort.position = Vector2(spawn_x, lane_y)
		actors_container.add_child(escort)
		escort.walkbox_min_x = lock_min_x + 56.0
		escort.walkbox_max_x = lock_max_x - 56.0
		escort.walkbox_min_y = e_bounds.x
		escort.walkbox_max_y = e_bounds.y
		escort.set_facing(-1.0 if from_right else 1.0)
		if _hurry_up_active:
			if escort.has_method("set_hurry_up"):
				escort.call("set_hurry_up", true)
			else:
				escort.move_speed_x = 346.0
		_alive_enemies.append(escort)


func _spawn_victor_chavarri() -> void:
	if actors_container == null or VICTOR_CHAVARRI_SCENE == null:
		return
	wave_started.emit(self, 1)
	var victor: BossEnemyBase = VICTOR_CHAVARRI_SCENE.instantiate() as BossEnemyBase
	if victor == null:
		return
	var ped_x: float = monument_x if monument_x > 0.0 else (lock_max_x - 380.0)
	var pedestal_pos := Vector2(ped_x, 536.0)
	var land_pos := Vector2(lock_min_x + (ped_x - lock_min_x) * 0.54, 816.0)
	var v_bounds: Vector2 = _get_walk_y_bounds(land_pos.x)
	land_pos.y = clampf(land_pos.y, v_bounds.x + 10.0, v_bounds.y - 12.0)
	victor.position = pedestal_pos
	actors_container.add_child(victor)
	victor.walkbox_min_x = lock_min_x + 64.0
	victor.walkbox_max_x = lock_max_x - 64.0
	victor.walkbox_min_y = v_bounds.x
	victor.walkbox_max_y = v_bounds.y
	if _hurry_up_active:
		victor.set_hurry_up(true)
	victor.begin_pedestal_drop(
		pedestal_pos,
		land_pos,
		280.0,
		1.02,
		"¡AQUÍ MANDA CHÁVARRI!",
		Color(1.0, 0.90, 0.25, 1.0)
	)
	_alive_enemies.append(victor)


func _prune_alive_enemies() -> void:
	for i in range(_alive_enemies.size() - 1, -1, -1):
		var e: Node = _alive_enemies[i]
		if e == null or not is_instance_valid(e) or e.is_queued_for_deletion():
			_alive_enemies.remove_at(i)
			continue
		var hp: HealthComponent = e.get("health") as HealthComponent
		if hp != null and hp.is_dead():
			_alive_enemies.remove_at(i)


func _complete_zone() -> void:
	is_active = false
	is_cleared = true
	zone_cleared.emit(self)


func force_clear() -> void:
	if is_cleared:
		return
	for e: Node in _alive_enemies:
		if e != null and is_instance_valid(e):
			e.queue_free()
	_alive_enemies.clear()
	_pending_spawns.clear()
	_stagger_timer = 0.0
	_wave_delay_timer = -1.0
	is_active = false
	is_cleared = true
	zone_cleared.emit(self)


func set_hurry_up(active: bool) -> void:
	_hurry_up_active = active
	if not active:
		return
	for e: Node in _alive_enemies:
		if e != null and is_instance_valid(e):
			if e.has_method("set_hurry_up"):
				e.call("set_hurry_up", true)
			elif e is FighterBase:
				(e as FighterBase).move_speed_x = 346.0


func _get_walk_y_bounds(world_x: float) -> Vector2:
	if get_tree() != null:
		var stage_node: Node = get_tree().get_first_node_in_group("walkable_stage")
		if stage_node != null and stage_node.has_method("get_walkbox_y_at"):
			return stage_node.call("get_walkbox_y_at", world_x) as Vector2
	return Vector2(780.0, 1008.0)
