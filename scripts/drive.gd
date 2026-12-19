extends Node3D

const Pickup := preload("res://scripts/truck_visual.gd")
const FRONT_LOCK_WARNING := "Select 4H or 4L to lock the front axle."
var truck := preload("res://scripts/truck.gd").new()
var recovery := preload("res://scripts/recovery.gd").new()
var cable := preload("res://scripts/cable.gd").new()
var reel := 0.0
var wheels: Array[Node3D] = []
var finished := false
var fresh_start := true
var previous_position := Vector3.ZERO
var sand_route := false
var map_open := false
var weekend := preload("res://scripts/weekend.gd").new()
var records := preload("res://scripts/event_records.gd").new()
var event_props := preload("res://scripts/event_props.gd").new()
var weekend_open := false
var choice := 0
var event_mud := false
var new_best := false
var recovery_setup: Dictionary
var saves := preload("res://scripts/job_save.gd").new()
var notice := ""
var notice_time := 0.0
var throttle := 0.0
@onready var display := $Overlay/Display


func _ready() -> void:
	truck.name = "Truck"
	truck.process_mode = Node.PROCESS_MODE_PAUSABLE
	truck.position = Vector3(0, 0.95, 0)
	add_child(truck)
	truck.contacts_updated.connect(_tick_weekend)
	add_child(recovery)
	recovery.setup(truck, $Course)
	add_child(cable)
	Pickup.build_body(truck)
	for i in 4:
		var wheel := Node3D.new()
		truck.add_child(wheel)
		Pickup.build_wheel(wheel)
		wheels.append(wheel)
	add_child(event_props)
	event_props.setup(truck, $Course)
	event_props.show_event(0, false)
	get_tree().root.focus_exited.connect(_pause_on_focus_loss)
	_present(0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_pause_on_focus_loss()


func _pause_on_focus_loss() -> void:
	if get_tree().paused and not weekend_open and not map_open:
		return
	weekend_open = false
	map_open = false
	get_tree().paused = true
	display.queue_redraw()


func can_change_tires() -> bool:
	return (truck.position.length() < 3.0 and truck.linear_velocity.length() <= 0.1
		and truck.angular_velocity.length() <= 0.1 and truck.global_basis.y.y > 0.8)


func _notify_driver(message: String) -> void:
	notice = message
	notice_time = 3.0
	display.queue_redraw()


func _map_input(event: InputEvent) -> void:
	if event.is_action_pressed("county_map") or event.is_action_pressed("pause"):
		map_open = false
		get_tree().paused = false
	elif event.is_action_pressed("route_left") or event.is_action_pressed("route_right"):
		sand_route = event.is_action_pressed("route_right")
	elif event.is_action_pressed("tires"):
		if can_change_tires():
			truck.mud_tires = not truck.mud_tires
			_notify_driver("Mud tires installed" if truck.mud_tires else "Stock tires installed")
		else:
			_notify_driver("Stop at Start to change tires.")
	elif event.is_action_pressed("save_job"):
		var error := saves.save_job(self)
		_notify_driver("Job saved" if error.is_empty() else error)
	elif event.is_action_pressed("resume_job"):
		var error := saves.resume_job(self)
		if error.is_empty():
			fresh_start = false
			previous_position = truck.position
			_present(0)
		_notify_driver("Job restored" if error.is_empty() else error)
	display.queue_redraw()


func can_preview() -> bool:
	return fresh_start and weekend.mode == 0 and can_start_weekend()


func can_start_weekend() -> bool:
	return weekend.mode != 0 or (can_change_tires() and not recovery.attached
		and not finished and not recovery.delivered and recovery.pulled_metres() == 0)


func _weekend_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("weekend_board") or (
			weekend.mode != 0 and event.is_action_pressed("county_map")):
		weekend_open = false
		get_tree().paused = false
	elif event.is_action_pressed("route_left"):
		choice = wrapi(choice - 1, 0, 4)
	elif event.is_action_pressed("route_right"):
		choice = wrapi(choice + 1, 0, 4)
	elif event.is_action_pressed("tires"):
		event_mud = not event_mud
	elif event.is_action_pressed("start_event"):
		if choice != 0 and not can_start_weekend():
			_notify_driver("Reset Recovery and stop at Start first.")
			return
		weekend_open = false
		get_tree().paused = false
		# Selecting the current Recovery job must never erase progress.
		if choice != 0 or weekend.mode != 0:
			_restart(choice)
	display.queue_redraw()


func _restart(mode: int) -> void:
	var returning := mode == 0 and weekend.mode != 0
	if mode != 0 and weekend.mode == 0:
		recovery_setup = {
			"mud": truck.mud_tires, "gear": truck.range_name,
			"front": truck.front_locked, "rear": truck.rear_locked,
			"fuel": truck.fuel, "damage": truck.damage,
		}
	weekend.start(mode)
	new_best = false
	truck.reset_truck()
	recovery.reset_job()
	recovery.visible = mode == 0
	# Disabling the subtree also removes the hidden pickup from physics.
	recovery.process_mode = Node.PROCESS_MODE_PAUSABLE if mode == 0 else Node.PROCESS_MODE_DISABLED
	if returning:
		truck.mud_tires = recovery_setup.mud
		truck.range_name = recovery_setup.gear
		truck.front_locked = recovery_setup.front
		truck.rear_locked = recovery_setup.rear
		truck.fuel = recovery_setup.fuel
		truck.damage = recovery_setup.damage
	elif mode != 0:
		truck.mud_tires = event_mud
		if mode == weekend.BOG:
			var z := weekend.BOG_START_Z
			truck.position = Vector3(0, $Course.height_at(0, z) + truck.REST_HEIGHT, z)
	event_props.show_event(mode, weekend.cargo)
	reel = 0
	notice = ""
	finished = false
	fresh_start = mode == 0 and truck.fuel == 100 and truck.damage == 0
	throttle = 0
	previous_position = truck.position
	_present(0)
	truck.reset_physics_interpolation()
	$Camera3D.reset_physics_interpolation()


func _tick_weekend(delta: float) -> void:
	if weekend.mode == 0 or weekend.state == "complete" or weekend.state == "failed":
		return
	weekend.tick(truck, delta, throttle)
	if weekend.state == "complete":
		event_props.show_event(weekend.mode, weekend.cargo)
		var error := records.submit(weekend.mode, weekend.elapsed)
		new_best = records.improved
		if not error.is_empty():
			_notify_driver(error)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		display.pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
		display.pad = true
	if weekend_open:
		_weekend_input(event)
	elif map_open:
		_map_input(event)
	elif event.is_action_pressed("pause"):
		get_tree().paused = not get_tree().paused
		display.queue_redraw()
	elif not get_tree().paused:
		if event.is_action_pressed("granite") and can_preview():
			get_tree().change_scene_to_file("res://scenes/granite.tscn")
			return
		if event.is_action_pressed("weekend_board") or event.is_action_pressed("county_map"):
			weekend_open = weekend.mode != 0 or event.is_action_pressed("weekend_board")
			map_open = not weekend_open
			choice = weekend.mode
			get_tree().paused = true
			notice = ""
			display.queue_redraw()
			return
		if event.is_action_pressed("rear_lock"):
			truck.toggle_rear()
		if event.is_action_pressed("front_lock"):
			if truck.range_name == "2H":
				_notify_driver(FRONT_LOCK_WARNING)
			else:
				truck.toggle_front()
		if event.is_action_pressed("range"):
			truck.cycle_range()
			if truck.range_name != "2H" and notice == FRONT_LOCK_WARNING:
				notice = ""
				display.queue_redraw()
		if weekend.mode == 0 and event.is_action_pressed("hook"):
			recovery.toggle_hook()
		if event.is_action_pressed("reset"):
			_restart(weekend.mode)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	throttle = Input.get_axis("reverse", "accelerate")
	truck.set_controls(throttle, Input.get_axis("left", "right"), Input.get_action_strength("brake"))
	if weekend.mode != 0:
		return
	if throttle != 0 or not can_change_tires():
		fresh_start = false
	reel = Input.get_axis("pay_out", "reel_in")
	recovery.tick(delta, reel)
	var finish_z: float = -$Course.FINISH
	if not finished and previous_position.z > finish_z and truck.position.z <= finish_z:
		var t := inverse_lerp(previous_position.z, truck.position.z, finish_z)
		finished = absf(lerpf(previous_position.x, truck.position.x, t)) < $Course.FLAG_HALF_WIDTH
	previous_position = truck.position


func _process(delta: float) -> void:
	if notice != "":
		notice_time -= delta
		if notice_time <= 0:
			notice = ""
			display.queue_redraw()
	if not get_tree().paused:
		_present(delta)


func _present(delta: float) -> void:
	for i in 4:
		wheels[i].position = truck.wheel_centers[i]
		wheels[i].rotation = Vector3(truck.wheel_angles[i], truck.steer_angle if i < 2 else 0.0, 0)
	$Camera3D.follow(truck, $Course, recovery, delta)
	cable.update_line(recovery)
	$Motor.update_winch(recovery, reel)
	var z := truck.position.z
	$Motor.update_sound(truck, throttle, truck.position.x >= -$Course.EDGE and ((z <= -24 and z >= -48) or z <= $Course.BOG_START))
	display.queue_redraw()
