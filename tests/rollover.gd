extends SceneTree

const Truck := preload("res://scripts/truck.gd")
const Visual := preload("res://scripts/truck_visual.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ground := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(floor_shape)
	root.add_child(ground)

	var truck := Truck.new()
	truck.position.y = Truck.REST_HEIGHT
	root.add_child(truck)
	Visual.build_body(truck)
	var spawn := truck.global_transform
	await physics_frame
	truck.global_transform = Transform3D(Basis(Vector3.BACK, PI), Vector3(3, 2, 0))
	for tick in 120:
		await physics_frame

	var pickup: MeshInstance3D = truck.get_node("Pickup")
	var clearance := (pickup.global_transform * pickup.get_aabb()).position.y
	print("Inverted roof clearance: %.3f m" % clearance)
	if truck.global_basis.y.y > -0.99 or absf(clearance) > 0.03 or truck.wheel_contacts.has(true):
		push_error("Inverted truck must rest on the cab with all wheels airborne")
		quit(1)
		return

	truck.reset_truck()
	for tick in 60:
		await physics_frame
	if truck.position.distance_to(spawn.origin) > 0.02 or truck.global_basis.y.y < 0.99 \
			or truck.wheel_contacts.count(true) != 4 or truck.linear_velocity.length() > 0.05 \
			or truck.angular_velocity.length() > 0.05:
		push_error("Rollover reset must restore stable four-wheel contact at spawn")
		quit(1)
		return
	quit()
