class_name ItemPickup
extends Area2D

## Walk-over food/drink pickup with soft white floor shadow, 2 px bob, and 8s blink / 10s despawn.

@export var item_data: ItemData
@export var enable_despawn: bool = true

const BLINK_START_TIME: float = 8.0
const DESPAWN_TIME: float = 10.0
const POP_GRAVITY: float = 520.0

var z_height: float = 0.0
var z_velocity: float = 0.0
var _age: float = 0.0
var _collected: bool = false

@onready var visual_pivot: Node2D = $VisualPivot
@onready var bag_rect: ColorRect = $VisualPivot/BagRect


func _ready() -> void:
	set_deferred("monitoring", true)
	set_deferred("monitorable", false)
	_apply_item_visuals()


func pop_up(initial_z_vel: float = 135.0) -> void:
	z_velocity = initial_z_vel
	z_height = 2.0


func _apply_item_visuals() -> void:
	if bag_rect != null and item_data != null and item_data.id == &"lays":
		bag_rect.color = Color(0.98, 0.85, 0.15, 1.0)


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_age += delta
	if z_height > 0.0 or z_velocity > 0.0:
		z_height += z_velocity * delta
		z_velocity -= POP_GRAVITY * delta
		if z_height <= 0.0:
			z_height = 0.0
			z_velocity = 0.0

	if visual_pivot != null:
		var bob_offset: float = roundf(sin(_age * 5.0) * 2.0) if z_height <= 0.0 else 0.0
		visual_pivot.position.y = -roundf(z_height) + bob_offset

	if enable_despawn:
		if _age >= DESPAWN_TIME:
			queue_free()
			return
		if _age >= BLINK_START_TIME and visual_pivot != null:
			visual_pivot.visible = int(_age * 12.0) % 2 == 0

	for body: Node2D in get_overlapping_bodies():
		if try_collect_by(body):
			return


func try_collect_by(body: Node2D) -> bool:
	if _collected or item_data == null:
		return false
	if not (body is GreyboxHero):
		return false
	var hero: GreyboxHero = body as GreyboxHero
	if absf(hero.global_position.y - global_position.y) > 16.0:
		return false
	if hero.z_height > 24.0:
		return false
	if hero.collect_item(item_data):
		_collected = true
		queue_free()
		return true
	return false
