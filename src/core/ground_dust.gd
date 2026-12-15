class_name GroundDust
extends Node2D

## Ground-plane landing and knockdown dust puff particles (OpenGL 3 Compatibility-safe).

var _heavy: bool = false
var _life_timer: float = 0.45
var _particles: CPUParticles2D = null

static var _puff_tex: ImageTexture = null


static func _get_puff_texture() -> ImageTexture:
	if _puff_tex == null:
		var img: Image = Image.create(12, 12, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


static func spawn(parent: Node, world_pos: Vector2, heavy: bool = false) -> GroundDust:
	var dust: GroundDust = GroundDust.new()
	dust._heavy = heavy
	dust.global_position = world_pos.round()
	if parent != null:
		parent.add_child(dust)
	return dust


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 5

	_particles = CPUParticles2D.new()
	_particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_particles.texture = _get_puff_texture()
	_particles.one_shot = true
	_particles.explosiveness = 0.95
	_particles.lifetime = 0.34 if _heavy else 0.24
	_particles.amount = 12 if _heavy else 7
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles.emission_rect_extents = Vector2(64.0 if _heavy else 36.0, 8.0)
	_particles.direction = Vector2(0.0, -1.0)
	_particles.spread = 75.0
	_particles.initial_velocity_min = 96.0 if _heavy else 64.0
	_particles.initial_velocity_max = 248.0 if _heavy else 152.0
	_particles.gravity = Vector2(0.0, -72.0)
	_particles.damping_min = 180.0
	_particles.damping_max = 280.0
	_particles.scale_amount_min = 1.0
	_particles.scale_amount_max = 2.0 if _heavy else 1.4

	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([
		Color(0.92, 0.88, 0.78, 0.85),
		Color(0.76, 0.7, 0.6, 0.55),
		Color(0.55, 0.5, 0.44, 0.0),
	])
	_particles.color_ramp = ramp
	add_child(_particles)
	_particles.emitting = true


func _process(delta: float) -> void:
	_life_timer -= delta
	if _life_timer <= 0.0:
		queue_free()
