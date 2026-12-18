class_name NatHero
extends FighterBase

## Playable Hero: Ñat (White Mage) — ~415 px Hi-Bit CPS-1 sprite, Lv.0-Lv.3 armor swaps,
## 0-Mana physical fallbacks, Coffee craving (+15% MP), 3s personality loops,
## and Fashionably Late (Time-Stop + 50% Party Heal) Ultimate.

signal armor_level_changed(level: int, overcharge_remaining: float)
signal status_popup(text: String, color: Color)
signal duo_callout_started(hero: FighterBase, world_pos: Vector2)
signal duo_callout_ended(hero: FighterBase)
signal time_stop_triggered(duration: float)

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
		&"idle": preload("res://assets/sprites/heroes/nat/lv0/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/nat/lv0/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/nat/lv0/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/nat/lv0/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/nat/lv0/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/nat/lv0/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/nat/lv0/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/nat/lv0/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/nat/lv0/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/nat/lv0/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/nat/lv0/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/nat/lv0/victory.png"),
	},
	{
		&"idle": preload("res://assets/sprites/heroes/nat/lv1/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/nat/lv1/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/nat/lv1/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/nat/lv1/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/nat/lv1/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/nat/lv1/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/nat/lv1/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/nat/lv1/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/nat/lv1/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/nat/lv1/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/nat/lv1/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/nat/lv1/victory.png"),
	},
	{
		&"idle": preload("res://assets/sprites/heroes/nat/lv2/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/nat/lv2/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/nat/lv2/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/nat/lv2/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/nat/lv2/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/nat/lv2/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/nat/lv2/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/nat/lv2/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/nat/lv2/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/nat/lv2/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/nat/lv2/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/nat/lv2/victory.png"),
	},
]
const OVERCHARGE_AURA_SHADER: Shader = preload("res://src/vfx/overcharge_aura.gdshader")
const TRIFORCE_PULSE_VFX: PackedScene = preload("res://src/vfx/triforce_pulse.tscn")
const SACRED_LIGHT_BEAM_VFX: PackedScene = preload("res://src/vfx/sacred_light_beam.tscn")

const IDLE_PERSONALITY_DELAY: float = 3.0
const HOLD_ATTACK_THRESHOLD: float = 0.50
const CHARGE_ENTER_DELAY: float = 0.12
const DOUBLE_TAP_WINDOW: float = 0.25
const DASH_DURATION: float = 0.22
const DASH_SPEED_MULT: float = 1.65
const JUMP_ATTACK_WINDOW: float = 0.08
const DUO_HOLD_THRESHOLD: float = 0.35
const TIME_STOP_DURATION: float = 1.10

const TRIFORCE_PULSE_COST: float = 5.0
const LIGHT_BEAM_COST: float = 10.0
const RISING_UPPER_COST: float = 6.0
const SPECIAL_MANA_COST: float = 35.0
const ULTIMATE_MANA_COST: float = 100.0

@export var player_index: int = 0
@export var hero_id: StringName = &"nat"
@export var stats: HeroStats = preload("res://data/heroes/nat_stats.tres")
@export var portrait_texture: Texture2D = preload("res://assets/sprites/heroes/nat/portrait.png")
@export var play_intro_on_ready: bool = true
@export var overcharge_duration: float = 22.0

var state: State = State.IDLE
var armor_level: int = 0
var overcharge_timer: float = 0.0
var last_attack_used_fallback: bool = false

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
var _pending_show_beam: bool = false
var _pending_show_nova: bool = false
var _ult_shatter_pending: bool = false
var _ult_shatter_timer: float = 0.0
var _craving_timer: float = 0.0
var _step_trail_timer: float = 0.0
var _squash_scale: Vector2 = Vector2.ONE
var _base_sprite_scale: Vector2 = Vector2.ONE
var _attack_lunge_vel: float = 0.0
var _time_stop_overlay: TimeStopOverlay = null
var _super_cutin: SuperCutIn = null
var _cinematic_vfx: NatCinematicVFX = null
var _cinematic_active: bool = false
var _cinematic_kind: StringName = &""
var _cinematic_timer: float = 0.0
var _cinematic_stage: int = 0
var _overcharge_material: ShaderMaterial = null
var _halo_sprite: Sprite2D = null
var _eye_glow: Node2D = null
var _gold_sparks: CPUParticles2D = null
var _espresso_steam: CPUParticles2D = null
var _overcharge_pulse_time: float = 0.0

var _last_tap_dir: int = 0
var _last_tap_timer: float = 0.0
var _prev_move_x: int = 0

var _atk_poke: AttackData
var _atk_sweep: AttackData
var _atk_pulse: AttackData
var _atk_whack_fallback: AttackData
var _atk_light_beam: AttackData
var _atk_thrust_fallback: AttackData
var _atk_dash_thrust: AttackData
var _atk_aerial_arc: AttackData
var _atk_rising_upper: AttackData
var _atk_upper_fallback: AttackData
var _atk_sanctuary_nova: AttackData
var _atk_fashionably_late: AttackData

@onready var sprite: Sprite2D = $VisualPivot/Sprite2D
@onready var cast_point: Marker2D = $VisualPivot/CastPoint
@onready var overcharge_aura: Node2D = $VisualPivot/OverchargeAura
@onready var duo_rune_circle: Node2D = $VisualPivot/DuoRuneCircle
@onready var beam_visual: ColorRect = $VisualPivot/BeamVisual
@onready var nova_ring: Polygon2D = $VisualPivot/NovaRing
@onready var craving_emote: Label = $CravingEmote
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var mana: ManaComponent = $ManaComponent
@onready var melee_hitbox: Hitbox = $GroundHitboxes/MeleeHitbox
@onready var beam_hitbox: Hitbox = $GroundHitboxes/BeamHitbox
@onready var special_hitbox: Hitbox = $GroundHitboxes/SpecialHitbox


func _ready() -> void:
	super._ready()
	add_to_group("players")
	use_procedural_weapon_smear = false
	_setup_overcharge_vfx()
	_time_stop_overlay = TimeStopOverlay.new()
	add_child(_time_stop_overlay)
	_super_cutin = SuperCutIn.new()
	add_child(_super_cutin)
	_cinematic_vfx = NatCinematicVFX.new()
	add_child(_cinematic_vfx)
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
	if beam_hitbox != null:
		beam_hitbox.hit_landed.connect(_on_hitbox_hit_landed)
	if special_hitbox != null:
		special_hitbox.hit_landed.connect(_on_hitbox_hit_landed)

	apply_armor_level(armor_level)
	if play_intro_on_ready:
		play_intro()
	else:
		state = State.IDLE
		_play_anim("idle")


func _init_attacks() -> void:
	_atk_poke = _make_attack(&"staff_poke", 12, Vector2(192.0, 0.0), 0.20, 3, 56.0, 7.0, false, false)
	_atk_sweep = _make_attack(&"golden_sweep", 15, Vector2(232.0, 0.0), 0.22, 4, 56.0, 9.0, false, false)
	_atk_pulse = _make_attack(&"triforce_pulse", 30, Vector2(520.0, 580.0), 0.34, 6, 64.0, 0.0, false, true)
	_atk_whack_fallback = _make_attack(&"heavy_staff_whack", 19, Vector2(440.0, 520.0), 0.30, 5, 56.0, 11.0, false, true)
	_atk_light_beam = _make_attack(&"sacred_light_beam", 38, Vector2(560.0, 480.0), 0.36, 6, 72.0, 0.0, true, true)
	_atk_thrust_fallback = _make_attack(&"staff_thrust", 22, Vector2(460.0, 440.0), 0.30, 5, 56.0, 12.0, true, true)
	_atk_dash_thrust = _make_attack(&"espresso_dash_thrust", 18, Vector2(420.0, 320.0), 0.28, 5, 56.0, 10.0, false, true)
	_atk_aerial_arc = _make_attack(&"aerial_staff_arc", 16, Vector2(300.0, 0.0), 0.24, 4, 56.0, 9.0, false, false, -72.0, 272.0)
	_atk_rising_upper = _make_attack(&"rising_triforce_upper", 20, Vector2(320.0, 720.0), 0.30, 5, 64.0, 0.0, false, false, -48.0, 336.0)
	_atk_upper_fallback = _make_attack(&"staff_upper", 14, Vector2(280.0, 600.0), 0.24, 4, 56.0, 9.0, false, false, -48.0, 336.0)
	_atk_sanctuary_nova = _make_attack(&"sanctuary_nova", 34, Vector2(640.0, 620.0), 0.40, 7, 120.0, 0.0, false, true)
	_atk_fashionably_late = _make_attack(&"fashionably_late", 77, Vector2(800.0, 760.0), 0.55, 8, 3996.0, 0.0, true, true)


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
	if _cinematic_active:
		_process_cinematic(delta)
		_sync_vfx(delta)
		return
	if tick_common_timers(delta):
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

	if _ult_shatter_pending:
		_ult_shatter_timer -= delta
		if _ult_shatter_timer <= 0.0:
			_execute_time_stop_shatter()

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
		if sprite != null and _attack_hold_time >= 0.32:
			var is_ready: bool = _attack_hold_time >= HOLD_ATTACK_THRESHOLD
			var amp_x: float = 4.0 if is_ready else 2.0
			var amp_y: float = 2.0 if is_ready else 1.0
			sprite.position = Vector2(
				sin(_attack_hold_time * 85.0) * amp_x,
				cos(_attack_hold_time * 110.0) * amp_y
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
	_attack_lunge_vel = move_toward(_attack_lunge_vel, 0.0, 1800.0 * delta)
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
			_combo_reset_timer = 0.36
			_attack_lunge_vel = 0.0
			velocity = Vector2.ZERO
			state = State.IDLE


func _handle_air_attack_state(delta: float, move_vec: Vector2) -> void:
	apply_ground_movement(move_vec, 1.0)
	_state_timer -= delta
	if is_grounded() or _state_timer <= 0.0:
		_end_active_hitbox()
		state = State.IDLE


func _handle_power_state(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer <= 0.0:
		_end_active_hitbox()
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
		if knockdown_timer <= 0.20:
			_play_anim("getup")
		if knockdown_timer <= 0.0:
			is_knocked_down = false
			invuln_timer = 0.5
			state = State.IDLE


# ---------------------------------------------------------------------------
# Moveset Implementations (10/10 Moves + 0-Mana Fallbacks)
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
			last_attack_used_fallback = false
			_state_timer = 0.30 / spd
			_attack_lunge_vel = 0.0
			_play_anim("attack_1")
			_activate_hitbox_scaled(melee_hitbox, _atk_poke, false, 0.10, 0.14, 0.075)
		1:
			last_attack_used_fallback = false
			_state_timer = 0.34 / spd
			_attack_lunge_vel = 0.0
			_play_anim("attack_2")
			_activate_hitbox_scaled(melee_hitbox, _atk_sweep, false, 0.10, 0.15, 0.075)
		2:
			if mana != null and mana.spend(TRIFORCE_PULSE_COST):
				last_attack_used_fallback = false
				_state_timer = 0.38 / spd
				_attack_lunge_vel = 0.0
				_play_anim("attack_3")
				GameAudio.play_sfx(&"nat_triforce_cast", 0.0, 0.03, 55)
			else:
				last_attack_used_fallback = true
				_state_timer = 0.38 / spd
				_attack_lunge_vel = 0.0
				_play_anim("attack_3_fallback")
				_activate_hitbox_scaled(melee_hitbox, _atk_whack_fallback, false, 0.165, 0.15, 0.09)
				status_popup.emit("0 MP -> STAFF WHACK", Color(0.95, 0.85, 0.65))


func perform_hold_attack() -> void:
	_is_holding_attack = false
	_combo_step = 0
	_idle_timer = 0.0
	_playing_idle_personality = false
	state = State.ATTACK
	_attack_lunge_vel = 0.0
	velocity = Vector2.ZERO

	if mana != null and mana.spend(LIGHT_BEAM_COST):
		last_attack_used_fallback = false
		_state_timer = 0.38
		_play_anim("attack_hold_release")
		GameAudio.play_sfx(&"nat_beam_cast", 0.5, 0.02, 80)
	else:
		last_attack_used_fallback = true
		_state_timer = 0.28
		_attack_lunge_vel = 0.0
		_play_anim("attack_hold_fallback")
		_activate_hitbox_scaled(melee_hitbox, _atk_thrust_fallback, false, 0.165, 0.15, 0.08)
		status_popup.emit("0 MP -> STAFF THRUST", Color(0.95, 0.85, 0.65))


func perform_dash_attack() -> void:
	_is_holding_attack = false
	_combo_step = 0
	_idle_timer = 0.0
	state = State.ATTACK
	_state_timer = 0.24
	last_attack_used_fallback = false
	_attack_lunge_vel = float(facing) * (stats.get_move_speed(armor_level) if stats != null else 440.0) * 1.45
	velocity = Vector2(_attack_lunge_vel, 0.0)
	_play_anim("attack_dash")
	_activate_hitbox_scaled(melee_hitbox, _atk_dash_thrust, false, 0.165, 0.16, 0.04)


func perform_air_attack() -> void:
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.AIR_ATTACK
	_state_timer = 0.25
	last_attack_used_fallback = false
	_play_anim("attack_air")
	_activate_hitbox_scaled(melee_hitbox, _atk_aerial_arc, false, 0.165, 0.16, 0.06)


func perform_anti_air_attack() -> void:
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.AIR_ATTACK
	_state_timer = 0.28
	z_velocity = maxf(z_velocity, 700.0)
	_apply_squash(Vector2(0.88, 1.14))

	if mana != null and mana.spend(RISING_UPPER_COST):
		last_attack_used_fallback = false
		_play_anim("attack_anti_air")
		GameAudio.play_sfx(&"nat_triforce_cast", 0.0, 0.04, 60)
		_activate_hitbox_scaled(melee_hitbox, _atk_rising_upper, true, 0.10, 0.18, 0.06)
	else:
		last_attack_used_fallback = true
		_play_anim("attack_anti_air_fallback")
		_activate_hitbox_scaled(melee_hitbox, _atk_upper_fallback, false, 0.165, 0.16, 0.06)
		status_popup.emit("0 MP -> STAFF UPPER", Color(0.95, 0.85, 0.65))


func trigger_special() -> bool:
	if mana == null or not mana.spend(SPECIAL_MANA_COST):
		return false
	_end_active_hitbox()
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.SPECIAL
	_state_timer = 2.00
	invuln_timer = maxf(invuln_timer, 2.25)
	_cinematic_active = true
	_cinematic_kind = &"special"
	_cinematic_timer = 0.0
	_cinematic_stage = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	HitstopManager.trigger_global_freeze(120)
	_play_anim("special_35")
	GameAudio.duck_bgm(2.2, -10.0)
	GameAudio.play_voice(&"voice_nat_special", 0.5, 0.02, 250)
	GameAudio.play_sfx(&"nat_nova_bell", 1.0, 0.0, 120)
	GameAudio.play_sfx(&"special_burst", 0.5, 0.0, 120)
	status_popup.emit("SANCTUARY NOVA!", Color(1.0, 0.88, 0.35))
	return true


func trigger_sanctuary_nova_impact() -> void:
	if _cinematic_active and _cinematic_kind == &"special" and _cinematic_stage >= 1:
		return
	if _cinematic_active and _cinematic_kind == &"special":
		_cinematic_stage = 1
	_activate_hitbox_scaled(special_hitbox, _atk_sanctuary_nova, true, 0.10, 0.24, 0.0, false, true)
	if _time_stop_overlay != null:
		_time_stop_overlay.play_super_flash(0.18)
	if _cinematic_vfx != null:
		_cinematic_vfx.play_sanctuary_nova(global_position)
	_apply_nova_direct_hits()
	GameAudio.play_sfx(&"nat_heal_chime", 0.0, 0.02, 120)
	_apply_squash(Vector2(1.20, 0.84))
	HitstopManager.add_shake(0.45)
	if get_parent() != null:
		HitSpark.spawn(get_parent(), global_position + Vector2(float(facing) * 48.0, -48.0), true)
		HitSpark.spawn(get_parent(), global_position + Vector2(float(facing) * 158.0, -32.0), true)
		HitSpark.spawn(get_parent(), global_position + Vector2(float(facing) * -62.0, -32.0), true)


func _apply_nova_direct_hits() -> void:
	if get_tree() == null:
		return
	var nova_data: AttackData = _build_scaled_attack(_atk_sanctuary_nova, true, 0.10)
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var diff: Vector2 = (enemy as Node2D).global_position - global_position
		if absf(diff.x) <= 320.0 and absf(diff.y) <= 140.0:
			var enemy_hurtbox: Hurtbox = enemy.get_node_or_null("Hurtbox") as Hurtbox
			if enemy_hurtbox != null:
				enemy_hurtbox.invulnerable = false
				enemy_hurtbox.receive_hit(special_hitbox, nova_data)
			elif enemy is FighterBase:
				var fb: FighterBase = enemy as FighterBase
				if fb.health != null:
					fb.health.take_damage(nova_data.damage)
				fb.trigger_hit_flash()
			if get_parent() != null:
				HitSpark.spawn(get_parent(), (enemy as Node2D).global_position + Vector2(0.0, -140.0), true)


func trigger_ultimate() -> bool:
	if mana == null or not mana.spend(ULTIMATE_MANA_COST):
		return false
	_end_active_hitbox()
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.ULTIMATE
	_state_timer = 3.00
	invuln_timer = maxf(invuln_timer, 3.35)
	_ult_shatter_pending = false
	_ult_shatter_timer = 0.0
	_cinematic_active = true
	_cinematic_kind = &"ultimate"
	_cinematic_timer = 0.0
	_cinematic_stage = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	HitstopManager.trigger_global_freeze(180)
	_play_anim("ultimate_solo")
	GameAudio.duck_bgm(3.2, -14.0)
	GameAudio.play_sfx(&"super_freeze", 1.0, 0.0, 200)
	GameAudio.play_sfx(&"nat_ult_bell_choir", 1.5, 0.0, 200)
	GameAudio.play_voice(&"voice_nat_ult", 1.5, 0.02, 300)
	if _super_cutin != null:
		_super_cutin.play_cutin("FASHIONABLY LATE!", "TIME-STOP + 50% PARTY HEAL", 0.72)
	status_popup.emit("FASHIONABLY LATE!", Color(1.0, 0.94, 0.45))
	return true


func trigger_super_flash() -> void:
	if _cinematic_active and _cinematic_kind == &"ultimate" and _cinematic_stage >= 1:
		return
	if _cinematic_active and _cinematic_kind == &"ultimate":
		_cinematic_stage = 1
	if _time_stop_overlay != null:
		_time_stop_overlay.play_super_flash(0.24)
	HitstopManager.add_shake(0.36)
	_apply_squash(Vector2(0.92, 1.12))
	if get_parent() != null:
		HitSpark.spawn(get_parent(), global_position + Vector2(-float(facing) * 13.0, -265.0), true)


func trigger_time_stop_snap() -> void:
	if _cinematic_active and _cinematic_kind == &"ultimate" and _cinematic_stage >= 2:
		return
	if _cinematic_active and _cinematic_kind == &"ultimate":
		_cinematic_stage = 2
	var stop_dur: float = 1.45 if _cinematic_active else TIME_STOP_DURATION
	var overlay_dur: float = 2.20 if _cinematic_active else TIME_STOP_DURATION
	if get_tree() != null:
		for enemy: Node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy):
				if enemy.has_method("freeze_in_time"):
					enemy.call("freeze_in_time", stop_dur)
				elif not _cinematic_active and enemy is FighterBase:
					(enemy as FighterBase).apply_hitstop(145)

	if _time_stop_overlay != null:
		_time_stop_overlay.play_time_stop(overlay_dur)
	if _cinematic_vfx != null:
		_cinematic_vfx.play_arcane_clock(global_position, 1.55)
	GameAudio.play_sfx(&"nat_time_stop", 1.2, 0.0, 200)
	GameAudio.play_sfx(&"nat_ult_scream_beam", 1.5, 0.0, 200)
	time_stop_triggered.emit(stop_dur)
	HitstopManager.add_shake(0.50)
	_ult_shatter_pending = true
	_ult_shatter_timer = 1.30 if _cinematic_active else 0.72


func _execute_time_stop_shatter() -> void:
	if not _ult_shatter_pending:
		return
	_ult_shatter_pending = false

	var ult_data: AttackData = _build_scaled_attack(_atk_fashionably_late, true, 0.073)
	_clear_enemy_time_stop()
	if _time_stop_overlay != null:
		_time_stop_overlay.play_super_flash(0.22)
	HitstopManager.add_shake(0.80)

	var allies: Array[Node] = []
	if get_tree() != null:
		for enemy: Node in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy):
				continue
			var enemy_hurtbox: Hurtbox = enemy.get_node_or_null("Hurtbox") as Hurtbox
			if enemy_hurtbox != null:
				enemy_hurtbox.invulnerable = false
				enemy_hurtbox.receive_hit(special_hitbox, ult_data)
			elif enemy is FighterBase:
				var fb: FighterBase = enemy as FighterBase
				if fb.health != null:
					fb.health.take_damage(ult_data.damage)
				fb.trigger_hit_flash()
			if get_parent() != null and enemy is Node2D:
				HitSpark.spawn(get_parent(), (enemy as Node2D).global_position + Vector2(0.0, -140.0), true)

		for ally: Node in get_tree().get_nodes_in_group("players"):
			if not is_instance_valid(ally):
				continue
			allies.append(ally)
			var ally_hp: HealthComponent = ally.get_node_or_null("HealthComponent") as HealthComponent
			if ally_hp != null and not ally_hp.is_dead():
				ally_hp.heal_percent(0.50)

	if _cinematic_vfx != null:
		_cinematic_vfx.play_time_shatter(global_position, allies)
	GameAudio.play_sfx(&"nat_beam_cast", 1.2, 0.0, 120)
	GameAudio.play_sfx(&"nat_heal_chime", 1.0, 0.0, 200)
	status_popup.emit("TIME SHATTER + 50% PARTY HEAL!", Color(1.0, 0.96, 0.55))


func _process_cinematic(delta: float) -> void:
	_cinematic_timer += delta
	invuln_timer = maxf(invuln_timer, 0.35)
	velocity = Vector2.ZERO
	if _cinematic_kind == &"special":
		if _cinematic_timer >= 0.23 and _cinematic_stage < 1:
			trigger_sanctuary_nova_impact()
		if _cinematic_timer >= 0.36 and _cinematic_stage < 2:
			_cinematic_stage = 2
			_clear_enemy_hit_flashes()
		if _cinematic_timer >= 2.00:
			_finish_cinematic()
	elif _cinematic_kind == &"ultimate":
		if _cinematic_timer >= 0.26 and _cinematic_stage < 1:
			trigger_super_flash()
		if _cinematic_timer >= 0.55 and _cinematic_stage < 2:
			trigger_time_stop_snap()
		if _cinematic_timer >= 1.85 and _cinematic_stage < 3:
			_cinematic_stage = 3
			_execute_time_stop_shatter()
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
		elif enemy.get("_time_stop_timer") != null:
			enemy.set("_time_stop_timer", 0.0)
		if enemy is FighterBase:
			var fb: FighterBase = enemy as FighterBase
			fb.hitstop_timer = 0.0
			if fb.visual_pivot != null:
				fb.visual_pivot.modulate = Color.WHITE


func _finish_cinematic() -> void:
	_clear_enemy_time_stop()
	_clear_enemy_hit_flashes()
	_cinematic_active = false
	_cinematic_kind = &""
	_cinematic_timer = 0.0
	_cinematic_stage = 0
	process_mode = Node.PROCESS_MODE_INHERIT
	_end_active_hitbox()
	if _super_cutin != null:
		_super_cutin.clear_cutin()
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
	status_popup.emit("DUO CALL-OUT!", Color(1.0, 0.9, 0.35))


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
	_state_timer = 0.75
	_idle_timer = 0.0
	_playing_idle_personality = false
	_play_anim("intro")
	status_popup.emit("SORRY I'M LATE!", Color(1.0, 0.92, 0.55))


func play_victory() -> void:
	_end_active_hitbox()
	state = State.VICTORY
	velocity = Vector2.ZERO
	_play_anim("victory")
	GameAudio.play_voice(&"voice_nat_victory", 0.5, 0.02, 1000)


# ---------------------------------------------------------------------------
# Armor Progression (Lv. 0 -> Lv. 3 Overcharge) & Coffee Craving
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
		sprite.material = _overcharge_material
		_hit_flash_material = _overcharge_material

	if overcharge_aura == null:
		return
	overcharge_aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var old_halo: Node = overcharge_aura.get_node_or_null("HaloPoly")
	if old_halo is CanvasItem:
		(old_halo as CanvasItem).visible = false

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Floating pixel-art Triforce Halo
	_halo_sprite = Sprite2D.new()
	_halo_sprite.name = "TriforceHalo"
	_halo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_halo_sprite.texture = _create_triforce_halo_texture()
	_halo_sprite.material = add_mat
	_halo_sprite.position = Vector2(0.0, -282.0)
	_halo_sprite.scale = Vector2(1.9, 1.9)
	overcharge_aura.add_child(_halo_sprite)

	# Glowing golden eyes aligned with 192x192@1.42x idle head
	_eye_glow = Node2D.new()
	_eye_glow.name = "GoldenEyes"
	_eye_glow.z_index = 10
	for eye_x: float in [7.0, 20.0]:
		var eye_halo := ColorRect.new()
		eye_halo.color = Color(1.0, 0.85, 0.22, 0.72)
		eye_halo.material = add_mat
		eye_halo.size = Vector2(10.0, 6.0)
		eye_halo.position = Vector2(eye_x - 5.0, -236.0 - 3.0)
		_eye_glow.add_child(eye_halo)

		var eye_core := ColorRect.new()
		eye_core.color = Color(1.0, 0.98, 0.78, 1.0)
		eye_core.size = Vector2(5.0, 3.0)
		eye_core.position = Vector2(eye_x - 2.5, -236.0 - 1.5)
		_eye_glow.add_child(eye_core)
	overcharge_aura.add_child(_eye_glow)

	var spark_tex: ImageTexture = _create_pixel_particle_texture(Color(1.0, 1.0, 1.0, 1.0), 4)
	_gold_sparks = CPUParticles2D.new()
	_gold_sparks.name = "OverchargeSparks"
	_gold_sparks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gold_sparks.material = add_mat
	_gold_sparks.texture = spark_tex
	_gold_sparks.position = Vector2(0.0, -114.0)
	_gold_sparks.amount = 22
	_gold_sparks.lifetime = 0.85
	_gold_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_gold_sparks.emission_rect_extents = Vector2(48.0, 96.0)
	_gold_sparks.direction = Vector2(0.0, -1.0)
	_gold_sparks.spread = 22.0
	_gold_sparks.gravity = Vector2(0.0, -60.0)
	_gold_sparks.initial_velocity_min = 65.0
	_gold_sparks.initial_velocity_max = 155.0
	_gold_sparks.scale_amount_min = 0.8
	_gold_sparks.scale_amount_max = 1.6
	var spark_ramp := Gradient.new()
	spark_ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	spark_ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 0.85, 0.95),
		Color(1.0, 0.86, 0.25, 0.9),
		Color(1.0, 0.55, 0.08, 0.0),
	])
	_gold_sparks.color_ramp = spark_ramp
	overcharge_aura.add_child(_gold_sparks)

	# Rising Espresso Steam wisps
	_espresso_steam = CPUParticles2D.new()
	_espresso_steam.name = "EspressoSteam"
	_espresso_steam.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_espresso_steam.texture = spark_tex
	_espresso_steam.position = Vector2(0.0, -152.0)
	_espresso_steam.amount = 14
	_espresso_steam.lifetime = 1.15
	_espresso_steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_espresso_steam.emission_rect_extents = Vector2(36.0, 62.0)
	_espresso_steam.direction = Vector2(0.15, -1.0).normalized()
	_espresso_steam.spread = 18.0
	_espresso_steam.gravity = Vector2(0.0, -45.0)
	_espresso_steam.initial_velocity_min = 50.0
	_espresso_steam.initial_velocity_max = 110.0
	_espresso_steam.scale_amount_min = 1.2
	_espresso_steam.scale_amount_max = 2.4
	var steam_ramp := Gradient.new()
	steam_ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	steam_ramp.colors = PackedColorArray([
		Color(0.86, 0.68, 0.45, 0.55),
		Color(1.0, 0.92, 0.72, 0.4),
		Color(1.0, 0.95, 0.85, 0.0),
	])
	_espresso_steam.color_ramp = steam_ramp
	overcharge_aura.add_child(_espresso_steam)


func _create_pixel_particle_texture(col: Color, px_size: int) -> ImageTexture:
	var img: Image = Image.create(px_size, px_size, false, Image.FORMAT_RGBA8)
	img.fill(col)
	return ImageTexture.create_from_image(img)


func _create_triforce_halo_texture() -> ImageTexture:
	var w: int = 24
	var h: int = 18
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var gold: Color = Color(1.0, 0.88, 0.25, 1.0)
	var bright: Color = Color(1.0, 0.98, 0.72, 1.0)
	var draw_tri := func(cx: int, top_y: int, tri_h: int) -> void:
		for dy in range(tri_h):
			var half_w: int = int(floor(float(dy) * 0.75))
			for dx in range(-half_w, half_w + 1):
				var px: int = cx + dx
				var py: int = top_y + dy
				if px >= 0 and px < w and py >= 0 and py < h:
					var is_edge: bool = (abs(dx) == half_w or dy == 0 or dy == tri_h - 1)
					img.set_pixel(px, py, bright if is_edge else gold)
	draw_tri.call(12, 1, 7)
	draw_tri.call(7, 9, 7)
	draw_tri.call(17, 9, 7)
	return ImageTexture.create_from_image(img)


func _sync_overcharge_state() -> void:
	var active: bool = (armor_level == 3)
	if overcharge_aura != null:
		overcharge_aura.visible = active
	if _gold_sparks != null:
		_gold_sparks.emitting = active
	if _espresso_steam != null:
		_espresso_steam.emitting = active
	if _overcharge_material != null:
		_overcharge_material.set_shader_parameter("overcharge_amount", 1.0 if active else 0.0)


func collect_relic() -> void:
	if armor_level < 3:
		apply_armor_level(armor_level + 1)
	if armor_level == 3:
		overcharge_timer = overcharge_duration
		apply_armor_level(3)
		GameAudio.play_sfx(&"level_up_overcharge", 1.0, 0.0, 200)
		GameAudio.play_voice(&"voice_nat_lv3", 1.0, 0.02, 500)
		HeroFeedbackVfx.play_level_up(self, "LV.3 RADIANT ARCH-MAGE!", Color(1.0, 0.92, 0.25, 1.0))
		status_popup.emit("LV.3 RADIANT ARCH-MAGE!", Color(1.0, 0.92, 0.25))
	else:
		GameAudio.play_sfx(&"pickup_relic", 0.5, 0.0, 150)
		HeroFeedbackVfx.play_level_up(self, "VESTMENTS LV.%d!" % armor_level, Color(1.0, 0.85, 0.35, 1.0))
		status_popup.emit("VESTMENTS LV.%d!" % armor_level, Color(1.0, 0.85, 0.35))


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

	var col: Color = Color(1.0, 0.88, 0.28, 1.0) if is_craving else Color(0.45, 1.0, 0.55, 1.0)
	HeroFeedbackVfx.play_item_pickup(self, item.display_name, lines, col)
	if item.id in [&"lays", &"doritos"]:
		GameAudio.play_sfx(&"pickup_crunch", 0.0, 0.04, 80)
	elif item.id in [&"coke", &"kalimotxo", &"cocktail"]:
		GameAudio.play_sfx(&"pickup_fizz", 0.0, 0.04, 80)
	else:
		GameAudio.play_sfx(&"pickup_snack", 0.0, 0.04, 80)
	if is_craving:
		GameAudio.play_sfx(&"pickup_craving", 0.5, 0.0, 120)
	GameAudio.play_voice(&"voice_nat_food", 0.0, 0.02, 4000)
	trigger_hit_flash(3)
	return true


func _show_craving_emote() -> void:
	_craving_timer = 1.4
	if craving_emote != null:
		craving_emote.visible = true
		craving_emote.position.y = -280.0


func _tick_craving_emote(delta: float) -> void:
	if _craving_timer <= 0.0:
		return
	_craving_timer = maxf(0.0, _craving_timer - delta)
	if craving_emote != null:
		craving_emote.position.y = -280.0 - (1.4 - _craving_timer) * 18.0
		if _craving_timer <= 0.0:
			craving_emote.visible = false


func _tick_overcharge(delta: float) -> void:
	if armor_level != 3:
		return
	overcharge_timer = maxf(0.0, overcharge_timer - delta)
	armor_level_changed.emit(armor_level, overcharge_timer)
	if overcharge_timer <= 0.0:
		apply_armor_level(2)
		status_popup.emit("OVERCHARGE END -> LV.2", Color(0.92, 0.9, 0.85))


# ---------------------------------------------------------------------------
# Combat Helpers & Damage Scaling
# ---------------------------------------------------------------------------

func _build_scaled_attack(base_data: AttackData, is_magic: bool, per_point: float) -> AttackData:
	var copy: AttackData = base_data.duplicate() as AttackData
	if stats != null:
		copy.damage = stats.scale_magic_damage(base_data.damage, armor_level, -1, per_point) if is_magic else stats.scale_physical_damage(base_data.damage, armor_level, -1, per_point)
	return copy


func preview_scaled_damage(base_data: AttackData, is_magic: bool, per_point: float = 0.10) -> int:
	return _build_scaled_attack(base_data, is_magic, per_point).damage


func _activate_hitbox_scaled(
	box: Hitbox,
	base_data: AttackData,
	is_magic: bool,
	per_point: float,
	active_window: float,
	strike_delay: float = 0.0,
	show_beam: bool = false,
	show_nova: bool = false
) -> void:
	if box == null or base_data == null:
		return
	var scaled: AttackData = _build_scaled_attack(base_data, is_magic, per_point)
	if box == melee_hitbox:
		var cue: StringName = &"nat_staff_sweep"
		if scaled.attack_name in [&"staff_poke", &"espresso_dash_thrust", &"staff_thrust_fallback"]:
			cue = &"nat_staff_pierce"
		elif scaled.attack_name == &"staff_whack_fallback":
			cue = &"nat_staff_whack"
		GameAudio.play_sfx(cue, -1.0, 0.06, 45)
	if strike_delay <= 0.0:
		_pending_hitbox = null
		_pending_attack_data = null
		_active_hitbox = box
		_hitbox_active_window = active_window
		box.activate(scaled)
		if show_beam and beam_visual != null:
			beam_visual.visible = true
		if show_nova and nova_ring != null:
			nova_ring.visible = true
	else:
		_pending_hitbox = box
		_pending_attack_data = scaled
		_pending_hitbox_window = active_window
		_pending_strike_timer = strike_delay
		_pending_show_beam = show_beam
		_pending_show_nova = show_nova


func _fire_pending_hitbox() -> void:
	var box: Hitbox = _pending_hitbox
	var data: AttackData = _pending_attack_data
	var win: float = _pending_hitbox_window
	var show_beam: bool = _pending_show_beam
	var show_nova: bool = _pending_show_nova
	_pending_hitbox = null
	_pending_attack_data = null
	_pending_strike_timer = 0.0
	_pending_show_beam = false
	_pending_show_nova = false
	if box != null and data != null:
		_active_hitbox = box
		_hitbox_active_window = win
		box.activate(data)
		_apply_squash(Vector2(1.18, 0.85) if show_nova else Vector2(1.10, 0.93))
		if show_beam and beam_visual != null:
			beam_visual.visible = true
		if show_nova and nova_ring != null:
			nova_ring.visible = true


func _end_active_hitbox() -> void:
	_pending_hitbox = null
	_pending_attack_data = null
	_pending_strike_timer = 0.0
	_pending_show_beam = false
	_pending_show_nova = false
	if _active_hitbox != null:
		_active_hitbox.deactivate()
		_active_hitbox = null
	if beam_visual != null:
		beam_visual.visible = false
	if nova_ring != null:
		nova_ring.visible = false


func _on_hitbox_hit_landed(target_node: Node2D, data: AttackData) -> void:
	if data.mana_gain > 0.0 and mana != null:
		mana.add_mana(data.mana_gain, true)
	var actors: Array = [self]
	if target_node is FighterBase:
		actors.append(target_node)
	HitstopManager.add_shake(0.18 if data.hitstop_frames >= 5 else 0.09)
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
	_apply_squash(Vector2(1.15, 0.88))
	if state == State.DUO_CALLOUT:
		end_duo_callout()
	if health != null:
		health.take_damage(data.damage)
	if mana != null:
		mana.add_mana(6.0, false)
	trigger_hit_flash()

	var dir_x: float = 1.0
	if attacker_hitbox != null and attacker_hitbox.owner_fighter != null:
		dir_x = 1.0 if global_position.x >= attacker_hitbox.owner_fighter.global_position.x else -1.0

	if data.causes_knockdown or (health != null and health.is_dead()):
		GameAudio.play_sfx(&"hero_knockdown", 0.0, 0.04, 120)
		GameAudio.play_voice(&"voice_nat_hurt", 0.0, 0.06, 150)
		state = State.KNOCKDOWN
		is_knocked_down = true
		knockdown_timer = 0.65
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)
		z_velocity = maxf(480.0, data.knockback.y)
		_play_anim("knockdown")
	else:
		GameAudio.play_sfx(&"hero_hurt", -1.0, 0.05, 90)
		GameAudio.play_voice(&"voice_nat_hurt", -1.0, 0.06, 150)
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
	_apply_squash(Vector2(1.16, 0.86))
	if state in [State.IDLE, State.MOVE]:
		_play_anim("land")


func trigger_melee_strike_vfx(step: int) -> void:
	if get_parent() != null:
		if step == 0:
			HitSpark.spawn(get_parent(), global_position + Vector2(float(facing) * 116.0, -160.0), false)
			_apply_squash(Vector2(1.10, 0.92))
			HitstopManager.add_shake(0.08)
		elif step == 1:
			HitSpark.spawn(get_parent(), global_position + Vector2(float(facing) * 110.0, -138.0), true)
			_apply_squash(Vector2(1.13, 0.90))
			HitstopManager.add_shake(0.14)


func spawn_triforce_pulse_vfx() -> Node2D:
	if get_parent() == null or TRIFORCE_PULSE_VFX == null:
		return null
	var vfx: TriforcePulseVFX = TRIFORCE_PULSE_VFX.instantiate() as TriforcePulseVFX
	if vfx == null:
		return null
	var spawn_pos: Vector2 = cast_point.global_position if cast_point != null else (global_position + Vector2(float(facing) * 105.0, -187.0))
	get_parent().add_child(vfx)
	vfx.global_position = spawn_pos.round()
	var scaled: AttackData = _build_scaled_attack(_atk_pulse, true, 0.10)
	vfx.setup(self, facing, scaled, _on_hitbox_hit_landed)
	HitSpark.spawn(get_parent(), spawn_pos.round(), true)
	HitstopManager.add_shake(0.20)
	_apply_squash(Vector2(1.10, 0.93))
	return vfx


func spawn_sacred_light_beam_vfx() -> Node2D:
	if get_parent() == null or SACRED_LIGHT_BEAM_VFX == null:
		return null
	var vfx: SacredLightBeamVFX = SACRED_LIGHT_BEAM_VFX.instantiate() as SacredLightBeamVFX
	if vfx == null:
		return null
	var spawn_pos: Vector2 = cast_point.global_position if cast_point != null else (global_position + Vector2(float(facing) * 105.0, -187.0))
	get_parent().add_child(vfx)
	vfx.global_position = spawn_pos.round()
	var scaled: AttackData = _build_scaled_attack(_atk_light_beam, true, 0.10)
	vfx.setup(self, facing, scaled, _on_hitbox_hit_landed)
	_apply_squash(Vector2(1.12, 0.91))
	return vfx


func _apply_sprite_sheet_for_anim(anim_name: StringName, preserve_frame: bool = false) -> void:
	if sprite == null:
		return
	var effective_tier: int = clampi(armor_level, 0, 2)
	var sheets: Dictionary = TIER_SHEETS[effective_tier]
	var sheet_key: StringName = &"idle"
	var h_frames: int = 9

	if anim_name in [&"idle", &"idle_personality"]:
		sheet_key = &"idle"
		h_frames = 8
	elif anim_name in [&"walk", &"dash", &"intro"]:
		sheet_key = &"walk"
		h_frames = 8
	elif anim_name in [&"attack_1", &"attack_dash"]:
		sheet_key = &"attack_1"
	elif anim_name in [&"attack_2", &"attack_air"]:
		sheet_key = &"attack_2"
	elif anim_name in [&"attack_3", &"attack_3_fallback", &"attack_anti_air", &"attack_anti_air_fallback"]:
		sheet_key = &"attack_3"
	elif anim_name in [&"attack_hold_charge", &"attack_hold_release", &"attack_hold_fallback"]:
		sheet_key = &"attack_hold"
	elif anim_name == &"special_35":
		sheet_key = &"special_35"
	elif anim_name in [&"ultimate_solo", &"duo_callout"]:
		sheet_key = &"ultimate_solo"
	elif anim_name in [&"jump_rise", &"jump_fall", &"land"]:
		sheet_key = &"jump"
	elif anim_name == &"hurt":
		sheet_key = &"hurt"
	elif anim_name in [&"knockdown", &"getup"]:
		sheet_key = &"knockdown"
	elif anim_name == &"victory":
		sheet_key = &"victory"

	var tex: Texture2D = sheets.get(sheet_key, sheets[&"idle"]) as Texture2D
	var target_offset: Vector2 = Vector2(-96, -192)
	var target_scale: Vector2 = Vector2(1.42, 1.42)

	if _eye_glow != null:
		_eye_glow.visible = (armor_level == 3 and anim_name in [&"idle", &"idle_personality"])

	if sprite.texture != tex or sprite.hframes != h_frames or sprite.vframes != 1 or sprite.offset != target_offset or _base_sprite_scale != target_scale:
		var prev_frame: int = sprite.frame
		sprite.frame = 0
		sprite.texture = tex
		sprite.hframes = h_frames
		sprite.vframes = 1
		sprite.offset = target_offset
		_base_sprite_scale = target_scale
		sprite.scale = _base_sprite_scale * _squash_scale
		sprite.frame = clampi(prev_frame, 0, h_frames - 1) if preserve_frame else 0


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
			var bob_y: float = sin(t_sec * 3.4) * 2.5
			if _playing_idle_personality:
				# Gentle watch-check / espresso-sip sway during personality loop
				bob_y += sin(t_sec * 1.9) * 2.0
				sprite.position = Vector2(roundf(sin(t_sec * 1.6) * 2.0), roundf(bob_y))
			else:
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
		duo_rune_circle.rotation += delta * 2.4
	if overcharge_aura != null and overcharge_aura.visible:
		_overcharge_pulse_time += delta
		var pulse: float = 0.72 + 0.28 * sin(_overcharge_pulse_time * 7.5)
		if _overcharge_material != null:
			_overcharge_material.set_shader_parameter("pulse_time", _overcharge_pulse_time)
		if _halo_sprite != null:
			_halo_sprite.position.y = -282.0 + sin(_overcharge_pulse_time * 3.6) * 5.0
			_halo_sprite.modulate = Color(1.0, 0.96, 0.65, pulse)
		if _eye_glow != null:
			var breath_y: float = 4.0 if (sprite != null and sprite.frame >= 3 and sprite.frame <= 6) else 0.0
			_eye_glow.position.y = breath_y
			_eye_glow.modulate = Color(1.0, 0.95, 0.65, 0.80 + 0.20 * sin(_overcharge_pulse_time * 10.0))
