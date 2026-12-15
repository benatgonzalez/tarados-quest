class_name HealthComponent
extends Node

## Modular HP container shared by heroes, enemies, and breakable props.

signal health_changed(current: int, maximum: int)
signal damaged(amount: int)
signal healed(amount: int)
signal died()

@export var max_hp: int = 100
var current_hp: int = 100


func _ready() -> void:
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)


func take_damage(amount: int) -> int:
	if amount <= 0 or is_dead():
		return 0
	var actual: int = mini(amount, current_hp)
	current_hp = maxi(0, current_hp - actual)
	damaged.emit(actual)
	health_changed.emit(current_hp, max_hp)
	if current_hp == 0:
		died.emit()
	return actual


func heal(amount: int) -> int:
	if amount <= 0 or is_dead() or is_full():
		return 0
	var actual: int = mini(amount, max_hp - current_hp)
	current_hp = mini(max_hp, current_hp + actual)
	healed.emit(actual)
	health_changed.emit(current_hp, max_hp)
	return actual


func heal_percent(pct: float) -> int:
	if pct <= 0.0:
		return 0
	var amount: int = maxi(1, roundi(float(max_hp) * pct))
	return heal(amount)


func is_full() -> bool:
	return current_hp >= max_hp


func is_dead() -> bool:
	return current_hp <= 0


func reset() -> void:
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)
