class_name ArcadeUITheme
extends RefCounted

## 1991 Capcom CPS-1 (Knights of the Round / Portugalete) Medieval Stone & Brass UI builders.
## Uses PixelLab pixel fonts + 9-slice stone/brass/crimson panels, portrait bezels, dividers, and cursors.

const GOLD_BORDER := Color(0.88, 0.70, 0.24, 1.0)
const CRIMSON_BORDER := Color(0.86, 0.22, 0.18, 1.0)
const PANEL_BG := Color(0.07, 0.06, 0.12, 0.94)
const PANEL_INNER := Color(0.09, 0.08, 0.16, 0.96)
const OUTLINE_DARK := Color(0.04, 0.02, 0.06, 1.0)

const DISPLAY_FONT: Font = preload("res://assets/fonts/display_medieval.ttf")
const UI_FONT: Font = preload("res://assets/fonts/ui_arcade.ttf")

const TEX_STONE_PANEL: Texture2D = preload("res://assets/sprites/ui/panel_stone_brass.png")
const TEX_CRIMSON_PANEL: Texture2D = preload("res://assets/sprites/ui/panel_crimson_gold.png")
const TEX_PORTRAIT_FRAME: Texture2D = preload("res://assets/sprites/ui/frame_portrait.png")
const TEX_TITLE_BANNER: Texture2D = preload("res://assets/sprites/ui/title_banner_ornate.png")
const TEX_GEORGE_LOCKED: Texture2D = preload("res://assets/sprites/ui/george_locked_crest.png")
const TEX_GAUNTLET_CURSOR: Texture2D = preload("res://assets/sprites/ui/gauntlet_cursor.png")
const TEX_GO_SHIELD: Texture2D = preload("res://assets/sprites/ui/go_shield_arrow.png")
const TEX_DIVIDER: Texture2D = preload("res://assets/sprites/ui/divider_brass_ornate.png")
const TEX_BAR_FRAME: Texture2D = preload("res://assets/sprites/ui/bar_frame_iron_brass.png")
const TEX_CHEVRON_LEFT: Texture2D = preload("res://assets/sprites/ui/chevron_left.png")
const TEX_CHEVRON_RIGHT: Texture2D = preload("res://assets/sprites/ui/chevron_right.png")
const TEX_STAR_MEDIEVAL: Texture2D = preload("res://assets/sprites/ui/star_medieval.png")

const PLAYER_COLORS: Array[Color] = [
	Color(0.28, 0.68, 1.0, 1.0),
	Color(1.0, 0.36, 0.30, 1.0),
	Color(0.32, 0.90, 0.44, 1.0),
	Color(1.0, 0.82, 0.24, 1.0),
]


static func make_ninepatch_panel(
	pos: Vector2,
	panel_size: Vector2,
	tex: Texture2D = TEX_STONE_PANEL,
	patch_margin: int = 56,
	border_scale: float = 0.5,
	tint: Color = Color.WHITE
) -> Control:
	var root := Control.new()
	root.position = pos
	root.size = panel_size
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var safe_scale: float = maxf(0.25, border_scale)
	var np := NinePatchRect.new()
	np.name = "FrameNinePatch"
	np.texture = tex
	np.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	np.position = Vector2.ZERO
	np.size = Vector2(roundf(panel_size.x / safe_scale), roundf(panel_size.y / safe_scale))
	np.scale = Vector2(safe_scale, safe_scale)
	np.patch_margin_left = patch_margin
	np.patch_margin_right = patch_margin
	np.patch_margin_top = patch_margin
	np.patch_margin_bottom = patch_margin
	np.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	np.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	np.modulate = tint
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(np)
	return root


static func make_bordered_panel(
	pos: Vector2,
	panel_size: Vector2,
	border_color: Color = GOLD_BORDER,
	_bg_color: Color = PANEL_BG,
	border_px: float = 4.0
) -> Control:
	var is_crimson: bool = border_color.r > 0.72 and border_color.g < 0.35 and border_color.b < 0.35
	var tex: Texture2D = TEX_CRIMSON_PANEL if is_crimson else TEX_STONE_PANEL
	var margin: int = 48 if is_crimson else 56
	var b_scale: float = clampf(border_px / 8.0, 0.35, 0.85)
	if panel_size.y <= 84.0 or panel_size.x <= 260.0:
		b_scale = minf(b_scale, 0.38)
	var root := make_ninepatch_panel(pos, panel_size, tex, margin, b_scale, Color.WHITE)

	# Subtle colored rim accent when a player-specific or custom color is requested.
	if border_color != GOLD_BORDER and not is_crimson:
		var accent := ColorRect.new()
		accent.name = "AccentPip"
		accent.position = Vector2(10.0, 4.0)
		accent.size = Vector2(maxf(8.0, panel_size.x - 20.0), 3.0)
		accent.color = border_color
		accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(accent)
	return root


static func make_crimson_plaque(pos: Vector2, panel_size: Vector2, border_scale: float = 0.45) -> Control:
	return make_ninepatch_panel(pos, panel_size, TEX_CRIMSON_PANEL, 48, border_scale, Color.WHITE)


static func make_label(
	text_val: String,
	pos: Vector2,
	lbl_size: Vector2,
	font_px: int = 24,
	color: Color = Color.WHITE,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	outline_px: int = 5,
	use_display_font: bool = false
) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.size = lbl_size
	lbl.text = text_val
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chosen_font: Font = DISPLAY_FONT if (use_display_font or font_px >= 34) else UI_FONT
	if chosen_font != null:
		lbl.add_theme_font_override("font", chosen_font)
	lbl.add_theme_font_size_override("font_size", font_px)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", OUTLINE_DARK)
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.04, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


static func make_pixel_texture(
	tex: Texture2D,
	pos: Vector2,
	rect_size: Vector2,
	keep_aspect: bool = true
) -> TextureRect:
	var tr := TextureRect.new()
	tr.position = pos
	tr.size = rect_size
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep_aspect else TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func make_portrait_box(
	tex: Texture2D,
	pos: Vector2,
	box_size: Vector2,
	accent_color: Color = GOLD_BORDER
) -> Control:
	var root := Control.new()
	root.position = pos
	root.size = box_size
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var pad: float = maxf(6.0, roundf(box_size.x * 0.10))
	var bg := ColorRect.new()
	bg.name = "PortraitBg"
	bg.position = Vector2(pad * 0.6, pad * 0.6)
	bg.size = Vector2(box_size.x - pad * 1.2, box_size.y - pad * 1.2)
	bg.color = Color(0.08, 0.07, 0.14, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var portrait := make_pixel_texture(tex, Vector2(pad, pad), Vector2(box_size.x - pad * 2.0, box_size.y - pad * 2.0))
	portrait.name = "PortraitTexture"
	root.add_child(portrait)

	var frame_scale: float = clampf(box_size.x / 320.0, 0.30, 0.70)
	var bezel := make_ninepatch_panel(Vector2.ZERO, box_size, TEX_PORTRAIT_FRAME, 44, frame_scale, Color.WHITE)
	bezel.name = "PortraitBezel"
	root.add_child(bezel)

	if accent_color != GOLD_BORDER:
		var gem := ColorRect.new()
		gem.position = Vector2(box_size.x * 0.5 - 16.0, box_size.y - 5.0)
		gem.size = Vector2(32.0, 4.0)
		gem.color = accent_color
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(gem)

	return root


static func make_divider(pos: Vector2, width: float, height: float = 34.0) -> TextureRect:
	var tr := make_pixel_texture(TEX_DIVIDER, pos, Vector2(width, height), true)
	tr.name = "OrnateDivider"
	return tr


static func make_cursor_arrow(pos: Vector2, icon_size: Vector2 = Vector2(54.0, 30.0)) -> TextureRect:
	var tr := make_pixel_texture(TEX_GAUNTLET_CURSOR, pos, icon_size, true)
	tr.name = "GauntletCursor"
	return tr


static func make_chevron(is_right: bool, pos: Vector2, icon_size: Vector2 = Vector2(28.0, 28.0)) -> TextureRect:
	return make_pixel_texture(TEX_CHEVRON_RIGHT if is_right else TEX_CHEVRON_LEFT, pos, icon_size, true)


static func make_medieval_bar(pos: Vector2, bar_size: Vector2, fill_color: Color) -> Dictionary:
	var root := Control.new()
	root.position = pos
	root.size = bar_size
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var pad_x: float = roundf(bar_size.x * 0.13)
	var pad_y: float = roundf(bar_size.y * 0.30)
	var inner_w: float = maxf(16.0, bar_size.x - pad_x * 2.0)
	var inner_h: float = maxf(8.0, bar_size.y - pad_y * 2.0)

	var groove := ColorRect.new()
	groove.position = Vector2(pad_x, pad_y)
	groove.size = Vector2(inner_w, inner_h)
	groove.color = Color(0.08, 0.05, 0.10, 0.95)
	groove.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(groove)

	var fill := ColorRect.new()
	fill.position = Vector2(pad_x, pad_y)
	fill.size = Vector2(inner_w, inner_h)
	fill.color = fill_color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)

	var bezel := make_pixel_texture(TEX_BAR_FRAME, Vector2.ZERO, bar_size, false)
	root.add_child(bezel)

	return {
		"root": root,
		"fill": fill,
		"max_fill_w": inner_w,
	}


static func get_player_color(player_index: int) -> Color:
	return PLAYER_COLORS[clampi(player_index, 0, PLAYER_COLORS.size() - 1)]
