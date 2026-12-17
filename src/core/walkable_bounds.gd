@tool
class_name WalkableBounds
extends Node2D

## Editor-editable top/bottom walkbox boundary curves per street section.
## Drag WalkableTopEdge and WalkableBottomEdge points in Godot's 2D editor; hidden automatically at runtime.

@export var default_min_y: float = 780.0
@export var default_max_y: float = 1008.0

@onready var top_edge: Line2D = get_node_or_null("WalkableTopEdge") as Line2D
@onready var bottom_edge: Line2D = get_node_or_null("WalkableBottomEdge") as Line2D


func _ready() -> void:
	if not Engine.is_editor_hint():
		visible = false


func get_bounds_y(world_x: float) -> Vector2:
	var min_y: float = _sample_line_y(top_edge, world_x, default_min_y)
	var max_y: float = _sample_line_y(bottom_edge, world_x, default_max_y)
	if max_y < min_y + 32.0:
		max_y = min_y + 32.0
	return Vector2(min_y, max_y)


func clamp_y(world_x: float, y: float) -> float:
	var bounds: Vector2 = get_bounds_y(world_x)
	return clampf(y, bounds.x, bounds.y)


func _sample_line_y(line: Line2D, world_x: float, fallback: float) -> float:
	if line == null or line.points.is_empty():
		return fallback
	var local_x: float = world_x - (global_position.x + line.position.x)
	var y_offset: float = global_position.y + line.position.y
	var pts: PackedVector2Array = line.points
	if pts.size() == 1:
		return pts[0].y + y_offset

	# Points are authored left-to-right; handle unsorted safety cleanly
	if local_x <= pts[0].x:
		return pts[0].y + y_offset
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if local_x <= b.x:
			var span: float = b.x - a.x
			if absf(span) <= 0.001:
				return b.y + y_offset
			var t: float = clampf((local_x - a.x) / span, 0.0, 1.0)
			return lerpf(a.y, b.y, t) + y_offset
	return pts[pts.size() - 1].y + y_offset
