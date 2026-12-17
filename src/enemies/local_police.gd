class_name LocalPoliceEnemy
extends EnemyBase

## 100 HP slow-striding patrol officer: blows whistle ("FWEET!") to rally allies, fires jumpable shots, and drops an Armor Relic on KO.

const BULLET_SCRIPT: GDScript = preload("res://src/vfx/police_bullet.gd")

var _action_cooldown: float = 1.5
var _shot_fired: bool = false
var _doing_whistle: bool = false


func _ready() -> void:
	uses_melee_slots = false
	base_move_speed = 125.0
	drops_relic_on_ko = true
	super._ready()
	_action_cooldown = _rng.randf_range(1.1, 2.0)


func _load_anim_sheets() -> void:
	_anim_sheets = {
		&"idle": preload("res://assets/sprites/enemies/local_police/idle.png"),
		&"walk": preload("res://assets/sprites/enemies/local_police/walk.png"),
		&"whistle": preload("res://assets/sprites/enemies/local_police/whistle.png"),
		&"shoot": preload("res://assets/sprites/enemies/local_police/shoot.png"),
		&"hurt": preload("res://assets/sprites/enemies/local_police/hurt.png"),
		&"knockdown": preload("res://assets/sprites/enemies/local_police/knockdown.png"),
	}


func _ai_approach_or_pace(delta: float) -> void:
	_action_cooldown = maxf(0.0, _action_cooldown - delta)
	var target_hero: FighterBase = _find_target()
	if target_hero == null:
		velocity = Vector2.ZERO
		_play_anim(&"idle", 7.0, true)
		return

	var dx: float = target_hero.global_position.x - global_position.x
	var dy: float = target_hero.global_position.y - global_position.y
	var abs_dx: float = absf(dx)
	set_facing(dx)

	if abs_dx >= 280.0 and abs_dx <= 760.0 and absf(dy) <= 44.0 and _action_cooldown <= 0.0:
		if _rng.randf() < 0.38:
			_start_whistle()
		else:
			_start_shoot()
		return

	var move_dir := Vector2.ZERO
	if abs_dx < 260.0:
		move_dir.x = -signf(dx)
	elif abs_dx > 540.0:
		move_dir.x = signf(dx)
	if absf(dy) > 22.0:
		move_dir.y = signf(dy)

	if move_dir != Vector2.ZERO:
		apply_ground_movement(move_dir, 1.0)
		_play_anim(&"walk", 8.0, true)
	else:
		velocity = Vector2.ZERO
		_play_anim(&"idle", 7.0, true)


func _start_whistle() -> void:
	state = BaseState.SPECIAL
	_doing_whistle = true
	_state_timer = 0.68
	velocity = Vector2.ZERO
	_play_anim(&"whistle", 12.0, false)
	show_callout("FWEET! ¡ALTO!", Color(0.75, 1.0, 0.25, 1.0), 1.0)
	GameAudio.play_sfx(&"enemy_police_whistle", 0.5, 0.02, 250)
	if get_tree() != null:
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			if node is EnemyBase and node != self:
				(node as EnemyBase).set_hurry_up(true)


func _start_shoot() -> void:
	state = BaseState.ATTACK
	_doing_whistle = false
	_shot_fired = false
	_state_timer = 0.56
	velocity = Vector2.ZERO
	_play_anim(&"shoot", 15.0, false)
	show_callout("¡QUIETO!", Color(1.0, 0.88, 0.3, 1.0), 0.7)
	GameAudio.play_enemy_sentence(&"enemy_police_halt", 0.5, 0.02)


func _ai_special(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		_action_cooldown = _rng.randf_range(2.0, 3.0)
		state = BaseState.RECOVER
		_state_timer = 0.40
		_play_anim(&"idle", 7.0, true)


func _ai_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if not _shot_fired and _state_timer <= 0.30:
		_shot_fired = true
		_fire_bullet()
	if _state_timer <= 0.0:
		_action_cooldown = _rng.randf_range(2.0, 3.0)
		state = BaseState.RECOVER
		_state_timer = 0.45
		_play_anim(&"idle", 7.0, true)


func _fire_bullet() -> void:
	if get_parent() == null:
		return
	var bullet := BULLET_SCRIPT.new() as PoliceBulletProjectile
	if bullet != null:
		get_parent().add_child(bullet)
		bullet.setup(self, global_position + Vector2(float(facing) * 48.0, 0.0), facing, 14)
		GameAudio.play_sfx(&"enemy_police_shot", 0.5, 0.04, 120)
