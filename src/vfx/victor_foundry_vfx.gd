class_name VictorFoundryVfx
extends Node2D

## CPS-1 pixel-art animated boss VFX for Victor Chavarri:
## 1) Telegraphed molten lava pillars (Altos Hornos eruption)
## 2) Sweeping forge-fire saber shockwaves
## 3) Full-screen rising foundry embers curtain

const LAVA_PILLAR_TEX: Texture2D = preload("res://assets/sprites/vfx/victor_lava_pillar.png")
const SHOCKWAVE_TEX: Texture2D = preload("res://assets/sprites/vfx/victor_shockwave.png")
const TARGET_RUNE_TEX: Texture2D = preload("res://assets/sprites/vfx/molten_target_rune.png")
const EMBERS_TEX: Texture2D = preload("res://assets/sprites/vfx/furnace_embers_strip.png")
const GROUND_DUST_SCRIPT: GDScript = preload("res://src/core/ground_dust.gd")

enum Mode {
	LAVA_PILLAR,
	SHOCKWAVE,
	EMBERS_CURTAIN,
}

var _mode: Mode = Mode.LAVA_PILLAR
var _telegraph_timer: float = 0.0
var _active_timer: float = 0.0
var _hitbox_timer: float = 0.0
var _life_timer: float = 1.0
var _fade_timer: float = 0.25
var _anim_accum: float = 0.0
var _anim_fps: float = 13.0
var _vel: Vector2 = Vector2.ZERO
var _erupted: bool = false
var _pillar_scale: float = 2.6

var _telegraph_sprite: Sprite2D = null
var _shadow: Polygon2D = null
var _main_sprite: Sprite2D = null
var _embers_sprites: Array[Sprite2D] = []
var _hitbox: Hitbox = null
var _attack_data: AttackData = null


static func spawn_lava_pillar(
	parent: Node,
	caster: FighterBase,
	ground_pos: Vector2,
	scale_mult: float = 2.6,
	damage: int = 28,
	telegraph_time: float = 0.78
) -> VictorFoundryVfx:
	if parent == null:
		return null
	var vfx := VictorFoundryVfx.new()
	vfx._mode = Mode.LAVA_PILLAR
	vfx._pillar_scale = scale_mult
	vfx._telegraph_timer = maxf(0.0, telegraph_time)
	vfx._active_timer = 0.56
	vfx._hitbox_timer = 0.24
	vfx._anim_fps = 11.0
	vfx.global_position = ground_pos.round()
	vfx.z_index = 40
	parent.add_child(vfx)
	vfx._build_pillar_nodes(caster, damage)
	return vfx


static func spawn_shockwave(
	parent: Node,
	caster: FighterBase,
	start_pos: Vector2,
	dir_x: float,
	damage: int = 26
) -> VictorFoundryVfx:
	if parent == null:
		return null
	var vfx := VictorFoundryVfx.new()
	vfx._mode = Mode.SHOCKWAVE
	vfx._vel = Vector2(signf(dir_x if absf(dir_x) > 0.01 else 1.0) * 760.0, 0.0)
	vfx._active_timer = 0.92
	vfx._anim_fps = 14.0
	vfx.global_position = start_pos.round()
	vfx.z_index = 41
	parent.add_child(vfx)
	vfx._build_shockwave_nodes(caster, damage, dir_x)
	return vfx


static func spawn_furnace_embers_curtain(
	parent: Node,
	cam_left_x: float,
	duration: float = 2.1
) -> VictorFoundryVfx:
	if parent == null:
		return null
	var vfx := VictorFoundryVfx.new()
	vfx._mode = Mode.EMBERS_CURTAIN
	vfx._life_timer = maxf(0.5, duration)
	vfx._anim_fps = 11.0
	vfx.global_position = Vector2(cam_left_x, 0.0)
	vfx.z_index = 45
	parent.add_child(vfx)
	vfx._build_embers_curtain()
	return vfx


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _build_pillar_nodes(caster: FighterBase, damage: int) -> void:
	if _telegraph_timer > 0.0:
		_telegraph_sprite = Sprite2D.new()
		_telegraph_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_telegraph_sprite.texture = TARGET_RUNE_TEX
		_telegraph_sprite.scale = Vector2(2.0, 1.55)
		_telegraph_sprite.modulate = Color(1.0, 0.92, 0.72, 0.92)
		add_child(_telegraph_sprite)

	_shadow = Polygon2D.new()
	_shadow.color = Color(0.08, 0.04, 0.08, 0.50)
	_shadow.polygon = PackedVector2Array([-62, -12, 62, -12, 74, 0, 62, 12, -62, 12, -74, 0])
	_shadow.visible = _telegraph_timer <= 0.0
	add_child(_shadow)

	_main_sprite = Sprite2D.new()
	_main_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_main_sprite.texture = LAVA_PILLAR_TEX
	_main_sprite.centered = false
	_main_sprite.hframes = 5
	_main_sprite.vframes = 1
	_main_sprite.frame = 0
	_main_sprite.offset = Vector2(-64.0, -184.0)
	_main_sprite.scale = Vector2(_pillar_scale, _pillar_scale)
	_main_sprite.visible = _telegraph_timer <= 0.0
	add_child(_main_sprite)

	if damage > 0:
		_attack_data = AttackData.new()
		_attack_data.attack_name = &"altos_hornos_pillar"
		_attack_data.damage = damage
		_attack_data.knockback = Vector2(240.0, 290.0)
		_attack_data.causes_knockdown = true
		_attack_data.hitstun = 0.34
		_attack_data.hitstop_frames = 5
		_attack_data.z_tolerance = 68.0
		_attack_data.z_height_min = 0.0
		_attack_data.z_height_max = 220.0

		_hitbox = Hitbox.new()
		_hitbox.team = &"enemy"
		_hitbox.collision_layer = 32
		_hitbox.collision_mask = 16
		_hitbox.owner_fighter = caster
		var hb_col := CollisionShape2D.new()
		var hb_rect := RectangleShape2D.new()
		hb_rect.size = Vector2(124.0, 86.0)
		hb_col.shape = hb_rect
		_hitbox.add_child(hb_col)
		add_child(_hitbox)

	if _telegraph_timer <= 0.0:
		_erupt_now()


func _erupt_now() -> void:
	_erupted = true
	if _telegraph_sprite != null:
		_telegraph_sprite.visible = false
	if _shadow != null:
		_shadow.visible = true
	if _main_sprite != null:
		_main_sprite.visible = true
		_main_sprite.frame = 0
	if _hitbox != null and _attack_data != null:
		_hitbox.activate(_attack_data)
	if get_parent() != null:
		GROUND_DUST_SCRIPT.spawn(get_parent(), global_position, true)
	HitstopManager.add_shake(0.32)


func _build_shockwave_nodes(caster: FighterBase, damage: int, dir_x: float) -> void:
	var facing_right: bool = dir_x >= 0.0
	_shadow = Polygon2D.new()
	_shadow.color = Color(0.08, 0.04, 0.08, 0.45)
	_shadow.polygon = PackedVector2Array([-48, -10, 48, -10, 58, 0, 48, 10, -48, 10, -58, 0])
	add_child(_shadow)

	_main_sprite = Sprite2D.new()
	_main_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_main_sprite.texture = SHOCKWAVE_TEX
	_main_sprite.centered = true
	_main_sprite.hframes = 5
	_main_sprite.vframes = 1
	_main_sprite.frame = 0
	_main_sprite.position = Vector2(0.0, -108.0)
	_main_sprite.scale = Vector2(2.25 if facing_right else -2.25, 2.25)
	add_child(_main_sprite)

	_attack_data = AttackData.new()
	_attack_data.attack_name = &"victor_forge_shockwave"
	_attack_data.damage = damage
	_attack_data.knockback = Vector2(310.0, 240.0)
	_attack_data.causes_knockdown = true
	_attack_data.hitstun = 0.28
	_attack_data.hitstop_frames = 4
	_attack_data.z_tolerance = 66.0
	_attack_data.z_height_min = 0.0
	_attack_data.z_height_max = 170.0

	_hitbox = Hitbox.new()
	_hitbox.team = &"enemy"
	_hitbox.collision_layer = 32
	_hitbox.collision_mask = 16
	_hitbox.owner_fighter = caster
	var hb_col := CollisionShape2D.new()
	var hb_rect := RectangleShape2D.new()
	hb_rect.size = Vector2(118.0, 88.0)
	hb_col.shape = hb_rect
	_hitbox.add_child(hb_col)
	add_child(_hitbox)
	_hitbox.activate(_attack_data)


func _build_embers_curtain() -> void:
	for i in range(6):
		var col_x: float = 160.0 + float(i) * 320.0
		for row in range(2):
			var sp := Sprite2D.new()
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.texture = EMBERS_TEX
			sp.centered = true
			sp.hframes = 5
			sp.vframes = 1
			sp.frame = (i + row * 2) % 5
			sp.position = Vector2(col_x, 340.0 + float(row) * 440.0)
			var sx: float = -2.6 if (i + row) % 2 == 1 else 2.6
			sp.scale = Vector2(sx, 2.6)
			sp.modulate = Color(1.0, 0.92, 0.72, 0.88)
			add_child(sp)
			_embers_sprites.append(sp)


func _physics_process(delta: float) -> void:
	match _mode:
		Mode.LAVA_PILLAR:
			_process_pillar(delta)
		Mode.SHOCKWAVE:
			_process_shockwave(delta)
		Mode.EMBERS_CURTAIN:
			_process_embers(delta)


func _process_pillar(delta: float) -> void:
	if not _erupted:
		_telegraph_timer -= delta
		if _telegraph_sprite != null:
			var p: float = 1.0 + 0.14 * sin(_telegraph_timer * 24.0)
			_telegraph_sprite.scale = Vector2(2.05 * p, 1.58 * p)
		if _telegraph_timer <= 0.0:
			_erupt_now()
		return

	_anim_accum += delta * _anim_fps
	if _main_sprite != null:
		_main_sprite.frame = int(_anim_accum) % 5

	if _hitbox_timer > 0.0:
		_hitbox_timer -= delta
		if _hitbox_timer <= 0.0 and _hitbox != null:
			_hitbox.deactivate()

	_active_timer -= delta
	if _active_timer <= 0.0:
		_fade_timer -= delta
		modulate.a = clampf(_fade_timer / 0.25, 0.0, 1.0)
		if _fade_timer <= 0.0:
			queue_free()


func _process_shockwave(delta: float) -> void:
	global_position += _vel * delta
	_anim_accum += delta * _anim_fps
	if _main_sprite != null:
		_main_sprite.frame = int(_anim_accum) % 5
	_active_timer -= delta
	if _active_timer <= 0.16:
		if _hitbox != null:
			_hitbox.deactivate()
		modulate.a = clampf(_active_timer / 0.16, 0.0, 1.0)
	if _active_timer <= 0.0:
		queue_free()


func _process_embers(delta: float) -> void:
	_anim_accum += delta * _anim_fps
	var step: int = int(_anim_accum)
	for idx in range(_embers_sprites.size()):
		var sp: Sprite2D = _embers_sprites[idx]
		if sp != null:
			sp.frame = (step + idx) % 5
			sp.position.y -= 95.0 * delta
			if sp.position.y < -80.0:
				sp.position.y += 1160.0
	_life_timer -= delta
	if _life_timer <= 0.35:
		modulate.a = clampf(_life_timer / 0.35, 0.0, 1.0)
	if _life_timer <= 0.0:
		queue_free()
