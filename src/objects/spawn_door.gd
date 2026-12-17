class_name SpawnDoor
extends BreakableProp

## Hero-tall medieval tavern door: non-breakable ambush portal that swings open
## matching the exact painted backdrop doorway and reveals an animated indoor party.

const OPEN_STRIP_TEXTURE: Texture2D = preload("res://assets/sprites/objects/tavern_door_open_strip.png")
const GROUND_DUST_SCRIPT: GDScript = preload("res://src/core/ground_dust.gd")

const PARTY_PINGPONG: PackedInt32Array = [0, 1, 2, 3, 4, 3, 2, 1]

signal door_opened(door: SpawnDoor)
signal door_closed(door: SpawnDoor)

## Exact wooden door leaf cutout cropped from the matching backdrop doorway (transparent when closed).
@export var door_leaf_texture: Texture2D = null
## Pre-masked 5-frame tavern party celebration strip fitted to the same arch opening.
@export var party_interior_strip: Texture2D = null

var _is_open: bool = false
var _opening_anim: bool = false
var _closing_anim: bool = false
var _close_hold_timer: float = 0.0
var _open_progress: float = 0.0
var _anim_accum: float = 0.0
var _anim_fps: float = 18.0
var _party_step: int = 0
var _party_accum: float = 0.0

var _aperture_root: Node2D = null
var _party_sprite: Sprite2D = null
var _left_leaf: Sprite2D = null
var _right_leaf: Sprite2D = null
var _uses_backdrop_match: bool = false


func _ready() -> void:
	shatter_fade_delay = -1.0
	prop_name = "Tavern Door"
	if sprite_scale == Vector2(2.4, 2.4):
		sprite_scale = Vector2(2.0, 2.0)
	super._ready()
	# Non-breakable portal per playtest feedback #12: disable hurtbox so doors stay intact and open/close cleanly
	if hurtbox != null:
		hurtbox.invulnerable = true
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	_setup_backdrop_aperture()
	add_to_group("spawn_doors")


func _setup_backdrop_aperture() -> void:
	if door_leaf_texture == null or visual_pivot == null:
		return
	_uses_backdrop_match = true
	# Closed state relies directly on the painted backdrop door (0px seam mismatch!)
	if sprite != null:
		sprite.visible = false
	if ground_shadow != null:
		ground_shadow.visible = false

	var tex_w: float = float(door_leaf_texture.get_width())
	var tex_h: float = float(door_leaf_texture.get_height())
	var half_w: float = tex_w * 0.5

	_aperture_root = Node2D.new()
	_aperture_root.name = "ApertureRoot"
	_aperture_root.z_index = -1
	_aperture_root.scale = Vector2(2.0, 2.0)
	_aperture_root.visible = false
	visual_pivot.add_child(_aperture_root)

	if party_interior_strip != null:
		_party_sprite = Sprite2D.new()
		_party_sprite.name = "PartyInterior"
		_party_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_party_sprite.texture = party_interior_strip
		_party_sprite.centered = false
		_party_sprite.hframes = 5
		_party_sprite.vframes = 1
		_party_sprite.frame = 0
		_party_sprite.offset = Vector2(-half_w, -tex_h)
		_party_sprite.modulate = Color(1.04, 0.98, 0.90, 1.0)
		_aperture_root.add_child(_party_sprite)

	_left_leaf = Sprite2D.new()
	_left_leaf.name = "LeftLeaf"
	_left_leaf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_left_leaf.texture = door_leaf_texture
	_left_leaf.centered = false
	_left_leaf.region_enabled = true
	_left_leaf.region_rect = Rect2(0.0, 0.0, half_w, tex_h)
	_left_leaf.position = Vector2(-half_w, -tex_h)
	_left_leaf.offset = Vector2.ZERO
	_aperture_root.add_child(_left_leaf)

	_right_leaf = Sprite2D.new()
	_right_leaf.name = "RightLeaf"
	_right_leaf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_right_leaf.texture = door_leaf_texture
	_right_leaf.centered = false
	_right_leaf.region_enabled = true
	_right_leaf.region_rect = Rect2(half_w, 0.0, tex_w - half_w, tex_h)
	_right_leaf.position = Vector2(half_w, -tex_h)
	_right_leaf.offset = Vector2(-(tex_w - half_w), 0.0)
	_aperture_root.add_child(_right_leaf)


func _apply_door_swing(progress: float) -> void:
	if _aperture_root == null:
		return
	var p: float = clampf(progress, 0.0, 1.0)
	# Smooth ease-out swing into the stone recess (`1.0 -> 0.14` width + depth shade)
	var leaf_sx: float = lerpf(1.0, 0.14, p)
	var shade: float = lerpf(1.0, 0.45, p)
	if _left_leaf != null:
		_left_leaf.scale.x = leaf_sx
		_left_leaf.modulate = Color(shade, shade, shade, 1.0)
	if _right_leaf != null:
		_right_leaf.scale.x = leaf_sx
		_right_leaf.modulate = Color(shade, shade, shade, 1.0)


func _process(delta: float) -> void:
	super._process(delta)
	if _uses_backdrop_match:
		if _is_open and _party_sprite != null:
			_party_accum += delta * 9.0
			while _party_accum >= 1.0:
				_party_accum -= 1.0
				_party_step = (_party_step + 1) % PARTY_PINGPONG.size()
				_party_sprite.frame = PARTY_PINGPONG[_party_step]

		if _opening_anim:
			_open_progress = minf(1.0, _open_progress + delta * 4.2)
			_apply_door_swing(_open_progress)
			if _open_progress >= 1.0:
				_opening_anim = false
				_close_hold_timer = 1.75
		elif _close_hold_timer > 0.0:
			_close_hold_timer -= delta
			if _close_hold_timer <= 0.0:
				_closing_anim = true
		elif _closing_anim:
			_open_progress = maxf(0.0, _open_progress - delta * 3.8)
			_apply_door_swing(_open_progress)
			if _open_progress <= 0.0:
				_closing_anim = false
				_is_open = false
				if _aperture_root != null:
					_aperture_root.visible = false
				door_closed.emit(self)
		return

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
	if _uses_backdrop_match:
		_open_progress = 0.08
		_party_step = 0
		_party_accum = 0.0
		if _aperture_root != null:
			_aperture_root.visible = true
		_apply_door_swing(_open_progress)
	elif sprite != null and OPEN_STRIP_TEXTURE != null:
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
	GameAudio.play_sfx(&"door_hinge_open", 0.0, 0.04, 150)
	GameAudio.play_ambience(&"door_party_burst", -1.0, 250)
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
	var bounds := Vector2(782.0, 1008.0)
	if get_tree() != null:
		var stage_node: Node = get_tree().get_first_node_in_group("walkable_stage")
		if stage_node != null and stage_node.has_method("get_walkbox_y_at"):
			bounds = stage_node.call("get_walkbox_y_at", position.x) as Vector2
	enemy.position = Vector2(position.x, clampf(maxf(position.y + 18.0, bounds.x + 6.0), bounds.x, bounds.y))
	actors_container.add_child(enemy)
	enemy.walkbox_min_x = lock_min_x + 56.0
	enemy.walkbox_max_x = lock_max_x - 56.0
	enemy.walkbox_min_y = bounds.x
	enemy.walkbox_max_y = bounds.y
	enemy.set_facing(-1.0)
	enemy.z_height = 6.0
	enemy.z_velocity = 155.0
	if hurry_up:
		if enemy.has_method("set_hurry_up"):
			enemy.call("set_hurry_up", true)
		else:
			enemy.move_speed_x = 346.0
	return enemy
