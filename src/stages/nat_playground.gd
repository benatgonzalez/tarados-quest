class_name NatPlayground
extends Node2D

## Playground stage for testing Ñat (Hi-Bit sprites, full moveset, Coffee craving, Lv.0-3 Relic, and Time-Stop).

const RELIC_SCENE: PackedScene = preload("res://src/items/relic_pickup.tscn")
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
		get_tree().reload_current_scene()
	elif key_ev.physical_keycode == KEY_F2:
		_spawn_debug_relic()
	elif key_ev.physical_keycode == KEY_F3:
		_add_debug_mana()
	elif key_ev.physical_keycode == KEY_F4:
		_spawn_debug_coffee()


func _spawn_debug_relic() -> void:
	if actors == null or hero == null:
		return
	var relic: RelicPickup = RELIC_SCENE.instantiate() as RelicPickup
	if relic != null:
		var offset_x: float = 144.0 if hero.position.x < 1560.0 else -144.0
		relic.position = Vector2(clampf(hero.position.x + offset_x, 72.0, 1848.0), hero.position.y)
		actors.add_child(relic)


func _add_debug_mana() -> void:
	if hero != null and hero.mana != null:
		hero.mana.add_mana(35.0, false)
		hero.status_popup.emit("+35% MP (DEBUG)", Color(0.45, 0.85, 1.0))


func _spawn_debug_coffee() -> void:
	if actors == null or hero == null:
		return
	var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
	if pickup != null:
		pickup.item_data = COFFEE_ITEM
		var offset_x: float = 144.0 if hero.position.x < 1560.0 else -144.0
		pickup.position = Vector2(clampf(hero.position.x + offset_x, 72.0, 1848.0), hero.position.y)
		actors.add_child(pickup)
