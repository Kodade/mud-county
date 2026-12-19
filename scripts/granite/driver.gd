extends Node3D

var trail := preload("res://scripts/granite/trail.gd").new()
var truck := preload("res://scripts/truck.gd").new()
var wagon := preload("res://scripts/granite/wagon.gd").new()
var sound := preload("res://scripts/granite/sound.gd").new()
var effects := preload("res://scripts/granite/effects.gd").new()
var cab: Camera3D
var in_cab := true
var finished := false
var throttle := 0.0
var yaw := 0.0
var elevation := 0.0
@onready var guide := $Overlay/Guide
@onready var chase: Camera3D = $Chase


func _ready() -> void:
	truck.position = Vector3(0, truck.REST_HEIGHT, 0)
	for child in [trail, truck, effects]:
		child.process_mode = PROCESS_MODE_PAUSABLE
		add_child(child)
	truck.add_child(wagon)
	truck.add_child(sound)
	# Effects run after the truck has completed suspension and drivetrain work.
	effects.vehicle = truck
	sound.contacts = effects.tires
	effects.sampled.connect(_update_audio)
	cab = wagon.get_node("DriverCamera")
	get_tree().root.focus_exited.connect(_pause)
	_restart()


func _restart() -> void:
	get_tree().paused = false
	finished = false
	truck.reset_truck()
	truck.range_name = "4L"
	throttle = 0
	effects.reset()
	sound.reset()
	guide.intro = 1.0
	guide.feedback = 0
	in_cab = true
	cab.make_current()
	_follow(0)
	_update_wagon(0.0)
	truck.reset_physics_interpolation()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_pause()


func _pause() -> void:
	get_tree().paused = true
	guide.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		guide.pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.18):
		guide.pad = true
	else:
		return
	guide.queue_redraw()
	if get_tree().paused:
		if event.is_action_pressed("granite"):
			get_tree().paused = false
			get_tree().change_scene_to_file("res://scenes/main.tscn")
		elif event.is_action_pressed("reset"):
			_restart()
		elif not finished and event.is_action_pressed("pause"):
			get_tree().paused = false
		return
	if event.is_action_pressed("pause"):
		_pause()
	elif event.is_action_pressed("reset"):
		_restart()
	elif event.is_action_pressed("camera_view"):
		in_cab = not in_cab
		(cab if in_cab else chase).make_current()
	elif event.is_action_pressed("range"):
		truck.cycle_range()
		guide.feedback = 2
	elif event.is_action_pressed("rear_lock"):
		truck.toggle_rear()
		guide.feedback = 2
	elif event.is_action_pressed("front_lock"):
		truck.toggle_front()
		guide.feedback = 2


func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	if truck.position.z <= -80 and truck.wheel_contacts.has(true) and truck.global_basis.y.y > 0.5:
		finished = true
		_pause()
		return
	throttle = Input.get_axis("reverse", "accelerate")
	truck.set_controls(throttle, Input.get_axis("left", "right"), Input.get_action_strength("brake"))


func _update_audio(delta: float) -> void:
	sound.update_sound(truck, throttle, delta, in_cab)


func _update_wagon(delta: float) -> void:
	if "engine_rpm" in wagon:
		wagon.set("engine_rpm", sound.rpm)
	wagon.update_vehicle(truck, delta, in_cab)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_follow(delta)
	_update_wagon(delta)
	if absf(truck.speed_mps) > 0.35 or guide.intro < 1:
		guide.intro = maxf(0, guide.intro - delta)
	guide.feedback = maxf(0, guide.feedback - delta)
	guide.queue_redraw()


func _follow(delta: float) -> void:
	var weight := 1.0 if delta == 0 else 1.0 - exp(-7 * delta)
	var rear := truck.global_basis.z
	if rear.x * rear.x + rear.z * rear.z > 0.01:
		yaw = lerp_angle(yaw, atan2(rear.x, rear.z), weight)
	elevation = lerpf(elevation, truck.position.y, weight)
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var pivot := Vector3(truck.position.x, elevation, truck.position.z)
	var eye := pivot + back * 7.2 + back.cross(Vector3.UP) * 1.35
	eye.y += 2.9
	# Lift the boom over intervening ridges, keeping a level horizon.
	for i in range(1, 9):
		var t := i / 8.0
		var sample := pivot.lerp(eye, t)
		var clearance := trail.height_at(sample.x, sample.z) + 0.65
		eye.y += maxf(0, clearance - sample.y) / t
	chase.global_position = eye
	chase.look_at(pivot - back * 2.4)
