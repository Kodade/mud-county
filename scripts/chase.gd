extends Camera3D

var yaw := 0.0
var elevation := 0.0


func follow(truck: Node3D, course: Node3D, delta: float) -> void:
	var weight := 1.0 if delta == 0 else 1.0 - exp(-7 * delta)
	yaw = lerp_angle(yaw, truck.rotation.y, weight)
	elevation = lerpf(elevation, truck.position.y, weight)
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var pivot := Vector3(truck.position.x, elevation, truck.position.z)
	var eye := pivot + back * 7.6 + back.cross(Vector3.UP) * 2.1
	# The trees are visual only. Keep the boom inside the clearing, even at full lock.
	eye.x = clampf(eye.x, -course.EDGE + 1, course.EDGE - 1)
	eye.z = clampf(eye.z, course.END_Z + 1, course.START_Z - 1)
	eye.y += 3.35 + maxf(0, 6 - eye.distance_to(pivot)) * 0.45
	global_position = eye
	look_at(pivot - back * 2.8)
