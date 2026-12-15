class_name HitSpark
extends Node2D

## Capcom CPS-1 bright arcade starburst and pixel spark particle burst on impact.

var _is_heavy: bool = false
var _elapsed: float = 0.0
var _flash_duration: float = 4.0 / 60.0
var _life_timer: float = 0.36
var _particles: CPUParticles2D = null

static var _pixel_tex: ImageTexture = null


static func _get_pixel_texture() -> ImageTexture:
	if _pixel_tex == null:
		var img: Image = Image.create(9, 9, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_pixel_tex = ImageTexture.create_from_image(img)
	return _pixel_tex


static func spawn(parent: Node, world_pos: Vector2, is_heavy: bool = false) -> HitSpark:
	var spark: HitSpark = HitSpark.new()
	spark._is_heavy = is_heavy
	spark.global_position = world_pos.round()
	if parent != null:
		parent.add_child(spark)
	return spark


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 50

	_particles = CPUParticles2D.new()
	_particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_particles.texture = _get_pixel_texture()
	_particles.one_shot = true
	_particles.explosiveness = 1.0
	_particles.lifetime = 0.24 if _is_heavy else 0.18
	_particles.amount = 14 if _is_heavy else 10
	_particles.spread = 180.0
	_particles.direction = Vector2.UP
	_particles.initial_velocity_min = 360.0 if _is_heavy else 280.0
	_particles.initial_velocity_max = 740.0 if _is_heavy else 540.0
	_particles.gravity = Vector2(0.0, 1040.0)
	_particles.scale_amount_min = 1.0
	_particles.scale_amount_max = 1.8 if _is_heavy else 1.4

	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	if _is_heavy:
		ramp.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 1.0),
			Color(1.0, 0.86, 0.2, 1.0),
			Color(1.0, 0.32, 0.08, 0.0),
		])
	else:
		ramp.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 1.0),
			Color(1.0, 0.94, 0.42, 1.0),
			Color(1.0, 0.55, 0.15, 0.0),
		])
	_particles.color_ramp = ramp
	add_child(_particles)
	_particles.emitting = true
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed <= _flash_duration + delta:
		queue_redraw()
	_life_timer -= delta
	if _life_timer <= 0.0:
		queue_free()


func _draw() -> void:
	if _elapsed > _flash_duration:
		return
	var t: float = clampf(_elapsed / _flash_duration, 0.0, 1.0)
	var outer_r: float = (96.0 if _is_heavy else 68.0) * lerpf(0.65, 1.25, t)
	var inner_r: float = (32.0 if _is_heavy else 22.0) * lerpf(1.0, 0.45, t)
	var star_pts: PackedVector2Array = _build_starburst(8, outer_r, inner_r)
	var outer_col: Color = Color(1.0, 0.72, 0.15, 1.0) if _is_heavy else Color(1.0, 0.9, 0.35, 1.0)
	draw_colored_polygon(star_pts, outer_col)

	var core_pts: PackedVector2Array = _build_starburst(8, outer_r * 0.62, inner_r * 0.65)
	draw_colored_polygon(core_pts, Color.WHITE)


func _build_starburst(points: int, outer_r: float, inner_r: float) -> PackedVector2Array:
	var verts: PackedVector2Array = PackedVector2Array()
	var total: int = points * 2
	for i in range(total):
		var r: float = outer_r if (i % 2 == 0) else inner_r
		var ang: float = (TAU * float(i)) / float(total)
		verts.append(Vector2(cos(ang) * r, sin(ang) * r).round())
	return verts
