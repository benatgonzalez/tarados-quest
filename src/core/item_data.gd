class_name ItemData
extends Resource

## Pick-up item resource matching docs/ITEMS.md schema.

@export var id: StringName = &""
@export var display_name: String = ""
@export var icon: Texture2D
@export var pickup_sfx: AudioStream

@export_range(0.0, 1.0) var hp_restore_pct: float = 0.0
@export_range(0.0, 1.0) var mana_restore_pct: float = 0.0

@export var favorite_heroes: Array[StringName] = []
@export_range(0.0, 1.0) var bonus_hp_pct: float = 0.0
@export_range(0.0, 1.0) var bonus_mana_pct: float = 0.0
@export var gold_value: int = 0
@export var xp_value: int = 0
