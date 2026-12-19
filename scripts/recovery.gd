extends Node3D

signal delivery_completed

const Truck := preload("res://scripts/truck.gd")
const MAX_LENGTH := 18.0
const MIN_LENGTH := 0.8
const REEL_SPEED := 2.0
const MAX_FORCE := 14000.0
const SPRING := 22000.0
const DAMPING := 6200.0

var pickup := Truck.new()
var attached := false
var target := ""
var tension := 0.0
var cable_length := 0.0
var status := ""
var delivered := false

var _truck: Truck
var _course
var _wheels: Array[Node3D] = []
var _pulled_metres := 0.0


func setup(truck: Truck, course) -> void:
	_truck = truck
	_course = course
	process_mode = Node.PROCESS_MODE_PAUSABLE
	pickup.name = "StrandedPickup"
	var z: float = course.PICKUP_Z
	pickup.position = to_local(Vector3(0, course.height_at(0, z) + Truck.REST_HEIGHT, z))
	add_child(pickup)
	var visual = preload("res://scripts/truck_visual.gd")
	visual.build_stranded(pickup)
	for i in 4:
		var wheel := Node3D.new()
		pickup.add_child(wheel)
		visual.build_wheel(wheel)
		_wheels.append(wheel)
	reset_job()


func reset_job() -> void:
	_release()
	pickup.reset_truck()
	_update_wheels()
	delivered = false
	_pulled_metres = 0.0


func _update_wheels() -> void:
	for i in 4:
		_wheels[i].position = pickup.wheel_centers[i]
		_wheels[i].rotation.x = pickup.wheel_angles[i]


func fairlead() -> Vector3:
	return _truck.to_global(Vector3(0, -0.095, -2.41))


func _eye() -> Vector3:
	return pickup.to_global(Vector3(0, -0.12, 2.35))


func hook_point() -> Vector3:
	match target:
		"Pickup": return _eye()
		"Anchor": return _course.anchor_point()
		_: return fairlead()


func _valid(kind: String, line: Vector3) -> bool:
	var distance := line.length()
	if distance < 0.1 or distance > MAX_LENGTH or -_truck.global_basis.z.dot(line) <= 0:
		return false
	if kind == "Pickup":
		return pickup.global_basis.z.dot(-line) > 0
	# A fixed line must also clear the other chassis.
	var ray := PhysicsRayQueryParameters3D.create(fairlead(), fairlead() + line, 2, [_truck.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _select() -> void:
	target = ""
	if delivered:
		return
	var anchor: Vector3 = _course.anchor_point() - fairlead()
	var eye := _eye() - fairlead()
	if _valid("Anchor", anchor):
		target = "Anchor"
	if _valid("Pickup", eye) and (target.is_empty() or eye.length() < anchor.length()):
		target = "Pickup"


func toggle_hook() -> void:
	if get_tree().paused:
		return
	if attached:
		_release()
		return
	_select()
	if not target.is_empty():
		attached = true
		cable_length = clampf(fairlead().distance_to(hook_point()) + 0.3, MIN_LENGTH, MAX_LENGTH)
		status = "Slack"


func _release() -> void:
	attached = false
	target = ""
	status = ""
	cable_length = 0.0
	tension = 0.0
	_load(_truck, Vector3.ZERO, Vector3.ZERO)
	_load(pickup, Vector3.ZERO, Vector3.ZERO)


# Only the cable uses persistent loads. Replace both each tick so release can cancel immediately.
func _load(body: Truck, force: Vector3, offset: Vector3) -> void:
	body.constant_force = force
	body.constant_torque = offset.cross(force)


func _velocity(body: Truck, offset: Vector3) -> Vector3:
	return body.linear_velocity + body.angular_velocity.cross(offset)


func tick(delta: float, reel: float) -> void:
	if get_tree().paused:
		return
	_update_wheels()
	# Extra drag while the axles are buried, falling away on the approach to sand.
	var buried := 1.0 - smoothstep(_course.PICKUP_Z, _course.BOG_START, pickup.global_position.z)
	pickup.set_controls(0, 0, buried * 0.18)
	if attached:
		_pull(delta, reel)
	else:
		_select()
	if not delivered and _pulled_metres >= 1.0 and _in_zone():
		delivered = true
		_release()
		delivery_completed.emit()


func _pull(delta: float, reel: float) -> void:
	var line := hook_point() - fairlead()
	if not _valid(target, line):
		_release()
		return
	var direction := line.normalized()
	var front := fairlead() - _truck.global_position
	var rear := hook_point() - pickup.global_position
	var separating := -_velocity(_truck, front).dot(direction)
	if target == "Pickup":
		separating += _velocity(pickup, rear).dot(direction)
	cable_length = clampf(cable_length - clampf(reel, -1, 1) * REEL_SPEED * delta, MIN_LENGTH, MAX_LENGTH)
	var stretch := line.length() - cable_length
	var pull := clampf(stretch * SPRING + separating * DAMPING, 0, MAX_FORCE) if stretch > 0 else 0.0
	tension = pull / MAX_FORCE
	status = "Slack" if pull == 0 else ("Overload" if pull == MAX_FORCE else "Pulling")
	_load(_truck, direction * pull, front)
	if target == "Pickup":
		_load(pickup, -direction * pull, rear)
		# Count travel toward the landing under tension, excluding vertical bounce.
		if pull > 0 and direction.z < 0:
			_pulled_metres = maxf(0, _pulled_metres + pickup.linear_velocity.z * delta)


func _in_zone() -> bool:
	var p := pickup.global_position
	return (absf(p.x) <= _course.DROP_HALF_WIDTH
		and p.z >= _course.DROP_MIN_Z and p.z <= _course.DROP_MAX_Z
		and pickup.global_basis.y.y > 0.8 and pickup.wheel_contacts.count(true) >= 3
		and absf(p.y - _course.height_at(p.x, p.z) - Truck.REST_HEIGHT) < 0.4)


func pulled_metres() -> float:
	return _pulled_metres


func restore_progress(metres: float) -> void:
	reset_job()
	_pulled_metres = metres
