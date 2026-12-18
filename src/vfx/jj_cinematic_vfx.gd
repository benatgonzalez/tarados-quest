class_name JjCinematicVFX
extends Node2D

## PixelLab-authored cinematic VFX manager for JJ's 2.0s Special & 3.0s Ultimate (PROCESS_MODE_ALWAYS).

const TEX_WHIRLWIND_VORTEX: Texture2D = preload("res://assets/sprites/vfx/jj/whirlwind_vortex.png")
const TEX_SHOUT_RUNE_RING: Texture2D = preload("res://assets/sprites/vfx/jj/shout_rune_ring.png")
const TEX_SUNDIAL_CREST: Texture2D = preload("res://assets/sprites/vfx/jj/sundial_crest.png")
const TEX_CRIMSON_AXE_WAVE: Texture2D = preload("res://assets/sprites/vfx/jj/crimson_axe_wave.png")
const TEX_SEISMIC_PILLAR: Texture2D = preload("res://assets/sprites/vfx/jj/seismic_pillar.png")
const TEX_RAMPAGE_SHATTER: Texture2D = preload("res://assets/sprites/vfx/jj/rampage_shatter.png")

var _canvas_layer: CanvasLayer = null
var _active_sprites: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_layer()


func _ensure_layer() -> CanvasLayer:
	if _canvas_layer == null or not is_instance_valid(_canvas_layer):
		_canvas_layer = CanvasLayer.new()
		_canvas_layer.name = "JjCinematicVFXLayer"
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
	base_alpha: float = 1.0,
	vel: Vector2 = Vector2.ZERO,
	flip_h: bool = false
) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = tex
	sp.hframes = h_frames
	sp.vframes = 1
	sp.frame = 0
	sp.scale = target_scale
	sp.z_index = z_ord
	sp.flip_h = flip_h
	sp.modulate = Color(1.0, 1.0, 1.0, base_alpha)
	if bottom_anchor:
		sp.centered = false
		var frame_w: float = float(tex.get_width()) / float(h_frames)
		var frame_h: float = float(tex.get_height())
		sp.offset = Vector2(-frame_w * 0.5, -frame_h)
	if additive:
		sp.material = _make_add_mat()
	_ensure_layer().add_child(sp)
	# Positioned after attaching to CanvasLayer (follow_viewport_enabled) so world coords never double-offset.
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
		"vel": vel,
		"pos": world_pos,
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
	glow_alpha: float = 0.68,
	vel: Vector2 = Vector2.ZERO,
	flip_h: bool = false
) -> void:
	_spawn_strip(tex, world_pos, h_frames, target_scale, duration, z_ord, false, bottom_anchor, loops, 0.0, core_alpha, vel, flip_h)
	var glow_scale := Vector2(target_scale.x * 1.08, target_scale.y * 1.08)
	_spawn_strip(tex, world_pos, h_frames, glow_scale, duration, z_ord + 1, true, bottom_anchor, loops, 0.0, glow_alpha, vel, flip_h)


func play_dragon_shout_whirlwind(origin: Vector2) -> void:
	# Ground shout-rune shockwave + spinning crimson/steel axe-wind vortex around JJ
	_spawn_layered(TEX_SHOUT_RUNE_RING, origin + Vector2(0.0, 8.0), 9, Vector2(4.0, 1.8), 1.65, 16, false, 2, 0.92, 0.72)
	_spawn_layered(TEX_WHIRLWIND_VORTEX, origin + Vector2(0.0, -148.0), 9, Vector2(3.6, 2.2), 1.60, 48, false, 2, 0.90, 0.78)


func play_sundial_crest(origin: Vector2, duration: float) -> void:
	var center: Vector2 = origin + Vector2(0.0, -160.0)
	_spawn_strip(TEX_SUNDIAL_CREST, center, 1, Vector2(2.6, 2.6), duration, 10, false, false, 1, 0.65, 0.72)
	_spawn_strip(TEX_SUNDIAL_CREST, center, 1, Vector2(2.8, 2.8), duration, 11, true, false, 1, -0.45, 0.85)


func play_rampage_cyclone(origin: Vector2, enemies: Array[Node] = []) -> void:
	var center: Vector2 = origin + Vector2(0.0, -140.0)
	# Full-screen crimson shatter burst + expanding rune shockwave
	_spawn_layered(TEX_RAMPAGE_SHATTER, center, 9, Vector2(5.8, 5.8), 1.15, 62, false, 1, 0.96, 0.82)
	_spawn_layered(TEX_SHOUT_RUNE_RING, origin + Vector2(0.0, 10.0), 9, Vector2(6.5, 2.8), 1.15, 20, false, 1, 0.90, 0.75)

	# Massive left & right crimson axe-slash waves tearing across the entire 1920px lane
	_spawn_layered(TEX_CRIMSON_AXE_WAVE, center + Vector2(80.0, 0.0), 9, Vector2(3.6, 3.6), 1.05, 58, false, 2, 0.96, 0.85, Vector2(920.0, 0.0), false)
	_spawn_layered(TEX_CRIMSON_AXE_WAVE, center + Vector2(-80.0, 0.0), 9, Vector2(3.6, 3.6), 1.05, 58, false, 2, 0.96, 0.85, Vector2(-920.0, 0.0), true)

	# Seismic crimson pillars erupting across the arena and under enemies
	var pillar_positions: Array[Vector2] = [
		origin + Vector2(-360.0, 12.0),
		origin + Vector2(360.0, 12.0),
	]
	for enemy: Node in enemies:
		if is_instance_valid(enemy) and enemy is Node2D:
			pillar_positions.append((enemy as Node2D).global_position + Vector2(0.0, 10.0))
	var spawned_count: int = 0
	for p_pos: Vector2 in pillar_positions:
		if spawned_count >= 7:
			break
		_spawn_layered(TEX_SEISMIC_PILLAR, p_pos, 9, Vector2(2.4, 3.2), 1.10, 52, true, 1, 0.94, 0.78)
		spawned_count += 1


func clear_all() -> void:
	for entry: Dictionary in _active_sprites:
		var sp: Sprite2D = entry["node"] as Sprite2D
		if is_instance_valid(sp):
			sp.queue_free()
	_active_sprites.clear()


func _process(delta: float) -> void:
	for i in range(_active_sprites.size() - 1, -1, -1):
		var entry: Dictionary = _active_sprites[i]
		var sp: Sprite2D = entry["node"] as Sprite2D
		if not is_instance_valid(sp):
			_active_sprites.remove_at(i)
			continue
		var elapsed: float = float(entry["elapsed"]) + delta
		entry["elapsed"] = elapsed
		var duration: float = float(entry["duration"])
		var t: float = clampf(elapsed / duration, 0.0, 1.0)
		var total_frames: int = int(entry["frames"])
		var loops: int = int(entry["loops"])
		if total_frames > 1:
			var loop_t: float = fmod(t * float(loops), 1.0)
			if t >= 1.0:
				loop_t = 0.999
			sp.frame = clampi(int(floor(loop_t * float(total_frames))), 0, total_frames - 1)
		var rot_speed: float = float(entry["rot_speed"])
		if not is_zero_approx(rot_speed):
			sp.rotation += rot_speed * delta
		var vel: Vector2 = entry["vel"] as Vector2
		if vel != Vector2.ZERO:
			var next_pos: Vector2 = (entry["pos"] as Vector2) + vel * delta
			entry["pos"] = next_pos
			sp.position = next_pos.round()
		var fade_in: float = clampf(t / 0.12, 0.0, 1.0)
		var fade_out: float = 1.0 - clampf((t - 0.72) / 0.28, 0.0, 1.0)
		var base_alpha: float = float(entry["base_alpha"])
		sp.modulate.a = base_alpha * fade_in * fade_out
		if elapsed >= duration:
			sp.queue_free()
			_active_sprites.remove_at(i)
