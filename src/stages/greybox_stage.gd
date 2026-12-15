class_name GreyboxStage
extends Node2D

## Phase 1 Greybox playground verifying 2.5D movement, y_sort, combat, barrel/coffee drops, and Ñat playtest controls.

const GRUNT_SCENE: PackedScene = preload("res://src/enemies/greybox_grunt.tscn")
const PICKUP_SCENE: PackedScene = preload("res://src/items/item_pickup.tscn")
const COFFEE_ITEM: ItemData = preload("res://data/items/coffee.tres")

@onready var camera: Camera2D = $Camera2D
@onready var actors: Node2D = $Actors
@onready var hero: NatHero = $Actors/NatHero
@onready var hud: GreyboxHUD = $GreyboxHUD


func _ready() -> void:
	if camera != null:
		HitstopManager.register_camera(camera)
	if hud != null and hero != null:
		hud.bind_hero(hero)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return

	if key_ev.physical_keycode == KEY_F1:
		_cycle_armor_level()
	elif key_ev.physical_keycode == KEY_F2:
		_set_full_mana()
	elif key_ev.physical_keycode == KEY_F3:
		_set_zero_mana()
	elif key_ev.physical_keycode == KEY_F4:
		_spawn_grunt_and_coffee()


func _cycle_armor_level() -> void:
	if hero == null:
		return
	var next_lvl: int = (hero.armor_level + 1) % 4
	if next_lvl == 3:
		hero.overcharge_timer = hero.overcharge_duration
		hero.apply_armor_level(3)
		hero.status_popup.emit("LV.3 OVERCHARGE (DEBUG)", Color(1.0, 0.92, 0.25))
	else:
		hero.overcharge_timer = 0.0
		hero.apply_armor_level(next_lvl)
		hero.status_popup.emit("ARMOR LV.%d (DEBUG)" % next_lvl, Color(1.0, 0.85, 0.35))


func _set_full_mana() -> void:
	if hero != null and hero.mana != null:
		hero.mana.add_mana_percent(1.0)
		hero.status_popup.emit("MP 100% (DEBUG)", Color(0.45, 0.85, 1.0))


func _set_zero_mana() -> void:
	if hero != null and hero.mana != null:
		hero.mana.reset()
		hero.status_popup.emit("MP 0% (DEBUG)", Color(0.95, 0.78, 0.45))


func _spawn_grunt_and_coffee() -> void:
	if actors == null or hero == null:
		return
	var grunt: GreyboxGrunt = GRUNT_SCENE.instantiate() as GreyboxGrunt
	if grunt != null:
		var grunt_dx: float = 288.0 if hero.position.x < 1440.0 else -288.0
		grunt.position = Vector2(clampf(hero.position.x + grunt_dx, 96.0, 1824.0), hero.position.y)
		actors.add_child(grunt)

	var coffee: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
	if coffee != null:
		coffee.item_data = COFFEE_ITEM
		coffee.enable_despawn = false
		var item_dx: float = 126.0 if hero.position.x < 1560.0 else -126.0
		coffee.position = Vector2(clampf(hero.position.x + item_dx, 72.0, 1848.0), hero.position.y)
		actors.add_child(coffee)

	hero.status_popup.emit("SPAWNED GRUNT + COFFEE", Color(0.6, 1.0, 0.6))
