class_name ElForjadorBoss
extends BossEnemyBase

## Phase 1 heavy oxidized-bronze tank: smashes with giant forge tongs and triggers molten ground-pound shockwaves.

const SHOCKWAVE_SCRIPT: GDScript = preload("res://src/core/ground_dust.gd")

var _tongs_attack: AttackData = null
var _slam_attack: AttackData = null
var _special_cooldown: float = 2.6
var _shockwave_ring: Polygon2D = null
var _shockwave_timer: float = 0.0
var _special_did_slam: bool = false

@onready var slam_hitbox: Hitbox = get_node_or_null("GroundHitboxes/SlamHitbox") as Hitbox


func _ready() -> void:
	boss_display_name = "EL FORJADOR"
	boss_scale = Vector2(1.82, 1.82)
	super._ready()

	_tongs_attack = AttackData.new()
	_tongs_attack.attack_name = &"forjador_tongs"
	_tongs_attack.damage = 28
	_tongs_attack.knockback = Vector2(280.0, 220.0)
	_tongs_attack.causes_knockdown = true
	_tongs_attack.hitstun = 0.28
	_tongs_attack.hitstop_frames = 5
	_tongs_attack.z_tolerance = 58.0

	_slam_attack = AttackData.new()
	_slam_attack.attack_name = &"forjador_ember_slam"
	_slam_attack.damage = 34
	_slam_attack.knockback = Vector2(320.0, 320.0)
	_slam_attack.causes_knockdown = true
	_slam_attack.hitstun = 0.34
	_slam_attack.hitstop_frames = 6
	_slam_attack.z_tolerance = 96.0


func _load_anim_sheets() -> void:
	_anim_sheets = {
		&"idle": preload("res://assets/sprites/bosses/el_forjador/idle.png"),
		&"walk": preload("res://assets/sprites/bosses/el_forjador/walk.png"),
		&"attack": preload("res://assets/sprites/bosses/el_forjador/attack_1.png"),
		&"special": preload("res://assets/sprites/bosses/el_forjador/special.png"),
		&"jump": preload("res://assets/sprites/bosses/el_forjador/jump.png"),
		&"hurt": preload("res://assets/sprites/bosses/el_forjador/hurt.png"),
		&"knockdown": preload("res://assets/sprites/bosses/el_forjador/knockdown.png"),
	}


func _physics_process(delta: float) -> void:
	if _shockwave_timer > 0.0 and _shockwave_ring != null:
		_shockwave_timer -= delta
		var p: float = clampf(1.0 - (_shockwave_timer / 0.34), 0.0, 1.0)
		var sc: float = 0.35 + p * 1.35
		_shockwave_ring.scale = Vector2(sc, sc * 0.45)
		_shockwave_ring.color.a = (1.0 - p) * 0.72
		if _shockwave_timer <= 0.0:
			_shockwave_ring.queue_free()
			_shockwave_ring = null
	super._physics_process(delta)


func _ai_approach_or_pace(delta: float) -> void:
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	super._ai_approach_or_pace(delta)
	if state == BaseState.APPROACH and _special_cooldown <= 0.0:
		var t: FighterBase = _find_target()
		if t != null and global_position.distance_to(t.global_position) <= 270.0:
			_enter_ember_slam()


func _enter_windup() -> void:
	state = BaseState.WINDUP
	_state_timer = 0.40
	has_super_armor = false
	velocity = Vector2.ZERO
	_play_anim(&"idle", 10.0, true)


func _enter_attack() -> void:
	state = BaseState.ATTACK
	_state_timer = 0.46
	_play_anim(&"attack", 16.0, false)
	GameAudio.play_sfx(&"boss_forjador_hammer", 0.5, 0.04, 120)
	if melee_hitbox != null:
		melee_hitbox.activate(_tongs_attack)


func _enter_ember_slam() -> void:
	state = BaseState.SPECIAL
	_state_timer = 0.92
	_special_did_slam = false
	_special_cooldown = _rng.randf_range(4.2, 5.4)
	has_super_armor = true
	velocity = Vector2.ZERO
	_play_anim(&"special", 10.0, false)
	show_callout("¡AL YUNQUE!", Color(1.0, 0.56, 0.18, 1.0), 0.95)
	GameAudio.play_enemy_sentence(&"boss_forjador_line", 1.0, 0.02)


func _ai_special(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if not _special_did_slam and _state_timer <= 0.46:
		_special_did_slam = true
		if slam_hitbox != null:
			slam_hitbox.activate(_slam_attack)
		_spawn_ember_shockwave()
		HitstopManager.add_shake(0.55)
		GameAudio.play_sfx(&"boss_forjador_shockwave", 1.0, 0.02, 150)
		show_callout("¡ARDE!", Color(1.0, 0.78, 0.25, 1.0), 0.8)
	if _state_timer <= 0.24 and slam_hitbox != null:
		slam_hitbox.deactivate()
	if _state_timer <= 0.0:
		if slam_hitbox != null:
			slam_hitbox.deactivate()
		has_super_armor = false
		state = BaseState.RECOVER
		_state_timer = 0.50
		_play_anim(&"idle", 9.0, true)


func _spawn_ember_shockwave() -> void:
	if get_parent() == null:
		return
	SHOCKWAVE_SCRIPT.spawn(get_parent(), global_position, true)
	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(20):
		var a: float = (float(i) / 20.0) * TAU
		pts.append(Vector2(cos(a) * 165.0, sin(a) * 165.0))
	ring.polygon = pts
	ring.color = Color(1.0, 0.48, 0.12, 0.72)
	ring.position = global_position + Vector2(float(facing) * 32.0, 0.0)
	ring.z_index = 2
	get_parent().add_child(ring)
	_shockwave_ring = ring
	_shockwave_timer = 0.34


func _on_health_died() -> void:
	if slam_hitbox != null:
		slam_hitbox.deactivate()
	super._on_health_died()
