class_name ArcadeUITheme
extends RefCounted

## Shared 1991 Capcom CPS-1 style UI builders (Nearest filtering, crisp pixel outlines, gold/crimson panels).

const GOLD_BORDER := Color(0.88, 0.70, 0.24, 1.0)
const CRIMSON_BORDER := Color(0.86, 0.22, 0.18, 1.0)
const PANEL_BG := Color(0.06, 0.05, 0.11, 0.94)
const PANEL_INNER := Color(0.09, 0.07, 0.16, 0.96)
const OUTLINE_DARK := Color(0.03, 0.02, 0.05, 1.0)

const PLAYER_COLORS: Array[Color] = [
	Color(0.28, 0.68, 1.0, 1.0),
	Color(1.0, 0.36, 0.30, 1.0),
	Color(0.32, 0.90, 0.44, 1.0),
	Color(1.0, 0.82, 0.24, 1.0),
]


static func make_bordered_panel(
	pos: Vector2,
	panel_size: Vector2,
	border_color: Color = GOLD_BORDER,
	bg_color: Color = PANEL_BG,
	border_px: float = 4.0
) -> ColorRect:
	var outer := ColorRect.new()
	outer.position = pos
	outer.size = panel_size
	outer.color = border_color
	outer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var inner := ColorRect.new()
	inner.name = "Inner"
	inner.position = Vector2(border_px, border_px)
	inner.size = Vector2(maxf(4.0, panel_size.x - border_px * 2.0), maxf(4.0, panel_size.y - border_px * 2.0))
	inner.color = bg_color
	inner.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(inner)
	return outer


static func make_label(
	text_val: String,
	pos: Vector2,
	lbl_size: Vector2,
	font_px: int = 24,
	color: Color = Color.WHITE,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	outline_px: int = 5
) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.size = lbl_size
	lbl.text = text_val
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_px)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", OUTLINE_DARK)
	lbl.add_theme_constant_override("outline_size", outline_px)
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


static func get_player_color(player_index: int) -> Color:
	return PLAYER_COLORS[clampi(player_index, 0, PLAYER_COLORS.size() - 1)]
