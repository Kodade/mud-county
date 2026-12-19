extends SceneTree

var course := preload("res://scripts/course.gd").new()
var truck := preload("res://scripts/truck.gd").new()
var camera := preload("res://scripts/chase.gd").new()
var job := preload("res://scripts/recovery.gd").new()
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok and not failed:
		push_error(message)
		failed = true


func _run() -> void:
	root.add_child(course)
	truck.position.y = truck.REST_HEIGHT
	root.add_child(truck)
	root.add_child(camera)
	root.add_child(job)
	job.setup(truck, course)
	await physics_frame
	await physics_frame
	var path := course.route_points(true)
	var cut := course.route_points(false)
	_check(path[0] == cut[0] and path[-1] == cut[-1], "Routes must share endpoints")
	_check(not course.contains_position(-31, -30) and not course.contains_position(0, -85),
		"Invalid save bounds")
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])
		_probe(path[i - 1].lerp(path[i], 0.37))
	_check(length > 77 and path[30].x < -18, "Missing west detour")
	camera.follow(truck, course, job, 0)
	var entered := false
	var submerged := false
	var exited := false
	var next := 1
	var error := 0.0
	for tick in 1800:
		var p := truck.position
		while next < path.size() - 1 and path[next].distance_squared_to(p) < path[next - 1].distance_squared_to(p):
			next += 1
		var nearest := path[next - 1]
		error = maxf(error, Vector2(p.x - nearest.x, p.z - nearest.z).length())
		var depth := truck.water_depth
		if depth > 0.01 and depth < course.DEPTH - 0.01 and not submerged:
			entered = true
		if absf(depth - course.DEPTH) < 0.001:
			submerged = true
		if submerged and p.z < course.FORD_END - 2 and truck.wheel_contacts.count(true) == 4:
			_check(depth == 0, "Water depth persisted on dry sand")
			exited = true
		camera.follow(truck, course, job, 1.0 / 60)
		_check(camera.position.distance_to(p) < 10 and camera.is_position_in_frustum(p), "Camera lost truck")
		if p.z <= -course.FINISH:
			break
		# Aim four samples up the route, slowing enough to retain steering lock.
		var target := path[mini(next + 3, path.size() - 1)]
		var local := truck.to_local(target)
		var steer := clampf(2.4 * atan2(local.x, -local.z), -1, 1)
		truck.set_controls(clampf(5.0 - truck.speed_mps, 0, 1), steer, 0)
		await physics_frame
	print("Sand Loop %.1f m, max deviation %.2f m, finish " % [length, error], truck.position)
	_check(entered and submerged and exited, "Expected partial entry, full ford depth and dry exit")
	_check(error < 2.5 and truck.range_name == "2H", "Missed crossing or left sand route")
	_check(truck.position.z <= -course.FINISH and absf(truck.position.x) < 2, "Missed flags")
	job.toggle_hook()
	_check(job.target == "Pickup", "Pickup unavailable from loop")
	quit(1 if failed else 0)


func _probe(p: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4, p + Vector3.DOWN * 4, 1)
	var hit := course.get_world_3d().direct_space_state.intersect_ray(query)
	_check(course.contains_position(p.x, p.z) and not hit.is_empty(), "Gap at %s" % p)
	if hit.is_empty():
		return
	var depth := course.water_depth_at(p.x, p.z)
	var surface := "water" if depth > 0 else "sand"
	_check(hit.collider.get_meta("surface") == surface, "Wrong surface at %s" % p)
	_check(absf(hit.position.y - course.height_at(p.x, p.z)) < 0.001, "Height mismatch")
	if depth > 0:
		_check(hit.collider.get_meta("water_depth") >= depth - 0.001 and absf(hit.position.y + depth) < 0.001,
			"Wrong ford depth")
