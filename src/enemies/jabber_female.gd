class_name JabberFemaleEnemy
extends EnemyBase

## 90 HP agile Z-lane leaper ("La Choni"): intense gabber footwork, angry rant taunts, and airborne Z-lane dive-kick.

var _dive_data: AttackData = null
var _dive_cooldown: float = 1.6
var _taunt_cooldown: float = 2.4
var _dive_vel: Vector2 = Vector2.ZERO
var _is_diving: bool = false


func _ready() -> void:
	uses_melee_slots = false
	base_move_speed = 265.0
	super._ready()
	_dive_data = AttackData.new()
	_dive_data.attack_name = &"choni_divekick"
	_dive_data.damage = 14
	_dive_data.knockback = Vector2(260.0, 220.0)
	_dive_data.hitstun = 0.28
	_dive_data.hitstop_frames = 4
	_dive_data.z_tolerance = 56.0
	_dive_data.z_height_min = 0.0
	_dive_data.z_height_max = 190.0
	_dive_data.causes_knockdown = true


func _load_anim_sheets() -> void:
	_anim_sheets = {
		&"idle": preload("res://assets/sprites/enemies/jabber_female/idle.png"),
		&"walk": preload("res://assets/sprites/enemies/jabber_female/walk.png"),
		&"taunt": preload("res://assets/sprites/enemies/jabber_female/taunt.png"),
		&"jump_dive": preload("res://assets/sprites/enemies/jabber_female/jump_dive.png"),
		&"hurt": preload("res://assets/sprites/enemies/jabber_female/hurt.png"),
		&"knockdown": preload("res://assets/sprites/enemies/jabber_female/knockdown.png"),
	}


func _ai_approach_or_pace(delta: float) -> void:
	_dive_cooldown = maxf(0.0, _dive_cooldown - delta)
	_taunt_cooldown = maxf(0.0, _taunt_cooldown - delta)
	var target_hero: FighterBase = _find_target()
	if target_hero == null:
		velocity = Vector2.ZERO
		_play_anim(&"idle", 11.0, true)
		return

	var dx: float = target_hero.global_position.x - global_position.x
	var abs_dx: float = absf(dx)
	set_facing(dx)

	if abs_dx >= 170.0 and abs_dx <= 390.0 and _dive_cooldown <= 0.0 and is_grounded():
		_start_dive_kick(target_hero.global_position)
		return

	if abs_dx > 180.0 and _taunt_cooldown <= 0.0 and is_grounded():
		_enter_angry_taunt()
		return

	var target_lane_y: float = clampf(target_hero.global_position.y + _pace_z_offset, walkbox_min_y + 16.0, walkbox_max_y - 16.0)
	var desired_x: float = target_hero.global_position.x + (-240.0 if dx > 0.0 else 240.0)
	var delta_vec := Vector2(desired_x - global_position.x, target_lane_y - global_position.y)
	if delta_vec.length() > 28.0:
		apply_ground_movement(delta_vec.normalized(), 1.0)
		_play_anim(&"walk", 14.0, true)
	else:
		velocity = Vector2.ZERO
		_play_anim(&"idle", 12.0, true)


func _enter_angry_taunt() -> void:
	state = BaseState.SPECIAL
	_state_timer = 0.65
	_taunt_cooldown = _rng.randf_range(2.8, 4.4)
	velocity = Vector2.ZERO
	_play_anim(&"taunt", 14.0, false)
	show_callout("#@!& ¡QUÉ MIRAS!", Color(1.0, 0.45, 0.82, 1.0), 0.9)
	GameAudio.play_enemy_sentence(&"enemy_female_yell", 0.5, 0.03)


func _ai_special(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = BaseState.APPROACH


func _start_dive_kick(target_pos: Vector2) -> void:
	state = BaseState.ATTACK
	_is_diving = true
	_state_timer = 0.72
	_dive_cooldown = _rng.randf_range(2.0, 3.2)
	var flight_t: float = 0.52
	_dive_vel = (target_pos - global_position) / flight_t
	_dive_vel.x = clampf(_dive_vel.x, -640.0, 640.0)
	_dive_vel.y = clampf(_dive_vel.y, -280.0, 280.0)
	z_velocity = 740.0
	_play_anim(&"jump_dive", 14.0, false)
	GameAudio.play_sfx(&"enemy_female_kick", -1.0, 0.05, 120)
	if melee_hitbox != null:
		melee_hitbox.activate(_dive_data)


func _ai_attack(delta: float) -> void:
	velocity = _dive_vel
	_state_timer -= delta
	if (_state_timer <= 0.0 or (is_grounded() and z_height <= 0.0 and _state_timer < 0.55)):
		if melee_hitbox != null:
			melee_hitbox.deactivate()
		_is_diving = false
		velocity = Vector2.ZERO
		state = BaseState.RECOVER
		_state_timer = 0.36
		_play_anim(&"idle", 11.0, true)
