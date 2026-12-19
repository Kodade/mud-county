extends Node3D

const Forest := preload("terrain/forest.gd")
var _rng := RandomNumberGenerator.new()
var _relief := FastNoiseLite.new()
var _stone := ShaderMaterial.new()
var _solid := StaticBody3D.new()


func _ready() -> void:
	_rng.seed = 8273
	_relief.frequency = 0.105
	_relief.fractal_octaves = 4
	var grain := FastNoiseLite.new()
	grain.frequency = 0.022
	grain.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var image := grain.get_seamless_image(512, 512)
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_lighting(texture)
	_stone.shader = preload("terrain/granite.gdshader")
	_stone.set_shader_parameter("grain", texture)
	var earth := _stone.duplicate() as ShaderMaterial
	earth.set_shader_parameter("trail", true)
	_solid.set_meta("surface", "sand")
	add_child(_solid)
	for band in [[-16,22,"sand"], [22,30,"water"], [30,41,"sand"], [41,55,"mud"], [55,108,"sand"]]:
		_ground(band[0], band[1], band[2], earth)
	# Mirror scenery behind the rear stop has no collision.
	_ground(-32, -16, "", _stone)
	var stream := PlaneMesh.new()
	stream.size = Vector2(72, 12)
	var water := ShaderMaterial.new()
	water.shader = preload("terrain/stream.gdshader")
	water.set_shader_parameter("grain", texture)
	stream.material = water
	_show_mesh(stream).position.z = -26
	_ridges(texture)
	_rocks()
	Forest.new().plant(self, _rng)
	for side in [-1, 1]:
		_wall(Vector3(side * 15, 4, -44), Vector3(1, 40, 120))
		_wall(Vector3(0, 4, -44 + side * 57), Vector3(32, 40, 1))


func height_at(x: float, z: float) -> float:
	var d := -z
	var edge := smoothstep(2.0, 8.0, absf(x))
	var noise := _relief.get_noise_2d(x, z)
	var bed := 0.54 * smoothstep(2, 11, d) - 0.94 * smoothstep(17, 25, d)
	bed += 1.18 * smoothstep(27, 36, d)
	bed += 4.6 * smoothstep(54, 82, d)
	for lip in [59, 65, 72]:
		bed += 0.17 * smoothstep(lip, lip + 1.15, d + x * 0.13)
	var mud := smoothstep(40, 43, d) * (1 - smoothstep(53, 56, d))
	var rut := 1 - smoothstep(0.09, 0.41, absf(absf(x - 0.17 * sin(d * 0.35)) - 0.91))
	bed += smoothstep(2, 5, absf(d)) * (noise * 0.105 - rut * (0.035 + mud * 0.055))
	var bank := smoothstep(3.4, 6, absf(d - 26))
	var hill := (2.9 + 4 * noise + 1.45 * sin(z * 0.24 + signf(x))) * bank
	hill -= 7 * smoothstep(80, 105, d)
	bed += smoothstep(16, 31, z) * (7.5 + noise * 4 + sin(x * 0.4))
	return bed + edge * (hill + 0.28 * noise) + smoothstep(88, 105, d) * (noise * 3 - 4)


func _ground(start: int, finish: int, surface: String, material: Material) -> void:
	var grid := SurfaceTool.new()
	grid.begin(Mesh.PRIMITIVE_TRIANGLES)
	grid.set_material(material)
	# Dense wheel paths and shared border vertices across all surface changes.
	var stride := 89
	for row in range((finish - start) * 4 + 1):
		var z := -start - row * 0.25
		for col in stride:
			var i := col - 44
			var x := i * 0.25 + signi(i) * pow(maxi(abs(i) - 20, 0), 2) * 0.046
			grid.add_vertex(Vector3(x, height_at(x, z), z))
			if row and col:
				var k := row * stride + col
				for index in [k-stride-1, k-1, k, k-stride-1, k, k-stride]:
					grid.add_index(index)
	grid.generate_normals()
	var mesh := grid.commit()
	_show_mesh(mesh)
	if surface.is_empty():
		return
	var body := StaticBody3D.new()
	body.set_meta("surface", surface)
	if surface == "water":
		body.set_meta("water_level", 0.0)
		body.set_meta("water_depth", 0.65)
	add_child(body)
	_shape(body, mesh.create_trimesh_shape(), Transform3D.IDENTITY)


func _show_mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	return node


func _shape(body: StaticBody3D, shape: Shape3D, pose: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = pose
	body.add_child(node)


func _wall(at: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_shape(_solid, box, Transform3D(Basis.IDENTITY, at))


# Separate spurs frame the view down the valley. Keep the skyline continuous
# around the camera, including when looking back up the creek.
func _ridges(texture: Texture2D) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("terrain/range.gdshader")
	material.set_shader_parameter("grain", texture)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2917
	var trees := SurfaceTool.new()
	trees.begin(Mesh.PRIMITIVE_TRIANGLES)
	trees.set_material(material)
	var relief := FastNoiseLite.new()
	relief.frequency = 1.0
	relief.fractal_octaves = 2
	const STEPS := 1024
	for layer in 4:
		var radius: float = [155, 275, 490, 830][layer]
		var ridge := SurfaceTool.new()
		ridge.begin(Mesh.PRIMITIVE_TRIANGLES)
		ridge.set_material(material)
		for col in STEPS + 1:
			var angle := TAU * col / STEPS
			var dir := Vector3(sin(angle), 0, cos(angle))
			var sample_at := dir * (1.6 + layer * 0.36) + Vector3.RIGHT * 12 * layer
			var saddle := smoothstep(0.0, 0.92, absf(sin(angle + 0.29 * cos(layer * 3.0))))
			var crest := 0.015 + layer * 0.074 + saddle * (0.145 - layer * 0.017)
			crest += 0.048 * sin(angle * 4 + layer * 2.3) + 0.068 * relief.get_noise_3dv(sample_at)
			crest += 0.009 * relief.get_noise_3dv(sample_at * 5)
			if layer == 3:
				crest -= 0.105 * (1.0 - smoothstep(0.02, 0.48, absf(angle - PI + 0.11)))
			for row in 17:
				var t := row / 16.0
				# Vary elevation across the face so gullies break up before the crest.
				var spur := relief.get_noise_3dv(sample_at * 2.1 + Vector3.UP * t * 1.35)
				var point := dir * radius * (0.62 + t * 0.38)
				point.z -= 44
				point.y = lerpf(-42, radius * crest, smoothstep(-0.1, 1.05, t)) + 5
				point.y += radius * spur * 0.038
				ridge.set_color(Color(layer / 3.0, t, 0))
				ridge.add_vertex(point)
				if row and col:
					var k := col * 17 + row
					for index in [k-18,k-1,k,k-18,k,k-17]:
						ridge.add_index(index)
				if layer < 2 and row >= 8 and point.y < 34:
					var grove := relief.get_noise_3dv(sample_at * 9 + Vector3.UP * t * 6)
					if grove > 0.08 and rng.randf() < 0.52:
						_fir(trees, point, dir, rng.randf_range(1.6, 4.8), layer)
		ridge.generate_normals()
		_show_mesh(ridge.commit()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_show_mesh(trees.commit()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _fir(trees: SurfaceTool, foot: Vector3, dir: Vector3, height: float, layer: int) -> void:
	var width := dir.cross(Vector3.UP) * height * 0.14
	trees.set_normal(-dir)
	for level in 3:
		var root := foot + Vector3.UP * height * (level * 0.24 - 0.22)
		trees.set_color(Color(layer / 3.0, 0, 1))
		trees.add_vertex(root - width)
		trees.add_vertex(root + width)
		trees.set_color(Color(layer / 3.0, 1, 1))
		trees.add_vertex(root + Vector3.UP * height * 0.68)
		width *= 0.73


func _rocks() -> void:
	for variant in 6:
		var sphere := SphereMesh.new()
		sphere.radial_segments = 12
		sphere.rings = 7
		var arrays := sphere.get_mesh_arrays()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			var v := vertices[i].normalized()
			var block := v / v.abs()[v.abs().max_axis_index()]
			vertices[i] = v.lerp(block, 0.54) * (1 + 0.29 * _relief.get_noise_3dv(v * 15 + Vector3.UP * variant * 7))
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, _stone)
		var cloud := MultiMesh.new()
		cloud.mesh = mesh
		cloud.transform_format = MultiMesh.TRANSFORM_3D
		cloud.instance_count = 220
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = cloud
		add_child(batch)
		for i in 218:
			var z := _rng.randf_range(-99, 11)
			var radius := _rng.randf_range(0.025, 0.13)
			var x := _rng.randf_range(1.6, 6)
			if i < 42:
				radius = _rng.randf_range(0.42, 3.2)
				x = _rng.randf_range(2.75, 13) + radius * 1.6
			elif i < 95:
				z = _rng.randf_range(-31, -21)
				radius = _rng.randf_range(0.09, 0.69)
				x += radius * 1.65 + 0.55
			elif i < 140:
				z = _rng.randf_range(-30, -22)
				x = _rng.randf_range(0, 4)
				radius *= 0.5
			x *= _rng.randf_range(-1, 1) if i >= 95 and i < 140 else (-1 if i % 2 else 1)
			var size := radius * Vector3(1, _rng.randf_range(0.34, 1.1), _rng.randf_range(0.56, 1.15))
			var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.24, 0.24), i, 0.12))
			var pose := Transform3D(basis.scaled_local(size), Vector3(x, height_at(x,z), z))
			cloud.set_instance_transform(i, pose)
			if radius > 0.15 and absf(x) < 16:
				var hull := ConvexPolygonShape3D.new()
				hull.points = Transform3D(Basis.from_scale(size), Vector3.ZERO) * vertices
				_shape(_solid, hull, Transform3D(basis, pose.origin))
		# Keep the trail random sequence identical when adding background rocks.
		for i in 2:
			var x := variant * 4.1 - 10.5 + i * 1.9
			var z := 18.5 + i * 4 + sin(variant * 3.7)
			var at := Vector3(x, height_at(x, z), z)
			var basis := Basis(Vector3.UP, variant).scaled(Vector3(2.6, 1.6 + sin(x) * 0.6, 2))
			cloud.set_instance_transform(218 + i, Transform3D(basis, at))


func _lighting(texture: Texture2D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("terrain/cirrus.gdshader")
	sky.set_shader_parameter("grain", texture)
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4d5e0")
	env.ambient_light_energy = 0.56
	env.fog_enabled = true
	env.fog_density = 0.0037
	env.fog_light_color = Color("acbfd0")
	env.fog_sky_affect = 0.24
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -58, 0)
	sun.light_color = Color("ffebc9")
	sun.light_energy = 0.98
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 64
	add_child(sun)
