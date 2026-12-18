class_name JjHero
extends FighterBase

## Playable Hero: JJ (Barbarian) — ~360 px Hi-Bit CPS-1 sprite (192x192 cells @ 2.25x scale),
## highest Might guard-breaker, 0-Mana heavy axe combos, Herbal Tea craving (+15% HP & +15% MP),
## Lv.0-Lv.3 armor evolution ("The Hair Transplant" Overcharge), and Nordic Rage Rampage Ultimate.

signal armor_level_changed(level: int, overcharge_remaining: float)
signal status_popup(text: String, color: Color)
signal duo_callout_started(hero: FighterBase, world_pos: Vector2)
signal duo_callout_ended(hero: FighterBase)

enum State {
	INTRO,
	IDLE,
	MOVE,
	DASH,
	CHARGING,
	ATTACK,
	AIR_ATTACK,
	SPECIAL,
	ULTIMATE,
	DUO_CALLOUT,
	HITSTUN,
	KNOCKDOWN,
	VICTORY,
}

const TIER_SHEETS: Array[Dictionary] = [
	{
		&"idle": preload("res://assets/sprites/heroes/jj/lv0/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/jj/lv0/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/jj/lv0/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/jj/lv0/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/jj/lv0/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/jj/lv0/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/jj/lv0/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/jj/lv0/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/jj/lv0/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/jj/lv0/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/jj/lv0/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/jj/lv0/victory.png"),
	},
	{
		&"idle": preload("res://assets/sprites/heroes/jj/lv1/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/jj/lv1/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/jj/lv1/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/jj/lv1/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/jj/lv1/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/jj/lv1/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/jj/lv1/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/jj/lv1/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/jj/lv1/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/jj/lv1/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/jj/lv1/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/jj/lv1/victory.png"),
	},
	{
		&"idle": preload("res://assets/sprites/heroes/jj/lv2/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/jj/lv2/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/jj/lv2/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/jj/lv2/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/jj/lv2/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/jj/lv2/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/jj/lv2/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/jj/lv2/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/jj/lv2/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/jj/lv2/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/jj/lv2/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/jj/lv2/victory.png"),
	},
	{
		&"idle": preload("res://assets/sprites/heroes/jj/lv3/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/jj/lv3/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/jj/lv3/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/jj/lv3/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/jj/lv3/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/jj/lv3/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/jj/lv3/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/jj/lv3/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/jj/lv3/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/jj/lv3/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/jj/lv3/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/jj/lv3/victory.png"),
	},
]

const OVERCHARGE_AURA_SHADER: Shader = preload("res://src/vfx/overcharge_aura.gdshader")
const SPRITE_BASE_SCALE: Vector2 = Vector2(1.42, 1.42)
const SPRITE_BASE_OFFSET: Vector2 = Vector2(-96, -192)
const CRIMSON_AURA_COLOR: Color = Color(1.0, 0.24, 0.18, 1.0)

const IDLE_PERSONALITY_DELAY: float = 3.0
const HOLD_ATTACK_THRESHOLD: float = 0.50
const CHARGE_ENTER_DELAY: float = 0.12
const DOUBLE_TAP_WINDOW: float = 0.25
const DASH_DURATION: float = 0.24
const DASH_SPEED_MULT: float = 1.60
const JUMP_ATTACK_WINDOW: float = 0.08
const DUO_HOLD_THRESHOLD: float = 0.35

const SPECIAL_MANA_COST: float = 35.0
const ULTIMATE_MANA_COST: float = 100.0

@export var player_index: int = 0
@export var hero_id: StringName = &"jj"
@export var stats: HeroStats = preload("res://data/heroes/jj_stats.tres")
@export var portrait_texture: Texture2D = preload("res://assets/sprites/heroes/jj/portrait.png")
@export var play_intro_on_ready: bool = true
@export var overcharge_duration: float = 22.0

var state: State = State.IDLE
var armor_level: int = 0
var overcharge_timer: float = 0.0

var _state_timer: float = 0.0
var _idle_timer: float = 0.0
var _playing_idle_personality: bool = false
var _combo_step: int = 0
var _combo_buffered: bool = false
var _combo_reset_timer: float = 0.0
var _attack_hold_time: float = 0.0
var _is_holding_attack: bool = false
var _is_holding_power: bool = false
var _power_hold_time: float = 0.0
var _jump_window_timer: float = 0.0
var _hitbox_active_window: float = 0.0
var _active_hitbox: Hitbox = null
var _pending_hitbox: Hitbox = null
var _pending_attack_data: AttackData = null
var _pending_hitbox_window: float = 0.0
var _pending_strike_timer: float = 0.0
var _pending_show_whirlwind: bool = false
var _pending_heavy_shake: bool = false
var _ult_rampage_pending: bool = false
var _ult_rampage_timer: float = 0.0
var _craving_timer: float = 0.0
var _overcharge_pulse_time: float = 0.0
var _squash_scale: Vector2 = Vector2.ONE
var _base_sprite_scale: Vector2 = SPRITE_BASE_SCALE
var _attack_lunge_vel: float = 0.0
var _is_diving_slam: bool = false
var _overcharge_material: ShaderMaterial = null
var _crimson_sparks: CPUParticles2D = null
var _time_stop_overlay: TimeStopOverlay = null
var _cinematic_vfx: JjCinematicVFX = null
var _super_cutin: SuperCutIn = null
var _cinematic_active: bool = false
var _cinematic_kind: StringName = &""
var _cinematic_timer: float = 0.0
var _cinematic_stage: int = 0

var _last_tap_dir: int = 0
var _last_tap_timer: float = 0.0
var _prev_move_x: int = 0

var _atk_nordic_hack: AttackData
var _atk_pommel_smash: AttackData
var _atk_jarls_execution: AttackData
var _atk_schedule_breaker: AttackData
var _atk_shoulder_cleave: AttackData
var _atk_diving_slam: AttackData
var _atk_skyrim_uppercut: AttackData
var _atk_dragon_shout: AttackData
var _atk_nordic_rampage: AttackData

@onready var sprite: Sprite2D = $VisualPivot/Sprite2D
@onready var overcharge_aura: Node2D = $VisualPivot/OverchargeAura
@onready var duo_rune_circle: Node2D = $VisualPivot/DuoRuneCircle
@onready var whirlwind_ring: Polygon2D = $VisualPivot/WhirlwindRing
@onready var craving_emote: Label = $CravingEmote
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var mana: ManaComponent = $ManaComponent
@onready var melee_hitbox: Hitbox = $GroundHitboxes/MeleeHitbox
@onready var special_hitbox: Hitbox = $GroundHitboxes/SpecialHitbox


func _ready() -> void:
	super._ready()
	add_to_group("players")
	use_procedural_weapon_smear = false
	_setup_overcharge_vfx()
	_time_stop_overlay = TimeStopOverlay.new()
	add_child(_time_stop_overlay)
	_cinematic_vfx = JjCinematicVFX.new()
	add_child(_cinematic_vfx)
	_super_cutin = SuperCutIn.new()
	add_child(_super_cutin)
	if stats != null:
		hero_id = stats.hero_id
		overcharge_duration = stats.overcharge_duration
	_init_attacks()

	if hurtbox != null:
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if health != null:
		health.died.connect(_on_health_died)
	if melee_hitbox != null:
		melee_hitbox.hit_landed.connect(_on_hitbox_hit_landed)
	if special_hitbox != null:
		special_hitbox.hit_landed.connect(_on_hitbox_hit_landed)

	apply_armor_level(armor_level)
	if play_intro_on_ready:
		play_intro()
	else:
		state = State.IDLE
		_play_anim("idle")


func _init_attacks() -> void:
	# Damage baselines from docs/characters/jj.md (Stage 1 grunt = 100 HP, Might 5->6->7->9)
	_atk_nordic_hack = _make_attack(&"nordic_hack", 18, Vector2(240.0, 0.0), 0.24, 5, 64.0, 8.0, false, false)
	_atk_pommel_smash = _make_attack(&"pommel_smash", 22, Vector2(210.0, 0.0), 0.36, 6, 64.0, 9.0, false, false)
	_atk_jarls_execution = _make_attack(&"jarls_execution", 32, Vector2(540.0, 620.0), 0.40, 8, 72.0, 12.0, false, true)
	_atk_schedule_breaker = _make_attack(&"schedule_breaker", 44, Vector2(620.0, 560.0), 0.44, 9, 76.0, 14.0, true, true)
	_atk_shoulder_cleave = _make_attack(&"shoulder_check_cleave", 26, Vector2(460.0, 360.0), 0.30, 6, 64.0, 10.0, false, true)
	_atk_diving_slam = _make_attack(&"diving_axe_slam", 24, Vector2(360.0, 260.0), 0.28, 6, 72.0, 10.0, false, true, -72.0, 280.0)
	_atk_skyrim_uppercut = _make_attack(&"skyrim_uppercut", 22, Vector2(300.0, 740.0), 0.32, 6, 64.0, 10.0, false, false, -48.0, 340.0)
	_atk_dragon_shout = _make_attack(&"dragon_shout_whirlwind", 38, Vector2(720.0, 640.0), 0.42, 7, 132.0, 0.0, false, true)
	_atk_nordic_rampage = _make_attack(&"nordic_rage_rampage", 91, Vector2(860.0, 780.0), 0.60, 10, 3996.0, 0.0, true, true)


func _make_attack(
	atk_name: StringName,
	dmg: int,
	kb: Vector2,
	stun: float,
	stop_frames: int,
	z_tol: float,
	mp_gain: float,
	guard_break: bool,
	knockdown: bool,
	z_min: float = 0.0,
	z_max: float = 480.0
) -> AttackData:
	var data: AttackData = AttackData.new()
	data.attack_name = atk_name
	data.damage = dmg
	data.knockback = kb
	data.hitstun = stun
	data.hitstop_frames = stop_frames
	data.z_tolerance = z_tol
	data.mana_gain = mp_gain
	data.is_guard_break = guard_break
	data.causes_knockdown = knockdown
	data.z_height_min = z_min
	data.z_height_max = z_max
	return data


func _physics_process(delta: float) -> void:
	_tick_overcharge(delta)
	_tick_craving_emote(delta)
	if tick_common_timers(delta):
		return
	if _cinematic_active:
		_process_cinematic(delta)
		_sync_vfx(delta)
		return

	if _last_tap_timer > 0.0:
		_last_tap_timer = maxf(0.0, _last_tap_timer - delta)
	if _jump_window_timer > 0.0:
		_jump_window_timer = maxf(0.0, _jump_window_timer - delta)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0 and state != State.ATTACK:
			_combo_step = 0

	if _pending_hitbox != null:
		_pending_strike_timer -= delta
		if _pending_strike_timer <= 0.0:
			_fire_pending_hitbox()

	if _hitbox_active_window > 0.0:
		_hitbox_active_window = maxf(0.0, _hitbox_active_window - delta)
		if _hitbox_active_window <= 0.0:
			_end_active_hitbox()

	if _ult_rampage_pending:
		_ult_rampage_timer -= delta
		if _ult_rampage_timer <= 0.0:
			_execute_nordic_rampage_impact()

	if state == State.INTRO:
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = State.IDLE
			_play_anim("idle")
		_sync_vfx(delta)
		return

	if state == State.VICTORY:
		velocity = Vector2.ZERO
		_sync_vfx(delta)
		return

	var move_vec: Vector2 = InputRouter.get_move_vector(player_index)
	var atk_just_pressed: bool = InputRouter.is_action_just_pressed(player_index, "attack")
	var atk_pressed: bool = InputRouter.is_action_pressed(player_index, "attack")
	var atk_just_released: bool = InputRouter.is_action_just_released(player_index, "attack")
	var jump_just_pressed: bool = InputRouter.is_action_just_pressed(player_index, "jump")
	var power_just_pressed: bool = InputRouter.is_action_just_pressed(player_index, "power")
	var power_pressed: bool = InputRouter.is_action_pressed(player_index, "power")
	var power_just_released: bool = InputRouter.is_action_just_released(player_index, "power")

	if _handle_power_input(delta, power_just_pressed, power_pressed, power_just_released):
		move_and_slide()
		clamp_to_walkbox()
		update_jump_physics(delta)
		_sync_vfx(delta)
		return

	match state:
		State.IDLE, State.MOVE:
			_handle_free_state(delta, move_vec, atk_just_pressed, atk_pressed, atk_just_released, jump_just_pressed)
		State.DASH:
			_handle_dash_state(delta, move_vec, atk_just_pressed, jump_just_pressed)
		State.CHARGING:
			_handle_charging_state(delta, atk_pressed, atk_just_released)
		State.ATTACK:
			_handle_attack_state(delta, atk_just_pressed)
		State.AIR_ATTACK:
			_handle_air_attack_state(delta, move_vec)
		State.SPECIAL, State.ULTIMATE:
			_handle_power_state(delta)
		State.DUO_CALLOUT:
			velocity = Vector2.ZERO
			if not power_pressed or power_just_released:
				end_duo_callout()
		State.HITSTUN:
			_handle_hitstun_state(delta)
		State.KNOCKDOWN:
			_handle_knockdown_state(delta)

	move_and_slide()
	clamp_to_walkbox()
	update_jump_physics(delta)
	_sync_vfx(delta)


func _handle_power_input(
	delta: float,
	power_just_pressed: bool,
	power_pressed: bool,
	power_just_released: bool
) -> bool:
	if state in [State.HITSTUN, State.KNOCKDOWN, State.SPECIAL, State.ULTIMATE]:
		_is_holding_power = false
		return false

	if state == State.DUO_CALLOUT:
		return false

	if power_just_pressed and mana != null:
		if mana.can_spend(ULTIMATE_MANA_COST):
			_is_holding_power = true
			_power_hold_time = 0.0
			return false
		elif mana.can_spend(SPECIAL_MANA_COST):
			return trigger_special()

	if _is_holding_power:
		if power_pressed:
			_power_hold_time += delta
			if _power_hold_time >= DUO_HOLD_THRESHOLD:
				_is_holding_power = false
				start_duo_callout()
				return true
		if power_just_released or not power_pressed:
			_is_holding_power = false
			if mana != null and mana.can_spend(ULTIMATE_MANA_COST):
				return trigger_ultimate()
	return false


func _handle_free_state(
	delta: float,
	move_vec: Vector2,
	atk_just_pressed: bool,
	atk_pressed: bool,
	atk_just_released: bool,
	jump_just_pressed: bool
) -> void:
	var has_any_input: bool = move_vec.length() > 0.05 or atk_just_pressed or atk_pressed or jump_just_pressed
	if has_any_input:
		_idle_timer = 0.0
		_playing_idle_personality = false

	apply_ground_movement(move_vec, 1.0)
	if absf(move_vec.x) > 0.1:
		set_facing(move_vec.x)

	var cur_x_dir: int = 0
	if move_vec.x > 0.5:
		cur_x_dir = 1
	elif move_vec.x < -0.5:
		cur_x_dir = -1

	if cur_x_dir != 0 and _prev_move_x == 0 and is_grounded():
		if _last_tap_dir == cur_x_dir and _last_tap_timer > 0.0:
			_start_dash(cur_x_dir)
			_prev_move_x = cur_x_dir
			return
		_last_tap_dir = cur_x_dir
		_last_tap_timer = DOUBLE_TAP_WINDOW
	_prev_move_x = cur_x_dir

	if jump_just_pressed and is_grounded():
		if atk_just_pressed:
			perform_anti_air_attack()
			return
		if jump():
			_apply_squash(Vector2(0.88, 1.14))
		_jump_window_timer = JUMP_ATTACK_WINDOW

	if not is_grounded():
		if atk_just_pressed:
			if _jump_window_timer > 0.0 and z_height < 64.0:
				perform_anti_air_attack()
			else:
				perform_air_attack()
			return
		state = State.MOVE
		_play_anim("jump_rise" if z_velocity > 0.0 else "jump_fall")
		return

	if atk_just_pressed:
		_is_holding_attack = true
		_attack_hold_time = 0.0

	if _is_holding_attack:
		if atk_pressed:
			_attack_hold_time += delta
			if _attack_hold_time >= CHARGE_ENTER_DELAY:
				state = State.CHARGING
				velocity = Vector2.ZERO
				_play_anim("attack_hold_charge")
				return
		if atk_just_released or not atk_pressed:
			_is_holding_attack = false
			perform_combo_step(0)
			return

	if move_vec.length() > 0.05:
		state = State.MOVE
		_play_anim("walk")
	else:
		state = State.IDLE
		_idle_timer += delta
		if _idle_timer >= IDLE_PERSONALITY_DELAY:
			if not _playing_idle_personality:
				_playing_idle_personality = true
				_play_anim("idle_personality")
		elif not _playing_idle_personality:
			_play_anim("idle")


func _start_dash(dir_x: int) -> void:
	state = State.DASH
	_idle_timer = 0.0
	_playing_idle_personality = false
	_state_timer = DASH_DURATION
	set_facing(float(dir_x))
	apply_ground_movement(Vector2(float(dir_x), 0.0), DASH_SPEED_MULT)
	_play_anim("dash")
	GameAudio.play_sfx(&"dash_step", -2.0, 0.06, 80)


func _handle_dash_state(delta: float, move_vec: Vector2, atk_just_pressed: bool, jump_just_pressed: bool) -> void:
	_state_timer -= delta
	if jump_just_pressed and is_grounded():
		if jump():
			_apply_squash(Vector2(0.88, 1.14))
		state = State.MOVE
		return
	if atk_just_pressed:
		perform_dash_attack()
		return
	var holding_forward: bool = absf(move_vec.x) > 0.2 and signf(move_vec.x) == float(facing)
	if holding_forward:
		apply_ground_movement(Vector2(float(facing), move_vec.y * 0.55), DASH_SPEED_MULT)
		return
	if _state_timer <= 0.0:
		state = State.IDLE
		velocity = Vector2.ZERO


func _handle_charging_state(delta: float, atk_pressed: bool, atk_just_released: bool) -> void:
	velocity = Vector2.ZERO
	if atk_pressed:
		_attack_hold_time += delta
		if sprite != null and _attack_hold_time >= 0.20:
			var is_ready: bool = _attack_hold_time >= HOLD_ATTACK_THRESHOLD
			var amp_x: float = 5.0 if is_ready else 2.0
			var amp_y: float = 2.0 if is_ready else 1.0
			sprite.position = Vector2(
				sin(_attack_hold_time * 92.0) * amp_x,
				cos(_attack_hold_time * 116.0) * amp_y
			).round()
	if atk_just_released or not atk_pressed:
		_is_holding_attack = false
		if sprite != null:
			sprite.position = Vector2.ZERO
		if _attack_hold_time >= HOLD_ATTACK_THRESHOLD:
			perform_hold_attack()
		else:
			perform_combo_step(0)


func _handle_attack_state(delta: float, atk_just_pressed: bool) -> void:
	velocity = Vector2(_attack_lunge_vel, 0.0)
	_attack_lunge_vel = move_toward(_attack_lunge_vel, 0.0, 1750.0 * delta)
	_state_timer -= delta
	if atk_just_pressed and _combo_step < 2:
		_combo_buffered = true
	if _state_timer <= 0.0:
		_end_active_hitbox()
		if _combo_buffered and _combo_step < 2:
			_combo_buffered = false
			perform_combo_step(_combo_step + 1)
		else:
			_combo_buffered = false
			_combo_reset_timer = 0.40
			_attack_lunge_vel = 0.0
			velocity = Vector2.ZERO
			state = State.IDLE


func _handle_air_attack_state(delta: float, move_vec: Vector2) -> void:
	apply_ground_movement(move_vec, 0.9)
	_state_timer -= delta
	if is_grounded() or _state_timer <= 0.0:
		_end_active_hitbox()
		state = State.IDLE


func _handle_power_state(delta: float) -> void:
	velocity = Vector2(_attack_lunge_vel, 0.0)
	_attack_lunge_vel = move_toward(_attack_lunge_vel, 0.0, 1400.0 * delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		_end_active_hitbox()
		_attack_lunge_vel = 0.0
		velocity = Vector2.ZERO
		state = State.IDLE


func _handle_hitstun_state(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1680.0 * delta)
	hitstun_timer -= delta
	if hitstun_timer <= 0.0:
		state = State.IDLE
		velocity = Vector2.ZERO


func _handle_knockdown_state(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1120.0 * delta)
	if is_grounded():
		knockdown_timer -= delta
		if knockdown_timer <= 0.24:
			_play_anim("getup")
		if knockdown_timer <= 0.0:
			is_knocked_down = false
			invuln_timer = 0.5
			state = State.IDLE


# ---------------------------------------------------------------------------
# Moveset Implementations (10/10 Moves from docs/characters/jj.md)
# ---------------------------------------------------------------------------

func perform_combo_step(step: int) -> void:
	_combo_step = clampi(step, 0, 2)
	_combo_buffered = false
	_is_holding_attack = false
	_idle_timer = 0.0
	_playing_idle_personality = false
	state = State.ATTACK
	velocity = Vector2.ZERO

	var spd: float = stats.get_combo_speed_mult(armor_level) if stats != null else 1.0
	match _combo_step:
		0:
			# Nordic Hack — heavy horizontal axe chop
			_state_timer = 0.30 / spd
			_attack_lunge_vel = float(facing) * 180.0
			_play_anim("attack_1")
			_activate_hitbox_scaled(melee_hitbox, _atk_nordic_hack, 0.111, 0.12, 0.14)
		1:
			# Pommel Smash — iron axe haft thrust (high stun)
			_state_timer = 0.32 / spd
			_attack_lunge_vel = float(facing) * 260.0
			_play_anim("attack_2")
			_activate_hitbox_scaled(melee_hitbox, _atk_pommel_smash, 0.111, 0.13, 0.10)
		2:
			# Jarl's Execution — massive two-handed overhead slam (knockdown)
			_state_timer = 0.44 / spd
			_attack_lunge_vel = float(facing) * 220.0
			_play_anim("attack_3")
			_activate_hitbox_scaled(melee_hitbox, _atk_jarls_execution, 0.111, 0.16, 0.18, false, true)


func perform_hold_attack() -> void:
	# Schedule Breaker — Guard Break downward cleave
	_is_holding_attack = false
	_combo_step = 0
	_idle_timer = 0.0
	_playing_idle_personality = false
	state = State.ATTACK
	_state_timer = 0.44
	_attack_lunge_vel = float(facing) * 320.0
	velocity = Vector2(_attack_lunge_vel, 0.0)
	_play_anim("attack_hold_release")
	_activate_hitbox_scaled(melee_hitbox, _atk_schedule_breaker, 0.111, 0.18, 0.14, false, true)
	status_popup.emit("SCHEDULE BREAKER!", Color(1.0, 0.42, 0.25))


func perform_dash_attack() -> void:
	# Shoulder-Check Cleave
	_is_holding_attack = false
	_combo_step = 0
	_idle_timer = 0.0
	state = State.ATTACK
	_state_timer = 0.32
	_attack_lunge_vel = float(facing) * (stats.get_move_speed(armor_level) if stats != null else 412.0) * 1.55
	velocity = Vector2(_attack_lunge_vel, 0.0)
	_play_anim("attack_dash")
	_activate_hitbox_scaled(melee_hitbox, _atk_shoulder_cleave, 0.111, 0.16, 0.08)


func perform_air_attack() -> void:
	# Diving Axe Slam
	_is_holding_attack = false
	_idle_timer = 0.0
	_is_diving_slam = true
	state = State.AIR_ATTACK
	_state_timer = 0.34
	z_velocity = minf(z_velocity, -860.0)
	_play_anim("attack_air")
	_activate_hitbox_scaled(melee_hitbox, _atk_diving_slam, 0.111, 0.22, 0.06, false, true)


func perform_anti_air_attack() -> void:
	# Skyrim Uppercut
	_is_holding_attack = false
	_idle_timer = 0.0
	_is_diving_slam = false
	state = State.AIR_ATTACK
	_state_timer = 0.32
	z_velocity = maxf(z_velocity, 740.0)
	_apply_squash(Vector2(0.88, 1.16))
	_play_anim("attack_anti_air")
	_activate_hitbox_scaled(melee_hitbox, _atk_skyrim_uppercut, 0.111, 0.18, 0.08)


func trigger_special() -> bool:
	# Dragon Shout Whirlwind (35% Mana) — 2.0s dramatic pause + 360° knockback + i-frames
	if mana == null or not mana.spend(SPECIAL_MANA_COST):
		return false
	_end_active_hitbox()
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.SPECIAL
	_state_timer = 2.00
	_attack_lunge_vel = 0.0
	invuln_timer = maxf(invuln_timer, 2.25)
	_cinematic_active = true
	_cinematic_kind = &"special"
	_cinematic_timer = 0.0
	_cinematic_stage = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	HitstopManager.trigger_global_freeze(120)
	_play_anim("special_35")
	GameAudio.duck_bgm(2.2, -10.0)
	GameAudio.play_voice(&"voice_jj_special", 0.5, 0.02, 250)
	GameAudio.play_sfx(&"jj_fus_ro_horn", 1.0, 0.0, 120)
	GameAudio.play_sfx(&"special_burst", 0.5, 0.0, 120)
	status_popup.emit("FUS RO! WHIRLWIND!", Color(1.0, 0.35, 0.25))
	return true


func trigger_whirlwind_impact() -> void:
	if _cinematic_active and _cinematic_kind == &"special" and _cinematic_stage >= 1:
		return
	if _cinematic_active and _cinematic_kind == &"special":
		_cinematic_stage = 1
	_activate_hitbox_scaled(special_hitbox, _atk_dragon_shout, 0.111, 0.24, 0.0, true, true)
	if _time_stop_overlay != null:
		_time_stop_overlay.play_super_flash(0.18)
	if _cinematic_vfx != null:
		_cinematic_vfx.play_dragon_shout_whirlwind(global_position)
	_apply_whirlwind_direct_hits()
	GameAudio.play_sfx(&"jj_axe_cleave", 0.8, 0.02, 120)
	_apply_squash(Vector2(1.20, 0.84))
	HitstopManager.add_shake(0.45)
	if get_parent() != null:
		HitSpark.spawn(get_parent(), global_position + Vector2(float(facing) * 90.0, -90.0), true)
		HitSpark.spawn(get_parent(), global_position + Vector2(-float(facing) * 90.0, -90.0), true)


func _apply_whirlwind_direct_hits() -> void:
	if get_tree() == null:
		return
	var shout_data: AttackData = _build_scaled_attack(_atk_dragon_shout, 0.111)
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var diff: Vector2 = (enemy as Node2D).global_position - global_position
		if absf(diff.x) <= 340.0 and absf(diff.y) <= 140.0:
			var enemy_hurtbox: Hurtbox = enemy.get_node_or_null("Hurtbox") as Hurtbox
			if enemy_hurtbox != null:
				enemy_hurtbox.invulnerable = false
				enemy_hurtbox.receive_hit(special_hitbox, shout_data)
			elif enemy is FighterBase:
				var fb: FighterBase = enemy as FighterBase
				if fb.health != null:
					fb.health.take_damage(shout_data.damage)
				fb.trigger_hit_flash()
			if get_parent() != null:
				HitSpark.spawn(get_parent(), (enemy as Node2D).global_position + Vector2(0.0, -110.0), true)


func trigger_ultimate() -> bool:
	# Nordic Rage Rampage (100% Mana) — 3.0s dramatic pause, Sundial Snap + Full-Screen Crimson Cyclone
	if mana == null or not mana.spend(ULTIMATE_MANA_COST):
		return false
	_end_active_hitbox()
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.ULTIMATE
	_state_timer = 3.00
	_attack_lunge_vel = 0.0
	invuln_timer = maxf(invuln_timer, 3.35)
	_ult_rampage_pending = false
	_ult_rampage_timer = 0.0
	_cinematic_active = true
	_cinematic_kind = &"ultimate"
	_cinematic_timer = 0.0
	_cinematic_stage = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	HitstopManager.trigger_global_freeze(180)
	_play_anim("ultimate_solo")
	GameAudio.duck_bgm(3.2, -14.0)
	GameAudio.play_sfx(&"super_freeze", 1.0, 0.0, 200)
	GameAudio.play_sfx(&"jj_sundial_snap", 1.2, 0.0, 200)
	GameAudio.play_voice(&"voice_jj_ult", 1.2, 0.02, 300)
	if _super_cutin != null:
		_super_cutin.play_cutin(
			"NORDIC RAGE RAMPAGE!",
			"WE ARE BEHIND SCHEDULE!!",
			0.72,
			portrait_texture,
			Color(0.28, 0.04, 0.04, 0.88),
			Color(1.0, 0.34, 0.22, 1.0),
			Color(1.0, 0.88, 0.38, 1.0)
		)
	status_popup.emit("NORDIC RAGE RAMPAGE!", Color(1.0, 0.24, 0.22))
	return true


func trigger_rampage_flash() -> void:
	if _cinematic_active and _cinematic_kind == &"ultimate" and _cinematic_stage >= 1:
		return
	if _cinematic_active and _cinematic_kind == &"ultimate":
		_cinematic_stage = 1
	if _time_stop_overlay != null:
		_time_stop_overlay.play_super_flash(0.24)
	HitstopManager.add_shake(0.38)
	_apply_squash(Vector2(0.90, 1.14))
	if get_parent() != null:
		HitSpark.spawn(get_parent(), global_position + Vector2(0.0, -152.0), true)
	if not _cinematic_active:
		_ult_rampage_pending = true
		_ult_rampage_timer = 0.72


func trigger_sundial_rage_freeze() -> void:
	if _cinematic_active and _cinematic_kind == &"ultimate" and _cinematic_stage >= 2:
		return
	if _cinematic_active and _cinematic_kind == &"ultimate":
		_cinematic_stage = 2
	var stop_dur: float = 1.35
	if get_tree() != null:
		for enemy: Node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy) and enemy.has_method("freeze_in_time"):
				enemy.call("freeze_in_time", stop_dur)
	if _time_stop_overlay != null:
		_time_stop_overlay.play_rage_tint(2.20)
	if _cinematic_vfx != null:
		_cinematic_vfx.play_sundial_crest(global_position, 1.50)
	GameAudio.play_sfx(&"jj_nordic_ult", 1.4, 0.0, 200)
	HitstopManager.add_shake(0.50)


func _execute_nordic_rampage_impact() -> void:
	_ult_rampage_pending = false

	var ult_data: AttackData = _build_scaled_attack(_atk_nordic_rampage, 0.085)
	_clear_enemy_time_stop()
	if _time_stop_overlay != null:
		_time_stop_overlay.play_super_flash(0.22)
	HitstopManager.add_shake(0.85)
	_apply_squash(Vector2(1.22, 0.84))

	var hit_enemies: Array[Node] = []
	if get_tree() != null:
		for enemy: Node in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy):
				continue
			hit_enemies.append(enemy)
			if get_parent() != null and enemy is Node2D:
				HitSpark.spawn(get_parent(), (enemy as Node2D).global_position + Vector2(0.0, -90.0), true)
			var enemy_hurtbox: Hurtbox = enemy.get_node_or_null("Hurtbox") as Hurtbox
			if enemy_hurtbox != null:
				enemy_hurtbox.invulnerable = false
				enemy_hurtbox.receive_hit(special_hitbox, ult_data)
			elif enemy is FighterBase:
				var fb: FighterBase = enemy as FighterBase
				if fb.health != null:
					fb.health.take_damage(ult_data.damage)
				fb.trigger_hit_flash()

	if _cinematic_vfx != null:
		_cinematic_vfx.play_rampage_cyclone(global_position, hit_enemies)
	GameAudio.play_sfx(&"jj_seismic_shatter", 1.5, 0.0, 150)
	status_popup.emit("WE ARE BEHIND SCHEDULE!!", Color(1.0, 0.28, 0.24))


func _process_cinematic(delta: float) -> void:
	_cinematic_timer += delta
	invuln_timer = maxf(invuln_timer, 0.35)
	velocity = Vector2.ZERO
	if _cinematic_kind == &"special":
		if _cinematic_timer >= 0.24 and _cinematic_stage < 1:
			trigger_whirlwind_impact()
		if _cinematic_timer >= 0.38 and _cinematic_stage < 2:
			_cinematic_stage = 2
			_clear_enemy_hit_flashes()
		if _cinematic_timer >= 2.00:
			_finish_cinematic()
	elif _cinematic_kind == &"ultimate":
		if _cinematic_timer >= 0.26 and _cinematic_stage < 1:
			trigger_rampage_flash()
		if _cinematic_timer >= 0.55 and _cinematic_stage < 2:
			trigger_sundial_rage_freeze()
		if _cinematic_timer >= 1.85 and _cinematic_stage < 3:
			_cinematic_stage = 3
			_execute_nordic_rampage_impact()
		if _cinematic_timer >= 1.98 and _cinematic_stage < 4:
			_cinematic_stage = 4
			_clear_enemy_hit_flashes()
		if _cinematic_timer >= 3.00:
			_finish_cinematic()


func _clear_enemy_hit_flashes() -> void:
	if get_tree() == null:
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is FighterBase):
			continue
		var fb: FighterBase = enemy as FighterBase
		fb.set("_flash_frames", 0)
		var mat_variant: Variant = fb.get("_hit_flash_material")
		if mat_variant is ShaderMaterial:
			(mat_variant as ShaderMaterial).set_shader_parameter("flash_amount", 0.0)


func _clear_enemy_time_stop() -> void:
	if get_tree() == null:
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if enemy.has_method("unfreeze_from_time"):
			enemy.call("unfreeze_from_time")


func _finish_cinematic() -> void:
	_cinematic_active = false
	_cinematic_kind = &""
	_cinematic_timer = 0.0
	_cinematic_stage = 0
	process_mode = Node.PROCESS_MODE_INHERIT
	_clear_enemy_time_stop()
	_clear_enemy_hit_flashes()
	if _time_stop_overlay != null:
		_time_stop_overlay.clear_effects()
	_end_active_hitbox()
	_attack_lunge_vel = 0.0
	velocity = Vector2.ZERO
	state = State.IDLE
	_play_anim("idle")


func start_duo_callout() -> void:
	if state == State.DUO_CALLOUT:
		return
	_end_active_hitbox()
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.DUO_CALLOUT
	velocity = Vector2.ZERO
	_play_anim("duo_callout")
	if duo_rune_circle != null:
		duo_rune_circle.visible = true
	GameAudio.play_sfx(&"duo_callout", 0.0, 0.02, 200)
	duo_callout_started.emit(self, global_position)
	status_popup.emit("DUO CALL-OUT! HURRY UP!", Color(1.0, 0.32, 0.26))


func end_duo_callout() -> void:
	if duo_rune_circle != null:
		duo_rune_circle.visible = false
	if state == State.DUO_CALLOUT:
		state = State.IDLE
		_play_anim("idle")
	duo_callout_ended.emit(self)


# ---------------------------------------------------------------------------
# Personality Loops (Intro / Idle 3s / Victory)
# ---------------------------------------------------------------------------

func play_intro() -> void:
	state = State.INTRO
	_state_timer = 0.72
	_idle_timer = 0.0
	_playing_idle_personality = false
	_play_anim("intro")
	status_popup.emit("WE'RE BEHIND SCHEDULE!", Color(1.0, 0.55, 0.35))


func play_victory() -> void:
	_end_active_hitbox()
	state = State.VICTORY
	velocity = Vector2.ZERO
	_play_anim("victory")
	GameAudio.play_voice(&"voice_jj_victory", 0.5, 0.02, 1000)
	status_popup.emit("NEXT STAGE, MOVE IT!", Color(1.0, 0.78, 0.32))


# ---------------------------------------------------------------------------
# Armor Progression (Lv. 0 -> Lv. 3 "The Hair Transplant") & Herbal Tea Craving
# ---------------------------------------------------------------------------

func set_armor_level(new_level: int) -> void:
	armor_level = clampi(new_level, 0, 3)
	var active_anim: StringName = StringName(anim_player.current_animation) if (anim_player != null and anim_player.is_playing()) else &"idle"
	_apply_sprite_sheet_for_anim(active_anim, true)
	if stats != null:
		move_speed_x = stats.get_move_speed(armor_level)
		if mana != null:
			mana.arcana_stat = stats.get_arcana(armor_level)
		if health != null:
			var prev_max: int = health.max_hp
			var new_max: int = stats.get_max_hp(armor_level)
			health.max_hp = new_max
			if new_max > prev_max:
				health.current_hp = mini(new_max, health.current_hp + (new_max - prev_max))
			else:
				health.current_hp = mini(new_max, health.current_hp)
			health.health_changed.emit(health.current_hp, health.max_hp)
	_sync_overcharge_state()
	armor_level_changed.emit(armor_level, overcharge_timer)


func apply_armor_level(new_level: int) -> void:
	set_armor_level(new_level)


func _setup_overcharge_vfx() -> void:
	if sprite != null and OVERCHARGE_AURA_SHADER != null:
		_overcharge_material = ShaderMaterial.new()
		_overcharge_material.shader = OVERCHARGE_AURA_SHADER
		_overcharge_material.set_shader_parameter("flash_amount", 0.0)
		_overcharge_material.set_shader_parameter("flash_color", Color.WHITE)
		_overcharge_material.set_shader_parameter("overcharge_amount", 0.0)
		_overcharge_material.set_shader_parameter("pulse_time", 0.0)
		_overcharge_material.set_shader_parameter("aura_color", CRIMSON_AURA_COLOR)
		sprite.material = _overcharge_material
		_hit_flash_material = _overcharge_material

	if overcharge_aura == null:
		return
	overcharge_aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var old_poly: Node = overcharge_aura.get_node_or_null("CrimsonAura")
	if old_poly is CanvasItem:
		(old_poly as CanvasItem).visible = false

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var spark_img: Image = Image.create(6, 6, false, Image.FORMAT_RGBA8)
	spark_img.fill(Color.WHITE)
	var spark_tex: ImageTexture = ImageTexture.create_from_image(spark_img)

	_crimson_sparks = CPUParticles2D.new()
	_crimson_sparks.name = "CrimsonRageSparks"
	_crimson_sparks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crimson_sparks.material = add_mat
	_crimson_sparks.texture = spark_tex
	_crimson_sparks.position = Vector2(0.0, -160.0)
	_crimson_sparks.amount = 20
	_crimson_sparks.lifetime = 0.75
	_crimson_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_crimson_sparks.emission_rect_extents = Vector2(78.0, 140.0)
	_crimson_sparks.direction = Vector2(0.0, -1.0)
	_crimson_sparks.spread = 28.0
	_crimson_sparks.gravity = Vector2(0.0, -85.0)
	_crimson_sparks.initial_velocity_min = 70.0
	_crimson_sparks.initial_velocity_max = 165.0
	_crimson_sparks.scale_amount_min = 0.8
	_crimson_sparks.scale_amount_max = 1.5
	var spark_ramp := Gradient.new()
	spark_ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	spark_ramp.colors = PackedColorArray([
		Color(1.0, 0.85, 0.45, 0.95),
		Color(1.0, 0.28, 0.16, 0.9),
		Color(0.75, 0.05, 0.05, 0.0),
	])
	_crimson_sparks.color_ramp = spark_ramp
	overcharge_aura.add_child(_crimson_sparks)


func _sync_overcharge_state() -> void:
	var active: bool = (armor_level == 3)
	if overcharge_aura != null:
		overcharge_aura.visible = active
	if _crimson_sparks != null:
		_crimson_sparks.emitting = active
	if _overcharge_material != null:
		_overcharge_material.set_shader_parameter("overcharge_amount", 1.0 if active else 0.0)


func collect_relic() -> void:
	if armor_level < 3:
		apply_armor_level(armor_level + 1)
	if armor_level == 3:
		overcharge_timer = overcharge_duration
		apply_armor_level(3)
		GameAudio.play_sfx(&"level_up_overcharge", 1.0, 0.0, 200)
		GameAudio.play_voice(&"voice_jj_lv3", 1.0, 0.02, 500)
		HeroFeedbackVfx.play_level_up(self, "LV.3 THE HAIR TRANSPLANT!!", Color(1.0, 0.28, 0.25, 1.0))
		status_popup.emit("LV.3 THE HAIR TRANSPLANT!!", Color(1.0, 0.28, 0.25))
	else:
		GameAudio.play_sfx(&"pickup_relic", 0.5, 0.0, 150)
		HeroFeedbackVfx.play_level_up(self, "NORDIC ARMOR LV.%d!" % armor_level, Color(1.0, 0.62, 0.32, 1.0))
		status_popup.emit("NORDIC ARMOR LV.%d!" % armor_level, Color(1.0, 0.62, 0.32))


func collect_item(item: ItemData) -> bool:
	if item == null or health == null or mana == null:
		return false

	var hp_pct: float = item.hp_restore_pct
	var mana_pct: float = item.mana_restore_pct
	var is_craving: bool = (stats != null and item.id == stats.craving_item_id) or (hero_id in item.favorite_heroes)
	if is_craving:
		hp_pct += item.bonus_hp_pct
		mana_pct += item.bonus_mana_pct
		_show_craving_emote()

	var hp_gain: int = health.heal_percent(hp_pct)
	var mp_before: float = mana.current_mana
	if mana_pct > 0.0:
		mana.add_mana_percent(mana_pct)
	var mp_gain: int = roundi(mana.current_mana - mp_before)

	var lines: Array[String] = []
	if hp_gain > 0:
		lines.append("+%d HP" % hp_gain)
	if mp_gain > 0:
		lines.append("+%d MP" % mp_gain)
	if is_craving:
		lines.append("CRAVING BONUS!")
	if lines.is_empty():
		if get_tree() != null:
			get_tree().call_group("stage_hud", "add_gold", 50)
		GameManager.record_player_gold(player_index, 50)
		lines.append("+50 BONUS GOLD")

	var col: Color = Color(0.55, 1.0, 0.62, 1.0) if is_craving else Color(0.45, 1.0, 0.55, 1.0)
	HeroFeedbackVfx.play_item_pickup(self, item.display_name, lines, col)
	if item.id in [&"lays", &"doritos"]:
		GameAudio.play_sfx(&"pickup_crunch", 0.0, 0.04, 80)
	elif item.id in [&"coke", &"kalimotxo", &"cocktail"]:
		GameAudio.play_sfx(&"pickup_fizz", 0.0, 0.04, 80)
	else:
		GameAudio.play_sfx(&"pickup_snack", 0.0, 0.04, 80)
	if is_craving:
		GameAudio.play_sfx(&"pickup_craving", 0.5, 0.0, 120)
	GameAudio.play_voice(&"voice_jj_food", 0.0, 0.02, 4000)
	trigger_hit_flash(3)
	return true


func _show_craving_emote() -> void:
	_craving_timer = 1.4
	if craving_emote != null:
		craving_emote.visible = true
		craving_emote.position.y = -250.0


func _tick_craving_emote(delta: float) -> void:
	if _craving_timer <= 0.0:
		return
	_craving_timer = maxf(0.0, _craving_timer - delta)
	if craving_emote != null:
		craving_emote.position.y = -250.0 - (1.4 - _craving_timer) * 18.0
		if _craving_timer <= 0.0:
			craving_emote.visible = false


func _tick_overcharge(delta: float) -> void:
	if armor_level != 3:
		return
	overcharge_timer = maxf(0.0, overcharge_timer - delta)
	armor_level_changed.emit(armor_level, overcharge_timer)
	if overcharge_timer <= 0.0:
		apply_armor_level(2)
		status_popup.emit("HAIR TRANSPLANT ENDED -> LV.2", Color(0.92, 0.86, 0.82))


# ---------------------------------------------------------------------------
# Combat Helpers & Damage Scaling
# ---------------------------------------------------------------------------

func _build_scaled_attack(base_data: AttackData, per_point: float) -> AttackData:
	var copy: AttackData = base_data.duplicate() as AttackData
	if stats != null:
		copy.damage = stats.scale_physical_damage(base_data.damage, armor_level, -1, per_point)
	return copy


func preview_scaled_damage(base_data: AttackData, per_point: float = 0.111) -> int:
	return _build_scaled_attack(base_data, per_point).damage


func _activate_hitbox_scaled(
	box: Hitbox,
	base_data: AttackData,
	per_point: float,
	active_window: float,
	strike_delay: float = 0.0,
	show_whirlwind: bool = false,
	heavy_shake: bool = false
) -> void:
	if box == null or base_data == null:
		return
	var scaled: AttackData = _build_scaled_attack(base_data, per_point)
	if box == melee_hitbox:
		var cue: StringName = &"jj_axe_swing"
		if scaled.attack_name == &"pommel_smash":
			cue = &"jj_pommel_bash"
		elif scaled.attack_name == &"shoulder_check_cleave":
			cue = &"jj_shoulder_rush"
		elif scaled.is_guard_break or scaled.causes_knockdown or heavy_shake:
			cue = &"jj_axe_cleave"
		GameAudio.play_sfx(cue, -1.0, 0.06, 45)
	if strike_delay <= 0.0:
		_pending_hitbox = null
		_pending_attack_data = null
		_active_hitbox = box
		_hitbox_active_window = active_window
		box.activate(scaled)
		if show_whirlwind and whirlwind_ring != null:
			whirlwind_ring.visible = true
		if heavy_shake:
			HitstopManager.add_shake(0.28)
			spawn_ground_dust(true)
	else:
		_pending_hitbox = box
		_pending_attack_data = scaled
		_pending_hitbox_window = active_window
		_pending_strike_timer = strike_delay
		_pending_show_whirlwind = show_whirlwind
		_pending_heavy_shake = heavy_shake


func _fire_pending_hitbox() -> void:
	var box: Hitbox = _pending_hitbox
	var data: AttackData = _pending_attack_data
	var win: float = _pending_hitbox_window
	var show_whirlwind: bool = _pending_show_whirlwind
	var heavy_shake: bool = _pending_heavy_shake
	_pending_hitbox = null
	_pending_attack_data = null
	_pending_strike_timer = 0.0
	_pending_show_whirlwind = false
	_pending_heavy_shake = false
	if box != null and data != null:
		_active_hitbox = box
		_hitbox_active_window = win
		box.activate(data)
		_apply_squash(Vector2(1.16, 0.86) if heavy_shake else Vector2(1.10, 0.92))
		if show_whirlwind and whirlwind_ring != null:
			whirlwind_ring.visible = true
		if heavy_shake:
			HitstopManager.add_shake(0.30)
			spawn_ground_dust(true)


func _end_active_hitbox() -> void:
	_pending_hitbox = null
	_pending_attack_data = null
	_pending_strike_timer = 0.0
	_pending_show_whirlwind = false
	_pending_heavy_shake = false
	if _active_hitbox != null:
		_active_hitbox.deactivate()
		_active_hitbox = null
	if whirlwind_ring != null:
		whirlwind_ring.visible = false


func _on_hitbox_hit_landed(target_node: Node2D, data: AttackData) -> void:
	if data.mana_gain > 0.0 and mana != null:
		mana.add_mana(data.mana_gain, true)
	var actors: Array = [self]
	if target_node is FighterBase:
		actors.append(target_node)
	HitstopManager.trigger_hitstop(data.hitstop_frames, actors)
	if data.is_guard_break:
		GameAudio.play_sfx(&"guard_break", 0.5, 0.04, 60)
	elif data.causes_knockdown or data.hitstop_frames >= 5:
		GameAudio.play_sfx(&"hit_heavy", 0.5, 0.05, 45)
	else:
		GameAudio.play_sfx(&"hit_light", 0.0, 0.06, 40)


func _on_hurtbox_hit_received(attacker_hitbox: Hitbox, data: AttackData) -> void:
	if state in [State.KNOCKDOWN, State.INTRO, State.VICTORY] or invuln_timer > 0.0:
		return
	_end_active_hitbox()
	_attack_lunge_vel = 0.0
	_is_holding_attack = false
	_is_diving_slam = false
	_apply_squash(Vector2(1.16, 0.86))
	if state == State.DUO_CALLOUT:
		end_duo_callout()
	if health != null:
		health.take_damage(data.damage)
	if mana != null:
		mana.add_mana(7.0, false)
	trigger_hit_flash()

	var dir_x: float = 1.0
	if attacker_hitbox != null and attacker_hitbox.owner_fighter != null:
		dir_x = 1.0 if global_position.x >= attacker_hitbox.owner_fighter.global_position.x else -1.0

	if data.causes_knockdown or (health != null and health.is_dead()):
		GameAudio.play_sfx(&"hero_knockdown", 0.0, 0.04, 120)
		GameAudio.play_voice(&"voice_jj_hurt", 0.0, 0.06, 150)
		state = State.KNOCKDOWN
		is_knocked_down = true
		knockdown_timer = 0.68
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)
		z_velocity = maxf(480.0, data.knockback.y)
		_play_anim("knockdown")
	else:
		GameAudio.play_sfx(&"hero_hurt", -1.0, 0.05, 90)
		GameAudio.play_voice(&"voice_jj_hurt", -1.0, 0.06, 150)
		state = State.HITSTUN
		hitstun_timer = data.hitstun
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)
		_play_anim("hurt")


func _on_health_died() -> void:
	_end_active_hitbox()
	overcharge_timer = 0.0
	apply_armor_level(0)
	if GameManager.handle_hero_ko(player_index):
		if health != null:
			health.reset()
		is_knocked_down = false
		state = State.IDLE
		_play_anim("idle")
		status_popup.emit("KO! -1 LIFE (LV.0)", Color(1.0, 0.45, 0.30))
		start_angel_respawn()
	else:
		enter_ko_down()


func enter_ko_down() -> void:
	_end_active_hitbox()
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	z_height = 0.0
	z_velocity = 0.0
	_sync_visuals_to_z_height()
	is_knocked_down = true
	invuln_timer = 0.0
	if hurtbox != null:
		hurtbox.invulnerable = true
		hurtbox.set_deferred("monitorable", false)
	state = State.KNOCKDOWN
	_play_anim("knockdown")
	modulate = Color(1.0, 1.0, 1.0, 0.45)
	set_physics_process(false)
	status_popup.emit("CONTINUE?", Color(1.0, 0.28, 0.24))


func revive_from_ko() -> void:
	overcharge_timer = 0.0
	apply_armor_level(0)
	if health != null:
		health.reset()
	if hurtbox != null:
		hurtbox.set_deferred("monitorable", true)
		hurtbox.invulnerable = true
	is_knocked_down = false
	modulate = Color.WHITE
	state = State.IDLE
	_play_anim("idle")
	set_physics_process(true)
	status_popup.emit("BACK IN ACTION!", Color(0.45, 1.0, 0.55))
	start_angel_respawn(0.35)


func on_landed() -> void:
	super.on_landed()
	if _is_diving_slam:
		_is_diving_slam = false
		spawn_ground_dust(true)
		HitstopManager.add_shake(0.24)
		_apply_squash(Vector2(1.22, 0.80))
	else:
		_apply_squash(Vector2(1.16, 0.86))
	if state in [State.IDLE, State.MOVE]:
		_play_anim("land")


func _apply_sprite_sheet_for_anim(anim_name: StringName, preserve_frame: bool = false) -> void:
	if sprite == null:
		return
	var effective_tier: int = clampi(armor_level, 0, 3)
	var sheets: Dictionary = TIER_SHEETS[effective_tier]
	var sheet_key: StringName = &"idle"

	match anim_name:
		&"idle", &"idle_personality", &"duo_callout":
			sheet_key = &"idle"
		&"walk", &"dash", &"intro":
			sheet_key = &"walk"
		&"attack_1", &"attack_dash", &"attack_anti_air":
			sheet_key = &"attack_1"
		&"attack_2":
			sheet_key = &"attack_2"
		&"attack_3", &"attack_air":
			sheet_key = &"attack_3"
		&"attack_hold_charge", &"attack_hold_release":
			sheet_key = &"attack_hold"
		&"special_35":
			sheet_key = &"special_35"
		&"ultimate_solo":
			sheet_key = &"ultimate_solo"
		&"jump_rise", &"jump_fall", &"land":
			sheet_key = &"jump"
		&"hurt":
			sheet_key = &"hurt"
		&"knockdown", &"getup":
			sheet_key = &"knockdown"
		&"victory":
			sheet_key = &"victory"
		_:
			sheet_key = &"idle"

	var tex: Texture2D = sheets.get(sheet_key, sheets[&"idle"]) as Texture2D
	if sprite.texture != tex or sprite.hframes != 9 or sprite.vframes != 1 or sprite.offset != SPRITE_BASE_OFFSET or _base_sprite_scale != SPRITE_BASE_SCALE:
		var prev_frame: int = sprite.frame
		sprite.frame = 0
		sprite.texture = tex
		sprite.hframes = 9
		sprite.vframes = 1
		sprite.offset = SPRITE_BASE_OFFSET
		_base_sprite_scale = SPRITE_BASE_SCALE
		sprite.scale = _base_sprite_scale * _squash_scale
		sprite.frame = clampi(prev_frame, 0, 8) if preserve_frame else 0


func _apply_squash(target: Vector2) -> void:
	_squash_scale = target
	if sprite != null:
		sprite.scale = _base_sprite_scale * _squash_scale


func _play_anim(anim_name: StringName) -> void:
	_apply_sprite_sheet_for_anim(anim_name)
	if anim_player != null and anim_player.has_animation(anim_name):
		if anim_player.current_animation != anim_name or not anim_player.is_playing():
			anim_player.play(anim_name)


func _sync_vfx(delta: float) -> void:
	if sprite != null:
		if state == State.IDLE:
			var t_sec: float = float(Time.get_ticks_msec()) * 0.001
			var bob_y: float = sin(t_sec * 3.0) * 2.5
			if _playing_idle_personality:
				# Impatient boot-tap & calming breath pulse
				bob_y += -absf(sin(t_sec * 5.2)) * 3.0
			sprite.position = Vector2(0.0, roundf(bob_y))
		elif state != State.CHARGING and sprite.position != Vector2.ZERO:
			sprite.position = Vector2.ZERO
	if _squash_scale != Vector2.ONE:
		_squash_scale = _squash_scale.lerp(Vector2.ONE, minf(1.0, 14.0 * delta))
		if _squash_scale.distance_squared_to(Vector2.ONE) < 0.0001:
			_squash_scale = Vector2.ONE
		if sprite != null:
			sprite.scale = _base_sprite_scale * _squash_scale
	if duo_rune_circle != null and duo_rune_circle.visible:
		duo_rune_circle.rotation += delta * 2.6
	if whirlwind_ring != null and whirlwind_ring.visible:
		whirlwind_ring.rotation += delta * 14.0
	if overcharge_aura != null and overcharge_aura.visible:
		_overcharge_pulse_time += delta
		if _overcharge_material != null:
			_overcharge_material.set_shader_parameter("pulse_time", _overcharge_pulse_time)
