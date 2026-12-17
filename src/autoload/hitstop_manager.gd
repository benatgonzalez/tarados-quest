extends Node

## Manages per-actor hitstop, global Ultimate freeze frames, and pixel-snapped screen shake.

signal global_freeze_started(frames: int)
signal global_freeze_ended()

var global_freeze_timer: float = 0.0
var manual_paused: bool = false
var camera: Camera2D = null
var shake_trauma: float = 0.0
var shake_decay: float = 4.5
var max_shake_offset: float = 20.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()


func register_camera(cam: Camera2D) -> void:
	camera = cam
	if camera != null:
		camera.offset = Vector2.ZERO


func set_manual_pause(paused: bool) -> void:
	manual_paused = paused
	_sync_tree_pause()


func clear_effects() -> void:
	global_freeze_timer = 0.0
	shake_trauma = 0.0
	if camera != null and is_instance_valid(camera):
		camera.offset = Vector2.ZERO
	_sync_tree_pause()


func _sync_tree_pause() -> void:
	if get_tree() != null:
		get_tree().paused = manual_paused or (global_freeze_timer > 0.0)


func add_shake(amount: float) -> void:
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)


func trigger_hitstop(frames: int, actors: Array = []) -> void:
	if frames <= 0:
		return
	for actor: Variant in actors:
		if is_instance_valid(actor) and actor is FighterBase:
			(actor as FighterBase).apply_hitstop(frames)
	if frames >= 6:
		add_shake(0.32)
	elif frames >= 3:
		add_shake(0.12)


func trigger_global_freeze(frames: int) -> void:
	if frames <= 0:
		return
	global_freeze_timer = float(frames) / 60.0
	_sync_tree_pause()
	global_freeze_started.emit(frames)


func _process(delta: float) -> void:
	if manual_paused:
		return

	if global_freeze_timer > 0.0:
		global_freeze_timer = maxf(0.0, global_freeze_timer - delta)
		if global_freeze_timer <= 0.0:
			_sync_tree_pause()
			global_freeze_ended.emit()

	if camera != null and is_instance_valid(camera):
		if shake_trauma > 0.0:
			var intensity: float = shake_trauma * shake_trauma
			var ox: float = roundf(_rng.randf_range(-1.0, 1.0) * max_shake_offset * intensity)
			var oy: float = roundf(_rng.randf_range(-1.0, 1.0) * max_shake_offset * intensity)
			camera.offset = Vector2(ox, oy)
			shake_trauma = maxf(0.0, shake_trauma - shake_decay * delta)
		elif camera.offset != Vector2.ZERO:
			camera.offset = Vector2.ZERO
