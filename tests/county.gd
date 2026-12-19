extends "res://tests/mission.gd"


func _press(code: JoyButton) -> void:
	_button(code, true)
	_button(code, false)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["save", "resume"] or not args[1].is_absolute_path():
		push_error("Expected save or resume and an absolute scratch directory")
		quit(1)
		return
	var path := args[1].path_join("county-test.json")
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = preload("res://scripts/job_save.gd").new(path)
	root.add_child(game)
	truck = game.truck
	camera = root.get_camera_3d()
	job = game.recovery
	job.delivery_completed.connect(func(): deliveries += 1)
	await _advance(30)
	if args[0] == "save":
		if game.saves.has_save():
			push_error("Expected empty scratch slot")
			quit(1)
			return
		await _miss_flags()
		await _save(path)
	else:
		await _resume(path)
	quit(1 if failed else 0)


func _miss_flags() -> void:
	truck.position = Vector3(-19, 0.71, -30)
	await _advance(30)
	_key(KEY_W)
	for i in 900:
		await physics_frame
		if truck.position.z <= -65:
			break
	_key(KEY_W, false)
	await physics_frame
	print("Ford bypass ", truck.position, " finished ", game.finished)
	_check(truck.position.z <= -65 and truck.position.x < -4.35 and not game.finished, "Missed flags")
	_key(KEY_SPACE)
	await _advance(180)
	_key(KEY_SPACE, false)
	var stopped: Vector3 = truck.position
	_tap(KEY_M)
	_tap(KEY_K)
	_check(game.notice == "Job saved", "Bypass save " + game.notice)
	_tap(KEY_M)
	_tap(KEY_R)
	_tap(KEY_M)
	_tap(KEY_J)
	_tap(KEY_M)
	await _advance(5)
	_check(truck.position.distance_to(stopped) < 0.1 and not game.finished, "Bypass restore")
	# Moving behind the flags from the side is not a crossing.
	truck.position = Vector3(0, 2.55, -66)
	await _advance(5)
	_check(not game.finished, "Side entry behind flags")
	stopped = truck.position
	_tap(KEY_M)
	_tap(KEY_K)
	_check(game.notice == "Job saved", "Side entry save " + game.notice)
	_tap(KEY_M)
	_tap(KEY_R)
	_tap(KEY_M)
	_tap(KEY_J)
	_tap(KEY_M)
	await _advance(5)
	_check(truck.position.distance_to(stopped) < 0.1 and not game.finished, "Side entry restore")
	_tap(KEY_R)
	await _advance(30)


func _save(path: String) -> void:
	_tap(KEY_M)
	_tap(KEY_D)
	_tap(KEY_T)
	_check(paused and game.map_open and game.sand_route and truck.mud_tires, "Keyboard map")
	_check(game.display.routes.direction(truck, game.sand_route) == "Left", "Sand Loop guidance")
	_tap(KEY_A)
	_check(game.display.routes.direction(truck, game.sand_route) == "Straight", "Mud Cut guidance")
	_tap(KEY_T)
	_tap(KEY_K)
	_check(not game.sand_route and not truck.mud_tires and game.saves.has_save(), "Keyboard save")
	_tap(KEY_T)
	_tap(KEY_J)
	_check(not truck.mud_tires, "Keyboard restore")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_tap(KEY_M)
	_check(paused and not game.map_open, "Focus loss requires explicit resume")
	_tap(KEY_ESCAPE)
	_key(KEY_W)
	await _advance(20)
	_tap(KEY_M)
	var moving: Transform3D = truck.transform
	_tap(KEY_T)
	await _advance(12)
	_check(paused and moving == truck.transform and moving.origin.length_squared() < 9, "Map froze near Start")
	_check(not truck.mud_tires and not game.can_change_tires(), "Moving tire swap")
	_tap(KEY_ESCAPE)
	await _advance(590)
	_key(KEY_W, false)
	var stock: float = -truck.position.z
	_check(stock > 30 and stock < 33, "Stock bog")
	_tap(KEY_R)
	await _advance(30)
	_press(JOY_BUTTON_BACK)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_DPAD_LEFT)
	_check(not game.sand_route and not truck.rear_locked, "D-pad left on map")
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_Y)
	_tap(KEY_R)
	_tap(KEY_F)
	_check(paused and game.map_open and game.sand_route and truck.mud_tires
		and not truck.rear_locked and truck.range_name == "2H", "Controller map isolation")
	_press(JOY_BUTTON_START)
	_tap(KEY_L)
	_tap(KEY_H)
	_check(truck.rear_locked and not truck.front_locked, "2H lock controls")
	_key(KEY_W)
	await _advance(610)
	print("County 2H stock ", stock, " m, mud tires + rear lock ", -truck.position.z, " m")
	_check(-truck.position.z > stock + 2, "Equipment made no progress")
	_tap(KEY_H)
	_check(game.notice.begins_with("Select 4H or 4L"), "2H front lock warning")
	_tap(KEY_F)
	_check(game.notice.is_empty(), "4H should clear the front lock warning")
	_tap(KEY_H)
	_check(truck.front_locked, "4H front lock")
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_DPAD_LEFT)
	_check(not truck.front_locked and not truck.rear_locked, "Controller unlock")
	_tap(KEY_F)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_DPAD_LEFT)
	for i in 1200:
		await physics_frame
		if game.finished:
			break
	_key(KEY_W, false)
	_check(game.finished and absf(truck.position.x) < 4.35 and truck.position.z <= -65
		and not job.delivered, "Crossed flags before recovery")
	_key(KEY_SPACE)
	await _advance(90)
	_tap(KEY_E)
	_key(KEY_Q)
	await _advance(190)
	_key(KEY_Q, false)
	_tap(KEY_E)
	await _advance(180)
	_key(KEY_SPACE, false)
	_press(JOY_BUTTON_BACK)
	_press(JOY_BUTTON_Y)
	_check(truck.mud_tires and not game.can_change_tires(), "Away from Start tire swap")
	_check(game.finished and job.pulled_metres() > 1 and not job.delivered, "Partial recovery")
	truck.damage = 7.5
	_press(JOY_BUTTON_X)
	_check(game.notice == "Job saved" and truck.range_name == "4L", "Controller save " + game.notice)
	var expected := FileAccess.open(path + ".expected", FileAccess.WRITE)
	expected.store_var([truck.transform, job.pickup.transform, truck.fuel, job.pulled_metres()])
	print("County checkpoint ", truck.position, " pickup ", job.pickup.position, " pull ", job.pulled_metres())


func _resume(path: String) -> void:
	var expected := FileAccess.open(path + ".expected", FileAccess.READ)
	if not expected:
		_check(false, "Missing checkpoint evidence")
		return
	var state: Array = expected.get_var()
	_press(JOY_BUTTON_BACK)
	_press(JOY_BUTTON_B)
	_check(paused and game.map_open and game.sand_route and game.finished, "Map and trail progress")
	_check(truck.transform.is_equal_approx(state[0]) and job.pickup.transform.is_equal_approx(state[1]), "Poses")
	_check(is_equal_approx(truck.fuel, state[2]) and truck.damage == 7.5
		and is_equal_approx(job.pulled_metres(), state[3]), "Job state")
	_check(truck.range_name == "4L" and truck.front_locked and truck.rear_locked and truck.mud_tires, "Equipment")
	_check(not job.attached and not job.delivered, "B leaked into hook")
	_press(JOY_BUTTON_BACK)
	_key(KEY_SPACE)
	await _advance(30)
	_tap(KEY_E)
	_key(KEY_Q)
	await _advance(75)
	_key(KEY_Q, false)
	_key(KEY_SPACE, false)
	_key(KEY_S)
	for i in 450:
		await physics_frame
		if job.delivered:
			break
	_key(KEY_S, false)
	_check(job.delivered and deliveries == 1 and not job.attached, "Resume delivery")
	print("County resumed landing ", job.pickup.position, " deliveries ", deliveries)
