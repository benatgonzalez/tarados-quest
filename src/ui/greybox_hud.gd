class_name GreyboxHUD
extends CanvasLayer

## 1920x1080 Capcom CPS-1 style 4-player arcade HUD with portraits, HP, Mana, Armor Lv.0-3, Overcharge, Timer, Gold, and GO! arrow.

signal stage_timer_expired()

const MAX_SLOTS: int = 4
const BAR_WIDTH: float = 244.0
const OC_BAR_WIDTH: float = 192.0
const ENEMY_HUD_SCRIPT: GDScript = preload("res://src/ui/enemy_hud_strip.gd")
const UI_THEME: GDScript = preload("res://src/ui/arcade_ui_theme.gd")

var _slots: Array[Dictionary] = []
var _enemy_hud_strip: EnemyHudStrip = null
var _heroes: Array[Node] = [null, null, null, null]
var _popup_timer: float = 0.0
var _timer_active: bool = false
var _timer_expired_emitted: bool = false
var _time_remaining: float = 180.0
var _gold_total: int = 0
var _banner_timer: float = 0.0
var _go_timer: float = 0.0

@onready var player_bar: HBoxContainer = $Root/PlayerBar
@onready var template_slot: ColorRect = $Root/PlayerBar/P1Slot
@onready var pads_label: Label = $Root/LegendBar/PadsLabel
@onready var legend_label: Label = $Root/LegendBar/LegendLabel
@onready var status_label: Label = $Root/StatusLabel
@onready var stage_top_panel: ColorRect = $Root/StageTopPanel
@onready var zone_label: Label = $Root/StageTopPanel/ZoneLabel
@onready var timer_label: Label = $Root/StageTopPanel/TimerLabel
@onready var gold_label: Label = $Root/StageTopPanel/GoldLabel
@onready var stage_banner: ColorRect = $Root/StageBanner
@onready var banner_label: Label = $Root/StageBanner/BannerLabel
@onready var go_arrow_panel: ColorRect = $Root/GoArrowPanel
@onready var go_label: Label = $Root/GoArrowPanel/GoLabel
@onready var go_chime_player: AudioStreamPlayer = $GoChimePlayer


func _ready() -> void:
	add_to_group("stage_hud")
	_build_player_slots()
	_apply_global_hud_skin()
	_setup_enemy_hud_strip()
	InputRouter.pad_assignments_changed.connect(_on_pad_assignments_changed)
	GameManager.credits_changed.connect(_on_credits_changed)
	GameManager.player_slot_changed.connect(_on_player_slot_changed)
	_on_pad_assignments_changed(InputRouter.connected_pads)
	_refresh_gold_label()
	for i: int in range(MAX_SLOTS):
		_refresh_slot_session_ui(i)


func _build_player_slots() -> void:
	_slots.clear()
	if player_bar == null or template_slot == null:
		return
	for i in range(MAX_SLOTS):
		var slot_root: ColorRect = template_slot
		if i > 0:
			slot_root = template_slot.duplicate() as ColorRect
			slot_root.name = "P%dSlot" % (i + 1)
			player_bar.add_child(slot_root)
		_skin_player_slot(slot_root)
		var slot_refs := {
			"root": slot_root,
			"frame": slot_root.get_node("PortraitFrame") as ColorRect,
			"bezel": slot_root.get_node_or_null("PortraitFrame/PortraitBezel") as Control,
			"portrait": slot_root.get_node("PortraitFrame/PortraitTexture") as TextureRect,
			"tag": slot_root.get_node("PortraitFrame/BadgeBg/PlayerTag") as Label,
			"lives_bg": slot_root.get_node_or_null("PortraitFrame/LivesBg") as ColorRect,
			"lives_label": slot_root.get_node_or_null("PortraitFrame/LivesBg/LivesLabel") as Label,
			"name": slot_root.get_node("NameLabel") as Label,
			"armor": slot_root.get_node("ArmorLabel") as Label,
			"stars": [
				slot_root.get_node_or_null("StarRow/Star0") as TextureRect,
				slot_root.get_node_or_null("StarRow/Star1") as TextureRect,
				slot_root.get_node_or_null("StarRow/Star2") as TextureRect,
			],
			"hp_fill": slot_root.get_node("HpBg/HpFill") as ColorRect,
			"hp_label": slot_root.get_node("HpLabel") as Label,
			"mana_fill": slot_root.get_node("ManaBg/ManaFill") as ColorRect,
			"mana_label": slot_root.get_node("ManaLabel") as Label,
			"oc_bg": slot_root.get_node("OverchargeBg") as ColorRect,
			"oc_fill": slot_root.get_node("OverchargeBg/OverchargeFill") as ColorRect,
			"oc_label": slot_root.get_node("OverchargeLabel") as Label,
			"insert_coin": slot_root.get_node("InsertCoinBadge") as ColorRect,
			"insert_coin_bg": slot_root.get_node_or_null("InsertCoinBadge/CoinNinePatch") as Control,
			"insert_coin_label": slot_root.get_node("InsertCoinBadge/CoinLabel") as Label,
			"insert_coin_sub": slot_root.get_node_or_null("InsertCoinBadge/CoinSubLabel") as Label,
		}
		(slot_refs["tag"] as Label).text = "P%d" % (i + 1)
		(slot_refs["tag"] as Label).modulate = UI_THEME.get_player_color(i)
		_slots.append(slot_refs)
		_set_slot_unbound(i)


func _apply_pixel_font(lbl: Label, size_px: int, use_display: bool = false, outline_px: int = 4) -> void:
	if lbl == null:
		return
	var f: Font = UI_THEME.DISPLAY_FONT if use_display else UI_THEME.UI_FONT
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_outline_color", UI_THEME.OUTLINE_DARK)
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _skin_player_slot(slot_root: ColorRect) -> void:
	if slot_root == null:
		return
	slot_root.color = Color(0.0, 0.0, 0.0, 0.0)
	if slot_root.get_node_or_null("StoneBg") == null:
		var bg: Control = UI_THEME.make_ninepatch_panel(Vector2.ZERO, Vector2(462.0, 144.0), UI_THEME.TEX_STONE_PANEL, 56, 0.34)
		bg.name = "StoneBg"
		slot_root.add_child(bg)
		slot_root.move_child(bg, 0)

	var p_frame: ColorRect = slot_root.get_node_or_null("PortraitFrame") as ColorRect
	if p_frame != null:
		p_frame.color = Color(0.0, 0.0, 0.0, 0.0)
		var p_bg: ColorRect = p_frame.get_node_or_null("PortraitBg") as ColorRect
		if p_bg != null:
			p_bg.offset_left = 10.0
			p_bg.offset_top = 10.0
			p_bg.offset_right = 126.0
			p_bg.offset_bottom = 126.0
		var p_tex: TextureRect = p_frame.get_node_or_null("PortraitTexture") as TextureRect
		if p_tex != null:
			p_tex.offset_left = 12.0
			p_tex.offset_top = 12.0
			p_tex.offset_right = 124.0
			p_tex.offset_bottom = 124.0
		if p_frame.get_node_or_null("PortraitBezel") == null:
			var bezel: Control = UI_THEME.make_ninepatch_panel(Vector2.ZERO, Vector2(136.0, 136.0), UI_THEME.TEX_PORTRAIT_FRAME, 44, 0.42)
			bezel.name = "PortraitBezel"
			p_frame.add_child(bezel)
			var badge_bg: Control = p_frame.get_node_or_null("BadgeBg") as Control
			if badge_bg != null:
				p_frame.move_child(bezel, badge_bg.get_index())

	# Frame HpBg and ManaBg inside the bigger carved iron & brass bar_frame_iron_brass.png (zero side gap)
	for bar_name: String in ["HpBg", "ManaBg"]:
		var bar_bg: ColorRect = slot_root.get_node_or_null(bar_name) as ColorRect
		if bar_bg != null:
			var is_hp: bool = (bar_name == "HpBg")
			bar_bg.offset_left = 177.0
			bar_bg.offset_right = 421.0
			bar_bg.offset_top = 45.0 if is_hp else 87.0
			bar_bg.offset_bottom = 63.0 if is_hp else 105.0
			var fill_node: ColorRect = bar_bg.get_node_or_null("HpFill" if is_hp else "ManaFill") as ColorRect
			if fill_node != null:
				fill_node.offset_right = BAR_WIDTH if is_hp else 0.0
				fill_node.offset_bottom = 18.0
			if not is_hp:
				var tick: ColorRect = bar_bg.get_node_or_null("Tick35") as ColorRect
				if tick != null:
					tick.offset_left = roundf(BAR_WIDTH * 0.35)
					tick.offset_right = tick.offset_left + 3.0
					tick.offset_top = 1.0
					tick.offset_bottom = 17.0
			if slot_root.get_node_or_null(bar_name + "Bezel") == null:
				var bezel: Control = UI_THEME.make_ninepatch_panel(
					Vector2(148.0, 40.0 if is_hp else 82.0),
					Vector2(302.0, 28.0),
					UI_THEME.TEX_BAR_FRAME,
					46,
					0.74
				)
				bezel.name = bar_name + "Bezel"
				var np: NinePatchRect = bezel.get_node("FrameNinePatch") as NinePatchRect
				if np != null:
					np.patch_margin_top = 8
					np.patch_margin_bottom = 9
				slot_root.add_child(bezel)
				var coin_badge_node: Control = slot_root.get_node_or_null("InsertCoinBadge") as Control
				if coin_badge_node != null:
					slot_root.move_child(bezel, coin_badge_node.get_index())

	var hp_lbl: Label = slot_root.get_node_or_null("HpLabel") as Label
	if hp_lbl != null:
		hp_lbl.visible = false
	var mp_lbl: Label = slot_root.get_node_or_null("ManaLabel") as Label
	if mp_lbl != null:
		mp_lbl.visible = false

	var armor_lbl: Label = slot_root.get_node_or_null("ArmorLabel") as Label
	if armor_lbl != null:
		armor_lbl.visible = false
	if slot_root.get_node_or_null("StarRow") == null:
		var star_row := HBoxContainer.new()
		star_row.name = "StarRow"
		star_row.position = Vector2(360.0, 8.0)
		star_row.size = Vector2(88.0, 26.0)
		star_row.alignment = BoxContainer.ALIGNMENT_END
		star_row.add_theme_constant_override("separation", 3)
		star_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for st_idx: int in range(3):
			var st: TextureRect = UI_THEME.make_pixel_texture(UI_THEME.TEX_STAR_MEDIEVAL, Vector2.ZERO, Vector2(26.0, 26.0), true)
			st.name = "Star%d" % st_idx
			st.custom_minimum_size = Vector2(26.0, 26.0)
			st.visible = false
			star_row.add_child(st)
		slot_root.add_child(star_row)

	var name_lbl: Label = slot_root.get_node_or_null("NameLabel") as Label
	if name_lbl != null:
		name_lbl.offset_top = 4.0
		name_lbl.offset_bottom = 34.0

	# Skin InsertCoinBadge with crimson velvet & brass plaque
	var coin_badge: ColorRect = slot_root.get_node_or_null("InsertCoinBadge") as ColorRect
	if coin_badge != null:
		coin_badge.color = Color(0.0, 0.0, 0.0, 0.0)
		var inner: ColorRect = coin_badge.get_node_or_null("BadgeInner") as ColorRect
		if inner != null:
			inner.visible = false
		if coin_badge.get_node_or_null("CoinNinePatch") == null:
			var c_np: Control = UI_THEME.make_crimson_plaque(Vector2.ZERO, Vector2(298.0, 94.0), 0.32)
			c_np.name = "CoinNinePatch"
			coin_badge.add_child(c_np)
			coin_badge.move_child(c_np, 0)

	_apply_pixel_font(slot_root.get_node_or_null("PortraitFrame/BadgeBg/PlayerTag") as Label, 13, false, 3)
	_apply_pixel_font(slot_root.get_node_or_null("PortraitFrame/LivesBg/LivesLabel") as Label, 13, false, 3)
	_apply_pixel_font(slot_root.get_node_or_null("NameLabel") as Label, 16, false, 4)
	_apply_pixel_font(slot_root.get_node_or_null("ArmorLabel") as Label, 16, false, 4)
	_apply_pixel_font(slot_root.get_node_or_null("HpLabel") as Label, 12, false, 3)
	_apply_pixel_font(slot_root.get_node_or_null("ManaLabel") as Label, 12, false, 3)
	_apply_pixel_font(slot_root.get_node_or_null("OverchargeLabel") as Label, 12, false, 3)
	_apply_pixel_font(slot_root.get_node_or_null("InsertCoinBadge/CoinLabel") as Label, 20, true, 4)
	_apply_pixel_font(slot_root.get_node_or_null("InsertCoinBadge/CoinSubLabel") as Label, 12, false, 3)


func _apply_global_hud_skin() -> void:
	if stage_top_panel != null:
		stage_top_panel.color = Color(0.0, 0.0, 0.0, 0.0)
		for bname: String in ["BorderTop", "BorderBottom"]:
			var b: ColorRect = stage_top_panel.get_node_or_null(bname) as ColorRect
			if b != null:
				b.visible = false
		if stage_top_panel.get_node_or_null("TopStoneBg") == null:
			var top_np: Control = UI_THEME.make_ninepatch_panel(Vector2(-8.0, -4.0), Vector2(716.0, 56.0), UI_THEME.TEX_STONE_PANEL, 56, 0.28)
			top_np.name = "TopStoneBg"
			stage_top_panel.add_child(top_np)
			stage_top_panel.move_child(top_np, 0)
		_apply_pixel_font(zone_label, 14, false, 4)
		_apply_pixel_font(timer_label, 22, true, 5)
		_apply_pixel_font(gold_label, 15, false, 4)

	if stage_banner != null:
		stage_banner.color = Color(0.0, 0.0, 0.0, 0.0)
		if stage_banner.get_node_or_null("BannerStoneBg") == null:
			var b_np: Control = UI_THEME.make_crimson_plaque(Vector2.ZERO, Vector2(1080.0, 68.0), 0.38)
			b_np.name = "BannerStoneBg"
			stage_banner.add_child(b_np)
			stage_banner.move_child(b_np, 0)
		_apply_pixel_font(banner_label, 26, true, 5)

	if go_arrow_panel != null:
		go_arrow_panel.color = Color(0.0, 0.0, 0.0, 0.0)
		var go_inner: ColorRect = go_arrow_panel.get_node_or_null("GoInner") as ColorRect
		if go_inner != null:
			go_inner.visible = false
		if go_arrow_panel.get_node_or_null("GoShieldSprite") == null:
			var shield: TextureRect = UI_THEME.make_pixel_texture(UI_THEME.TEX_GO_SHIELD, Vector2(-10.0, -24.0), Vector2(278.0, 164.0), true)
			shield.name = "GoShieldSprite"
			go_arrow_panel.add_child(shield)
			go_arrow_panel.move_child(shield, 0)
		if go_label != null:
			go_label.text = "GO!"
			go_label.offset_left = 10.0
			go_label.offset_right = 216.0
			go_label.offset_top = 24.0
			go_label.offset_bottom = 94.0
			_apply_pixel_font(go_label, 42, true, 6)

	_apply_pixel_font(status_label, 22, true, 5)
	_apply_pixel_font(legend_label, 14, false, 3)
	_apply_pixel_font(pads_label, 14, false, 3)
	var legend_bar: ColorRect = get_node_or_null("Root/LegendBar") as ColorRect
	if legend_bar != null and legend_bar.get_node_or_null("BrassLine") == null:
		var brass := ColorRect.new()
		brass.name = "BrassLine"
		brass.position = Vector2.ZERO
		brass.size = Vector2(1920.0, 3.0)
		brass.color = UI_THEME.GOLD_BORDER
		legend_bar.add_child(brass)


func _setup_enemy_hud_strip() -> void:
	var root_ctrl: Control = get_node_or_null("Root") as Control
	if root_ctrl == null or ENEMY_HUD_SCRIPT == null:
		return
	_enemy_hud_strip = ENEMY_HUD_SCRIPT.new() as EnemyHudStrip
	_enemy_hud_strip.name = "EnemyHudStrip"
	root_ctrl.add_child(_enemy_hud_strip)


func notify_enemy_engaged(enemy: Node, duration: float = 2.0) -> void:
	if _enemy_hud_strip != null:
		_enemy_hud_strip.notify_enemy_engaged(enemy, duration)


func _set_slot_unbound(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slots.size():
		return
	var s: Dictionary = _slots[slot_index]
	(s["root"] as ColorRect).modulate = Color(1.0, 1.0, 1.0, 0.90)
	(s["frame"] as ColorRect).color = Color(0.0, 0.0, 0.0, 0.0)
	if s.get("bezel") != null:
		(s["bezel"] as Control).modulate = Color(0.75, 0.78, 0.86, 0.9)
	(s["portrait"] as TextureRect).texture = null
	(s["name"] as Label).text = "P%d READY" % (slot_index + 1)
	var stars: Array = s.get("stars", []) as Array
	for st_node: Variant in stars:
		if st_node is TextureRect:
			(st_node as TextureRect).visible = false
	if s.get("lives_bg") != null:
		(s["lives_bg"] as ColorRect).visible = false
	(s["hp_fill"] as ColorRect).size.x = 0.0
	(s["hp_label"] as Label).text = ""
	(s["mana_fill"] as ColorRect).size.x = 0.0
	(s["mana_label"] as Label).text = ""
	(s["oc_bg"] as ColorRect).visible = false
	(s["oc_label"] as Label).visible = false
	if s.get("insert_coin") != null:
		(s["insert_coin"] as ColorRect).visible = true
	_refresh_slot_session_ui(slot_index)


func bind_hero(hero: Node, slot_index: int = 0) -> void:
	var idx: int = clampi(slot_index, 0, MAX_SLOTS - 1)
	if idx >= _slots.size():
		return
	var prev_hero: Node = _heroes[idx]
	if prev_hero != null and is_instance_valid(prev_hero) and prev_hero != hero:
		var prev_hp: HealthComponent = prev_hero.get("health") as HealthComponent
		if prev_hp != null and prev_hp.health_changed.is_connected(_on_health_changed.bind(idx)):
			prev_hp.health_changed.disconnect(_on_health_changed.bind(idx))
		var prev_mp: ManaComponent = prev_hero.get("mana") as ManaComponent
		if prev_mp != null and prev_mp.mana_changed.is_connected(_on_mana_changed.bind(idx)):
			prev_mp.mana_changed.disconnect(_on_mana_changed.bind(idx))
		if prev_hero.has_signal("armor_level_changed"):
			var prev_armor_cb: Callable = _on_armor_level_changed.bind(idx)
			if prev_hero.is_connected("armor_level_changed", prev_armor_cb):
				prev_hero.disconnect("armor_level_changed", prev_armor_cb)
		if prev_hero.has_signal("status_popup") and prev_hero.is_connected("status_popup", _on_status_popup):
			prev_hero.disconnect("status_popup", _on_status_popup)
	_heroes[idx] = hero
	if hero == null:
		_set_slot_unbound(idx)
		return

	var s: Dictionary = _slots[idx]
	(s["root"] as ColorRect).modulate = Color.WHITE
	(s["frame"] as ColorRect).color = Color(0.0, 0.0, 0.0, 0.0)
	if s.get("bezel") != null:
		(s["bezel"] as Control).modulate = Color.WHITE
	if s.get("insert_coin") != null:
		(s["insert_coin"] as ColorRect).visible = false

	var portrait_tex: Texture2D = hero.get("portrait_texture") as Texture2D
	(s["portrait"] as TextureRect).texture = portrait_tex

	var display_name: String = "HERO"
	var stats_res: Variant = hero.get("stats")
	if stats_res is HeroStats and not (stats_res as HeroStats).display_name.is_empty():
		display_name = (stats_res as HeroStats).display_name.to_upper()
	elif hero.get("hero_id") != null:
		display_name = String(hero.get("hero_id")).to_upper()
	(s["name"] as Label).text = display_name

	var hero_health: HealthComponent = hero.get("health") as HealthComponent
	if hero_health != null:
		if not hero_health.health_changed.is_connected(_on_health_changed.bind(idx)):
			hero_health.health_changed.connect(_on_health_changed.bind(idx))
		_on_health_changed(hero_health.current_hp, hero_health.max_hp, idx)

	var hero_mana: ManaComponent = hero.get("mana") as ManaComponent
	if hero_mana != null:
		if not hero_mana.mana_changed.is_connected(_on_mana_changed.bind(idx)):
			hero_mana.mana_changed.connect(_on_mana_changed.bind(idx))
		_on_mana_changed(hero_mana.current_mana, hero_mana.max_mana, idx)

	if hero.has_signal("armor_level_changed"):
		var armor_cb: Callable = _on_armor_level_changed.bind(idx)
		if not hero.is_connected("armor_level_changed", armor_cb):
			hero.connect("armor_level_changed", armor_cb)
	if hero.has_signal("status_popup"):
		if not hero.is_connected("status_popup", _on_status_popup):
			hero.connect("status_popup", _on_status_popup)

	var lvl_val: Variant = hero.get("armor_level")
	var oc_val: Variant = hero.get("overcharge_timer")
	_on_armor_level_changed(int(lvl_val) if lvl_val != null else 0, float(oc_val) if oc_val != null else 0.0, idx)
	_refresh_slot_session_ui(idx)


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	_gold_total += amount
	GameManager.session_gold = _gold_total
	_refresh_gold_label()


func start_stage_timer(seconds: float = 180.0) -> void:
	_time_remaining = maxf(0.0, seconds)
	_timer_active = true
	_timer_expired_emitted = false
	if stage_top_panel != null:
		stage_top_panel.visible = true
	_refresh_timer_label()


func stop_stage_timer() -> void:
	_timer_active = false


func set_timer_paused(paused: bool) -> void:
	_timer_active = not paused


func get_time_remaining() -> float:
	return _time_remaining


func get_gold() -> int:
	return _gold_total


func set_zone_title(title: String) -> void:
	if zone_label != null:
		zone_label.text = title.to_upper()


func set_legend_text(text: String) -> void:
	if legend_label != null:
		legend_label.text = text


func show_stage_banner(text: String, duration: float = 2.6, color: Color = Color(1.0, 0.88, 0.25, 1.0)) -> void:
	if stage_banner == null or banner_label == null:
		return
	banner_label.text = text
	banner_label.modulate = color
	stage_banner.visible = true
	_banner_timer = maxf(0.2, duration)


func show_go_arrow() -> void:
	if go_arrow_panel != null:
		go_arrow_panel.visible = true
	_go_timer = 3.2
	if go_chime_player != null:
		go_chime_player.play()


func _refresh_gold_label() -> void:
	if gold_label != null:
		gold_label.text = "GOLD %05d" % _gold_total
		gold_label.modulate = Color(1.0, 0.88, 0.28, 1.0)


func _refresh_timer_label() -> void:
	if timer_label == null:
		return
	if _time_remaining <= 0.0:
		timer_label.text = "LAST CALL!"
		var pulse: bool = int(Time.get_ticks_msec() / 160) % 2 == 0
		timer_label.modulate = Color(1.0, 0.28, 0.22, 1.0) if pulse else Color(1.0, 0.82, 0.24, 1.0)
	else:
		var secs: int = ceili(_time_remaining)
		timer_label.text = "TIME %03d" % secs
		if secs <= 30:
			var warn_pulse: bool = int(Time.get_ticks_msec() / 200) % 2 == 0
			timer_label.modulate = Color(1.0, 0.3, 0.22, 1.0) if warn_pulse else Color(1.0, 0.85, 0.25, 1.0)
		else:
			timer_label.modulate = Color(1.0, 0.88, 0.26, 1.0)


func _process(delta: float) -> void:
	if _popup_timer > 0.0:
		_popup_timer = maxf(0.0, _popup_timer - delta)
		if _popup_timer <= 0.0 and status_label != null:
			status_label.text = ""

	if _banner_timer > 0.0:
		_banner_timer = maxf(0.0, _banner_timer - delta)
		if _banner_timer <= 0.0 and stage_banner != null:
			stage_banner.visible = false

	if _go_timer > 0.0:
		_go_timer = maxf(0.0, _go_timer - delta)
		if go_arrow_panel != null:
			var flash_on: bool = int(_go_timer * 10.0) % 2 == 0
			go_arrow_panel.visible = _go_timer > 0.0 and flash_on
			if go_label != null:
				go_label.modulate = Color(1.0, 0.92, 0.25, 1.0)
			if _go_timer <= 0.0:
				go_arrow_panel.visible = false

	if _timer_active:
		if _time_remaining > 0.0:
			_time_remaining = maxf(0.0, _time_remaining - delta)
			if _time_remaining <= 0.0 and not _timer_expired_emitted:
				_timer_expired_emitted = true
				stage_timer_expired.emit()
		_refresh_timer_label()

	for i in range(mini(_heroes.size(), _slots.size())):
		var hero: Node = _heroes[i]
		var slot_data: Dictionary = GameManager.get_slot(i)
		var is_dropping: bool = bool(slot_data.get("dropping_in", false))
		var is_cont: bool = bool(slot_data.get("continue_active", false))
		if hero == null or not is_instance_valid(hero) or is_dropping or is_cont:
			var coin_lbl: Label = _slots[i].get("insert_coin_label") as Label
			if coin_lbl != null:
				var coin_on: bool = int(Time.get_ticks_msec() / 360) % 2 == 0
				if is_cont:
					coin_lbl.modulate = Color(1.0, 0.34, 0.24, 1.0) if coin_on else Color(1.0, 0.88, 0.28, 1.0)
				elif is_dropping:
					coin_lbl.modulate = Color(0.45, 1.0, 0.56, 1.0)
				else:
					coin_lbl.modulate = Color(1.0, 0.88, 0.24, 1.0) if coin_on else Color(0.85, 0.42, 0.14, 0.55)
			continue
		var hero_mana: ManaComponent = hero.get("mana") as ManaComponent
		var mana_fill: ColorRect = _slots[i]["mana_fill"] as ColorRect
		if hero_mana != null and hero_mana.is_full() and mana_fill != null:
			var pulse: bool = int(Time.get_ticks_msec() / 120) % 2 == 0
			mana_fill.color = Color(1.0, 0.9, 0.25, 1.0) if pulse else Color(0.95, 0.72, 0.15, 1.0)


func _on_health_changed(current: int, maximum: int, slot_index: int = 0) -> void:
	if slot_index < 0 or slot_index >= _slots.size():
		return
	var s: Dictionary = _slots[slot_index]
	var hp_fill: ColorRect = s["hp_fill"] as ColorRect
	if hp_fill != null and maximum > 0:
		var ratio: float = clampf(float(current) / float(maximum), 0.0, 1.0)
		hp_fill.size.x = roundf(BAR_WIDTH * ratio)
		hp_fill.color = Color(0.95, 0.20, 0.16, 1.0) if ratio < 0.20 else Color(0.24, 0.86, 0.36, 1.0)


func _on_mana_changed(current: float, maximum: float, slot_index: int = 0) -> void:
	if slot_index < 0 or slot_index >= _slots.size():
		return
	var s: Dictionary = _slots[slot_index]
	var mana_fill: ColorRect = s["mana_fill"] as ColorRect
	if mana_fill != null and maximum > 0.0:
		var ratio: float = clampf(current / maximum, 0.0, 1.0)
		mana_fill.size.x = roundf(BAR_WIDTH * ratio)
		if current < maximum:
			mana_fill.color = Color(0.25, 0.78, 1.0, 1.0) if current >= 35.0 else Color(0.18, 0.45, 0.88, 1.0)


func _on_armor_level_changed(level: int, overcharge_remaining: float, slot_index: int = 0) -> void:
	if slot_index < 0 or slot_index >= _slots.size():
		return
	var s: Dictionary = _slots[slot_index]
	var stars: Array = s.get("stars", []) as Array
	var clamped_lvl: int = clampi(level, 0, 3)
	for j: int in range(stars.size()):
		var st_rect: TextureRect = stars[j] as TextureRect
		if st_rect != null:
			st_rect.visible = j < clamped_lvl
			st_rect.modulate = Color(1.25, 1.15, 0.75, 1.0) if clamped_lvl == 3 else Color.WHITE

	var hero: Node = _heroes[slot_index] if slot_index < _heroes.size() else null
	var oc_duration: float = float(hero.get("overcharge_duration")) if (hero != null and hero.get("overcharge_duration") != null) else 0.0
	var is_overcharge: bool = level == 3 and oc_duration > 0.0
	var oc_bg: ColorRect = s["oc_bg"] as ColorRect
	var oc_fill: ColorRect = s["oc_fill"] as ColorRect
	var oc_label: Label = s["oc_label"] as Label
	if oc_bg != null:
		oc_bg.visible = is_overcharge
	if oc_label != null:
		oc_label.visible = is_overcharge
		if is_overcharge:
			oc_label.text = "OC %.1fs" % overcharge_remaining
	if oc_fill != null and is_overcharge:
		var ratio: float = clampf(overcharge_remaining / oc_duration, 0.0, 1.0)
		oc_fill.size.x = roundf(OC_BAR_WIDTH * ratio)


func _on_pad_assignments_changed(_connected_pads: Array[int]) -> void:
	_refresh_pads_and_credits()


func _on_credits_changed(_new_credits: int) -> void:
	_refresh_pads_and_credits()
	for i: int in range(_slots.size()):
		_refresh_slot_session_ui(i)


func _on_player_slot_changed(slot_index: int) -> void:
	_refresh_slot_session_ui(slot_index)


func _refresh_pads_and_credits() -> void:
	if pads_label != null:
		pads_label.text = "CREDIT %02d  |  Pads: %d" % [GameManager.credits, InputRouter.connected_pads.size()]


func _refresh_slot_session_ui(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slots.size():
		return
	var s_ui: Dictionary = _slots[slot_index]
	var slot_data: Dictionary = GameManager.get_slot(slot_index)
	var joined: bool = bool(slot_data.get("joined", false))
	var dropping_in: bool = bool(slot_data.get("dropping_in", false))
	var cont_active: bool = bool(slot_data.get("continue_active", false))
	var lives: int = int(slot_data.get("lives", 0))

	var lives_bg: ColorRect = s_ui.get("lives_bg") as ColorRect
	var lives_lbl: Label = s_ui.get("lives_label") as Label
	var badge: ColorRect = s_ui.get("insert_coin") as ColorRect
	var coin_lbl: Label = s_ui.get("insert_coin_label") as Label
	var coin_sub: Label = s_ui.get("insert_coin_sub") as Label

	if lives_bg != null:
		lives_bg.visible = joined and not dropping_in
	if lives_lbl != null:
		lives_lbl.text = "x%d" % lives
		lives_lbl.modulate = Color(1.0, 0.35, 0.28, 1.0) if lives <= 1 else Color(1.0, 0.90, 0.32, 1.0)

	if dropping_in:
		var hid: StringName = StringName(slot_data.get("hero_id", &"nat"))
		var hd: Dictionary = GameManager.get_hero_def(hid)
		if s_ui.get("bezel") != null:
			(s_ui["bezel"] as Control).modulate = hd["color"] as Color
		(s_ui["portrait"] as TextureRect).texture = GameManager.get_cached_texture(String(hd["portrait_path"]))
		(s_ui["name"] as Label).text = String(hd["name"])
		(s_ui["armor"] as Label).text = "PICK"
		if badge != null:
			badge.visible = true
		if s_ui.get("insert_coin_bg") != null:
			(s_ui["insert_coin_bg"] as Control).modulate = Color(0.65, 1.0, 0.72, 1.0)
		if coin_lbl != null:
			coin_lbl.text = "< %s >" % String(hd["name"])
		if coin_sub != null:
			coin_sub.text = "ATK / START TO JOIN!"
		return

	if cont_active:
		var secs: int = maxi(0, ceili(float(slot_data.get("continue_timer", 0.0))))
		if badge != null:
			badge.visible = true
		if s_ui.get("insert_coin_bg") != null:
			(s_ui["insert_coin_bg"] as Control).modulate = Color.WHITE
		if coin_lbl != null:
			coin_lbl.text = "CONTINUE? %d" % secs
		if coin_sub != null:
			coin_sub.text = "PRESS START (1 CR)" if GameManager.credits > 0 else "INSERT COIN FIRST!"
		return

	if joined and _heroes[slot_index] != null and is_instance_valid(_heroes[slot_index]):
		if badge != null:
			badge.visible = false
		return

	# Unjoined or expired slot
	if badge != null:
		badge.visible = true
	if s_ui.get("insert_coin_bg") != null:
		(s_ui["insert_coin_bg"] as Control).modulate = Color.WHITE
	if coin_lbl != null:
		coin_lbl.text = "PRESS START" if GameManager.credits > 0 else "INSERT COIN"
	if coin_sub != null:
		coin_sub.text = "DROP-IN CO-OP (1 CR)" if GameManager.credits > 0 else "COIN: 5/6/7/8/SELECT"


func _on_status_popup(text: String, color: Color) -> void:
	if status_label == null:
		return
	status_label.text = text
	status_label.modulate = color
	_popup_timer = 1.6
