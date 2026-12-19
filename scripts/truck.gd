extends RigidBody3D

const RADIUS := 0.46
const REST_HEIGHT := 0.95
const DROOP := 0.18
const MOUNTS := [
	Vector3(-0.91, 0, -1.44), Vector3(0.91, 0, -1.44),
	Vector3(-0.91, 0, 1.44), Vector3(0.91, 0, 1.44),
]

var range_name := "2H"
var speed_mps := 0.0
var slip := 0.0
var steer_angle := 0.0
var wheel_centers: Array[Vector3] = []
var wheel_angles: Array[float] = [0, 0, 0, 0]
var wheel_contacts: Array[bool] = [false, false, false, false]

class Contact:
	var forward: Vector3
	var offset: Vector3
	var drive: float
	var speed: float
	var load_n: float
	var resistance: float


var _contacts: Array[Contact] = []
var _spawn: Transform3D
var _throttle := 0.0
var _steering := 0.0
var _brake := 0.0


func _init() -> void:
	mass = 2000.0
	can_sleep = false
	collision_layer = 2
	collision_mask = 3  # Terrain and trucks. Suspension rays only see terrain.
	# Keep the sprung mass centered between the axles when adding the roof.
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.ZERO
	_add_box(Vector3(1.86, 0.8, 4.48), Vector3.ZERO)
	_add_box(Vector3(1.83, 0.7, 1.22), Vector3(0, 0.75, -0.04))
	for mount: Vector3 in MOUNTS:
		_contacts.append(Contact.new())
		wheel_centers.append(mount + Vector3.DOWN * (REST_HEIGHT - RADIUS))


func _add_box(size: Vector3, offset: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = offset
	add_child(collision)


func _ready() -> void:
	_spawn = global_transform


func set_controls(throttle: float, steering: float, brake: float) -> void:
	_throttle = clampf(throttle, -1, 1)
	_steering = clampf(steering, -1, 1)
	_brake = clampf(brake, 0, 1)


func cycle_range() -> void:
	match range_name:
		"2H": range_name = "4H"
		"4H": range_name = "4L"
		"4L": range_name = "2H"


func reset_truck() -> void:
	global_transform = _spawn
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	set_controls(0, 0, 0)
	range_name = "2H"
	speed_mps = 0
	slip = 0
	steer_angle = 0
	wheel_angles.fill(0.0)
	wheel_contacts.fill(false)
	for i in 4:
		wheel_centers[i] = MOUNTS[i] + Vector3.DOWN * (REST_HEIGHT - RADIUS)


func _physics_process(delta: float) -> void:
	speed_mps = -global_basis.z.dot(linear_velocity)
	var lock_angle := 0.55 / (1.0 + 0.025 * speed_mps * speed_mps)
	steer_angle = move_toward(steer_angle, -_steering * lock_angle, delta * 1.5)
	slip = 0
	var total_drive := 0.0
	var total_load := 0.0
	for i in 4:
		_update_wheel(i, delta)
		if wheel_contacts[i]:
			total_drive += _contacts[i].drive
			total_load += _contacts[i].load_n

	# Share rolling resistance across loaded tires, including the free axle in 2H.
	for i in 4:
		if not wheel_contacts[i] or total_load <= 0:
			continue
		var wheel := _contacts[i]
		var hold := wheel.speed * mass * 4.0
		hold += wheel.load_n * (total_drive / total_load - wheel.forward.y)
		var drag := clampf(hold, -wheel.resistance, wheel.resistance)
		apply_force(wheel.forward * (wheel.drive - drag), wheel.offset)


func _update_wheel(i: int, delta: float) -> void:
	var start := to_global(MOUNTS[i])
	var reach := REST_HEIGHT + DROOP
	var ray := PhysicsRayQueryParameters3D.create(start, start - global_basis.y * reach, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	wheel_contacts[i] = not hit.is_empty()
	var distance := start.distance_to(hit.position) if wheel_contacts[i] else reach
	wheel_centers[i] = MOUNTS[i] + Vector3.DOWN * (distance - RADIUS)
	if not wheel_contacts[i]:
		return

	var offset: Vector3 = hit.position - global_position
	var normal: Vector3 = hit.normal
	var velocity := linear_velocity + angular_velocity.cross(offset)
	# Preload supports one quarter of the chassis at design ride height.
	var compression := REST_HEIGHT - distance
	var load_n := clampf(4900 + 42000 * compression - 6300 * velocity.dot(normal), 0, 18000)
	apply_force(normal * load_n, offset)

	var heading := -global_basis.z
	if i < 2:
		heading = heading.rotated(global_basis.y, steer_angle)
	var forward := heading.slide(normal).normalized()
	var right := forward.cross(normal)
	var mud: bool = hit.collider.get_meta("surface", "sand") == "mud"
	var speed := velocity.dot(forward)
	var wheel := _contacts[i]
	wheel.offset = offset
	wheel.forward = forward
	wheel.speed = speed
	wheel.load_n = load_n
	wheel.drive = _drive(i, speed, load_n, mud, delta)
	var rolling := (0.115 + 0.065 * absf(speed)) if mud else 0.035
	wheel.resistance = load_n * (rolling + 0.8 * _brake)
	var lateral_limit := load_n * (0.45 if mud else 0.9)
	var lateral := clampf(-velocity.dot(right) * 8200, -lateral_limit, lateral_limit)
	apply_force(right * lateral, offset)


func _drive(i: int, speed: float, load_n: float, mud: bool, delta: float) -> float:
	var low := range_name == "4L"
	var driven := range_name != "2H" or i >= 2
	var top := 4.5 if low else 10.0
	if _throttle < 0:
		top *= 0.55
	var power := clampf((top - signf(_throttle) * speed) / (top * 0.4), 0, 1)
	var demand := _throttle * power * (1.0 - _brake) if driven else 0.0
	var axle_force := 6800.0 if range_name == "2H" else 3400.0
	var requested := demand * (2600.0 if low else axle_force / 2)
	# Low range limits tread speed so the lugs can bite into soft ground.
	var grip := (0.57 if low else 0.29) if mud else 0.95
	var force := clampf(requested, -load_n * grip, load_n * grip)
	var spin := (requested - force) / 3400.0
	slip = maxf(slip, absf(spin))
	wheel_angles[i] -= (speed + spin * top) * delta / RADIUS
	return force
