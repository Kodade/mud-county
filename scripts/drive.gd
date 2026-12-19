extends Node3D

const Pickup := preload("res://scripts/truck_visual.gd")
const FRONT_LOCK_WARNING := "Select 4H or 4L to lock the front axle."
var truck := preload("res://scripts/truck.gd").new()
var recovery := preload("res://scripts/recovery.gd").new()
var cable := preload("res://scripts/cable.gd").new()
var reel := 0.0
var wheels: Array[Node3D] = []
var finished := false
var previous_position := Vector3.ZERO
var sand_route := false
var map_open := false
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
	add_child(recovery)
	recovery.setup(truck, $Course)
	add_child(cable)
	Pickup.build_body(truck)
	for i in 4:
		var wheel := Node3D.new()
		truck.add_child(wheel)
		Pickup.build_wheel(wheel)
		wheels.append(wheel)
	_present(0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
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
			previous_position = truck.position
			_present(0)
		_notify_driver("Job restored" if error.is_empty() else error)
	display.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		display.pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
		display.pad = true
	if map_open:
		_map_input(event)
	elif event.is_action_pressed("pause"):
		get_tree().paused = not get_tree().paused
		display.queue_redraw()
	elif not get_tree().paused:
		if event.is_action_pressed("county_map"):
			map_open = true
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
		if event.is_action_pressed("hook"):
			recovery.toggle_hook()
		if event.is_action_pressed("reset"):
			truck.reset_truck()
			recovery.reset_job()
			reel = 0
			notice = ""
			finished = false
			throttle = 0
			previous_position = truck.position
			_present(0)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	throttle = Input.get_axis("reverse", "accelerate")
	truck.set_controls(throttle, Input.get_axis("left", "right"), Input.get_action_strength("brake"))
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
