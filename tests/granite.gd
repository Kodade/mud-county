extends "res://tests/mission.gd"


func _run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game = current_scene
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path():
		push_error("Expected a scratch directory")
		quit(1)
		return
	var slot := args[0].path_join("granite-job.json")
	game.saves = preload("res://scripts/job_save.gd").new(slot)
	for i in 30:
		await physics_frame
	_check(game.can_preview(), "Missing preview at Start")
	_tap(KEY_M)
	_tap(KEY_K)
	var checkpoint := FileAccess.get_file_as_bytes(slot)
	_tap(KEY_J)
	_tap(KEY_M)
	_tap(KEY_G)
	_check(current_scene == game and not game.can_preview(), "Left a restored job at Start")
	_tap(KEY_R)
	_key(KEY_W)
	for i in 25:
		await physics_frame
	_key(KEY_W, false)
	_tap(KEY_G)
	_check(current_scene == game and not game.can_preview(), "Left a moving Recovery job")
	_tap(KEY_R)
	_button(JOY_BUTTON_DPAD_DOWN, true)
	_button(JOY_BUTTON_DPAD_DOWN, false)
	await process_frame
	await process_frame
	if not current_scene or current_scene == game:
		push_error("Preview did not open")
		quit(1)
		return
	game = current_scene
	truck = game.truck
	_check(game.in_cab and root.get_camera_3d() == game.wagon.get_node("DriverCamera"), "Cab start")
	_tap(KEY_H)
	_tap(KEY_L)
	_check(truck.front_locked and truck.rear_locked, "Lockers")
	_tap(KEY_F)
	_check(truck.range_name == "2H" and not truck.front_locked, "Range")
	_tap(KEY_R)
	_check(truck.range_name == "4L" and not truck.rear_locked, "Low range restart")
	_tap(KEY_C)
	_check(root.get_camera_3d() == game.chase, "Chase")
	_key(KEY_W)
	var depth := 0.0
	var clear := true
	for i in 2400:
		await physics_frame
		if game.finished:
			break
		var eye: Vector3 = game.chase.position
		clear = clear and eye.y > game.trail.height_at(eye.x, eye.z) and game.chase.is_position_in_frustum(truck.position)
		depth = maxf(depth, truck.water_depth)
		if i == 450:
			root.focus_exited.emit()
			var pose: Transform3D = truck.transform
			await process_frame
			await process_frame
			_check(paused and truck.transform == pose, "Focus pause")
			_tap(KEY_ESCAPE)
			_check(not paused, "Resume")
			_button(JOY_BUTTON_RIGHT_SHOULDER, true)
			_button(JOY_BUTTON_RIGHT_SHOULDER, false)
			_check(game.in_cab, "Controller cab")
	_key(KEY_W, false)
	print("Granite Creek ", truck.position, " depth ", depth)
	_check(depth > 0 and clear, "Creek depth or chase clearance")
	_check(game.finished and paused and truck.position.z <= -80, "Overlook")
	_tap(KEY_ESCAPE)
	_check(paused, "Finish dismissed")
	_tap(KEY_R)
	_check(not paused and not game.finished and truck.position.length() < 1, "Retry")
	_tap(KEY_ESCAPE)
	_tap(KEY_G)
	await process_frame
	await process_frame
	_check(not paused and current_scene and current_scene.scene_file_path == "res://scenes/main.tscn", "Return")
	_check(not checkpoint.is_empty() and checkpoint == FileAccess.get_file_as_bytes(slot), "Changed checkpoint")
	quit(1 if failed else 0)
