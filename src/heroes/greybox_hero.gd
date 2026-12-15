class_name GreyboxHero
extends FighterBase

## Phase 1 Greybox test hero implementing 3-button arcade combat, Mana/Special/Ultimate, and Lv.0-3 Overcharge.

signal armor_level_changed(level: int, overcharge_remaining: float)
signal status_popup(text: String, color: Color)

enum State {
	IDLE,
	MOVE,
	DASH,
	CHARGING,
	ATTACK,
	AIR_ATTACK,
	SPECIAL,
	ULTIMATE,
	HITSTUN,
	KNOCKDOWN,
}

@export var player_index: int = 0
@export var hero_id: StringName = &"greybox"
@export var overcharge_duration: float = 22.0

const HOLD_CHARGE_THRESHOLD: float = 0.45
const CHARGE_ENTER_DELAY: float = 0.12
const DOUBLE_TAP_WINDOW: float = 0.25
const DASH_DURATION: float = 0.22
const DASH_SPEED_MULT: float = 1.6

const ARMOR_DAMAGE_MULTS: Array[float] = [1.0, 1.15, 1.30, 1.65]
const ARMOR_SPEED_MULTS: Array[float] = [1.0, 1.05, 1.10, 1.22]

var state: State = State.IDLE
var armor_level: int = 0
var overcharge_timer: float = 0.0

var _state_timer: float = 0.0
var _combo_step: int = 0
var _combo_buffered: bool = false
var _combo_reset_timer: float = 0.0
var _attack_hold_time: float = 0.0
var _is_holding_attack: bool = false
var _hitbox_active_window: float = 0.0
var _active_hitbox: Hitbox = null

var _last_tap_dir: int = 0
var _last_tap_timer: float = 0.0
var _prev_move_x: int = 0

var _combo_attacks: Array[AttackData] = []
var _heavy_attack: AttackData = null
var _air_attack: AttackData = null
var _special_attack: AttackData = null
var _ultimate_attack: AttackData = null

@onready var mana: ManaComponent = $ManaComponent
@onready var melee_hitbox: Hitbox = $GroundHitboxes/MeleeHitbox
@onready var special_hitbox: Hitbox = $GroundHitboxes/SpecialHitbox
@onready var body_rect: ColorRect = $VisualPivot/BodyRect
@onready var armor_trim: ColorRect = $VisualPivot/ArmorTrim
@onready var aura_rect: ColorRect = $VisualPivot/AuraRect
@onready var attack_visual: ColorRect = $VisualPivot/AttackVisual
@onready var special_ring: ColorRect = $VisualPivot/SpecialRing


func _ready() -> void:
	super._ready()
	add_to_group("players")
	_init_attacks()
	if hurtbox != null:
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if health != null:
		health.died.connect(_on_health_died)
	if melee_hitbox != null:
		melee_hitbox.hit_landed.connect(_on_hitbox_hit_landed)
	if special_hitbox != null:
		special_hitbox.hit_landed.connect(_on_hitbox_hit_landed)
	_refresh_armor_visuals()
	armor_level_changed.emit(armor_level, overcharge_timer)


func _init_attacks() -> void:
	var hit1: AttackData = AttackData.new()
	hit1.attack_name = &"combo_1"
	hit1.damage = 12
	hit1.knockback = Vector2(180.0, 0.0)
	hit1.hitstun = 0.20
	hit1.hitstop_frames = 3
	hit1.z_tolerance = 56.0
	hit1.mana_gain = 8.0

	var hit2: AttackData = AttackData.new()
	hit2.attack_name = &"combo_2"
	hit2.damage = 15
	hit2.knockback = Vector2(220.0, 0.0)
	hit2.hitstun = 0.22
	hit2.hitstop_frames = 4
	hit2.z_tolerance = 56.0
	hit2.mana_gain = 10.0

	var hit3: AttackData = AttackData.new()
	hit3.attack_name = &"combo_3"
	hit3.damage = 24
	hit3.knockback = Vector2(480.0, 560.0)
	hit3.hitstun = 0.35
	hit3.hitstop_frames = 7
	hit3.z_tolerance = 56.0
	hit3.causes_knockdown = true
	hit3.mana_gain = 14.0

	_combo_attacks = [hit1, hit2, hit3]

	_heavy_attack = AttackData.new()
	_heavy_attack.attack_name = &"heavy_guard_break"
	_heavy_attack.damage = 32
	_heavy_attack.knockback = Vector2(560.0, 640.0)
	_heavy_attack.hitstun = 0.40
	_heavy_attack.hitstop_frames = 8
	_heavy_attack.z_tolerance = 56.0
	_heavy_attack.is_guard_break = true
	_heavy_attack.causes_knockdown = true
	_heavy_attack.mana_gain = 16.0

	_air_attack = AttackData.new()
	_air_attack.attack_name = &"aerial_slash"
	_air_attack.damage = 18
	_air_attack.knockback = Vector2(300.0, 0.0)
	_air_attack.hitstun = 0.24
	_air_attack.hitstop_frames = 4
	_air_attack.z_tolerance = 56.0
	_air_attack.z_height_min = -72.0
	_air_attack.z_height_max = 272.0
	_air_attack.mana_gain = 10.0

	_special_attack = AttackData.new()
	_special_attack.attack_name = &"special_35"
	_special_attack.damage = 22
	_special_attack.knockback = Vector2(600.0, 600.0)
	_special_attack.hitstun = 0.40
	_special_attack.hitstop_frames = 6
	_special_attack.z_tolerance = 112.0
	_special_attack.causes_knockdown = true
	_special_attack.mana_gain = 0.0

	_ultimate_attack = AttackData.new()
	_ultimate_attack.attack_name = &"solo_ultimate"
	_ultimate_attack.damage = 65
	_ultimate_attack.knockback = Vector2(840.0, 840.0)
	_ultimate_attack.hitstun = 0.55
	_ultimate_attack.hitstop_frames = 8
	_ultimate_attack.z_tolerance = 240.0
	_ultimate_attack.is_guard_break = true
	_ultimate_attack.causes_knockdown = true
	_ultimate_attack.mana_gain = 0.0


func _physics_process(delta: float) -> void:
	_tick_overcharge(delta)
	if tick_common_timers(delta):
		return

	if _last_tap_timer > 0.0:
		_last_tap_timer = maxf(0.0, _last_tap_timer - delta)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0 and state != State.ATTACK:
			_combo_step = 0

	var move_vec: Vector2 = InputRouter.get_move_vector(player_index)
	var atk_just_pressed: bool = InputRouter.is_action_just_pressed(player_index, "attack")
	var atk_pressed: bool = InputRouter.is_action_pressed(player_index, "attack")
	var atk_just_released: bool = InputRouter.is_action_just_released(player_index, "attack")
	var jump_just_pressed: bool = InputRouter.is_action_just_pressed(player_index, "jump")
	var power_just_pressed: bool = InputRouter.is_action_just_pressed(player_index, "power")

	if _hitbox_active_window > 0.0:
		_hitbox_active_window = maxf(0.0, _hitbox_active_window - delta)
		if _hitbox_active_window <= 0.0:
			_end_active_hitbox()

	if power_just_pressed and state not in [State.HITSTUN, State.KNOCKDOWN, State.SPECIAL, State.ULTIMATE]:
		if try_power_action():
			move_and_slide()
			clamp_to_walkbox()
			update_jump_physics(delta)
			return

	match state:
		State.IDLE, State.MOVE:
			_handle_free_state(delta, move_vec, atk_just_pressed, atk_pressed, atk_just_released, jump_just_pressed)
		State.DASH:
			_handle_dash_state(delta, atk_just_pressed, jump_just_pressed)
		State.CHARGING:
			_handle_charging_state(delta, atk_pressed, atk_just_released)
		State.ATTACK:
			_handle_attack_state(delta, atk_just_pressed)
		State.AIR_ATTACK:
			_handle_air_attack_state(delta, move_vec)
		State.SPECIAL, State.ULTIMATE:
			_handle_power_state(delta)
		State.HITSTUN:
			_handle_hitstun_state(delta)
		State.KNOCKDOWN:
			_handle_knockdown_state(delta)

	move_and_slide()
	clamp_to_walkbox()
	update_jump_physics(delta)
	_update_visual_indicators()


func _handle_free_state(
	delta: float,
	move_vec: Vector2,
	atk_just_pressed: bool,
	atk_pressed: bool,
	atk_just_released: bool,
	jump_just_pressed: bool
) -> void:
	var speed_mult: float = ARMOR_SPEED_MULTS[clampi(armor_level, 0, 3)]
	apply_ground_movement(move_vec, speed_mult)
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
		jump()

	if not is_grounded():
		if atk_just_pressed:
			_start_air_attack()
			return
		state = State.MOVE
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
				return
		if atk_just_released or not atk_pressed:
			_is_holding_attack = false
			_start_combo_step(0)
			return

	state = State.MOVE if move_vec.length() > 0.05 else State.IDLE


func _start_dash(dir_x: int) -> void:
	state = State.DASH
	_state_timer = DASH_DURATION
	set_facing(float(dir_x))
	var speed_mult: float = ARMOR_SPEED_MULTS[clampi(armor_level, 0, 3)] * DASH_SPEED_MULT
	apply_ground_movement(Vector2(float(dir_x), 0.0), speed_mult)


func _handle_dash_state(delta: float, atk_just_pressed: bool, jump_just_pressed: bool) -> void:
	_state_timer -= delta
	if jump_just_pressed and is_grounded():
		jump()
		state = State.MOVE
		return
	if atk_just_pressed:
		_start_combo_step(2)
		return
	if _state_timer <= 0.0:
		state = State.IDLE
		velocity = Vector2.ZERO


func _handle_charging_state(delta: float, atk_pressed: bool, atk_just_released: bool) -> void:
	velocity = Vector2.ZERO
	if atk_pressed:
		_attack_hold_time += delta
	if atk_just_released or not atk_pressed:
		_is_holding_attack = false
		if _attack_hold_time >= HOLD_CHARGE_THRESHOLD:
			trigger_heavy_attack()
		else:
			_start_combo_step(0)


func _handle_attack_state(delta: float, atk_just_pressed: bool) -> void:
	velocity = Vector2.ZERO
	if atk_just_pressed and _combo_step < 2:
		_combo_buffered = true
	_state_timer -= delta
	if _state_timer <= 0.0:
		_end_active_hitbox()
		if _combo_buffered and _combo_step < 2:
			_combo_buffered = false
			_start_combo_step(_combo_step + 1)
		else:
			_combo_buffered = false
			_combo_reset_timer = 0.35
			state = State.IDLE


func _handle_air_attack_state(delta: float, move_vec: Vector2) -> void:
	var speed_mult: float = ARMOR_SPEED_MULTS[clampi(armor_level, 0, 3)]
	apply_ground_movement(move_vec, speed_mult)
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
		if knockdown_timer <= 0.0:
			is_knocked_down = false
			if visual_pivot != null:
				visual_pivot.rotation = 0.0
			invuln_timer = 0.5
			state = State.IDLE


func _start_combo_step(step: int) -> void:
	_combo_step = clampi(step, 0, 2)
	_combo_buffered = false
	_is_holding_attack = false
	state = State.ATTACK
	velocity = Vector2.ZERO
	var durations: Array[float] = [0.18, 0.20, 0.28]
	_state_timer = durations[_combo_step]
	_activate_melee_attack(_combo_attacks[_combo_step], 0.11)


func trigger_heavy_attack() -> void:
	_is_holding_attack = false
	_combo_step = 0
	state = State.ATTACK
	velocity = Vector2.ZERO
	_state_timer = 0.30
	_activate_melee_attack(_heavy_attack, 0.14)


func _start_air_attack() -> void:
	state = State.AIR_ATTACK
	_state_timer = 0.25
	_activate_melee_attack(_air_attack, 0.16)


func try_power_action() -> bool:
	if mana == null:
		return false
	if mana.can_spend(100.0):
		return trigger_ultimate()
	if mana.can_spend(35.0):
		return trigger_special()
	return false


func trigger_special() -> bool:
	if mana == null or not mana.spend(35.0):
		return false
	_end_active_hitbox()
	_is_holding_attack = false
	state = State.SPECIAL
	_state_timer = 0.28
	invuln_timer = maxf(invuln_timer, 0.45)
	_activate_special_attack(_special_attack, 0.18)
	HitstopManager.add_shake(0.22)
	status_popup.emit("SPECIAL!", Color(0.35, 0.85, 1.0))
	return true


func trigger_ultimate() -> bool:
	if mana == null or not mana.spend(100.0):
		return false
	_end_active_hitbox()
	_is_holding_attack = false
	state = State.ULTIMATE
	_state_timer = 0.38
	invuln_timer = maxf(invuln_timer, 0.75)
	HitstopManager.trigger_global_freeze(15)
	HitstopManager.add_shake(0.65)
	_activate_special_attack(_ultimate_attack, 0.24)
	status_popup.emit("ULTIMATE!", Color(1.0, 0.88, 0.2))
	return true


func _activate_melee_attack(base_data: AttackData, active_window: float) -> void:
	if melee_hitbox == null or base_data == null:
		return
	var scaled: AttackData = _scale_attack_for_armor(base_data)
	_active_hitbox = melee_hitbox
	_hitbox_active_window = active_window
	melee_hitbox.activate(scaled)
	if attack_visual != null:
		attack_visual.visible = true
		attack_visual.color = Color(1.0, 0.85, 0.2, 0.85) if scaled.is_guard_break else Color(0.85, 0.95, 1.0, 0.8)


func _activate_special_attack(base_data: AttackData, active_window: float) -> void:
	if special_hitbox == null or base_data == null:
		return
	var scaled: AttackData = _scale_attack_for_armor(base_data)
	_active_hitbox = special_hitbox
	_hitbox_active_window = active_window
	special_hitbox.activate(scaled)
	if special_ring != null:
		special_ring.visible = true
		special_ring.color = Color(1.0, 0.85, 0.15, 0.45) if base_data == _ultimate_attack else Color(0.25, 0.85, 1.0, 0.45)


func _scale_attack_for_armor(base_data: AttackData) -> AttackData:
	var copy: AttackData = base_data.duplicate() as AttackData
	var dmg_mult: float = ARMOR_DAMAGE_MULTS[clampi(armor_level, 0, 3)]
	copy.damage = maxi(1, roundi(float(base_data.damage) * dmg_mult))
	return copy


func _end_active_hitbox() -> void:
	if _active_hitbox != null:
		_active_hitbox.deactivate()
		_active_hitbox = null
	if attack_visual != null:
		attack_visual.visible = false
	if special_ring != null:
		special_ring.visible = false


func _on_hitbox_hit_landed(target_node: Node2D, data: AttackData) -> void:
	if data.mana_gain > 0.0 and mana != null:
		mana.add_mana(data.mana_gain, true)
	var actors: Array = [self]
	if target_node is FighterBase:
		actors.append(target_node)
	HitstopManager.trigger_hitstop(data.hitstop_frames, actors)


func _on_hurtbox_hit_received(attacker_hitbox: Hitbox, data: AttackData) -> void:
	if state == State.KNOCKDOWN or invuln_timer > 0.0:
		return
	_end_active_hitbox()
	_is_holding_attack = false
	if health != null:
		health.take_damage(data.damage)
	if mana != null:
		mana.add_mana(6.0, false)
	trigger_hit_flash()

	var dir_x: float = 1.0
	if attacker_hitbox != null and attacker_hitbox.owner_fighter != null:
		dir_x = 1.0 if global_position.x >= attacker_hitbox.owner_fighter.global_position.x else -1.0

	if data.causes_knockdown or health.is_dead():
		state = State.KNOCKDOWN
		is_knocked_down = true
		knockdown_timer = 0.65
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)
		z_velocity = maxf(480.0, data.knockback.y)
		if visual_pivot != null:
			visual_pivot.rotation = deg_to_rad(90.0 * float(facing))
	else:
		state = State.HITSTUN
		hitstun_timer = data.hitstun
		knockback_velocity = Vector2(dir_x * data.knockback.x, 0.0)


func _on_health_died() -> void:
	armor_level = 0
	overcharge_timer = 0.0
	_refresh_armor_visuals()
	armor_level_changed.emit(armor_level, overcharge_timer)
	if health != null:
		health.reset()
	invuln_timer = 1.2
	is_knocked_down = false
	if visual_pivot != null:
		visual_pivot.rotation = 0.0
	state = State.IDLE
	status_popup.emit("KO -> LV.0!", Color(1.0, 0.35, 0.35))


func collect_relic() -> void:
	if armor_level < 3:
		armor_level += 1
	if armor_level == 3:
		overcharge_timer = overcharge_duration
		status_popup.emit("LV.3 OVERCHARGE!", Color(1.0, 0.9, 0.2))
	else:
		status_popup.emit("ARMOR LV.%d!" % armor_level, Color(1.0, 0.85, 0.35))
	_refresh_armor_visuals()
	armor_level_changed.emit(armor_level, overcharge_timer)


func collect_item(item: ItemData) -> bool:
	if item == null or health == null or mana == null:
		return false
	if health.is_full() and mana.is_full():
		return false

	var hp_pct: float = item.hp_restore_pct
	var mana_pct: float = item.mana_restore_pct
	var is_favorite: bool = hero_id in item.favorite_heroes
	if is_favorite:
		hp_pct += item.bonus_hp_pct
		mana_pct += item.bonus_mana_pct

	var hp_gain: int = health.heal_percent(hp_pct)
	if mana_pct > 0.0:
		mana.add_mana_percent(mana_pct)

	if hp_gain > 0:
		status_popup.emit("+%d HP (%s)" % [hp_gain, item.display_name], Color(0.4, 1.0, 0.45))
	else:
		status_popup.emit(item.display_name, Color(0.45, 0.85, 1.0))
	return true


func _tick_overcharge(delta: float) -> void:
	if armor_level != 3:
		return
	overcharge_timer = maxf(0.0, overcharge_timer - delta)
	armor_level_changed.emit(armor_level, overcharge_timer)
	if overcharge_timer <= 0.0:
		armor_level = 2
		_refresh_armor_visuals()
		armor_level_changed.emit(armor_level, 0.0)
		status_popup.emit("OVERCHARGE END -> LV.2", Color(0.85, 0.85, 0.9))


func _refresh_armor_visuals() -> void:
	if armor_trim == null or aura_rect == null:
		return
	match armor_level:
		0:
			armor_trim.visible = false
			aura_rect.visible = false
		1:
			armor_trim.visible = true
			armor_trim.color = Color(0.75, 0.82, 0.9, 1.0)
			aura_rect.visible = false
		2:
			armor_trim.visible = true
			armor_trim.color = Color(0.95, 0.75, 0.2, 1.0)
			aura_rect.visible = false
		3:
			armor_trim.visible = true
			armor_trim.color = Color(1.0, 0.95, 0.45, 1.0)
			aura_rect.visible = true


func _update_visual_indicators() -> void:
	if body_rect == null:
		return
	if state == State.CHARGING:
		if _attack_hold_time >= HOLD_CHARGE_THRESHOLD:
			body_rect.color = Color(1.0, 0.92, 0.25, 1.0)
		else:
			body_rect.color = Color(0.65, 0.78, 1.0, 1.0)
	elif invuln_timer > 0.0:
		var blink: bool = int(Time.get_ticks_msec() / 60) % 2 == 0
		body_rect.color = Color(0.45, 0.85, 1.0, 0.75 if blink else 1.0)
	else:
		body_rect.color = Color(0.22, 0.52, 0.95, 1.0)
