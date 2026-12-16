class_name HeroFeedbackVfx
extends Node2D

## World-space glorious Level-Up golden aura + rising banner and Item Pickup stat-boost popups.

var _mode: StringName = &"pickup"
var _accent: Color = Color(1.0, 0.88, 0.25, 1.0)
var _duration: float = 1.35
var _elapsed: float = 0.0
var _follow_target: Node2D = null
var _label_box: VBoxContainer = null
var _draw_fx: Node2D = null


static func play_level_up(hero: Node2D, subtitle: String, accent: Color = Color(1.0, 0.88, 0.25, 1.0)) -> void:
	if hero == null or hero.get_parent() == null:
		return
	var fx := HeroFeedbackVfx.new()
	fx._mode = &"level_up"
	fx._accent = accent
	fx._duration = 1.65
	fx._follow_target = hero
	fx.global_position = hero.global_position
	hero.get_parent().add_child(fx)
	var sub_lines: Array[String] = []
	if not subtitle.is_empty():
		sub_lines.append(subtitle)
	fx._build_labels("LEVEL UP!", sub_lines, Color(1.0, 0.94, 0.32, 1.0), 38)
	HitstopManager.add_shake(0.28)


static func play_item_pickup(
	hero: Node2D,
	item_name: String,
	stat_lines: Array[String],
	accent: Color = Color(0.55, 1.0, 0.65, 1.0)
) -> void:
	if hero == null or hero.get_parent() == null:
		return
	var fx := HeroFeedbackVfx.new()
	fx._mode = &"pickup"
	fx._accent = accent
	fx._duration = 1.40
	fx._follow_target = hero
	fx.global_position = hero.global_position
	hero.get_parent().add_child(fx)
	fx._build_labels(item_name.to_upper(), stat_lines, accent, 24)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 46
	_draw_fx = Node2D.new()
	_draw_fx.draw.connect(_on_draw_fx)
	add_child(_draw_fx)
	_spawn_sparkles()


func _build_labels(header: String, lines: Array[String], header_col: Color, header_size: int) -> void:
	_label_box = VBoxContainer.new()
	_label_box.position = Vector2(-190.0, -295.0 if _mode == &"level_up" else -265.0)
	_label_box.custom_minimum_size = Vector2(380.0, 120.0)
	_label_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_label_box)

	var h_lbl := Label.new()
	h_lbl.text = header
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.add_theme_font_size_override("font_size", header_size)
	h_lbl.add_theme_color_override("font_color", header_col)
	h_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08, 1.0))
	h_lbl.add_theme_constant_override("outline_size", 7 if _mode == &"level_up" else 5)
	_label_box.add_child(h_lbl)

	for line: String in lines:
		if line.is_empty():
			continue
		var s_lbl := Label.new()
		s_lbl.text = line
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s_lbl.add_theme_font_size_override("font_size", 22 if _mode == &"level_up" else 20)
		s_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.84, 1.0))
		s_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08, 1.0))
		s_lbl.add_theme_constant_override("outline_size", 5)
		_label_box.add_child(s_lbl)


func _spawn_sparkles() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var p := CPUParticles2D.new()
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.texture = ImageTexture.create_from_image(img)
	p.position = Vector2(0.0, -110.0)
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 28 if _mode == &"level_up" else 14
	p.lifetime = 0.78 if _mode == &"level_up" else 0.52
	p.direction = Vector2.UP
	p.spread = 65.0 if _mode == &"level_up" else 95.0
	p.initial_velocity_min = 140.0
	p.initial_velocity_max = 360.0 if _mode == &"level_up" else 240.0
	p.gravity = Vector2(0.0, -60.0 if _mode == &"level_up" else 180.0)
	p.color = Color(1.0, 0.92, 0.34, 1.0) if _mode == &"level_up" else _accent
	add_child(p)
	p.emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _follow_target != null and is_instance_valid(_follow_target):
		global_position = _follow_target.global_position
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	if _label_box != null:
		_label_box.position.y -= (62.0 if _mode == &"level_up" else 56.0) * delta
		_label_box.modulate.a = 1.0 - clampf((t - 0.62) / 0.38, 0.0, 1.0)
	if _draw_fx != null:
		_draw_fx.queue_redraw()
	if _elapsed >= _duration:
		queue_free()


func _on_draw_fx() -> void:
	if _draw_fx == null:
		return
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var fade: float = 1.0 - clampf((t - 0.45) / 0.55, 0.0, 1.0)

	if _mode == &"level_up":
		# Tall radiant golden aura beam + expanding concentric golden rings around hero
		var beam_w: float = lerpf(156.0, 68.0, t)
		_draw_fx.draw_rect(
			Rect2(-beam_w * 0.5, -360.0, beam_w, 370.0),
			Color(1.0, 0.88, 0.25, 0.34 * fade)
		)
		_draw_fx.draw_rect(
			Rect2(-beam_w * 0.24, -360.0, beam_w * 0.48, 370.0),
			Color(1.0, 0.98, 0.78, 0.48 * fade)
		)
		for ring_i in range(2):
			var rt: float = clampf(t * 1.4 - float(ring_i) * 0.2, 0.0, 1.0)
			if rt <= 0.0:
				continue
			var rx: float = lerpf(42.0, 185.0, rt)
			var ry: float = lerpf(18.0, 68.0, rt)
			var pts := PackedVector2Array()
			for p in range(25):
				var a: float = (float(p) / 24.0) * TAU
				pts.append(Vector2(cos(a) * rx, sin(a) * ry - 12.0))
			_draw_fx.draw_polyline(pts, Color(1.0, 0.92, 0.32, (1.0 - rt) * 0.92), 6.0)
	else:
		# Crisp bright pickup ring around the hero
		var rt: float = clampf(t * 1.6, 0.0, 1.0)
		var rx: float = lerpf(28.0, 118.0, rt)
		var ry: float = lerpf(14.0, 44.0, rt)
		var pts := PackedVector2Array()
		for p in range(21):
			var a: float = (float(p) / 20.0) * TAU
			pts.append(Vector2(cos(a) * rx, sin(a) * ry - 14.0))
		_draw_fx.draw_polyline(pts, Color(_accent.r, _accent.g, _accent.b, (1.0 - rt) * 0.85), 5.0)
