extends "res://tests/mission.gd"

const Records := preload("res://scripts/event_records.gd")
var event
var times := {}


func _press(code: JoyButton) -> void:
	_button(code, true)
	_button(code, false)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["save", "check"] or not args[1].is_absolute_path():
		push_error("Expected save or check and an absolute scratch directory")
		quit(1)
		return
	var slot := args[1].path_join("events-job.json")
	var path := args[1].path_join("events-times.json")
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = preload("res://scripts/job_save.gd").new(slot)
	game.records = Records.new(path)
	root.add_child(game)
	truck = game.truck
	camera = root.get_camera_3d()
	job = game.recovery
	event = game.weekend
	await _advance(30)
	_check(event.mode == 0 and job.visible and not paused, "Default Recovery")
	if args[0] == "check":
		var saved := FileAccess.open(path + ".expected", FileAccess.READ)
		if saved:
			times = saved.get_var()
			for mode in [1, 2, 3]:
				_check(times[mode] > 0 and is_equal_approx(game.records.best(mode), times[mode]), "Reload %d" % mode)
			print("Weekend reloaded ", times)
			_press(JOY_BUTTON_DPAD_UP)
			_press(JOY_BUTTON_DPAD_LEFT)
			_press(JOY_BUTTON_START)
			_check(not paused and event.mode == 0, "Cancel controller selection")
			_press(JOY_BUTTON_DPAD_UP)
			_press(JOY_BUTTON_DPAD_LEFT)
			_press(JOY_BUTTON_A)
			_check(event.mode == 3 and not paused and truck.position.z == -26, "Fresh controller bog")
		else:
			_check(false, "Missing event evidence")
	else:
		if FileAccess.file_exists(slot) or FileAccess.file_exists(path):
			push_error("Expected empty scratch slots")
			quit(1)
			return
		_tap(KEY_M)
		_tap(KEY_D)
		_tap(KEY_K)
		_tap(KEY_M)
		var checkpoint := FileAccess.get_file_as_bytes(slot)
		_check(not checkpoint.is_empty(), "Missing Recovery checkpoint")
		await _protect_recovery()
		await _drive_events()
		_check(FileAccess.get_file_as_bytes(slot) == checkpoint, "Changed Recovery checkpoint")
		var saved := FileAccess.open(path + ".expected", FileAccess.WRITE)
		saved.store_var(times)
	quit(1 if failed else 0)


func _drive_events() -> void:
	_press(JOY_BUTTON_DPAD_UP)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_Y)
	_press(JOY_BUTTON_X)
	_press(JOY_BUTTON_B)
	_check(paused and game.weekend_open and game.choice == 1 and game.event_mud
		and not truck.mud_tires and truck.range_name == "2H" and game.notice == "", "Board isolation")
	_press(JOY_BUTTON_A)
	_check(event.mode == 1 and truck.mud_tires and event.cargo and game.event_props.bed.is_visible_in_tree()
		and not job.visible and not paused, "Controller delivery start")
	await _airborne_unload()
	await _finish(1)
	_check(not event.cargo and not game.event_props.bed.visible
		and game.event_props.landed.is_visible_in_tree(), "Unload pump")
	_tap(KEY_V)
	_tap(KEY_D)
	_tap(KEY_T)
	_tap(KEY_ENTER)
	_check(event.mode == 2 and not truck.mud_tires and game.event_props.hill.visible, "Climb start")
	_key(KEY_W)
	_key(KEY_A)
	await _advance(180)
	_key(KEY_A, false)
	_key(KEY_W, false)
	_check(event.state == "failed" and event.reason == "Left Mud Cut", "Off-course climb")
	_check(game.records.best(2) == 0, "Failed climb recorded")
	_press(JOY_BUTTON_Y)
	_check(event.mode == 2 and truck.position.length() < 1, "Retry climb")
	await _airborne_crossing(-game.get_node("Course").FINISH)
	await _finish(2)
	_press(JOY_BUTTON_BACK)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_A)
	_check(event.mode == 3 and game.event_props.bog.visible and truck.position.z == -26, "Bog start")
	await _bog_failures()
	await _airborne_crossing(event.BOG_END_Z)
	await _finish(3)
	_tap(KEY_M)
	_tap(KEY_D)
	_tap(KEY_ENTER)
	_check(event.mode == 0 and job.visible and game.sand_route and not truck.mud_tires, "Return to Recovery")
	_released()


func _airborne_crossing(finish_z: float) -> void:
	var z := finish_z + 0.05
	truck.position = Vector3(0, game.get_node("Course").height_at(0, z) + 0.95, z)
	await _advance(30)
	_check(truck.position.z > finish_z and truck.wheel_contacts.count(true) >= 3, "Grounded approach")
	truck.position.y += 0.14
	truck.linear_velocity = Vector3(0, 5, -5)
	await _advance(1)
	_check(truck.wheel_contacts.count(true) >= 3, "Lost contact before crossing")
	await _advance(1)
	_check(truck.position.z <= finish_z and truck.wheel_contacts.count(true) == 0
		and event.state == "failed" and event.reason == "Finish upright on wheels", "Airborne crossing")
	await _advance(60)
	_check(truck.wheel_contacts.count(true) >= 3 and event.state == "failed"
		and game.records.best(event.mode) == 0, "Landing awarded a finish")
	_tap(KEY_R)


func _airborne_unload() -> void:
	truck.position = Vector3(0, game.get_node("Course").height_at(0, -60) + 0.95, -60)
	await _advance(30)
	_check(event.progress > 0.9 and truck.wheel_contacts.count(true) >= 3, "Grounded unload")
	truck.position.y += 0.5
	await _advance(1)
	_check(truck.wheel_contacts.count(true) == 0 and event.progress == 0.9
		and event.cargo, "Airborne unload did not reset")
	_tap(KEY_R)


func _finish(mode: int) -> void:
	await _advance(30)
	_check(event.state == "ready" and event.elapsed == 0 and not game.new_best, "Fresh start")
	_press(JOY_BUTTON_X)
	_press(JOY_BUTTON_X)
	if mode == 1:
		_axis(JOY_AXIS_TRIGGER_RIGHT, 1)
	else:
		_key(KEY_W)
	for i in 1800:
		await physics_frame
		if i % 15 == 0:
			var eye := camera.global_position
			_check(eye.y > game.get_node("Course").height_at(eye.x, eye.z) + 2
				and camera.is_position_in_frustum(truck.position), "Camera clearance")
		if event.state in ["complete", "failed"] or (mode == 1 and truck.position.z <= -58):
			break
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	_key(KEY_W, false)
	if mode == 1:
		_button(JOY_BUTTON_A, true)
		var hold := 0
		for i in 180:
			await physics_frame
			hold = hold + 1 if event.progress > 0.9 else 0
			if event.state == "complete":
				break
			if not event.cargo:
				_check(false, "Lost pump before unloading")
				break
		_check(hold == 60, "Expected one uninterrupted second unloading, got %d ticks" % hold)
		_button(JOY_BUTTON_A, false)
	print("Weekend ", mode, " ", event.state, " ", event.elapsed, " s ", truck.position,
		" best ", game.records.best(mode), " new ", game.new_best)
	_check(event.state == "complete" and event.progress == 1 and event.mode == mode, "Finish %d" % mode)
	_check(game.new_best and is_equal_approx(game.records.best(mode), event.elapsed), "First best %d" % mode)
	times[mode] = event.elapsed
	await _advance(10)
	_check(event.elapsed == times[mode] and not game.finished and not job.delivered, "Result changed")


func _protect_recovery() -> void:
	_key(KEY_W)
	await _advance(20)
	_tap(KEY_V)
	_tap(KEY_D)
	_tap(KEY_ENTER)
	_check(paused and game.weekend_open and event.mode == 0 and truck.position.length() < 3,
		"Event start while rolling near Start")
	_tap(KEY_ESCAPE)
	await _advance(590)
	_key(KEY_W, false)
	_tap(KEY_E)
	_key(KEY_Q)
	await _advance(60)
	_key(KEY_Q, false)
	var pose: Transform3D = truck.transform
	var length: float = job.cable_length
	_tap(KEY_V)
	_tap(KEY_D)
	_tap(KEY_ENTER)
	_check(paused and game.weekend_open and event.mode == 0 and game.notice != "", "Accepted active recovery")
	_tap(KEY_A)
	_tap(KEY_ENTER)
	_check(not paused and job.attached and job.tension > 0 and job.cable_length == length
		and truck.transform == pose, "Selecting Recovery erased winch progress")
	_tap(KEY_R)
	_released()
	await _advance(30)


func _bog_failures() -> void:
	_key(KEY_S)
	await _advance(5)
	_key(KEY_S, false)
	_check(event.state == "failed" and event.reason == "No reversing", "Reverse run-up")
	_tap(KEY_R)
	await _advance(30)
	_check(absf(truck.position.z + 26) < 0.06 and event.state == "ready", "Retry staging")
	_key(KEY_W)
	await _advance(90)
	var pose: Transform3D = truck.transform
	var elapsed: float = event.elapsed
	_press(JOY_BUTTON_BACK)
	_tap(KEY_K)
	_tap(KEY_J)
	_tap(KEY_E)
	_tap(KEY_F)
	_tap(KEY_R)
	await _advance(15)
	_check(paused and game.weekend_open and not game.map_open and game.notice == ""
		and truck.range_name == "2H" and event.elapsed == elapsed and truck.transform == pose, "Paused board")
	_press(JOY_BUTTON_BACK)
	_check(not paused and not game.weekend_open, "View closes board")
	root.focus_exited.emit()
	_key(KEY_W, false)
	root.focus_entered.emit()
	await _advance(10)
	_check(paused and event.elapsed == elapsed and elapsed > 0 and truck.transform == pose,
		"Window focus loss must pause until explicit resume")
	_tap(KEY_ESCAPE)
	await _advance(3)
	_check(not paused and event.elapsed > elapsed and game.throttle == 0, "Resume without stuck throttle")
	pose = truck.transform
	elapsed = event.elapsed
	_tap(KEY_V)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	root.focus_exited.emit()
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _advance(10)
	_check(paused and not game.weekend_open and event.elapsed == elapsed and elapsed > 0
		and truck.transform == pose, "Application and window focus loss close board and stay paused")
	_tap(KEY_ESCAPE)
	_check(not paused, "One resume after duplicate focus loss")
	_key(KEY_W)
	_tap(KEY_E)
	_key(KEY_Q)
	await _advance(1150)
	_key(KEY_Q, false)
	_key(KEY_W, false)
	_released()
	_check(event.state == "failed" and event.reason == "Time expired"
		and is_equal_approx(event.elapsed, 20) and game.records.best(3) == 0, "Bog timeout")
	_tap(KEY_R)
	_check(event.mode == 3 and event.reason == "" and game.reel == 0, "Retry timed out bog")
