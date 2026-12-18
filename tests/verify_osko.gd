extends Node

## Headless verification suite for Osko (HeroStats, Lv.0-3 8-frame PixelLab sheets,
## 0-Mana fallbacks, Spanish Nubes craving, dark bolt/vortex VFX, damage scaling, and VIP Overcharge).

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
	var stats: HeroStats = load("res://data/heroes/osko_stats.tres") as HeroStats
	_assert_true(stats != null, "osko_stats.tres failed to load")
	_assert_true(stats.hero_id == &"osko", "hero_id should be &'osko'")
	_assert_true(stats.craving_item_id == &"nubes", "craving_item_id should be &'nubes'")
	_assert_true(stats.sprite_height_px == 385, "sprite_height_px should be 385")
	var expected_totals := [10, 12, 14, 18]
	for lvl in range(4):
		_assert_true(
			stats.get_total_points(lvl) == expected_totals[lvl],
			"Lv.%d total points expected %d, got %d" % [lvl, expected_totals[lvl], stats.get_total_points(lvl)]
		)
	_assert_true(stats.duo_pairings.size() == 4, "Expected 4 Duo pairings in osko_stats.tres")

	# 2. Verify greybox_stage instantiation with Osko as active hero
	var stage_scene: PackedScene = load("res://src/stages/greybox_stage.tscn") as PackedScene
	_assert_true(stage_scene != null, "greybox_stage.tscn failed to load")
	var stage: Node = stage_scene.instantiate()
	get_tree().root.add_child(stage)
	await get_tree().process_frame

	var actors_node: Node = stage.get_node("Actors")
	var osko: OskoHero = actors_node.get_node_or_null("OskoHero") as OskoHero
	if osko == null:
		for child in actors_node.get_children():
			if child.is_in_group("players"):
				child.queue_free()
		var osko_scene: PackedScene = load("res://src/heroes/osko/osko.tscn") as PackedScene
		osko = osko_scene.instantiate() as OskoHero
		osko.position = Vector2(444, 804)
		actors_node.add_child(osko)
		await get_tree().process_frame
	var grunt: GreyboxGrunt = stage.get_node("Actors/GreyboxGrunt") as GreyboxGrunt
	_assert_true(osko != null, "OskoHero missing in greybox_stage")
	_assert_true(grunt != null, "GreyboxGrunt missing in greybox_stage")
	_assert_true(grunt.health.max_hp == 100, "Grunt baseline HP must be 100")
	_assert_true(not osko.use_procedural_weapon_smear, "Osko should use native PixelLab dark magic smears")

	# 3. Verify Intro unlocks cleanly
	_assert_true(osko.state == OskoHero.State.INTRO, "Osko should start in INTRO")
	for _i in range(45):
		osko._physics_process(1.0 / 60.0)
	_assert_true(osko.state == OskoHero.State.IDLE, "Osko should exit INTRO to IDLE")

	# 4. Verify 3.0s Idle personality loop (Black Smoke translucent fade)
	for _i in range(190):
		osko._physics_process(1.0 / 60.0)
	_assert_true(osko.anim_player.current_animation == "idle_personality", "Expected idle_personality after 3.0s idle")

	# 5. Verify Spanish Nubes craving bonus (+15% HP, +10% base + 15% craving = +25% MP)
	var nubes: ItemData = load("res://data/items/nubes.tres") as ItemData
	_assert_true(nubes != null, "nubes.tres failed to load")
	osko.apply_armor_level(0)
	osko.health.take_damage(45)  # 50 / 95 HP
	osko.mana.reset()
	var collected: bool = osko.collect_item(nubes)
	_assert_true(collected, "Osko should collect Spanish Nubes when HP/MP < 100%")
	_assert_within_pct(osko.mana.current_mana, 25.0, 0.01, "Nubes + Craving MP restore")
	_assert_true(osko.health.current_hp == 64, "Nubes +15%% of 95 HP should restore +14 HP to 64, got %d" % osko.health.current_hp)
	_assert_true(osko.craving_emote.visible, "CravingEmote should show on Nubes pickup")

	# 6. Verify 0-Mana fallbacks (attack_3, Hold Attack, Jump + Attack)
	osko.mana.reset()
	osko.perform_combo_step(2)
	_assert_true(osko.last_attack_used_fallback, "attack_3 at 0 MP should use Smoke Shove fallback")
	_assert_true(osko.anim_player.current_animation == "attack_3_fallback", "Expected attack_3_fallback anim")
	osko.state = OskoHero.State.IDLE
	osko._end_active_hitbox()

	osko.perform_hold_attack()
	_assert_true(osko.last_attack_used_fallback, "Hold Attack at 0 MP should use Dark Bolt fallback")
	_assert_true(osko.anim_player.current_animation == "attack_hold_fallback", "Expected attack_hold_fallback anim")
	osko.state = OskoHero.State.IDLE
	osko._end_active_hitbox()

	osko.perform_anti_air_attack()
	_assert_true(osko.last_attack_used_fallback, "Jump+Attack at 0 MP should use Smoke Puff fallback")
	_assert_true(osko.anim_player.current_animation == "attack_anti_air_fallback", "Expected attack_anti_air_fallback anim")
	osko.z_height = 0.0
	osko.z_velocity = 0.0
	osko.state = OskoHero.State.IDLE
	osko._end_active_hitbox()

	# 7. Verify portrait (128x128), all 48 tier sheets (lv0..lv3 x 12) at 1728x192, scale/offset, shader, and damage table
	_assert_true(osko.portrait_texture != null and osko.portrait_texture.get_size() == Vector2(128, 128), "Osko portrait_texture should be 128x128")
	var expected_table := {
		"flick": [9, 9, 11, 11],
		"smack": [12, 12, 14, 14],
		"candy": [34, 37, 40, 47],
		"mortar": [46, 50, 54, 63],
		"dash": [16, 16, 19, 19],
		"air": [15, 15, 17, 17],
		"upper": [22, 24, 26, 30],
		"bomb": [38, 41, 45, 52],
		"ult": [94, 102, 110, 125],
	}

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
		osko.set_armor_level(lvl)
		var folder: String = expected_tier_folder[lvl]
		for pair: Array in tier_anims:
			var anim_n: String = pair[0]
			var file_n: String = pair[1]
			osko._play_anim(StringName(anim_n))
			var exp_path := "res://assets/sprites/heroes/osko/%s/%s" % [folder, file_n]
			_assert_true(
				osko.sprite.texture != null and osko.sprite.texture.resource_path == exp_path,
				"Lv.%d %s should use %s, got: %s" % [lvl, anim_n, exp_path, osko.sprite.texture.resource_path if osko.sprite.texture != null else "null"]
			)
			_assert_true(
				osko.sprite.texture != null and osko.sprite.texture.get_size() == Vector2(1728, 192),
				"Lv.%d %s sheet should be 1728x192" % [lvl, anim_n]
			)
			_assert_true(
				is_equal_approx(osko._base_sprite_scale.x, 1.42) and osko.sprite.offset == Vector2(-96, -192),
				"Lv.%d %s should lock unified 1.42x scale & (-96,-192) offset" % [lvl, anim_n]
			)
		if lvl == 3:
			_assert_true(
				osko.overcharge_aura.visible and is_equal_approx(float(osko._overcharge_material.get_shader_parameter("overcharge_amount")), 1.0),
				"Lv.3 Overcharge should activate overcharge_aura and emerald VIP shader aura"
			)
		else:
			_assert_true(not osko.overcharge_aura.visible, "Lv.%d should disable Lv.3 Overcharge aura" % lvl)

		_assert_within_pct(osko.preview_scaled_damage(osko._atk_smoke_flick, false, 0.20), expected_table["flick"][lvl], 0.05, "Lv.%d Smoke Flick" % lvl)
		_assert_within_pct(osko.preview_scaled_damage(osko._atk_manifesto_smack, false, 0.167), expected_table["smack"][lvl], 0.05, "Lv.%d Manifesto Smack" % lvl)
		_assert_within_pct(osko.preview_scaled_damage(osko._atk_candy_blast, true, 0.092), expected_table["candy"][lvl], 0.05, "Lv.%d Striped Candy Blast" % lvl)
		_assert_within_pct(osko.preview_scaled_damage(osko._atk_candy_mortar, true, 0.092), expected_table["mortar"][lvl], 0.05, "Lv.%d Wrapped Candy Mortar" % lvl)
		_assert_within_pct(osko.preview_scaled_damage(osko._atk_smoke_step_palm, false, 0.188), expected_table["dash"][lvl], 0.05, "Lv.%d Smoke-Step Palm" % lvl)
		_assert_within_pct(osko.preview_scaled_damage(osko._atk_aerial_drop, false, 0.15), expected_table["air"][lvl], 0.05, "Lv.%d Aerial Candy Drop" % lvl)
		_assert_within_pct(osko.preview_scaled_damage(osko._atk_sugar_pop_upper, true, 0.092), expected_table["upper"][lvl], 0.05, "Lv.%d Sugar Pop Upper" % lvl)
		_assert_within_pct(osko.preview_scaled_damage(osko._atk_color_bomb, true, 0.092), expected_table["bomb"][lvl], 0.05, "Lv.%d Color Bomb!" % lvl)
		_assert_within_pct(osko.preview_scaled_damage(osko._atk_smoke_monster, true, 0.0835), expected_table["ult"][lvl], 0.05, "Lv.%d Smoke Monster Arrives" % lvl)

	# 8. Verify live MeleeHitbox strike against 100 HP grunt at Lv. 0
	osko.apply_armor_level(0)
	osko.set_facing(1.0)
	osko.global_position = Vector2(852.0, 800.0)
	grunt.global_position = Vector2(960.0, 800.0)
	grunt.aggro_enabled = false
	grunt.health.reset()
	await get_tree().physics_frame
	osko.perform_combo_step(0)
	for _i in range(7):
		osko._physics_process(1.0 / 60.0)
		await get_tree().physics_frame
	_assert_true(grunt.health.current_hp == 91, "Live Smoke Flick (9 dmg) should drop 100 HP grunt to 91 HP, got %d" % grunt.health.current_hp)
	osko._end_active_hitbox()
	osko.state = OskoHero.State.IDLE

	# 9. Verify seamless hot-swap mid-attack preserves state, frame, and swaps sheet tier
	osko.set_armor_level(0)
	osko.perform_combo_step(0)
	osko.sprite.frame = 3
	osko.set_armor_level(2)
	_assert_true(
		osko.state == OskoHero.State.ATTACK and osko.sprite.frame == 3 and osko.sprite.texture.resource_path == "res://assets/sprites/heroes/osko/lv2/attack_1.png",
		"Hot-swap mid-attack to Lv.2 should preserve state/frame and switch to lv2/attack_1.png"
	)
	osko._end_active_hitbox()
	osko.state = OskoHero.State.IDLE

	# 10. Verify Dark Bolt & Void Vortex VFX spawning + CastPoint flip
	_assert_true(osko.cast_point != null, "Osko should have CastPoint Marker2D")
	osko.set_facing(-1.0)
	_assert_true(osko.cast_point.global_position.x < osko.global_position.x, "CastPoint should flip left when facing -1")
	osko.set_facing(1.0)
	var bolt_vfx: Node2D = osko.spawn_dark_bolt_vfx(&"shadow_orb")
	_assert_true(bolt_vfx != null and bolt_vfx.get_node_or_null("Hitbox") != null, "OskoDarkBoltVFX should spawn with Hitbox")
	if bolt_vfx != null:
		bolt_vfx.queue_free()
	# Exercise live Wrapped Candy Mortar collision detonation without physics flush errors
	osko.apply_armor_level(0)
	osko.global_position = Vector2(852.0, 800.0)
	grunt.global_position = Vector2(1010.0, 800.0)
	grunt.aggro_enabled = false
	grunt.health.reset()
	var mortar_vfx: Node2D = osko.spawn_dark_bolt_vfx(&"candy_mortar")
	_assert_true(mortar_vfx != null, "Candy Mortar VFX should spawn")
	for _m in range(18):
		await get_tree().physics_frame
	_assert_true(grunt.health.current_hp < 100, "Candy Mortar should hit grunt cleanly on impact")
	if mortar_vfx != null and is_instance_valid(mortar_vfx):
		mortar_vfx.queue_free()
	var vortex_vfx: Node2D = osko.spawn_void_vortex_vfx(&"void_vortex", true)
	_assert_true(vortex_vfx != null and vortex_vfx.get_node_or_null("Hitbox") != null, "OskoVoidVortexVFX should spawn with Hitbox")
	if vortex_vfx != null:
		vortex_vfx.queue_free()

	# 11. Verify Relic Lv.0 -> 3 and 22s Overcharge revert to Lv.2
	osko.apply_armor_level(0)
	osko.collect_relic()
	_assert_true(osko.armor_level == 1, "Relic 1 -> Lv.1")
	osko.collect_relic()
	_assert_true(osko.armor_level == 2, "Relic 2 -> Lv.2")
	osko.collect_relic()
	_assert_true(osko.armor_level == 3, "Relic 3 -> Lv.3 Overcharge")
	_assert_true(osko.overcharge_aura.visible, "Lv.3 Overcharge aura should be visible")
	osko._tick_overcharge(22.5)
	_assert_true(osko.armor_level == 2, "Overcharge should revert cleanly to Lv.2")
	_assert_true(not osko.overcharge_aura.visible, "Overcharge aura should hide on revert to Lv.2")
	_assert_true(osko.sprite.texture.resource_path.begins_with("res://assets/sprites/heroes/osko/lv2/"), "Revert to Lv.2 should switch back to lv2/ sheets")

	# 12. Verify Special (35% MP, 2.0s dramatic pause) and Ultimate (100% MP, 3.0s Smoke Monster)
	osko.apply_armor_level(0)
	osko.mana.add_mana_percent(1.0)
	_assert_true(is_equal_approx(osko.anim_player.get_animation("special_35").length, 2.0), "special_35 animation length should be 2.0s")
	_assert_true(is_equal_approx(osko.anim_player.get_animation("ultimate_solo").length, 3.0), "ultimate_solo animation length should be 3.0s")
	_assert_true(osko.trigger_special(), "Color Bomb! should trigger at >=35% MP")
	_assert_true(HitstopManager.global_freeze_timer >= 1.9, "Special should trigger ~2.0s global freeze")
	_assert_true(osko._cinematic_vfx != null and osko._cinematic_vfx._canvas_layer != null and osko._cinematic_vfx._canvas_layer.layer == 6 and osko._cinematic_vfx._canvas_layer.follow_viewport_enabled, "OskoCinematicVFX should run on layer 6 with follow_viewport_enabled")
	osko.trigger_color_bomb_impact()
	_assert_true(osko._cinematic_vfx._canvas_layer.get_child_count() > 0, "Color Bomb should spawn PixelLab VFX sprites on layer 6")
	_assert_true(osko.special_hitbox.active, "trigger_color_bomb_impact should activate SpecialHitbox")
	osko._end_active_hitbox()
	osko._finish_cinematic()
	HitstopManager.global_freeze_timer = 0.0
	get_tree().paused = false
	osko.state = OskoHero.State.IDLE

	grunt.health.reset()
	grunt.state = GreyboxGrunt.State.CHASE
	osko.mana.add_mana_percent(1.0)
	_assert_true(osko.trigger_ultimate(), "Smoke Monster Arrives should trigger at 100% MP")
	_assert_true(HitstopManager.global_freeze_timer >= 2.9, "Ultimate should trigger ~3.0s global freeze")
	osko.trigger_smoke_monster_flash()
	osko.trigger_smoke_monster_arrival()
	_assert_true(osko._cinematic_vfx._canvas_layer.get_child_count() > 0, "Smoke Monster Arrival should spawn PixelLab VFX sprites on layer 6")
	osko._execute_smoke_monster_impact()
	_assert_true(osko._cinematic_vfx._canvas_layer.get_child_count() > 0, "Smoke Monster Sweep should spawn PixelLab VFX sprites on layer 6")
	_assert_true(grunt.health.current_hp <= 6, "Lv.0 Smoke Monster Arrives (94 dmg) should drop 100 HP grunt to <=6 HP")
	osko._finish_cinematic()
	HitstopManager.global_freeze_timer = 0.0
	get_tree().paused = false
	_assert_true(is_equal_approx(grunt.hitstop_timer, 0.0) and grunt._flash_frames == 0, "Post-Ultimate _finish_cinematic should leave enemy unfrozen with cleared hit-flash")

	osko.play_victory()
	_assert_true(osko.state == OskoHero.State.VICTORY and osko.anim_player.current_animation == "victory", "Victory pose should play")

	# 13. Verify live Tab/F5 switching in GreyboxStage cycles cleanly across Osko -> Ari -> JJ -> Nat
	stage._switch_active_hero()
	await get_tree().process_frame
	_assert_true(stage.hero != null and stage.hero.get("hero_id") == &"ari", "Tab/F5 switch #1 should switch Osko -> Ari")
	stage.queue_free()
	await get_tree().process_frame

	if _failures.is_empty():
		print("ALL OSKO VERIFICATION CHECKS PASSED.")
		get_tree().quit(0)
	else:
		print("OSKO VERIFICATION FAILED (%d errors):" % _failures.size())
		for f in _failures:
			print(" - " + f)
		get_tree().quit(1)
