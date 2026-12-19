extends SceneTree

const DT := 1.0 / 60
var course = preload("res://scripts/course.gd").new()
var truck := preload("res://scripts/truck.gd").new()
var job := preload("res://scripts/recovery.gd").new()
var deliveries := 0
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func _advance(frames: int, reel := 0.0) -> void:
	for i in frames:
		await physics_frame
		job.tick(DT, reel)
		_check(job.tension >= 0 and job.tension <= 1, "Unbounded tension")


func _reset() -> void:
	truck.reset_truck()
	job.reset_job()


func _run() -> void:
	root.add_child(course)
	truck.position.y = truck.REST_HEIGHT
	root.add_child(truck)
	root.add_child(job)
	job.setup(truck, course)
	job.delivery_completed.connect(func(): deliveries += 1)
	await _advance(30)
	job.toggle_hook()
	_check(not job.attached and job.target == "", "Hooked out of range")
	_check(job.pickup.wheel_contacts.count(true) == 4, "Pickup suspension")
	truck.set_controls(1, 0, 0)
	await _advance(610)
	truck.set_controls(0, 0, 0)
	var start := truck.global_position
	_check(job.target == "Anchor" and absf(truck.speed_mps) < 0.2, "Expected first bog")
	job.toggle_hook()
	_check(job.hook_point().is_equal_approx(course.anchor_point()), "Anchor endpoint")
	await _advance(180, 1)
	print("Anchor ", start, " -> ", truck.position, " ", job.status)
	_check(truck.position.z < start.z - 3 and truck.position.y > start.y + 0.2, "No uphill pull")
	_check(job.attached and job.status == "Pulling", "Lost fixed line")
	_reset()
	_check(truck.constant_force.is_zero_approx() and truck.constant_torque.is_zero_approx(), "Reset load")
	await _advance(10)
	_check(truck.position.length() < 1 and not job.attached, "Stale anchor pull")

	# Stall the line by backing away fast enough to exceed its rating.
	truck.position = Vector3(0, 2.55, -65)
	job.toggle_hook()
	truck.linear_velocity = Vector3.BACK * 5
	await _advance(6)
	_check(job.status == "Overload" and job.tension == 1, "Expected overload")
	_check(is_equal_approx(truck.constant_force.length(), job.MAX_FORCE), "Force cap")
	_reset()
	await _advance(10)
	_check(job.pickup.position.z == course.PICKUP_Z and job.pickup.constant_force.is_zero_approx(),
		"Loaded reset left pickup moving")

	# Stage on the flag line. From here through delivery both trucks move only under physics.
	truck.position = Vector3(0, 2.55, -65)
	truck.rotation.y = PI
	job.toggle_hook()
	_check(not job.attached, "Hooked behind player")
	truck.rotation.y = 0
	job.pickup.rotation.y = PI
	job.toggle_hook()
	_check(not job.attached, "Hooked through pickup")
	job.pickup.rotation.y = 0
	truck.set_controls(0, 0, 1)
	await _advance(30)
	_check(job.target == "Pickup", "Missed pickup")
	job.toggle_hook()
	var length := job.cable_length
	await _advance(15, -1)
	_check(job.status == "Slack" and job.tension == 0 and job.cable_length > length, "Payout")
	paused = true
	job.toggle_hook()
	length = job.cable_length
	job.tick(DT, 1)
	_check(job.attached and job.cable_length == length, "Paused input")
	paused = false
	await _advance(40, 1)
	print("Pickup ", job.pickup.position, " ", job.status, " ", job.tension)
	_check(job.tension > 0 and job.pickup.constant_force.is_equal_approx(-truck.constant_force), "Load pair")
	job.toggle_hook()
	_check(not job.attached and job.tension == 0 and job.cable_length == 0, "Loaded detach")
	for body in [truck, job.pickup]:
		_check(body.constant_force.is_zero_approx() and body.constant_torque.is_zero_approx(), "Residual load")
	await _advance(90)
	_check(not job.delivered and deliveries == 0, "Failed pull awarded delivery")
	job.toggle_hook()
	_check(job.status == "Slack", "Retry inherited load")
	await _advance(210, 1)
	print("Reel ", truck.position, " ", job.pickup.position, " ", job.status)
	_check(job.pickup.position.z > -73 and not job.delivered, "Pickup did not move out of bog")
	truck.set_controls(-1, 0, 0)
	await _advance(240)
	print("Reverse ", truck.position, " ", job.pickup.position, " ", job.status)
	_check(job.delivered and deliveries == 1 and not job.attached, "Delivery and auto-release")
	truck.set_controls(0, 0, 1)
	await _advance(120)
	job.pickup.position.z = -69
	await _advance(5)
	job.pickup.position.z = -62
	await _advance(30)
	_check(deliveries == 1, "Duplicate delivery")
	_reset()
	_check(not job.delivered and job.pickup.position.z == course.PICKUP_Z, "Job reset")
	_check(job.pickup.linear_velocity.is_zero_approx() and job.pickup.wheel_angles[0] == 0, "Pickup reset")
	job.pickup.position.z = -62
	await _advance(30)
	_check(not job.delivered and deliveries == 1, "Delivery without winching")
	_check(job._in_zone(), "Expected grounded pickup in landing")
	job.pickup.rotation.z = PI
	_check(not job._in_zone(), "Inverted pickup counted")
	job.pickup.rotation.z = 0
	job.pickup.position.y += 2
	_check(not job._in_zone(), "Airborne pickup counted")
	_reset()
	truck.position = Vector3(0, 2.55, -70)
	truck.set_controls(1, 0, 0)
	await _advance(180)
	_check(job.pickup.position.z < -78.1 and truck.position.z - job.pickup.position.z > 4.3,
		"Truck drove through pickup")
	_reset()
	truck.cycle_range()
	truck.cycle_range()
	truck.set_controls(1, 0, 0)
	for i in 1500:
		await _advance(1)
		if truck.position.z <= -65:
			break
	truck.set_controls(0, 0, 1)
	await _advance(90)
	job.toggle_hook()
	await _advance(210, 1)
	truck.set_controls(-1, 0, 0)
	await _advance(360)
	print("Full drive ", truck.position, " pickup ", job.pickup.position, " deliveries ", deliveries)
	_check(job.delivered and deliveries == 2, "Full 4L drive and second delivery")
	quit(1 if failed else 0)
