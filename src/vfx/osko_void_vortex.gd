class_name OskoVoidVortexVFX
extends Node2D

## Capcom CPS-1 swirling void vortex / Color Bomb / Abyssal Eclipse VFX for Osko's Special & Ultimate.

var variant: StringName = &"void_vortex"
var _dir: int = 1
var _elapsed: float = 0.0
var _lifetime: float = 0.42
var _hit_active_time: float = 0.24

static var _spark_tex: ImageTexture = null

@onready var visual: Node2D = $AdditiveVisual
@onready var particles: CPUParticles2D = $AdditiveVisual/VortexParticles
@onready var hitbox: Hitbox = $Hitbox


static func _get_spark_texture() -> ImageTexture:
	if _spark_tex == null:
		var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 39
	if particles != null:
		particles.texture = _get_spark_texture()
		particles.emitting = true


func setup(
	caster: FighterBase,
	dir: int,
	data: AttackData,
	hit_cb: Callable = Callable(),
	vortex_variant: StringName = &"void_vortex"
) -> void:
	_dir = 1 if dir >= 0 else -1
	variant = vortex_variant
	_lifetime = 0.65 if variant == &"abyssal_eclipse" else 0.42
	_hit_active_time = 0.32 if variant == &"abyssal_eclipse" else 0.22
	if visual != null:
		visual.scale.x = float(_dir)
		visual.set("variant", variant)
		visual.set("lifetime", _lifetime)
	if particles != null and variant == &"abyssal_eclipse":
		particles.amount = 36
		particles.initial_velocity_max = 520.0
		particles.color = Color(0.68, 0.28, 1.0, 0.95)
	if hitbox != null:
		hitbox.owner_fighter = caster
		var shape_node: CollisionShape2D = hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node != null and shape_node.shape is RectangleShape2D:
			var rect: RectangleShape2D = (shape_node.shape as RectangleShape2D).duplicate() as RectangleShape2D
			rect.size = Vector2(1800.0, 720.0) if variant == &"abyssal_eclipse" else Vector2(440.0, 260.0)
			shape_node.shape = rect
		if hit_cb.is_valid() and not hitbox.hit_landed.is_connected(hit_cb):
			hitbox.hit_landed.connect(hit_cb)
		if data != null:
			hitbox.activate(data)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _hit_active_time and hitbox != null and hitbox.active:
		hitbox.deactivate()
	if _elapsed >= _lifetime:
		queue_free()
		return
	if visual != null:
		visual.set("elapsed", _elapsed)
		visual.queue_redraw()
