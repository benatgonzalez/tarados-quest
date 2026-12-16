class_name Hitbox
extends Area2D

## Sweeps opposing Hurtboxes and validates team, Z-depth tolerance, and vertical z_height overlap.

signal hit_landed(target_node: Node2D, attack_data: AttackData)

const HIT_SPARK_SCRIPT: GDScript = preload("res://src/core/hit_spark.gd")

@export var team: StringName = &"player"

var owner_fighter: Node2D = null
var attack_data: AttackData = null
var active: bool = false
var swing_id: int = 0
var _hit_targets: Dictionary = {}


func _ready() -> void:
	owner_fighter = _find_owner_fighter()
	area_entered.connect(_on_area_entered)
	deactivate()


func _find_owner_fighter() -> Node2D:
	var cursor: Node = get_parent()
	while cursor != null:
		if cursor is FighterBase:
			return cursor as Node2D
		cursor = cursor.get_parent()
	return get_parent() as Node2D


func activate(data: AttackData) -> void:
	attack_data = data
	swing_id += 1
	_hit_targets.clear()
	active = true
	monitoring = true
	set_deferred("monitoring", true)
	_set_shapes_disabled(false, false)
	_set_shapes_disabled(false, true)
	if owner_fighter is FighterBase:
		(owner_fighter as FighterBase).trigger_weapon_smear(data)
	_scan_overlaps()


func deactivate() -> void:
	active = false
	set_deferred("monitoring", false)
	_set_shapes_disabled(true, true)


func _set_shapes_disabled(disabled: bool, deferred: bool) -> void:
	for child: Node in get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			if deferred:
				child.set_deferred("disabled", disabled)
			else:
				child.set("disabled", disabled)


func _physics_process(_delta: float) -> void:
	if active:
		_scan_overlaps()


func _scan_overlaps() -> void:
	if not active or attack_data == null:
		return
	for area: Area2D in get_overlapping_areas():
		_try_hit_area(area)


func _on_area_entered(area: Area2D) -> void:
	if active:
		_try_hit_area(area)


func _try_hit_area(area: Area2D) -> void:
	if not active or attack_data == null:
		return
	if not (area is Hurtbox):
		return
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox.team == team:
		return
	if hurtbox.is_invulnerable():
		return

	var target_node: Node2D = hurtbox.owner_node if hurtbox.owner_node != null else (hurtbox.get_parent() as Node2D)
	if target_node == null:
		return
	var target_id: int = target_node.get_instance_id()
	if _hit_targets.has(target_id):
		return

	var attacker_ground_y: float = owner_fighter.global_position.y if owner_fighter != null else global_position.y
	var defender_ground_y: float = hurtbox.get_ground_y()
	if absf(attacker_ground_y - defender_ground_y) > attack_data.z_tolerance:
		return

	var attacker_z: float = (owner_fighter as FighterBase).z_height if owner_fighter is FighterBase else 0.0
	var atk_min_z: float = attacker_z + attack_data.z_height_min
	var atk_max_z: float = attacker_z + attack_data.z_height_max
	var def_min_z: float = hurtbox.get_z_height()
	var def_max_z: float = def_min_z + hurtbox.body_height
	if atk_max_z < def_min_z or def_max_z < atk_min_z:
		return

	_hit_targets[target_id] = swing_id
	hurtbox.receive_hit(self, attack_data)
	if target_node.get_parent() != null and target_node.is_inside_tree():
		var impact_x: float = target_node.global_position.x
		if owner_fighter != null:
			impact_x = lerpf(owner_fighter.global_position.x, target_node.global_position.x, 0.72)
		var impact_y: float = target_node.global_position.y - hurtbox.get_z_height() - hurtbox.body_height * 0.55
		var is_heavy: bool = attack_data.causes_knockdown or attack_data.is_guard_break
		HIT_SPARK_SCRIPT.spawn(target_node.get_parent(), Vector2(impact_x, impact_y), is_heavy)
	hit_landed.emit(target_node, attack_data)
