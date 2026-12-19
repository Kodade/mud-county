extends "res://tests/smoke.gd"

var job
var deliveries := 0


func _button(code: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _advance(ticks: int) -> void:
	for i in ticks:
		await physics_frame
	await process_frame
	if job.attached:
		_check(game.cable.visible, "Missing cable")
		for point in [job.fairlead(), job.hook_point(), truck.position]:
			_check(camera.is_position_in_frustum(point), "Recovery out of frame")


func _released() -> void:
	_check(not job.attached and job.tension == 0 and not game.cable.visible, "Line still active")
	for body in [truck, job.pickup]:
		_check(body.constant_force.is_zero_approx() and body.constant_torque.is_zero_approx(), "Residual load")


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	truck = game.truck
	camera = root.get_camera_3d()
	job = game.recovery
	job.delivery_completed.connect(func(): deliveries += 1)
	await _advance(30)
	_key(KEY_W)
	await _advance(610)
	_check(job.target == "Anchor", "No anchor in first bog")
	_tap(KEY_E)
	_key(KEY_Q)
	var stuck: float = truck.position.z
	await _advance(60)
	print("Anchor ", truck.position, " load ", job.tension)
	_check(job.tension > 0 and truck.position.z < stuck - 0.2, "Self recovery")
	_tap(KEY_E)
	_key(KEY_SPACE)
	await _advance(60)
	_released()
	_tap(KEY_E)
	await _advance(30)
	_check(job.tension > 0, "No load before reset")
	_key(KEY_SPACE, false)
	_key(KEY_Q, false)
	_key(KEY_W, false)
	_tap(KEY_R)
	_released()
	_check(truck.position.length() < 1 and job.pickup.position.z == -78, "Loaded reset")

	for attempt in [1, 2]:
		await _advance(30)
		_tap(KEY_F)
		_tap(KEY_F)
		_key(KEY_W)
		for i in 1500:
			await physics_frame
			if game.finished:
				break
		_key(KEY_W, false)
		_key(KEY_SPACE)
		await _advance(90)
		print("Flags ", truck.position, " speed ", truck.speed_mps)
		_check(game.finished and truck.range_name == "4L" and absf(truck.speed_mps) < 0.1, "Brake at flags")
		_check(job.target == "Pickup" and not job.delivered, "Pickup unavailable")
		_button(JOY_BUTTON_B, true)
		_button(JOY_BUTTON_B, false)
		var length: float = job.cable_length
		_button(JOY_BUTTON_LEFT_SHOULDER, true)
		await _advance(15)
		_button(JOY_BUTTON_LEFT_SHOULDER, false)
		_check(job.cable_length > length and job.status == "Slack", "LB payout")
		_button(JOY_BUTTON_RIGHT_SHOULDER, true)
		await _advance(40)
		print("Load ", job.tension, " pickup ", job.pickup.position)
		_check(job.tension > 0 and job.cable_length < length, "RB reel")
		_tap(KEY_ESCAPE)
		length = job.cable_length
		var player_pose: Transform3D = truck.transform
		var pickup_pose: Transform3D = job.pickup.transform
		_tap(KEY_E)
		_tap(KEY_R)
		await _advance(15)
		_check(paused and job.attached and job.cable_length == length and job.tension > 0, "Paused winch")
		_check(truck.transform == player_pose and job.pickup.transform == pickup_pose, "Paused motion")
		_tap(KEY_ESCAPE)
		_button(JOY_BUTTON_RIGHT_SHOULDER, false)
		_tap(KEY_E)
		await _advance(30)
		_released()
		_check(deliveries == attempt - 1, "Failed pull awarded")
		_tap(KEY_E)
		length = job.cable_length
		_key(KEY_Z)
		await _advance(10)
		_key(KEY_Z, false)
		_check(job.cable_length > length, "Z payout")
		_key(KEY_Q)
		await _advance(190)
		_key(KEY_Q, false)
		_check(job.pickup.position.z > -75 and not job.delivered, "Retry pull")
		_key(KEY_SPACE, false)
		_key(KEY_S)
		await _advance(60)
		print("Reverse ", truck.speed_mps, " pickup ", job.pickup.position, " load ", job.tension)
		_check(truck.speed_mps < -1 and job.attached and job.tension > 0, "Reverse tow")
		for i in 360:
			await physics_frame
			if job.delivered:
				break
		_key(KEY_S, false)
		_key(KEY_SPACE)
		print("Landing ", job.pickup.position, " deliveries ", deliveries)
		_check(job.delivered and deliveries == attempt and job._in_zone(), "Delivery in zone")
		await _advance(180)
		_released()
		_check(deliveries == attempt and job.delivered, "Duplicate delivery")
		_key(KEY_SPACE, false)
		_tap(KEY_R)
		_check(not job.delivered and not game.finished and truck.range_name == "2H", "Retry")
	quit(1 if failed else 0)
