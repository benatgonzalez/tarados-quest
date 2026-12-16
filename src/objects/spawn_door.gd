class_name SpawnDoor
extends BreakableProp

## Hero-tall medieval tavern door: non-breakable ambush portal that swings open, deploys enemies, and closes cleanly.

const OPEN_STRIP_TEXTURE: Texture2D = preload("res://assets/sprites/objects/tavern_door_open_strip.png")
const GROUND_DUST_SCRIPT: GDScript = preload("res://src/core/ground_dust.gd")

signal door_opened(door: SpawnDoor)
signal door_closed(door: SpawnDoor)

var _is_open: bool = false
var _opening_anim: bool = false
var _closing_anim: bool = false
var _close_hold_timer: float = 0.0
var _anim_accum: float = 0.0
var _anim_fps: float = 18.0


func _ready() -> void:
	shatter_fade_delay = -1.0
	prop_name = "Tavern Door"
	if sprite_scale == Vector2(2.4, 2.4):
		sprite_scale = Vector2(1.45, 1.45)
	super._ready()
	# Non-breakable portal per playtest feedback #12: disable hurtbox so doors stay intact and open/close cleanly
	if hurtbox != null:
		hurtbox.invulnerable = true
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	add_to_group("spawn_doors")


func _process(delta: float) -> void:
	super._process(delta)
	if _opening_anim and sprite != null:
		_anim_accum += delta * _anim_fps
		var steps: int = int(floorf(_anim_accum))
		if steps > 0:
			_anim_accum -= float(steps)
			var next_frame: int = mini(sprite.frame + steps, sprite.hframes - 1)
			sprite.frame = next_frame
			if next_frame >= sprite.hframes - 1:
				_opening_anim = false
				_close_hold_timer = 1.65
	elif _close_hold_timer > 0.0:
		_close_hold_timer -= delta
		if _close_hold_timer <= 0.0:
			_closing_anim = true
			_anim_accum = 0.0
	elif _closing_anim and sprite != null:
		_anim_accum += delta * _anim_fps
		var steps: int = int(floorf(_anim_accum))
		if steps > 0:
			_anim_accum -= float(steps)
			var next_frame: int = maxi(sprite.frame - steps, 0)
			sprite.frame = next_frame
			if next_frame <= 0:
				_closing_anim = false
				_is_open = false
				door_closed.emit(self)


func is_broken() -> bool:
	return false


func is_open() -> bool:
	return _is_open


func open_for_ambush() -> bool:
	_is_open = true
	_opening_anim = true
	_closing_anim = false
	_close_hold_timer = 0.0
	_anim_accum = 0.0
	if sprite != null and OPEN_STRIP_TEXTURE != null:
		sprite.texture = OPEN_STRIP_TEXTURE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.centered = false
		sprite.scale = sprite_scale
		sprite.hframes = 9
		sprite.vframes = 1
		sprite.frame = 0
		var cell_w: float = float(OPEN_STRIP_TEXTURE.get_width()) / 9.0
		var cell_h: float = float(OPEN_STRIP_TEXTURE.get_height())
		sprite.offset = Vector2(-cell_w * 0.5, -cell_h)
	if get_parent() != null and is_inside_tree():
		GROUND_DUST_SCRIPT.spawn(get_parent(), global_position + Vector2(0.0, 14.0), false)
	HitstopManager.add_shake(0.14)
	door_opened.emit(self)
	return true


func burst_open_and_spawn(
	enemy_scene: PackedScene,
	actors_container: Node2D,
	lock_min_x: float,
	lock_max_x: float,
	hurry_up: bool = false
) -> FighterBase:
	if enemy_scene == null or actors_container == null:
		return null
	open_for_ambush()
	var enemy: FighterBase = enemy_scene.instantiate() as FighterBase
	if enemy == null:
		return null
	enemy.position = Vector2(position.x, maxf(position.y + 76.0, 742.0))
	actors_container.add_child(enemy)
	enemy.walkbox_min_x = lock_min_x + 56.0
	enemy.walkbox_max_x = lock_max_x - 56.0
	enemy.walkbox_min_y = 735.0
	enemy.walkbox_max_y = 1008.0
	enemy.set_facing(-1.0)
	enemy.z_height = 8.0
	enemy.z_velocity = 180.0
	if hurry_up:
		if enemy.has_method("set_hurry_up"):
			enemy.call("set_hurry_up", true)
		else:
			enemy.move_speed_x = 346.0
	return enemy
