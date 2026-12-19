extends SceneTree

const Truck := preload("res://scripts/truck.gd")
var truck := Truck.new()
var failed := false
var road: Array[StaticBody3D] = []


func _initialize() -> void:
	# Accelerate headless runs while preserving the normal 1/60 s step.
	Engine.physics_ticks_per_second = 300
	Engine.time_scale = 5.0
	_run.call_deferred()


func _patch(start: float, end: float, height: float, grade: float) -> void:
	var body := StaticBody3D.new()
	body.set_meta("surface", "sand")
	var shape := BoxShape3D.new()
	shape.size = Vector3(60, 1, (end - start) * sqrt(1 + grade * grade))
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = -0.5
	body.add_child(collision)
	body.rotation.x = atan(grade)
	body.position = Vector3(0, height + (end - start) * grade / 2, -(start + end) / 2)
	root.add_child(body)
	road.append(body)


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func _drive(ticks: int, throttle: float, steering := 0.0, brake := 0.0) -> void:
	truck.set_controls(throttle, steering, brake)
	for tick in ticks:
		await physics_frame
		if not truck.global_transform.is_finite() or truck.global_basis.y.y < 0.85:
			_check(false, "Unstable chassis")
			return


func _report(label: String) -> void:
	print("%s position=%s speed=%.2f slip=%.2f" % [
		label, truck.position, truck.speed_mps, truck.slip])


func _run() -> void:
	_patch(-40, 24, 0, 0)
	_patch(24, 28, 0, 0)
	_patch(28, 44, 0, 0.1)
	_patch(44, 48, 1.6, 0)
	_patch(48, 200, 1.6, 0)
	truck.position = Vector3(0, 0.95, 0)
	root.add_child(truck)
	await _drive(120, 0)
	_report("idle")
	_check(truck.position.distance_to(Vector3(0, 0.95, 0)) < 0.02, "Idle drift")
	_check(truck.wheel_contacts.count(true) == 4, "Missing contact")
	truck.position.y += 0.5
	await _drive(4, 0)
	_check(not truck.wheel_contacts.has(true), "Unexpected airborne contact")
	await _drive(120, 0)
	_check(truck.wheel_contacts.count(true) == 4, "Missing landing contact")
	await _drive(120, 1)
	_check(truck.wheel_centers[0].y < truck.wheel_centers[2].y - 0.01, "Suspension travel")
	await _drive(90, 0, 0, 1)
	_report("braked")
	_check(absf(truck.speed_mps) < 0.05 and truck.position.z < -4, "Brake")
	await _drive(90, -1)
	_report("reverse")
	_check(truck.speed_mps < -2, "Reverse")
	truck.reset_truck()
	await _drive(120, 1, 0.7)
	_report("right")
	_check(truck.position.x > 1, "Right turn")

	truck.reset_truck()
	await _drive(600, 1)
	_report("sand 2H")
	_check(-truck.position.z > 48, "Sand climb")
	for i in [1, 2, 3]:
		road[i].set_meta("surface", "mud")
	truck.reset_truck()
	await _drive(600, 1)
	_report("mud 2H")
	_check(truck.wheel_contacts.count(true) == 4, "Missing slope contact")
	var stuck := truck.position
	_check(-stuck.z > 28 and -stuck.z < 44, "Expected bog on slope")
	_check(truck.slip > 0.3 and absf(truck.speed_mps) < 0.1, "Expected wheelspin")
	var rear := truck.wheel_angles[2]
	truck.position.y += 0.5
	await _drive(4, 0)
	_check(not truck.wheel_contacts.has(true), "Unexpected airborne contact")
	await _drive(120, 0)
	_check(truck.wheel_contacts.count(true) == 4, "Missing landing contact")
	await _drive(120, 1)
	_check(absf(truck.wheel_angles[2] - rear) > 5, "Rear wheel spin")
	_check(truck.position.distance_to(stuck) < 0.15, "Stuck drift")
	truck.reset_truck()
	await _drive(60, 0)
	_report("reset")
	_check(truck.position.distance_to(Vector3(0, 0.95, 0)) < 0.02, "Reset position")
	_check(truck.linear_velocity.length() < 0.05 and truck.angular_velocity.length() < 0.05, "Reset motion")
	await _drive(600, 1)
	truck.cycle_range()
	_check(truck.range_name == "4H", "4H selection")
	truck.position.y += 0.5
	await _drive(4, 0)
	_check(not truck.wheel_contacts.has(true), "Unexpected airborne contact")
	await _drive(120, 0)
	_check(truck.wheel_contacts.count(true) == 4, "Missing landing contact")
	await _drive(120, 1)
	_report("mud 4H")
	_check(-truck.position.z > -stuck.z + 0.5, "4H progress")
	await _drive(90, 0, 0, 1)
	var parked := truck.position
	await _drive(120, 0, 0, 1)
	_check(truck.position.distance_to(parked) < 0.05, "Brake drift on grade")
	truck.cycle_range()
	_check(truck.range_name == "4L", "4L selection")
	await _drive(120, 1)
	_report("mud 4L on grade")
	_check(truck.speed_mps > 1.5 and truck.slip < 0.1, "Low range grip")
	await _drive(480, 1)
	_report("mud 4L")
	_check(-truck.position.z > 48, "Low range recovery")
	truck.cycle_range()
	_check(truck.range_name == "2H", "2H selection")
	quit(1 if failed else 0)
