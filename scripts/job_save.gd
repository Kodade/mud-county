extends RefCounted

const Truck := preload("res://scripts/truck.gd")
const VERSION := 1
const MAX_BYTES := 8192
# Match Truck's main collision box and the inside faces of Course._limits().
const CHASSIS := AABB(Vector3(-0.93, -0.4, -2.24), Vector3(1.86, 0.8, 4.48))
const WALL_OFFSET := 0.05
const CONTACT_SLOP := 0.005
var _path: String


func _init(path := "user://job.json") -> void:
	_path = ProjectSettings.globalize_path(path)


func has_save() -> bool:
	return FileAccess.file_exists(_path)


func save_job(game) -> String:
	var job = game.recovery
	if job.delivered:
		return "This job is already complete."
	if job.attached:
		return "Detach the cable first."
	for body in [game.truck, job.pickup]:
		if not (body.linear_velocity.length() <= 0.1 and body.angular_velocity.length() <= 0.1):
			return "Stop both trucks first."
		var basis: Basis = body.global_basis
		if (body.wheel_contacts.count(true) < 3 or not basis.is_finite()
				or not is_equal_approx(basis.determinant(), 1.0)
				or not basis.is_equal_approx(basis.orthonormalized())):
			return "Settle both trucks on the ground."
	var truck = game.truck
	var data := {
		"version": VERSION,
		"truck": _pose(truck.global_transform),
		"pickup": _pose(job.pickup.global_transform),
		"gear": truck.range_name,
		"mud_tires": truck.mud_tires,
		"front_locked": truck.front_locked,
		"rear_locked": truck.rear_locked,
		"fuel": truck.fuel,
		"damage": truck.damage,
		"pulled_metres": job.pulled_metres(),
		"finished": game.finished,
		"sand_route": game.sand_route,
	}
	var course = game.get_node("Course")
	if not _valid(data, course):
		return "Cannot save here. Check both trucks are upright on the trail."
	return _write(data, course)


func resume_job(game) -> String:
	if not has_save():
		return "No saved job."
	var data := _read()
	if data.is_empty():
		return "Empty or unreadable save."
	if not _number(data.get("version")) or data.version != VERSION:
		return "Unsupported save version."
	var course = game.get_node("Course")
	if not _valid(data, course):
		return "Invalid saved job."

	var truck = game.truck
	truck.reset_truck()
	game.recovery.restore_progress(data.pulled_metres)
	_place(truck, data.truck, course)
	_place(game.recovery.pickup, data.pickup, course)
	truck.range_name = data.gear
	truck.mud_tires = data.mud_tires
	truck.front_locked = data.front_locked
	truck.rear_locked = data.rear_locked
	truck.fuel = data.fuel
	truck.damage = data.damage
	game.finished = data.finished
	game.sand_route = data.sand_route
	game.throttle = 0.0
	game.reel = 0.0
	return ""


func _pose(t: Transform3D) -> Array:
	var q := t.basis.get_rotation_quaternion()
	return [t.origin.x, t.origin.y, t.origin.z, q.x, q.y, q.z, q.w]


func _transform(a: Array) -> Transform3D:
	var q := Quaternion(a[3], a[4], a[5], a[6])
	return Transform3D(Basis(q.normalized()), Vector3(a[0], a[1], a[2]))


func _place(body: Truck, pose: Array, course) -> void:
	body.global_transform = _transform(pose)
	body.reset_physics_interpolation()
	body.water_depth = course.water_depth_at(pose[0], pose[2])


func _number(value) -> bool:
	return (value is float or value is int) and is_finite(value)


func _valid_pose(a, course) -> bool:
	if not a is Array or a.size() != 7 or not a.all(_number):
		return false
	var q := Quaternion(a[3], a[4], a[5], a[6])
	if not q.is_normalized():
		return false
	var t := _transform(a)
	var p := t.origin
	if not p.is_finite() or t.basis.y.y <= 0.8 or not course.contains_position(p.x, p.z):
		return false
	var bounds := t * CHASSIS
	var margin := WALL_OFFSET + CONTACT_SLOP
	if (bounds.position.x < course.WEST - margin or bounds.end.x > course.EDGE + margin
			or bounds.position.z < course.END_Z - margin or bounds.end.z > course.START_Z + margin):
		return false
	if not absf(p.y - course.height_at(p.x, p.z) - Truck.REST_HEIGHT) < 0.4:
		return false
	# Reject airborne or buried axles even when the chassis centre looks plausible.
	var supported := 0
	for mount in Truck.MOUNTS:
		var foot: Vector3 = t * (mount + Vector3.DOWN * Truck.REST_HEIGHT)
		if absf(foot.y - course.height_at(foot.x, foot.z)) <= Truck.DROOP + 0.08:
			supported += 1
	return supported >= 3


func _valid(data: Dictionary, course) -> bool:
	if not _number(data.get("version")) or data.version != VERSION or data.size() != 12:
		return false
	for key in ["mud_tires", "front_locked", "rear_locked", "finished", "sand_route"]:
		if not data.get(key) is bool:
			return false
	if data.get("gear") not in ["2H", "4H", "4L"] or (data.gear == "2H" and data.front_locked):
		return false
	for key in ["fuel", "damage"]:
		if not _number(data.get(key)) or data[key] < 0 or data[key] > 100:
			return false
	if not _number(data.get("pulled_metres")) or data.pulled_metres < 0:
		return false
	if not _valid_pose(data.get("truck"), course) or not _valid_pose(data.get("pickup"), course):
		return false
	var truck := _transform(data.truck)
	var pickup := _transform(data.pickup)
	if not data.finished and truck.origin.z <= -course.FINISH and absf(truck.origin.x) < course.FLAG_HALF_WIDTH:
		return false
	var p := pickup.origin
	if (data.pulled_metres >= 1 and absf(p.x) <= course.DROP_HALF_WIDTH
			and p.z >= course.DROP_MIN_Z and p.z <= course.DROP_MAX_Z):
		return false
	# Allow resting contact, but never spawn one chassis inside the other.
	for axis: Vector3 in [truck.basis.x, truck.basis.z, pickup.basis.x, pickup.basis.z]:
		var separation := absf(axis.dot(p - truck.origin))
		if separation >= _extent(truck.basis, axis) + _extent(pickup.basis, axis):
			return true
	return false


func _extent(basis: Basis, axis: Vector3) -> float:
	return 0.9 * absf(axis.dot(basis.x)) + 2.2 * absf(axis.dot(basis.z))


func _read() -> Dictionary:
	var file := FileAccess.open(_path, FileAccess.READ)
	if not file or file.get_length() > MAX_BYTES:
		return {}
	var length := file.get_length()
	var bytes := file.get_buffer(length)
	if bytes.size() != length or bytes.has(0):
		return {}
	# Version 1 has only ASCII keys and values. Reject lossy text before parsing.
	var content := bytes.get_string_from_ascii()
	if content.to_utf8_buffer() != bytes:
		return {}
	var json := JSON.new()
	if json.parse(content) != OK or not json.data is Dictionary:
		return {}
	return json.data


func _write(data: Dictionary, course) -> String:
	var suffix := str(Time.get_ticks_usec())
	var temp := _path + ".tmp." + suffix
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return "Cannot create save."
	var content := JSON.stringify(data, "", true, true)
	var stored := file.store_string(content)
	file.flush()
	file.close()
	if not stored or FileAccess.get_file_as_string(temp) != content:
		DirAccess.remove_absolute(temp)
		return "Cannot write save."
	# Keep unrecognized bytes intact before replacing the slot, including future versions.
	if has_save() and not _valid(_read(), course):
		var backup := _path + ".bak." + suffix
		if FileAccess.file_exists(backup) or DirAccess.copy_absolute(_path, backup) != OK:
			DirAccess.remove_absolute(temp)
			return "Cannot back up previous save."
	if DirAccess.rename_absolute(temp, _path) != OK:
		DirAccess.remove_absolute(temp)
		return "Cannot replace save."
	return ""
