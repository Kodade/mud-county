extends SceneTree

const Weekend := preload("res://scripts/weekend.gd")
const Truck := preload("res://scripts/truck.gd")
const Course := preload("res://scripts/course.gd")
const STEP := 1.0 / 60.0
var event := Weekend.new()
var truck := Truck.new()
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func _run() -> void:
	var course := Course.new()
	root.add_child(course)
	root.add_child(truck)
	_test_delivery()
	_test_races()
	for mode in [Weekend.BOG, Weekend.CLIMB, Weekend.DELIVERY]:
		var z := Weekend.BOG_START_Z if mode == Weekend.BOG else 0.0
		truck.reset_truck()
		truck.position = Vector3(0, course.height_at(0, z) + Truck.REST_HEIGHT, z)
		event.start(mode)
		for i in 180:
			await physics_frame
			event.tick(truck, STEP, 0)
		print("idle ", truck.position, " ", truck.linear_velocity, " ", event.state, " ", event.elapsed)
		_check(event.state == "ready", "Idle started timer")
		truck.range_name = "4L"
		for i in 1800:
			var stop: bool = mode == Weekend.DELIVERY and truck.position.z <= -58
			truck.set_controls(0 if stop else 1, 0, 1 if stop else 0)
			await physics_frame
			event.tick(truck, STEP, 0 if stop else 1)
			if event.state in ["complete", "failed"]:
				break
		print("4L mode ", mode, " ", truck.position, " ", event.elapsed, " ", event.reason)
		_check(event.state == "complete", "Stock 4L finish")
	quit(1 if failed else 0)


func _test_delivery() -> void:
	truck.wheel_contacts.fill(true)
	event.tick(truck, STEP, 1)
	_check(event.mode == 0 and event.state == "ready" and not event.cargo, "Recovery default")
	event.start(Weekend.DELIVERY)
	truck.position = Vector3(-18, 1, -30)
	event.tick(truck, STEP, 0)
	_check(event.state == "running" and event.progress > 0 and event.cargo, "Sand Loop")
	for outside in [Vector3(3.01, 1, -61), Vector3(0, 1, -56.99), Vector3(0, 1, -65.01)]:
		truck.position = outside
		event.tick(truck, 1, 0)
		_check(event.cargo, "Outside landing")
	truck.position = Vector3(-3, 1, -65)
	event.tick(truck, 0.75, 0)
	truck.linear_velocity.x = 1
	event.tick(truck, 1, 0)
	truck.linear_velocity = Vector3.ZERO
	event.tick(truck, 0.5, 0)
	_check(event.cargo, "Interrupted stop")
	truck.rotation.z = PI
	event.tick(truck, 1, 0)
	truck.rotation = Vector3.ZERO
	truck.wheel_contacts.fill(false)
	event.tick(truck, 1, 0)
	truck.wheel_contacts.fill(true)
	for i in 59:
		event.tick(truck, STEP, 0)
	_check(event.cargo and event.progress < 1, "Need full second upright and grounded")
	event.tick(truck, STEP, 0)
	_check(event.state == "complete" and not event.cargo and event.progress == 1, "Unload")
	var result := event.elapsed
	event.tick(truck, 1, 1)
	_check(event.elapsed == result and not event.cargo, "Single delivery")
	event.start(Weekend.DELIVERY)
	event.tick(truck, STEP, 1)
	_check(event.cargo, "Fresh hold on retry")


func _test_races() -> void:
	event.start(Weekend.CLIMB)
	truck.position = Vector3.ZERO
	truck.linear_velocity.z = -0.5
	event.tick(truck, STEP, 0)
	truck.linear_velocity = Vector3.ZERO
	_check(event.elapsed == STEP, "Coasting starts clock")
	truck.position = Vector3(-4.36, 0, -30)
	event.tick(truck, STEP, 1)
	truck.position = Vector3(0, 0, -65)
	event.tick(truck, STEP, 1)
	_check(event.state == "failed" and event.reason != "", "No bypass and re-entry")
	event.start(Weekend.CLIMB)
	_check(event.elapsed == 0 and event.progress == 0 and event.reason == "", "Retry")
	truck.position.x = 4.35
	truck.wheel_contacts.fill(false)
	event.tick(truck, STEP, 1)
	_check(event.state == "failed", "Airborne crossing")
	truck.wheel_contacts.fill(true)
	event.start(Weekend.CLIMB)
	event.tick(truck, STEP, 1)
	_check(event.state == "complete", "Flag edge included")
	for z in [-25.8, -26.0, -37.0]:
		event.start(Weekend.BOG)
		truck.position = Vector3(3.01 if z == -37 else 0, 0, z)
		event.tick(truck, STEP, -1 if z == -26 else 0)
		_check(event.state == "failed", "Bog reverse, run-up or lane exit")
	for late in [false, true]:
		event.start(Weekend.BOG)
		truck.position = Vector3(0, 0, -26)
		event.tick(truck, STEP, 1)
		_check(event.elapsed == STEP, "Throttle starts clock")
		truck.position.z = -37
		for i in 1198:
			event.tick(truck, STEP, 0)
		_check(event.state == "running" and event.progress == 0.5, "Bog halfway")
		truck.position = Vector3(3, 0, -48)
		event.tick(truck, STEP + (0.001 if late else 0.0), 1)
		_check(event.state == ("failed" if late else "complete"), "20 second boundary")
	event.start(Weekend.BOG)
	truck.position.z = -47
	event.tick(truck, 20, 1)
	_check(event.state == "failed", "Timeout short of line")
