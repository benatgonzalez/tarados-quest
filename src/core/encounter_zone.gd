class_name EncounterZone
extends Area2D

## Arcade camera-lock combat trigger that locks camera & walkbounds, spawns waves (or Boss Duo), and signals GO! on clear.

signal zone_locked(zone: EncounterZone)
signal zone_cleared(zone: EncounterZone)
signal wave_started(zone: EncounterZone, wave_index: int)
signal boss_awakened(zone: EncounterZone)

@export var zone_id: StringName = &"zone_1"
@export var zone_title: String = "TAVERN ZONE"
@export var trigger_x: float = 2760.0
@export var lock_min_x: float = 1920.0
@export var lock_max_x: float = 3840.0
@export var wave_enemy_counts: Array[int] = [2, 2]
@export var is_boss_zone: bool = false
@export var boss_duo_hp: int = 260
@export var boss_escort_count: int = 2
@export var enemy_scene: PackedScene = preload("res://src/enemies/greybox_grunt.tscn")

var actors_container: Node2D = null
var is_active: bool = false
var is_cleared: bool = false

var _current_wave_idx: int = 0
var _wave_delay_timer: float = -1.0
var _alive_enemies: Array[Node] = []
var _hurry_up_active: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _physics_process(delta: float) -> void:
	if is_cleared:
		return

	if not is_active:
		if _has_player_crossed_trigger():
			_activate_zone()
		return

	_prune_alive_enemies()
	if not _alive_enemies.is_empty():
		return

	if _wave_delay_timer < 0.0:
		var next_wave: int = _current_wave_idx + 1
		if not is_boss_zone and next_wave < wave_enemy_counts.size():
			_wave_delay_timer = 0.55
		else:
			_complete_zone()
	else:
		_wave_delay_timer -= delta
		if _wave_delay_timer <= 0.0:
			_wave_delay_timer = -1.0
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
		boss_awakened.emit(self)
		_spawn_boss_duo()
	else:
		_spawn_wave(0)


func _spawn_wave(wave_idx: int) -> void:
	if enemy_scene == null or actors_container == null or wave_idx >= wave_enemy_counts.size():
		return
	var count: int = wave_enemy_counts[wave_idx]
	wave_started.emit(self, wave_idx)
	for i in range(count):
		var enemy: FighterBase = enemy_scene.instantiate() as FighterBase
		if enemy == null:
			continue
		var from_right: bool = (i % 2 == 0)
		var spawn_x: float = (lock_max_x + 48.0) if from_right else (lock_min_x - 48.0)
		var lane_y: float = clampf(680.0 + float(i) * 76.0 + _rng.randf_range(-24.0, 24.0), 636.0, 964.0)
		enemy.position = Vector2(spawn_x, lane_y)
		actors_container.add_child(enemy)
		enemy.walkbox_min_x = lock_min_x + 56.0
		enemy.walkbox_max_x = lock_max_x - 56.0
		enemy.walkbox_min_y = 600.0
		enemy.walkbox_max_y = 1008.0
		enemy.set_facing(-1.0 if from_right else 1.0)
		if _hurry_up_active:
			enemy.move_speed_x = 346.0
		_alive_enemies.append(enemy)


func _spawn_boss_duo() -> void:
	if enemy_scene == null or actors_container == null:
		return
	wave_started.emit(self, 0)
	var specs: Array[Dictionary] = [
		{
			"title": "EL FORJADOR",
			"pos": Vector2(lock_min_x + 740.0, 720.0),
			"tint": Color(1.0, 0.84, 0.56, 1.0),
		},
		{
			"title": "EL FUNDIDOR",
			"pos": Vector2(lock_min_x + 1140.0, 845.0),
			"tint": Color(0.95, 0.78, 0.48, 1.0),
		},
	]
	for spec: Dictionary in specs:
		var boss: FighterBase = enemy_scene.instantiate() as FighterBase
		if boss == null:
			continue
		boss.position = spec["pos"] as Vector2
		actors_container.add_child(boss)
		boss.scale = Vector2(1.3, 1.3)
		boss.modulate = spec["tint"] as Color
		boss.walkbox_min_x = lock_min_x + 64.0
		boss.walkbox_max_x = lock_max_x - 64.0
		boss.walkbox_min_y = 600.0
		boss.walkbox_max_y = 1008.0
		boss.move_speed_x = 320.0 if _hurry_up_active else 245.0
		boss.set_facing(-1.0)
		if boss.health != null:
			boss.health.max_hp = boss_duo_hp
			boss.health.reset()
		var vp: Node2D = boss.get_node_or_null("VisualPivot") as Node2D
		if vp != null:
			var name_lbl: Label = Label.new()
			name_lbl.text = String(spec["title"])
			name_lbl.position = Vector2(-92.0, -214.0)
			name_lbl.custom_minimum_size = Vector2(184.0, 26.0)
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.add_theme_font_size_override("font_size", 18)
			name_lbl.modulate = Color(1.0, 0.88, 0.35, 1.0)
			vp.add_child(name_lbl)
		_alive_enemies.append(boss)

	for i in range(boss_escort_count):
		var escort: FighterBase = enemy_scene.instantiate() as FighterBase
		if escort == null:
			continue
		var from_right: bool = (i % 2 == 0)
		var spawn_x: float = (lock_max_x + 48.0) if from_right else (lock_min_x - 48.0)
		var lane_y: float = 690.0 if i == 0 else 900.0
		escort.position = Vector2(spawn_x, lane_y)
		actors_container.add_child(escort)
		escort.walkbox_min_x = lock_min_x + 56.0
		escort.walkbox_max_x = lock_max_x - 56.0
		escort.walkbox_min_y = 600.0
		escort.walkbox_max_y = 1008.0
		escort.set_facing(-1.0 if from_right else 1.0)
		if _hurry_up_active:
			escort.move_speed_x = 346.0
		_alive_enemies.append(escort)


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
	_wave_delay_timer = -1.0
	is_active = false
	is_cleared = true
	zone_cleared.emit(self)


func set_hurry_up(active: bool) -> void:
	_hurry_up_active = active
	if not active:
		return
	for e: Node in _alive_enemies:
		if e != null and is_instance_valid(e) and e is FighterBase:
			(e as FighterBase).move_speed_x = 346.0
