extends Node3D

const TrailScenery = preload("res://scripts/trail_scenery.gd")
const FINISH := 65.0
const PICKUP_Z := -78.0
const DROP_MIN_Z := -65.0
const DROP_MAX_Z := -57.0
const DROP_HALF_WIDTH := 3.0
const BOG_START := -72
const EDGE := 6
const START_Z := 16
const END_Z := -84
const DX := 0.25
const DZ := 0.5


func _ready() -> void:
	_lighting()
	_patch(START_Z, -24, "sand")
	_patch(-24, -48, "mud")
	_patch(-48, BOG_START, "sand")
	_patch(BOG_START, END_Z, "mud")
	_limits()
	TrailScenery.new().build(self)


func anchor_point() -> Vector3:
	return to_global(Vector3(3.8, height_at(3.8, -43) + 1.0, -43))


func point_at(t: float) -> Vector3:
	var z := -FINISH * clampf(t, 0, 1)
	return Vector3(0, height_at(0, z), z)


func _ground(x: float, z: float) -> float:
	var d := -z
	var grade := 0.1 * clampf(d - 28, 0, 16)
	var bank := 0.75 * smoothstep(4.2, EDGE, absf(x))
	var wear := smoothstep(12, 16, d) * (1.0 - smoothstep(46, 52, d))
	var track := 1.0 - smoothstep(0.08, 0.64, absf(absf(x) - 0.92))
	var depth := lerpf(0.06, 0.15, smoothstep(21, 28, d))
	# Stagger the bumps across the axle while leaving the centre grade measurable.
	var bump := 0.065 * sin(1.5 * d + x * 0.55) * sin(x * 1.7)
	# Build up churned mud beside the tracks without changing the tow path height.
	var ridge := 1.0 - smoothstep(0.0, 0.48, absf(absf(x) - 1.55))
	var berm := smoothstep(0, 2, BOG_START - z) * ridge * (0.15 + bump)
	return grade + bank + berm + wear * (bump - track * depth)


# Interpolate on the same diagonal as the collision triangles.
func height_at(x: float, z: float) -> float:
	var left := floorf(x / DX) * DX
	var back := ceilf(z / DZ) * DZ
	var u := (x - left) / DX
	var v := (back - z) / DZ
	var a := _ground(left, back)
	var b := _ground(left + DX, back)
	var c := _ground(left, back - DZ)
	if u + v <= 1:
		return a + u * (b - a) + v * (c - a)
	var d := _ground(left + DX, back - DZ)
	return d + (1 - u) * (c - d) + (1 - v) * (b - d)


func _patch(from_z: int, to_z: int, surface: String) -> void:
	var mud := surface == "mud"
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.38 if mud else 0.95
	mesh.set_material(paint)
	var columns := int(2 * EDGE / DX) + 1
	var rows := int((from_z - to_z) / DZ) + 1
	for row in rows:
		var z := from_z - row * DZ
		for col in columns:
			var x := col * DX - EDGE
			mesh.set_color(_soil(x, z, mud))
			mesh.add_vertex(Vector3(x, _ground(x, z), z))
			if row > 0 and col > 0:
				var i := row * columns + col
				for index in [i - columns - 1, i - 1, i - columns, i, i - columns, i - 1]:
					mesh.add_index(index)
	mesh.generate_normals()
	var road := StaticBody3D.new()
	if mud:
		road.name = "RecoveryMud" if from_z == BOG_START else "Mud"
	else:
		road.name = "Approach" if from_z == START_Z else "Runout"
	road.set_meta("surface", surface)
	add_child(road)
	var ground := MeshInstance3D.new()
	ground.mesh = mesh.commit()
	road.add_child(ground)
	var collision := CollisionShape3D.new()
	collision.shape = ground.mesh.create_trimesh_shape()
	road.add_child(collision)


func _soil(x: float, z: float, mud: bool) -> Color:
	var grain := sin(x * 83.1 + z * 9.7) * cos(z * 17.2 - x * 41.3)
	var edge := absf(x) + 0.22 * sin(z * 1.3) + grain * 0.26
	var line := absf(absf(x) - 0.92 + 0.065 * sin(z * 0.92) + grain * 0.06)
	var soil := Color("85593d") if mud else Color("e4c48b")
	if not mud:
		var wet := 1.0 - smoothstep(12, 17, absf(z + 36))
		soil = soil.lerp(Color("a67a52"), wet)
	soil = soil.lerp(Color("483127") if mud else Color("997048"), 1 - smoothstep(0.16, 0.4, line))
	soil = soil.lerp(Color("646535"), smoothstep(3.25, 4.6, edge))
	return soil * (1.0 + grain * 0.1 + 0.045 * sin(3 * x + z))


func _limits() -> void:
	var bounds := StaticBody3D.new()
	bounds.name = "Banks"
	add_child(bounds)
	for side in [-1, 1]:
		_wall(bounds, Vector3(side * (EDGE + 0.55), 2, -34), Vector3(1, 12, 102))
	for z in [START_Z + 0.55, END_Z - 0.55]:
		_wall(bounds, Vector3(0, 2, z), Vector3(EDGE * 2, 12, 1))


func _wall(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var wall := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	wall.shape = box
	wall.position = center
	body.add_child(wall)


func _lighting() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("51849b")
	sky.sky_horizon_color = Color("ffe7bc")
	sky.ground_horizon_color = sky.sky_horizon_color
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d4e2ea")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("d6dbc0")
	env.fog_density = 0.005
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36, -52, 0)
	sun.light_color = Color("ffe3af")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48
	add_child(sun)
