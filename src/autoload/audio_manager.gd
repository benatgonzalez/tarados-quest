extends Node

## Global 1991 CPS-1 arcade audio manager: pooled SFX/Voice/Ambience players,
## dual-deck BGM crossfading, hurry-up tempo shift, super-freeze ducking, and anti-clipping cooldowns.

const SFX_POOL_SIZE: int = 16
const VOICE_POOL_SIZE: int = 6
const AMBIENCE_POOL_SIZE: int = 3

const BGM_TRACKS: Dictionary = {
	&"menu_theme": "res://assets/audio/bgm/menu_theme.ogg",
	&"stage_1": "res://assets/audio/bgm/stage1_dusk_street.ogg",
	&"boss_arena": "res://assets/audio/bgm/boss_arena.ogg",
	&"stage_clear": "res://assets/audio/bgm/stage_clear.ogg",
	&"game_over": "res://assets/audio/bgm/game_over.ogg",
}

const BGM_LOOP_OFFSETS: Dictionary = {
	&"menu_theme": 0.0,
	&"stage_1": 25.0,
	&"boss_arena": 26.0,
}

const SFX_CUES: Dictionary = {
	# Existing HUD / World
	&"go_chime": "res://assets/audio/sfx/go_chime.wav",
	&"statue_awaken": "res://assets/audio/sfx/statue_awaken.wav",
	&"coin_insert": "res://assets/audio/sfx/coin_insert.wav",
	&"hurry_up_alarm": "res://assets/audio/sfx/hurry_up_alarm.wav",

	# Menus & UI
	&"menu_move": "res://assets/audio/sfx/menu_move.wav",
	&"menu_confirm": "res://assets/audio/sfx/menu_confirm.wav",
	&"menu_back": "res://assets/audio/sfx/menu_back.wav",
	&"menu_char_select": "res://assets/audio/sfx/menu_char_select.wav",

	# Combat Core & Heroes
	&"swing_light": "res://assets/audio/sfx/swing_light.wav",
	&"swing_heavy": "res://assets/audio/sfx/swing_heavy.wav",
	&"hit_light": "res://assets/audio/sfx/hit_light.wav",
	&"hit_heavy": "res://assets/audio/sfx/hit_heavy.wav",
	&"guard_break": "res://assets/audio/sfx/guard_break.wav",
	&"hero_hurt": "res://assets/audio/sfx/hero_hurt.wav",
	&"hero_knockdown": "res://assets/audio/sfx/hero_knockdown.wav",
	&"dash_step": "res://assets/audio/sfx/dash_step.wav",
	&"jump_whoosh": "res://assets/audio/sfx/jump_whoosh.wav",
	&"land_thud": "res://assets/audio/sfx/land_thud.wav",
	&"special_burst": "res://assets/audio/sfx/special_burst.wav",
	&"super_freeze": "res://assets/audio/sfx/super_freeze.wav",
	&"duo_callout": "res://assets/audio/sfx/duo_callout.wav",

	# Hero Signatures & Weapon Attacks
	&"nat_staff_pierce": "res://assets/audio/sfx/nat_staff_pierce.wav",
	&"nat_staff_sweep": "res://assets/audio/sfx/nat_staff_sweep.wav",
	&"nat_staff_whack": "res://assets/audio/sfx/nat_staff_whack.wav",
	&"nat_triforce_cast": "res://assets/audio/sfx/nat_triforce_cast.wav",
	&"nat_beam_cast": "res://assets/audio/sfx/nat_beam_cast.wav",
	&"nat_time_stop": "res://assets/audio/sfx/nat_time_stop.wav",
	&"nat_heal_chime": "res://assets/audio/sfx/nat_heal_chime.wav",
	&"nat_nova_bell": "res://assets/audio/sfx/nat_nova_bell.wav",
	&"nat_ult_bell_choir": "res://assets/audio/sfx/nat_ult_bell_choir.wav",
	&"nat_ult_scream_beam": "res://assets/audio/sfx/nat_ult_scream_beam.wav",
	&"jj_axe_swing": "res://assets/audio/sfx/jj_axe_swing.wav",
	&"jj_pommel_bash": "res://assets/audio/sfx/jj_pommel_bash.wav",
	&"jj_shoulder_rush": "res://assets/audio/sfx/jj_shoulder_rush.wav",
	&"jj_axe_cleave": "res://assets/audio/sfx/jj_axe_cleave.wav",
	&"jj_nordic_ult": "res://assets/audio/sfx/jj_nordic_ult.wav",
	&"jj_fus_ro_horn": "res://assets/audio/sfx/jj_fus_ro_horn.wav",
	&"jj_sundial_snap": "res://assets/audio/sfx/jj_sundial_snap.wav",
	&"jj_seismic_shatter": "res://assets/audio/sfx/jj_seismic_shatter.wav",
	&"ari_dagger_slash": "res://assets/audio/sfx/ari_dagger_slash.wav",
	&"ari_twin_crosscut": "res://assets/audio/sfx/ari_twin_crosscut.wav",
	&"ari_heel_kick": "res://assets/audio/sfx/ari_heel_kick.wav",
	&"ari_ripper_finisher": "res://assets/audio/sfx/ari_ripper_finisher.wav",
	&"ari_slide_slash": "res://assets/audio/sfx/ari_slide_slash.wav",
	&"ari_dive_kick": "res://assets/audio/sfx/ari_dive_kick.wav",
	&"ari_pyro_riff": "res://assets/audio/sfx/ari_pyro_riff.wav",
	&"ari_knife_throw": "res://assets/audio/sfx/ari_knife_throw.wav",
	&"ari_whistle_pack": "res://assets/audio/sfx/ari_whistle_pack.wav",
	&"ari_dagger_x_flash": "res://assets/audio/sfx/ari_dagger_x_flash.wav",
	&"ari_pyro_erupt": "res://assets/audio/sfx/ari_pyro_erupt.wav",
	&"osko_smoke_swipe": "res://assets/audio/sfx/osko_smoke_swipe.wav",
	&"osko_book_smack": "res://assets/audio/sfx/osko_book_smack.wav",
	&"osko_void_rumble": "res://assets/audio/sfx/osko_void_rumble.wav",
	&"osko_dark_bolt": "res://assets/audio/sfx/osko_dark_bolt.wav",
	&"osko_color_bomb_pop": "res://assets/audio/sfx/osko_color_bomb_pop.wav",
	&"osko_smoke_ticking": "res://assets/audio/sfx/osko_smoke_ticking.wav",
	&"osko_smoke_monster_roar": "res://assets/audio/sfx/osko_smoke_monster_roar.wav",

	# Stage 1 Enemies
	&"enemy_jabber_taunt": "res://assets/audio/sfx/enemy_jabber_taunt.wav",
	&"enemy_jabber_jab": "res://assets/audio/sfx/enemy_jabber_jab.wav",
	&"enemy_drunk_glug": "res://assets/audio/sfx/enemy_drunk_glug.wav",
	&"enemy_bottle_throw": "res://assets/audio/sfx/enemy_bottle_throw.wav",
	&"enemy_bottle_smash": "res://assets/audio/sfx/enemy_bottle_smash.wav",
	&"enemy_female_yell": "res://assets/audio/sfx/enemy_female_yell.wav",
	&"enemy_female_kick": "res://assets/audio/sfx/enemy_female_kick.wav",
	&"enemy_duelist_scream": "res://assets/audio/sfx/enemy_duelist_scream.wav",
	&"enemy_duelist_slash": "res://assets/audio/sfx/enemy_duelist_slash.wav",
	&"enemy_parry_clang": "res://assets/audio/sfx/enemy_parry_clang.wav",
	&"enemy_police_whistle": "res://assets/audio/sfx/enemy_police_whistle.wav",
	&"enemy_police_shot": "res://assets/audio/sfx/enemy_police_shot.wav",
	&"enemy_police_halt": "res://assets/audio/sfx/enemy_police_halt.wav",
	&"enemy_hurt": "res://assets/audio/sfx/enemy_hurt.wav",
	&"enemy_ko": "res://assets/audio/sfx/enemy_ko.wav",

	# Hero & Boss Spanish Voice Lines / Grunts
	&"voice_nat_select": "res://assets/audio/sfx/voice_nat_select.wav",
	&"voice_nat_food": "res://assets/audio/sfx/voice_nat_food.wav",
	&"voice_nat_lv3": "res://assets/audio/sfx/voice_nat_lv3.wav",
	&"voice_nat_special": "res://assets/audio/sfx/voice_nat_special.wav",
	&"voice_nat_ult": "res://assets/audio/sfx/voice_nat_ult.wav",
	&"voice_nat_victory": "res://assets/audio/sfx/voice_nat_victory.wav",
	&"voice_nat_hurt": "res://assets/audio/sfx/voice_nat_hurt.wav",

	&"voice_jj_select": "res://assets/audio/sfx/voice_jj_select.wav",
	&"voice_jj_food": "res://assets/audio/sfx/voice_jj_food.wav",
	&"voice_jj_lv3": "res://assets/audio/sfx/voice_jj_lv3.wav",
	&"voice_jj_special": "res://assets/audio/sfx/voice_jj_special.wav",
	&"voice_jj_ult": "res://assets/audio/sfx/voice_jj_ult.wav",
	&"voice_jj_victory": "res://assets/audio/sfx/voice_jj_victory.wav",
	&"voice_jj_hurt": "res://assets/audio/sfx/voice_jj_hurt.wav",

	&"voice_ari_select": "res://assets/audio/sfx/voice_ari_select.wav",
	&"voice_ari_food": "res://assets/audio/sfx/voice_ari_food.wav",
	&"voice_ari_lv3": "res://assets/audio/sfx/voice_ari_lv3.wav",
	&"voice_ari_special": "res://assets/audio/sfx/voice_ari_special.wav",
	&"voice_ari_ult": "res://assets/audio/sfx/voice_ari_ult.wav",
	&"voice_ari_victory": "res://assets/audio/sfx/voice_ari_victory.wav",
	&"voice_ari_hurt": "res://assets/audio/sfx/voice_ari_hurt.wav",

	&"voice_osko_select": "res://assets/audio/sfx/voice_osko_select.wav",
	&"voice_osko_food": "res://assets/audio/sfx/voice_osko_food.wav",
	&"voice_osko_lv3": "res://assets/audio/sfx/voice_osko_lv3.wav",
	&"voice_osko_special": "res://assets/audio/sfx/voice_osko_special.wav",
	&"voice_osko_ult": "res://assets/audio/sfx/voice_osko_ult.wav",
	&"voice_osko_victory": "res://assets/audio/sfx/voice_osko_victory.wav",
	&"voice_osko_hurt": "res://assets/audio/sfx/voice_osko_hurt.wav",

	&"boss_forjador_line": "res://assets/audio/sfx/boss_forjador_line.wav",
	&"boss_fundidor_line": "res://assets/audio/sfx/boss_fundidor_line.wav",
	&"boss_victor_line": "res://assets/audio/sfx/boss_victor_line.wav",

	# Bosses
	&"boss_forjador_hammer": "res://assets/audio/sfx/boss_forjador_hammer.wav",
	&"boss_forjador_shockwave": "res://assets/audio/sfx/boss_forjador_shockwave.wav",
	&"boss_fundidor_lance": "res://assets/audio/sfx/boss_fundidor_lance.wav",
	&"boss_victor_saber": "res://assets/audio/sfx/boss_victor_saber.wav",
	&"boss_victor_dash": "res://assets/audio/sfx/boss_victor_dash.wav",
	&"boss_molten_splash": "res://assets/audio/sfx/boss_molten_splash.wav",
	&"boss_victor_descend": "res://assets/audio/sfx/boss_victor_descend.wav",

	# Props, Doors & Pickups
	&"door_hinge_open": "res://assets/audio/sfx/door_hinge_open.wav",
	&"door_party_burst": "res://assets/audio/sfx/door_party_burst.wav",
	&"prop_wood_hit": "res://assets/audio/sfx/prop_wood_hit.wav",
	&"prop_wood_shatter": "res://assets/audio/sfx/prop_wood_shatter.wav",
	&"pickup_snack": "res://assets/audio/sfx/pickup_snack.wav",
	&"pickup_crunch": "res://assets/audio/sfx/pickup_crunch.wav",
	&"pickup_fizz": "res://assets/audio/sfx/pickup_fizz.wav",
	&"pickup_craving": "res://assets/audio/sfx/pickup_craving.wav",
	&"pickup_relic": "res://assets/audio/sfx/pickup_relic.wav",
	&"level_up_overcharge": "res://assets/audio/sfx/level_up_overcharge.wav",
}

var _bgm_players: Array[AudioStreamPlayer] = []
var _active_bgm_idx: int = 0
var _current_bgm_id: StringName = &""
var _paused_bgm_id: StringName = &""
var _paused_bgm_pos: float = 0.0
var _bgm_tween: Tween = null
var _duck_tween: Tween = null
var _hurry_up: bool = false
var _is_paused_ducked: bool = false

var _sfx_pool: Array[AudioStreamPlayer] = []
var _voice_pool: Array[AudioStreamPlayer] = []
var _ambience_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _voice_cursor: int = 0
var _ambience_cursor: int = 0

var _stream_cache: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

static var _runtime_instance: Node = null


static func get_instance(context_node: Node = null) -> Node:
	if _runtime_instance != null and is_instance_valid(_runtime_instance):
		return _runtime_instance
	var tree: SceneTree = null
	if context_node != null and context_node.is_inside_tree():
		tree = context_node.get_tree()
	elif Engine.get_main_loop() is SceneTree:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	var existing: Node = tree.root.get_node_or_null("AudioManager")
	if existing != null:
		_runtime_instance = existing
		return existing
	var script_res: GDScript = load("res://src/autoload/audio_manager.gd") as GDScript
	if script_res == null:
		return null
	var mgr: Node = script_res.new() as Node
	mgr.name = "AudioManager"
	tree.root.call_deferred("add_child", mgr)
	_runtime_instance = mgr
	return mgr


static func play_sfx(cue_id: StringName, volume_db: float = 0.0, pitch_jitter: float = 0.04, cooldown_ms: int = 45) -> void:
	var mgr: Node = get_instance()
	if mgr != null and mgr.has_method("trigger_sfx"):
		mgr.call("trigger_sfx", cue_id, volume_db, pitch_jitter, cooldown_ms)


static func play_voice(cue_id: StringName, volume_db: float = 0.0, pitch_jitter: float = 0.03, cooldown_ms: int = 120) -> void:
	var mgr: Node = get_instance()
	if mgr != null and mgr.has_method("trigger_voice"):
		mgr.call("trigger_voice", cue_id, volume_db, pitch_jitter, cooldown_ms)


static func play_enemy_sentence(cue_id: StringName, volume_db: float = 0.5, pitch_jitter: float = 0.02) -> void:
	var mgr: Node = get_instance()
	if mgr != null and mgr.has_method("trigger_enemy_sentence"):
		mgr.call("trigger_enemy_sentence", cue_id, volume_db, pitch_jitter)


static func play_ambience(cue_id: StringName, volume_db: float = -2.0, cooldown_ms: int = 200) -> void:
	var mgr: Node = get_instance()
	if mgr != null and mgr.has_method("trigger_ambience"):
		mgr.call("trigger_ambience", cue_id, volume_db, cooldown_ms)


static func play_bgm(track_id: StringName, fade_sec: float = 0.65, loop_track: bool = true) -> void:
	var mgr: Node = get_instance()
	if mgr != null and mgr.has_method("start_bgm"):
		mgr.call("start_bgm", track_id, fade_sec, loop_track)


static func stop_bgm(fade_sec: float = 0.5) -> void:
	var mgr: Node = get_instance()
	if mgr != null and mgr.has_method("halt_bgm"):
		mgr.call("halt_bgm", fade_sec)


static func set_hurry_up(enabled: bool) -> void:
	var mgr: Node = get_instance()
	if mgr != null and mgr.has_method("apply_hurry_up"):
		mgr.call("apply_hurry_up", enabled)


static func duck_bgm(duration_sec: float = 0.9, drop_db: float = -9.0) -> void:
	var mgr: Node = get_instance()
	if mgr != null and mgr.has_method("apply_bgm_duck"):
		mgr.call("apply_bgm_duck", duration_sec, drop_db)


func _ready() -> void:
	_runtime_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_ensure_bus_layout()
	_build_pools()
	_connect_game_manager()


func _ensure_bus_layout() -> void:
	if AudioServer.get_bus_index(&"BGM") == -1:
		var layout: AudioBusLayout = load("res://default_bus_layout.tres") as AudioBusLayout
		if layout != null:
			AudioServer.set_bus_layout(layout)


func _build_pools() -> void:
	for i: int in range(2):
		var bgm := AudioStreamPlayer.new()
		bgm.name = "BGM_%d" % i
		bgm.bus = &"BGM" if AudioServer.get_bus_index(&"BGM") != -1 else &"Master"
		bgm.volume_db = -80.0
		add_child(bgm)
		_bgm_players.append(bgm)

	var sfx_bus: StringName = &"SFX" if AudioServer.get_bus_index(&"SFX") != -1 else &"Master"
	for i: int in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		p.bus = sfx_bus
		add_child(p)
		_sfx_pool.append(p)

	var voice_bus: StringName = &"Voice" if AudioServer.get_bus_index(&"Voice") != -1 else sfx_bus
	for i: int in range(VOICE_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "Voice_%d" % i
		p.bus = voice_bus
		add_child(p)
		_voice_pool.append(p)

	var amb_bus: StringName = &"Ambience" if AudioServer.get_bus_index(&"Ambience") != -1 else sfx_bus
	for i: int in range(AMBIENCE_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "Ambience_%d" % i
		p.bus = amb_bus
		add_child(p)
		_ambience_pool.append(p)


func _connect_game_manager() -> void:
	if get_tree() == null or get_tree().root == null:
		return
	var gm: Node = get_tree().root.get_node_or_null("GameManager")
	if gm != null and gm.has_signal("pause_state_changed"):
		if not gm.is_connected("pause_state_changed", _on_pause_state_changed):
			gm.connect("pause_state_changed", _on_pause_state_changed)


func _on_pause_state_changed(paused: bool) -> void:
	_is_paused_ducked = paused
	var bgm_idx: int = AudioServer.get_bus_index(&"BGM")
	if bgm_idx != -1:
		var gm: Node = get_tree().root.get_node_or_null("GameManager") if get_tree() != null else null
		if gm != null and gm.has_method("apply_audio_volumes"):
			gm.call("apply_audio_volumes")
		else:
			AudioServer.set_bus_volume_db(bgm_idx, -5.0)
	if paused:
		if _current_bgm_id != &"" and _current_bgm_id != &"menu_theme" and _bgm_players.size() >= 2:
			_paused_bgm_id = _current_bgm_id
			var cur_player: AudioStreamPlayer = _bgm_players[_active_bgm_idx]
			_paused_bgm_pos = cur_player.get_playback_position() if cur_player.playing else 0.0
		start_bgm(&"menu_theme", 0.22, true, 0.0)
	else:
		if _paused_bgm_id != &"" and _current_bgm_id == &"menu_theme":
			var resume_id: StringName = _paused_bgm_id
			var resume_pos: float = _paused_bgm_pos
			_paused_bgm_id = &""
			_paused_bgm_pos = 0.0
			start_bgm(resume_id, 0.25, true, resume_pos)
		else:
			_paused_bgm_id = &""
			_paused_bgm_pos = 0.0


func _load_stream(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path) as AudioStream
	if stream != null:
		_stream_cache[path] = stream
	return stream


func _can_trigger(cue_id: StringName, cooldown_ms: int) -> bool:
	if cooldown_ms <= 0:
		return true
	var now: int = Time.get_ticks_msec()
	var prev: int = int(_last_play_ms.get(cue_id, -99999))
	if now - prev < cooldown_ms:
		return false
	_last_play_ms[cue_id] = now
	return true


func _play_from_pool(
	pool: Array[AudioStreamPlayer],
	cursor_is_voice: int,
	cue_id: StringName,
	volume_db: float,
	pitch_jitter: float,
	cooldown_ms: int
) -> void:
	if pool.is_empty() or not _can_trigger(cue_id, cooldown_ms):
		return
	var path: String = String(SFX_CUES.get(cue_id, ""))
	var stream: AudioStream = _load_stream(path)
	if stream == null:
		return

	var player: AudioStreamPlayer = null
	var pool_len: int = pool.size()
	var start_idx: int = _sfx_cursor
	if cursor_is_voice == 1:
		start_idx = _voice_cursor
	elif cursor_is_voice == 2:
		start_idx = _ambience_cursor

	for offset: int in range(pool_len):
		var candidate: AudioStreamPlayer = pool[(start_idx + offset) % pool_len]
		if not candidate.playing:
			player = candidate
			if cursor_is_voice == 0:
				_sfx_cursor = (start_idx + offset + 1) % pool_len
			elif cursor_is_voice == 1:
				_voice_cursor = (start_idx + offset + 1) % pool_len
			else:
				_ambience_cursor = (start_idx + offset + 1) % pool_len
			break

	if player == null:
		player = pool[start_idx % pool_len]
		if cursor_is_voice == 0:
			_sfx_cursor = (start_idx + 1) % pool_len
		elif cursor_is_voice == 1:
			_voice_cursor = (start_idx + 1) % pool_len
		else:
			_ambience_cursor = (start_idx + 1) % pool_len

	player.stream = stream
	player.volume_db = volume_db
	if pitch_jitter > 0.0:
		player.pitch_scale = clampf(1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter), 0.75, 1.35)
	else:
		player.pitch_scale = 1.0
	player.play()


func trigger_sfx(cue_id: StringName, volume_db: float = 0.0, pitch_jitter: float = 0.04, cooldown_ms: int = 45) -> void:
	_play_from_pool(_sfx_pool, 0, cue_id, volume_db, pitch_jitter, cooldown_ms)


func trigger_voice(cue_id: StringName, volume_db: float = 0.0, pitch_jitter: float = 0.03, cooldown_ms: int = 120) -> void:
	_play_from_pool(_voice_pool, 1, cue_id, volume_db, pitch_jitter, cooldown_ms)


func trigger_enemy_sentence(cue_id: StringName, volume_db: float = 0.5, pitch_jitter: float = 0.02) -> void:
	if not _can_trigger(&"enemy_sentence_global", 10000):
		return
	_play_from_pool(_voice_pool, 1, cue_id, volume_db, pitch_jitter, 0)


func trigger_ambience(cue_id: StringName, volume_db: float = -2.0, cooldown_ms: int = 200) -> void:
	_play_from_pool(_ambience_pool, 2, cue_id, volume_db, 0.02, cooldown_ms)


func start_bgm(track_id: StringName, fade_sec: float = 0.65, loop_track: bool = true, start_pos: float = 0.0) -> void:
	if _current_bgm_id == track_id and _bgm_players.size() >= 2 and _bgm_players[_active_bgm_idx].playing:
		return
	var path: String = String(BGM_TRACKS.get(track_id, ""))
	var stream: AudioStream = _load_stream(path)
	if stream == null or _bgm_players.size() < 2:
		return

	if stream is AudioStreamOggVorbis:
		var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
		ogg.loop = loop_track
		ogg.loop_offset = float(BGM_LOOP_OFFSETS.get(track_id, 0.0))
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_track else AudioStreamWAV.LOOP_DISABLED

	_current_bgm_id = track_id
	var old_player: AudioStreamPlayer = _bgm_players[_active_bgm_idx]
	_active_bgm_idx = 1 - _active_bgm_idx
	var new_player: AudioStreamPlayer = _bgm_players[_active_bgm_idx]

	new_player.stream = stream
	new_player.pitch_scale = 1.12 if (_hurry_up and loop_track and track_id != &"menu_theme") else 1.0
	if fade_sec <= 0.02:
		old_player.stop()
		old_player.volume_db = -80.0
		new_player.volume_db = 0.0
		new_player.play(start_pos)
		return

	new_player.volume_db = -36.0
	new_player.play(start_pos)
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween().set_parallel(true)
	_bgm_tween.tween_property(new_player, "volume_db", 0.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if old_player.playing:
		_bgm_tween.tween_property(old_player, "volume_db", -40.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_bgm_tween.chain().tween_callback(old_player.stop)


func halt_bgm(fade_sec: float = 0.5) -> void:
	_current_bgm_id = &""
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if fade_sec <= 0.02:
		for p: AudioStreamPlayer in _bgm_players:
			p.stop()
		return
	_bgm_tween = create_tween().set_parallel(true)
	for p: AudioStreamPlayer in _bgm_players:
		if p.playing:
			_bgm_tween.tween_property(p, "volume_db", -40.0, fade_sec)
			_bgm_tween.chain().tween_callback(p.stop)


func apply_hurry_up(enabled: bool) -> void:
	if _hurry_up == enabled:
		return
	_hurry_up = enabled
	if _bgm_players.size() >= 2:
		var active: AudioStreamPlayer = _bgm_players[_active_bgm_idx]
		if active.playing:
			active.pitch_scale = 1.12 if enabled else 1.0
	if enabled:
		trigger_sfx(&"hurry_up_alarm", 1.0, 0.0, 500)


func apply_bgm_duck(duration_sec: float = 0.9, drop_db: float = -9.0) -> void:
	var bgm_idx: int = AudioServer.get_bus_index(&"BGM")
	if bgm_idx == -1:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	var gm: Node = get_tree().root.get_node_or_null("GameManager") if get_tree() != null else null
	var base_db: float = -11.0 if _is_paused_ducked else -5.0
	if gm != null and gm.has_method("get_bgm_bus_db"):
		base_db = float(gm.call("get_bgm_bus_db", -6.0 if _is_paused_ducked else 0.0))
	AudioServer.set_bus_volume_db(bgm_idx, base_db + drop_db)
	_duck_tween = create_tween()
	_duck_tween.tween_interval(maxf(0.1, duration_sec * 0.45))
	_duck_tween.tween_method(func(v: float) -> void:
		AudioServer.set_bus_volume_db(bgm_idx, v)
	, base_db + drop_db, base_db, maxf(0.2, duration_sec * 0.55))
