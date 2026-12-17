class_name KnifeDuelistEnemy
extends EnemyBase

## 140 HP fast dual-dagger fighter: screams & swears loudly, parries frontal light hits, and unleashes rapid twin-blade flurries.

const HIT_SPARK_SCRIPT: GDScript = preload("res://src/core/hit_spark.gd")

var _slash_1: AttackData = null
var _slash_2: AttackData = null
var _second_hit_fired: bool = false
var _scream_cooldown: float = 1.6
var _guard_broken_timer: float = 0.0


func _ready() -> void:
	uses_melee_slots = true
	base_move_speed = 325.0
	melee_engage_dx = 96.0
	super._ready()

	_slash_1 = AttackData.new()
	_slash_1.attack_name = &"dagger_slash_1"
	_slash_1.damage = 10
	_slash_1.knockback = Vector2(140.0, 0.0)
	_slash_1.hitstun = 0.20
	_slash_1.hitstop_frames = 2
	_slash_1.z_tolerance = 52.0

	_slash_2 = AttackData.new()
	_slash_2.attack_name = &"dagger_slash_2"
	_slash_2.damage = 12
	_slash_2.knockback = Vector2(240.0, 0.0)
	_slash_2.hitstun = 0.26
	_slash_2.hitstop_frames = 4
	_slash_2.z_tolerance = 52.0


func _load_anim_sheets() -> void:
	_anim_sheets = {
		&"idle": preload("res://assets/sprites/enemies/knife_duelist/idle.png"),
		&"walk": preload("res://assets/sprites/enemies/knife_duelist/walk.png"),
		&"parry": preload("res://assets/sprites/enemies/knife_duelist/parry.png"),
		&"attack": preload("res://assets/sprites/enemies/knife_duelist/attack.png"),
		&"hurt": preload("res://assets/sprites/enemies/knife_duelist/hurt.png"),
		&"knockdown": preload("res://assets/sprites/enemies/knife_duelist/knockdown.png"),
	}


func _ai_approach_or_pace(delta: float) -> void:
	if _guard_broken_timer > 0.0:
		_guard_broken_timer = maxf(0.0, _guard_broken_timer - delta)
	_scream_cooldown = maxf(0.0, _scream_cooldown - delta)
	super._ai_approach_or_pace(delta)
	if _scream_cooldown <= 0.0 and state == BaseState.APPROACH:
		_scream_cooldown = _rng.randf_range(2.4, 4.0)
		var lines: Array[String] = ["#@!&", "¡AY VA LA OSTIA!", "¡TE RAJO!"]
		show_callout(lines[_rng.randi_range(0, lines.size() - 1)], Color(1.0, 0.42, 0.32, 1.0), 0.9)
		GameAudio.play_voice(&"enemy_duelist_scream", 0.0, 0.06, 300)


func _enter_windup() -> void:
	state = BaseState.WINDUP
	_state_timer = 0.22
	velocity = Vector2.ZERO
	_play_anim(&"idle", 14.0, true)


func _enter_attack() -> void:
	state = BaseState.ATTACK
	_state_timer = 0.42
	_second_hit_fired = false
	_play_anim(&"attack", 18.0, false)
	GameAudio.play_sfx(&"enemy_duelist_slash", -1.0, 0.05, 90)
	if melee_hitbox != null:
		melee_hitbox.activate(_slash_1)


func _ai_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if not _second_hit_fired and _state_timer <= 0.22:
		_second_hit_fired = true
		if melee_hitbox != null:
			melee_hitbox.deactivate()
			melee_hitbox.activate(_slash_2)
	if _state_timer <= 0.0:
		if melee_hitbox != null:
			melee_hitbox.deactivate()
		_release_my_slot()
		state = BaseState.RECOVER
		_state_timer = 0.36
		_play_anim(&"idle", 12.0, true)


func _can_parry_incoming(attacker_hitbox: Hitbox, data: AttackData) -> bool:
	if _guard_broken_timer > 0.0:
		return false
	if state in [BaseState.HITSTUN, BaseState.KNOCKDOWN, BaseState.DEAD, BaseState.ATTACK]:
		return false
	if data.is_guard_break or data.causes_knockdown:
		return false
	if data.attack_name in [&"sacred_beam", &"triforce_pulse", &"solo_ultimate", &"special_35", &"void_vortex"]:
		return false
	if attacker_hitbox != null and attacker_hitbox.owner_fighter != null:
		var attacker_pos: Vector2 = attacker_hitbox.owner_fighter.global_position
		var in_front: bool = (attacker_pos.x >= global_position.x) if facing > 0 else (attacker_pos.x <= global_position.x)
		return in_front
	return false


func _on_parry_triggered(attacker_hitbox: Hitbox, _data: AttackData) -> void:
	state = BaseState.SPECIAL
	_state_timer = 0.34
	velocity = Vector2.ZERO
	_play_anim(&"parry", 15.0, false)
	show_callout("CLANG! #@!&", Color(0.55, 0.94, 1.0, 1.0), 0.7)
	GameAudio.play_sfx(&"enemy_parry_clang", 0.5, 0.04, 80)
	if get_parent() != null:
		var spark: Node2D = HIT_SPARK_SCRIPT.spawn(get_parent(), global_position + Vector2(float(facing) * 34.0, -110.0), false)
		if spark != null:
			spark.modulate = Color(0.65, 0.95, 1.0, 1.0)
	if attacker_hitbox != null and attacker_hitbox.owner_fighter is FighterBase:
		var atk_f: FighterBase = attacker_hitbox.owner_fighter as FighterBase
		var push_dir: float = -float(facing)
		atk_f.knockback_velocity = Vector2(push_dir * 180.0, 0.0)


func _on_hurtbox_hit_received(attacker_hitbox: Hitbox, data: AttackData) -> void:
	if _can_parry_incoming(attacker_hitbox, data):
		_on_parry_triggered(attacker_hitbox, data)
		return
	if data.is_guard_break and state != BaseState.KNOCKDOWN and state != BaseState.DEAD:
		_guard_broken_timer = 1.4
		show_callout("GUARD BROKEN!", Color(1.0, 0.85, 0.24, 1.0), 1.0)
		data.hitstun = maxf(data.hitstun, 1.2)
	super._on_hurtbox_hit_received(attacker_hitbox, data)


func _ai_special(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = BaseState.APPROACH
