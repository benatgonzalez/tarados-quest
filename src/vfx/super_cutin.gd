class_name SuperCutIn
extends CanvasLayer

## Capcom / Marvel vs. Capcom style diagonal super-portrait cut-in banner (PROCESS_MODE_ALWAYS).

const NAT_PORTRAIT: Texture2D = preload("res://assets/sprites/heroes/nat/portrait.png")

var is_playing: bool = false

var _root: Control = null
var _banner: ColorRect = null
var _top_trim: ColorRect = null
var _bot_trim: ColorRect = null
var _streaks: Array[ColorRect] = []
var _portrait_rect: TextureRect = null
var _title_label: Label = null
var _sub_label: Label = null
var _elapsed: float = 0.0
var _duration: float = 0.85


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)

	_banner = ColorRect.new()
	_banner.color = Color(0.06, 0.14, 0.34, 0.86)
	_banner.size = Vector2(1920.0, 188.0)
	_banner.position = Vector2(0.0, 152.0)
	_root.add_child(_banner)

	var top_trim := ColorRect.new()
	top_trim.color = Color(1.0, 0.86, 0.24, 1.0)
	top_trim.size = Vector2(1920.0, 8.0)
	top_trim.position = Vector2(0.0, 0.0)
	_banner.add_child(top_trim)
	_top_trim = top_trim

	var bot_trim := ColorRect.new()
	bot_trim.color = Color(1.0, 0.86, 0.24, 1.0)
	bot_trim.size = Vector2(1920.0, 8.0)
	bot_trim.position = Vector2(0.0, 180.0)
	_banner.add_child(bot_trim)
	_bot_trim = bot_trim

	# Speed-line streaks
	for i in range(4):
		var streak := ColorRect.new()
		streak.color = Color(1.0, 0.92, 0.45, 0.24 if i % 2 == 0 else 0.14)
		streak.size = Vector2(1920.0, 5.0 if i % 2 == 0 else 9.0)
		streak.position = Vector2(0.0, 26.0 + float(i) * 40.0)
		_banner.add_child(streak)
		_streaks.append(streak)

	_portrait_rect = TextureRect.new()
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.texture = NAT_PORTRAIT
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.size = Vector2(168.0, 168.0)
	_portrait_rect.position = Vector2(-240.0, 10.0)
	_banner.add_child(_portrait_rect)

	_title_label = Label.new()
	_title_label.text = "FASHIONABLY LATE!"
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.42, 1.0))
	_title_label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 1.0))
	_title_label.add_theme_constant_override("outline_size", 8)
	_title_label.add_theme_font_size_override("font_size", 56)
	_title_label.position = Vector2(400.0, 32.0)
	_banner.add_child(_title_label)

	_sub_label = Label.new()
	_sub_label.text = "TIME-STOP + 50% PARTY HEAL"
	_sub_label.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0, 1.0))
	_sub_label.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.16, 1.0))
	_sub_label.add_theme_constant_override("outline_size", 5)
	_sub_label.add_theme_font_size_override("font_size", 28)
	_sub_label.position = Vector2(406.0, 108.0)
	_banner.add_child(_sub_label)


func play_cutin(
	title: String = "FASHIONABLY LATE!",
	subtitle: String = "TIME-STOP + 50% PARTY HEAL",
	duration: float = 0.72,
	portrait: Texture2D = null,
	banner_color: Color = Color(0.06, 0.14, 0.34, 0.86),
	trim_color: Color = Color(1.0, 0.86, 0.24, 1.0),
	title_color: Color = Color(1.0, 0.94, 0.42, 1.0)
) -> void:
	is_playing = true
	_elapsed = 0.0
	_duration = maxf(0.25, duration)
	if _banner != null:
		_banner.color = banner_color
	if _top_trim != null:
		_top_trim.color = trim_color
	if _bot_trim != null:
		_bot_trim.color = trim_color
	for i in range(_streaks.size()):
		_streaks[i].color = Color(trim_color.r, trim_color.g, trim_color.b, 0.24 if i % 2 == 0 else 0.14)
	if _title_label != null:
		_title_label.text = title
		_title_label.add_theme_color_override("font_color", title_color)
	if _sub_label != null:
		_sub_label.text = subtitle
	if _root != null:
		_root.visible = true
		_root.modulate = Color.WHITE
	if _portrait_rect != null:
		_portrait_rect.texture = portrait if portrait != null else NAT_PORTRAIT
		_portrait_rect.position.x = -320.0


func clear_cutin() -> void:
	is_playing = false
	if _root != null:
		_root.visible = false


func _process(delta: float) -> void:
	if not is_playing:
		return
	_elapsed += delta
	if _elapsed >= _duration:
		clear_cutin()
		return
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	if _portrait_rect != null:
		if t < 0.20:
			var enter_t: float = t / 0.20
			_portrait_rect.position.x = lerpf(-320.0, 140.0, 1.0 - pow(1.0 - enter_t, 3.0))
		elif t < 0.80:
			_portrait_rect.position.x = lerpf(140.0, 210.0, (t - 0.20) / 0.60)
		else:
			var exit_t: float = (t - 0.80) / 0.20
			_portrait_rect.position.x = lerpf(210.0, 1960.0, exit_t * exit_t)
	if _root != null:
		_root.modulate.a = 1.0 if t < 0.82 else clampf((1.0 - t) / 0.18, 0.0, 1.0)
