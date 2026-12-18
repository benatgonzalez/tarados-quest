class_name OskoHero
extends FighterBase

## Playable Hero: Osko (Black Mage) — ~385 px Hi-Bit CPS-1 sprite (192x192 cells @ 2.25x scale),
## highest Arcana glass-cannon nuker, fastest Mana charge, 0-Mana physical smoke fallbacks,
## Spanish "Nubes" craving (+15% MP), Lv.0-Lv.3 VIP Stonks Archmage armor evolution,
## dark magic projectiles/vortices, and "The Smoke Monster Arrives" Solo Ultimate.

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
		&"idle": preload("res://assets/sprites/heroes/osko/lv0/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/osko/lv0/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/osko/lv0/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/osko/lv0/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/osko/lv0/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/osko/lv0/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/osko/lv0/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/osko/lv0/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/osko/lv0/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/osko/lv0/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/osko/lv0/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/osko/lv0/victory.png"),
	},
	{
		&"idle": preload("res://assets/sprites/heroes/osko/lv1/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/osko/lv1/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/osko/lv1/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/osko/lv1/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/osko/lv1/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/osko/lv1/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/osko/lv1/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/osko/lv1/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/osko/lv1/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/osko/lv1/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/osko/lv1/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/osko/lv1/victory.png"),
	},
	{
		&"idle": preload("res://assets/sprites/heroes/osko/lv2/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/osko/lv2/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/osko/lv2/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/osko/lv2/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/osko/lv2/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/osko/lv2/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/osko/lv2/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/osko/lv2/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/osko/lv2/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/osko/lv2/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/osko/lv2/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/osko/lv2/victory.png"),
	},
	{
		&"idle": preload("res://assets/sprites/heroes/osko/lv3/idle.png"),
		&"walk": preload("res://assets/sprites/heroes/osko/lv3/walk.png"),
		&"attack_1": preload("res://assets/sprites/heroes/osko/lv3/attack_1.png"),
		&"attack_2": preload("res://assets/sprites/heroes/osko/lv3/attack_2.png"),
		&"attack_3": preload("res://assets/sprites/heroes/osko/lv3/attack_3.png"),
		&"attack_hold": preload("res://assets/sprites/heroes/osko/lv3/attack_hold.png"),
		&"special_35": preload("res://assets/sprites/heroes/osko/lv3/special_35.png"),
		&"ultimate_solo": preload("res://assets/sprites/heroes/osko/lv3/ultimate_solo.png"),
		&"jump": preload("res://assets/sprites/heroes/osko/lv3/jump.png"),
		&"hurt": preload("res://assets/sprites/heroes/osko/lv3/hurt.png"),
		&"knockdown": preload("res://assets/sprites/heroes/osko/lv3/knockdown.png"),
		&"victory": preload("res://assets/sprites/heroes/osko/lv3/victory.png"),
	},
]

const OVERCHARGE_AURA_SHADER: Shader = preload("res://src/vfx/overcharge_aura.gdshader")
const DARK_BOLT_VFX: PackedScene = preload("res://src/vfx/osko_dark_bolt.tscn")
const VOID_VORTEX_VFX: PackedScene = preload("res://src/vfx/osko_void_vortex.tscn")

const SPRITE_BASE_SCALE: Vector2 = Vector2(1.42, 1.42)
const SPRITE_BASE_OFFSET: Vector2 = Vector2(-96, -192)
const LV1_VIOLET_AURA: Color = Color(0.68, 0.34, 1.0, 1.0)
const LV2_GOLD_AURA: Color = Color(0.95, 0.72, 0.24, 1.0)
const LV3_EMERALD_AURA: Color = Color(0.20, 1.0, 0.56, 1.0)

const IDLE_PERSONALITY_DELAY: float = 3.0
const HOLD_ATTACK_THRESHOLD: float = 0.50
const CHARGE_ENTER_DELAY: float = 0.12
const DOUBLE_TAP_WINDOW: float = 0.25
const DASH_DURATION: float = 0.22
const DASH_SPEED_MULT: float = 1.65
const JUMP_ATTACK_WINDOW: float = 0.08
const DUO_HOLD_THRESHOLD: float = 0.35

const CANDY_BLAST_COST: float = 5.0
const CANDY_MORTAR_COST: float = 12.0
const SUGAR_POP_COST: float = 8.0
const SPECIAL_MANA_COST: float = 35.0
const ULTIMATE_MANA_COST: float = 100.0

@export var player_index: int = 0
@export var hero_id: StringName = &"osko"
@export var stats: HeroStats = preload("res://data/heroes/osko_stats.tres")
@export var portrait_texture: Texture2D = preload("res://assets/sprites/heroes/osko/portrait.png")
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
var _pending_is_magic: bool = false
var _pending_per_point: float = 0.165
var _pending_heavy_shake: bool = false
var _ult_eclipse_pending: bool = false
var _ult_eclipse_timer: float = 0.0
var _craving_timer: float = 0.0
var _overcharge_pulse_time: float = 0.0
var _personality_time: float = 0.0
var _victory_time: float = 0.0
var _squash_scale: Vector2 = Vector2.ONE
var _base_sprite_scale: Vector2 = SPRITE_BASE_SCALE
var _attack_lunge_vel: float = 0.0
var _overcharge_material: ShaderMaterial = null
var _eye_glow: Node2D = null
var _stonks_sparks: CPUParticles2D = null
var _black_smoke: CPUParticles2D = null
var _eclipse_overlay: CanvasLayer = null
var _eclipse_rect: ColorRect = null
var _eclipse_overlay_timer: float = 0.0
var _eclipse_overlay_max: float = 0.72
var _cinematic_vfx: OskoCinematicVFX = null
var _super_cutin: SuperCutIn = null
var _cinematic_active: bool = false
var _cinematic_kind: StringName = &""
var _cinematic_timer: float = 0.0
var _cinematic_stage: int = 0

var _last_tap_dir: int = 0
var _last_tap_timer: float = 0.0
var _prev_move_x: int = 0

var _atk_smoke_flick: AttackData
var _atk_manifesto_smack: AttackData
var _atk_candy_blast: AttackData
var _atk_smoke_shove_fallback: AttackData
var _atk_candy_mortar: AttackData
var _atk_dark_bolt_fallback: AttackData
var _atk_smoke_step_palm: AttackData
var _atk_aerial_drop: AttackData
var _atk_sugar_pop_upper: AttackData
var _atk_smoke_puff_fallback: AttackData
var _atk_color_bomb: AttackData
var _atk_smoke_monster: AttackData

@onready var sprite: Sprite2D = $VisualPivot/Sprite2D
@onready var cast_point: Marker2D = $VisualPivot/CastPoint
@onready var overcharge_aura: Node2D = $VisualPivot/OverchargeAura
@onready var duo_rune_circle: Node2D = $VisualPivot/DuoRuneCircle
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
	_setup_eclipse_overlay()
	_cinematic_vfx = OskoCinematicVFX.new()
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
	# Exact baseline damage table from docs/characters/osko.md (Stage 1 grunt = 100 HP)
	_atk_smoke_flick = _make_attack(&"smoke_flick", 9, Vector2(180.0, 0.0), 0.20, 3, 56.0, 8.0, false, false)
	_atk_manifesto_smack = _make_attack(&"manifesto_smack", 12, Vector2(220.0, 0.0), 0.24, 4, 60.0, 10.0, false, false)
	_atk_candy_blast = _make_attack(&"striped_candy_blast", 34, Vector2(540.0, 560.0), 0.34, 6, 72.0, 0.0, false, true)
	_atk_smoke_shove_fallback = _make_attack(&"smoke_shove", 16, Vector2(440.0, 480.0), 0.28, 5, 56.0, 12.0, false, true)
	_atk_candy_mortar = _make_attack(&"wrapped_candy_mortar", 46, Vector2(600.0, 540.0), 0.38, 7, 84.0, 0.0, true, true)
	_atk_dark_bolt_fallback = _make_attack(&"dark_bolt_staff", 18, Vector2(440.0, 420.0), 0.28, 5, 60.0, 13.0, true, true)
	_atk_smoke_step_palm = _make_attack(&"smoke_step_palm", 16, Vector2(420.0, 320.0), 0.28, 5, 60.0, 10.0, false, true)
	_atk_aerial_drop = _make_attack(&"aerial_candy_drop", 15, Vector2(300.0, 0.0), 0.24, 4, 64.0, 9.0, false, false, -72.0, 280.0)
	_atk_sugar_pop_upper = _make_attack(&"sugar_pop_upper", 22, Vector2(320.0, 740.0), 0.30, 5, 68.0, 0.0, false, false, -48.0, 340.0)
	_atk_smoke_puff_fallback = _make_attack(&"smoke_puff", 13, Vector2(260.0, 620.0), 0.24, 4, 56.0, 9.0, false, false, -48.0, 340.0)
	_atk_color_bomb = _make_attack(&"color_bomb", 38, Vector2(680.0, 620.0), 0.40, 7, 132.0, 0.0, false, true)
	_atk_smoke_monster = _make_attack(&"smoke_monster_arrives", 94, Vector2(860.0, 780.0), 0.58, 9, 3996.0, 0.0, true, true)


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
	_tick_eclipse_overlay(delta)
	if _cinematic_active:
		_process_cinematic(delta)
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

	if _ult_eclipse_pending:
		_ult_eclipse_timer -= delta
		if _ult_eclipse_timer <= 0.0:
			_execute_smoke_monster_impact()

	if state == State.INTRO:
		_state_timer -= delta
		if sprite != null:
			var t_in: float = 1.0 - clampf(_state_timer / 0.65, 0.0, 1.0)
			sprite.modulate.a = lerpf(0.25, 1.0, t_in)
		if _state_timer <= 0.0:
			if sprite != null:
				sprite.modulate.a = 1.0
			state = State.IDLE
			_play_anim("idle")
		_sync_vfx(delta)
		return

	if state == State.VICTORY:
		velocity = Vector2.ZERO
		_victory_time += delta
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
		_personality_time = 0.0
		if sprite != null and sprite.modulate.a < 0.99:
			sprite.modulate.a = 1.0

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
				_personality_time = 0.0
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
	if sprite != null:
		sprite.modulate.a = 0.78


func _handle_dash_state(delta: float, move_vec: Vector2, atk_just_pressed: bool, jump_just_pressed: bool) -> void:
	_state_timer -= delta
	if jump_just_pressed and is_grounded():
		if sprite != null:
			sprite.modulate.a = 1.0
		if jump():
			_apply_squash(Vector2(0.88, 1.14))
		state = State.MOVE
		return
	if atk_just_pressed:
		if sprite != null:
			sprite.modulate.a = 1.0
		perform_dash_attack()
		return
	var holding_forward: bool = absf(move_vec.x) > 0.2 and signf(move_vec.x) == float(facing)
	if holding_forward:
		apply_ground_movement(Vector2(float(facing), move_vec.y * 0.55), DASH_SPEED_MULT)
		return
	if _state_timer <= 0.0:
		if sprite != null:
			sprite.modulate.a = 1.0
		state = State.IDLE
		velocity = Vector2.ZERO


func _handle_charging_state(delta: float, atk_pressed: bool, atk_just_released: bool) -> void:
	velocity = Vector2.ZERO
	if atk_pressed:
		_attack_hold_time += delta
		if sprite != null and _attack_hold_time >= 0.22:
			var is_ready: bool = _attack_hold_time >= HOLD_ATTACK_THRESHOLD
			var amp_x: float = 4.0 if is_ready else 2.0
			var amp_y: float = 2.0 if is_ready else 1.0
			sprite.position = Vector2(
				sin(_attack_hold_time * 90.0) * amp_x,
				cos(_attack_hold_time * 115.0) * amp_y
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
	_attack_lunge_vel = move_toward(_attack_lunge_vel, 0.0, 1850.0 * delta)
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
		if knockdown_timer <= 0.22:
			_play_anim("getup")
		if knockdown_timer <= 0.0:
			is_knocked_down = false
			invuln_timer = 0.5
			state = State.IDLE


# ---------------------------------------------------------------------------
# Moveset Implementations (10/10 Moves from docs/characters/osko.md + Fallbacks)
# ---------------------------------------------------------------------------

func perform_combo_step(step: int) -> void:
	_combo_step = clampi(step, 0, 2)
	_combo_buffered = false
	_is_holding_attack = false
	_idle_timer = 0.0
	_playing_idle_personality = false
	if sprite != null:
		sprite.modulate.a = 1.0
	state = State.ATTACK
	velocity = Vector2.ZERO

	var spd: float = stats.get_combo_speed_mult(armor_level) if stats != null else 1.0
	match _combo_step:
		0:
			# 1st: Smoke Flick / Staff Bolt Strike (0% Mana, Physical Might)
			last_attack_used_fallback = false
			_state_timer = 0.28 / spd
			_attack_lunge_vel = float(facing) * 140.0
			_play_anim("attack_1")
			_activate_hitbox_scaled(melee_hitbox, _atk_smoke_flick, false, 0.20, 0.14, 0.06)
		1:
			# 2nd: Manifesto Smack / Dark Sweep (0% Mana, Physical Might)
			last_attack_used_fallback = false
			_state_timer = 0.32 / spd
			_attack_lunge_vel = float(facing) * 180.0
			_play_anim("attack_2")
			_activate_hitbox_scaled(melee_hitbox, _atk_manifesto_smack, false, 0.167, 0.15, 0.08)
		2:
			# 3rd: Striped Candy Blast / Shadow Orb Cast (5% Mana) or Smoke Shove fallback
			if mana != null and mana.spend(CANDY_BLAST_COST):
				last_attack_used_fallback = false
				_state_timer = 0.42 / spd
				_attack_lunge_vel = float(facing) * -80.0
				_play_anim("attack_3")
				GameAudio.play_sfx(&"osko_dark_bolt", 0.0, 0.04, 55)
			else:
				last_attack_used_fallback = true
				_state_timer = 0.36 / spd
				_attack_lunge_vel = float(facing) * 180.0
				_play_anim("attack_3_fallback")
				_activate_hitbox_scaled(melee_hitbox, _atk_smoke_shove_fallback, false, 0.188, 0.15, 0.09)
				status_popup.emit("0 MP -> SMOKE SHOVE", Color(0.78, 0.65, 0.92))


func perform_hold_attack() -> void:
	# Hold Attack: Wrapped Candy Mortar (12% Mana) or Dark Bolt fallback
	_is_holding_attack = false
	_combo_step = 0
	_idle_timer = 0.0
	_playing_idle_personality = false
	if sprite != null:
		sprite.modulate.a = 1.0
	state = State.ATTACK
	velocity = Vector2.ZERO

	if mana != null and mana.spend(CANDY_MORTAR_COST):
		last_attack_used_fallback = false
		_state_timer = 0.44
		_attack_lunge_vel = float(facing) * -120.0
		_play_anim("attack_hold_release")
		GameAudio.play_sfx(&"osko_void_rumble", -1.0, 0.04, 100)
		status_popup.emit("WRAPPED CANDY MORTAR!", Color(0.95, 0.48, 1.0))
	else:
		last_attack_used_fallback = true
		_state_timer = 0.30
		_attack_lunge_vel = float(facing) * 160.0
		_play_anim("attack_hold_fallback")
		_activate_hitbox_scaled(melee_hitbox, _atk_dark_bolt_fallback, false, 0.167, 0.15, 0.08, true)
		status_popup.emit("0 MP -> DARK BOLT", Color(0.78, 0.65, 0.92))


func perform_dash_attack() -> void:
	# Forward, Forward + Attack: Smoke-Step Palm
	_is_holding_attack = false
	_combo_step = 0
	_idle_timer = 0.0
	if sprite != null:
		sprite.modulate.a = 0.72
	state = State.ATTACK
	_state_timer = 0.26
	last_attack_used_fallback = false
	var spd: float = stats.get_move_speed(armor_level) if stats != null else 468.0
	_attack_lunge_vel = float(facing) * spd * 1.55
	velocity = Vector2(_attack_lunge_vel, 0.0)
	_play_anim("attack_dash")
	_activate_hitbox_scaled(melee_hitbox, _atk_smoke_step_palm, false, 0.188, 0.16, 0.04)


func perform_air_attack() -> void:
	# Jump -> Attack: Aerial Candy Drop
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.AIR_ATTACK
	_state_timer = 0.28
	last_attack_used_fallback = false
	z_velocity = maxf(z_velocity, 90.0)
	_play_anim("attack_air")
	spawn_dark_bolt_vfx(&"aerial_drop")


func perform_anti_air_attack() -> void:
	# Jump + Attack (simultaneous): Sugar Pop Upper (8% Mana) or Smoke Puff fallback
	_is_holding_attack = false
	_idle_timer = 0.0
	state = State.AIR_ATTACK
	_state_timer = 0.30
	z_velocity = maxf(z_velocity, 720.0)
	_apply_squash(Vector2(0.88, 1.15))

	if mana != null and mana.spend(SUGAR_POP_COST):
		last_attack_used_fallback = false
		_play_anim("attack_anti_air")
		_activate_hitbox_scaled(melee_hitbox, _atk_sugar_pop_upper, true, 0.092, 0.18, 0.06)
	else:
		last_attack_used_fallback = true
		_play_anim("attack_anti_air_fallback")
		_activate_hitbox_scaled(melee_hitbox, _atk_smoke_puff_fallback, false, 0.15, 0.16, 0.06)
		status_popup.emit("0 MP -> SMOKE PUFF", Color(0.78, 0.65, 0.92))


func trigger_special() -> bool:
	# Power (35%-99% Mana): Color Bomb! / Void Vortex (2.0s dramatic pause, 360° knockback + i-frames)
	if mana == null or not mana.spend(SPECIAL_MANA_COST):
		return false
	_end_active_hitbox()
	_is_holding_attack = false
	_idle_timer = 0.0
	if sprite != null:
		sprite.modulate.a = 1.0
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
	GameAudio.play_voice(&"voice_osko_special", 0.5, 0.02, 250)
	GameAudio.play_sfx(&"osko_color_bomb_pop", 1.0, 0.0, 120)
	GameAudio.play_sfx(&"special_burst", 0.5, 0.0, 120)
	status_popup.emit("COLOR BOMB! VOID VORTEX!", Color(0.88, 0.42, 1.0))
	return true


func trigger_color_bomb_impact() -> void:
	if _cinematic_active and _cinematic_kind == &"special" and _cinematic_stage >= 1:
		return
	if _cinematic_active and _cinematic_kind == &"special":
		_cinematic_stage = 1
	_activate_hitbox_scaled(special_hitbox, _atk_color_bomb, true, 0.092, 0.24, 0.0, true)
	if _eclipse_rect != null:
		_eclipse_overlay_max = 0.35
		_eclipse_overlay_timer = 0.35
		_eclipse_rect.visible = true
		_eclipse_rect.color = Color(0.16, 0.04, 0.28, 0.46)
	if _cinematic_vfx != null:
		_cinematic_vfx.play_color_bomb(global_position)
	_apply_color_bomb_direct_hits()
	GameAudio.play_sfx(&"osko_void_rumble", 0.5, 0.02, 120)
	_apply_squash(Vector2(1.20, 0.84))
	HitstopManager.add_shake(0.45)
	_spawn_dark_hit_spark(global_position + Vector2(float(facing) * 90.0, -72.0), true)
	_spawn_dark_hit_spark(global_position + Vector2(-float(facing) * 90.0, -72.0), false)


func _apply_color_bomb_direct_hits() -> void:
	if get_tree() == null:
		return
	var bomb_data: AttackData = _build_scaled_attack(_atk_color_bomb, true, 0.092)
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var diff: Vector2 = (enemy as Node2D).global_position - global_position
		if absf(diff.x) <= 340.0 and absf(diff.y) <= 145.0:
			var enemy_hurtbox: Hurtbox = enemy.get_node_or_null("Hurtbox") as Hurtbox
			if enemy_hurtbox != null:
				enemy_hurtbox.invulnerable = false
				enemy_hurtbox.receive_hit(special_hitbox, bomb_data)
			elif enemy is FighterBase:
				var fb: FighterBase = enemy as FighterBase
				if fb.health != null:
					fb.health.take_damage(bomb_data.damage)
				fb.trigger_hit_flash()
			_spawn_dark_hit_spark((enemy as Node2D).global_position + Vector2(0.0, -140.0), true)


func trigger_ultimate() -> bool:
	# Tap Power (100% Mana): The Smoke Monster Arrives (3.0s dramatic pause, full-screen Lost Smoke Monster sweep)
	if mana == null or not mana.spend(ULTIMATE_MANA_COST):
		return false
	_end_active_hitbox()
	_is_holding_attack = false
	_idle_timer = 0.0
	if sprite != null:
		sprite.modulate.a = 1.0
	state = State.ULTIMATE
	_state_timer = 3.00
	invuln_timer = maxf(invuln_timer, 3.35)
	_ult_eclipse_pending = false
	_ult_eclipse_timer = 0.0
	_cinematic_active = true
	_cinematic_kind = &"ultimate"
	_cinematic_timer = 0.0
	_cinematic_stage = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	HitstopManager.trigger_global_freeze(180)
	_play_anim("ultimate_solo")
	GameAudio.duck_bgm(3.2, -14.0)
	GameAudio.play_sfx(&"super_freeze", 1.0, 0.0, 200)
	GameAudio.play_sfx(&"osko_smoke_ticking", 1.2, 0.0, 200)
	GameAudio.play_voice(&"voice_osko_ult", 1.5, 0.02, 300)
	if _super_cutin != null:
		_super_cutin.play_cutin(
			"THE SMOKE MONSTER ARRIVES!",
			"ABYSSAL ECLIPSE + SMOKE SWEEP",
			0.72,
			portrait_texture,
			Color(0.10, 0.04, 0.18, 0.90),
			Color(0.76, 0.35, 1.0, 1.0),
			Color(0.92, 0.65, 1.0, 1.0)
		)
	status_popup.emit("THE SMOKE MONSTER ARRIVES!", Color(0.76, 0.35, 1.0))
	return true


func trigger_smoke_monster_flash() -> void:
	if _cinematic_active and _cinematic_kind == &"ultimate" and _cinematic_stage >= 1:
		return
	if _cinematic_active and _cinematic_kind == &"ultimate":
		_cinematic_stage = 1
	if _eclipse_rect != null:
		_eclipse_overlay_max = 2.65
		_eclipse_overlay_timer = 2.65
		_eclipse_rect.visible = true
		_eclipse_rect.color = Color(0.04, 0.02, 0.08, 0.80)
	HitstopManager.add_shake(0.36)
	_apply_squash(Vector2(0.90, 1.14))
	_spawn_dark_hit_spark(global_position + Vector2(0.0, -152.0), true)
	if not _cinematic_active:
		HitstopManager.trigger_global_freeze(8)
		_ult_eclipse_pending = true
		_ult_eclipse_timer = 0.72


func trigger_smoke_monster_arrival() -> void:
	if _cinematic_active and _cinematic_kind == &"ultimate" and _cinematic_stage >= 2:
		return
	if _cinematic_active and _cinematic_kind == &"ultimate":
		_cinematic_stage = 2
	if sprite != null:
		sprite.modulate.a = 0.35
	if _cinematic_vfx != null:
		_cinematic_vfx.play_smoke_monster_arrival(global_position, facing, _get_viewport_center())
	HitstopManager.add_shake(0.45)


func _execute_smoke_monster_impact() -> void:
	if _cinematic_active:
		if _cinematic_stage >= 3:
			return
		_cinematic_stage = 3
	else:
		if not _ult_eclipse_pending:
			return
		_ult_eclipse_pending = false

	if sprite != null:
		sprite.modulate.a = 1.0
	var ult_data: AttackData = _build_scaled_attack(_atk_smoke_monster, true, 0.0835)
	_clear_enemy_time_stop()
	GameAudio.play_sfx(&"osko_smoke_monster_roar", 1.5, 0.0, 200)
	GameAudio.play_sfx(&"osko_void_rumble", 1.2, 0.0, 200)
	HitstopManager.add_shake(0.80)
	_apply_squash(Vector2(1.22, 0.84))

	var enemy_positions: Array[Vector2] = []
	if get_tree() != null:
		for enemy: Node in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy):
				continue
			if enemy is Node2D:
				var e_pos: Vector2 = (enemy as Node2D).global_position
				enemy_positions.append(e_pos)
				_spawn_dark_hit_spark(e_pos + Vector2(0.0, -140.0), true)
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
		_cinematic_vfx.play_smoke_monster_sweep(_get_viewport_center(), facing, enemy_positions)

	status_popup.emit("ABYSSAL ECLIPSE!!", Color(0.84, 0.45, 1.0))


func _get_viewport_center() -> Vector2:
	var cam: Camera2D = get_viewport().get_camera_2d() if get_viewport() != null else null
	if cam != null:
		return cam.get_screen_center_position()
	return Vector2(clampf(global_position.x, 960.0, 2880.0), 540.0)


func _process_cinematic(delta: float) -> void:
	_cinematic_timer += delta
	invuln_timer = maxf(invuln_timer, 0.35)
	velocity = Vector2.ZERO
	if _cinematic_kind == &"special":
		if _cinematic_timer >= 0.24 and _cinematic_stage < 1:
			trigger_color_bomb_impact()
		if _cinematic_timer >= 0.38 and _cinematic_stage < 2:
			_cinematic_stage = 2
			_clear_enemy_hit_flashes()
		if _cinematic_timer >= 2.00:
			_finish_cinematic()
	elif _cinematic_kind == &"ultimate":
		if _cinematic_timer >= 0.28 and _cinematic_stage < 1:
			trigger_smoke_monster_flash()
		if _cinematic_timer >= 0.50 and _cinematic_stage < 2:
			trigger_smoke_monster_arrival()
		if _cinematic_timer >= 1.65 and _cinematic_stage < 3:
			_execute_smoke_monster_impact()
		if _cinematic_timer >= 1.78 and _cinematic_stage < 4:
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
	if sprite != null:
		sprite.modulate.a = 1.0
	if _super_cutin != null:
		_super_cutin.clear_cutin()
	state = State.IDLE
	_play_anim("idle")

	status_popup.emit("ABYSSAL ECLIPSE!!", Color(0.84, 0.45, 1.0))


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
	status_popup.emit("DUO CALL-OUT! VOID PACT!", Color(0.85, 0.42, 1.0))


func end_duo_callout() -> void:
	if duo_rune_circle != null:
		duo_rune_circle.visible = false
	if sprite != null:
		sprite.position = Vector2.ZERO
	if state == State.DUO_CALLOUT:
		state = State.IDLE
		_play_anim("idle")
	duo_callout_ended.emit(self)


# ---------------------------------------------------------------------------
# Personality Loops (Intro / Idle 3s Smoke Fade / Hovering Victory)
# ---------------------------------------------------------------------------

func play_intro() -> void:
	state = State.INTRO
	_state_timer = 0.65
	_idle_timer = 0.0
	_playing_idle_personality = false
	if sprite != null:
		sprite.modulate.a = 0.25
	_play_anim("intro")
	call_deferred("_spawn_intro_smoke")
	status_popup.emit("ALMOST STAYED HOME...", Color(0.82, 0.62, 1.0))


func _spawn_intro_smoke() -> void:
	if is_inside_tree():
		_spawn_dark_hit_spark(global_position + Vector2(0.0, -160.0), false)


func play_victory() -> void:
	_end_active_hitbox()
	state = State.VICTORY
	_victory_time = 0.0
	velocity = Vector2.ZERO
	GameAudio.play_voice(&"voice_osko_victory", 0.5, 0.02, 1000)
	if sprite != null:
		sprite.modulate.a = 1.0
	_play_anim("victory")
	status_popup.emit("STONKS UP! HEADING HOME!", Color(0.45, 1.0, 0.68))


# ---------------------------------------------------------------------------
# Armor Progression (Lv.0 -> Lv.3 VIP Stonks Archmage) & Spanish Nubes Craving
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
		_overcharge_material.set_shader_parameter("aura_color", LV3_EMERALD_AURA)
		sprite.material = _overcharge_material
		_hit_flash_material = _overcharge_material

	if overcharge_aura == null:
		return
	overcharge_aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var old_poly: Node = overcharge_aura.get_node_or_null("VoidAura")
	if old_poly is CanvasItem:
		(old_poly as CanvasItem).visible = false

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Glowing emerald-green pixel eyes aligned with Osko's Lv.3 idle head
	_eye_glow = Node2D.new()
	_eye_glow.name = "EmeraldEyes"
	_eye_glow.z_index = 10
	for eye_x: float in [10.0, 18.0]:
		var eye_halo := ColorRect.new()
		eye_halo.color = Color(0.18, 1.0, 0.48, 0.72)
		eye_halo.material = add_mat
		eye_halo.size = Vector2(8.0, 5.0)
		eye_halo.position = Vector2(eye_x - 4.0, -216.0 - 2.5)
		_eye_glow.add_child(eye_halo)

		var eye_core := ColorRect.new()
		eye_core.color = Color(0.75, 1.0, 0.85, 1.0)
		eye_core.size = Vector2(4.0, 3.0)
		eye_core.position = Vector2(eye_x - 2.0, -216.0 - 1.5)
		_eye_glow.add_child(eye_core)
	overcharge_aura.add_child(_eye_glow)

	var spark_tex: ImageTexture = _create_pixel_particle_texture(Color.WHITE, 6)

	# Rising Gold Coin & Neon-Emerald Stonks sparks
	_stonks_sparks = CPUParticles2D.new()
	_stonks_sparks.name = "VipStonksSparks"
	_stonks_sparks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stonks_sparks.material = add_mat
	_stonks_sparks.texture = spark_tex
	_stonks_sparks.position = Vector2(0.0, -170.0)
	_stonks_sparks.amount = 22
	_stonks_sparks.lifetime = 0.88
	_stonks_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_stonks_sparks.emission_rect_extents = Vector2(82.0, 140.0)
	_stonks_sparks.direction = Vector2(0.0, -1.0)
	_stonks_sparks.spread = 24.0
	_stonks_sparks.gravity = Vector2(0.0, -65.0)
	_stonks_sparks.initial_velocity_min = 68.0
	_stonks_sparks.initial_velocity_max = 165.0
	_stonks_sparks.scale_amount_min = 0.9
	_stonks_sparks.scale_amount_max = 1.7
	var stonks_ramp := Gradient.new()
	stonks_ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	stonks_ramp.colors = PackedColorArray([
		Color(0.32, 1.0, 0.62, 0.95),
		Color(1.0, 0.88, 0.25, 0.92),
		Color(0.68, 0.22, 1.0, 0.0),
	])
	_stonks_sparks.color_ramp = stonks_ramp
	overcharge_aura.add_child(_stonks_sparks)

	# Billowing Lost Black Smoke clouds
	_black_smoke = CPUParticles2D.new()
	_black_smoke.name = "BlackSmokeWisps"
	_black_smoke.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_black_smoke.texture = spark_tex
	_black_smoke.position = Vector2(0.0, -110.0)
	_black_smoke.amount = 18
	_black_smoke.lifetime = 1.05
	_black_smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_black_smoke.emission_rect_extents = Vector2(74.0, 96.0)
	_black_smoke.direction = Vector2(0.0, -1.0)
	_black_smoke.spread = 32.0
	_black_smoke.gravity = Vector2(0.0, -45.0)
	_black_smoke.initial_velocity_min = 42.0
	_black_smoke.initial_velocity_max = 100.0
	_black_smoke.scale_amount_min = 1.6
	_black_smoke.scale_amount_max = 2.8
	var smoke_ramp := Gradient.new()
	smoke_ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	smoke_ramp.colors = PackedColorArray([
		Color(0.12, 0.06, 0.18, 0.85),
		Color(0.28, 0.12, 0.42, 0.55),
		Color(0.08, 0.04, 0.12, 0.0),
	])
	_black_smoke.color_ramp = smoke_ramp
	overcharge_aura.add_child(_black_smoke)


func _create_pixel_particle_texture(col: Color, px_size: int) -> ImageTexture:
	var img: Image = Image.create(px_size, px_size, false, Image.FORMAT_RGBA8)
	img.fill(col)
	return ImageTexture.create_from_image(img)


func _setup_eclipse_overlay() -> void:
	_eclipse_overlay = CanvasLayer.new()
	_eclipse_overlay.name = "AbyssalEclipseOverlay"
	_eclipse_overlay.layer = 5
	_eclipse_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_eclipse_rect = ColorRect.new()
	_eclipse_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eclipse_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eclipse_rect.color = Color(0.04, 0.02, 0.08, 0.0)
	_eclipse_rect.visible = false
	_eclipse_overlay.add_child(_eclipse_rect)
	add_child(_eclipse_overlay)


func _tick_eclipse_overlay(delta: float) -> void:
	if _eclipse_overlay_timer <= 0.0 or _eclipse_rect == null:
		return
	_eclipse_overlay_timer = maxf(0.0, _eclipse_overlay_timer - delta)
	var denom: float = maxf(0.1, _eclipse_overlay_max)
	var alpha: float = clampf((_eclipse_overlay_timer / denom) * 0.80, 0.0, 0.80)
	_eclipse_rect.color = Color(0.04, 0.02, 0.08, alpha)
	if _eclipse_overlay_timer <= 0.0:
		_eclipse_rect.visible = false


func _sync_overcharge_state() -> void:
	var active_oc: bool = (armor_level == 3)
	if overcharge_aura != null:
		overcharge_aura.visible = active_oc
	if _stonks_sparks != null:
		_stonks_sparks.emitting = active_oc
	if _black_smoke != null:
		_black_smoke.emitting = active_oc
	if _overcharge_material != null:
		match armor_level:
			0:
				_overcharge_material.set_shader_parameter("overcharge_amount", 0.0)
			1:
				_overcharge_material.set_shader_parameter("aura_color", LV1_VIOLET_AURA)
				_overcharge_material.set_shader_parameter("overcharge_amount", 0.24)
			2:
				_overcharge_material.set_shader_parameter("aura_color", LV2_GOLD_AURA)
				_overcharge_material.set_shader_parameter("overcharge_amount", 0.46)
			3:
				_overcharge_material.set_shader_parameter("aura_color", LV3_EMERALD_AURA)
				_overcharge_material.set_shader_parameter("overcharge_amount", 1.0)


func collect_relic() -> void:
	if armor_level < 3:
		apply_armor_level(armor_level + 1)
	if armor_level == 3:
		overcharge_timer = overcharge_duration
		apply_armor_level(3)
		GameAudio.play_sfx(&"level_up_overcharge", 1.0, 0.0, 200)
		GameAudio.play_voice(&"voice_osko_lv3", 1.0, 0.02, 500)
		HeroFeedbackVfx.play_level_up(self, "LV.3 VIP STONKS ARCHMAGE!!", Color(0.32, 1.0, 0.62, 1.0))
		status_popup.emit("LV.3 VIP STONKS ARCHMAGE!!", Color(0.32, 1.0, 0.62))
	elif armor_level == 1:
		GameAudio.play_sfx(&"pickup_relic", 0.5, 0.0, 150)
		HeroFeedbackVfx.play_level_up(self, "LV.1 VELVET & GOLD TRIM!", Color(0.78, 0.56, 1.0, 1.0))
		status_popup.emit("LV.1 VELVET & GOLD TRIM!", Color(0.78, 0.56, 1.0))
	elif armor_level == 2:
		GameAudio.play_sfx(&"pickup_relic", 0.5, 0.0, 150)
		HeroFeedbackVfx.play_level_up(self, "LV.2 DARK ARCHMAGE!", Color(1.0, 0.82, 0.32, 1.0))
		status_popup.emit("LV.2 DARK ARCHMAGE!", Color(1.0, 0.82, 0.32))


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

	var col: Color = Color(1.0, 0.56, 0.92, 1.0) if is_craving else Color(0.45, 1.0, 0.55, 1.0)
	HeroFeedbackVfx.play_item_pickup(self, item.display_name, lines, col)
	if item.id in [&"lays", &"doritos"]:
		GameAudio.play_sfx(&"pickup_crunch", 0.0, 0.04, 80)
	elif item.id in [&"coke", &"kalimotxo", &"cocktail"]:
		GameAudio.play_sfx(&"pickup_fizz", 0.0, 0.04, 80)
	else:
		GameAudio.play_sfx(&"pickup_snack", 0.0, 0.04, 80)
	if is_craving:
		GameAudio.play_sfx(&"pickup_craving", 0.5, 0.0, 120)
	GameAudio.play_voice(&"voice_osko_food", 0.0, 0.02, 4000)
	trigger_hit_flash(3)
	return true


func _show_craving_emote() -> void:
	_craving_timer = 1.4
	if craving_emote != null:
		craving_emote.visible = true
		craving_emote.position.y = -266.0


func _tick_craving_emote(delta: float) -> void:
	if _craving_timer <= 0.0:
		return
	_craving_timer = maxf(0.0, _craving_timer - delta)
	if craving_emote != null:
		craving_emote.position.y = -266.0 - (1.4 - _craving_timer) * 18.0
		if _craving_timer <= 0.0:
			craving_emote.visible = false


func _tick_overcharge(delta: float) -> void:
	if armor_level != 3:
		return
	overcharge_timer = maxf(0.0, overcharge_timer - delta)
	armor_level_changed.emit(armor_level, overcharge_timer)
	if overcharge_timer <= 0.0:
		apply_armor_level(2)
		status_popup.emit("VIP OVERCHARGE END -> LV.2", Color(0.88, 0.78, 0.98))


# ---------------------------------------------------------------------------
# Combat Helpers, Projectiles & Damage Scaling
# ---------------------------------------------------------------------------

func _build_scaled_attack(base_data: AttackData, is_magic: bool, per_point: float) -> AttackData:
	var copy: AttackData = base_data.duplicate() as AttackData
	if stats != null:
		copy.damage = stats.scale_magic_damage(base_data.damage, armor_level, -1, per_point) if is_magic else stats.scale_physical_damage(base_data.damage, armor_level, -1, per_point)
	return copy


func preview_scaled_damage(base_data: AttackData, is_magic: bool, per_point: float = 0.092) -> int:
	return _build_scaled_attack(base_data, is_magic, per_point).damage


func _activate_hitbox_scaled(
	box: Hitbox,
	base_data: AttackData,
	is_magic: bool,
	per_point: float,
	active_window: float,
	strike_delay: float = 0.0,
	heavy_shake: bool = false
) -> void:
	if box == null or base_data == null:
		return
	var scaled: AttackData = _build_scaled_attack(base_data, is_magic, per_point)
	if box == melee_hitbox:
		var cue: StringName = &"osko_smoke_swipe"
		if scaled.attack_name == &"manifesto_smack":
			cue = &"osko_book_smack"
		elif is_magic:
			cue = &"osko_dark_bolt"
		GameAudio.play_sfx(cue, -1.0, 0.06, 45)
	if strike_delay <= 0.0:
		_pending_hitbox = null
		_pending_attack_data = null
		_active_hitbox = box
		_hitbox_active_window = active_window
		box.activate(scaled)
		if heavy_shake:
			HitstopManager.add_shake(0.24)
			spawn_ground_dust(true)
	else:
		_pending_hitbox = box
		_pending_attack_data = scaled
		_pending_hitbox_window = active_window
		_pending_strike_timer = strike_delay
		_pending_is_magic = is_magic
		_pending_per_point = per_point
		_pending_heavy_shake = heavy_shake


func _fire_pending_hitbox() -> void:
	var box: Hitbox = _pending_hitbox
	var data: AttackData = _pending_attack_data
	var win: float = _pending_hitbox_window
	var heavy_shake: bool = _pending_heavy_shake
	_pending_hitbox = null
	_pending_attack_data = null
	_pending_strike_timer = 0.0
	_pending_heavy_shake = false
	if box != null and data != null:
		_active_hitbox = box
		_hitbox_active_window = win
		box.activate(data)
		_apply_squash(Vector2(1.14, 0.88) if heavy_shake else Vector2(1.08, 0.93))
		if heavy_shake:
			HitstopManager.add_shake(0.24)
			spawn_ground_dust(true)


func _end_active_hitbox() -> void:
	_pending_hitbox = null
	_pending_attack_data = null
	_pending_strike_timer = 0.0
	_pending_heavy_shake = false
	if _active_hitbox != null:
		_active_hitbox.deactivate()
		_active_hitbox = null


func _on_hitbox_hit_landed(target_node: Node2D, data: AttackData) -> void:
	if data.mana_gain > 0.0 and mana != null:
		mana.add_mana(data.mana_gain, true)
	if target_node is Node2D:
		_spawn_dark_hit_spark((target_node as Node2D).global_position + Vector2(0.0, -145.0), data.causes_knockdown)
	var actors: Array = [self]
	if target_node is FighterBase:
		actors.append(target_node)
	HitstopManager.add_shake(0.20 if data.hitstop_frames >= 5 else 0.10)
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
	if sprite != null:
		sprite.modulate.a = 1.0
	_apply_squash(Vector2(1.15, 0.88))
	if state == State.DUO_CALLOUT:
		end_duo_callout()
	if health != null:
		health.take_damage(data.damage)
	if mana != null:
		mana.add_mana(8.0, false)
	trigger_hit_flash()

	var dir_x: float = 1.0
	if attacker_hitbox != null and attacker_hitbox.owner_fighter != null:
		dir_x = 1.0 if global_position.x >= attacker_hitbox.owner_fighter.global_position.x else -1.0

	if data.causes_knockdown or (health != null and health.is_dead()):
		GameAudio.play_sfx(&"hero_knockdown", 0.0, 0.04, 120)
		GameAudio.play_voice(&"voice_osko_hurt", 0.0, 0.06, 150)
		state = State.KNOCKDOWN
		is_knocked_down = true
		knockdown_timer = 0.65
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)
		z_velocity = maxf(480.0, data.knockback.y)
		_play_anim("knockdown")
	else:
		GameAudio.play_sfx(&"hero_hurt", -1.0, 0.05, 90)
		GameAudio.play_voice(&"voice_osko_hurt", -1.0, 0.06, 150)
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


func _spawn_dark_hit_spark(world_pos: Vector2, heavy: bool) -> void:
	if get_parent() == null:
		return
	var spark: Node2D = HitSpark.spawn(get_parent(), world_pos.round(), heavy)
	if spark != null:
		spark.modulate = Color(0.84, 0.42, 1.0, 1.0)


func trigger_melee_strike_vfx(step: int) -> void:
	if step == 0:
		_spawn_dark_hit_spark(global_position + Vector2(float(facing) * 114.0, -140.0), false)
		_apply_squash(Vector2(1.10, 0.92))
		HitstopManager.add_shake(0.08)
	elif step == 1:
		_spawn_dark_hit_spark(global_position + Vector2(float(facing) * 118.0, -132.0), true)
		_apply_squash(Vector2(1.14, 0.90))
		HitstopManager.add_shake(0.14)


func spawn_dark_bolt_vfx(bolt_variant: StringName = &"shadow_orb") -> Node2D:
	if get_parent() == null or DARK_BOLT_VFX == null:
		return null
	var vfx: OskoDarkBoltVFX = DARK_BOLT_VFX.instantiate() as OskoDarkBoltVFX
	if vfx == null:
		return null
	var spawn_pos: Vector2 = cast_point.global_position if cast_point != null else (global_position + Vector2(float(facing) * 98.0, -149.0))
	get_parent().add_child(vfx)
	vfx.global_position = spawn_pos.round()
	var base_atk: AttackData = _atk_candy_blast
	if bolt_variant == &"candy_mortar":
		base_atk = _atk_candy_mortar
	elif bolt_variant == &"aerial_drop":
		base_atk = _atk_aerial_drop
	var scaled: AttackData = _build_scaled_attack(base_atk, bolt_variant != &"aerial_drop", 0.092 if bolt_variant != &"aerial_drop" else 0.15)
	vfx.setup(self, facing, scaled, _on_hitbox_hit_landed, bolt_variant)
	_spawn_dark_hit_spark(spawn_pos.round(), bolt_variant == &"candy_mortar")
	HitstopManager.add_shake(0.22 if bolt_variant == &"candy_mortar" else 0.16)
	_apply_squash(Vector2(1.12, 0.91))
	return vfx


func spawn_void_vortex_vfx(vortex_variant: StringName = &"void_vortex", with_hitbox: bool = true) -> Node2D:
	if get_parent() == null or VOID_VORTEX_VFX == null:
		return null
	var vfx: OskoVoidVortexVFX = VOID_VORTEX_VFX.instantiate() as OskoVoidVortexVFX
	if vfx == null:
		return null
	get_parent().add_child(vfx)
	vfx.global_position = global_position.round()
	var scaled: AttackData = _build_scaled_attack(_atk_color_bomb, true, 0.092) if with_hitbox else null
	vfx.setup(self, facing, scaled, _on_hitbox_hit_landed, vortex_variant)
	return vfx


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
		&"attack_1", &"attack_dash":
			sheet_key = &"attack_1"
		&"attack_2", &"attack_air":
			sheet_key = &"attack_2"
		&"attack_3", &"attack_3_fallback", &"attack_anti_air", &"attack_anti_air_fallback":
			sheet_key = &"attack_3"
		&"attack_hold_charge", &"attack_hold_release", &"attack_hold_fallback":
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
	if _eye_glow != null:
		_eye_glow.visible = (armor_level == 3 and anim_name in [&"idle", &"idle_personality"])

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
	# Subtle hovering & recoil offsets for Dark Mage personality & victory
	if sprite != null:
		if state == State.VICTORY:
			sprite.position = Vector2(0.0, roundf(-8.0 + sin(_victory_time * 4.2) * 5.0))
		elif state == State.DUO_CALLOUT:
			sprite.position = Vector2(0.0, roundf(-10.0 + sin(Time.get_ticks_msec() * 0.005) * 4.0))
		elif state == State.IDLE:
			var t_sec: float = float(Time.get_ticks_msec()) * 0.001
			sprite.position = Vector2(0.0, roundf(sin(t_sec * 3.1) * 2.5))
		elif state != State.CHARGING and sprite.position != Vector2.ZERO:
			sprite.position = Vector2.ZERO

		if _playing_idle_personality and state == State.IDLE:
			_personality_time += delta
			# Alternates between translucent Black Smoke fade and inspecting Manifesto ticker
			var cycle: float = fmod(_personality_time, 3.2)
			if cycle < 1.6:
				sprite.modulate.a = 0.48 + 0.36 * cos(cycle * PI)
			else:
				sprite.modulate.a = 1.0

	if _squash_scale != Vector2.ONE:
		_squash_scale = _squash_scale.lerp(Vector2.ONE, minf(1.0, 14.0 * delta))
		if _squash_scale.distance_squared_to(Vector2.ONE) < 0.0001:
			_squash_scale = Vector2.ONE
		if sprite != null:
			sprite.scale = _base_sprite_scale * _squash_scale
	if duo_rune_circle != null and duo_rune_circle.visible:
		duo_rune_circle.rotation += delta * 2.4
	if _overcharge_material != null and armor_level > 0:
		_overcharge_pulse_time += delta
		_overcharge_material.set_shader_parameter("pulse_time", _overcharge_pulse_time)
	if overcharge_aura != null and overcharge_aura.visible and _eye_glow != null:
		var breath_y: float = 2.0 if (sprite != null and sprite.frame >= 3 and sprite.frame <= 6) else 0.0
		_eye_glow.position.y = breath_y
		_eye_glow.modulate = Color(0.75, 1.0, 0.85, 0.82 + 0.18 * sin(_overcharge_pulse_time * 10.0))
