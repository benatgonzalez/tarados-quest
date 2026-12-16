class_name OskoDarkBoltVFX
extends Node2D

## Capcom CPS-1 dark-amethyst & neon-candy magic bolt / mortar projectile for Osko.
## Supports &"shadow_orb" (Attack 3), &"candy_mortar" (Hold Attack AoE), and &"aerial_drop".

const ORB_SPEED: float = 960.0
const MORTAR_SPEED: Vector2 = Vector2(720.0, -340.0)
const MORTAR_GRAVITY: float = 1650.0
const AERIAL_SPEED: Vector2 = Vector2(720.0, 540.0)

var variant: StringName = &"shadow_orb"
var _dir: int = 1
var _elapsed: float = 0.0
var _lifetime: float = 0.44
var _vel: Vector2 = Vector2.ZERO
var _anchor_pos: Vector2 = Vector2.ZERO
var _detonated: bool = false
var _second_burst_done: bool = false
var _ground_y: float = 0.0
var _caster: FighterBase = null
var _attack_data: AttackData = null
var _hit_cb: Callable = Callable()

static var _spark_tex: ImageTexture = null

@onready var visual: Node2D = $AdditiveVisual
@onready var particles: CPUParticles2D = $AdditiveVisual/TrailParticles
@onready var hitbox: Hitbox = $Hitbox


static func _get_spark_texture() -> ImageTexture:
	if _spark_tex == null:
		var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 41
	if particles != null:
		particles.texture = _get_spark_texture()
		particles.emitting = true


func setup(
	caster: FighterBase,
	dir: int,
	data: AttackData,
	hit_cb: Callable = Callable(),
	bolt_variant: StringName = &"shadow_orb"
) -> void:
	_caster = caster
	_dir = 1 if dir >= 0 else -1
	_attack_data = data
	_hit_cb = hit_cb
	variant = bolt_variant
	_anchor_pos = global_position
	_ground_y = caster.global_position.y if caster != null else global_position.y

	match variant:
		&"candy_mortar":
			_vel = Vector2(MORTAR_SPEED.x * float(_dir), MORTAR_SPEED.y)
			_lifetime = 0.62
		&"aerial_drop":
			_vel = Vector2(AERIAL_SPEED.x * float(_dir), AERIAL_SPEED.y)
			_lifetime = 0.40
		_:
			_vel = Vector2(ORB_SPEED * float(_dir), 0.0)
			_lifetime = 0.44

	if visual != null:
		visual.scale.x = float(_dir)
		visual.set("variant", variant)
	if hitbox != null:
		hitbox.owner_fighter = caster
		if caster != null:
			hitbox.position.y = caster.global_position.y - global_position.y
		if hit_cb.is_valid() and not hitbox.hit_landed.is_connected(hit_cb):
			hitbox.hit_landed.connect(hit_cb)
		if not hitbox.hit_landed.is_connected(_on_bolt_hit_landed):
			hitbox.hit_landed.connect(_on_bolt_hit_landed)
		if data != null:
			hitbox.activate(data)


func _on_bolt_hit_landed(_target: Node2D, _data: AttackData) -> void:
	if variant == &"candy_mortar":
		if not _detonated:
			_trigger_mortar_detonation()
		return
	if hitbox != null:
		hitbox.deactivate()
	if get_parent() != null:
		HitSpark.spawn(get_parent(), global_position, true)
	queue_free()


func _trigger_mortar_detonation() -> void:
	_detonated = true
	_vel = Vector2.ZERO
	_elapsed = minf(_elapsed, _lifetime - 0.24)
	if visual != null:
		visual.set("detonated", true)
		visual.set("burst_elapsed", 0.0)
	if hitbox != null:
		var shape_node: CollisionShape2D = hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node != null and shape_node.shape is RectangleShape2D:
			var rect: RectangleShape2D = (shape_node.shape as RectangleShape2D).duplicate() as RectangleShape2D
			rect.size = Vector2(220.0, 148.0)
			shape_node.shape = rect
	HitstopManager.add_shake(0.24)
	if get_parent() != null:
		HitSpark.spawn(get_parent(), global_position, true)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if variant == &"candy_mortar" and not _detonated:
		_vel.y += MORTAR_GRAVITY * delta
		_anchor_pos += _vel * delta
		global_position = _anchor_pos.round()
		if global_position.y >= _ground_y - 36.0 or _elapsed >= 0.34:
			_trigger_mortar_detonation()
	elif not _detonated:
		_anchor_pos += _vel * delta
		global_position = _anchor_pos.round()
	else:
		# Double-burst AoE re-arm on wrapped candy mortar
		if not _second_burst_done and _elapsed >= _lifetime - 0.12:
			_second_burst_done = true
			if hitbox != null and _attack_data != null:
				var follow_data: AttackData = _attack_data.duplicate() as AttackData
				follow_data.damage = maxi(8, roundi(float(_attack_data.damage) * 0.35))
				hitbox.deactivate()
				hitbox.activate(follow_data)
			if get_parent() != null:
				HitSpark.spawn(get_parent(), global_position + Vector2(float(_dir) * 28.0, -24.0), true)

	if hitbox != null and _caster != null:
		hitbox.position.y = _caster.global_position.y - global_position.y

	if _elapsed >= _lifetime:
		if hitbox != null:
			hitbox.deactivate()
		queue_free()
		return

	if visual != null:
		visual.set("elapsed", _elapsed)
		if _detonated:
			var prev_b: float = float(visual.get("burst_elapsed"))
			visual.set("burst_elapsed", prev_b + delta)
		visual.queue_redraw()
