class_name EnemyHudStrip
extends Control

## Bottom-of-screen 1991 Capcom arcade lifebar strip for engaged enemies (2.0s linger) and wide boss lifebars.

const UI_THEME := preload("res://src/ui/arcade_ui_theme.gd")
const DEFAULT_LINGER: float = 2.0
const MAX_REGULAR_CARDS: int = 3
const MAX_BOSS_CARDS: int = 2

var _entries: Dictionary = {}  # instance_id (int) -> Dictionary
var _seq_counter: int = 0
var _regular_row: HBoxContainer = null
var _boss_row: HBoxContainer = null
var _regular_cards: Array[Dictionary] = []
var _boss_cards: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	offset_left = 20.0
	offset_top = 948.0
	offset_right = 1900.0
	offset_bottom = 1030.0

	_regular_row = HBoxContainer.new()
	_regular_row.position = Vector2(0.0, 4.0)
	_regular_row.size = Vector2(1140.0, 74.0)
	_regular_row.add_theme_constant_override("separation", 10)
	_regular_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_regular_row)

	_boss_row = HBoxContainer.new()
	_boss_row.position = Vector2(720.0, 0.0)
	_boss_row.size = Vector2(1160.0, 78.0)
	_boss_row.alignment = BoxContainer.ALIGNMENT_END
	_boss_row.add_theme_constant_override("separation", 12)
	_boss_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_row)

	for _i in range(MAX_REGULAR_CARDS):
		var c: Dictionary = _build_card(false, 366.0, 72.0)
		_regular_row.add_child(c["root"] as Control)
		_regular_cards.append(c)

	for _i in range(MAX_BOSS_CARDS):
		var bc: Dictionary = _build_card(true, 568.0, 78.0)
		_boss_row.add_child(bc["root"] as Control)
		_boss_cards.append(bc)


func _build_card(is_boss: bool, width: float, height: float) -> Dictionary:
	var panel := ColorRect.new()
	panel.custom_minimum_size = Vector2(width, height)
	panel.color = Color(0.0, 0.0, 0.0, 0.0)
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_tex: Texture2D = UI_THEME.TEX_CRIMSON_PANEL if is_boss else UI_THEME.TEX_STONE_PANEL
	var bg_margin: int = 48 if is_boss else 56
	var card_bg := UI_THEME.make_ninepatch_panel(Vector2.ZERO, Vector2(width, height), bg_tex, bg_margin, 0.28)
	card_bg.name = "CardBg"
	panel.add_child(card_bg)

	var p_size: float = 60.0 if is_boss else 54.0
	var frame := ColorRect.new()
	frame.position = Vector2(8.0, 8.0)
	frame.size = Vector2(p_size + 6.0, p_size + 6.0)
	frame.color = Color(0.0, 0.0, 0.0, 0.0)
	panel.add_child(frame)

	var p_bg := ColorRect.new()
	p_bg.position = Vector2(4.0, 4.0)
	p_bg.size = Vector2(p_size - 2.0, p_size - 2.0)
	p_bg.color = Color(0.10, 0.08, 0.16, 1.0)
	frame.add_child(p_bg)

	var portrait := TextureRect.new()
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.position = Vector2(4.0, 4.0)
	portrait.size = Vector2(p_size - 2.0, p_size - 2.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(portrait)

	var p_bezel := UI_THEME.make_ninepatch_panel(Vector2.ZERO, frame.size, UI_THEME.TEX_PORTRAIT_FRAME, 44, 0.24)
	frame.add_child(p_bezel)

	var info_x: float = p_size + 22.0
	var bar_w: float = width - info_x - 16.0

	var name_lbl := UI_THEME.make_label(
		"",
		Vector2(info_x, 8.0),
		Vector2(bar_w, 26.0),
		16 if is_boss else 14,
		Color(1.0, 0.90, 0.35, 1.0) if is_boss else Color(0.96, 0.94, 0.90, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT,
		4
	)
	panel.add_child(name_lbl)

	var bar_h: float = 20.0 if is_boss else 18.0
	var bar_y: float = 38.0 if is_boss else 36.0
	var bezel_h: float = 29.0 if is_boss else 27.0
	var bezel_scale: float = bezel_h / 38.0
	var cap_pad: float = roundf(40.0 * bezel_scale)
	var inner_w: float = maxf(40.0, bar_w - cap_pad * 2.0)

	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(info_x + cap_pad, bar_y + roundf((bezel_h - bar_h) * 0.5))
	bar_bg.size = Vector2(inner_w, bar_h)
	bar_bg.color = Color(0.18, 0.05, 0.08, 1.0)
	panel.add_child(bar_bg)

	var bar_fill := ColorRect.new()
	bar_fill.position = Vector2.ZERO
	bar_fill.size = Vector2(inner_w, bar_h)
	bar_fill.color = Color(1.0, 0.72, 0.14, 1.0) if is_boss else Color(0.96, 0.82, 0.22, 1.0)
	bar_bg.add_child(bar_fill)

	var bar_bezel := UI_THEME.make_ninepatch_panel(
		Vector2(info_x, bar_y),
		Vector2(bar_w, bezel_h),
		UI_THEME.TEX_BAR_FRAME,
		46,
		bezel_scale
	)
	bar_bezel.name = "BarBezel"
	var bnp: NinePatchRect = bar_bezel.get_node("FrameNinePatch") as NinePatchRect
	if bnp != null:
		bnp.patch_margin_top = 8
		bnp.patch_margin_bottom = 9
	panel.add_child(bar_bezel)

	return {
		"root": panel,
		"card_bg": card_bg,
		"portrait": portrait,
		"name": name_lbl,
		"bar_bezel": bar_bezel,
		"bar_fill": bar_fill,
		"cap_pad": cap_pad,
		"info_x": info_x,
		"max_bar_w": inner_w,
		"is_boss": is_boss,
	}


func notify_enemy_engaged(enemy: Node, duration: float = DEFAULT_LINGER) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var id: int = enemy.get_instance_id()
	var hp_comp: HealthComponent = enemy.get("health") as HealthComponent
	var cur_hp: int = hp_comp.current_hp if hp_comp != null else 0
	var max_hp: int = hp_comp.max_hp if hp_comp != null else 100
	var is_boss: bool = enemy.is_in_group("bosses")
	var title: String = String(enemy.call("get_hud_title")) if enemy.has_method("get_hud_title") else enemy.name
	var tex: Texture2D = enemy.call("get_hud_portrait_texture") as Texture2D if enemy.has_method("get_hud_portrait_texture") else null
	var sparams: Dictionary = enemy.call("get_hud_palette_params") as Dictionary if enemy.has_method("get_hud_palette_params") else {}

	_seq_counter += 1
	if not _entries.has(id):
		_entries[id] = {
			"seq": _seq_counter,
			"enemy": enemy,
			"is_boss": is_boss,
			"title": title,
			"portrait": tex,
			"params": sparams,
			"hp": cur_hp,
			"max_hp": maxi(1, max_hp),
			"linger": duration,
		}
	else:
		var e: Dictionary = _entries[id] as Dictionary
		e["hp"] = cur_hp
		e["max_hp"] = maxi(1, max_hp)
		e["linger"] = maxf(float(e["linger"]), duration)
		if is_boss:
			e["seq"] = _seq_counter


func _process(delta: float) -> void:
	var to_remove: Array[int] = []
	for id: int in _entries.keys():
		var e: Dictionary = _entries[id] as Dictionary
		var ref: Variant = e.get("enemy")
		if ref != null and is_instance_valid(ref):
			var hp_comp: HealthComponent = (ref as Node).get("health") as HealthComponent
			if hp_comp != null:
				e["hp"] = hp_comp.current_hp
				e["max_hp"] = maxi(1, hp_comp.max_hp)
		e["linger"] = float(e["linger"]) - delta
		if float(e["linger"]) <= 0.0:
			to_remove.append(id)

	for id: int in to_remove:
		_entries.erase(id)

	var regulars: Array[Dictionary] = []
	var bosses: Array[Dictionary] = []
	for e: Dictionary in _entries.values():
		if bool(e.get("is_boss", false)):
			bosses.append(e)
		else:
			regulars.append(e)

	regulars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seq"]) > int(b["seq"]))
	bosses.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seq"]) < int(b["seq"]))

	_sync_cards(_regular_cards, regulars, 1.0)
	# If only 1 boss is active (e.g. Victor Chavarri solo), stretch the boss card extra wide!
	var boss_width: float = 720.0 if bosses.size() == 1 else 568.0
	for c: Dictionary in _boss_cards:
		var root_panel: ColorRect = c["root"] as ColorRect
		if not is_equal_approx(root_panel.custom_minimum_size.x, boss_width):
			root_panel.custom_minimum_size.x = boss_width
			var card_bg: Control = c.get("card_bg") as Control
			if card_bg != null:
				card_bg.size.x = boss_width
				var np: NinePatchRect = card_bg.get_node_or_null("FrameNinePatch") as NinePatchRect
				if np != null:
					np.size.x = roundf(boss_width / np.scale.x)
			var bg: ColorRect = (c["bar_fill"] as ColorRect).get_parent() as ColorRect
			var new_bar_w: float = boss_width - float(c["info_x"]) - 16.0
			var cap_pad: float = float(c["cap_pad"])
			var new_inner_w: float = maxf(40.0, new_bar_w - cap_pad * 2.0)
			bg.size.x = new_inner_w
			c["max_bar_w"] = new_inner_w
			(c["name"] as Label).size.x = new_bar_w
			var bar_bezel: Control = c.get("bar_bezel") as Control
			if bar_bezel != null:
				bar_bezel.size.x = new_bar_w
				var bnp: NinePatchRect = bar_bezel.get_node_or_null("FrameNinePatch") as NinePatchRect
				if bnp != null:
					bnp.size.x = roundf(new_bar_w / bnp.scale.x)
	_sync_cards(_boss_cards, bosses, 1.0)


func _sync_cards(cards: Array[Dictionary], data_list: Array[Dictionary], _scale: float) -> void:
	for idx in range(cards.size()):
		var c: Dictionary = cards[idx]
		var panel: ColorRect = c["root"] as ColorRect
		if idx >= data_list.size():
			panel.visible = false
			continue
		var d: Dictionary = data_list[idx]
		panel.visible = true
		var linger: float = float(d["linger"])
		panel.modulate.a = clampf(linger / 0.35, 0.0, 1.0) if linger < 0.35 else 1.0

		(c["name"] as Label).text = String(d["title"])
		var hp: int = maxi(0, int(d["hp"]))
		var max_hp: int = maxi(1, int(d["max_hp"]))
		var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0)
		var fill: ColorRect = c["bar_fill"] as ColorRect
		fill.size.x = roundf(float(c["max_bar_w"]) * ratio)
		fill.color = Color(0.95, 0.24, 0.16, 1.0) if ratio <= 0.30 else (Color(1.0, 0.72, 0.14, 1.0) if bool(c["is_boss"]) else Color(0.96, 0.84, 0.22, 1.0))

		var portrait: TextureRect = c["portrait"] as TextureRect
		portrait.texture = d.get("portrait") as Texture2D
