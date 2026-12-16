extends Node

## Headless verification suite for Ñat (HeroStats, Lv.0-3 moveset scaling,
## 0-Mana fallbacks, Coffee craving, Time-Stop + 50% Party Heal, and personality loops).

var _failures: Array[String] = []


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _assert_within_pct(actual: float, expected: float, pct: float, label: String) -> void:
	var tol: float = absf(expected) * pct
	if absf(actual - expected) > tol:
		var msg := "%s: got %.2f, expected %.2f (±%.0f%%)" % [label, actual, expected, pct * 100.0]
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _ready() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	# 1. Verify HeroStats resource
	var stats: HeroStats = load("res://data/heroes/nat_stats.tres") as HeroStats
	_assert_true(stats != null, "nat_stats.tres failed to load")
	_assert_true(stats.hero_id == &"nat", "hero_id should be &'nat'")
	_assert_true(stats.craving_item_id == &"coffee", "craving_item_id should be &'coffee'")
	var expected_totals := [10, 12, 14, 18]
	for lvl in range(4):
		_assert_true(
			stats.get_total_points(lvl) == expected_totals[lvl],
			"Lv.%d total points expected %d, got %d" % [lvl, expected_totals[lvl], stats.get_total_points(lvl)]
		)
	_assert_true(stats.duo_pairings.size() == 4, "Expected 4 Duo pairings in nat_stats.tres")

	# 2. Verify scene instantiation (greybox_stage, nat_playground, nat.tscn)
	var greybox_stage_scene: PackedScene = load("res://src/stages/greybox_stage.tscn") as PackedScene
	_assert_true(greybox_stage_scene != null, "greybox_stage.tscn failed to load")
	var greybox_stage: Node = greybox_stage_scene.instantiate()
	_assert_true(greybox_stage != null, "greybox_stage.tscn failed to instantiate")
	greybox_stage.free()

	var playground_scene: PackedScene = load("res://src/stages/nat_playground.tscn") as PackedScene
	_assert_true(playground_scene != null, "nat_playground.tscn failed to load")
	var playground: Node = playground_scene.instantiate()
	get_tree().root.add_child(playground)
	await get_tree().process_frame

	var nat: NatHero = playground.get_node("Actors/NatHero") as NatHero
	var grunt: GreyboxGrunt = playground.get_node("Actors/GreyboxGrunt") as GreyboxGrunt
	_assert_true(nat != null, "NatHero missing in nat_playground")
	_assert_true(grunt != null, "GreyboxGrunt missing in nat_playground")
	_assert_true(grunt.health.max_hp == 100, "Grunt baseline HP must be 100")

	# 3. Verify Intro unlocks cleanly
	_assert_true(nat.state == NatHero.State.INTRO, "Nat should start in INTRO")
	for _i in range(50):
		nat._physics_process(1.0 / 60.0)
	_assert_true(nat.state == NatHero.State.IDLE, "Nat should exit INTRO to IDLE")

	# 4. Verify 3.0s Idle personality loop
	for _i in range(190):
		nat._physics_process(1.0 / 60.0)
	_assert_true(nat.anim_player.current_animation == "idle_personality", "Expected idle_personality after 3.0s idle")

	# 5. Verify Coffee craving bonus (+40% base + 15% craving = +55% MP)
	var coffee: ItemData = load("res://data/items/coffee.tres") as ItemData
	_assert_true(coffee != null, "coffee.tres failed to load")
	nat.mana.reset()
	var collected: bool = nat.collect_item(coffee)
	_assert_true(collected, "Nat should collect coffee when MP < 100%")
	_assert_within_pct(nat.mana.current_mana, 55.0, 0.01, "Coffee + Craving MP restore")
	_assert_true(nat.craving_emote.visible, "CravingEmote should show on Coffee pickup")

	# 6. Verify 0-Mana fallbacks (attack_3, Hold Attack, Jump + Attack)
	nat.mana.reset()
	nat.perform_combo_step(2)
	_assert_true(nat.last_attack_used_fallback, "attack_3 at 0 MP should use Heavy Staff Whack fallback")
	_assert_true(nat.anim_player.current_animation == "attack_3_fallback", "Expected attack_3_fallback anim")
	nat.state = NatHero.State.IDLE
	nat._end_active_hitbox()

	nat.perform_hold_attack()
	_assert_true(nat.last_attack_used_fallback, "Hold Attack at 0 MP should use Staff Thrust fallback")
	_assert_true(nat.anim_player.current_animation == "attack_hold_fallback", "Expected attack_hold_fallback anim")
	nat.state = NatHero.State.IDLE
	nat._end_active_hitbox()

	nat.perform_anti_air_attack()
	_assert_true(nat.last_attack_used_fallback, "Jump+Attack at 0 MP should use Staff Upper fallback")
	_assert_true(nat.anim_player.current_animation == "attack_anti_air_fallback", "Expected attack_anti_air_fallback anim")
	nat.z_height = 0.0
	nat.z_velocity = 0.0
	nat.state = NatHero.State.IDLE
	nat._end_active_hitbox()

	# 7. Verify Lv. 0 -> Lv. 3 Relic progression + Overcharge revert + full move damage table (±5%)
	var expected_table := {
		"poke": [12, 14, 14, 16],
		"sweep": [15, 17, 17, 20],
		"pulse": [30, 33, 36, 42],
		"beam": [38, 42, 46, 54],
		"dash": [18, 21, 21, 24],
		"air": [16, 19, 19, 22],
		"upper": [20, 22, 24, 28],
		"nova": [34, 37, 40, 47],
		"ult": [110, 118, 126, 142],
	}
	var expected_sheets := [
		"res://assets/sprites/heroes/nat/nat_lv0_sheet.png",
		"res://assets/sprites/heroes/nat/nat_lv1_sheet.png",
		"res://assets/sprites/heroes/nat/nat_lv2_sheet.png",
		"res://assets/sprites/heroes/nat/nat_lv3_sheet.png",
	]

	_assert_true(nat.portrait_texture != null and nat.portrait_texture.get_size() == Vector2(128, 128), "Nat portrait_texture should be 128x128")
	nat._play_anim(&"idle")
	_assert_true(
		nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/nat_lv0_idle.png",
		"Lv.0 idle should use Strip 1 nat_lv0_idle.png, got: %s" % nat.sprite.texture.resource_path
	)
	nat._play_anim(&"walk")
	_assert_true(
		nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/nat_lv0_walk.png",
		"Lv.0 walk should use Strip 1 nat_lv0_walk.png, got: %s" % nat.sprite.texture.resource_path
	)
	nat._play_anim(&"attack_1")
	_assert_true(
		nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/nat_lv0_combo.png",
		"Lv.0 attack_1 should use Strip 2 nat_lv0_combo.png, got: %s" % nat.sprite.texture.resource_path
	)
	nat._play_anim(&"attack_3")
	_assert_true(
		nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/nat_lv0_magic.png",
		"Lv.0 attack_3 should use nat_lv0_magic.png, got: %s" % nat.sprite.texture.resource_path
	)
	nat._play_anim(&"special_35")
	_assert_true(
		nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/lv0/special_35.png",
		"Lv.0 special_35 should use lv0/special_35.png, got: %s" % nat.sprite.texture.resource_path
	)
	nat._play_anim(&"attack_hold_release")
	_assert_true(
		nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/nat_lv0_beam.png",
		"Lv.0 attack_hold_release should use nat_lv0_beam.png, got: %s" % nat.sprite.texture.resource_path
	)
	nat._play_anim(&"ultimate_solo")
	_assert_true(
		nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/nat_lv0_timestop.png",
		"Lv.0 ultimate_solo should use nat_lv0_timestop.png, got: %s" % nat.sprite.texture.resource_path
	)
	nat._play_anim(&"jump_rise")
	_assert_true(
		nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/nat_lv0_utility.png",
		"Lv.0 jump_rise should use Strip 4 nat_lv0_utility.png, got: %s" % nat.sprite.texture.resource_path
	)

	for lvl in range(4):
		nat.set_armor_level(lvl)
		nat._play_anim(&"idle")
		if lvl == 0:
			_assert_true(
				nat.sprite.texture.resource_path.begins_with("res://assets/sprites/heroes/nat/nat_lv0_"),
				"Lv.0 idle should use 1080p strip, got: %s" % nat.sprite.texture.resource_path
			)
		elif lvl == 1:
			_assert_true(
				nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/lv1/idle.png",
				"Lv.1 idle should use PixelLab lv1/idle.png, got: %s" % nat.sprite.texture.resource_path
			)
			nat._play_anim(&"walk")
			_assert_true(
				nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/lv1/walk.png",
				"Lv.1 walk should use PixelLab lv1/walk.png, got: %s" % nat.sprite.texture.resource_path
			)
		else:
			_assert_true(
				nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/lv2/idle.png",
				"Lv.%d idle should use PixelLab lv2/idle.png, got: %s" % [lvl, nat.sprite.texture.resource_path]
			)
			nat._play_anim(&"walk")
			_assert_true(
				nat.sprite.texture.resource_path == "res://assets/sprites/heroes/nat/lv2/walk.png",
				"Lv.%d walk should use PixelLab lv2/walk.png, got: %s" % [lvl, nat.sprite.texture.resource_path]
			)
		if lvl == 3:
			_assert_true(
				nat.overcharge_aura.visible and is_equal_approx(float(nat._overcharge_material.get_shader_parameter("overcharge_amount")), 1.0),
				"Lv.3 Overcharge should activate overcharge_aura and shader aura"
			)
		else:
			_assert_true(
				not nat.overcharge_aura.visible and is_equal_approx(float(nat._overcharge_material.get_shader_parameter("overcharge_amount")), 0.0),
				"Lv.%d should disable Overcharge aura" % lvl
			)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_poke, false, 0.165), expected_table["poke"][lvl], 0.05, "Lv.%d Staff Poke" % lvl)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_sweep, false, 0.165), expected_table["sweep"][lvl], 0.05, "Lv.%d Golden Sweep" % lvl)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_pulse, true, 0.10), expected_table["pulse"][lvl], 0.05, "Lv.%d Triforce Pulse" % lvl)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_light_beam, true, 0.10), expected_table["beam"][lvl], 0.05, "Lv.%d Sacred Light Beam" % lvl)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_dash_thrust, false, 0.165), expected_table["dash"][lvl], 0.05, "Lv.%d Espresso Dash-Thrust" % lvl)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_aerial_arc, false, 0.165), expected_table["air"][lvl], 0.05, "Lv.%d Aerial Staff Arc" % lvl)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_rising_upper, true, 0.10), expected_table["upper"][lvl], 0.05, "Lv.%d Rising Triforce Upper" % lvl)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_sanctuary_nova, true, 0.10), expected_table["nova"][lvl], 0.05, "Lv.%d Sanctuary Nova" % lvl)
		_assert_within_pct(nat.preview_scaled_damage(nat._atk_fashionably_late, true, 0.073), expected_table["ult"][lvl], 0.05, "Lv.%d Fashionably Late" % lvl)

	# Verify 1080p 4x physics & combat scaling constants
	var default_atk: AttackData = AttackData.new()
	_assert_true(is_equal_approx(default_atk.z_tolerance, 56.0), "AttackData default z_tolerance should be 56.0, got %.1f" % default_atk.z_tolerance)
	_assert_true(is_equal_approx(nat.jump_velocity, 1000.0), "FighterBase jump_velocity should be 1000.0, got %.1f" % nat.jump_velocity)
	_assert_true(is_equal_approx(nat.gravity, 2880.0), "FighterBase gravity should be 2880.0, got %.1f" % nat.gravity)

	# Verify live MeleeHitbox strike against 100 HP grunt at Lv. 0
	nat.apply_armor_level(0)
	nat.set_facing(1.0)
	nat.global_position = Vector2(852.0, 800.0)
	grunt.global_position = Vector2(960.0, 800.0)
	grunt.aggro_enabled = false
	grunt.health.reset()
	await get_tree().physics_frame
	await get_tree().physics_frame
	nat.perform_combo_step(0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_assert_true(grunt.health.current_hp == 88, "Live Staff Poke should drop 100 HP grunt to 88 HP, got %d" % grunt.health.current_hp)
	nat._end_active_hitbox()
	nat.state = NatHero.State.IDLE

	# Verify seamless hot-swap mid-attack preserves frame/hitbox without interrupting state
	nat.set_armor_level(0)
	nat.perform_combo_step(0)
	nat.sprite.frame = 2
	nat.set_armor_level(2)
	_assert_true(nat.state == NatHero.State.ATTACK and nat.sprite.frame == 2, "Hot-swap mid-attack should preserve state and frame")
	nat._end_active_hitbox()
	nat.state = NatHero.State.IDLE

	# 8. Verify Relic Lv. 0 -> 3 and 22s Overcharge revert to Lv. 2
	nat.apply_armor_level(0)
	nat.collect_relic()
	_assert_true(nat.armor_level == 1, "Relic 1 -> Lv.1")
	nat.collect_relic()
	_assert_true(nat.armor_level == 2, "Relic 2 -> Lv.2")
	nat.collect_relic()
	_assert_true(nat.armor_level == 3, "Relic 3 -> Lv.3 Overcharge")
	_assert_true(nat.overcharge_aura.visible, "Lv.3 Overcharge aura should be visible")
	nat._tick_overcharge(22.5)
	_assert_true(nat.armor_level == 2, "Overcharge should revert cleanly to Lv.2")
	_assert_true(not nat.overcharge_aura.visible, "Overcharge aura should hide on revert to Lv.2")

	# 9. Verify Duo Call-Out rune circle & Victory loop
	nat.start_duo_callout()
	_assert_true(nat.state == NatHero.State.DUO_CALLOUT and nat.duo_rune_circle.visible, "Duo Call-Out should show rune circle")
	nat.end_duo_callout()
	_assert_true(not nat.duo_rune_circle.visible, "End Duo Call-Out should hide rune circle")

	# 10. Verify Sanctuary Nova impact + Fashionably Late (Super-Flash + Time-Stop + 110 dmg + 50% Party Heal)
	nat.apply_armor_level(0)
	nat.mana.add_mana_percent(1.0)
	_assert_true(nat.trigger_special(), "Sanctuary Nova should trigger with sufficient Mana")
	nat.trigger_sanctuary_nova_impact()
	_assert_true(nat.special_hitbox.active, "trigger_sanctuary_nova_impact should activate SpecialHitbox")
	nat._end_active_hitbox()
	nat.state = NatHero.State.IDLE

	var ally_scene: PackedScene = load("res://src/heroes/greybox_hero.tscn") as PackedScene
	var ally: GreyboxHero = ally_scene.instantiate() as GreyboxHero
	playground.get_node("Actors").add_child(ally)
	await get_tree().process_frame
	ally.health.take_damage(60)  # 40 / 100 HP
	nat.health.take_damage(55)   # 55 / 110 HP
	grunt.health.reset()
	grunt.state = GreyboxGrunt.State.CHASE
	nat.apply_armor_level(0)
	nat.mana.add_mana_percent(1.0)
	var ult_ok: bool = nat.trigger_ultimate()
	_assert_true(ult_ok, "Fashionably Late should trigger at 100% Mana")
	nat.trigger_super_flash()
	_assert_true(nat._time_stop_overlay != null and nat._time_stop_overlay.flash_strength > 0.0, "Super-flash should activate screen flash")
	nat.trigger_time_stop_snap()
	_assert_true(grunt.is_frozen_in_time(), "Fashionably Late snap should freeze enemies in time")
	_assert_true(nat._time_stop_overlay != null and nat._time_stop_overlay.effect_strength > 0.0, "Time-stop snap should activate desaturated screen shader")
	HitstopManager.global_freeze_timer = 0.0
	get_tree().paused = false
	nat._execute_time_stop_shatter()
	nat._time_stop_overlay.clear_effects()
	_assert_true(grunt.health.is_dead(), "Lv.0 Fashionably Late (110 dmg) should clear 100 HP grunt")
	_assert_true(ally.health.current_hp == 90, "Ally at 40/100 should heal +50%% to 90, got %d" % ally.health.current_hp)
	_assert_true(nat.health.current_hp == 110, "Nat at 55/110 should heal +50%% to 110, got %d" % nat.health.current_hp)

	nat.play_victory()
	_assert_true(nat.state == NatHero.State.VICTORY and nat.anim_player.current_animation == "victory", "Victory pose should play")

	# 11. Verify CastPoint and additive VFX scenes (TriforcePulse & SacredLightBeam)
	_assert_true(nat.cast_point != null, "Nat should have CastPoint Marker2D")
	nat.set_facing(-1.0)
	_assert_true(nat.cast_point.global_position.x < nat.global_position.x, "CastPoint should flip left when facing -1")
	nat.set_facing(1.0)
	var pulse_vfx: Node2D = nat.spawn_triforce_pulse_vfx()
	_assert_true(pulse_vfx != null and pulse_vfx.get_node_or_null("Hitbox") != null, "TriforcePulseVFX should spawn with Hitbox")
	if pulse_vfx != null:
		pulse_vfx.queue_free()
	var beam_vfx: Node2D = nat.spawn_sacred_light_beam_vfx()
	_assert_true(beam_vfx != null and beam_vfx.get_node_or_null("Hitbox") != null, "SacredLightBeamVFX should spawn with Hitbox")
	if beam_vfx != null:
		beam_vfx.queue_free()

	if _failures.is_empty():
		print("ALL NAT VERIFICATION CHECKS PASSED.")
		get_tree().quit(0)
	else:
		print("NAT VERIFICATION FAILED (%d errors):" % _failures.size())
		for f in _failures:
			print(" - " + f)
		get_tree().quit(1)
