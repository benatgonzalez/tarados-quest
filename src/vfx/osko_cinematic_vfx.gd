class_name OskoCinematicVFX
extends Node2D

## PixelLab-authored cinematic VFX manager for Osko's 2.0s Special (Color Bomb!)
## and 3.0s Ultimate (The Smoke Monster Arrives), running under PROCESS_MODE_ALWAYS.

const TEX_VOID_VORTEX: Texture2D = preload("res://assets/sprites/vfx/osko/void_vortex_ring.png")
const TEX_COLOR_BOMB: Texture2D = preload("res://assets/sprites/vfx/osko/color_bomb_crest.png")
const TEX_CANDY_PILLAR: Texture2D = preload("res://assets/sprites/vfx/osko/candy_beam_pillar.png")
const TEX_SMOKE_MONSTER: Texture2D = preload("res://assets/sprites/vfx/osko/smoke_monster_swirl.png")
const TEX_SMOKE_TENDRIL: Texture2D = preload("res://assets/sprites/vfx/osko/smoke_tendril_cloud.png")
const TEX_ABYSSAL_SLAM: Texture2D = preload("res://assets/sprites/vfx/osko/abyssal_slam_shatter.png")

var _canvas_layer: CanvasLayer = null
var _active_sprites: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_layer()


func _ensure_layer() -> CanvasLayer:
	if _canvas_layer == null or not is_instance_valid(_canvas_layer):
		_canvas_layer = CanvasLayer.new()
		_canvas_layer.name = "OskoCinematicVFXLayer"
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
	path_end_pos: Vector2 = Vector2.INF,
	wave_amp: Vector2 = Vector2.ZERO,
	wave_freq: float = 6.0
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
		"start_pos": world_pos,
		"end_pos": path_end_pos if path_end_pos != Vector2.INF else world_pos,
		"wave_amp": wave_amp,
		"wave_freq": wave_freq,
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
	rot_speed: float = 0.0,
	path_end_pos: Vector2 = Vector2.INF,
	wave_amp: Vector2 = Vector2.ZERO,
	wave_freq: float = 6.0
) -> void:
	_spawn_strip(tex, world_pos, h_frames, target_scale, duration, z_ord, false, bottom_anchor, loops, rot_speed, core_alpha, path_end_pos, wave_amp, wave_freq)
	var glow_scale := Vector2(target_scale.x * 1.08, target_scale.y * 1.08)
	_spawn_strip(tex, world_pos, h_frames, glow_scale, duration, z_ord + 1, true, bottom_anchor, loops, rot_speed, glow_alpha, path_end_pos, wave_amp, wave_freq)


func play_color_bomb(origin: Vector2) -> void:
	_spawn_layered(TEX_VOID_VORTEX, origin, 9, Vector2(4.4, 2.2), 1.75, 18, false, 2, 0.94, 0.72)
	_spawn_layered(TEX_COLOR_BOMB, origin + Vector2(0.0, -145.0), 9, Vector2(3.1, 3.1), 1.75, 62, false, 2, 0.96, 0.78, 1.4)
	for offset_x: float in [-240.0, 0.0, 240.0]:
		var sx: float = 3.2 if is_zero_approx(offset_x) else 2.5
		var sy: float = 3.5 if is_zero_approx(offset_x) else 2.7
		_spawn_layered(TEX_CANDY_PILLAR, origin + Vector2(offset_x, 12.0), 9, Vector2(sx, sy), 1.65, 52, true, 2, 0.94, 0.72)


func play_smoke_monster_arrival(origin: Vector2, facing: int, viewport_center: Vector2) -> void:
	# Phase 1 (0.4s -> 1.65s): Lost Smoke Monster (Osko's face in billowing black smoke)
	# serpentines across the screen from behind Osko toward the opposite side of the arena.
	var dir_sign: float = 1.0 if facing >= 0 else -1.0
	var start_pos: Vector2 = Vector2(viewport_center.x - dir_sign * 520.0, viewport_center.y - 160.0)
	var end_pos: Vector2 = Vector2(viewport_center.x + dir_sign * 420.0, viewport_center.y - 220.0)
	_spawn_layered(
		TEX_SMOKE_MONSTER,
		start_pos,
		9,
		Vector2(3.4 * dir_sign, 3.4),
		1.30,
		68,
		false,
		2,
		0.96,
		0.55,
		0.0,
		end_pos,
		Vector2(0.0, 95.0),
		7.5
	)
	# Trailing smoke tendrils along the serpentine arrival path
	for i in range(4):
		var frac: float = float(i) / 3.0
		var tendril_pos: Vector2 = start_pos.lerp(origin + Vector2(0.0, -140.0), frac)
		_spawn_layered(
			TEX_SMOKE_TENDRIL,
			tendril_pos,
			9,
			Vector2(2.8 * dir_sign, 2.8),
			1.15,
			54 + i,
			false,
			2,
			0.88,
			0.55,
			0.0,
			tendril_pos + Vector2(dir_sign * 140.0, -35.0),
			Vector2(0.0, 40.0),
			6.0
		)


func play_smoke_monster_sweep(viewport_center: Vector2, facing: int, enemy_positions: Array[Vector2] = []) -> void:
	# Phase 2 (1.60s -> 3.00s): Full-screen roaring Smoke Monster sweep + Abyssal ground slam!
	var dir_sign: float = 1.0 if facing >= 0 else -1.0
	var sweep_start: Vector2 = Vector2(viewport_center.x + dir_sign * 640.0, viewport_center.y - 120.0)
	var sweep_end: Vector2 = Vector2(viewport_center.x - dir_sign * 640.0, viewport_center.y - 60.0)
	_spawn_layered(
		TEX_SMOKE_MONSTER,
		sweep_start,
		9,
		Vector2(4.6 * (-dir_sign), 4.6),
		1.35,
		72,
		false,
		2,
		0.98,
		0.62,
		0.0,
		sweep_end,
		Vector2(0.0, 120.0),
		8.5
	)
	# Full-screen blanket of roaring Lost smoke tendrils across the entire 1920x1080 viewport
	for dx: float in [-660.0, -330.0, 0.0, 330.0, 660.0]:
		var sx: float = 3.4 * (1.0 if dx >= 0.0 else -1.0)
		var base_p := Vector2(viewport_center.x + dx, viewport_center.y + 40.0)
		_spawn_layered(
			TEX_SMOKE_TENDRIL,
			base_p,
			9,
			Vector2(sx, 3.6),
			1.30,
			58,
			true,
			2,
			0.92,
			0.65,
			0.0,
			base_p + Vector2(dir_sign * -120.0, 0.0),
			Vector2(24.0, 18.0),
			7.0
		)
	# Massive center-screen Abyssal Slam Shatter
	_spawn_layered(TEX_ABYSSAL_SLAM, viewport_center + Vector2(0.0, 20.0), 9, Vector2(5.6, 5.6), 1.20, 64, false, 1, 0.96, 0.80)
	for e_pos: Vector2 in enemy_positions:
		_spawn_layered(TEX_ABYSSAL_SLAM, e_pos + Vector2(0.0, -110.0), 9, Vector2(3.0, 3.0), 1.05, 65, false, 1, 0.94, 0.78)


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
		var start_p: Vector2 = entry["start_pos"]
		var end_p: Vector2 = entry["end_pos"]
		var w_amp: Vector2 = entry["wave_amp"]
		if start_p != end_p or w_amp != Vector2.ZERO:
			var pos: Vector2 = start_p.lerp(end_p, t)
			var w_freq: float = float(entry["wave_freq"])
			pos.x += sin(t * TAU * (w_freq * 0.5)) * w_amp.x
			pos.y += sin(t * PI * (w_freq * 0.5)) * w_amp.y
			sp.position = pos.round()
		var rot_spd: float = float(entry["rot_speed"])
		if absf(rot_spd) > 0.001:
			sp.rotation += rot_spd * delta
		var base_alpha: float = float(entry.get("base_alpha", 1.0))
		var fade: float = 1.0 if t < 0.78 else clampf((1.0 - t) / 0.22, 0.0, 1.0)
		sp.modulate.a = base_alpha * fade
		i -= 1
