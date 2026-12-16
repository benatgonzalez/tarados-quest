class_name PoliceBulletProjectile
extends Node2D

## Fast jumpable golden shot fired by the Local Police Patrol Officer.

const SPEED: float = 560.0
const LIFETIME: float = 1.6
const HIT_SPARK_SCRIPT: GDScript = preload("res://src/core/hit_spark.gd")

var _vel: Vector2 = Vector2(SPEED, 0.0)
var _elapsed: float = 0.0
var _done: bool = false
var _hitbox: Hitbox = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 38


func setup(caster: FighterBase, spawn_ground: Vector2, dir: int, damage: int = 14) -> void:
	var dir_sign: float = 1.0 if dir >= 0 else -1.0
	global_position = spawn_ground
	_vel = Vector2(SPEED * dir_sign, 0.0)
	scale.x = dir_sign

	var atk := AttackData.new()
	atk.attack_name = &"police_shot"
	atk.damage = damage
	atk.knockback = Vector2(240.0, 0.0)
	atk.hitstun = 0.22
	atk.hitstop_frames = 3
	atk.z_tolerance = 44.0
	atk.z_height_min = 60.0
	atk.z_height_max = 132.0

	_hitbox = Hitbox.new()
	_hitbox.team = &"enemy"
	_hitbox.collision_layer = 32
	_hitbox.collision_mask = 16
	_hitbox.owner_fighter = caster
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(36.0, 22.0)
	col.shape = rect
	_hitbox.add_child(col)
	add_child(_hitbox)
	_hitbox.hit_landed.connect(_on_hit_landed)
	_hitbox.activate(atk)
	queue_redraw()


func _draw() -> void:
	# Bullet floats at waist height (~98 px above ground) so jumping clears it cleanly
	draw_rect(Rect2(-18, -102, 28, 8), Color(1.0, 0.58, 0.14, 0.9))
	draw_rect(Rect2(-6, -104, 20, 12), Color(0.18, 0.12, 0.08, 1.0))
	draw_rect(Rect2(-4, -102, 16, 8), Color(1.0, 0.92, 0.35, 1.0))
	draw_rect(Rect2(6, -100, 8, 4), Color(1.0, 1.0, 1.0, 1.0))


func _on_hit_landed(_target: Node2D, _data: AttackData) -> void:
	_done = true
	if _hitbox != null:
		_hitbox.deactivate()
	if get_parent() != null and is_inside_tree():
		HIT_SPARK_SCRIPT.spawn(get_parent(), global_position + Vector2(0.0, -98.0), false)
	queue_free()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	global_position = (global_position + _vel * delta).round()
	if _elapsed >= LIFETIME:
		if _hitbox != null:
			_hitbox.deactivate()
		queue_free()
