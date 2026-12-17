class_name JabberMaleEnemy
extends EnemyBase

## 100 HP melee gabber brawler: gabber-dances while moving and pops teasing "¿QUÉ, QUÉ?" chin-up taunts.

var _attack_data: AttackData = null
var _taunt_cooldown: float = 1.8


func _ready() -> void:
	super._ready()
	_attack_data = AttackData.new()
	_attack_data.attack_name = &"jabber_hook"
	_attack_data.damage = 12
	_attack_data.knockback = Vector2(210.0, 0.0)
	_attack_data.hitstun = 0.22
	_attack_data.hitstop_frames = 3
	_attack_data.z_tolerance = 52.0


func _load_anim_sheets() -> void:
	_anim_sheets = {
		&"idle": preload("res://assets/sprites/enemies/jabber_male/idle.png"),
		&"walk": preload("res://assets/sprites/enemies/jabber_male/walk.png"),
		&"taunt": preload("res://assets/sprites/enemies/jabber_male/taunt.png"),
		&"attack": preload("res://assets/sprites/enemies/jabber_male/attack.png"),
		&"hurt": preload("res://assets/sprites/enemies/jabber_male/hurt.png"),
		&"knockdown": preload("res://assets/sprites/enemies/jabber_male/knockdown.png"),
	}


func _ai_approach_or_pace(delta: float) -> void:
	_taunt_cooldown = maxf(0.0, _taunt_cooldown - delta)
	super._ai_approach_or_pace(delta)
	if state == BaseState.APPROACH and _taunt_cooldown <= 0.0:
		var target_hero: FighterBase = _find_target()
		if target_hero != null and absf(target_hero.global_position.x - global_position.x) > 130.0:
			var mgr: AttackSlotManager = _get_slot_manager()
			if mgr == null or mgr.get_slot_for(self, target_hero) == &"":
				_enter_taunt()


func _enter_taunt() -> void:
	state = BaseState.SPECIAL
	_state_timer = 0.72
	_taunt_cooldown = _rng.randf_range(2.6, 4.2)
	velocity = Vector2.ZERO
	_play_anim(&"taunt", 12.0, false)
	show_callout("¿QUÉ, QUÉ?", Color(1.0, 0.9, 0.28, 1.0), 0.95)
	GameAudio.play_enemy_sentence(&"enemy_jabber_taunt", 0.5, 0.03)


func _ai_special(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = BaseState.APPROACH


func _enter_windup() -> void:
	state = BaseState.WINDUP
	_state_timer = 0.28
	velocity = Vector2.ZERO
	_play_anim(&"idle", 12.0, true)


func _enter_attack() -> void:
	state = BaseState.ATTACK
	_state_timer = 0.34
	_play_anim(&"attack", 16.0, false)
	GameAudio.play_sfx(&"enemy_jabber_jab", -1.0, 0.06, 80)
	if melee_hitbox != null:
		melee_hitbox.activate(_attack_data)
