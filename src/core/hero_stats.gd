class_name HeroStats
extends Resource

## 4-tier hero stat progression (Lv. 0 -> Lv. 3 Overcharge) and runtime combat scaling formulas.

@export var hero_id: StringName = &""
@export var display_name: String = ""
@export var role: String = ""
@export var sprite_height_px: int = 415
@export var craving_item_id: StringName = &""

@export var might: PackedInt32Array = PackedInt32Array([2, 3, 3, 4])
@export var agility: PackedInt32Array = PackedInt32Array([2, 2, 3, 3])
@export var arcana: PackedInt32Array = PackedInt32Array([4, 5, 6, 8])
@export var vigor: PackedInt32Array = PackedInt32Array([2, 2, 2, 3])

@export var overcharge_duration: float = 22.0
@export var duo_pairings: Dictionary = {}


func _stat_at(arr: PackedInt32Array, level: int) -> int:
	if arr.is_empty():
		return 1
	return arr[clampi(level, 0, arr.size() - 1)]


func get_might(level: int) -> int:
	return _stat_at(might, level)


func get_agility(level: int) -> int:
	return _stat_at(agility, level)


func get_arcana(level: int) -> int:
	return _stat_at(arcana, level)


func get_vigor(level: int) -> int:
	return _stat_at(vigor, level)


func get_total_points(level: int) -> int:
	return get_might(level) + get_agility(level) + get_arcana(level) + get_vigor(level)


func get_max_hp(level: int) -> int:
	return 80 + get_vigor(level) * 15


func get_move_speed(level: int) -> float:
	return 384.0 + float(get_agility(level)) * 28.0


func get_combo_speed_mult(level: int) -> float:
	var base_agility: int = get_agility(0)
	return 1.0 + float(maxi(0, get_agility(level) - base_agility)) * 0.06


func scale_physical_damage(base_dmg: int, level: int, base_might: int = -1, per_point: float = 0.165) -> int:
	var ref_might: int = get_might(0) if base_might < 0 else base_might
	var delta_pts: int = maxi(0, get_might(level) - ref_might)
	return maxi(1, roundi(float(base_dmg) * (1.0 + float(delta_pts) * per_point)))


func scale_magic_damage(base_dmg: int, level: int, base_arcana: int = -1, per_point: float = 0.10) -> int:
	var ref_arcana: int = get_arcana(0) if base_arcana < 0 else base_arcana
	var delta_pts: int = maxi(0, get_arcana(level) - ref_arcana)
	return maxi(1, roundi(float(base_dmg) * (1.0 + float(delta_pts) * per_point)))
