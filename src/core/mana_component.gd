class_name ManaComponent
extends Node

## Modular 0-100 Mana container with Arcana scaling and percent-based spending.

signal mana_changed(current: float, maximum: float)

@export var max_mana: float = 100.0
@export var arcana_stat: int = 2
var current_mana: float = 0.0


func _ready() -> void:
	current_mana = clampf(current_mana, 0.0, max_mana)
	mana_changed.emit(current_mana, max_mana)


func add_mana(amount: float, scale_with_arcana: bool = false) -> void:
	if amount <= 0.0 or is_full():
		return
	var scaled: float = amount
	if scale_with_arcana:
		scaled *= 1.0 + float(maxi(0, arcana_stat - 1)) * 0.12
	current_mana = clampf(current_mana + scaled, 0.0, max_mana)
	mana_changed.emit(current_mana, max_mana)


func add_mana_percent(pct: float) -> void:
	if pct <= 0.0:
		return
	add_mana(max_mana * pct, false)


func can_spend(cost: float) -> bool:
	return current_mana >= cost


func spend(cost: float) -> bool:
	if not can_spend(cost):
		return false
	current_mana = clampf(current_mana - cost, 0.0, max_mana)
	mana_changed.emit(current_mana, max_mana)
	return true


func is_full() -> bool:
	return current_mana >= max_mana


func reset() -> void:
	current_mana = 0.0
	mana_changed.emit(current_mana, max_mana)
