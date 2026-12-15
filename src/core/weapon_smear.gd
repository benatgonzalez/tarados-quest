class_name WeaponSmear
extends Node2D

## Capcom CPS-1 crisp crescent weapon smear arc overlay attached to VisualPivot.

var _active: bool = false
var _elapsed: float = 0.0
var _duration: float = 0.12
var _radius: float = 120.0
var _tint: Color = Color(1.0, 0.94, 0.65, 0.92)
var _offset: Vector2 = Vector2(72.0, -168.0)
var _sweep_down: bool = true


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 20
	visible = false


func play_smear(
	tint: Color = Color(1.0, 0.94, 0.65, 0.92),
	radius: float = 120.0,
	duration: float = 0.12,
	offset: Vector2 = Vector2(72.0, -168.0),
	sweep_down: bool = true
) -> void:
	_tint = tint
	_radius = radius
	_duration = maxf(0.04, duration)
	_offset = offset
	_sweep_down = sweep_down
	_elapsed = 0.0
	_active = true
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _elapsed >= _duration:
		_active = false
		visible = false
		return
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var fade: float = 1.0 - (t * t)
	var start_deg: float = -100.0 if _sweep_down else 100.0
	var end_deg: float = 65.0 if _sweep_down else -65.0
	var sweep_progress: float = clampf(t * 1.45, 0.25, 1.0)
	var cur_end_deg: float = lerpf(start_deg, end_deg, sweep_progress)
	var cur_start_deg: float = lerpf(start_deg, end_deg, maxf(0.0, sweep_progress - 0.72))

	var outer_poly: PackedVector2Array = _build_crescent(cur_start_deg, cur_end_deg, _radius, _radius * 0.56, 16)
	if outer_poly.size() >= 3:
		var outer_col: Color = _tint
		outer_col.a *= fade
		draw_colored_polygon(outer_poly, outer_col)

	var inner_poly: PackedVector2Array = _build_crescent(cur_start_deg, cur_end_deg, _radius * 0.95, _radius * 0.74, 16)
	if inner_poly.size() >= 3:
		var inner_col: Color = Color(1.0, 1.0, 1.0, 0.95 * fade)
		draw_colored_polygon(inner_poly, inner_col)


func _build_crescent(start_deg: float, end_deg: float, outer_r: float, inner_r: float, steps: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(steps + 1):
		var frac: float = float(i) / float(steps)
		var ang: float = deg_to_rad(lerpf(start_deg, end_deg, frac))
		var p: Vector2 = _offset + Vector2(cos(ang), sin(ang)) * outer_r
		pts.append(p.round())
	for i in range(steps, -1, -1):
		var frac: float = float(i) / float(steps)
		var ang: float = deg_to_rad(lerpf(start_deg, end_deg, frac))
		var p: Vector2 = _offset + Vector2(cos(ang), sin(ang)) * inner_r
		pts.append(p.round())
	return pts
