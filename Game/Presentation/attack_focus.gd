extends Node

# Visual-only; no combat wait ever depends on tween.finished.
var game
var camera: Camera3D
var board_transform: Transform3D
var board_fov: float
var motion: Tween
var focused: bool = false
var restore_deadline: int = 0
var restoring: bool = false
var shutter: ColorRect

func setup(controller) -> void:
	game = controller
	camera = game.camera
	process_mode = Node.PROCESS_MODE_ALWAYS
	shutter = ColorRect.new()
	shutter.color = Color(0.015, 0.02, 0.025, 1.0)
	shutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shutter.z_index = 90
	game.get_node("UI/ScreenUI").add_child(shutter)
	shutter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shutter.hide()
	camera.position = game.board_camera_position
	camera.look_at(game.board_camera_target, Vector3.UP)
	camera.fov = game.board_camera_fov
	camera.v_offset = 0.0
	board_transform = camera.global_transform
	board_fov = camera.fov

func focus(attacker: Vector3, target: Vector3, side: int = 0) -> void:
	if not game.attack_focus_enabled or not is_instance_valid(camera):
		return
	if not focused and not restoring:
		board_transform = camera.global_transform
		board_fov = camera.fov
	_stop_motion()
	focused = true
	restoring = false
	restore_deadline = Time.get_ticks_msec() + 10000
	# Remain on the player-facing, elevated side of the board. The former
	# sideways orbit could cross the inn's furniture on enemy attacks.
	var midpoint := (attacker+target)*.5+Vector3(0,.45,0)
	var fov:float=clampf(game.duel_camera_fov,35.,60.)
	var span:float=attacker.distance_to(target)
	var distance:float=clampf(3.2+span*.65,3.8,6.5)
	var origin:=midpoint+Vector3(.28, .72, 1.0).normalized()*distance
	origin.x=clampf(origin.x,-3.8,3.8)
	origin.y=maxf(origin.y,2.4)
	origin.z=maxf(origin.z,1.8)
	var pose:=Transform3D(Basis.IDENTITY,origin).looking_at(midpoint,Vector3.UP)
	_transition(pose, fov, game.attack_focus_duration)

func summon(unit: Node3D) -> void:
	if not is_instance_valid(camera) or not is_instance_valid(unit):
		return
	if not focused and not restoring:
		board_transform = camera.global_transform
		board_fov = camera.fov
	_stop_motion()
	focused = true
	restoring = false
	restore_deadline = Time.get_ticks_msec() + 6000
	var center := unit.global_position + Vector3(0, 0.45, 0)
	var direction := Vector3(0.15, 0.75, 1.0).normalized()
	var pose := Transform3D(Basis.IDENTITY, center + direction * game.summon_camera_distance)
	pose = pose.looking_at(center, Vector3.UP)
	_transition(pose, game.summon_camera_fov, game.summon_camera_duration)

func restore() -> void:
	if not focused or not is_instance_valid(camera):
		return
	_stop_motion()
	restoring = true
	var duration: float = clampf(game.attack_focus_return_duration, 0.0, 1.0) if game.attack_focus_enabled else 0.0
	_transition(board_transform, board_fov, duration)
	restore_deadline = Time.get_ticks_msec() + int(duration * 1000.0) + 100

func _process(_delta: float) -> void:
	if focused and (Time.get_ticks_msec() >= restore_deadline or game.game_over):
		_stop_motion()
		if is_instance_valid(camera):
			camera.global_transform = board_transform
			camera.fov = board_fov
		focused = false
		restoring = false

func finish_restore() -> void:
	if restoring and is_instance_valid(camera):
		_stop_motion()
		camera.global_transform = board_transform
		camera.fov = board_fov
		focused = false
		restoring = false

func _stop_motion() -> void:
	if is_instance_valid(shutter):
		shutter.hide()
	if motion != null and motion.is_valid():
		motion.kill()

func _exit_tree() -> void:
	_stop_motion()
	if focused and is_instance_valid(camera):
		camera.global_transform = board_transform
		camera.fov = board_fov


# A short masked cut avoids sweeping/rotating across the board.
# Presentation only: combat never awaits this tween or any of its signals.
func _transition(pose: Transform3D, fov: float, duration: float) -> void:
	var seconds := clampf(duration, 0.0, 0.3)
	if seconds <= 0.0:
		camera.global_transform = pose
		camera.fov = fov
		return
	shutter.modulate.a = 0.0
	shutter.show()
	motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	motion.tween_property(shutter, "modulate:a", 1.0, seconds * 0.4)
	motion.tween_callback(func():
		if is_instance_valid(camera):
			camera.global_transform = pose
			camera.fov = fov)
	motion.tween_property(shutter, "modulate:a", 0.0, seconds * 0.6)
	motion.tween_callback(shutter.hide)