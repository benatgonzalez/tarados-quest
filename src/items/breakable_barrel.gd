class_name BreakableBarrel
extends Node2D

## Destructible prop on the ground plane that drops an ItemData pickup (lays.tres by default).

@export var drop_item_data: ItemData = preload("res://data/items/lays.tres")
@export var pickup_scene: PackedScene = preload("res://src/items/item_pickup.tscn")

var _flash_timer: float = 0.0
var _broken: bool = false

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual_pivot: Node2D = $VisualPivot


func _ready() -> void:
	if hurtbox != null:
		hurtbox.owner_node = self
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if health != null:
		health.died.connect(_on_health_died)


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if visual_pivot != null:
			visual_pivot.position.x = roundf(sin(_flash_timer * 90.0) * 2.0)
			if _flash_timer <= 0.0:
				visual_pivot.modulate = Color.WHITE
				visual_pivot.position.x = 0.0


func _on_hurtbox_hit_received(_attacker_hitbox: Hitbox, data: AttackData) -> void:
	if _broken:
		return
	_flash_timer = 0.12
	if visual_pivot != null:
		visual_pivot.modulate = Color(2.0, 2.0, 2.0, 1.0)
	if health != null:
		health.take_damage(data.damage)


func _on_health_died() -> void:
	if _broken:
		return
	_broken = true
	if pickup_scene != null and get_parent() != null:
		var pickup: ItemPickup = pickup_scene.instantiate() as ItemPickup
		if pickup != null:
			pickup.item_data = drop_item_data
			pickup.position = position
			get_parent().call_deferred("add_child", pickup)
			pickup.pop_up(135.0)
	queue_free()
