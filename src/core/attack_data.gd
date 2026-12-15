class_name AttackData
extends Resource

## Data-driven properties for any melee, ranged, special, or ultimate attack.

@export var attack_name: StringName = &"basic"
@export var damage: int = 10
@export var knockback: Vector2 = Vector2(240.0, 0.0)
@export var hitstun: float = 0.22
@export var hitstop_frames: int = 4
@export var z_tolerance: float = 56.0
@export var z_height_min: float = 0.0
@export var z_height_max: float = 272.0
@export var is_guard_break: bool = false
@export var causes_knockdown: bool = false
@export var mana_gain: float = 8.0
