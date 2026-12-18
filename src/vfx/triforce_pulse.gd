class_name TriforcePulseVFX
extends Node2D

## Traveling Capcom CPS-1 golden crescent shockwave spawned on Ñat's attack_3 (Frame 2).

const SPEED: float = 920.0
const LIFETIME: float = 0.34

var _dir: int = 1
var _elapsed: float = 0.0
var _anchor_pos: Vector2 = Vector2.ZERO

static var _spark_tex: ImageTexture = null

@onready var visual: Node2D = $AdditiveVisual
@onready var crescent_sprite: Sprite2D = $AdditiveVisual/CrescentSprite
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
	z_index = 40
	if particles != null:
		particles.texture = _get_spark_texture()
		particles.emitting = true


func setup(caster: FighterBase, dir: int, data: AttackData, hit_cb: Callable = Callable()) -> void:
	_dir = 1 if dir >= 0 else -1
	_anchor_pos = global_position
	if visual != null:
		visual.scale.x = float(_dir)
	if hitbox != null:
		hitbox.owner_fighter = caster
		if caster != null:
			hitbox.position.y = caster.global_position.y - global_position.y
		if hit_cb.is_valid() and not hitbox.hit_landed.is_connected(hit_cb):
			hitbox.hit_landed.connect(hit_cb)
		if data != null:
			hitbox.activate(data)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_anchor_pos.x += float(_dir) * SPEED * delta
	global_position = _anchor_pos.round()
	if _elapsed >= LIFETIME:
		if hitbox != null:
			hitbox.deactivate()
		queue_free()
		return
	if crescent_sprite != null:
		var t: float = clampf(_elapsed / LIFETIME, 0.0, 1.0)
		crescent_sprite.frame = clampi(int(floor(t * 9.0)), 0, 8)
	if visual != null:
		visual.queue_redraw()
