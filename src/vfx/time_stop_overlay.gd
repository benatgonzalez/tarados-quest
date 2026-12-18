class_name TimeStopOverlay
extends CanvasLayer

## OpenGL 3 Compatibility-safe screen overlay for Ñat's Capcom Super-Flash & Time-Stop tint.

const TIME_STOP_SHADER: Shader = preload("res://src/vfx/time_stop_screen.gdshader")

var effect_strength: float = 0.0
var flash_strength: float = 0.0

var _rect: ColorRect = null
var _mat: ShaderMaterial = null
var _flash_timer: float = 0.0
var _flash_duration: float = 0.16
var _stop_hold_timer: float = 0.0
var _stop_fade_timer: float = 0.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.name = "ScreenFXRect"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_rect.visible = false

	_mat = ShaderMaterial.new()
	_mat.shader = TIME_STOP_SHADER
	_mat.set_shader_parameter("effect_strength", 0.0)
	_mat.set_shader_parameter("flash_strength", 0.0)
	_rect.material = _mat
	add_child(_rect)


func play_super_flash(duration: float = 0.16) -> void:
	_flash_duration = maxf(0.04, duration)
	_flash_timer = _flash_duration
	flash_strength = 0.9
	_apply_shader_params()


func play_time_stop(duration: float = 1.10) -> void:
	if _mat != null:
		_mat.set_shader_parameter("tint_color", Color(0.76, 0.84, 1.0, 1.0))
	_stop_hold_timer = maxf(0.05, duration)
	_stop_fade_timer = 0.20
	effect_strength = 0.85
	_apply_shader_params()


func play_rage_tint(duration: float = 2.20, tint: Color = Color(1.18, 0.34, 0.28, 1.0)) -> void:
	if _mat != null:
		_mat.set_shader_parameter("tint_color", tint)
	_stop_hold_timer = maxf(0.05, duration)
	_stop_fade_timer = 0.22
	effect_strength = 0.82
	_apply_shader_params()


func clear_effects() -> void:
	_flash_timer = 0.0
	_stop_hold_timer = 0.0
	_stop_fade_timer = 0.0
	effect_strength = 0.0
	flash_strength = 0.0
	_apply_shader_params()


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		flash_strength = 0.9 * (_flash_timer / _flash_duration)
	else:
		flash_strength = 0.0

	if _stop_hold_timer > 0.0:
		_stop_hold_timer = maxf(0.0, _stop_hold_timer - delta)
		effect_strength = 0.85
	elif _stop_fade_timer > 0.0:
		_stop_fade_timer = maxf(0.0, _stop_fade_timer - delta)
		effect_strength = 0.85 * (_stop_fade_timer / 0.20)
	else:
		effect_strength = 0.0

	_apply_shader_params()


func _apply_shader_params() -> void:
	if _mat != null:
		_mat.set_shader_parameter("effect_strength", effect_strength)
		_mat.set_shader_parameter("flash_strength", flash_strength)
	if _rect != null:
		_rect.visible = effect_strength > 0.005 or flash_strength > 0.005
