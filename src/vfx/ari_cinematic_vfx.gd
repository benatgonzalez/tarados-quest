class_name AriCinematicVFX
extends Node2D

## PixelLab-authored cinematic VFX manager for Ari's 2.0s Special & 3.0s Ultimate (PROCESS_MODE_ALWAYS).

const TEX_STRAY_PACK_RING: Texture2D = preload("res://assets/sprites/vfx/ari/stray_pack_ring.png")
const TEX_EMERALD_WAVE: Texture2D = preload("res://assets/sprites/vfx/ari/emerald_whirlwind_wave.png")
const TEX_PAW_CLAW_BURST: Texture2D = preload("res://assets/sprites/vfx/ari/paw_claw_burst.png")
const TEX_DAGGER_X_WAVE: Texture2D = preload("res://assets/sprites/vfx/ari/dagger_x_slash_wave.png")
const TEX_PYRO_PILLAR: Texture2D = preload("res://assets/sprites/vfx/ari/pyro_flame_pillar.png")
const TEX_PYRO_SHATTER: Texture2D = preload("res://assets/sprites/vfx/ari/pyro_ember_shatter.png")

var _canvas_layer: CanvasLayer = null
var _active_sprites: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_layer()


func _ensure_layer() -> CanvasLayer:
	if _canvas_layer == null or not is_instance_valid(_canvas_layer):
		_canvas_layer = CanvasLayer.new()
		_canvas_layer.name = "AriCinematicVFXLayer"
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
	glow_alpha: float = 0.65,
	rot_speed: float = 0.0
) -> void:
	_spawn_strip(tex, world_pos, h_frames, target_scale, duration, z_ord, false, bottom_anchor, loops, rot_speed, core_alpha)
	var glow_scale := Vector2(target_scale.x * 1.08, target_scale.y * 1.08)
	_spawn_strip(tex, world_pos, h_frames, glow_scale, duration, z_ord + 1, true, bottom_anchor, loops, rot_speed, glow_alpha)


func play_stray_pack_scatter(origin: Vector2, hit_positions: Array[Vector2] = []) -> void:
	# 1. Ground-plane emerald-silver whirlwind shockwave
	_spawn_layered(TEX_EMERALD_WAVE, origin + Vector2(0.0, -10.0), 9, Vector2(3.8, 2.2), 1.65, 16, false, 2, 0.94, 0.72)
	# 2. 360-degree orbiting stray cat & dog pack stampede ring
	_spawn_strip(TEX_STRAY_PACK_RING, origin + Vector2(0.0, -96.0), 9, Vector2(3.1, 2.5), 1.72, 48, false, false, 3, 1.25, 0.98)
	# 3. Sharp paw-claw impact bursts on every enemy caught in the scatter
	for pos: Vector2 in hit_positions:
		_spawn_layered(TEX_PAW_CLAW_BURST, pos + Vector2(0.0, -132.0), 9, Vector2(2.3, 2.3), 0.90, 56, false, 1, 0.96, 0.75)


func play_dagger_x_cross(origin: Vector2) -> void:
	var center: Vector2 = origin + Vector2(0.0, -162.0)
	_spawn_layered(TEX_DAGGER_X_WAVE, center, 9, Vector2(4.4, 4.4), 1.15, 58, false, 1, 0.96, 0.82)


func play_pyro_concert_eruption(origin: Vector2, enemy_positions: Array[Vector2] = []) -> void:
	# Full-lane towering Rammstein pyrotechnic flame pillars across the 1920px stage
	var pillar_offsets: Array[Dictionary] = [
		{"dx": -720.0, "dy": -16.0, "sx": 2.9, "sy": 3.5, "z": 18},
		{"dx": -480.0, "dy": 14.0, "sx": 3.2, "sy": 4.0, "z": 24},
		{"dx": -230.0, "dy": -8.0, "sx": 3.5, "sy": 4.4, "z": 28},
		{"dx": 0.0, "dy": 18.0, "sx": 3.6, "sy": 4.5, "z": 62},
		{"dx": 230.0, "dy": -8.0, "sx": 3.5, "sy": 4.4, "z": 28},
		{"dx": 480.0, "dy": 14.0, "sx": 3.2, "sy": 4.0, "z": 24},
		{"dx": 720.0, "dy": -16.0, "sx": 2.9, "sy": 3.5, "z": 18},
	]
	for p: Dictionary in pillar_offsets:
		var pos: Vector2 = origin + Vector2(float(p["dx"]), float(p["dy"]))
		_spawn_layered(TEX_PYRO_PILLAR, pos, 9, Vector2(float(p["sx"]), float(p["sy"])), 1.72, int(p["z"]), true, 2, 0.95, 0.80)

	# Explosive pyro ember shatter bursts at Ari and every enemy on screen
	_spawn_layered(TEX_PYRO_SHATTER, origin + Vector2(0.0, -160.0), 9, Vector2(4.6, 4.6), 1.15, 66, false, 1, 0.96, 0.84)
	for e_pos: Vector2 in enemy_positions:
		_spawn_layered(TEX_PYRO_SHATTER, e_pos + Vector2(0.0, -140.0), 9, Vector2(3.4, 3.4), 1.05, 68, false, 1, 0.96, 0.82)


func clear_all() -> void:
	for entry: Dictionary in _active_sprites:
		var sp: Sprite2D = entry["node"] as Sprite2D
		if sp != null and is_instance_valid(sp):
			sp.queue_free()
	_active_sprites.clear()


func _process(delta: float) -> void:
	if _active_sprites.is_empty():
		return
	var keep: Array[Dictionary] = []
	for entry: Dictionary in _active_sprites:
		var sp: Sprite2D = entry["node"] as Sprite2D
		if sp == null or not is_instance_valid(sp):
			continue
		var elapsed: float = float(entry["elapsed"]) + delta
		var duration: float = float(entry["duration"])
		if elapsed >= duration:
			sp.queue_free()
			continue
		entry["elapsed"] = elapsed
		var t: float = clampf(elapsed / duration, 0.0, 1.0)
		var total_frames: int = int(entry["frames"])
		var loops: int = int(entry["loops"])
		if total_frames > 1:
			var loop_t: float = fmod(t * float(loops), 1.0)
			sp.frame = clampi(int(floor(loop_t * float(total_frames))), 0, total_frames - 1)
		var rot_spd: float = float(entry["rot_speed"])
		if not is_zero_approx(rot_spd):
			sp.rotation += rot_spd * delta
		var fade: float = 1.0
		if t < 0.10:
			fade = t / 0.10
		elif t > 0.78:
			fade = (1.0 - t) / 0.22
		sp.modulate.a = clampf(fade, 0.0, 1.0) * float(entry.get("base_alpha", 1.0))
		keep.append(entry)
	_active_sprites = keep
