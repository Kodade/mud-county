extends Camera3D

var yaw := 0.0
var elevation := 0.0


func follow(truck: Node3D, course: Node3D, recovery, delta: float) -> void:
	var weight := 1.0 if delta == 0 else 1.0 - exp(-7 * delta)
	yaw = lerp_angle(yaw, truck.rotation.y, weight)
	elevation = lerpf(elevation, truck.position.y, weight)
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var pivot := Vector3(truck.position.x, elevation, truck.position.z)
	var aim := pivot - back * 2.8
	var eye := pivot + back * 7.6 + back.cross(Vector3.UP) * 2.1
	if recovery.attached:
		# Look across the line from above the bank so the cab cannot hide the fairlead.
		var hook: Vector3 = recovery.hook_point()
		aim = pivot.lerp(recovery.pickup.global_position if recovery.target == "Pickup" else hook, 0.5)
		eye = aim + Vector3(-5, 4 + pivot.distance_to(hook) * 0.75, 0.6)
		eye.x = maxf(eye.x, minf(-3.25, pivot.x - 3.25))
	# The trees are visual only. Keep the boom inside the clearing, even at full lock.
	eye.x = clampf(eye.x, course.WEST + 1, course.EDGE - 1)
	eye.z = clampf(eye.z, course.END_Z + 1, course.START_Z - 1)
	if not recovery.attached:
		eye.y += 3.35 + maxf(0, 6 - eye.distance_to(pivot)) * 0.45
	global_position = eye
	look_at(aim)
