extends Node

## Headless verification suite for JJ (HeroStats, Lv.0-3 8-frame PixelLab sheets,
## HairTransplantOvercharge shader, Herbal Tea craving, damage scaling, and live combat).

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
	var stats: HeroStats = load("res://data/heroes/jj_stats.tres") as HeroStats
	_assert_true(stats != null, "jj_stats.tres failed to load")
	_assert_true(stats.hero_id == &"jj", "hero_id should be &'jj'")
	_assert_true(stats.craving_item_id == &"herbal_tea", "craving_item_id should be &'herbal_tea'")
	var expected_totals := [10, 12, 14, 18]
	for lvl in range(4):
		_assert_true(
			stats.get_total_points(lvl) == expected_totals[lvl],
			"Lv.%d total points expected %d, got %d" % [lvl, expected_totals[lvl], stats.get_total_points(lvl)]
		)
	_assert_true(stats.duo_pairings.size() == 4, "Expected 4 Duo pairings in jj_stats.tres")

	# 2. Verify greybox_stage instantiation with JJ
	var stage_scene: PackedScene = load("res://src/stages/greybox_stage.tscn") as PackedScene
	_assert_true(stage_scene != null, "greybox_stage.tscn failed to load")
	var stage: Node = stage_scene.instantiate()
	get_tree().root.add_child(stage)
	await get_tree().process_frame

	var actors_node: Node = stage.get_node("Actors")
	var jj: JjHero = actors_node.get_node_or_null("JjHero") as JjHero
	if jj == null:
		for child in actors_node.get_children():
			if child.is_in_group("players"):
				child.queue_free()
		var jj_scene: PackedScene = load("res://src/heroes/jj/jj.tscn") as PackedScene
		jj = jj_scene.instantiate() as JjHero
		jj.position = Vector2(444, 804)
		actors_node.add_child(jj)
		await get_tree().process_frame
	var grunt: GreyboxGrunt = stage.get_node("Actors/GreyboxGrunt") as GreyboxGrunt
	_assert_true(jj != null, "JjHero missing in greybox_stage")
	_assert_true(grunt != null, "GreyboxGrunt missing in greybox_stage")
	_assert_true(grunt.health.max_hp == 100, "Grunt baseline HP must be 100")
	_assert_true(jj.get_node_or_null("VisualPivot/HairTransplantOverlay") == null, "Floating HairTransplantOverlay must be removed from jj.tscn")
	_assert_true(not jj.use_procedural_weapon_smear, "JJ should use native PixelLab axe smears instead of procedural WeaponSmear")

	# 3. Verify Intro unlocks cleanly
	_assert_true(jj.state == JjHero.State.INTRO, "JJ should start in INTRO")
	for _i in range(50):
		jj._physics_process(1.0 / 60.0)
	_assert_true(jj.state == JjHero.State.IDLE, "JJ should exit INTRO to IDLE")

	# 4. Verify 3.0s Idle personality loop
	for _i in range(190):
		jj._physics_process(1.0 / 60.0)
	_assert_true(jj.anim_player.current_animation == "idle_personality", "Expected idle_personality after 3.0s idle")

	# 5. Verify Herbal Tea craving bonus (+20% base + 15% craving = +35% HP, +25% + 15% = +40% MP)
	var tea: ItemData = load("res://data/items/herbal_tea.tres") as ItemData
	_assert_true(tea != null, "herbal_tea.tres failed to load")
	jj.apply_armor_level(0)
	jj.health.take_damage(75)  # 50 / 125 HP
	jj.mana.reset()
	var collected: bool = jj.collect_item(tea)
	_assert_true(collected, "JJ should collect Herbal Tea when HP/MP < 100%")
	_assert_within_pct(jj.mana.current_mana, 40.0, 0.01, "Herbal Tea + Craving MP restore")
	_assert_true(jj.health.current_hp == 94, "Herbal Tea +35%% of 125 HP should restore +44 HP to 94, got %d" % jj.health.current_hp)
	_assert_true(jj.craving_emote.visible, "CravingEmote should show on Herbal Tea pickup")

	# 6. Verify all 48 tier sheets (lv0..lv3 x 12), 1728x192 size, scale/offset, crimson shader, and damage table
	var expected_table := {
		"hack": [18, 20, 22, 26],
		"pommel": [22, 25, 27, 32],
		"exec": [32, 36, 40, 48],
		"breaker": [44, 49, 54, 64],
		"dash": [26, 29, 32, 38],
		"dive": [24, 27, 30, 35],
		"upper": [22, 25, 27, 32],
		"shout": [38, 42, 46, 54],
		"rampage": [91, 99, 106, 122],
	}

	_assert_true(jj.portrait_texture != null and jj.portrait_texture.get_size() == Vector2(128, 128), "JJ portrait_texture should be 128x128")
	var expected_tier_folder := ["lv0", "lv1", "lv2", "lv3"]
	var tier_anims := [
		["idle", "idle.png"],
		["walk", "walk.png"],
		["attack_1", "attack_1.png"],
		["attack_2", "attack_2.png"],
		["attack_3", "attack_3.png"],
		["attack_hold_release", "attack_hold.png"],
		["special_35", "special_35.png"],
		["ultimate_solo", "ultimate_solo.png"],
		["jump_rise", "jump.png"],
		["hurt", "hurt.png"],
		["knockdown", "knockdown.png"],
		["victory", "victory.png"],
	]
	for lvl in range(4):
		jj.set_armor_level(lvl)
		var folder: String = expected_tier_folder[lvl]
		for pair: Array in tier_anims:
			var anim_n: String = pair[0]
			var file_n: String = pair[1]
			jj._play_anim(StringName(anim_n))
			var exp_path := "res://assets/sprites/heroes/jj/%s/%s" % [folder, file_n]
			_assert_true(
				jj.sprite.texture != null and jj.sprite.texture.resource_path == exp_path,
				"Lv.%d %s should use %s, got: %s" % [lvl, anim_n, exp_path, jj.sprite.texture.resource_path if jj.sprite.texture != null else "null"]
			)
			_assert_true(
				jj.sprite.texture != null and jj.sprite.texture.get_size() == Vector2(1728, 192),
				"Lv.%d %s sheet should be 1728x192" % [lvl, anim_n]
			)
			_assert_true(
				is_equal_approx(jj._base_sprite_scale.x, 1.42) and jj.sprite.offset == Vector2(-96, -192),
				"Lv.%d %s should lock unified 1.42x scale & (-96,-192) offset" % [lvl, anim_n]
			)
		if lvl == 3:
			_assert_true(
				jj.overcharge_aura.visible and is_equal_approx(float(jj._overcharge_material.get_shader_parameter("overcharge_amount")), 1.0),
				"Lv.3 Overcharge should activate overcharge_aura and crimson shader aura"
			)
		else:
			_assert_true(
				not jj.overcharge_aura.visible and is_equal_approx(float(jj._overcharge_material.get_shader_parameter("overcharge_amount")), 0.0),
				"Lv.%d should disable Overcharge aura" % lvl
			)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_nordic_hack, 0.111), expected_table["hack"][lvl], 0.05, "Lv.%d Nordic Hack" % lvl)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_pommel_smash, 0.111), expected_table["pommel"][lvl], 0.05, "Lv.%d Pommel Smash" % lvl)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_jarls_execution, 0.111), expected_table["exec"][lvl], 0.05, "Lv.%d Jarl's Execution" % lvl)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_schedule_breaker, 0.111), expected_table["breaker"][lvl], 0.05, "Lv.%d Schedule Breaker" % lvl)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_shoulder_cleave, 0.111), expected_table["dash"][lvl], 0.05, "Lv.%d Shoulder-Check Cleave" % lvl)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_diving_slam, 0.111), expected_table["dive"][lvl], 0.05, "Lv.%d Diving Axe Slam" % lvl)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_skyrim_uppercut, 0.111), expected_table["upper"][lvl], 0.05, "Lv.%d Skyrim Uppercut" % lvl)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_dragon_shout, 0.111), expected_table["shout"][lvl], 0.05, "Lv.%d Dragon Shout Whirlwind" % lvl)
		_assert_within_pct(jj.preview_scaled_damage(jj._atk_nordic_rampage, 0.085), expected_table["rampage"][lvl], 0.05, "Lv.%d Nordic Rage Rampage" % lvl)

	# 7. Verify live MeleeHitbox strike against 100 HP grunt at Lv. 0 (after 0.14s strike delay)
	jj.apply_armor_level(0)
	jj.set_facing(1.0)
	jj.global_position = Vector2(852.0, 800.0)
	grunt.global_position = Vector2(960.0, 800.0)
	grunt.aggro_enabled = false
	grunt.health.reset()
	await get_tree().physics_frame
	jj.perform_combo_step(0)
	for _i in range(12):
		jj._physics_process(1.0 / 60.0)
		await get_tree().physics_frame
	_assert_true(grunt.health.current_hp == 82, "Live Nordic Hack (18 dmg) should drop 100 HP grunt to 82 HP, got %d" % grunt.health.current_hp)
	jj._end_active_hitbox()
	jj.state = JjHero.State.IDLE

	# 8. Verify seamless hot-swap mid-attack preserves state, frame, and swaps to lv3 hair sheet
	jj.set_armor_level(0)
	jj.perform_combo_step(0)
	jj.sprite.frame = 4
	jj.set_armor_level(3)
	_assert_true(
		jj.state == JjHero.State.ATTACK and jj.sprite.frame == 4 and jj.sprite.texture.resource_path == "res://assets/sprites/heroes/jj/lv3/attack_1.png",
		"Hot-swap mid-attack to Lv.3 should preserve state/frame and switch to lv3/attack_1.png"
	)
	jj._end_active_hitbox()
	jj.state = JjHero.State.IDLE

	# 9. Verify Relic Lv.0 -> 3 and 22s Overcharge revert to Lv.2
	jj.apply_armor_level(0)
	jj.collect_relic()
	_assert_true(jj.armor_level == 1, "Relic 1 -> Lv.1")
	jj.collect_relic()
	_assert_true(jj.armor_level == 2, "Relic 2 -> Lv.2")
	jj.collect_relic()
	_assert_true(jj.armor_level == 3, "Relic 3 -> Lv.3 Overcharge")
	_assert_true(jj.overcharge_aura.visible, "Lv.3 Overcharge aura should be visible")
	jj._tick_overcharge(22.5)
	_assert_true(jj.armor_level == 2, "Overcharge should revert cleanly to Lv.2")
	_assert_true(not jj.overcharge_aura.visible, "Overcharge aura should hide on revert to Lv.2")
	_assert_true(jj.sprite.texture.resource_path.begins_with("res://assets/sprites/heroes/jj/lv2/"), "Revert to Lv.2 should switch back to lv2/ sheets")

	# 10. Verify 2.0s Special (35% MP) and 3.0s Ultimate (100% MP) cinematics + post-Ultimate cleanup
	_assert_true(is_equal_approx(jj.anim_player.get_animation("special_35").length, 2.0), "special_35 animation length should be 2.0s")
	_assert_true(is_equal_approx(jj.anim_player.get_animation("ultimate_solo").length, 3.0), "ultimate_solo animation length should be 3.0s")
	_assert_true(jj._cinematic_vfx != null and jj._cinematic_vfx._ensure_layer().layer == 6 and jj._cinematic_vfx._ensure_layer().follow_viewport_enabled, "JjCinematicVFX should use CanvasLayer layer=6 with follow_viewport_enabled=true")
	_assert_true(jj._time_stop_overlay != null and jj._time_stop_overlay.layer == 5, "TimeStopOverlay should be on layer=5")

	jj.apply_armor_level(0)
	jj.mana.add_mana_percent(1.0)
	_assert_true(jj.trigger_special(), "Dragon Shout Whirlwind should trigger at >=35% MP")
	_assert_true(jj.process_mode == Node.PROCESS_MODE_ALWAYS, "JJ should run in PROCESS_MODE_ALWAYS during Special")
	_assert_true(HitstopManager.global_freeze_timer >= 1.9, "Special should trigger 2.0s (120f) global freeze")
	jj.trigger_whirlwind_impact()
	_assert_true(jj.special_hitbox.active, "trigger_whirlwind_impact should activate SpecialHitbox")
	_assert_true(jj._cinematic_vfx._active_sprites.size() >= 2, "Special should spawn PixelLab whirlwind & rune ring VFX")
	jj._finish_cinematic()
	HitstopManager.clear_effects()
	_assert_true(jj.process_mode == Node.PROCESS_MODE_INHERIT and jj.state == JjHero.State.IDLE, "Special finish should restore PROCESS_MODE_INHERIT and IDLE")

	grunt.health.reset()
	grunt.state = GreyboxGrunt.State.CHASE
	jj.mana.add_mana_percent(1.0)
	_assert_true(jj.trigger_ultimate(), "Nordic Rage Rampage should trigger at 100% MP")
	_assert_true(HitstopManager.global_freeze_timer >= 2.9, "Ultimate should trigger 3.0s (180f) global freeze")
	_assert_true(jj._super_cutin != null and jj._super_cutin.is_playing, "Ultimate should trigger SuperCutIn")
	jj.trigger_rampage_flash()
	jj.trigger_sundial_rage_freeze()
	_assert_true(jj._time_stop_overlay.effect_strength > 0.0, "Ultimate should activate crimson rage screen tint")
	jj._execute_nordic_rampage_impact()
	_assert_true(grunt.health.current_hp == 9, "Lv.0 Nordic Rage Rampage (91 dmg) should drop 100 HP grunt to 9 HP, got %d" % grunt.health.current_hp)
	_assert_true(jj._cinematic_vfx._active_sprites.size() >= 4, "Ultimate should spawn full-screen PixelLab cyclone & pillar VFX")
	jj._finish_cinematic()
	HitstopManager.clear_effects()
	_assert_true(not grunt.is_frozen_in_time(), "Enemy must not stay frozen after Ultimate ends")
	_assert_true(int(grunt.get("_flash_frames")) == 0, "Enemy hit-flash must be cleared after Ultimate ends")
	_assert_true(jj._time_stop_overlay.effect_strength == 0.0, "TimeStopOverlay must clear after Ultimate ends")

	jj.play_victory()
	_assert_true(jj.state == JjHero.State.VICTORY and jj.anim_player.current_animation == "victory", "Victory pose should play")

	if _failures.is_empty():
		print("ALL JJ VERIFICATION CHECKS PASSED.")
		get_tree().quit(0)
	else:
		print("JJ VERIFICATION FAILED (%d errors):" % _failures.size())
		for f in _failures:
			print(" - " + f)
		get_tree().quit(1)
