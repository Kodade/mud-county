extends SceneTree

const Truck := preload("res://scripts/truck.gd")
const GRADE := 0.10
var truck := Truck.new()
var left: StaticBody3D
var right: StaticBody3D
var failed := false


func _initialize() -> void:
	Engine.physics_ticks_per_second = 300
	Engine.time_scale = 5.0
	_run.call_deferred()


func _box(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.rotation.x = atan(GRADE)
	body.position = body.basis * center
	root.add_child(body)
	return body


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _start(surface: String, split := false) -> void:
	left.set_meta("surface", surface)
	right.set_meta("surface", "sand" if split else surface)
	truck.reset_truck()
	truck.mud_tires = false
	truck.set_controls(0, 0, 1)
	await _ticks(30)
	_check(truck.fuel == 100 and truck.damage == 0, "Idle fuel or damage")
	truck.set_controls(1, 0, 0)


func _drive(label: String, ticks := 180) -> float:
	await _ticks(ticks)
	print("%s %.2f m, slip %.2f, fuel %.2f" % [label, -truck.position.z, truck.slip, truck.fuel])
	_check(truck.damage == 0, "Normal driving damage")
	return -truck.position.z


func _run() -> void:
	left = _box(Vector3(-10, -0.5, 0), Vector3(20, 1, 150))
	right = _box(Vector3(10, -0.5, 0), Vector3(20, 1, 150))
	for lane in [left, right]:
		lane.set_meta("water_depth", 0.35)
	_box(Vector3(0, 2, -40), Vector3(40, 4, 1))
	truck.rotation.x = atan(GRADE)
	truck.position.y = Truck.REST_HEIGHT
	root.add_child(truck)

	await _start("sand")
	var sand := await _drive("sand")
	var fuel := truck.fuel
	_check(fuel < 100, "No fuel burn")
	await _ticks(360)
	print("Impact damage ", truck.damage)
	_check(truck.damage > 10 and truck.damage <= 100, "Wall impact damage")
	var damage := truck.damage
	await _start("sand")
	truck.damage = damage
	await _ticks(180)
	_check(-truck.position.z < sand * 0.9, "Damage did not reduce output")

	await _start("water")
	var water := await _drive("water")
	_check(is_equal_approx(truck.water_depth, 0.35), "Depth reading")
	_check(water > 3 and water < sand * 0.9, "Water drag or stall")
	await _start("mud")
	_check(truck.water_depth == 0, "Stale water depth")
	var bog := await _drive("mud")
	_check(bog < 0.2 and truck.slip > 0.3 and truck.fuel < fuel - 0.5, "Bog fuel burn")
	await _start("mud")
	truck.mud_tires = true
	_check(await _drive("tires") > bog + 1, "Mud tire traction")
	await _start("mud", true)
	var open := await _drive("split open")
	await _start("mud", true)
	truck.toggle_rear()
	_check(await _drive("split rear locked") > open + 1, "Rear torque transfer")
	await _start("mud", true)
	truck.cycle_range()
	var high := await _drive("split 4H")
	await _start("mud", true)
	truck.cycle_range()
	truck.toggle_front()
	_check(await _drive("split front locked") > high + 0.2, "Front torque transfer")
	truck.cycle_range()
	_check(truck.front_locked, "4L lost front lock")
	truck.cycle_range()
	_check(not truck.front_locked, "2H retained front lock")
	truck.toggle_front()
	_check(not truck.front_locked, "2H front lock")

	await _start("sand")
	truck.cycle_range()
	truck.set_controls(0, 1, 1)
	await _ticks(40)
	var unlocked := absf(truck.steer_angle)
	truck.toggle_rear()
	await _ticks(20)
	var rear := absf(truck.steer_angle)
	truck.toggle_front()
	await _ticks(20)
	_check(unlocked > rear and rear > absf(truck.steer_angle), "Locker turning penalty")

	await _start("mud")
	truck.mud_tires = true
	truck.toggle_rear()
	_check(await _drive("equipped 2H", 1200) > 20, "2H escape")
	truck.cycle_range()
	truck.toggle_front()
	truck.damage = 70
	truck.fuel = 0
	truck.reset_truck()
	_check(truck.mud_tires and not truck.front_locked and not truck.rear_locked, "Equipment reset")
	_check(truck.range_name == "2H" and truck.damage == 0 and truck.fuel == 100, "Service reset")
	await _start("sand")
	truck.fuel = 0.01
	await _ticks(180)
	_check(truck.fuel == 0 and truck.speed_mps < 0 and truck.position.z > 0,
		"Empty tank propulsion")
	quit(1 if failed else 0)
