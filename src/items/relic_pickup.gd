class_name RelicPickup
extends Area2D

## Walk-over Armor Relic (Lv.0 -> Lv.3 Overcharge) with a tall golden vertical light beam.

var _age: float = 0.0
var _collected: bool = false

@onready var beam_rect: ColorRect = $BeamRect
@onready var crest_pivot: Node2D = $CrestPivot


func _ready() -> void:
	set_deferred("monitoring", true)
	set_deferred("monitorable", false)


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_age += delta
	if beam_rect != null:
		beam_rect.color.a = 0.24 + 0.10 * sin(_age * 5.0)
	if crest_pivot != null:
		crest_pivot.position.y = -48.0 + roundf(sin(_age * 4.0) * 8.0)

	for body: Node2D in get_overlapping_bodies():
		if try_collect_by(body):
			return


func try_collect_by(body: Node2D) -> bool:
	if _collected:
		return false
	if not (body is FighterBase) or not body.has_method("collect_relic"):
		return false
	var hero: FighterBase = body as FighterBase
	if absf(hero.global_position.y - global_position.y) > 64.0:
		return false
	if hero.z_height > 128.0:
		return false
	_collected = true
	hero.call("collect_relic")
	queue_free()
	return true
