extends Node3D

const Pickup := preload("res://scripts/truck_visual.gd")
var truck := preload("res://scripts/truck.gd").new()
var wheels: Array[Node3D] = []
var finished := false
var throttle := 0.0
@onready var display := $Overlay/Display


func _ready() -> void:
	truck.name = "Truck"
	truck.process_mode = Node.PROCESS_MODE_PAUSABLE
	truck.position = Vector3(0, 0.95, 0)
	add_child(truck)
	Pickup.build_body(truck)
	for i in 4:
		var wheel := Node3D.new()
		truck.add_child(wheel)
		Pickup.build_wheel(wheel)
		wheels.append(wheel)
	_present(0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		get_tree().paused = true
		display.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		display.pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
		display.pad = true
	if event.is_action_pressed("pause"):
		get_tree().paused = not get_tree().paused
		display.queue_redraw()
	elif not get_tree().paused:
		if event.is_action_pressed("range"):
			truck.cycle_range()
		if event.is_action_pressed("reset"):
			truck.reset_truck()
			finished = false
			throttle = 0
			_present(0)


func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	throttle = Input.get_axis("reverse", "accelerate")
	truck.set_controls(throttle, Input.get_axis("left", "right"), Input.get_action_strength("brake"))
	if truck.position.z <= $Course.point_at(1).z:
		finished = true


func _process(delta: float) -> void:
	if not get_tree().paused:
		_present(delta)


func _present(delta: float) -> void:
	for i in 4:
		wheels[i].position = truck.wheel_centers[i]
		wheels[i].rotation = Vector3(truck.wheel_angles[i], truck.steer_angle if i < 2 else 0.0, 0)
	$Camera3D.follow(truck, $Course, delta)
	$Motor.update_sound(truck, throttle, truck.position.z <= -24 and truck.position.z >= -48)
	display.queue_redraw()
