extends RefCounted

const Course := preload("res://scripts/course.gd")
enum { RECOVERY, DELIVERY, CLIMB, BOG }
const BOG_START_Z := -26.0
const BOG_END_Z := -48.0
const BOG_HALF_WIDTH := 3.0
const BOG_LIMIT := 20.0

var mode := RECOVERY
var state := "ready"
var elapsed := 0.0
var progress := 0.0
var reason := ""
var cargo := false
var _hold := 0.0


func start(event: int) -> void:
	mode = event
	state = "ready"
	elapsed = 0.0
	progress = 0.0
	reason = ""
	cargo = mode == DELIVERY
	_hold = 0.0


func tick(truck, delta: float, throttle: float) -> void:
	if mode == RECOVERY or state == "failed" or state == "complete":
		return
	var pos: Vector3 = truck.global_position
	var start_z := BOG_START_Z if mode == BOG else 0.0
	if state == "ready":
		# Ignore suspension settling, but catch even a slow roll away from staging.
		var offset := Vector2(pos.x, pos.z - start_z)
		var velocity := Vector2(truck.linear_velocity.x, truck.linear_velocity.z)
		if throttle == 0 and offset.length() <= 0.06 and velocity.length() <= 0.15:
			return
		state = "running"
	elapsed += delta
	var grounded: bool = truck.global_basis.y.y > 0.8 and truck.wheel_contacts.count(true) >= 3
	if mode == DELIVERY:
		_delivery(truck, pos, grounded, delta)
		return

	var finish_z := BOG_END_Z if mode == BOG else -Course.FINISH
	var width := BOG_HALF_WIDTH if mode == BOG else Course.FLAG_HALF_WIDTH
	progress = clampf(inverse_lerp(start_z, finish_z, pos.z), 0, 1)
	if absf(pos.x) > width:
		_fail("Left the bog" if mode == BOG else "Left Mud Cut")
	elif mode == BOG and (throttle < 0 or pos.z > BOG_START_Z + 0.06):
		_fail("No reversing")
	elif mode == BOG and elapsed > BOG_LIMIT + 1e-8:
		_fail("Time expired")
	elif pos.z <= finish_z:
		if grounded:
			state = "complete"
		else:
			_fail("Finish upright on wheels")
	elif mode == BOG and elapsed >= BOG_LIMIT - 1e-8:
		_fail("Time expired")


func _delivery(truck, pos: Vector3, grounded: bool, delta: float) -> void:
	var inside := (absf(pos.x) <= Course.DROP_HALF_WIDTH
		and pos.z >= Course.DROP_MIN_Z and pos.z <= Course.DROP_MAX_Z)
	if inside and grounded and truck.linear_velocity.length() <= 0.1 and truck.angular_velocity.length() <= 0.1:
		_hold += delta
	else:
		_hold = 0.0
	# Reserve the final tenth for unloading.
	progress = 0.9 * clampf(pos.z / Course.DROP_MAX_Z, 0, 1) + 0.1 * _hold
	if _hold >= 1.0 - 1e-8:
		cargo = false
		progress = 1.0
		state = "complete"


func _fail(message: String) -> void:
	state = "failed"
	reason = message
