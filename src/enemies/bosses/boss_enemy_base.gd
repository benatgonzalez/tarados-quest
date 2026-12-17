class_name BossEnemyBase
extends EnemyBase

## Shared boss base adding statue pedestal descent, super-armor during specials, and wide boss health bars.

signal boss_defeated(boss: BossEnemyBase)
signal boss_landed_on_arena(boss: BossEnemyBase)

@export var boss_display_name: String = "BOSS"
@export var boss_scale: Vector2 = Vector2(1.54, 1.54)

var is_descending_from_statue: bool = false
var has_super_armor: bool = false

var _descent_target_pos: Vector2 = Vector2.ZERO
var _descent_start_pos: Vector2 = Vector2.ZERO
var _descent_timer: float = 0.0
var _descent_duration: float = 0.85
var _descent_callout: String = ""
var _descent_callout_color: Color = Color(1.0, 0.85, 0.3, 1.0)


func _ready() -> void:
	uses_melee_slots = false
	super._ready()
	add_to_group("bosses")
	if sprite != null:
		sprite.scale = boss_scale
	if hp_bar_fill != null and hp_bar_fill.get_parent() is ColorRect:
		var bg: ColorRect = hp_bar_fill.get_parent() as ColorRect
		bg.offset_left = -48.0
		bg.offset_right = 48.0
		bg.offset_top = -274.0
		bg.offset_bottom = -258.0
		hp_bar_fill.offset_right = 96.0
		hp_bar_fill.offset_bottom = 16.0
		hp_bar_fill.color = Color(1.0, 0.68, 0.16, 1.0)
	_on_health_changed(health.current_hp if health != null else 1, health.max_hp if health != null else 1)


func begin_pedestal_drop(
	start_ground_pos: Vector2,
	target_ground_pos: Vector2,
	start_z_height: float,
	duration: float = 0.88,
	callout: String = "",
	callout_color: Color = Color(1.0, 0.82, 0.28, 1.0)
) -> void:
	is_descending_from_statue = true
	_descent_start_pos = start_ground_pos
	_descent_target_pos = target_ground_pos
	_descent_timer = 0.0
	_descent_duration = maxf(0.25, duration)
	_descent_callout = callout
	_descent_callout_color = callout_color

	global_position = start_ground_pos
	_cached_start_z = start_z_height
	z_height = start_z_height
	z_velocity = 0.0
	velocity = Vector2.ZERO
	if target_ground_pos.x < start_ground_pos.x:
		set_facing(-1.0)
	elif target_ground_pos.x > start_ground_pos.x:
		set_facing(1.0)
	if hurtbox != null:
		hurtbox.invulnerable = true
	_play_anim(&"jump", 9.0, false)
	_sync_visuals_to_z_height()


func _physics_process(delta: float) -> void:
	if is_descending_from_statue:
		if _callout_timer > 0.0 and _callout_label != null:
			_callout_timer = maxf(0.0, _callout_timer - delta)
			_callout_label.position.y -= 18.0 * delta
			if _callout_timer <= 0.0:
				_callout_label.visible = false
		_tick_sprite_anim(delta)
		_step_pedestal_descent(delta)
		return
	super._physics_process(delta)


func _step_pedestal_descent(delta: float) -> void:
	_descent_timer += delta
	var t: float = clampf(_descent_timer / _descent_duration, 0.0, 1.0)
	var ease_t: float = 1.0 - pow(1.0 - t, 2.0)
	global_position = _descent_start_pos.lerp(_descent_target_pos, ease_t)
	var arc_lift: float = sin(t * PI) * 85.0
	z_height = lerpf(_cached_start_z, 0.0, t * t) + arc_lift * (1.0 - t)
	_sync_visuals_to_z_height()

	if t >= 1.0:
		is_descending_from_statue = false
		z_height = 0.0
		z_velocity = 0.0
		_sync_visuals_to_z_height()
		if hurtbox != null:
			hurtbox.invulnerable = false
		spawn_ground_dust(true)
		HitstopManager.add_shake(0.45)
		GameAudio.play_sfx(&"boss_victor_descend" if enemy_id == &"victor_chavarri" else &"boss_forjador_hammer", 1.0, 0.02, 150)
		if not _descent_callout.is_empty():
			show_callout(_descent_callout, _descent_callout_color, 1.4)
		_play_anim(&"idle", 9.0, true)
		state = BaseState.APPROACH
		mark_engaged(2.0)
		boss_landed_on_arena.emit(self)


var _cached_start_z: float = 280.0


func _play_anim(anim_name: StringName, fps: float = 10.0, loop: bool = true) -> void:
	super._play_anim(anim_name, fps, loop)
	if sprite != null:
		sprite.scale = boss_scale


func _on_health_changed(current: int, maximum: int) -> void:
	if hp_bar_fill == null or maximum <= 0:
		return
	var ratio: float = clampf(float(current) / float(maximum), 0.0, 1.0)
	hp_bar_fill.size.x = roundf(96.0 * ratio)


func _on_hurtbox_hit_received(attacker_hitbox: Hitbox, data: AttackData) -> void:
	if state == BaseState.DEAD or state == BaseState.KNOCKDOWN or is_descending_from_statue:
		return
	if has_super_armor:
		if health != null:
			health.take_damage(data.damage)
		trigger_hit_flash()
		mark_engaged(2.0)
		return
	var filtered: AttackData = data
	if data != null and data.attack_name in [&"espresso_dash_thrust", &"shoulder_check_cleave", &"slide_tackle_slash", &"smoke_step_palm"]:
		filtered = data.duplicate() as AttackData
		filtered.causes_knockdown = false
	super._on_hurtbox_hit_received(attacker_hitbox, filtered)


func _on_health_died() -> void:
	has_super_armor = false
	super._on_health_died()
	boss_defeated.emit(self)
