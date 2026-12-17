class_name ThrownBottleProjectile
extends Node2D
const GameAudio: GDScript = preload("res://src/autoload/audio_manager.gd")

## Lobbed parabolic wine bottle thrown by the Drunk Thrower; destructible mid-air and shatters on ground impact.

const GRAVITY: float = 1650.0
const HIT_SPARK_SCRIPT: GDScript = preload("res://src/core/hit_spark.gd")

var _ground_vel: Vector2 = Vector2.ZERO
var z_height: float = 88.0
var _z_vel: float = 420.0
var _shattered: bool = false
var _spin: float = 0.0
var _bottle_pivot: Node2D = null
var _shadow: Polygon2D = null
var _hitbox: Hitbox = null
var _hurtbox: Hurtbox = null
var _attack_data: AttackData = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 36


func setup(caster: FighterBase, start_ground: Vector2, target_ground: Vector2, damage: int = 12) -> void:
	global_position = start_ground
	var flight_time: float = 0.72
	var delta_ground: Vector2 = target_ground - start_ground
	_ground_vel = delta_ground / flight_time
	z_height = 94.0
	_z_vel = (0.5 * GRAVITY * flight_time * flight_time - z_height) / flight_time

	_shadow = Polygon2D.new()
	_shadow.color = Color(0.07, 0.055, 0.11, 0.42)
	_shadow.polygon = PackedVector2Array([-18, -5, 18, -5, 22, 0, 18, 5, -18, 5, -22, 0])
	add_child(_shadow)

	_bottle_pivot = Node2D.new()
	_bottle_pivot.position = Vector2(0.0, -roundf(z_height))
	add_child(_bottle_pivot)
	_bottle_pivot.draw.connect(_draw_bottle)

	_attack_data = AttackData.new()
	_attack_data.attack_name = &"thrown_bottle"
	_attack_data.damage = damage
	_attack_data.knockback = Vector2(210.0, 0.0)
	_attack_data.hitstun = 0.24
	_attack_data.hitstop_frames = 3
	_attack_data.z_tolerance = 54.0
	_attack_data.z_height_min = 0.0
	_attack_data.z_height_max = 128.0

	_hitbox = Hitbox.new()
	_hitbox.team = &"enemy"
	_hitbox.collision_layer = 32
	_hitbox.collision_mask = 16
	_hitbox.owner_fighter = caster
	var hb_col := CollisionShape2D.new()
	var hb_rect := RectangleShape2D.new()
	hb_rect.size = Vector2(36.0, 36.0)
	hb_col.shape = hb_rect
	_hitbox.add_child(hb_col)
	add_child(_hitbox)
	_hitbox.hit_landed.connect(_on_hit_landed)
	_hitbox.activate(_attack_data)

	# Allow heroes to smash the bottle out of the air
	_hurtbox = Hurtbox.new()
	_hurtbox.team = &"enemy"
	_hurtbox.collision_layer = 64
	_hurtbox.collision_mask = 0
	_hurtbox.owner_node = self
	_hurtbox.body_height = 140.0
	var hu_col := CollisionShape2D.new()
	var hu_rect := RectangleShape2D.new()
	hu_rect.size = Vector2(44.0, 44.0)
	hu_col.shape = hu_rect
	_hurtbox.add_child(hu_col)
	add_child(_hurtbox)
	_hurtbox.hit_received.connect(_on_smashed_midair)

	_bottle_pivot.queue_redraw()


func _draw_bottle() -> void:
	if _bottle_pivot == null:
		return
	# Crisp 1991 CPS-1 green glass bottle
	_bottle_pivot.draw_rect(Rect2(-9, -15, 18, 22), Color(0.08, 0.14, 0.08, 1.0))
	_bottle_pivot.draw_rect(Rect2(-7, -13, 14, 18), Color(0.18, 0.56, 0.24, 1.0))
	_bottle_pivot.draw_rect(Rect2(-5, -9, 10, 10), Color(0.84, 0.76, 0.54, 1.0))
	_bottle_pivot.draw_rect(Rect2(-4, -22, 8, 9), Color(0.18, 0.56, 0.24, 1.0))
	_bottle_pivot.draw_rect(Rect2(-5, -24, 10, 3), Color(0.55, 0.32, 0.16, 1.0))


func _on_hit_landed(_target: Node2D, _data: AttackData) -> void:
	_shatter()


func _on_smashed_midair(_atk_hb: Hitbox, _data: AttackData) -> void:
	_shatter()


func _physics_process(delta: float) -> void:
	if _shattered:
		return
	global_position = (global_position + _ground_vel * delta)
	global_position.y = clampf(global_position.y, 600.0, 1008.0)
	z_height += _z_vel * delta
	_z_vel -= GRAVITY * delta
	_spin += delta * 11.0
	if _bottle_pivot != null:
		_bottle_pivot.position = Vector2(0.0, -roundf(maxf(0.0, z_height)))
		_bottle_pivot.rotation = _spin
	if z_height <= 0.0:
		z_height = 0.0
		_shatter()


func _shatter() -> void:
	if _shattered:
		return
	_shattered = true
	GameAudio.play_sfx(&"enemy_bottle_smash", 0.0, 0.06, 80)
	if _hitbox != null:
		_hitbox.deactivate()
	if _hurtbox != null:
		_hurtbox.invulnerable = true
	if get_parent() != null and is_inside_tree():
		var spark: Node2D = HIT_SPARK_SCRIPT.spawn(get_parent(), global_position + Vector2(0.0, -roundf(z_height)), false)
		if spark != null:
			spark.modulate = Color(0.55, 1.0, 0.45, 1.0)
	queue_free()
