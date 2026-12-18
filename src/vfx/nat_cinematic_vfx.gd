class_name NatCinematicVFX
extends Node2D

## PixelLab-authored cinematic VFX manager for Ñat's 2s Special & 3s Ultimate (PROCESS_MODE_ALWAYS).

const TEX_NOVA_SHOCKWAVE: Texture2D = preload("res://assets/sprites/vfx/nat/nova_shockwave.png")
const TEX_LIGHT_PILLAR: Texture2D = preload("res://assets/sprites/vfx/nat/light_pillar.png")
const TEX_ARCANE_CLOCK: Texture2D = preload("res://assets/sprites/vfx/nat/arcane_clock_mandala.png")
const TEX_TIME_SHATTER: Texture2D = preload("res://assets/sprites/vfx/nat/time_shatter.png")
const TEX_HEAL_COLUMN: Texture2D = preload("res://assets/sprites/vfx/nat/heal_column.png")
const TEX_SACRED_BEAM: Texture2D = preload("res://assets/sprites/vfx/nat/sacred_beam_sprite.png")

var _active_sprites: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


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
	rot_speed: float = 0.0
) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.texture = tex
	sp.hframes = h_frames
	sp.vframes = 1
	sp.frame = 0
	sp.scale = target_scale
	sp.z_index = z_ord
	sp.global_position = world_pos.round()
	if bottom_anchor:
		sp.centered = false
		var frame_w: float = float(tex.get_width()) / float(h_frames)
		var frame_h: float = float(tex.get_height())
		sp.offset = Vector2(-frame_w * 0.5, -frame_h)
	if additive:
		sp.material = _make_add_mat()
	add_child(sp)
	_active_sprites.append({
		"node": sp,
		"elapsed": 0.0,
		"duration": maxf(0.1, duration),
		"frames": h_frames,
		"loops": maxi(1, loops),
		"rot_speed": rot_speed,
		"base_scale": target_scale,
	})
	return sp


func play_sanctuary_nova(origin: Vector2) -> void:
	_spawn_strip(TEX_NOVA_SHOCKWAVE, origin, 9, Vector2(4.4, 2.2), 1.55, 18, true, false, 2)
	for offset_x: float in [-210.0, 0.0, 210.0]:
		var s: float = 3.1 if is_zero_approx(offset_x) else 2.4
		_spawn_strip(TEX_LIGHT_PILLAR, origin + Vector2(offset_x, 10.0), 9, Vector2(s, s), 1.45, 52, true, true, 2)


func play_arcane_clock(origin: Vector2, duration: float) -> void:
	_spawn_strip(TEX_ARCANE_CLOCK, origin + Vector2(0.0, -240.0), 1, Vector2(4.2, 4.2), duration, -2, true, false, 1, 0.85)


func play_time_shatter(origin: Vector2, allies: Array[Node] = []) -> void:
	var center: Vector2 = origin + Vector2(0.0, -240.0)
	_spawn_strip(TEX_TIME_SHATTER, center, 9, Vector2(6.0, 6.0), 1.05, 62, true, false, 1)
	# Dual full-screen golden laser rays blasting left & right
	var beam_right: Sprite2D = _spawn_strip(TEX_SACRED_BEAM, center, 1, Vector2(5.2, 2.8), 0.75, 58, true, false, 1)
	beam_right.centered = false
	beam_right.offset = Vector2(-20.0, -48.0)
	var beam_left: Sprite2D = _spawn_strip(TEX_SACRED_BEAM, center, 1, Vector2(-5.2, 2.8), 0.75, 58, true, false, 1)
	beam_left.centered = false
	beam_left.offset = Vector2(-20.0, -48.0)

	for ally: Node in allies:
		if is_instance_valid(ally) and ally is Node2D:
			var ally_pos: Vector2 = (ally as Node2D).global_position
			_spawn_strip(TEX_HEAL_COLUMN, ally_pos + Vector2(0.0, 12.0), 9, Vector2(2.8, 2.8), 1.0, 56, true, true, 1)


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
		sp.modulate.a = 1.0 if t < 0.78 else clampf((1.0 - t) / 0.22, 0.0, 1.0)
		i -= 1
