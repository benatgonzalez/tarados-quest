class_name VictorChavarriBoss
extends BossEnemyBase

## Phase 2 finale boss: Golden-Bronze Iron Baron with cane saber slashes, blitz dashes, and falling molten iron ingots.

const INGOT_SCENE: GDScript = preload("res://src/vfx/molten_ingot.gd")
const FOUNDRY_VFX_SCRIPT: GDScript = preload("res://src/vfx/victor_foundry_vfx.gd")

enum BaronPattern {
	NONE,
	DASH_WINDUP,
	DASH_BLITZ,
	INGOT_SUMMON,
	BARON_PROMENADE_SWEEP,
	BARON_RIPOSTE_LUNGE,
	FURNACE_ULTIMATE_WINDUP,
	FURNACE_ULTIMATE_ACTIVE,
}

var _saber_attack: AttackData = null
var _swipe_attack: AttackData = null
var _dash_attack: AttackData = null
var _special_cooldown: float = 1.6
var _jump_cooldown: float = 2.6
var _ultimate_cooldown: float = 0.0
var _ultimate_used_at_low_hp: bool = false
var _pattern: BaronPattern = BaronPattern.NONE
var _special_cycle: int = 0
var _attack_combo_step: int = 0
var _attack_swipe_fired: bool = false
var _spawned_ingots: bool = false
var _ultimate_fired: bool = false
var _dash_dir: float = -1.0
var _dash_wave_spawned: bool = false
var _lunge_vel: Vector2 = Vector2.ZERO

@onready var dash_hitbox: Hitbox = get_node_or_null("GroundHitboxes/DashHitbox") as Hitbox


func _ready() -> void:
	boss_display_name = "VÍCTOR CHÁVARRI"
	boss_scale = Vector2(2.42, 2.42)
	super._ready()

	_saber_attack = AttackData.new()
	_saber_attack.attack_name = &"victor_cane_slash"
	_saber_attack.damage = 24
	_saber_attack.knockback = Vector2(210.0, 0.0)
	_saber_attack.hitstun = 0.24
	_saber_attack.hitstop_frames = 4
	_saber_attack.z_tolerance = 62.0

	_swipe_attack = AttackData.new()
	_swipe_attack.attack_name = &"victor_baron_swipe"
	_swipe_attack.damage = 28
	_swipe_attack.knockback = Vector2(310.0, 220.0)
	_swipe_attack.causes_knockdown = true
	_swipe_attack.hitstun = 0.28
	_swipe_attack.hitstop_frames = 5
	_swipe_attack.z_tolerance = 68.0

	_dash_attack = AttackData.new()
	_dash_attack.attack_name = &"victor_blitz_dash"
	_dash_attack.damage = 30
	_dash_attack.knockback = Vector2(340.0, 260.0)
	_dash_attack.causes_knockdown = true
	_dash_attack.hitstun = 0.30
	_dash_attack.hitstop_frames = 5
	_dash_attack.z_tolerance = 62.0


func _load_anim_sheets() -> void:
	_anim_sheets = {
		&"idle": preload("res://assets/sprites/bosses/victor_chavarri/idle.png"),
		&"walk": preload("res://assets/sprites/bosses/victor_chavarri/walk.png"),
		&"attack": preload("res://assets/sprites/bosses/victor_chavarri/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/bosses/victor_chavarri/attack_2.png"),
		&"special": preload("res://assets/sprites/bosses/victor_chavarri/special.png"),
		&"jump": preload("res://assets/sprites/bosses/victor_chavarri/jump.png"),
		&"hurt": preload("res://assets/sprites/bosses/victor_chavarri/hurt.png"),
		&"knockdown": preload("res://assets/sprites/bosses/victor_chavarri/knockdown.png"),
	}


func _ai_approach_or_pace(delta: float) -> void:
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	_jump_cooldown = maxf(0.0, _jump_cooldown - delta)
	_ultimate_cooldown = maxf(0.0, _ultimate_cooldown - delta)
	super._ai_approach_or_pace(delta)
	if not is_grounded():
		_play_anim(&"jump", 12.0, false)
		return
	if state == BaseState.APPROACH:
		if health != null and health.max_hp > 0:
			var hp_ratio: float = float(health.current_hp) / float(health.max_hp)
			if (not _ultimate_used_at_low_hp and hp_ratio <= 0.55) or (_ultimate_used_at_low_hp and _ultimate_cooldown <= 0.0):
				_ultimate_used_at_low_hp = true
				_ultimate_cooldown = 14.0
				_enter_furnace_ultimate()
				return
		var t: FighterBase = _find_target()
		if t != null:
			var dist: float = global_position.distance_to(t.global_position)
			if _special_cooldown <= 0.0:
				_special_cooldown = _rng.randf_range(1.8, 2.6)
				match _special_cycle % 4:
					0:
						_enter_baron_sweep(t)
					1:
						_enter_dash_windup(t)
					2:
						_enter_ingot_summon()
					_:
						_enter_riposte_lunge(t)
				_special_cycle += 1
			elif _jump_cooldown <= 0.0 and dist > 180.0 and dist < 520.0:
				_jump_cooldown = _rng.randf_range(2.6, 4.0)
				if jump(780.0):
					_play_anim(&"jump", 12.0, false)


func _enter_windup() -> void:
	state = BaseState.WINDUP
	_state_timer = 0.18
	velocity = Vector2.ZERO
	_play_anim(&"idle", 14.0, true)


func _enter_attack() -> void:
	state = BaseState.ATTACK
	_attack_combo_step = 0
	_attack_swipe_fired = false
	_state_timer = 0.34
	_play_anim(&"attack", 20.0, false)
	GameAudio.play_sfx(&"boss_victor_saber", 0.5, 0.04, 100)
	if melee_hitbox != null:
		melee_hitbox.activate(_saber_attack)


func _ai_attack(delta: float) -> void:
	_state_timer -= delta
	if _attack_combo_step == 0:
		velocity = Vector2(float(facing) * 110.0, 0.0) if _state_timer > 0.16 else Vector2.ZERO
		if _state_timer <= 0.0:
			if melee_hitbox != null:
				melee_hitbox.deactivate()
			_attack_combo_step = 1
			_state_timer = 0.44
			_play_anim(&"attack_2", 20.0, false)
			GameAudio.play_sfx(&"boss_victor_saber", 0.8, 0.04, 100)
			show_callout("¡CON DISTINCIÓN!", Color(1.0, 0.88, 0.35, 1.0), 0.72)
	else:
		velocity = Vector2(float(facing) * 230.0, 0.0) if _state_timer > 0.18 else Vector2.ZERO
		if not _attack_swipe_fired and _state_timer <= 0.30:
			_attack_swipe_fired = true
			if melee_hitbox != null:
				melee_hitbox.activate(_swipe_attack)
		if _state_timer <= 0.0:
			if melee_hitbox != null:
				melee_hitbox.deactivate()
			velocity = Vector2.ZERO
			state = BaseState.RECOVER
			_state_timer = 0.30
			_play_anim(&"idle", 10.0, true)


func _enter_dash_windup(target_hero: FighterBase) -> void:
	state = BaseState.SPECIAL
	_pattern = BaronPattern.DASH_WINDUP
	_state_timer = 0.45
	_dash_wave_spawned = false
	has_super_armor = true
	velocity = Vector2.ZERO
	_dash_dir = 1.0 if target_hero.global_position.x >= global_position.x else -1.0
	set_facing(_dash_dir)
	_play_anim(&"idle", 14.0, true)
	show_callout("¡PASO AL PROGRESO!", Color(1.0, 0.88, 0.25, 1.0), 0.95)


func _enter_ingot_summon() -> void:
	state = BaseState.SPECIAL
	_pattern = BaronPattern.INGOT_SUMMON
	_state_timer = 0.92
	_spawned_ingots = false
	has_super_armor = true
	velocity = Vector2.ZERO
	_play_anim(&"special", 11.0, false)
	show_callout("¡LLUVIA DE HIERRO!", Color(1.0, 0.56, 0.16, 1.0), 1.05)


func _enter_baron_sweep(target_hero: FighterBase) -> void:
	state = BaseState.SPECIAL
	_pattern = BaronPattern.BARON_PROMENADE_SWEEP
	_state_timer = 0.68
	_dash_wave_spawned = false
	has_super_armor = true
	_dash_dir = 1.0 if target_hero.global_position.x >= global_position.x else -1.0
	set_facing(_dash_dir)
	velocity = Vector2.ZERO
	_play_anim(&"attack_2", 16.0, false)
	show_callout("¡APARTAOS, PLEBEYOS!", Color(1.0, 0.86, 0.32, 1.0), 1.05)
	GameAudio.play_sfx(&"boss_victor_saber", 0.9, 0.03, 120)


func _enter_riposte_lunge(target_hero: FighterBase) -> void:
	state = BaseState.SPECIAL
	_pattern = BaronPattern.BARON_RIPOSTE_LUNGE
	_state_timer = 0.58
	_dash_wave_spawned = false
	has_super_armor = true
	var to_target: Vector2 = (target_hero.global_position - global_position)
	_dash_dir = 1.0 if to_target.x >= 0.0 else -1.0
	set_facing(_dash_dir)
	_lunge_vel = to_target.normalized() * 580.0
	_lunge_vel.y *= 0.55
	velocity = Vector2.ZERO
	_play_anim(&"attack_2", 18.0, false)
	show_callout("¡EN GUARDIA!", Color(1.0, 0.78, 0.24, 1.0), 0.9)
	GameAudio.play_sfx(&"boss_victor_dash", 0.7, 0.03, 120)


func _enter_furnace_ultimate() -> void:
	state = BaseState.SPECIAL
	_pattern = BaronPattern.FURNACE_ULTIMATE_WINDUP
	_state_timer = 0.95
	_ultimate_fired = false
	has_super_armor = true
	velocity = Vector2.ZERO
	_play_anim(&"special", 10.0, false)
	show_callout("¡ALTOS HORNOS DE BIZKAIA!", Color(1.0, 0.72, 0.18, 1.0), 1.55)
	HitstopManager.add_shake(0.55)
	GameAudio.play_sfx(&"boss_victor_descend", 1.0, 0.02, 200)
	GameAudio.play_enemy_sentence(&"boss_victor_line", 1.0, 0.02)


func _ai_special(delta: float) -> void:
	_state_timer -= delta
	match _pattern:
		BaronPattern.DASH_WINDUP:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_pattern = BaronPattern.DASH_BLITZ
				_state_timer = 0.52
				_play_anim(&"attack", 20.0, false)
				GameAudio.play_sfx(&"boss_victor_dash", 0.5, 0.03, 150)
				if dash_hitbox != null:
					dash_hitbox.activate(_dash_attack)
				if not _dash_wave_spawned and get_parent() != null:
					_dash_wave_spawned = true
					FOUNDRY_VFX_SCRIPT.spawn_shockwave(
						get_parent(), self, global_position + Vector2(_dash_dir * 72.0, 0.0), _dash_dir, 26
					)
				HitstopManager.add_shake(0.28)
		BaronPattern.DASH_BLITZ:
			velocity = Vector2(_dash_dir * 720.0, 0.0)
			if _state_timer <= 0.0:
				if dash_hitbox != null:
					dash_hitbox.deactivate()
				_finish_baron_special(0.22)
		BaronPattern.INGOT_SUMMON:
			velocity = Vector2.ZERO
			if not _spawned_ingots and _state_timer <= 0.48:
				_spawned_ingots = true
				_drop_molten_ingots(5)
				HitstopManager.add_shake(0.45)
			if _state_timer <= 0.0:
				_finish_baron_special(0.28)
		BaronPattern.BARON_PROMENADE_SWEEP:
			velocity = Vector2(_dash_dir * 260.0, 0.0) if _state_timer > 0.22 else Vector2.ZERO
			if not _dash_wave_spawned and _state_timer <= 0.42:
				_dash_wave_spawned = true
				if melee_hitbox != null:
					melee_hitbox.activate(_swipe_attack)
				if get_parent() != null:
					FOUNDRY_VFX_SCRIPT.spawn_shockwave(
						get_parent(), self, global_position + Vector2(_dash_dir * 96.0, 0.0), _dash_dir, 26
					)
				HitstopManager.add_shake(0.32)
			if _state_timer <= 0.14 and melee_hitbox != null:
				melee_hitbox.deactivate()
			if _state_timer <= 0.0:
				if melee_hitbox != null:
					melee_hitbox.deactivate()
				_finish_baron_special(0.26)
		BaronPattern.BARON_RIPOSTE_LUNGE:
			if _state_timer > 0.18:
				velocity = _lunge_vel
				if not _dash_wave_spawned and _state_timer <= 0.46:
					_dash_wave_spawned = true
					if dash_hitbox != null:
						dash_hitbox.activate(_swipe_attack)
					_drop_molten_ingots(2)
			else:
				velocity = Vector2.ZERO
				if dash_hitbox != null:
					dash_hitbox.deactivate()
			if _state_timer <= 0.0:
				if dash_hitbox != null:
					dash_hitbox.deactivate()
				_finish_baron_special(0.24)
		BaronPattern.FURNACE_ULTIMATE_WINDUP:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_pattern = BaronPattern.FURNACE_ULTIMATE_ACTIVE
				_state_timer = 1.65
				if not _ultimate_fired:
					_ultimate_fired = true
					_trigger_furnace_ultimate()
		BaronPattern.FURNACE_ULTIMATE_ACTIVE:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_finish_baron_special(0.45)
		_:
			_finish_baron_special(0.30)


func _finish_baron_special(recover_time: float) -> void:
	_pattern = BaronPattern.NONE
	has_super_armor = false
	velocity = Vector2.ZERO
	state = BaseState.RECOVER
	_state_timer = recover_time
	_play_anim(&"idle", 10.0, true)


func _drop_molten_ingots(count: int = 5) -> void:
	if get_parent() == null:
		return
	var target_hero: FighterBase = _find_target()
	var anchor: Vector2 = target_hero.global_position if target_hero != null else global_position + Vector2(-220.0, 0.0)
	var base_offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(-200.0, -56.0),
		Vector2(200.0, 56.0),
		Vector2(-380.0, 42.0),
		Vector2(380.0, -48.0),
	]
	var total: int = mini(count, base_offsets.size())
	for idx in range(total):
		var off: Vector2 = base_offsets[idx]
		var ingot: MoltenIngotProjectile = INGOT_SCENE.new() as MoltenIngotProjectile
		if ingot == null:
			continue
		var drop_pos := Vector2(
			clampf(anchor.x + off.x, walkbox_min_x + 48.0, walkbox_max_x - 48.0),
			clampf(anchor.y + off.y + _rng.randf_range(-20.0, 20.0), walkbox_min_y + 20.0, walkbox_max_y - 20.0)
		)
		get_parent().add_child(ingot)
		ingot.setup(self, drop_pos, 24)


func _trigger_furnace_ultimate() -> void:
	if get_parent() == null:
		return
	var arena_left: float = walkbox_min_x - 64.0
	var arena_right: float = walkbox_max_x + 64.0
	FOUNDRY_VFX_SCRIPT.spawn_furnace_embers_curtain(get_parent(), arena_left, 2.2)
	HitstopManager.add_shake(0.75)

	# 8 sweeping lava pillars staggered across the entire arena with safe lane dodge spacing
	var min_x: float = arena_left + 120.0
	var max_x: float = arena_right - 220.0
	var lanes: Array[float] = [
		walkbox_min_y + 28.0,
		(walkbox_min_y + walkbox_max_y) * 0.5,
		walkbox_max_y - 28.0,
		walkbox_min_y + 58.0,
	]
	for i in range(8):
		var t: float = float(i) / 7.0
		var px: float = lerpf(min_x, max_x, t) + _rng.randf_range(-32.0, 32.0)
		var py: float = lanes[i % lanes.size()] + _rng.randf_range(-16.0, 16.0)
		var pos := Vector2(clampf(px, min_x, max_x), clampf(py, walkbox_min_y + 18.0, walkbox_max_y - 18.0))
		FOUNDRY_VFX_SCRIPT.spawn_lava_pillar(get_parent(), self, pos, 2.65, 28, 0.72 + float(i % 3) * 0.14)

	_drop_molten_ingots(3)


func _on_health_died() -> void:
	if dash_hitbox != null:
		dash_hitbox.deactivate()
	if melee_hitbox != null:
		melee_hitbox.deactivate()
	_release_my_slot()
	mark_engaged(3.5)
	if hurtbox != null:
		hurtbox.invulnerable = true
	state = BaseState.DEAD
	is_knocked_down = true
	_state_timer = 3.0
	z_velocity = 220.0
	knockback_velocity = Vector2(-facing * 75.0, 0.0)
	_play_anim(&"knockdown", 3.5, false)
	show_callout("¡NOOOO...!", Color(1.0, 0.42, 0.25, 1.0), 2.8)
	HitstopManager.add_shake(0.55)
	# Agony scream hook (add &"boss_victor_agony" to AudioManager when provided; enemy_ko serves as fallback).
	GameAudio.play_voice(&"boss_victor_agony", 2.0, 0.0, 3000)
	GameAudio.play_voice(&"enemy_ko", 1.5, 0.02, 3000)


func _ai_dead(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 260.0 * delta)
	_state_timer -= delta
	if visual_pivot != null:
		if _state_timer > 0.65:
			visual_pivot.position.x = sin(_state_timer * 38.0) * 5.0
		else:
			visual_pivot.position.x = 0.0
	if _state_timer > 0.9:
		var pulse: float = 0.5 + 0.5 * sin(_state_timer * 24.0)
		modulate = Color(1.0, lerpf(0.75, 1.0, pulse), lerpf(0.68, 1.0, pulse), 1.0)
	else:
		modulate = Color(1.0, 1.0, 1.0, clampf(_state_timer / 0.9, 0.0, 1.0))
	if _state_timer <= 0.0:
		queue_free()
