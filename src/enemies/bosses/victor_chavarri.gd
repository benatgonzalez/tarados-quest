class_name VictorChavarriBoss
extends BossEnemyBase

## Phase 2 finale boss: Golden-Bronze Iron Baron with cane saber slashes, blitz dashes, and falling molten iron ingots.

const INGOT_SCENE: GDScript = preload("res://src/vfx/molten_ingot.gd")

enum BaronPattern {
	NONE,
	DASH_WINDUP,
	DASH_BLITZ,
	INGOT_SUMMON,
}

var _saber_attack: AttackData = null
var _dash_attack: AttackData = null
var _special_cooldown: float = 1.8
var _jump_cooldown: float = 2.8
var _pattern: BaronPattern = BaronPattern.NONE
var _use_ingots_next: bool = false
var _spawned_ingots: bool = false
var _dash_dir: float = -1.0

@onready var dash_hitbox: Hitbox = get_node_or_null("GroundHitboxes/DashHitbox") as Hitbox


func _ready() -> void:
	boss_display_name = "VÍCTOR CHÁVARRI"
	boss_scale = Vector2(1.58, 1.58)
	super._ready()

	_saber_attack = AttackData.new()
	_saber_attack.attack_name = &"victor_cane_slash"
	_saber_attack.damage = 26
	_saber_attack.knockback = Vector2(240.0, 0.0)
	_saber_attack.hitstun = 0.25
	_saber_attack.hitstop_frames = 4
	_saber_attack.z_tolerance = 56.0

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
		&"special": preload("res://assets/sprites/bosses/victor_chavarri/special.png"),
		&"jump": preload("res://assets/sprites/bosses/victor_chavarri/jump.png"),
		&"hurt": preload("res://assets/sprites/bosses/victor_chavarri/hurt.png"),
		&"knockdown": preload("res://assets/sprites/bosses/victor_chavarri/knockdown.png"),
	}


func _ai_approach_or_pace(delta: float) -> void:
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	_jump_cooldown = maxf(0.0, _jump_cooldown - delta)
	super._ai_approach_or_pace(delta)
	if not is_grounded():
		_play_anim(&"jump", 12.0, false)
		return
	if state == BaseState.APPROACH:
		var t: FighterBase = _find_target()
		if t != null:
			var dist: float = global_position.distance_to(t.global_position)
			if _special_cooldown <= 0.0:
				_special_cooldown = _rng.randf_range(2.0, 2.9)
				if _use_ingots_next:
					_use_ingots_next = false
					_enter_ingot_summon()
				else:
					_use_ingots_next = true
					_enter_dash_windup(t)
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
	_state_timer = 0.38
	_play_anim(&"attack", 20.0, false)
	if melee_hitbox != null:
		melee_hitbox.activate(_saber_attack)


func _enter_dash_windup(target_hero: FighterBase) -> void:
	state = BaseState.SPECIAL
	_pattern = BaronPattern.DASH_WINDUP
	_state_timer = 0.45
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


func _ai_special(delta: float) -> void:
	_state_timer -= delta
	match _pattern:
		BaronPattern.DASH_WINDUP:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_pattern = BaronPattern.DASH_BLITZ
				_state_timer = 0.52
				_play_anim(&"attack", 20.0, false)
				if dash_hitbox != null:
					dash_hitbox.activate(_dash_attack)
				HitstopManager.add_shake(0.25)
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
				_drop_molten_ingots()
				HitstopManager.add_shake(0.45)
			if _state_timer <= 0.0:
				_finish_baron_special(0.28)
		_:
			_finish_baron_special(0.30)


func _finish_baron_special(recover_time: float) -> void:
	_pattern = BaronPattern.NONE
	has_super_armor = false
	velocity = Vector2.ZERO
	state = BaseState.RECOVER
	_state_timer = recover_time
	_play_anim(&"idle", 10.0, true)


func _drop_molten_ingots() -> void:
	if get_parent() == null:
		return
	var target_hero: FighterBase = _find_target()
	var anchor: Vector2 = target_hero.global_position if target_hero != null else global_position + Vector2(-220.0, 0.0)
	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(-190.0, _rng.randf_range(-75.0, 75.0)),
		Vector2(190.0, _rng.randf_range(-75.0, 75.0)),
	]
	for off: Vector2 in offsets:
		var ingot: MoltenIngotProjectile = INGOT_SCENE.new() as MoltenIngotProjectile
		if ingot == null:
			continue
		var drop_pos := Vector2(
			clampf(anchor.x + off.x, walkbox_min_x + 48.0, walkbox_max_x - 48.0),
			clampf(anchor.y + off.y, walkbox_min_y + 24.0, walkbox_max_y - 24.0)
		)
		get_parent().add_child(ingot)
		ingot.setup(self, drop_pos, 24)


func _on_health_died() -> void:
	if dash_hitbox != null:
		dash_hitbox.deactivate()
	super._on_health_died()
