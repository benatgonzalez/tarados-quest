class_name DrunkThrowerEnemy
extends EnemyBase

## 85 HP tipsy ranged bottle-thrower: staggers drunkenly across Z-lanes, takes a swig, then lobs an arc bottle.

const BOTTLE_SCRIPT: GDScript = preload("res://src/vfx/thrown_bottle.gd")

var _wobble_t: float = 0.0
var _throw_cooldown: float = 1.4
var _bottle_released: bool = false
var _drink_phase: bool = false


func _ready() -> void:
	uses_melee_slots = false
	base_move_speed = 165.0
	super._ready()
	_throw_cooldown = _rng.randf_range(0.8, 1.8)


func _load_anim_sheets() -> void:
	_anim_sheets = {
		&"idle": preload("res://assets/sprites/enemies/drunk_thrower/idle.png"),
		&"walk": preload("res://assets/sprites/enemies/drunk_thrower/walk.png"),
		&"drink": preload("res://assets/sprites/enemies/drunk_thrower/drink.png"),
		&"throw": preload("res://assets/sprites/enemies/drunk_thrower/throw.png"),
		&"hurt": preload("res://assets/sprites/enemies/drunk_thrower/hurt.png"),
		&"knockdown": preload("res://assets/sprites/enemies/drunk_thrower/knockdown.png"),
	}


func _ai_approach_or_pace(delta: float) -> void:
	_wobble_t += delta
	_throw_cooldown = maxf(0.0, _throw_cooldown - delta)
	var target_hero: FighterBase = _find_target()
	if target_hero == null:
		velocity = Vector2.ZERO
		_play_anim(&"idle", 7.0, true)
		return

	var dx: float = target_hero.global_position.x - global_position.x
	var abs_dx: float = absf(dx)
	set_facing(dx)

	if abs_dx >= 230.0 and abs_dx <= 680.0 and _throw_cooldown <= 0.0:
		_enter_drink_then_throw()
		return

	var move_dir := Vector2.ZERO
	if abs_dx < 210.0:
		move_dir.x = -signf(dx)
	elif abs_dx > 520.0:
		move_dir.x = signf(dx)
	else:
		move_dir.x = sin(_wobble_t * 2.2) * 0.45

	# Completely drunk Z-lane wobble
	move_dir.y = sin(_wobble_t * 3.4 + float(get_instance_id() % 7)) * 0.85
	apply_ground_movement(move_dir, 1.0)
	_play_anim(&"walk", 8.5, true)


func _enter_drink_then_throw() -> void:
	state = BaseState.SPECIAL
	_drink_phase = true
	_state_timer = 0.62
	velocity = Vector2.ZERO
	_play_anim(&"drink", 12.0, false)
	show_callout("*GULP*", Color(0.55, 0.95, 0.45, 1.0), 0.75)
	GameAudio.play_enemy_sentence(&"enemy_drunk_glug", 0.5, 0.03)


func _ai_special(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = BaseState.ATTACK
		_state_timer = 0.46
		_bottle_released = false
		_play_anim(&"throw", 15.0, false)


func _ai_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if not _bottle_released and _state_timer <= 0.28:
		_bottle_released = true
		_spawn_bottle()
	if _state_timer <= 0.0:
		_throw_cooldown = _rng.randf_range(2.0, 3.0)
		state = BaseState.RECOVER
		_state_timer = 0.45
		_play_anim(&"idle", 7.0, true)


func _spawn_bottle() -> void:
	if get_parent() == null:
		return
	var target_hero: FighterBase = _find_target()
	var target_pos: Vector2 = target_hero.global_position if target_hero != null else (global_position + Vector2(float(facing) * 340.0, 0.0))
	var bottle := BOTTLE_SCRIPT.new() as ThrownBottleProjectile
	if bottle != null:
		get_parent().add_child(bottle)
		bottle.setup(self, global_position + Vector2(float(facing) * 42.0, 0.0), target_pos, 12)
		GameAudio.play_sfx(&"enemy_bottle_throw", -1.0, 0.05, 100)
