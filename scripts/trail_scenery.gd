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
		for i in range(course.START_Z, course.END_Z, -1):
			var z := float(i)
			var base := Vector3(side * course.EDGE, course.height_at(side * course.EDGE, z), z)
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
				var x := side * rng.randf_range(3.85, 5.95)
				var at := z - rng.randf()
				_grass(Vector3(x, course.height_at(x, at) - 0.04, at))
		for z in [0, -12, -24, -36, -48, -65]:
			var x: float = side * 4.35
			_marker(Vector3(x, course.height_at(x, z), z), z == -course.FINISH)
		for i in 95:
			var pos := Vector3(side * rng.randf_range(13, 38), -1, rng.randf_range(-104, 35))
			_grove(pos)
	for z in [course.START_Z + 2, course.END_Z - 2]:
		for i in 22:
			_grove(Vector3(rng.randf_range(-15, 15), -1, z + signi(z) * rng.randf_range(0, 9)))
	_drop_zone(course)
	_anchor(course.to_local(course.anchor_point()))
	mesh.generate_normals()
	var scenery := MeshInstance3D.new()
	scenery.name = "Flatwoods"
	scenery.mesh = mesh.commit()
	course.add_child(scenery)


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
