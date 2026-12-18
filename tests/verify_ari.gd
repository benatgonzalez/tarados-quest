extends Node

## Headless verification suite for Ari (HeroStats, Lv.0 8-frame PixelLab sheets,
## Kalimotxo craving, 4-hit combo, Fan of Knives, damage scaling, and Rammstein Overcharge).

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
	var stats: HeroStats = load("res://data/heroes/ari_stats.tres") as HeroStats
	_assert_true(stats != null, "ari_stats.tres failed to load")
	_assert_true(stats.hero_id == &"ari", "hero_id should be &'ari'")
	_assert_true(stats.craving_item_id == &"kalimotxo", "craving_item_id should be &'kalimotxo'")
	_assert_true(stats.sprite_height_px == 365, "sprite_height_px should be 365")
	var expected_totals := [10, 12, 14, 18]
	for lvl in range(4):
		_assert_true(
			stats.get_total_points(lvl) == expected_totals[lvl],
			"Lv.%d total points expected %d, got %d" % [lvl, expected_totals[lvl], stats.get_total_points(lvl)]
		)
	_assert_true(stats.duo_pairings.size() == 4, "Expected 4 Duo pairings in ari_stats.tres")

	# 2. Verify greybox_stage instantiation with Ari as active hero
	var stage_scene: PackedScene = load("res://src/stages/greybox_stage.tscn") as PackedScene
	_assert_true(stage_scene != null, "greybox_stage.tscn failed to load")
	var stage: Node = stage_scene.instantiate()
	get_tree().root.add_child(stage)
	await get_tree().process_frame

	var actors_node: Node = stage.get_node("Actors")
	var ari: AriHero = actors_node.get_node_or_null("AriHero") as AriHero
	if ari == null:
		for child in actors_node.get_children():
			if child.is_in_group("players"):
				child.queue_free()
		var ari_scene: PackedScene = load("res://src/heroes/ari/ari.tscn") as PackedScene
		ari = ari_scene.instantiate() as AriHero
		ari.position = Vector2(444, 804)
		actors_node.add_child(ari)
		await get_tree().process_frame
	var grunt: GreyboxGrunt = stage.get_node("Actors/GreyboxGrunt") as GreyboxGrunt
	_assert_true(ari != null, "AriHero missing in greybox_stage")
	_assert_true(grunt != null, "GreyboxGrunt missing in greybox_stage")
	_assert_true(grunt.health.max_hp == 100, "Grunt baseline HP must be 100")
	_assert_true(not ari.use_procedural_weapon_smear, "Ari should use native PixelLab dagger smears")

	# 3. Verify Intro unlocks cleanly
	_assert_true(ari.state == AriHero.State.INTRO, "Ari should start in INTRO")
	for _i in range(40):
		ari._physics_process(1.0 / 60.0)
	_assert_true(ari.state == AriHero.State.IDLE, "Ari should exit INTRO to IDLE")

	# 4. Verify 3.0s Idle personality loop
	for _i in range(190):
		ari._physics_process(1.0 / 60.0)
	_assert_true(ari.anim_player.current_animation == "idle_personality", "Expected idle_personality after 3.0s idle")

	# 5. Verify Kalimotxo craving bonus (+35% base + 15% craving = +50% HP, +50% MP)
	var kalimotxo: ItemData = load("res://data/items/kalimotxo.tres") as ItemData
	_assert_true(kalimotxo != null, "kalimotxo.tres failed to load")
	ari.apply_armor_level(0)
	ari.health.take_damage(60)  # 35 / 95 HP
	ari.mana.reset()
	var collected: bool = ari.collect_item(kalimotxo)
	_assert_true(collected, "Ari should collect Kalimotxo when HP/MP < 100%")
	_assert_within_pct(ari.mana.current_mana, 50.0, 0.01, "Kalimotxo + Craving MP restore")
	_assert_true(ari.health.current_hp == 83, "Kalimotxo +50%% of 95 HP should restore +48 HP to 83, got %d" % ari.health.current_hp)
	_assert_true(ari.craving_emote.visible, "CravingEmote should show on Kalimotxo pickup")

	# 6. Verify portrait, all 13 lv0 sheets (1728x192), scale/offset, shaders, and damage table
	_assert_true(ari.portrait_texture != null and ari.portrait_texture.get_size() == Vector2(128, 128), "Ari portrait_texture should be 128x128")
	var expected_table := {
		"quick": [11, 13, 13, 15],
		"crosscut": [14, 16, 16, 19],
		"heel": [17, 19, 19, 23],
		"ripper": [22, 25, 25, 30],
		"fan": [24, 28, 28, 34],
		"slide": [20, 23, 23, 27],
		"dive": [18, 21, 21, 25],
		"somersault": [19, 22, 22, 26],
		"stray": [32, 34, 36, 42],
		"pyro": [80, 84, 89, 101],
	}

	var tier_anims := [
		["idle", "idle.png"],
		["walk", "walk.png"],
		["attack_1", "attack_1.png"],
		["attack_2", "attack_2.png"],
		["attack_3", "attack_3.png"],
		["attack_4", "attack_4.png"],
		["attack_hold_release", "attack_hold.png"],
		["special_35", "special_35.png"],
		["ultimate_solo", "ultimate_solo.png"],
		["jump_rise", "jump.png"],
		["hurt", "hurt.png"],
		["knockdown", "knockdown.png"],
		["victory", "victory.png"],
	]
	var expected_tier_folder := ["lv0", "lv1", "lv2", "lv3"]
	for lvl in range(4):
		ari.set_armor_level(lvl)
		var folder: String = expected_tier_folder[lvl]
		for pair: Array in tier_anims:
			var anim_n: String = pair[0]
			var file_n: String = pair[1]
			ari._play_anim(StringName(anim_n))
			var exp_path := "res://assets/sprites/heroes/ari/%s/%s" % [folder, file_n]
			_assert_true(
				ari.sprite.texture != null and ari.sprite.texture.resource_path == exp_path,
				"Lv.%d %s should use %s, got: %s" % [lvl, anim_n, exp_path, ari.sprite.texture.resource_path if ari.sprite.texture != null else "null"]
			)
			_assert_true(
				ari.sprite.texture != null and ari.sprite.texture.get_size() == Vector2(1728, 192),
				"Lv.%d %s sheet should be 1728x192" % [lvl, anim_n]
			)
			_assert_true(
				is_equal_approx(ari._base_sprite_scale.x, AriHero.SPRITE_BASE_SCALE.x) and ari.sprite.offset == Vector2(-96, -192),
				"Lv.%d %s should lock unified scale & (-96,-192) offset" % [lvl, anim_n]
			)
		if lvl == 3:
			_assert_true(
				ari.overcharge_aura.visible and is_equal_approx(float(ari._overcharge_material.get_shader_parameter("overcharge_amount")), 1.0),
				"Lv.3 Overcharge should activate overcharge_aura and Rammstein pyro rim"
			)
		else:
			_assert_true(
				not ari.overcharge_aura.visible and is_equal_approx(float(ari._overcharge_material.get_shader_parameter("overcharge_amount")), 0.0),
				"Lv.%d should disable Overcharge aura" % lvl
			)

		_assert_within_pct(ari.preview_scaled_damage(ari._atk_quick_slash, 0.165), expected_table["quick"][lvl], 0.05, "Lv.%d Quick Slash" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_twin_crosscut, 0.165), expected_table["crosscut"][lvl], 0.05, "Lv.%d Twin Cross-Cut" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_spinning_heel, 0.145), expected_table["heel"][lvl], 0.05, "Lv.%d Spinning Heel-Slash" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_ripper_finisher, 0.165), expected_table["ripper"][lvl], 0.05, "Lv.%d Ripper Finisher" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_fan_of_knives, 0.18), expected_table["fan"][lvl], 0.05, "Lv.%d Fan of Knives" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_slide_tackle, 0.165), expected_table["slide"][lvl], 0.05, "Lv.%d Slide-Tackle Slash" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_dive_kick, 0.165), expected_table["dive"][lvl], 0.05, "Lv.%d Dive-Kick Slash" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_somersault_arc, 0.165), expected_table["somersault"][lvl], 0.05, "Lv.%d Somersault Arc" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_stray_pack, 0.0), expected_table["stray"][lvl], 0.05, "Lv.%d Stray Pack Scatter" % lvl)
		_assert_within_pct(ari.preview_scaled_damage(ari._atk_pyro_concert, 0.0), expected_table["pyro"][lvl], 0.05, "Lv.%d Du Hast Pyro Concert" % lvl)

	# 7. Verify live 4-hit combo step 1 strike against 100 HP grunt at Lv. 0
	ari.apply_armor_level(0)
	ari.set_facing(1.0)
	ari.global_position = Vector2(852.0, 800.0)
	grunt.global_position = Vector2(960.0, 800.0)
	grunt.aggro_enabled = false
	grunt.health.reset()
	await get_tree().physics_frame
	ari.perform_combo_step(0)
	for _i in range(6):
		ari._physics_process(1.0 / 60.0)
		await get_tree().physics_frame
	_assert_true(grunt.health.current_hp == 89, "Live Quick Slash (11 dmg) should drop 100 HP grunt to 89 HP, got %d" % grunt.health.current_hp)
	ari._end_active_hitbox()
	ari.state = AriHero.State.IDLE

	# 8. Verify Fan of Knives spawns 3 projectile knives
	var before_count: int = ari.get_parent().get_child_count()
	ari.perform_hold_attack()
	var after_count: int = ari.get_parent().get_child_count()
	_assert_true(after_count - before_count == 3, "Fan of Knives should spawn 3 ThrowingKnifeProjectile nodes, spawned %d" % (after_count - before_count))
	ari.state = AriHero.State.IDLE

	# 9. Verify hot-swap mid-attack & Relic Lv.0 -> 3 + 22s Overcharge revert to Lv.2
	ari.set_armor_level(0)
	ari.perform_combo_step(0)
	ari.sprite.frame = 4
	ari.set_armor_level(3)
	_assert_true(
		ari.state == AriHero.State.ATTACK and ari.sprite.frame == 4 and ari.sprite.texture.resource_path == "res://assets/sprites/heroes/ari/lv3/attack_1.png",
		"Hot-swap mid-attack to Lv.3 should preserve state/frame and switch to lv3/attack_1.png"
	)
	ari._end_active_hitbox()
	ari.state = AriHero.State.IDLE

	ari.apply_armor_level(0)
	ari.collect_relic()
	_assert_true(ari.armor_level == 1, "Relic 1 -> Lv.1")
	ari.collect_relic()
	_assert_true(ari.armor_level == 2, "Relic 2 -> Lv.2")
	ari.collect_relic()
	_assert_true(ari.armor_level == 3, "Relic 3 -> Lv.3 Overcharge")
	_assert_true(ari.overcharge_aura.visible, "Lv.3 Overcharge aura should be visible")
	ari._tick_overcharge(22.5)
	_assert_true(ari.armor_level == 2, "Overcharge should revert cleanly to Lv.2")
	_assert_true(not ari.overcharge_aura.visible, "Overcharge aura should hide on revert to Lv.2")
	_assert_true(ari.sprite.texture.resource_path.begins_with("res://assets/sprites/heroes/ari/lv2/"), "Revert to Lv.2 should switch back to lv2/ sheets")

	# 10. Verify Special (35% MP) and Ultimate (100% MP)
	ari.apply_armor_level(0)
	ari.mana.add_mana_percent(1.0)
	_assert_true(ari.trigger_special(), "Stray Pack Scatter should trigger at >=35% MP")
	ari.trigger_stray_pack_impact()
	_assert_true(ari.special_hitbox.active, "trigger_stray_pack_impact should activate SpecialHitbox")
	ari._end_active_hitbox()
	ari.state = AriHero.State.IDLE

	grunt.health.reset()
	grunt.state = GreyboxGrunt.State.CHASE
	ari.mana.add_mana_percent(1.0)
	_assert_true(ari.trigger_ultimate(), "Du Hast Pyro Concert should trigger at 100% MP")
	ari.trigger_pyro_concert_flash()
	HitstopManager.global_freeze_timer = 0.0
	get_tree().paused = false
	ari._execute_pyro_concert_impact()
	_assert_true(grunt.health.current_hp <= 20, "Lv.0 Du Hast Pyro Concert (80 dmg) should hit 100 HP grunt, hp=%d" % grunt.health.current_hp)
	_assert_true(ari._cinematic_active and ari.process_mode == Node.PROCESS_MODE_ALWAYS, "Ultimate cinematic should run PROCESS_MODE_ALWAYS")
	_assert_true(is_equal_approx(HitstopManager.global_freeze_timer, 0.0) or HitstopManager.global_freeze_timer <= 3.0, "Ultimate freeze <= 3.0s")
	grunt.hitstop_timer = 5.0
	grunt.freeze_in_time(5.0) if grunt.has_method("freeze_in_time") else null
	grunt.trigger_hit_flash()
	ari._finish_cinematic()
	_assert_true(not ari._cinematic_active and ari.process_mode == Node.PROCESS_MODE_INHERIT, "Cinematic should end cleanly")
	_assert_true(is_zero_approx(grunt.hitstop_timer), "Enemy hitstop must be cleared after Ultimate")
	_assert_true(int(grunt.get("_flash_frames")) == 0, "Enemy hit-flash must be cleared after Ultimate")
	_assert_true(ari.get_node_or_null("AriCinematicVFX") != null or ari._cinematic_vfx != null, "AriCinematicVFX should exist")

	ari.play_victory()
	_assert_true(ari.state == AriHero.State.VICTORY and ari.anim_player.current_animation == "victory", "Victory pose should play")

	if _failures.is_empty():
		print("ALL ARI VERIFICATION CHECKS PASSED.")
		get_tree().quit(0)
	else:
		print("ARI VERIFICATION FAILED (%d errors):" % _failures.size())
		for f in _failures:
			print(" - " + f)
		get_tree().quit(1)
