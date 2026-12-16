class_name ThrowingKnifeProjectile
extends Node2D

## Crisp pixel-art throwing knife launched by Ari's Fan of Knives (Hold Attack).

const SPEED: float = 1180.0
const LIFETIME: float = 0.55

var _vel: Vector2 = Vector2(SPEED, 0.0)
var _elapsed: float = 0.0
var _hit_done: bool = false

var hitbox: Hitbox = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 38


func setup(caster: FighterBase, dir: int, angle_deg: float, data: AttackData, hit_cb: Callable = Callable()) -> void:
	var dir_sign: float = 1.0 if dir >= 0 else -1.0
	var rad: float = deg_to_rad(angle_deg)
	_vel = Vector2(cos(rad) * dir_sign, sin(rad)) * SPEED
	rotation = sin(rad) * dir_sign * 0.65
	scale.x = dir_sign

	hitbox = Hitbox.new()
	hitbox.name = "KnifeHitbox"
	hitbox.team = &"player"
	hitbox.collision_layer = 8
	hitbox.collision_mask = 192
	hitbox.owner_fighter = caster
	var shape_node := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44.0, 22.0)
	shape_node.shape = rect
	hitbox.add_child(shape_node)
	add_child(hitbox)

	if hit_cb.is_valid() and not hitbox.hit_landed.is_connected(hit_cb):
		hitbox.hit_landed.connect(hit_cb)
	hitbox.hit_landed.connect(_on_knife_hit_landed)
	if data != null:
		hitbox.activate(data)
	queue_redraw()


func _on_knife_hit_landed(_target: Node2D, _data: AttackData) -> void:
	_hit_done = true
	if hitbox != null:
		hitbox.deactivate()
	queue_free()


func _physics_process(delta: float) -> void:
	if _hit_done:
		return
	_elapsed += delta
	global_position = (global_position + _vel * delta).round()
	if _elapsed >= LIFETIME:
		if hitbox != null:
			hitbox.deactivate()
		queue_free()


func _draw() -> void:
	# 1991 CPS-1 crisp steel throwing knife silhouette with bright silver tip & crimson wrap
	draw_rect(Rect2(-16, -3, 10, 6), Color(0.14, 0.12, 0.16, 1.0))
	draw_rect(Rect2(-14, -2, 8, 4), Color(0.75, 0.16, 0.2, 1.0))
	draw_rect(Rect2(-6, -4, 18, 8), Color(0.12, 0.14, 0.2, 1.0))
	draw_rect(Rect2(-4, -3, 14, 6), Color(0.68, 0.76, 0.86, 1.0))
	draw_rect(Rect2(2, -2, 14, 4), Color(0.95, 0.98, 1.0, 1.0))
	draw_rect(Rect2(14, -1, 6, 2), Color(1.0, 1.0, 1.0, 1.0))
