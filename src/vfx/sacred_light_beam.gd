class_name SacredLightBeamVFX
extends Node2D

## Full-length flickering Capcom CPS-1 golden-white light beam spawned on Ñat's attack_hold (Frame 4).

const LIFETIME: float = 0.24
const HITBOX_ACTIVE_TIME: float = 0.20
const BEAM_LENGTH: float = 780.0

var _dir: int = 1
var _elapsed: float = 0.0

static var _spark_tex: ImageTexture = null

@onready var visual: Node2D = $AdditiveVisual
@onready var beam_sprite: Sprite2D = $AdditiveVisual/BeamSprite
@onready var beam_particles: CPUParticles2D = $AdditiveVisual/BeamSparks
@onready var hitbox: Hitbox = $Hitbox


static func _get_spark_texture() -> ImageTexture:
	if _spark_tex == null:
		var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 42
	if beam_particles != null:
		beam_particles.texture = _get_spark_texture()
		beam_particles.emitting = true


func setup(caster: FighterBase, dir: int, data: AttackData, hit_cb: Callable = Callable()) -> void:
	_dir = 1 if dir >= 0 else -1
	if visual != null:
		visual.scale.x = float(_dir)
	if hitbox != null:
		hitbox.owner_fighter = caster
		hitbox.position.x = 390.0 * float(_dir)
		if caster != null:
			hitbox.position.y = caster.global_position.y - global_position.y
		if hit_cb.is_valid() and not hitbox.hit_landed.is_connected(hit_cb):
			hitbox.hit_landed.connect(hit_cb)
		if data != null:
			hitbox.activate(data)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= HITBOX_ACTIVE_TIME and hitbox != null and hitbox.active:
		hitbox.deactivate()
	if _elapsed >= LIFETIME:
		queue_free()
		return
	if beam_sprite != null:
		var t: float = clampf(_elapsed / LIFETIME, 0.0, 1.0)
		var flicker: bool = int(_elapsed * 30.0) % 2 == 0
		beam_sprite.scale.y = (2.45 if flicker else 1.95) * lerpf(1.0, 0.55, t)
		beam_sprite.modulate.a = 1.0 - (t * t)
	if visual != null:
		visual.queue_redraw()
