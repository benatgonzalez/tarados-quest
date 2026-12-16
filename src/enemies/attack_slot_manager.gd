class_name AttackSlotManager
extends Node

## Manages 2 flanking melee slots (left/right) per active player so enemy crowds never stack into one blob.

const SLOT_OFFSET_X: float = 76.0

# hero_instance_id -> {"left": Node2D or null, "right": Node2D or null}
var _slots: Dictionary = {}


func _ready() -> void:
	add_to_group("attack_slot_manager")


func _ensure_hero_entry(target: Node2D) -> Dictionary:
	var tid: int = target.get_instance_id()
	if not _slots.has(tid):
		_slots[tid] = {"left": null, "right": null}
	var entry: Dictionary = _slots[tid]
	for key: String in ["left", "right"]:
		var holder: Variant = entry[key]
		if holder == null or not is_instance_valid(holder) or (holder as Node).is_queued_for_deletion():
			entry[key] = null
		elif holder is FighterBase:
			var f: FighterBase = holder as FighterBase
			if f.health != null and f.health.is_dead():
				entry[key] = null
	return entry


func request_slot(enemy: Node2D, target: Node2D) -> StringName:
	if enemy == null or target == null or not is_instance_valid(target):
		return &""
	var entry: Dictionary = _ensure_hero_entry(target)
	if entry["left"] == enemy:
		return &"left"
	if entry["right"] == enemy:
		return &"right"

	var prefer_left: bool = enemy.global_position.x <= target.global_position.x
	var order: Array[String] = ["left", "right"]
	if not prefer_left:
		order = ["right", "left"]
	for side: String in order:
		if entry[side] == null:
			release_slot(enemy)
			entry[side] = enemy
			return StringName(side)
	return &""


func release_slot(enemy: Node2D) -> void:
	if enemy == null:
		return
	for tid: Variant in _slots.keys():
		var entry: Dictionary = _slots[tid]
		if entry["left"] == enemy:
			entry["left"] = null
		if entry["right"] == enemy:
			entry["right"] = null


func get_slot_for(enemy: Node2D, target: Node2D) -> StringName:
	if enemy == null or target == null or not is_instance_valid(target):
		return &""
	var entry: Dictionary = _ensure_hero_entry(target)
	if entry["left"] == enemy:
		return &"left"
	if entry["right"] == enemy:
		return &"right"
	return &""


func get_slot_position(enemy: Node2D, target: Node2D) -> Vector2:
	var side: StringName = get_slot_for(enemy, target)
	var sign_x: float = -1.0 if side == &"left" else (1.0 if side == &"right" else (-1.0 if enemy.global_position.x <= target.global_position.x else 1.0))
	return Vector2(target.global_position.x + sign_x * SLOT_OFFSET_X, clampf(target.global_position.y, 608.0, 996.0))
