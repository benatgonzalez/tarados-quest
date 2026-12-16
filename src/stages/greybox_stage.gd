class_name GreyboxStage
extends Node2D

## Phase 1 Greybox playground verifying 2.5D movement, y_sort, combat, barrel/craving drops,
## and live hero switching (Tab / F5: Osko <-> Ari <-> JJ <-> Ñat) with F1-F4 debug keys.

const GRUNT_SCENE: PackedScene = preload("res://src/enemies/greybox_grunt.tscn")
const PICKUP_SCENE: PackedScene = preload("res://src/items/item_pickup.tscn")
const COFFEE_ITEM: ItemData = preload("res://data/items/coffee.tres")
const HERBAL_TEA_ITEM: ItemData = preload("res://data/items/herbal_tea.tres")
const KALIMOTXO_ITEM: ItemData = preload("res://data/items/kalimotxo.tres")
const NUBES_ITEM: ItemData = preload("res://data/items/nubes.tres")
const HERO_SCENES: Array[PackedScene] = [
	preload("res://src/heroes/osko/osko.tscn"),
	preload("res://src/heroes/ari/ari.tscn"),
	preload("res://src/heroes/jj/jj.tscn"),
	preload("res://src/heroes/nat/nat.tscn"),
]

var _active_hero_idx: int = 0
var hero: FighterBase = null

@onready var camera: Camera2D = $Camera2D
@onready var actors: Node2D = $Actors
@onready var hud: GreyboxHUD = $GreyboxHUD


func _ready() -> void:
	if camera != null:
		HitstopManager.register_camera(camera)
	hero = actors.get_node_or_null("OskoHero") as FighterBase
	if hero != null:
		_active_hero_idx = 0
	else:
		hero = actors.get_node_or_null("AriHero") as FighterBase
		if hero != null:
			_active_hero_idx = 1
		else:
			hero = actors.get_node_or_null("JjHero") as FighterBase
			if hero != null:
				_active_hero_idx = 2
			else:
				hero = actors.get_node_or_null("NatHero") as FighterBase
				_active_hero_idx = 3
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
		_spawn_grunt_and_craving()
	elif key_ev.physical_keycode == KEY_F5 or key_ev.physical_keycode == KEY_TAB:
		_switch_active_hero()


func _switch_active_hero() -> void:
	if actors == null or HERO_SCENES.is_empty():
		return
	var spawn_pos: Vector2 = hero.position if hero != null else Vector2(444.0, 804.0)
	var old_facing: int = hero.facing if hero != null else 1
	if hero != null and is_instance_valid(hero):
		hero.queue_free()

	_active_hero_idx = (_active_hero_idx + 1) % HERO_SCENES.size()
	var next_hero: FighterBase = HERO_SCENES[_active_hero_idx].instantiate() as FighterBase
	if next_hero == null:
		return
	next_hero.position = spawn_pos
	next_hero.set("play_intro_on_ready", false)
	actors.add_child(next_hero)
	next_hero.set_facing(float(old_facing))
	hero = next_hero
	if hud != null:
		hud.bind_hero(hero)
	if hero.has_signal("status_popup"):
		var label_name: String = String(hero.get("hero_id")).to_upper()
		hero.emit_signal("status_popup", "SWITCHED -> %s (TAB/F5)" % label_name, Color(0.95, 0.9, 0.4))


func _cycle_armor_level() -> void:
	if hero == null or not hero.has_method("apply_armor_level"):
		return
	var cur_lvl: int = int(hero.get("armor_level"))
	var next_lvl: int = (cur_lvl + 1) % 4
	if next_lvl == 3:
		hero.set("overcharge_timer", float(hero.get("overcharge_duration")))
		hero.call("apply_armor_level", 3)
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "LV.3 OVERCHARGE (DEBUG)", Color(1.0, 0.92, 0.25))
	else:
		hero.set("overcharge_timer", 0.0)
		hero.call("apply_armor_level", next_lvl)
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "ARMOR LV.%d (DEBUG)" % next_lvl, Color(1.0, 0.85, 0.35))


func _set_full_mana() -> void:
	if hero == null:
		return
	var hero_mana: ManaComponent = hero.get("mana") as ManaComponent
	if hero_mana != null:
		hero_mana.add_mana_percent(1.0)
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "MP 100% (DEBUG)", Color(0.45, 0.85, 1.0))


func _set_zero_mana() -> void:
	if hero == null:
		return
	var hero_mana: ManaComponent = hero.get("mana") as ManaComponent
	if hero_mana != null:
		hero_mana.reset()
		if hero.has_signal("status_popup"):
			hero.emit_signal("status_popup", "MP 0% (DEBUG)", Color(0.95, 0.78, 0.45))


func _spawn_grunt_and_craving() -> void:
	if actors == null or hero == null:
		return
	var grunt: GreyboxGrunt = GRUNT_SCENE.instantiate() as GreyboxGrunt
	if grunt != null:
		var grunt_dx: float = 288.0 if hero.position.x < 1440.0 else -288.0
		grunt.position = Vector2(clampf(hero.position.x + grunt_dx, 96.0, 1824.0), hero.position.y)
		actors.add_child(grunt)

	var cur_id: StringName = StringName(hero.get("hero_id"))
	var item_res: ItemData = COFFEE_ITEM
	if cur_id == &"osko":
		item_res = NUBES_ITEM
	elif cur_id == &"ari":
		item_res = KALIMOTXO_ITEM
	elif cur_id == &"jj":
		item_res = HERBAL_TEA_ITEM
	var pickup: ItemPickup = PICKUP_SCENE.instantiate() as ItemPickup
	if pickup != null:
		pickup.item_data = item_res
		pickup.enable_despawn = false
		var item_dx: float = 126.0 if hero.position.x < 1560.0 else -126.0
		pickup.position = Vector2(clampf(hero.position.x + item_dx, 72.0, 1848.0), hero.position.y)
		actors.add_child(pickup)

	if hero.has_signal("status_popup"):
		var craving_name: String = item_res.display_name.to_upper()
		hero.emit_signal("status_popup", "SPAWNED GRUNT + %s" % craving_name, Color(0.6, 1.0, 0.6))
