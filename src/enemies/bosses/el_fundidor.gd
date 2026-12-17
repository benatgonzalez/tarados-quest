class_name ElFundidorBoss
extends BossEnemyBase

## Phase 1 agile oxidized-bronze polearm boss: long-reach smelter lance lunges and high-arcing vault dives.

var _lance_attack: AttackData = null
var _vault_attack: AttackData = null
var _special_cooldown: float = 3.2
var _vault_vel: Vector2 = Vector2.ZERO
var _vault_landed: bool = false
var _vault_did_dive: bool = false

@onready var vault_hitbox: Hitbox = get_node_or_null("GroundHitboxes/VaultHitbox") as Hitbox


func _ready() -> void:
	boss_display_name = "EL FUNDIDOR"
	boss_scale = Vector2(1.74, 1.74)
	super._ready()

	_lance_attack = AttackData.new()
	_lance_attack.attack_name = &"fundidor_lance"
	_lance_attack.damage = 24
	_lance_attack.knockback = Vector2(260.0, 0.0)
	_lance_attack.hitstun = 0.24
	_lance_attack.hitstop_frames = 4
	_lance_attack.z_tolerance = 52.0

	_vault_attack = AttackData.new()
	_vault_attack.attack_name = &"fundidor_vault_plunge"
	_vault_attack.damage = 30
	_vault_attack.knockback = Vector2(280.0, 260.0)
	_vault_attack.causes_knockdown = true
	_vault_attack.hitstun = 0.30
	_vault_attack.hitstop_frames = 5
	_vault_attack.z_tolerance = 72.0


func _load_anim_sheets() -> void:
	_anim_sheets = {
		&"idle": preload("res://assets/sprites/bosses/el_fundidor/idle.png"),
		&"walk": preload("res://assets/sprites/bosses/el_fundidor/walk.png"),
		&"attack": preload("res://assets/sprites/bosses/el_fundidor/attack_1.png"),
		&"special": preload("res://assets/sprites/bosses/el_fundidor/special.png"),
		&"jump": preload("res://assets/sprites/bosses/el_fundidor/jump.png"),
		&"hurt": preload("res://assets/sprites/bosses/el_fundidor/hurt.png"),
		&"knockdown": preload("res://assets/sprites/bosses/el_fundidor/knockdown.png"),
	}


func _ai_approach_or_pace(delta: float) -> void:
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	super._ai_approach_or_pace(delta)
	if state == BaseState.APPROACH and _special_cooldown <= 0.0:
		var t: FighterBase = _find_target()
		if t != null:
			var dist: float = global_position.distance_to(t.global_position)
			if dist >= 165.0 and dist <= 470.0:
				_enter_vault_dive(t)


func _enter_windup() -> void:
	state = BaseState.WINDUP
	_state_timer = 0.28
	velocity = Vector2.ZERO
	_play_anim(&"idle", 12.0, true)


func _enter_attack() -> void:
	state = BaseState.ATTACK
	_state_timer = 0.42
	_play_anim(&"attack", 18.0, false)
	GameAudio.play_sfx(&"boss_fundidor_lance", 0.5, 0.04, 120)
	if melee_hitbox != null:
		melee_hitbox.activate(_lance_attack)


func _ai_attack(delta: float) -> void:
	velocity = Vector2(float(facing) * 260.0, 0.0) if _state_timer > 0.18 else Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		if melee_hitbox != null:
			melee_hitbox.deactivate()
		state = BaseState.RECOVER
		_state_timer = 0.36
		_play_anim(&"idle", 10.0, true)


func _enter_vault_dive(target_hero: FighterBase) -> void:
	state = BaseState.SPECIAL
	_state_timer = 1.05
	_vault_landed = false
	_vault_did_dive = false
	_special_cooldown = _rng.randf_range(3.8, 5.0)
	has_super_armor = true

	var dest: Vector2 = Vector2(
		clampf(target_hero.global_position.x - float(facing) * 44.0, walkbox_min_x + 30.0, walkbox_max_x - 30.0),
		clampf(target_hero.global_position.y, walkbox_min_y + 12.0, walkbox_max_y - 12.0)
	)
	set_facing(target_hero.global_position.x - global_position.x)
	var flight_time: float = 0.56
	_vault_vel = (dest - global_position) / flight_time
	z_velocity = 820.0
	_play_anim(&"special", 11.0, false)
	GameAudio.play_sfx(&"jump_whoosh", 0.0, 0.04, 150)
	show_callout("¡POR PORTU!", Color(0.45, 0.92, 0.85, 1.0), 0.95)
	GameAudio.play_enemy_sentence(&"boss_fundidor_line", 1.0, 0.02)


func _ai_special(delta: float) -> void:
	_state_timer -= delta
	if not _vault_did_dive:
		velocity = _vault_vel
		if z_height <= 12.0 and z_velocity <= 0.0 and _state_timer < 0.82:
			_vault_did_dive = true
			velocity = Vector2.ZERO
			if vault_hitbox != null:
				vault_hitbox.activate(_vault_attack)
			spawn_ground_dust(true)
			HitstopManager.add_shake(0.35)
			GameAudio.play_sfx(&"boss_forjador_hammer", 0.5, 0.03, 150)
	elif not _vault_landed:
		velocity = Vector2.ZERO
		if _state_timer <= 0.25:
			_vault_landed = true
			if vault_hitbox != null:
				vault_hitbox.deactivate()

	if _state_timer <= 0.0:
		if vault_hitbox != null:
			vault_hitbox.deactivate()
		has_super_armor = false
		state = BaseState.RECOVER
		_state_timer = 0.34
		_play_anim(&"idle", 10.0, true)


func _on_health_died() -> void:
	if vault_hitbox != null:
		vault_hitbox.deactivate()
	super._on_health_died()
