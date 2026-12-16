class_name MoltenIngotProjectile
extends Node2D

## Telegraphed falling molten cast-iron foundry ingot summoned by Victor Chavarri during Phase 2.

const INGOT_TEXTURE: Texture2D = preload("res://assets/sprites/vfx/molten_ingot.png")
const HIT_SPARK_SCRIPT: GDScript = preload("res://src/core/hit_spark.gd")
const GROUND_DUST_SCRIPT: GDScript = preload("res://src/core/ground_dust.gd")

const GRAVITY: float = 1900.0
const START_Z: float = 680.0

var z_height: float = START_Z
var _z_vel: float = 0.0
var _impacted: bool = false
var _fade_timer: float = 0.28
var _hitbox_active_timer: float = 0.0
var _sprite: Sprite2D = null
var _shadow: Polygon2D = null
var _telegraph: Node2D = null
var _hitbox: Hitbox = null
var _attack_data: AttackData = null
var _pulse_time: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 42


func setup(caster: FighterBase, target_ground: Vector2, damage: int = 24) -> void:
	global_position = target_ground
	z_height = START_Z
	_z_vel = -120.0

	_telegraph = Node2D.new()
	_telegraph.draw.connect(_draw_telegraph)
	add_child(_telegraph)

	_shadow = Polygon2D.new()
	_shadow.color = Color(0.07, 0.055, 0.11, 0.45)
	_shadow.polygon = PackedVector2Array([-24, -7, 24, -7, 30, 0, 24, 7, -24, 7, -30, 0])
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = INGOT_TEXTURE
	_sprite.scale = Vector2(1.9, 1.9)
	_sprite.position = Vector2(0.0, -z_height)
	add_child(_sprite)

	_attack_data = AttackData.new()
	_attack_data.attack_name = &"molten_ingot"
	_attack_data.damage = damage
	_attack_data.knockback = Vector2(220.0, 260.0)
	_attack_data.causes_knockdown = true
	_attack_data.hitstun = 0.30
	_attack_data.hitstop_frames = 4
	_attack_data.z_tolerance = 58.0
	_attack_data.z_height_min = 0.0
	_attack_data.z_height_max = 128.0

	_hitbox = Hitbox.new()
	_hitbox.team = &"enemy"
	_hitbox.collision_layer = 32
	_hitbox.collision_mask = 16
	_hitbox.owner_fighter = caster
	var hb_col := CollisionShape2D.new()
	var hb_rect := RectangleShape2D.new()
	hb_rect.size = Vector2(88.0, 68.0)
	hb_col.shape = hb_rect
	_hitbox.add_child(hb_col)
	add_child(_hitbox)


func _draw_telegraph() -> void:
	if _telegraph == null or _impacted:
		return
	var progress: float = clampf(1.0 - (z_height / START_Z), 0.1, 1.0)
	var pulse: float = 0.55 + 0.45 * sin(_pulse_time * 18.0)
	var radius_x: float = 46.0 * (1.25 - 0.30 * progress)
	var radius_y: float = 20.0 * (1.25 - 0.30 * progress)
	var pts := PackedVector2Array()
	for i in range(17):
		var a: float = (float(i) / 16.0) * TAU
		pts.append(Vector2(cos(a) * radius_x, sin(a) * radius_y))
	_telegraph.draw_polyline(pts, Color(1.0, 0.45 + 0.4 * pulse, 0.12, 0.9), 3.0)


func _physics_process(delta: float) -> void:
	_pulse_time += delta
	if not _impacted:
		_z_vel -= GRAVITY * delta
		z_height = maxf(0.0, z_height + _z_vel * delta)
		if _sprite != null:
			_sprite.position = Vector2(0.0, -roundf(z_height))
		if _shadow != null:
			var sc: float = clampf(1.2 - z_height / START_Z, 0.35, 1.05)
			_shadow.scale = Vector2(sc, sc)
		if _telegraph != null:
			_telegraph.queue_redraw()
		if z_height <= 0.0:
			_trigger_impact()
		return

	if _hitbox_active_timer > 0.0:
		_hitbox_active_timer -= delta
		if _hitbox_active_timer <= 0.0 and _hitbox != null:
			_hitbox.deactivate()

	_fade_timer -= delta
	modulate.a = clampf(_fade_timer / 0.28, 0.0, 1.0)
	if _fade_timer <= 0.0:
		queue_free()


func _trigger_impact() -> void:
	_impacted = true
	if _telegraph != null:
		_telegraph.visible = false
	if _hitbox != null:
		_hitbox.activate(_attack_data)
		_hitbox_active_timer = 0.10
	HitstopManager.add_shake(0.28)
	if get_parent() != null:
		GROUND_DUST_SCRIPT.spawn(get_parent(), global_position, true)
		HIT_SPARK_SCRIPT.spawn(get_parent(), global_position + Vector2(0.0, -24.0), Color(1.0, 0.72, 0.22, 1.0), 1.45)
