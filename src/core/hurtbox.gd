class_name Hurtbox
extends Area2D

## Receives hits from opposing Hitbox instances after Z-depth and height checks pass.

signal hit_received(hitbox: Hitbox, attack_data: AttackData)

@export var team: StringName = &"enemy"
@export var body_height: float = 272.0

var invulnerable: bool = false
var owner_node: Node2D = null


func _ready() -> void:
	if owner_node == null:
		owner_node = get_parent() as Node2D
	monitorable = true
	monitoring = false


func get_ground_y() -> float:
	if owner_node != null:
		return owner_node.global_position.y
	return global_position.y


func get_z_height() -> float:
	if owner_node is FighterBase:
		return (owner_node as FighterBase).z_height
	return 0.0


func is_invulnerable() -> bool:
	return invulnerable


func receive_hit(hitbox: Hitbox, attack_data: AttackData) -> void:
	hit_received.emit(hitbox, attack_data)
