class_name GreyboxGrunt
extends FighterBase

## 100 HP Stage 1 greybox enemy with Z-depth combat, hitstun, and knockback/knockdown states.

enum State {
	CHASE,
	WINDUP,
	ATTACK,
	RECOVER,
	HITSTUN,
	KNOCKDOWN,
	DEAD,
}

@export var aggro_enabled: bool = true

var state: State = State.CHASE
var _state_timer: float = 0.0
var _time_stop_timer: float = 0.0
var _target: FighterBase = null
var _attack_data: AttackData = null

@onready var melee_hitbox: Hitbox = $GroundHitboxes/MeleeHitbox
@onready var body_rect: ColorRect = $VisualPivot/BodyRect
@onready var attack_visual: ColorRect = $VisualPivot/AttackVisual
@onready var hp_bar_fill: ColorRect = $VisualPivot/HpBarBg/HpBarFill


func _ready() -> void:
	super._ready()
	add_to_group("enemies")
	move_speed_x = 256.0
	_attack_data = AttackData.new()
	_attack_data.attack_name = &"grunt_punch"
	_attack_data.damage = 8
	_attack_data.knockback = Vector2(220.0, 0.0)
	_attack_data.hitstun = 0.22
	_attack_data.hitstop_frames = 3
	_attack_data.z_tolerance = 56.0

	if hurtbox != null:
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if health != null:
		health.health_changed.connect(_on_health_changed)
		health.died.connect(_on_health_died)
		_on_health_changed(health.current_hp, health.max_hp)


func freeze_in_time(duration: float) -> void:
	if state == State.DEAD or duration <= 0.0:
		return
	_time_stop_timer = maxf(_time_stop_timer, duration)
	if melee_hitbox != null:
		melee_hitbox.deactivate()
	if attack_visual != null:
		attack_visual.visible = false
	if visual_pivot != null:
		visual_pivot.modulate = Color(1.0, 0.88, 0.35, 1.0)


func unfreeze_from_time() -> void:
	_time_stop_timer = 0.0
	hitstop_timer = 0.0
	if visual_pivot != null:
		visual_pivot.modulate = Color.WHITE


func is_frozen_in_time() -> bool:
	return _time_stop_timer > 0.0


func _physics_process(delta: float) -> void:
	if _time_stop_timer > 0.0:
		_time_stop_timer = maxf(0.0, _time_stop_timer - delta)
		velocity = Vector2.ZERO
		if _time_stop_timer <= 0.0 and visual_pivot != null:
			visual_pivot.modulate = Color.WHITE
		return

	if tick_common_timers(delta):
		return

	match state:
		State.CHASE:
			_handle_chase_state()
		State.WINDUP:
			_handle_windup_state(delta)
		State.ATTACK:
			_handle_attack_state(delta)
		State.RECOVER:
			_handle_recover_state(delta)
		State.HITSTUN:
			_handle_hitstun_state(delta)
		State.KNOCKDOWN:
			_handle_knockdown_state(delta)
		State.DEAD:
			_handle_dead_state(delta)

	move_and_slide()
	clamp_to_walkbox()
	update_jump_physics(delta)


func _find_target() -> FighterBase:
	if _target != null and is_instance_valid(_target) and _target.health != null and not _target.health.is_dead():
		return _target
	var best: FighterBase = null
	var best_dist: float = INF
	if get_tree() != null:
		for node: Node in get_tree().get_nodes_in_group("players"):
			if node is FighterBase and node != self:
				var fighter: FighterBase = node as FighterBase
				if fighter.health != null and fighter.health.is_dead():
					continue
				var dist: float = global_position.distance_squared_to(fighter.global_position)
				if dist < best_dist:
					best_dist = dist
					best = fighter
	if best == null:
		var parent_node: Node = get_parent()
		if parent_node != null:
			for child: Node in parent_node.get_children():
				if child is FighterBase and child != self and not (child is GreyboxGrunt):
					var fighter: FighterBase = child as FighterBase
					var dist: float = global_position.distance_squared_to(fighter.global_position)
					if dist < best_dist:
						best_dist = dist
						best = fighter
	_target = best
	return _target


func _handle_chase_state() -> void:
	if not aggro_enabled:
		velocity = Vector2.ZERO
		return
	var target_hero: FighterBase = _find_target()
	if target_hero == null:
		velocity = Vector2.ZERO
		return

	var dx: float = target_hero.global_position.x - global_position.x
	var dy: float = target_hero.global_position.y - global_position.y
	set_facing(dx)

	if absf(dx) <= 92.0 and absf(dy) <= 32.0:
		state = State.WINDUP
		_state_timer = 0.35
		velocity = Vector2.ZERO
		if body_rect != null:
			body_rect.color = Color(1.0, 0.65, 0.25, 1.0)
		return

	var move_dir: Vector2 = Vector2.ZERO
	if absf(dx) > 80.0:
		move_dir.x = signf(dx)
	if absf(dy) > 26.0:
		move_dir.y = signf(dy)
	apply_ground_movement(move_dir, 1.0)


func _handle_windup_state(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = State.ATTACK
		_state_timer = 0.15
		if body_rect != null:
			body_rect.color = Color(0.82, 0.2, 0.22, 1.0)
		if attack_visual != null:
			attack_visual.visible = true
		if melee_hitbox != null:
			melee_hitbox.activate(_attack_data)


func _handle_attack_state(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		if melee_hitbox != null:
			melee_hitbox.deactivate()
		if attack_visual != null:
			attack_visual.visible = false
		state = State.RECOVER
		_state_timer = 0.45


func _handle_recover_state(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = State.CHASE


func _handle_hitstun_state(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1760.0 * delta)
	hitstun_timer -= delta
	if hitstun_timer <= 0.0:
		state = State.CHASE
		velocity = Vector2.ZERO


func _handle_knockdown_state(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 960.0 * delta)
	if is_grounded():
		knockdown_timer -= delta
		if knockdown_timer <= 0.0:
			is_knocked_down = false
			if visual_pivot != null:
				visual_pivot.rotation = 0.0
			state = State.CHASE


func _handle_dead_state(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1040.0 * delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		queue_free()


func on_landed() -> void:
	super.on_landed()
	if state == State.KNOCKDOWN and knockback_velocity.length() > 140.0:
		z_velocity = 300.0
		knockback_velocity *= 0.45


func _on_hurtbox_hit_received(attacker_hitbox: Hitbox, data: AttackData) -> void:
	if state == State.DEAD or state == State.KNOCKDOWN:
		return
	if melee_hitbox != null:
		melee_hitbox.deactivate()
	if attack_visual != null:
		attack_visual.visible = false
	if body_rect != null:
		body_rect.color = Color(0.82, 0.2, 0.22, 1.0)

	if health != null:
		health.take_damage(data.damage)
	trigger_hit_flash()

	var dir_x: float = 1.0
	if attacker_hitbox != null and attacker_hitbox.owner_fighter != null:
		dir_x = 1.0 if global_position.x >= attacker_hitbox.owner_fighter.global_position.x else -1.0
	set_facing(-dir_x)

	if health != null and health.is_dead():
		return

	if data.causes_knockdown:
		state = State.KNOCKDOWN
		is_knocked_down = true
		knockdown_timer = 0.85
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)
		z_velocity = maxf(520.0, data.knockback.y)
		if visual_pivot != null:
			visual_pivot.rotation = deg_to_rad(90.0 * dir_x)
	else:
		state = State.HITSTUN
		hitstun_timer = data.hitstun
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)


func _on_health_changed(current: int, maximum: int) -> void:
	if hp_bar_fill == null or maximum <= 0:
		return
	var ratio: float = clampf(float(current) / float(maximum), 0.0, 1.0)
	hp_bar_fill.size.x = roundf(62.0 * ratio)


func _on_health_died() -> void:
	state = State.DEAD
	is_knocked_down = true
	_state_timer = 0.25
	z_velocity = 440.0
	if visual_pivot != null:
		visual_pivot.rotation = deg_to_rad(90.0)
