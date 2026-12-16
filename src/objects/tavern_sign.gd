class_name TavernSign
extends Node2D

## Crisp CPS-1 hanging wooden tavern signboard with brass chains, carved plank, and warm gold lettering.

@export var sign_text: String = "ZIABOGA"
@export var sign_width: float = 240.0
@export var sign_height: float = 54.0
@export var font_size: int = 26

var _flicker_t: float = 0.0
var _glow_left: ColorRect = null
var _glow_right: ColorRect = null


func _ready() -> void:
	_build_sign()


func _build_sign() -> void:
	for child: Node in get_children():
		child.queue_free()

	var half_w: float = sign_width * 0.5

	# Brass hanging chains
	for cx: float in [-half_w + 26.0, half_w - 30.0]:
		var chain := ColorRect.new()
		chain.position = Vector2(cx, -24.0)
		chain.size = Vector2(5.0, 26.0)
		chain.color = Color(0.28, 0.22, 0.18, 1.0)
		add_child(chain)

	# Dark iron outer outline
	var outer := ColorRect.new()
	outer.position = Vector2(-half_w, 0.0)
	outer.size = Vector2(sign_width, sign_height)
	outer.color = Color(0.09, 0.06, 0.08, 0.96)
	add_child(outer)

	# Carved oak trim
	var oak := ColorRect.new()
	oak.position = Vector2(-half_w + 4.0, 4.0)
	oak.size = Vector2(sign_width - 8.0, sign_height - 8.0)
	oak.color = Color(0.36, 0.20, 0.11, 1.0)
	add_child(oak)

	# Recessed dark tavern board
	var inner := ColorRect.new()
	inner.position = Vector2(-half_w + 8.0, 8.0)
	inner.size = Vector2(sign_width - 16.0, sign_height - 16.0)
	inner.color = Color(0.14, 0.08, 0.07, 1.0)
	add_child(inner)

	# Corner brass studs / warm flicker pips
	_glow_left = ColorRect.new()
	_glow_left.position = Vector2(-half_w + 11.0, sign_height * 0.5 - 3.0)
	_glow_left.size = Vector2(6.0, 6.0)
	_glow_left.color = Color(1.0, 0.78, 0.28, 0.95)
	add_child(_glow_left)

	_glow_right = ColorRect.new()
	_glow_right.position = Vector2(half_w - 17.0, sign_height * 0.5 - 3.0)
	_glow_right.size = Vector2(6.0, 6.0)
	_glow_right.color = Color(1.0, 0.78, 0.28, 0.95)
	add_child(_glow_right)

	# Crisp drop-shadow + warm gold arcade title
	var shadow := Label.new()
	shadow.position = Vector2(-half_w + 12.0, 10.0)
	shadow.size = Vector2(sign_width - 20.0, sign_height - 14.0)
	shadow.text = sign_text
	shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shadow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shadow.add_theme_font_size_override("font_size", font_size)
	shadow.add_theme_color_override("font_color", Color(0.06, 0.03, 0.04, 0.95))
	add_child(shadow)

	var label := Label.new()
	label.position = Vector2(-half_w + 10.0, 8.0)
	label.size = Vector2(sign_width - 20.0, sign_height - 14.0)
	label.text = sign_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))
	add_child(label)


func _process(delta: float) -> void:
	_flicker_t += delta
	var a: float = 0.72 + 0.28 * sin(_flicker_t * 6.5 + position.x * 0.01)
	if _glow_left != null:
		_glow_left.color.a = a
	if _glow_right != null:
		_glow_right.color.a = a
