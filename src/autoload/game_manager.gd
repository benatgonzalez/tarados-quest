extends Node

## Global 1-4P arcade session manager: credits, hero roster, lives, continue countdowns,
## scene transitions, and pause coordination.

signal credits_changed(credits: int)
signal player_slot_changed(player_index: int)
signal player_continue_started(player_index: int)
signal player_continued(player_index: int)
signal player_continue_expired(player_index: int)
signal all_players_game_over()
signal pause_state_changed(is_paused: bool)

const MAX_PLAYERS: int = 4
const MAX_CREDITS: int = 99
const DEFAULT_LIVES: int = 3
const CONTINUE_SECONDS: float = 10.0
const AUDIO_SETTINGS_PATH: String = "user://audio_settings.cfg"
const BGM_BASE_DB: float = -5.0
const SFX_BASE_DB: float = -1.0
const VOICE_BASE_DB: float = 0.0
const AMBIENCE_BASE_DB: float = -6.0

const TITLE_SCENE_PATH: String = "res://src/ui/title_screen.tscn"
const CHAR_SELECT_SCENE_PATH: String = "res://src/ui/character_select.tscn"
const STAGE_1_SCENE_PATH: String = "res://src/stages/stage_1/stage_1.tscn"

const PLAYABLE_HERO_IDS: Array[StringName] = [&"nat", &"jj", &"ari", &"osko"]

const HERO_DEFS: Array[Dictionary] = [
	{
		"id": &"nat",
		"name": "ÑAT",
		"role": "WHITE MAGE",
		"locked": false,
		"scene_path": "res://src/heroes/nat/nat.tscn",
		"stats_path": "res://data/heroes/nat_stats.tres",
		"portrait_path": "res://assets/sprites/heroes/nat/portrait.png",
		"craving_name": "COFFEE",
		"craving_icon_path": "res://assets/sprites/items/coffee_icon.png",
		"ult_name": "FASHIONABLY LATE",
		"color": Color(1.0, 0.84, 0.28, 1.0),
	},
	{
		"id": &"jj",
		"name": "JJ",
		"role": "BARBARIAN",
		"locked": false,
		"scene_path": "res://src/heroes/jj/jj.tscn",
		"stats_path": "res://data/heroes/jj_stats.tres",
		"portrait_path": "res://assets/sprites/heroes/jj/portrait.png",
		"craving_name": "HERBAL TEA",
		"craving_icon_path": "res://assets/sprites/items/herbal_tea_icon.png",
		"ult_name": "NORDIC RAGE",
		"color": Color(0.92, 0.30, 0.24, 1.0),
	},
	{
		"id": &"ari",
		"name": "ARI",
		"role": "ROGUE",
		"locked": false,
		"scene_path": "res://src/heroes/ari/ari.tscn",
		"stats_path": "res://data/heroes/ari_stats.tres",
		"portrait_path": "res://assets/sprites/heroes/ari/portrait.png",
		"craving_name": "KALIMOTXO",
		"craving_icon_path": "res://assets/sprites/items/kalimotxo_icon.png",
		"ult_name": "DU HAST PYRO",
		"color": Color(0.28, 0.86, 0.46, 1.0),
	},
	{
		"id": &"osko",
		"name": "OSKO",
		"role": "BLACK MAGE",
		"locked": false,
		"scene_path": "res://src/heroes/osko/osko.tscn",
		"stats_path": "res://data/heroes/osko_stats.tres",
		"portrait_path": "res://assets/sprites/heroes/osko/portrait.png",
		"craving_name": "NUBES",
		"craving_icon_path": "res://assets/sprites/items/nubes_icon.png",
		"ult_name": "SMOKE MONSTER",
		"color": Color(0.76, 0.42, 0.98, 1.0),
	},
	{
		"id": &"george",
		"name": "GEORGE",
		"role": "KNIGHT",
		"locked": true,
		"scene_path": "",
		"stats_path": "",
		"portrait_path": "",
		"craving_name": "COFFEE",
		"craving_icon_path": "res://assets/sprites/items/coffee_icon.png",
		"ult_name": "LOST CAUSE",
		"color": Color(0.36, 0.62, 0.96, 1.0),
		"locked_stats": [3, 2, 1, 4],
	},
]

const STAGES: Array[Dictionary] = [
	{
		"id": &"stage_1",
		"name": "STAGE 1: TIMED TAVERN STREET",
		"subtitle": "PORTUGALETE DUSK • 9 ZONES • BOSS: VICTOR CHAVARRI",
		"scene_path": STAGE_1_SCENE_PATH,
		"locked": false,
	},
	{
		"id": &"stage_2",
		"name": "STAGE 2: IRON FOUNDRY PIER",
		"subtitle": "COMING SOON",
		"scene_path": "",
		"locked": true,
	},
]

var credits: int = 0
var selected_stage_id: StringName = &"stage_1"
var session_gold: int = 0
var launched_from_menu: bool = false
var is_paused: bool = false
var bgm_volume: float = 1.0
var sfx_volume: float = 1.0
var slots: Array[Dictionary] = []

var _scene_cache: Dictionary = {}
var _stats_cache: Dictionary = {}
var _texture_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_slots()
	load_audio_settings()
	apply_audio_volumes()


func _init_slots() -> void:
	slots.clear()
	for i: int in range(MAX_PLAYERS):
		slots.append(_make_empty_slot(i))


func _make_empty_slot(idx: int) -> Dictionary:
	return {
		"player_index": idx,
		"joined": false,
		"ready": false,
		"hero_id": PLAYABLE_HERO_IDS[idx % PLAYABLE_HERO_IDS.size()],
		"lives": 0,
		"is_ko": false,
		"continue_active": false,
		"continue_timer": 0.0,
		"dropping_in": false,
		"drop_in_hero_idx": 0,
		"deaths": 0,
		"gold_earned": 0,
	}


func get_slot(player_index: int) -> Dictionary:
	if player_index < 0 or player_index >= slots.size():
		return {}
	return slots[player_index]


func insert_coin(amount: int = 1) -> int:
	credits = mini(MAX_CREDITS, credits + maxi(1, amount))
	credits_changed.emit(credits)
	return credits


func spend_credit() -> bool:
	if credits <= 0:
		return false
	credits -= 1
	credits_changed.emit(credits)
	return true


func get_hero_defs() -> Array[Dictionary]:
	return HERO_DEFS


func get_hero_def(hero_id: StringName) -> Dictionary:
	for d: Dictionary in HERO_DEFS:
		if StringName(d["id"]) == hero_id:
			return d
	return HERO_DEFS[0]


func get_hero_scene(hero_id: StringName) -> PackedScene:
	if _scene_cache.has(hero_id):
		return _scene_cache[hero_id] as PackedScene
	var d: Dictionary = get_hero_def(hero_id)
	var path: String = String(d.get("scene_path", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var scene_res: PackedScene = load(path) as PackedScene
	_scene_cache[hero_id] = scene_res
	return scene_res


func get_hero_stats(hero_id: StringName) -> HeroStats:
	if _stats_cache.has(hero_id):
		return _stats_cache[hero_id] as HeroStats
	var d: Dictionary = get_hero_def(hero_id)
	var path: String = String(d.get("stats_path", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var stats_res: HeroStats = load(path) as HeroStats
	_stats_cache[hero_id] = stats_res
	return stats_res


func get_cached_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	_texture_cache[path] = tex
	return tex


func is_hero_taken(hero_id: StringName, exclude_player: int = -1) -> bool:
	for i: int in range(slots.size()):
		if i == exclude_player:
			continue
		var s: Dictionary = slots[i]
		if (bool(s["joined"]) or bool(s["continue_active"])) and StringName(s["hero_id"]) == hero_id:
			return true
	return false


func get_first_available_hero_id(exclude_player: int = -1) -> StringName:
	for hid: StringName in PLAYABLE_HERO_IDS:
		if not is_hero_taken(hid, exclude_player):
			return hid
	return PLAYABLE_HERO_IDS[0]


func get_available_hero_ids(exclude_player: int = -1) -> Array[StringName]:
	var out: Array[StringName] = []
	for hid: StringName in PLAYABLE_HERO_IDS:
		if not is_hero_taken(hid, exclude_player):
			out.append(hid)
	return out


func begin_character_select() -> void:
	set_paused(false)
	_init_slots()
	session_gold = 0
	for i: int in range(MAX_PLAYERS):
		player_slot_changed.emit(i)


func start_stage_run() -> void:
	set_paused(false)
	launched_from_menu = true
	session_gold = 0
	var any_joined: bool = false
	for i: int in range(MAX_PLAYERS):
		var s: Dictionary = slots[i]
		if bool(s["joined"]):
			any_joined = true
			s["lives"] = DEFAULT_LIVES
			s["is_ko"] = false
			s["continue_active"] = false
			s["continue_timer"] = 0.0
			s["dropping_in"] = false
			s["ready"] = true
			s["deaths"] = 0
			s["gold_earned"] = 0
	if not any_joined:
		slots[0]["joined"] = true
		slots[0]["ready"] = true
		slots[0]["hero_id"] = &"nat"
		slots[0]["lives"] = DEFAULT_LIVES
		slots[0]["deaths"] = 0
		slots[0]["gold_earned"] = 0


func ensure_standalone_fallback() -> void:
	if launched_from_menu:
		return
	var any_joined: bool = false
	for s: Dictionary in slots:
		if bool(s["joined"]):
			any_joined = true
			break
	if any_joined:
		return
	_init_slots()
	if credits < 3:
		credits = 3
		credits_changed.emit(credits)
	slots[0]["joined"] = true
	slots[0]["ready"] = true
	slots[0]["hero_id"] = &"nat"
	slots[0]["lives"] = DEFAULT_LIVES
	player_slot_changed.emit(0)


func restart_current_stage() -> void:
	set_paused(false)
	for i: int in range(MAX_PLAYERS):
		var s: Dictionary = slots[i]
		if bool(s["joined"]) or bool(s["continue_active"]):
			if bool(s["is_ko"]) and not bool(s["joined"]):
				continue
			s["lives"] = DEFAULT_LIVES
			s["is_ko"] = false
			s["continue_active"] = false
			s["continue_timer"] = 0.0
			s["dropping_in"] = false
			s["deaths"] = 0
			s["gold_earned"] = 0
	session_gold = 0
	var stage_path: String = get_stage_scene_path(selected_stage_id)
	get_tree().change_scene_to_file(stage_path)


func get_stage_scene_path(stage_id: StringName) -> String:
	for st: Dictionary in STAGES:
		if StringName(st["id"]) == stage_id and not bool(st["locked"]):
			return String(st["scene_path"])
	return STAGE_1_SCENE_PATH


func join_player_in_char_select(player_index: int) -> bool:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return false
	var s: Dictionary = slots[player_index]
	if bool(s["joined"]):
		return true
	if not spend_credit():
		return false
	s["joined"] = true
	s["ready"] = false
	s["lives"] = DEFAULT_LIVES
	s["is_ko"] = false
	s["continue_active"] = false
	s["hero_id"] = get_first_available_hero_id(player_index)
	player_slot_changed.emit(player_index)
	return true


func start_midgame_drop_in(player_index: int) -> bool:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return false
	var s: Dictionary = slots[player_index]
	if bool(s["joined"]) or bool(s["dropping_in"]):
		return false
	var avail: Array[StringName] = get_available_hero_ids(player_index)
	if avail.is_empty():
		return false
	if not spend_credit():
		return false
	s["dropping_in"] = true
	s["drop_in_hero_idx"] = 0
	s["hero_id"] = avail[0]
	player_slot_changed.emit(player_index)
	return true


func cycle_midgame_drop_in(player_index: int, delta_dir: int) -> void:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return
	var s: Dictionary = slots[player_index]
	if not bool(s["dropping_in"]):
		return
	var avail: Array[StringName] = get_available_hero_ids(player_index)
	if avail.is_empty():
		return
	var next_idx: int = posmod(int(s["drop_in_hero_idx"]) + delta_dir, avail.size())
	s["drop_in_hero_idx"] = next_idx
	s["hero_id"] = avail[next_idx]
	player_slot_changed.emit(player_index)


func confirm_midgame_drop_in(player_index: int) -> StringName:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return &""
	var s: Dictionary = slots[player_index]
	if not bool(s["dropping_in"]):
		return &""
	var chosen: StringName = StringName(s["hero_id"])
	if is_hero_taken(chosen, player_index):
		chosen = get_first_available_hero_id(player_index)
	s["dropping_in"] = false
	s["joined"] = true
	s["ready"] = true
	s["lives"] = DEFAULT_LIVES
	s["is_ko"] = false
	s["continue_active"] = false
	s["continue_timer"] = 0.0
	s["hero_id"] = chosen
	player_slot_changed.emit(player_index)
	return chosen


func handle_hero_ko(player_index: int) -> bool:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return true
	var s: Dictionary = slots[player_index]
	if not bool(s["joined"]):
		return true
	s["deaths"] = int(s.get("deaths", 0)) + 1
	var cur_lives: int = int(s["lives"])
	if cur_lives > 1:
		s["lives"] = cur_lives - 1
		player_slot_changed.emit(player_index)
		return true

	# Out of lives -> enter KO + 10s Continue countdown.
	s["lives"] = 0
	s["is_ko"] = true
	s["continue_active"] = true
	s["continue_timer"] = CONTINUE_SECONDS
	player_slot_changed.emit(player_index)
	player_continue_started.emit(player_index)
	return false


func try_continue_player(player_index: int) -> bool:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return false
	var s: Dictionary = slots[player_index]
	if not bool(s["continue_active"]):
		return false
	if not spend_credit():
		return false
	s["lives"] = DEFAULT_LIVES
	s["is_ko"] = false
	s["continue_active"] = false
	s["continue_timer"] = 0.0
	player_slot_changed.emit(player_index)
	player_continued.emit(player_index)
	return true


func tick_continues(delta: float) -> void:
	if is_paused:
		return
	var expired_any: bool = false
	for i: int in range(MAX_PLAYERS):
		var s: Dictionary = slots[i]
		if not bool(s["continue_active"]):
			continue
		var prev_sec: int = ceili(float(s["continue_timer"]))
		s["continue_timer"] = maxf(0.0, float(s["continue_timer"]) - delta)
		var new_sec: int = ceili(float(s["continue_timer"]))
		if new_sec != prev_sec:
			player_slot_changed.emit(i)
		if float(s["continue_timer"]) <= 0.0:
			s["continue_active"] = false
			s["joined"] = false
			expired_any = true
			player_slot_changed.emit(i)
			player_continue_expired.emit(i)

	if expired_any and not has_living_or_continuing_players():
		all_players_game_over.emit()


func has_living_or_continuing_players() -> bool:
	for s: Dictionary in slots:
		if bool(s["continue_active"]) or bool(s["dropping_in"]):
			return true
		if bool(s["joined"]) and not bool(s["is_ko"]):
			return true
	return false


func get_active_joined_indices() -> Array[int]:
	var res: Array[int] = []
	for i: int in range(MAX_PLAYERS):
		if bool(slots[i]["joined"]):
			res.append(i)
	return res


func set_paused(paused: bool) -> void:
	if is_paused == paused:
		return
	is_paused = paused
	HitstopManager.set_manual_pause(paused)
	pause_state_changed.emit(paused)


func goto_title() -> void:
	set_paused(false)
	launched_from_menu = false
	_init_slots()
	session_gold = 0
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)


func goto_character_select() -> void:
	set_paused(false)
	begin_character_select()
	get_tree().change_scene_to_file(CHAR_SELECT_SCENE_PATH)


func goto_stage(stage_id: StringName = &"stage_1") -> Error:
	selected_stage_id = stage_id
	start_stage_run()
	return get_tree().change_scene_to_file(get_stage_scene_path(stage_id))


func set_bgm_volume(val: float) -> void:
	bgm_volume = clampf(val, 0.0, 1.0)
	apply_audio_volumes()
	save_audio_settings()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	apply_audio_volumes()
	save_audio_settings()


func get_bgm_bus_db(extra_offset_db: float = 0.0) -> float:
	if bgm_volume <= 0.005:
		return -80.0
	return BGM_BASE_DB + linear_to_db(bgm_volume) + extra_offset_db


func apply_audio_volumes() -> void:
	var bgm_idx: int = AudioServer.get_bus_index(&"BGM")
	if bgm_idx != -1:
		var bgm_muted: bool = bgm_volume <= 0.005
		AudioServer.set_bus_mute(bgm_idx, bgm_muted)
		if not bgm_muted:
			AudioServer.set_bus_volume_db(bgm_idx, get_bgm_bus_db(0.0))

	var sfx_muted: bool = sfx_volume <= 0.005
	var sfx_offset: float = 0.0 if sfx_muted else linear_to_db(sfx_volume)
	var bus_bases: Dictionary = {
		&"SFX": SFX_BASE_DB,
		&"Voice": VOICE_BASE_DB,
		&"Ambience": AMBIENCE_BASE_DB,
	}
	for bus_name: StringName in bus_bases.keys():
		var idx: int = AudioServer.get_bus_index(bus_name)
		if idx != -1:
			AudioServer.set_bus_mute(idx, sfx_muted)
			if not sfx_muted:
				AudioServer.set_bus_volume_db(idx, float(bus_bases[bus_name]) + sfx_offset)


func save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.save(AUDIO_SETTINGS_PATH)


func load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(AUDIO_SETTINGS_PATH) == OK:
		bgm_volume = clampf(float(cfg.get_value("audio", "bgm_volume", 1.0)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 1.0)), 0.0, 1.0)


func record_player_gold(player_index: int, amount: int) -> void:
	if amount <= 0 or player_index < 0 or player_index >= MAX_PLAYERS:
		return
	var s: Dictionary = slots[player_index]
	s["gold_earned"] = int(s.get("gold_earned", 0)) + amount


func get_player_deaths(player_index: int) -> int:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return 0
	return int(slots[player_index].get("deaths", 0))


func get_player_gold(player_index: int) -> int:
	if player_index < 0 or player_index >= MAX_PLAYERS:
		return 0
	return int(slots[player_index].get("gold_earned", 0))
