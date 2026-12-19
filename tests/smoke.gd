extends SceneTree

var failed := false
var game
var truck
var camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func _key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code)
	_key(code, false)


func _axis(axis: JoyAxis, value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


func _advance(ticks: int) -> void:
	for i in ticks:
		await physics_frame
	await process_frame
	var eye := camera.position
	_check(absf(eye.x) <= 5 and eye.z >= -83 and eye.z <= 15, "Camera outside banks")
	_check(eye.y > truck.position.y + 2 and eye.distance_to(truck.position) < 10, "Camera stranded")
	_check(camera.is_position_in_frustum(truck.position), "Truck out of frame")
	_check(absf(camera.global_basis.x.y) < 0.001, "Horizon rolled")


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	truck = game.truck
	camera = root.get_camera_3d()
	await _advance(30)
	var start := camera.position
	_key(KEY_W)
	await _advance(610)
	print("Trail 2H ", truck.position, " slip ", truck.slip)
	_check(truck.position.z < -28 and truck.position.z > -44, "Missed bog")
	_check(truck.slip > 0.3 and absf(truck.speed_mps) < 0.15, "Expected wheelspin")
	_check(truck.wheel_contacts.count(true) == 4, "Lost wheel contact")
	var rear: Basis = game.wheels[2].basis
	await _advance(8)
	_check(not rear.is_equal_approx(game.wheels[2].basis), "Stationary rear visual")
	_key(KEY_W, false)
	_tap(KEY_R)
	await _advance(15)
	_check(camera.position.distance_to(start) < 0.1 and truck.position.length() < 1, "Bog reset")
	_key(KEY_W)
	await _advance(610)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var stuck: Vector3 = truck.position
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_tap(KEY_F)
	await _advance(10)
	_check(paused and truck.position == stuck and truck.range_name == "2H", "Focus pause")
	_tap(KEY_ESCAPE)
	_check(not paused, "Explicit resume")
	_tap(KEY_F)
	await _advance(60)
	_check(truck.range_name == "4H" and truck.position.z < stuck.z, "4H progress")
	var shift := InputEventJoypadButton.new()
	shift.button_index = JOY_BUTTON_X
	shift.pressed = true
	Input.parse_input_event(shift)
	Input.flush_buffered_events()
	await _advance(680)
	print("Trail ", truck.range_name, " ", truck.position)
	_check(truck.range_name == "4L" and game.finished and truck.position.z <= -65, "Finish")
	_key(KEY_W, false)
	_key(KEY_SPACE)
	await _advance(90)
	_check(absf(truck.speed_mps) < 0.1, "Brake")
	_key(KEY_SPACE, false)
	_key(KEY_S)
	await _advance(90)
	_check(truck.speed_mps < -1, "Reverse")
	_key(KEY_S, false)
	_tap(KEY_R)
	_check(not game.finished and truck.range_name == "2H", "Retry")
	_tap(KEY_ESCAPE)
	_check(paused, "Manual pause")
	_tap(KEY_ESCAPE)
	_axis(JOY_AXIS_LEFT_X, 1.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _advance(150)
	_check(truck.position.x > 2 and truck.steer_angle < 0, "Bank turn")
	quit(1 if failed else 0)
