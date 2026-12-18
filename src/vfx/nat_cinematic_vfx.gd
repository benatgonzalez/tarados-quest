class_name NatCinematicVFX
extends Node2D

## PixelLab-authored cinematic VFX manager for Ñat's 2s Special & 3s Ultimate (PROCESS_MODE_ALWAYS).

const TEX_NOVA_SHOCKWAVE: Texture2D = preload("res://assets/sprites/vfx/nat/nova_shockwave.png")
const TEX_LIGHT_PILLAR: Texture2D = preload("res://assets/sprites/vfx/nat/light_pillar.png")
const TEX_ARCANE_CLOCK: Texture2D = preload("res://assets/sprites/vfx/nat/arcane_clock_mandala.png")
const TEX_TIME_SHATTER: Texture2D = preload("res://assets/sprites/vfx/nat/time_shatter.png")
const TEX_HEAL_COLUMN: Texture2D = preload("res://assets/sprites/vfx/nat/heal_column.png")
const TEX_SACRED_BEAM: Texture2D = preload("res://assets/sprites/vfx/nat/sacred_beam_sprite.png")

var _canvas_layer: CanvasLayer = null
var _active_sprites: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_layer()


func _ensure_layer() -> CanvasLayer:
	if _canvas_layer == null or not is_instance_valid(_canvas_layer):
		_canvas_layer = CanvasLayer.new()
		_canvas_layer.name = "NatCinematicVFXLayer"
		_canvas_layer.layer = 6
		_canvas_layer.follow_viewport_enabled = true
		_canvas_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_canvas_layer)
	return _canvas_layer


func _make_add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _spawn_strip(
	tex: Texture2D,
	world_pos: Vector2,
	h_frames: int,
	target_scale: Vector2,
	duration: float,
	z_ord: int,
	additive: bool = true,
	bottom_anchor: bool = false,
	loops: int = 1,
	rot_speed: float = 0.0,
	base_alpha: float = 1.0
) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = tex
	sp.hframes = h_frames
	sp.vframes = 1
	sp.frame = 0
	sp.scale = target_scale
	sp.z_index = z_ord
	sp.modulate = Color(1.0, 1.0, 1.0, base_alpha)
	if bottom_anchor:
		sp.centered = false
		var frame_w: float = float(tex.get_width()) / float(h_frames)
		var frame_h: float = float(tex.get_height())
		sp.offset = Vector2(-frame_w * 0.5, -frame_h)
	if additive:
		sp.material = _make_add_mat()
	_ensure_layer().add_child(sp)
	# Positioned after attaching to CanvasLayer (follow_viewport_enabled) so world coords never double-offset by hero position.
	sp.position = world_pos.round()
	_active_sprites.append({
		"node": sp,
		"elapsed": 0.0,
		"duration": maxf(0.1, duration),
		"frames": h_frames,
		"loops": maxi(1, loops),
		"rot_speed": rot_speed,
		"base_scale": target_scale,
		"base_alpha": clampf(base_alpha, 0.0, 1.0),
	})
	return sp


func _spawn_layered(
	tex: Texture2D,
	world_pos: Vector2,
	h_frames: int,
	target_scale: Vector2,
	duration: float,
	z_ord: int,
	bottom_anchor: bool = false,
	loops: int = 1,
	core_alpha: float = 0.94,
	glow_alpha: float = 0.65
) -> void:
	_spawn_strip(tex, world_pos, h_frames, target_scale, duration, z_ord, false, bottom_anchor, loops, 0.0, core_alpha)
	var glow_scale := Vector2(target_scale.x * 1.08, target_scale.y * 1.08)
	_spawn_strip(tex, world_pos, h_frames, glow_scale, duration, z_ord + 1, true, bottom_anchor, loops, 0.0, glow_alpha)


func play_sanctuary_nova(origin: Vector2) -> void:
	_spawn_layered(TEX_NOVA_SHOCKWAVE, origin, 9, Vector2(4.2, 2.1), 1.65, 18, false, 2, 0.92, 0.72)
	for offset_x: float in [-220.0, 0.0, 220.0]:
		var sx: float = 3.2 if is_zero_approx(offset_x) else 2.4
		var sy: float = 3.4 if is_zero_approx(offset_x) else 2.6
		_spawn_layered(TEX_LIGHT_PILLAR, origin + Vector2(offset_x, 12.0), 9, Vector2(sx, sy), 1.60, 52, true, 2, 0.94, 0.70)


func play_arcane_clock(origin: Vector2, duration: float) -> void:
	var center: Vector2 = origin + Vector2(0.0, -145.0)
	# Translucent crisp dial preserves bronze/gold silhouette details while keeping Ñat visible behind it.
	_spawn_strip(TEX_ARCANE_CLOCK, center, 1, Vector2(3.25, 3.25), duration, 10, false, false, 1, 0.85, 0.56)
	_spawn_strip(TEX_ARCANE_CLOCK, center, 1, Vector2(3.45, 3.45), duration, 11, true, false, 1, -0.35, 0.92)


func play_time_shatter(origin: Vector2, allies: Array[Node] = []) -> void:
	var center: Vector2 = origin + Vector2(0.0, -145.0)
	_spawn_layered(TEX_TIME_SHATTER, center, 9, Vector2(5.4, 5.4), 1.15, 62, false, 1, 0.96, 0.80)
	# Dual full-screen golden laser rays blasting left & right
	for sx: float in [5.2, -5.2]:
		var core_beam: Sprite2D = _spawn_strip(TEX_SACRED_BEAM, center, 1, Vector2(sx, 2.3), 0.90, 58, false, false, 1, 0.0, 0.92)
		core_beam.centered = false
		core_beam.offset = Vector2(-18.0, -48.0)
		var glow_beam: Sprite2D = _spawn_strip(TEX_SACRED_BEAM, center, 1, Vector2(sx * 1.04, 2.75), 0.90, 59, true, false, 1, 0.0, 0.75)
		glow_beam.centered = false
		glow_beam.offset = Vector2(-18.0, -48.0)

	for ally: Node in allies:
		if is_instance_valid(ally) and ally is Node2D:
			var ally_pos: Vector2 = (ally as Node2D).global_position
			_spawn_layered(TEX_HEAL_COLUMN, ally_pos + Vector2(0.0, 12.0), 9, Vector2(2.8, 3.0), 1.15, 56, true, 2, 0.95, 0.78)


func clear_all() -> void:
	for entry: Dictionary in _active_sprites:
		var n: Node = entry.get("node") as Node
		if is_instance_valid(n):
			n.queue_free()
	_active_sprites.clear()


func _process(delta: float) -> void:
	var i: int = _active_sprites.size() - 1
	while i >= 0:
		var entry: Dictionary = _active_sprites[i]
		var sp: Sprite2D = entry.get("node") as Sprite2D
		if not is_instance_valid(sp):
			_active_sprites.remove_at(i)
			i -= 1
			continue
		var elapsed: float = float(entry["elapsed"]) + delta
		var dur: float = float(entry["duration"])
		if elapsed >= dur:
			sp.queue_free()
			_active_sprites.remove_at(i)
			i -= 1
			continue
		entry["elapsed"] = elapsed
		var t: float = clampf(elapsed / dur, 0.0, 1.0)
		var total_frames: int = int(entry["frames"])
		if total_frames > 1:
			var loop_t: float = fmod(t * float(entry["loops"]), 1.0)
			sp.frame = clampi(int(floor(loop_t * float(total_frames))), 0, total_frames - 1)
		var rot_spd: float = float(entry["rot_speed"])
		if absf(rot_spd) > 0.001:
			sp.rotation += rot_spd * delta
		var base_alpha: float = float(entry.get("base_alpha", 1.0))
		var fade: float = 1.0 if t < 0.78 else clampf((1.0 - t) / 0.22, 0.0, 1.0)
		sp.modulate.a = base_alpha * fade
		i -= 1
