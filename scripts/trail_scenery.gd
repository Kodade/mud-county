extends RefCounted

# Original, seeded geometry batched into one static mesh.
var mesh := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

const BARK := Color("584639")
const PINE := Color("29483a")
const BLAZE := Color("fa8739")
const PAPER := Color("fff1cb")


func build(course: Node3D) -> void:
	rng.seed = 1457
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.set_material(material)
	_box(Vector3(0, -2, -34), Vector3(120, 3, 200), Color("454e30"))
	for side: int in [-1, 1]:
		var rim: float = course.WEST if side < 0 else course.EDGE
		for i in range(course.START_Z, course.END_Z, -1):
			var z := float(i)
			var base := Vector3(rim, course.height_at(rim, z), z)
			var next := Vector3(base.x, course.height_at(base.x, z - 1), z - 1)
			var span := Vector3.RIGHT * side * 36
			if side > 0:
				_quad(base, next, next + span, base + span, Color("51592e"))
			else:
				_quad(next, base, base + span, next + span, Color("51592e"))
			if i % 4 == 0:
				_cypress(base + Vector3(side * rng.randf_range(1.6, 7), -0.3, 0))
			if i % 2 == 0:
				_palmetto(base + Vector3(side * rng.randf_range(-0.1, 1), -0.15, 0))
			for tuft in 9:
				var x := rim - side * rng.randf_range(0.05, 2.15)
				var at := z - rng.randf()
				_grass(Vector3(x, course.height_at(x, at) - 0.04, at))
		for z in [0, -12, -24, -36, -48, -course.FINISH]:
			if side < 0 and z in [-12, -48]:
				continue
			var x: float = side * course.FLAG_HALF_WIDTH
			_marker(Vector3(x, course.height_at(x, z), z), z == -course.FINISH)
		for i in 95:
			var pos := Vector3(rim + side * rng.randf_range(7, 32), -1, rng.randf_range(-104, 35))
			_grove(pos)
	for z in [course.START_Z + 2, course.END_Z - 2]:
		for i in 22:
			_grove(Vector3(rng.randf_range(course.WEST - 5, 15), -1, z + signi(z) * rng.randf_range(0, 9)))
	_loop(course)
	_drop_zone(course)
	_anchor(course.to_local(course.anchor_point()))
	mesh.generate_normals()
	var scenery := MeshInstance3D.new()
	scenery.name = "Flatwoods"
	scenery.mesh = mesh.commit()
	course.add_child(scenery)


func _loop(course: Node3D) -> void:
	var route: PackedVector3Array = course.route_points(true)
	for i in range(5, 56):
		var right := (route[i + 1] - route[i - 1]).cross(Vector3.UP).normalized()
		for side: int in [-1, 1]:
			var p := route[i] + right * side * 4.2
			if absf(p.x) < 4 or course.trail_distance(p.x, p.z) < 3.6:
				continue
			p.y = course.height_at(p.x, p.z)
			if i % 6 == 0:
				_marker(p, false)
			for tuft in 10:
				var q := p + right * side * rng.randf_range(0, 1.8)
				q.z += rng.randf_range(-0.6, 0.6)
				if q.x > -4:
					continue
				q.y = course.height_at(q.x, q.z) - 0.04
				_grass(q)
				if tuft == 0 and i % 3 == 0:
					_palmetto(q)
	# Continue the verge past the junctions into the open flatwoods.
	for i in 520:
		var x := rng.randf_range(course.WEST + 2, -4)
		var z := rng.randf_range(course.END_Z, course.START_Z)
		if course.trail_distance(x, z) < 4.5 or course.water_depth_at(x, z) > 0:
			continue
		var p := Vector3(x, course.height_at(x, z) - 0.05, z)
		_grass(p)
		if i % 5 == 0:
			_palmetto(p)
	for z in range(-18, -43, -2):
		for i in 18:
			var x := rng.randf_range(-13, -4)
			if course.trail_distance(x, z) > 4:
				_grass(Vector3(x, course.height_at(x, z) - 0.04, z))
	_sign(course, -4.6, -15, "↖ SAND LOOP", "↑ MUD CUT", 0.25)
	_sign(course, -12, -49, "FLAGS ↗", "", -0.65)
	_creek(course)


func _sign(course: Node3D, x: float, z: float, upper: String, lower: String, yaw: float) -> void:
	var base := Vector3(x, course.height_at(x, z), z)
	_box(base + Vector3.UP, Vector3(0.15, 2.2, 0.15), BARK)
	var normal := Vector3.BACK.rotated(Vector3.UP, yaw)
	var half := Vector3.RIGHT.rotated(Vector3.UP, yaw) * 1.45
	for line in [upper, lower]:
		if line.is_empty():
			continue
		var center := base + normal * 0.13 + Vector3.UP * (2.1 if line == upper else 1.45)
		var h := Vector3.UP * 0.3
		_quad(center - half - h, center - half + h, center + half + h, center + half - h, BLAZE)
		var label := Label3D.new()
		label.text = line
		label.font_size = 64
		label.pixel_size = 0.0055
		label.modulate = Color("0e211b")
		label.outline_size = 0
		label.position = center + normal * 0.015
		label.rotation.y = yaw
		course.add_child(label)


func _creek(course: Node3D) -> void:
	var creek := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(course.FORD_EAST - course.WEST, course.FORD_START - course.FORD_END)
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color("456d68c0")
	water.roughness = 0.13
	water.metallic = 0.35
	plane.material = water
	creek.mesh = plane
	creek.position = Vector3(course.WEST + plane.size.x / 2, 0, course.FORD_END + plane.size.y / 2)
	course.add_child(creek)
	# Broken bands of reflected sky between reed beds.
	for i in 130:
		var p := Vector3(rng.randf_range(course.WEST + 1, course.FORD_EAST - 1), 0.008,
			rng.randf_range(course.FORD_END + 0.2, course.FORD_START - 0.2))
		var ripple := Vector3.RIGHT * rng.randf_range(0.12, 0.95)
		_triangle(p - ripple, p + Vector3.FORWARD * rng.randf_range(0.03, 0.12), p + ripple,
			Color("659494").lerp(Color("b6dbe7"), rng.randf()))


func _drop_zone(course: Node3D) -> void:
	var width: float = course.DROP_HALF_WIDTH
	var length: float = course.DROP_MAX_Z - course.DROP_MIN_Z
	var center: float = (course.DROP_MAX_Z + course.DROP_MIN_Z) / 2
	var y: float = course.height_at(0, center) + 0.012
	for side in [-1, 1]:
		var x: float = side * width
		_box(Vector3(x, y, center), Vector3(0.18, 0.01, length), PAPER)
		for z in [course.DROP_MIN_Z, course.DROP_MAX_Z]:
			_marker(Vector3(x + side * 0.42, y - 0.02, z), false)
			_box(Vector3(x - side * 0.64, y, z), Vector3(1.1, 0.01, 0.18), PAPER)
	for z in [course.DROP_MIN_Z, course.DROP_MAX_Z]:
		for i in range(-2, 3):
			_box(Vector3(i * 0.72, y, z), Vector3(0.48, 0.01, 0.18), PAPER)


func _anchor(eye: Vector3) -> void:
	var post := eye + Vector3.FORWARD * 0.32
	_box(post + Vector3.DOWN * 0.32, Vector3(0.4, 1.65, 0.4), BARK)
	_box(post + Vector3.UP * 0.31, Vector3(0.42, 0.4, 0.42), BLAZE)
	_box(post + Vector3.UP * 0.31, Vector3(0.43, 0.09, 0.43), PAPER)
	_box(post, Vector3(0.44, 0.23, 0.48), Color("293332"))
	_box(eye + Vector3(0, -0.17, -0.08), Vector3(0.13, 0.09, 0.2), BARK)
	# Stand the eye proud of the steel collar, facing the approach.
	var ring := TorusMesh.new()
	ring.inner_radius = 0.13
	ring.outer_radius = 0.23
	ring.rings = 16
	ring.ring_segments = 8
	mesh.set_color(BLAZE)
	for vertex in ring.get_faces():
		mesh.add_vertex(eye + vertex.rotated(Vector3.RIGHT, PI / 2))


func _marker(p: Vector3, finish: bool) -> void:
	var h := 3.3 if finish else 1.45
	_box(p + Vector3.UP * (h / 2), Vector3(0.16, h, 0.16), BARK)
	_box(p + Vector3.UP * (h - 0.27), Vector3(0.18, 0.55, 0.18), BLAZE)
	_box(p + Vector3.UP * (h - 0.37), Vector3(0.19, 0.1, 0.19), PAPER)
	if finish:
		for i in 6:
			for j in 4:
				var offset := Vector3(-signf(p.x) * (i + 0.5) * 0.28, h - 0.14 - j * 0.28, 0)
				_box(p + offset, Vector3(0.28, 0.28, 0.05), PAPER if (i + j) % 2 else Color("11231c"))


func _grove(p: Vector3) -> void:
	var h := rng.randf_range(6, 16)
	_taper(p, p + Vector3.UP * h, 0.65, 0.18, PINE)
	_taper(p + Vector3.UP * h * 0.24, p + Vector3.UP * h, 4, 1, PINE)


func _cypress(p: Vector3) -> void:
	var h := rng.randf_range(7, 13)
	var fork := p + Vector3.UP * h * 0.6
	_taper(p, p + Vector3.UP, 1, 0.48, Color("393527"))
	_taper(p + Vector3.UP, fork, 0.48, 0.23, BARK)
	for i in 5:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5 + p.z)
		var knee := p + radial * rng.randf_range(1, 1.55)
		_taper(knee, knee + Vector3.UP * rng.randf_range(0.6, 1.35), 0.22, 0.04, BARK)
		var tip := p + radial * rng.randf_range(1, 2.8) + Vector3.UP * (h + rng.randf_range(-2, 1))
		_taper(fork, tip, 0.24, 0.09, BARK)
		var green := PINE.lerp(Color("849343"), rng.randf())
		_taper(tip - Vector3.UP * 1.6, tip, 0.45, 2.4, green.darkened(0.25))
		_taper(tip, tip + Vector3.UP * 1.9, 2.4, 0.55, green)
		for strand in 4:
			var top := tip + radial * rng.randf_range(0.3, 2)
			_triangle(top, top + Vector3(0.22, 0, 0.15), top - Vector3.UP * rng.randf_range(2, 4), Color("85916b"))


func _palmetto(p: Vector3) -> void:
	for i in 10:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var across := out.cross(Vector3.UP)
		var stem := out * 0.85 + Vector3.UP * rng.randf_range(0.25, 1.25)
		var hub := p + stem * 0.65
		var green := Color("416328").lerp(Color("afbb51"), rng.randf())
		_triangle(p, hub + across * 0.06, hub - across * 0.06, green)
		for blade in range(-4, 5):
			var tip := hub + stem.normalized() * (0.96 - absf(blade) * 0.07) + across * blade * 0.15
			_triangle(hub, tip - across * 0.07, tip + across * 0.07, green * rng.randf_range(0.75, 1))


func _grass(p: Vector3) -> void:
	var tint := Color("617332").lerp(Color("d8bf69"), rng.randf())
	for i in 7:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var root := p + out * 0.1
		var tip := root + out * rng.randf_range(0.05, 0.32) + Vector3.UP * rng.randf_range(0.15, 0.55)
		_triangle(root, root + out.cross(Vector3.UP) * 0.09, tip, tint)


func _taper(a: Vector3, b: Vector3, bottom: float, top: float, color: Color) -> void:
	for i in 7:
		var u := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 7)
		var v := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 7)
		_quad(a + u * bottom, b + u * top, b + v * top, a + v * bottom, color)
		_triangle(b, b + v * top, b + u * top, color)


func _box(center: Vector3, size: Vector3, color: Color) -> void:
	for axis in 3:
		var u := Basis.IDENTITY[(axis + 1) % 3] * size / 2
		var v := Basis.IDENTITY[(axis + 2) % 3] * size / 2
		for side: int in [-1, 1]:
			var p := center + Basis.IDENTITY[axis] * size * 0.5 * side
			var w := v * side
			_quad(p - u - w, p - u + w, p + u + w, p + u - w, color)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangle(a, b, c, color)
	_triangle(a, c, d, color)


func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	mesh.set_color(color)
	mesh.add_vertex(a)
	mesh.add_vertex(b)
	mesh.add_vertex(c)
