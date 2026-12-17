class_name FighterBase
extends CharacterBody2D
const GameAudio: GDScript = preload("res://src/autoload/audio_manager.gd")

## Base 2.5D belt-scroller actor on the ground plane (X/Z) with simulated jump height (z_height).

const HIT_FLASH_SHADER: Shader = preload("res://src/core/hit_flash.gdshader")
const WEAPON_SMEAR_SCRIPT: GDScript = preload("res://src/core/weapon_smear.gd")
const GROUND_DUST_SCRIPT: GDScript = preload("res://src/core/ground_dust.gd")
const _FLASH_EXCLUDED_NODES: Array[String] = [
	"HpBarBg",
	"OverchargeAura",
	"DuoRuneCircle",
	"AuraRect",
	"AttackVisual",
	"SpecialRing",
	"BeamVisual",
	"NovaRing",
	"WeaponSmear",
]

@export var move_speed_x: float = 440.0
@export var z_speed_ratio: float = 0.65
@export var jump_velocity: float = 1000.0
@export var gravity: float = 2880.0
@export var walkbox_min_x: float = 64.0
@export var walkbox_max_x: float = 1856.0
@export var walkbox_min_y: float = 600.0
@export var walkbox_max_y: float = 1008.0
@export var use_procedural_weapon_smear: bool = true

var z_height: float = 0.0
var z_velocity: float = 0.0
var facing: int = 1
var hitstop_timer: float = 0.0
var hitstun_timer: float = 0.0
var knockdown_timer: float = 0.0
var invuln_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var is_knocked_down: bool = false
var _flash_frames: int = 0
var _hit_flash_material: ShaderMaterial = null
var weapon_smear: Node2D = null

@onready var visual_pivot: Node2D = $VisualPivot
@onready var ground_shadow: Node2D = $GroundShadow
@onready var ground_hitboxes: Node2D = get_node_or_null("GroundHitboxes") as Node2D
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	if hurtbox != null and hurtbox.owner_node == null:
		hurtbox.owner_node = self
	_setup_hit_flash_material()
	_setup_weapon_smear()
	_sync_visuals_to_z_height()


func _setup_hit_flash_material() -> void:
	if visual_pivot == null or HIT_FLASH_SHADER == null:
		return
	_hit_flash_material = ShaderMaterial.new()
	_hit_flash_material.shader = HIT_FLASH_SHADER
	_hit_flash_material.set_shader_parameter("flash_amount", 0.0)
	_hit_flash_material.set_shader_parameter("flash_color", Color.WHITE)
	for child: Node in visual_pivot.get_children():
		if child.name in _FLASH_EXCLUDED_NODES:
			continue
		if child is Sprite2D or child is ColorRect:
			var item: CanvasItem = child as CanvasItem
			if item.material == null:
				item.material = _hit_flash_material


func _setup_weapon_smear() -> void:
	if visual_pivot == null:
		return
	var existing: Node2D = visual_pivot.get_node_or_null("WeaponSmear") as Node2D
	if existing != null:
		weapon_smear = existing
	else:
		weapon_smear = WEAPON_SMEAR_SCRIPT.new() as Node2D
		weapon_smear.name = "WeaponSmear"
		visual_pivot.add_child(weapon_smear)


func is_grounded() -> bool:
	return z_height <= 0.0 and z_velocity <= 0.0


func jump(custom_vel: float = -1.0) -> bool:
	if not is_grounded():
		return false
	z_velocity = custom_vel if custom_vel > 0.0 else jump_velocity
	if is_in_group("players"):
		GameAudio.play_sfx(&"jump_whoosh", -2.0, 0.05)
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
			spawn_ground_dust(is_knocked_down)
			on_landed()
	_sync_visuals_to_z_height()


func _sync_visuals_to_z_height() -> void:
	if visual_pivot != null:
		visual_pivot.position.y = -roundf(z_height)
	if ground_shadow != null:
		ground_shadow.position = Vector2.ZERO
		var shadow_scale: float = clampf(1.0 - (z_height / 720.0), 0.55, 1.0)
		ground_shadow.scale = Vector2(shadow_scale, shadow_scale)


func on_landed() -> void:
	if is_in_group("players"):
		GameAudio.play_sfx(&"land_thud", -3.0, 0.06)


func clamp_to_walkbox() -> void:
	position.x = clampf(position.x, walkbox_min_x, walkbox_max_x)
	position.y = clampf(position.y, walkbox_min_y, walkbox_max_y)


func trigger_hit_flash(frames: int = 3) -> void:
	_flash_frames = maxi(_flash_frames, frames)
	if _hit_flash_material != null:
		_hit_flash_material.set_shader_parameter("flash_amount", 1.0)


func trigger_weapon_smear(data: AttackData) -> void:
	if not use_procedural_weapon_smear or weapon_smear == null or data == null:
		return
	if data.attack_name in [&"special_35", &"sanctuary_nova", &"solo_ultimate", &"fashionably_late"]:
		return
	var is_enemy: bool = hurtbox != null and hurtbox.team == &"enemy"
	var tint: Color = Color(0.8, 0.96, 1.0, 0.9)
	var radius: float = 78.0
	var offset: Vector2 = Vector2(46.0, -108.0)
	if is_enemy:
		tint = Color(1.0, 0.48, 0.28, 0.9)
		radius = 62.0
		offset = Vector2(38.0, -96.0)
	elif data.is_guard_break or data.causes_knockdown:
		tint = Color(1.0, 0.9, 0.3, 0.95)
		radius = 96.0
		offset = Vector2(52.0, -108.0)
	var sweep_down: bool = data.attack_name != &"combo_2" and data.attack_name != &"golden_sweep"
	weapon_smear.call("play_smear", tint, radius, 0.12, offset, sweep_down)


func spawn_ground_dust(heavy: bool = false) -> void:
	if get_parent() != null and is_inside_tree():
		GROUND_DUST_SCRIPT.spawn(get_parent(), global_position, heavy)


func tick_common_timers(delta: float) -> bool:
	if _flash_frames > 0:
		_flash_frames -= 1
		if _flash_frames <= 0 and _hit_flash_material != null:
			_hit_flash_material.set_shader_parameter("flash_amount", 0.0)

	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)

	if hurtbox != null:
		hurtbox.invulnerable = invuln_timer > 0.0 or is_knocked_down

	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - delta)
		return true

	return false
