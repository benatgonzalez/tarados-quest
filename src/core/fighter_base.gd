class_name FighterBase
extends CharacterBody2D

## Base 2.5D belt-scroller actor on the ground plane (X/Z) with simulated jump height (z_height).

@export var move_speed_x: float = 110.0
@export var z_speed_ratio: float = 0.65
@export var jump_velocity: float = 250.0
@export var gravity: float = 720.0
@export var walkbox_min_x: float = 16.0
@export var walkbox_max_x: float = 464.0
@export var walkbox_min_y: float = 148.0
@export var walkbox_max_y: float = 252.0

var z_height: float = 0.0
var z_velocity: float = 0.0
var facing: int = 1
var hitstop_timer: float = 0.0
var hitstun_timer: float = 0.0
var knockdown_timer: float = 0.0
var invuln_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var is_knocked_down: bool = false
var _flash_timer: float = 0.0

@onready var visual_pivot: Node2D = $VisualPivot
@onready var ground_shadow: Node2D = $GroundShadow
@onready var ground_hitboxes: Node2D = get_node_or_null("GroundHitboxes") as Node2D
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	if hurtbox != null and hurtbox.owner_node == null:
		hurtbox.owner_node = self
	_sync_visuals_to_z_height()


func is_grounded() -> bool:
	return z_height <= 0.0 and z_velocity <= 0.0


func jump(custom_vel: float = -1.0) -> bool:
	if not is_grounded():
		return false
	z_velocity = custom_vel if custom_vel > 0.0 else jump_velocity
	return true


func set_facing(dir_x: float) -> void:
	if absf(dir_x) < 0.05:
		return
	facing = 1 if dir_x > 0.0 else -1
	if visual_pivot != null:
		visual_pivot.scale.x = float(facing)
	if ground_hitboxes != null:
		ground_hitboxes.scale.x = float(facing)


func apply_hitstop(frames: int) -> void:
	if frames <= 0:
		return
	hitstop_timer = maxf(hitstop_timer, float(frames) / 60.0)


func apply_ground_movement(dir: Vector2, speed_mult: float = 1.0) -> void:
	var norm_dir: Vector2 = dir
	if norm_dir.length() > 1.0:
		norm_dir = norm_dir.normalized()
	velocity = Vector2(
		norm_dir.x * move_speed_x * speed_mult,
		norm_dir.y * move_speed_x * z_speed_ratio * speed_mult
	)


func update_jump_physics(delta: float) -> void:
	if z_height > 0.0 or z_velocity != 0.0:
		z_height += z_velocity * delta
		z_velocity -= gravity * delta
		if z_height <= 0.0:
			z_height = 0.0
			z_velocity = 0.0
			on_landed()
	_sync_visuals_to_z_height()


func _sync_visuals_to_z_height() -> void:
	if visual_pivot != null:
		visual_pivot.position.y = -roundf(z_height)
	if ground_shadow != null:
		ground_shadow.position = Vector2.ZERO
		var shadow_scale: float = clampf(1.0 - (z_height / 180.0), 0.55, 1.0)
		ground_shadow.scale = Vector2(shadow_scale, shadow_scale)


func on_landed() -> void:
	pass


func clamp_to_walkbox() -> void:
	position.x = clampf(position.x, walkbox_min_x, walkbox_max_x)
	position.y = clampf(position.y, walkbox_min_y, walkbox_max_y)


func trigger_hit_flash(duration: float = 0.1) -> void:
	_flash_timer = maxf(_flash_timer, duration)
	if visual_pivot != null:
		visual_pivot.modulate = Color(2.2, 2.2, 2.2, 1.0)


func tick_common_timers(delta: float) -> bool:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0 and visual_pivot != null:
			visual_pivot.modulate = Color.WHITE

	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)

	if hurtbox != null:
		hurtbox.invulnerable = invuln_timer > 0.0 or is_knocked_down

	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - delta)
		return true

	return false
