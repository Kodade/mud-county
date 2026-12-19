extends SceneTree

const Save := preload("res://scripts/job_save.gd")

const Player := preload("res://scripts/truck.gd")
const Course := preload("res://scripts/course.gd")


class Game extends Node3D:
	var truck = Player.new()
	var recovery := preload("res://scripts/recovery.gd").new()
	var finished := true
	var sand_route := true
	var throttle := 0.0
	var reel := 0.0


var game := Game.new()
var failed := false
var folder := OS.get_temp_dir().path_join("mud-job-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()])
var path := folder.path_join("job.json")
var saves := Save.new(path)


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func _run() -> void:
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	var course := Course.new()
	course.name = "Course"
	root.add_child(game)
	game.add_child(course)
	var t = game.truck
	var job := game.recovery
	var p := job.pickup
	t.position = Vector3(0, 2.55, -66)
	t.rotation.y = 0.32
	game.add_child(t)
	game.add_child(job)
	job.setup(t, course)
	job.restore_progress(1.25)
	p.position.z = -74
	p.rotation.y = -0.14
	for i in 40:
		await physics_frame
	paused = true
	t.range_name = "4L"
	t.mud_tires = true
	t.front_locked = true
	t.rear_locked = true
	t.fuel = 33.25
	t.damage = 4.75
	_check(not saves.has_save() and saves.resume_job(game) != "", "Missing save")
	var before: Transform3D = t.global_transform
	var pickup := p.global_transform
	var error := saves.save_job(game)
	_check(error == "" and saves.has_save(), "First save failed " + error)
	if failed:
		_cleanup()
		return
	var good := FileAccess.get_file_as_string(path)
	job.attached = true
	_check(saves.save_job(game) != "", "Attached")
	job.attached = false
	job.delivered = true
	_check(saves.save_job(game) != "", "Delivered")
	job.delivered = false
	for body in [t, p]:
		body.linear_velocity = Vector3.RIGHT
		_check(saves.save_job(game) != "", "Rolling")
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.UP
		_check(saves.save_job(game) != "", "Spinning")
		body.angular_velocity = Vector3.ZERO
		body.wheel_contacts.fill(false)
		_check(saves.save_job(game) != "", "Airborne")
		body.wheel_contacts.fill(true)
		var pose: Transform3D = body.global_transform
		body.rotation.z = PI
		_check(saves.save_job(game) != "", "Inverted")
		body.global_transform = pose
	_check(FileAccess.get_file_as_string(path) == good, "Refused save altered slot")
	t.reset_truck()
	job.reset_job()
	t.position = Vector3(0, 0.95, 0)
	t.mud_tires = false
	t.front_locked = false
	t.rear_locked = false
	t.fuel = 100
	t.damage = 0
	game.finished = false
	game.sand_route = false
	game.throttle = 1
	game.reel = -1
	job.attached = true
	job.tension = 0.9
	for body in [t, p]:
		body.set_controls(1, 1, 1)
		body.constant_force = Vector3.RIGHT
		body.constant_torque = Vector3.UP
		body.linear_velocity = Vector3.BACK
		body.angular_velocity = Vector3.LEFT
	var data = JSON.parse_string(good)
	for bad in ["", "broken", "[]", '{"version":0}', '{"version":2}', good.replace("33.25", "1e310")]:
		_reject(bad)
	for patch in [{"version":[]}, {"gear":{}}, {"gear":"2H"}, {"gear":"3H"}, {"fuel":101}, {"damage":-1}, {"finished":false},
			{"pulled_metres":-1}, {"sand_route":1}, {"truck":data.pickup}, {"pickup":null},
			{"truck":[0, 0.95, 0, 0, 0, 0, 0]}, {"truck":[0, 0.95, 0, 1, 0, 0, 0]},
			{"pickup":[0, 2.55, -60, 0, 0, 0, 1]}, {"pickup":[0, 20, -78, 0, 0, 0, 1]},
			{"truck":[90, 0.95, 0, 0, 0, 0, 1]}]:
		_reject(JSON.stringify(data.merged(patch, true)))
	for key in ["truck", "pickup"]:
		for pose in [
			[5.9, 1.7, 0, 0, 0, sin(0.14), cos(0.14)],
			[-30, 1.7, 0, 0, 0, 0, 1],
			[-28, 1.7, 0, 0, sin(PI / 8), 0, cos(PI / 8)],
			[0, 0.95, 13.9, 0, 0, 0, 1],
			[0, 2.55, -82, 0, sin(PI / 8), 0, cos(PI / 8)],
		]:
			var bad: Dictionary = data.duplicate()
			bad[key] = pose
			_reject(JSON.stringify(bad))
	for pose in [
		[-29.12, 1.7, 0, 0, 0, 0, 1],
		[0, 0.95, 13.81, 0, 0, 0, 1],
		[-27.8, 1.7, 0, 0, sin(PI / 8), 0, cos(PI / 8)],
	]:
		_put(JSON.stringify(data.merged({"truck":pose}, true)))
		_check(saves.resume_job(game) == "", "Refused legal wall contact " + str(pose))
	_put(good)
	_check(Save.new(path).resume_job(game) == "", "Resume failed")
	_check(t.global_transform.is_equal_approx(before) and p.global_transform.is_equal_approx(pickup), "Poses")
	_check(t.mud_tires and t.front_locked and t.rear_locked and t.range_name == "4L", "Equipment")
	_check(t.fuel == 33.25 and t.damage == 4.75 and game.finished and game.sand_route, "Job state")
	_check(job.pulled_metres() == 1.25 and not job.attached and job.tension == 0, "Extraction")
	_check(game.throttle == 0 and game.reel == 0, "Stale input")
	for body in [t, p]:
		_check(body.linear_velocity == Vector3.ZERO and body.angular_velocity == Vector3.ZERO
			and body.constant_force == Vector3.ZERO and body.constant_torque == Vector3.ZERO
			and body._throttle == 0 and body._steering == 0 and body._brake == 0, "Stale loads")
	paused = false
	for i in 10:
		await physics_frame
	paused = true
	_check(t.position.distance_to(before.origin) < 0.05 and p.position.distance_to(pickup.origin) < 0.05, "Drift")
	_check(saves.save_job(game) == "", "Valid replacement")
	var truncated := good.to_utf8_buffer() + PackedByteArray([0]) + "garbage".to_utf8_buffer()
	for bad in [PackedByteArray(), "damaged".to_utf8_buffer(), '{"version":0}'.to_utf8_buffer(),
			'{"version":99}'.to_utf8_buffer(), truncated, good.to_utf8_buffer() + PackedByteArray([255])]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(bad)
		file.close()
		_check(saves.resume_job(game) != "", "Accepted damaged checkpoint")
		_check(saves.save_job(game) == "", "Replace invalid slot")
		var found := false
		for name in DirAccess.get_files_at(folder):
			if name.begins_with("job.json.bak.") and FileAccess.get_file_as_bytes(folder.path_join(name)) == bad:
				found = true
		_check(found, "Lost backup of %d bytes" % bad.size())
	var ford := course.route_points(true)[30]
	t.reset_truck()
	t.position = ford + Vector3.UP * Player.REST_HEIGHT
	paused = false
	for i in 40:
		await physics_frame
	paused = true
	var wet_pose: Transform3D = t.global_transform
	_check(t.water_depth > 0 and t.position.x < -18, "West ford contact")
	game.finished = false
	_check(saves.save_job(game) == "", "West ford save")
	t.reset_truck()
	_check(saves.resume_job(game) == "" and t.global_transform.is_equal_approx(wet_pose)
		and t.water_depth > 0 and t.water_depth == course.water_depth_at(t.position.x, t.position.z), "West ford restore")
	_cleanup()


func _put(content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)


func _reject(content: String) -> void:
	_put(content)
	_check(saves.resume_job(game) != "" and FileAccess.get_file_as_string(path) == content, "Accepted bad save " + content)
	_check(game.recovery.attached and game.recovery.tension == 0.9 and not game.finished
		and game.truck.position.z == 0 and game.truck.fuel == 100, "Failed resume mutated job")


func _cleanup() -> void:
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	if not failed:
		print("job_save: ok")
	quit(1 if failed else 0)
