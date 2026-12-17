class_name SuperCinemaOverlay
extends CanvasLayer
const GameAudio: GDScript = preload("res://src/autoload/audio_manager.gd")

## Full-screen 1991 CPS-1 arcade super-freeze overlay for hero Specials (35 MP) and Ultimates (100 MP).

var _title: String = ""
var _accent: Color = Color(1.0, 0.88, 0.28, 1.0)
var _is_ultimate: bool = false
var _duration: float = 0.72
var _elapsed: float = 0.0
var _draw_node: Node2D = null
var _title_label: Label = null


static func trigger(hero: Node2D, title: String, accent: Color, is_ultimate: bool) -> SuperCinemaOverlay:
	if hero == null or hero.get_tree() == null:
		return null
	var freeze_sec: float = 1.15 if is_ultimate else 0.55
	for enemy: Node in hero.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_method("freeze_in_time"):
			enemy.call("freeze_in_time", freeze_sec)

	var overlay := SuperCinemaOverlay.new()
	overlay._title = title
	overlay._accent = accent
	overlay._is_ultimate = is_ultimate
	overlay._duration = 1.25 if is_ultimate else 0.68
	hero.get_tree().root.add_child(overlay)
	if is_ultimate:
		GameAudio.duck_bgm(1.4, -10.0)
		GameAudio.play_sfx(&"super_freeze", 1.0, 0.0, 200)
	else:
		GameAudio.duck_bgm(0.65, -6.0)
		GameAudio.play_sfx(&"special_burst", 0.5, 0.03, 150)
	return overlay


func _ready() -> void:
	layer = 14
	_draw_node = Node2D.new()
	_draw_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_draw_node.draw.connect(_on_draw_fx)
	add_child(_draw_node)

	_title_label = Label.new()
	_title_label.text = _title
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.position = Vector2(0.0, 148.0 if _is_ultimate else 196.0)
	_title_label.size = Vector2(1920.0, 96.0)
	_title_label.add_theme_font_size_override("font_size", 58 if _is_ultimate else 38)
	_title_label.add_theme_color_override("font_color", _accent)
	_title_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 1.0))
	_title_label.add_theme_constant_override("outline_size", 10 if _is_ultimate else 7)
	add_child(_title_label)
	_draw_node.queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	if _title_label != null:
		var slide_in: float = clampf(_elapsed / 0.14, 0.0, 1.0)
		var fade_out: float = 1.0 - clampf((t - 0.72) / 0.28, 0.0, 1.0)
		_title_label.position.x = lerpf(-220.0, 0.0, 1.0 - pow(1.0 - slide_in, 3.0))
		_title_label.modulate.a = fade_out
	if _draw_node != null:
		_draw_node.queue_redraw()
	if _elapsed >= _duration:
		queue_free()


func _on_draw_fx() -> void:
	if _draw_node == null:
		return
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var fade: float = sin(minf(t * 2.2, 1.0) * PI * 0.5) * (1.0 - clampf((t - 0.70) / 0.30, 0.0, 1.0))

	# Dramatic darkened screen wash
	var bg_alpha: float = (0.58 if _is_ultimate else 0.28) * fade
	_draw_node.draw_rect(Rect2(0.0, 0.0, 1920.0, 1080.0), Color(0.03, 0.02, 0.08, bg_alpha))

	var center := Vector2(960.0, 540.0)
	if _is_ultimate:
		# Full-screen CPS-1 speedlines + glowing horizontal super cut-in band
		var band_h: float = lerpf(260.0, 150.0, t)
		_draw_node.draw_rect(
			Rect2(0.0, center.y - band_h * 0.5, 1920.0, band_h),
			Color(_accent.r, _accent.g, _accent.b, 0.22 * fade)
		)
		var ray_count: int = 24
		for i in range(ray_count):
			var angle: float = (float(i) / float(ray_count)) * TAU + _elapsed * 0.85
			var inner: Vector2 = center + Vector2(cos(angle), sin(angle)) * (180.0 + t * 140.0)
			var outer: Vector2 = center + Vector2(cos(angle), sin(angle)) * 1240.0
			var ray_col := Color(_accent.r, _accent.g, _accent.b, (0.55 if i % 2 == 0 else 0.28) * fade)
			_draw_node.draw_line(inner, outer, ray_col, 8.0 if i % 2 == 0 else 4.0)

		# Massive expanding full-screen shockwave rings
		for r_idx in range(3):
			var rt: float = clampf(t * 1.35 - float(r_idx) * 0.16, 0.0, 1.0)
			if rt <= 0.0:
				continue
			var rx: float = lerpf(120.0, 1280.0, rt)
			var ry: float = lerpf(80.0, 760.0, rt)
			var ring_col := Color(1.0, 0.96, 0.82, (1.0 - rt) * 0.85) if r_idx == 0 else Color(_accent.r, _accent.g, _accent.b, (1.0 - rt) * 0.72)
			var pts := PackedVector2Array()
			for p in range(33):
				var a: float = (float(p) / 32.0) * TAU
				pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
			_draw_node.draw_polyline(pts, ring_col, 10.0 if r_idx == 0 else 6.0)

		# Brief white peak flash right before shatter impact
		if _elapsed < 0.14:
			var flash_a: float = (1.0 - _elapsed / 0.14) * 0.55
			_draw_node.draw_rect(Rect2(0.0, 0.0, 1920.0, 1080.0), Color(1.0, 0.98, 0.90, flash_a))
	else:
		# Big Special shockwave pulse + starburst lines
		var rt: float = clampf(t * 1.25, 0.0, 1.0)
		var rx: float = lerpf(90.0, 620.0, rt)
		var ry: float = lerpf(56.0, 340.0, rt)
		var pts := PackedVector2Array()
		for p in range(25):
			var a: float = (float(p) / 24.0) * TAU
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		_draw_node.draw_polyline(pts, Color(_accent.r, _accent.g, _accent.b, (1.0 - rt) * 0.82), 8.0)
		for i in range(12):
			var a: float = (float(i) / 12.0) * TAU + _elapsed * 1.5
			var p0: Vector2 = center + Vector2(cos(a), sin(a)) * 120.0
			var p1: Vector2 = center + Vector2(cos(a), sin(a)) * (320.0 + rt * 260.0)
			_draw_node.draw_line(p0, p1, Color(_accent.r, _accent.g, _accent.b, 0.45 * fade), 5.0)
