class_name ItemPickup
extends Area2D
const GameAudio := preload("res://src/autoload/audio_manager.gd")

## Walk-over food/drink pickup with soft white floor shadow, 2 px bob, and 8s blink / 10s despawn.

@export var item_data: ItemData
@export var enable_despawn: bool = true

const BLINK_START_TIME: float = 8.0
const DESPAWN_TIME: float = 10.0
const POP_GRAVITY: float = 2080.0

var z_height: float = 0.0
var z_velocity: float = 0.0
var _ground_vel: Vector2 = Vector2.ZERO
var _bounces_remaining: int = 0
var _age: float = 0.0
var _collected: bool = false

@onready var visual_pivot: Node2D = $VisualPivot
@onready var bag_rect: ColorRect = $VisualPivot/BagRect


func _ready() -> void:
	set_deferred("monitoring", true)
	set_deferred("monitorable", false)
	_apply_item_visuals()


func pop_up(initial_z_vel: float = 540.0, horizontal_vel: Vector2 = Vector2.ZERO) -> void:
	z_velocity = initial_z_vel
	z_height = 8.0
	_ground_vel = horizontal_vel
	_bounces_remaining = 2


func _apply_item_visuals() -> void:
	if bag_rect == null or item_data == null:
		return
	if item_data.icon != null and visual_pivot != null:
		bag_rect.visible = false
		var icon_sprite: Sprite2D = visual_pivot.get_node_or_null("IconSprite") as Sprite2D
		if icon_sprite == null:
			icon_sprite = Sprite2D.new()
			icon_sprite.name = "IconSprite"
			icon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon_sprite.position = Vector2(0.0, -26.0)
			visual_pivot.add_child(icon_sprite)
		var tex_w: float = maxf(16.0, float(item_data.icon.get_width()))
		var target_scale: float = clampf(68.0 / tex_w, 1.25, 3.5)
		icon_sprite.scale = Vector2(target_scale, target_scale)
		icon_sprite.texture = item_data.icon
	elif item_data.id == &"lays":
		bag_rect.color = Color(0.98, 0.85, 0.15, 1.0)
	elif item_data.id == &"coffee":
		bag_rect.color = Color(0.95, 0.92, 0.86, 1.0)
	elif item_data.id == &"nubes":
		bag_rect.color = Color(1.0, 0.72, 0.88, 1.0)
		var stripe: ColorRect = bag_rect.get_node_or_null("StripeRect") as ColorRect
		if stripe != null:
			stripe.color = Color(0.98, 0.96, 1.0, 1.0)


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_age += delta
	if z_height > 0.0 or z_velocity > 0.0:
		if _ground_vel != Vector2.ZERO:
			position += _ground_vel * delta
			var bounds := Vector2(780.0, 996.0)
			if get_tree() != null:
				var stage_node: Node = get_tree().get_first_node_in_group("walkable_stage")
				if stage_node != null and stage_node.has_method("get_walkbox_y_at"):
					bounds = stage_node.call("get_walkbox_y_at", position.x) as Vector2
			position.y = clampf(position.y, bounds.x, minf(bounds.y - 12.0, 996.0))
		z_height += z_velocity * delta
		z_velocity -= POP_GRAVITY * delta
		if z_height <= 0.0:
			if _bounces_remaining > 0 and absf(z_velocity) > 160.0:
				z_height = 1.0
				z_velocity = absf(z_velocity) * 0.42
				_ground_vel *= 0.55
				_bounces_remaining -= 1
			else:
				z_height = 0.0
				z_velocity = 0.0
				_ground_vel = Vector2.ZERO

	if visual_pivot != null:
		var bob_offset: float = roundf(sin(_age * 5.0) * 8.0) if z_height <= 0.0 else 0.0
		visual_pivot.position.y = -roundf(z_height) + bob_offset

	if enable_despawn:
		if _age >= DESPAWN_TIME:
			queue_free()
			return
		if _age >= BLINK_START_TIME and visual_pivot != null:
			visual_pivot.visible = int(_age * 12.0) % 2 == 0

	for body: Node2D in get_overlapping_bodies():
		if try_collect_by(body):
			return


func try_collect_by(body: Node2D) -> bool:
	if _collected or item_data == null:
		return false
	if not (body is FighterBase) or not body.has_method("collect_item"):
		return false
	var hero: FighterBase = body as FighterBase
	if absf(hero.global_position.y - global_position.y) > 64.0:
		return false
	if hero.z_height > 96.0:
		return false
	if item_data.gold_value > 0 or item_data.xp_value > 0:
		_collected = true
		if get_tree() != null:
			get_tree().call_group("stage_hud", "add_gold", item_data.gold_value)
		GameManager.record_player_gold(hero.player_index, item_data.gold_value)
		GameAudio.play_sfx(&"pickup_snack", 0.0, 0.04, 60)
		HeroFeedbackVfx.play_item_pickup(hero, item_data.display_name, ["+%d GOLD" % item_data.gold_value], Color(1.0, 0.88, 0.22, 1.0))
		queue_free()
		return true
	if hero.call("collect_item", item_data):
		_collected = true
		queue_free()
		return true
	return false
