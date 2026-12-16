class_name EnemyBase
extends FighterBase

## Shared 2.5D base class for Stage 1 PixelLab-animated enemies with AttackSlotManager flanking, Time-Stop, callouts, and Relic drops.

const RELIC_SCENE: PackedScene = preload("res://src/items/relic_pickup.tscn")
const ENEMY_PALETTE_SHADER: Shader = preload("res://src/enemies/enemy_palette_swap.gdshader")
const SPRITE_SCALE: Vector2 = Vector2(1.42, 1.42)

const VARIANT_PROFILES: Dictionary = {
	&"jabber_male": [
		{"name": "KEPA", "tag": "BAKALA", "cloth_hue": 0.0, "sat": 1.0, "skin_hue": 0.0, "skin_val": 1.0},
		{"name": "UNAI", "tag": "BAKALA", "cloth_hue": 0.34, "sat": 1.08, "skin_hue": -0.015, "skin_val": 0.90},
		{"name": "MIKEL", "tag": "BAKALA", "cloth_hue": 0.68, "sat": 1.12, "skin_hue": 0.015, "skin_val": 1.06},
	],
	&"drunk_thrower": [
		{"name": "PATXI", "tag": "BOTELLÓN", "cloth_hue": 0.0, "sat": 1.0, "skin_hue": 0.0, "skin_val": 1.0},
		{"name": "GORKA", "tag": "BOTELLÓN", "cloth_hue": 0.28, "sat": 1.10, "skin_hue": -0.02, "skin_val": 0.88},
		{"name": "JOSU", "tag": "BOTELLÓN", "cloth_hue": 0.62, "sat": 1.05, "skin_hue": 0.02, "skin_val": 1.05},
	],
	&"jabber_female": [
		{"name": "NEREA", "tag": "BAKALA", "cloth_hue": 0.0, "sat": 1.0, "skin_hue": 0.0, "skin_val": 1.0},
		{"name": "MAITANE", "tag": "BAKALA", "cloth_hue": 0.38, "sat": 1.15, "skin_hue": -0.018, "skin_val": 0.92},
		{"name": "LEIRE", "tag": "BAKALA", "cloth_hue": 0.72, "sat": 1.10, "skin_hue": 0.012, "skin_val": 1.06},
	],
	&"knife_duelist": [
		{"name": "IKER", "tag": "NAVAJERO", "cloth_hue": 0.0, "sat": 1.0, "skin_hue": 0.0, "skin_val": 1.0},
		{"name": "JAVI", "tag": "NAVAJERO", "cloth_hue": 0.32, "sat": 1.12, "skin_hue": -0.02, "skin_val": 0.90},
		{"name": "TXEMA", "tag": "NAVAJERO", "cloth_hue": 0.64, "sat": 1.08, "skin_hue": 0.015, "skin_val": 1.04},
	],
	&"local_police": [
		{"name": "AGIRRE", "tag": "MUNIPA", "cloth_hue": 0.0, "sat": 1.0, "skin_hue": 0.0, "skin_val": 1.0},
		{"name": "ETXEBARRIA", "tag": "MUNIPA", "cloth_hue": 0.44, "sat": 0.95, "skin_hue": -0.015, "skin_val": 0.90},
		{"name": "URRUTIA", "tag": "MUNIPA", "cloth_hue": 0.76, "sat": 1.05, "skin_hue": 0.018, "skin_val": 1.06},
	],
}

const FACE_PORTRAIT_SPECS: Dictionary = {
	&"jabber_male": {"path": "res://assets/sprites/enemies/jabber_male/master_idle.png", "rect": Rect2(66, 38, 62, 62)},
	&"drunk_thrower": {"path": "res://assets/sprites/enemies/drunk_thrower/master_idle.png", "rect": Rect2(71, 38, 62, 62)},
	&"jabber_female": {"path": "res://assets/sprites/enemies/jabber_female/master_idle.png", "rect": Rect2(65, 34, 62, 62)},
	&"knife_duelist": {"path": "res://assets/sprites/enemies/knife_duelist/master_idle.png", "rect": Rect2(78, 36, 62, 62)},
	&"local_police": {"path": "res://assets/sprites/enemies/local_police/master_idle.png", "rect": Rect2(62, 24, 62, 62)},
	&"el_forjador": {"path": "res://assets/sprites/bosses/el_forjador/master_idle.png", "rect": Rect2(61, 12, 64, 64)},
	&"el_fundidor": {"path": "res://assets/sprites/bosses/el_fundidor/master_idle.png", "rect": Rect2(68, 18, 64, 64)},
	&"victor_chavarri": {"path": "res://assets/sprites/bosses/victor_chavarri/master_idle.png", "rect": Rect2(34, 2, 64, 64)},
}

static var _cached_portraits: Dictionary = {}

enum BaseState {
	IDLE_OR_PACE,
	APPROACH,
	WINDUP,
	ATTACK,
	SPECIAL,
	RECOVER,
	HITSTUN,
	KNOCKDOWN,
	DEAD,
}

@export var enemy_id: StringName = &"enemy"
@export var enemy_scale: Vector2 = Vector2(1.42, 1.42)
@export var palette_variant: int = -1
@export var drops_relic_on_ko: bool = false
@export var uses_melee_slots: bool = true
@export var melee_engage_dx: float = 92.0
@export var melee_engage_dy: float = 34.0
@export var base_move_speed: float = 220.0

var display_name: String = "THUG"
var subtype_label: String = "STREET"
var _variant_params: Dictionary = {"cloth_hue": 0.0, "sat": 1.0, "skin_hue": 0.0, "skin_val": 1.0}
var engagement_linger_timer: float = 0.0

var state: BaseState = BaseState.APPROACH
var _state_timer: float = 0.0
var _time_stop_timer: float = 0.0
var _target: FighterBase = null
var _hurry_up_mult: float = 1.0
var _anim_sheets: Dictionary = {}
var _current_anim: StringName = &""
var _anim_fps: float = 10.0
var _anim_loop: bool = true
var _anim_accum: float = 0.0
var _callout_timer: float = 0.0
var _callout_label: Label = null
var _pace_dir: float = 1.0
var _pace_z_offset: float = 48.0
var _pace_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var sprite: Sprite2D = $VisualPivot/Sprite2D
@onready var hp_bar_fill: ColorRect = $VisualPivot/HpBarBg/HpBarFill
@onready var melee_hitbox: Hitbox = get_node_or_null("GroundHitboxes/MeleeHitbox") as Hitbox


func _ready() -> void:
	super._ready()
	_rng.randomize()
	_pace_dir = 1.0 if _rng.randf() >= 0.5 else -1.0
	_pace_z_offset = (1.0 if _rng.randf() >= 0.5 else -1.0) * _rng.randf_range(44.0, 88.0)
	add_to_group("enemies")
	move_speed_x = base_move_speed * _hurry_up_mult

	if hurtbox != null:
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if health != null:
		health.health_changed.connect(_on_health_changed)
		health.died.connect(_on_health_died)
		_on_health_changed(health.current_hp, health.max_hp)

	_setup_variant_palette()
	_hide_overhead_hp_bar()
	_setup_callout_label()
	_load_anim_sheets()
	_play_anim(&"idle", 9.0, true)


func _hide_overhead_hp_bar() -> void:
	if hp_bar_fill != null and hp_bar_fill.get_parent() is CanvasItem:
		(hp_bar_fill.get_parent() as CanvasItem).visible = false


func _setup_variant_palette() -> void:
	var profiles: Array = VARIANT_PROFILES.get(enemy_id, []) as Array
	if profiles.is_empty():
		display_name = String(enemy_id).to_upper().replace("_", " ")
		subtype_label = "BOSS" if is_in_group("bosses") else "ENEMY"
		return
	var idx: int = palette_variant if (palette_variant >= 0 and palette_variant < profiles.size()) else _rng.randi_range(0, profiles.size() - 1)
	var p: Dictionary = profiles[idx] as Dictionary
	display_name = String(p.get("name", "THUG"))
	subtype_label = String(p.get("tag", "ENEMY"))
	_variant_params = p
	if sprite != null and ENEMY_PALETTE_SHADER != null:
		var mat := ShaderMaterial.new()
		mat.shader = ENEMY_PALETTE_SHADER
		mat.set_shader_parameter("flash_amount", 0.0)
		mat.set_shader_parameter("flash_color", Color.WHITE)
		mat.set_shader_parameter("cloth_hue_shift", float(p.get("cloth_hue", 0.0)))
		mat.set_shader_parameter("cloth_sat_mult", float(p.get("sat", 1.0)))
		mat.set_shader_parameter("skin_warm_shift", float(p.get("skin_hue", 0.0)))
		mat.set_shader_parameter("skin_val_mult", float(p.get("skin_val", 1.0)))
		sprite.material = mat
		_hit_flash_material = mat


func get_hud_title() -> String:
	if is_in_group("bosses"):
		return String(get("boss_display_name")) if get("boss_display_name") != null else display_name
	return "%s · %s" % [display_name, subtype_label]


func get_hud_portrait_texture() -> Texture2D:
	if _cached_portraits.has(enemy_id):
		return _cached_portraits[enemy_id] as Texture2D
	var spec: Dictionary = FACE_PORTRAIT_SPECS.get(enemy_id, {}) as Dictionary
	if spec.is_empty():
		return null
	var sheet: Texture2D = load(String(spec["path"])) as Texture2D
	if sheet == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = spec["rect"] as Rect2
	_cached_portraits[enemy_id] = atlas
	return atlas


func get_hud_palette_params() -> Dictionary:
	return _variant_params


func mark_engaged(duration: float = 2.0) -> void:
	engagement_linger_timer = maxf(engagement_linger_timer, duration)
	if get_tree() != null:
		get_tree().call_group("stage_hud", "notify_enemy_engaged", self, duration)


func _load_anim_sheets() -> void:
	pass


func _setup_callout_label() -> void:
	if visual_pivot == null:
		return
	_callout_label = Label.new()
	_callout_label.name = "CalloutLabel"
	_callout_label.visible = false
	_callout_label.position = Vector2(-110.0, -288.0)
	_callout_label.custom_minimum_size = Vector2(220.0, 28.0)
	_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_label.add_theme_font_size_override("font_size", 20)
	_callout_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.06, 1.0))
	_callout_label.add_theme_constant_override("outline_size", 4)
	visual_pivot.add_child(_callout_label)


func show_callout(text: String, color: Color = Color(1.0, 0.92, 0.35, 1.0), duration: float = 1.0) -> void:
	if _callout_label == null:
		return
	_callout_label.text = text
	_callout_label.modulate = color
	_callout_label.visible = true
	_callout_label.position.y = -288.0
	_callout_timer = duration


func set_hurry_up(active: bool) -> void:
	_hurry_up_mult = 1.35 if active else 1.0
	move_speed_x = base_move_speed * _hurry_up_mult


func freeze_in_time(duration: float) -> void:
	if state == BaseState.DEAD or duration <= 0.0:
		return
	_time_stop_timer = maxf(_time_stop_timer, duration)
	if melee_hitbox != null:
		melee_hitbox.deactivate()
	if visual_pivot != null:
		visual_pivot.modulate = Color(1.0, 0.88, 0.35, 1.0)


func is_frozen_in_time() -> bool:
	return _time_stop_timer > 0.0


func _get_slot_manager() -> AttackSlotManager:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("attack_slot_manager") as AttackSlotManager


func _release_my_slot() -> void:
	var mgr: AttackSlotManager = _get_slot_manager()
	if mgr != null:
		mgr.release_slot(self)


func _find_target() -> FighterBase:
	if _target != null and is_instance_valid(_target) and _target.health != null and not _target.health.is_dead():
		return _target
	var best: FighterBase = null
	var best_dist: float = INF
	if get_tree() != null:
		for node: Node in get_tree().get_nodes_in_group("players"):
			if node is FighterBase and node != self:
				var f: FighterBase = node as FighterBase
				if f.health != null and f.health.is_dead():
					continue
				var dist: float = global_position.distance_squared_to(f.global_position)
				if dist < best_dist:
					best_dist = dist
					best = f
	_target = best
	return _target


func _play_anim(anim_name: StringName, fps: float = 10.0, loop: bool = true) -> void:
	if sprite == null or _anim_sheets.is_empty():
		return
	var tex: Texture2D = _anim_sheets.get(anim_name, _anim_sheets.get(&"idle")) as Texture2D
	if tex == null:
		return
	var changed: bool = _current_anim != anim_name or sprite.texture != tex
	_current_anim = anim_name
	_anim_fps = fps
	_anim_loop = loop
	if changed:
		sprite.frame = 0
		sprite.texture = tex
		sprite.hframes = 9
		sprite.vframes = 1
		sprite.offset = Vector2(-96, -192)
		sprite.scale = enemy_scale
		_anim_accum = 0.0


func _tick_sprite_anim(delta: float) -> void:
	if sprite == null or sprite.hframes <= 1:
		return
	_anim_accum += delta * _anim_fps
	var steps: int = int(floorf(_anim_accum))
	if steps <= 0:
		return
	_anim_accum -= float(steps)
	var next_frame: int = sprite.frame + steps
	if _anim_loop:
		sprite.frame = next_frame % sprite.hframes
	else:
		sprite.frame = mini(next_frame, sprite.hframes - 1)


func _physics_process(delta: float) -> void:
	if state in [BaseState.WINDUP, BaseState.ATTACK, BaseState.SPECIAL]:
		mark_engaged(2.0)
	elif is_in_group("bosses") and not bool(get("is_descending_from_statue")) and health != null and not health.is_dead():
		mark_engaged(2.0)
	if engagement_linger_timer > 0.0:
		engagement_linger_timer = maxf(0.0, engagement_linger_timer - delta)
	if _callout_timer > 0.0 and _callout_label != null:
		_callout_timer = maxf(0.0, _callout_timer - delta)
		_callout_label.position.y -= 18.0 * delta
		if _callout_timer <= 0.0:
			_callout_label.visible = false
	if _callout_label != null and visual_pivot != null:
		_callout_label.scale.x = float(facing)

	if _time_stop_timer > 0.0:
		_time_stop_timer = maxf(0.0, _time_stop_timer - delta)
		velocity = Vector2.ZERO
		if _time_stop_timer <= 0.0 and visual_pivot != null:
			visual_pivot.modulate = Color.WHITE
		return

	if tick_common_timers(delta):
		return

	_tick_sprite_anim(delta)
	_step_ai(delta)

	move_and_slide()
	clamp_to_walkbox()
	update_jump_physics(delta)


func _step_ai(delta: float) -> void:
	match state:
		BaseState.APPROACH, BaseState.IDLE_OR_PACE:
			_ai_approach_or_pace(delta)
		BaseState.WINDUP:
			_ai_windup(delta)
		BaseState.ATTACK:
			_ai_attack(delta)
		BaseState.SPECIAL:
			_ai_special(delta)
		BaseState.RECOVER:
			_ai_recover(delta)
		BaseState.HITSTUN:
			_ai_hitstun(delta)
		BaseState.KNOCKDOWN:
			_ai_knockdown(delta)
		BaseState.DEAD:
			_ai_dead(delta)


func _ai_approach_or_pace(delta: float) -> void:
	var target_hero: FighterBase = _find_target()
	if target_hero == null:
		velocity = Vector2.ZERO
		_play_anim(&"idle", 8.0, true)
		return

	var mgr: AttackSlotManager = _get_slot_manager() if uses_melee_slots else null
	var slot_side: StringName = &""
	if mgr != null:
		slot_side = mgr.request_slot(self, target_hero)

	if not uses_melee_slots or slot_side != &"":
		var dest: Vector2 = mgr.get_slot_position(self, target_hero) if mgr != null else target_hero.global_position
		var dx: float = dest.x - global_position.x
		var dy: float = dest.y - global_position.y
		set_facing(target_hero.global_position.x - global_position.x)
		if absf(target_hero.global_position.x - global_position.x) <= 240.0 and absf(target_hero.global_position.y - global_position.y) <= 95.0:
			mark_engaged(2.0)
		if absf(target_hero.global_position.x - global_position.x) <= melee_engage_dx and absf(target_hero.global_position.y - global_position.y) <= melee_engage_dy:
			_enter_windup()
			return
		var move_dir := Vector2(signf(dx) if absf(dx) > 16.0 else 0.0, signf(dy) if absf(dy) > 14.0 else 0.0)
		apply_ground_movement(move_dir, 1.0)
		_play_anim(&"walk", 11.0, true)
	else:
		# Overflow melee enemy: orbit/pace on offset Z-lane at 150-220 px
		_pace_timer -= delta
		if _pace_timer <= 0.0:
			_pace_timer = _rng.randf_range(1.1, 2.0)
			_pace_dir = -_pace_dir
		var side_sign: float = -1.0 if global_position.x < target_hero.global_position.x else 1.0
		var orbit_x: float = clampf(target_hero.global_position.x + side_sign * 178.0 + _pace_dir * 42.0, walkbox_min_x + 24.0, walkbox_max_x - 24.0)
		var orbit_y: float = clampf(target_hero.global_position.y + _pace_z_offset, walkbox_min_y + 12.0, walkbox_max_y - 12.0)
		var d_orb: Vector2 = Vector2(orbit_x, orbit_y) - global_position
		set_facing(target_hero.global_position.x - global_position.x)
		if d_orb.length() > 24.0:
			apply_ground_movement(d_orb.normalized(), 0.78)
			_play_anim(&"walk", 9.0, true)
		else:
			velocity = Vector2.ZERO
			_play_anim(&"idle", 9.0, true)


func _enter_windup() -> void:
	mark_engaged(2.0)
	state = BaseState.WINDUP
	_state_timer = 0.30
	velocity = Vector2.ZERO


func _ai_windup(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		_enter_attack()


func _enter_attack() -> void:
	mark_engaged(2.0)
	state = BaseState.ATTACK
	_state_timer = 0.16


func _ai_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		if melee_hitbox != null:
			melee_hitbox.deactivate()
		_release_my_slot()
		state = BaseState.RECOVER
		_state_timer = 0.42
		_play_anim(&"idle", 8.0, true)


func _ai_special(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = BaseState.APPROACH


func _ai_recover(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = BaseState.APPROACH


func _ai_hitstun(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1760.0 * delta)
	hitstun_timer -= delta
	if hitstun_timer <= 0.0:
		state = BaseState.APPROACH
		velocity = Vector2.ZERO


func _ai_knockdown(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 960.0 * delta)
	if is_grounded():
		knockdown_timer -= delta
		if knockdown_timer <= 0.0:
			is_knocked_down = false
			if visual_pivot != null:
				visual_pivot.rotation = 0.0
			state = BaseState.APPROACH


func _ai_dead(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1040.0 * delta)
	_state_timer -= delta
	modulate.a = clampf(_state_timer / 0.35, 0.0, 1.0)
	if _state_timer <= 0.0:
		queue_free()


func on_landed() -> void:
	super.on_landed()
	if state == BaseState.KNOCKDOWN and knockback_velocity.length() > 140.0:
		z_velocity = 280.0
		knockback_velocity *= 0.45


func _can_parry_incoming(attacker_hitbox: Hitbox, data: AttackData) -> bool:
	return false


func _on_parry_triggered(_attacker_hitbox: Hitbox, _data: AttackData) -> void:
	pass


func _on_hurtbox_hit_received(attacker_hitbox: Hitbox, data: AttackData) -> void:
	if state == BaseState.DEAD or state == BaseState.KNOCKDOWN:
		return

	if _can_parry_incoming(attacker_hitbox, data):
		_on_parry_triggered(attacker_hitbox, data)
		return

	if melee_hitbox != null:
		melee_hitbox.deactivate()
	_release_my_slot()

	if health != null:
		health.take_damage(data.damage)
	trigger_hit_flash()
	mark_engaged(2.0)

	var dir_x: float = 1.0
	if attacker_hitbox != null and attacker_hitbox.owner_fighter != null:
		dir_x = 1.0 if global_position.x >= attacker_hitbox.owner_fighter.global_position.x else -1.0
	set_facing(-dir_x)

	if health != null and health.is_dead():
		return

	if data.causes_knockdown:
		state = BaseState.KNOCKDOWN
		is_knocked_down = true
		knockdown_timer = 0.85
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)
		z_velocity = maxf(460.0, data.knockback.y)
		_play_anim(&"knockdown", 11.0, false)
	else:
		state = BaseState.HITSTUN
		hitstun_timer = data.hitstun
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)
		_play_anim(&"hurt", 12.0, false)


func _on_health_changed(current: int, maximum: int) -> void:
	if hp_bar_fill == null or maximum <= 0:
		return
	var ratio: float = clampf(float(current) / float(maximum), 0.0, 1.0)
	hp_bar_fill.size.x = roundf(62.0 * ratio)


func _on_health_died() -> void:
	_release_my_slot()
	mark_engaged(2.0)
	if melee_hitbox != null:
		melee_hitbox.deactivate()
	if hurtbox != null:
		hurtbox.invulnerable = true
	state = BaseState.DEAD
	is_knocked_down = true
	_state_timer = 0.40
	z_velocity = 380.0
	_play_anim(&"knockdown", 12.0, false)
	if drops_relic_on_ko and RELIC_SCENE != null and get_parent() != null:
		var relic: RelicPickup = RELIC_SCENE.instantiate() as RelicPickup
		if relic != null:
			relic.position = position
			get_parent().call_deferred("add_child", relic)
