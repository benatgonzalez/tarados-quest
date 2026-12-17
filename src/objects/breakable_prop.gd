class_name BreakableProp
extends Node2D
const GameAudio: GDScript = preload("res://src/autoload/audio_manager.gd")

## Reusable destructible tavern prop with intact/shattered sprites, debris burst, and arc-bounce ItemData/Relic drops.

const PICKUP_SCENE: PackedScene = preload("res://src/items/item_pickup.tscn")
const RELIC_SCENE: PackedScene = preload("res://src/items/relic_pickup.tscn")

@export var prop_name: String = "Barrel"
@export var intact_texture: Texture2D
@export var shattered_texture: Texture2D
@export var sprite_scale: Vector2 = Vector2(2.4, 2.4)
@export var drop_items: Array[ItemData] = []
@export var drop_relic: bool = false
@export var shatter_fade_delay: float = 2.2

var _flash_timer: float = 0.0
var _broken: bool = false
var _fade_started: bool = false
var _fade_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

static var _splinter_tex: ImageTexture = null

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual_pivot: Node2D = $VisualPivot
@onready var sprite: Sprite2D = $VisualPivot/Sprite2D
@onready var ground_shadow: Polygon2D = $GroundShadow


static func _get_splinter_texture() -> ImageTexture:
	if _splinter_tex == null:
		var img: Image = Image.create(6, 6, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_splinter_tex = ImageTexture.create_from_image(img)
	return _splinter_tex


func _ready() -> void:
	_rng.randomize()
	if hurtbox != null:
		hurtbox.owner_node = self
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if health != null:
		health.died.connect(_on_health_died)
	_apply_sprite_texture(intact_texture)


func _apply_sprite_texture(tex: Texture2D) -> void:
	if sprite == null or tex == null:
		return
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.scale = sprite_scale
	sprite.offset = Vector2(-float(tex.get_width()) * 0.5, -float(tex.get_height()))


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if visual_pivot != null:
			visual_pivot.position.x = roundf(sin(_flash_timer * 90.0) * 8.0)
			if _flash_timer <= 0.0:
				visual_pivot.modulate = Color.WHITE
				visual_pivot.position.x = 0.0

	if _broken and shatter_fade_delay >= 0.0:
		_fade_timer += delta
		if not _fade_started and _fade_timer >= shatter_fade_delay:
			_fade_started = true
		if _fade_started:
			var t: float = clampf((_fade_timer - shatter_fade_delay) / 0.6, 0.0, 1.0)
			modulate.a = 1.0 - t
			if t >= 1.0:
				queue_free()


func _on_hurtbox_hit_received(_attacker_hitbox: Hitbox, data: AttackData) -> void:
	if _broken and shatter_fade_delay >= 0.0:
		return
	_flash_timer = 0.14
	GameAudio.play_sfx(&"prop_wood_hit", -1.5, 0.08, 60)
	if visual_pivot != null:
		visual_pivot.modulate = Color(2.2, 2.2, 2.2, 1.0)
	_spawn_debris(8, false)
	if health != null:
		health.take_damage(data.damage)


func _on_health_died() -> void:
	if _broken and shatter_fade_delay >= 0.0:
		return
	_broken = true
	_fade_timer = 0.0

	if hurtbox != null:
		hurtbox.invulnerable = true
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
		var col: CollisionShape2D = hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col != null:
			col.set_deferred("disabled", true)

	if shattered_texture != null:
		_apply_sprite_texture(shattered_texture)
	if ground_shadow != null:
		ground_shadow.color.a = 0.28

	HitstopManager.add_shake(0.14)
	GameAudio.play_sfx(&"prop_wood_shatter", 0.5, 0.06, 90)
	_spawn_debris(18, true)
	_spawn_drops()


func _spawn_debris(count: int, heavy: bool) -> void:
	var parent_node: Node = get_parent()
	if parent_node == null or not is_inside_tree():
		return
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	particles.texture = _get_splinter_texture()
	particles.global_position = global_position + Vector2(0.0, -36.0)
	particles.z_index = 40
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = count
	particles.lifetime = 0.48 if heavy else 0.32
	particles.direction = Vector2.UP
	particles.spread = 85.0
	particles.initial_velocity_min = 240.0 if heavy else 160.0
	particles.initial_velocity_max = 560.0 if heavy else 360.0
	particles.gravity = Vector2(0.0, 1400.0)
	particles.scale_amount_min = 1.2
	particles.scale_amount_max = 2.4 if heavy else 1.8

	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	ramp.colors = PackedColorArray([
		Color(0.82, 0.56, 0.28, 1.0),
		Color(0.48, 0.28, 0.14, 1.0),
		Color(0.28, 0.16, 0.08, 0.0),
	])
	particles.color_ramp = ramp
	parent_node.add_child(particles)
	particles.emitting = true

	var cleanup: SceneTreeTimer = get_tree().create_timer(0.65)
	cleanup.timeout.connect(func() -> void:
		if is_instance_valid(particles):
			particles.queue_free()
	)


func _spawn_drops() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	if drop_relic and RELIC_SCENE != null:
		var relic: RelicPickup = RELIC_SCENE.instantiate() as RelicPickup
		if relic != null:
			relic.position = position + Vector2(0.0, 8.0)
			parent_node.call_deferred("add_child", relic)

	if PICKUP_SCENE != null:
		for item: ItemData in drop_items:
			if item == null:
				continue
			var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
			if pickup != null:
				pickup.item_data = item
				pickup.position = position
				parent_node.call_deferred("add_child", pickup)
				var h_vel: Vector2 = Vector2(
					_rng.randf_range(-210.0, 210.0),
					_rng.randf_range(-46.0, 46.0)
				)
				if absf(h_vel.x) < 60.0:
					h_vel.x = 95.0 if _rng.randf() >= 0.5 else -95.0
				pickup.pop_up(_rng.randf_range(500.0, 640.0), h_vel)
