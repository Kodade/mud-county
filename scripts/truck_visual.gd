extends Node3D

const ORANGE := Color("#ee7128")
const CREAM := Color("#ffe7b5")
const RUST := Color("#a5461e")
const STEEL := Color("#505655")
const TRIM := Color("#b7b7a3")
const DARK := Color("#202525")
const GLASS := Color("#29434a")
const RED := Color("#e33a20")
const AMBER := Color("#ffaf31")
const MUD := Color("#694734")


# Bake flat-shaded parts into one vertex-colored surface per moving assembly.
class Parts:
	var surface := SurfaceTool.new()
	var cube := BoxMesh.new()
	var drum := CylinderMesh.new()

	func _init() -> void:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		drum.top_radius = 1.0
		drum.bottom_radius = 1.0
		drum.radial_segments = 24
		drum.rings = 0

	# Offset and narrow the upper face for sloped panels and glass.
	func box(color: Color, center: Vector3, size: Vector3, rotation := Basis.IDENTITY,
			top_shift := Vector3.ZERO, inset := 0.0) -> void:
		surface.set_color(color)
		for point in cube.get_faces():
			var vertex := point * size
			if point.y > 0:
				vertex += top_shift
				vertex.x -= signf(point.x) * inset
			surface.add_vertex(center + rotation * vertex)

	func cylinder(color: Color, center: Vector3, radius: float, depth: float,
			axis := Vector3.RIGHT) -> void:
		var rotation := Basis(Quaternion(Vector3.UP, axis))
		surface.set_color(color)
		for point in drum.get_faces():
			surface.add_vertex(center + rotation * (point * Vector3(radius, depth / 2, radius)))

	func attach(parent: Node3D, label: String) -> void:
		surface.generate_normals()
		surface.index()
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 0.73
		surface.set_material(paint)
		var visual := MeshInstance3D.new()
		visual.name = label
		visual.mesh = surface.commit()
		parent.add_child(visual)


static func build_body(parent: Node3D) -> void:
	var parts := Parts.new()
	parts.box(DARK, Vector3(0, -0.24, 0), Vector3(1.02, 0.26, 4.35))
	for z in [-1.44, 1.44]:
		parts.cylinder(STEEL, Vector3(0, -0.43, z), 0.065, 1.62)
		parts.cylinder(DARK, Vector3(0, -0.43, z), 0.145, 0.26)
	# Keep the hood and bed floor above the tires at full bump.
	parts.box(ORANGE, Vector3(0, 0.305, -1.54), Vector3(1.9, 0.23, 1.32))
	parts.box(ORANGE, Vector3(0, 0.44, -1.54), Vector3(1.36, 0.06, 1.23),
			Basis.IDENTITY, Vector3.ZERO, 0.1)
	parts.box(ORANGE, Vector3(0, 0.05, -0.2), Vector3(1.9, 0.78, 1.36))
	parts.box(STEEL, Vector3(0, 0.005, 1.35), Vector3(1.18, 0.08, 1.74))
	for i in range(-4, 5):
		parts.box(DARK, Vector3(i * 0.12, 0.052, 1.35), Vector3(0.05, 0.016, 1.74))
	for side in [-1, 1]:
		_build_side(parts, side)
	_build_cab(parts)
	_build_front(parts)
	_build_tailgate(parts)
	parts.attach(parent, "Pickup")


# The caller mounts the same four animated wheels as the recovery truck.
static func build_stranded(parent: Node3D) -> void:
	var parts := Parts.new()
	var paint := Color("478689")
	var faded := Color("95b6ab")
	parts.box(DARK, Vector3(0, -0.24, 0), Vector3(1.02, 0.26, 4.35))
	for z in [-1.44, 1.44]:
		parts.cylinder(STEEL, Vector3(0, -0.43, z), 0.065, 1.62)
	parts.box(paint, Vector3(0, 0.305, -1.54), Vector3(1.9, 0.23, 1.32))
	parts.box(paint, Vector3(0, 0.05, -0.2), Vector3(1.9, 0.78, 1.36))
	_build_cab(parts, paint, faded)
	for side in [-1, 1]:
		_build_side(parts, side, paint, faded)
		parts.box(CREAM, Vector3(side * 0.72, 0.08, -2.23), Vector3(0.33, 0.2, 0.06))
		parts.box(RED, Vector3(side * 0.86, 0.1, 2.23), Vector3(0.15, 0.37, 0.06))
		parts.box(MUD, Vector3(side * 0.98, -0.24, 0.31), Vector3(0.02, 0.2, 0.91))
	parts.box(paint, Vector3(0, 0, -2.11), Vector3(1.9, 0.5, 0.18))
	parts.box(DARK, Vector3(0, 0.08, -2.22), Vector3(1.02, 0.32, 0.06))
	parts.box(STEEL, Vector3(0, -0.23, -2.22), Vector3(2, 0.16, 0.19))
	# Weathered plank bed with a steel toolbox under the back window.
	for i in range(-4, 5):
		parts.box(MUD.lightened(0.05 * (i % 3)), Vector3(i * 0.13, 0, 1.35),
				Vector3(0.125, 0.09, 1.74))
	parts.box(STEEL, Vector3(0, 0.29, 0.74), Vector3(1.59, 0.49, 0.43))
	parts.box(TRIM, Vector3(0, 0.54, 0.74), Vector3(1.65, 0.06, 0.47))
	parts.box(paint, Vector3(0, 0.07, 2.12), Vector3(1.9, 0.69, 0.16))
	parts.box(faded, Vector3(0, 0.16, 2.21), Vector3(1.52, 0.22, 0.03))
	parts.box(DARK, Vector3(0, 0.33, 2.22), Vector3(0.3, 0.07, 0.04))
	parts.box(RUST, Vector3(-0.52, 0.067, 2.23), Vector3(0.43, 0.05, 0.02))
	parts.box(STEEL, Vector3(0, -0.18, 2.23), Vector3(2, 0.2, 0.18))
	parts.box(DARK, Vector3(0, -0.23, 2.33), Vector3(0.19, 0.08, 0.08))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.082
	ring.outer_radius = 0.15
	ring.rings = 16
	ring.ring_segments = 8
	parts.surface.set_color(AMBER)
	for vertex in ring.get_faces():
		parts.surface.add_vertex(Vector3(0, -0.12, 2.35) + vertex.rotated(Vector3.RIGHT, PI / 2))
	parts.attach(parent, "StrandedPickup")


static func _build_side(parts: Parts, side: int, paint := ORANGE, accent := CREAM) -> void:
	var x := side * 0.96
	parts.box(paint, Vector3(side * 0.875, 0.3, 1.37), Vector3(0.15, 0.22, 1.7))
	parts.box(TRIM, Vector3(side * 0.875, 0.417, 1.37), Vector3(0.16, 0.025, 1.72))
	parts.box(DARK, Vector3(side * 0.65, 0.095, 1.37), Vector3(0.135, 0.2, 1.74))
	parts.box(DARK, Vector3(side * 0.715, 0.2, 1.37), Vector3(0.195, 0.04, 1.74))
	parts.box(paint, Vector3(side * 0.73, -0.07, 0.69), Vector3(0.44, 0.54, 0.34))
	parts.box(accent, Vector3(x, 0.205, 0), Vector3(0.024, 0.05, 4.4))
	parts.box(RUST, Vector3(x, 0.245, 0), Vector3(0.025, 0.025, 4.4))
	parts.box(accent, Vector3(x, 0.01, 0), Vector3(0.026, 0.35, 1.72))
	parts.box(RUST, Vector3(x, -0.26, 0), Vector3(0.024, 0.17, 1.72))
	parts.box(STEEL, Vector3(x, -0.34, -0.12), Vector3(0.2, 0.065, 1.32))
	for seam in [-0.75, 0.38, 0.5]:
		parts.box(RUST, Vector3(side * 0.976, 0.04, seam), Vector3(0.01, 0.68, 0.016))
	parts.box(STEEL, Vector3(side * 0.99, 0.295, 0.2), Vector3(0.055, 0.05, 0.18))
	# Flared lips follow a clipped arch, leaving the wells open below.
	for z in [-1.44, 1.44]:
		parts.box(accent, Vector3(x, 0.012, z * 1.47), Vector3(0.025, 0.345, 0.174))
		parts.box(accent, Vector3(x, 0.21, z), Vector3(0.15, 0.06, 0.76))
		for end in [-1, 1]:
			var tilt := Basis(Vector3.RIGHT, end * 0.64)
			parts.box(accent, Vector3(x, 0.061, z + end * 0.478),
					Vector3(0.15, 0.065, 0.38), tilt)
			parts.box(accent, Vector3(x, -0.18, z + end * 0.592), Vector3(0.15, 0.27, 0.066))
			parts.box(accent, Vector3(x, 0.056, z + end * 0.585),
					Vector3(0.021, 0.25, 0.27), Basis.IDENTITY, Vector3(0, 0, -end * 0.18))


static func _build_cab(parts: Parts, paint := ORANGE, accent := CREAM) -> void:
	parts.box(GLASS, Vector3(0, 0.72, -0.295), Vector3(1.79, 0.59, 1.12),
			Basis.IDENTITY, Vector3(0, 0, 0.15), 0.08)
	parts.box(accent, Vector3(0, 1.04, -0.04), Vector3(1.83, 0.105, 1.22),
			Basis.IDENTITY, Vector3.ZERO, 0.08)
	parts.box(paint, Vector3(0, 0.72, 0.364), Vector3(1.76, 0.58, 0.22),
			Basis.IDENTITY, Vector3.ZERO, 0.07)
	parts.box(GLASS, Vector3(0, 0.736, 0.486), Vector3(1.47, 0.437, 0.04))
	for side in [-1, 1]:
		parts.box(accent, Vector3(side * 0.89, 0.72, -0.85), Vector3(0.075, 0.59, 0.09),
				Basis.IDENTITY, Vector3(-side * 0.08, 0, 0.15))
		parts.box(paint, Vector3(side * 0.88, 0.72, 0.32), Vector3(0.09, 0.59, 0.29),
				Basis.IDENTITY, Vector3(-side * 0.07, 0, 0))
		parts.box(DARK, Vector3(side * 0.254, 0.74, 0.512), Vector3(0.028, 0.44, 0.02))
		parts.box(STEEL, Vector3(side * 1.02, 0.47, -0.62), Vector3(0.28, 0.045, 0.05))
		parts.box(STEEL, Vector3(side * 1.14, 0.56, -0.62), Vector3(0.17, 0.205, 0.085))
		parts.box(TRIM, Vector3(side * 1.14, 0.56, -0.573), Vector3(0.14, 0.175, 0.014))


static func _build_front(parts: Parts) -> void:
	parts.box(ORANGE, Vector3(0, 0, -2.115), Vector3(1.9, 0.5, 0.17))
	parts.box(TRIM, Vector3(0, 0.11, -2.21), Vector3(1.83, 0.432, 0.05))
	parts.box(DARK, Vector3(0, 0.11, -2.24), Vector3(1.76, 0.37, 0.025))
	for i in range(-2, 3):
		parts.box(STEEL, Vector3(0, 0.11 + i * 0.072, -2.26), Vector3(1.08, 0.024, 0.03))
	for side in [-1, 1]:
		parts.cylinder(TRIM, Vector3(side * 0.716, 0.11, -2.26), 0.151, 0.04, Vector3.FORWARD)
		parts.cylinder(CREAM, Vector3(side * 0.716, 0.11, -2.28), 0.125, 0.04, Vector3.FORWARD)
		parts.box(AMBER, Vector3(side * 0.72, -0.14, -2.23), Vector3(0.21, 0.05, 0.07))
		parts.box(DARK, Vector3(side * 0.24, -0.092, -2.32), Vector3(0.09, 0.218, 0.19))
	parts.box(STEEL, Vector3(0, -0.25, -2.23), Vector3(2, 0.16, 0.24))
	parts.cylinder(TRIM, Vector3(0, -0.095, -2.32), 0.085, 0.42)
	parts.box(RED, Vector3(0, -0.25, -2.38), Vector3(0.072, 0.18, 0.075))


static func _build_tailgate(parts: Parts) -> void:
	parts.box(ORANGE, Vector3(0, 0.055, 2.13), Vector3(1.9, 0.71, 0.18))
	parts.box(CREAM, Vector3(0, 0.04, 2.223), Vector3(1.57, 0.38, 0.035))
	parts.box(RUST, Vector3(0, 0.04, 2.245), Vector3(1.335, 0.227, 0.022))
	parts.box(ORANGE, Vector3(0, 0.03, 2.26), Vector3(1.3, 0.2, 0.02))
	parts.box(DARK, Vector3(0, 0.297, 2.24), Vector3(0.305, 0.095, 0.06))
	parts.box(TRIM, Vector3(0, 0.31, 2.28), Vector3(0.233, 0.032, 0.03))
	parts.box(STEEL, Vector3(0, -0.26, 2.235), Vector3(2, 0.15, 0.205))
	parts.box(DARK, Vector3(0, -0.38, 2.23), Vector3(0.14, 0.105, 0.3))
	for side in [-1, 1]:
		var x: float = side * 0.862
		parts.box(DARK, Vector3(x, 0.062, 2.24), Vector3(0.168, 0.464, 0.062))
		parts.box(RED, Vector3(x, 0.11, 2.28), Vector3(0.13, 0.3, 0.05))
		parts.box(CREAM, Vector3(x, -0.095, 2.28), Vector3(0.13, 0.075, 0.05))
		parts.box(DARK, Vector3(side * 0.62, -0.18, 2.287), Vector3(0.5, 0.036, 0.15))


static func build_wheel(parent: Node3D) -> void:
	var parts := Parts.new()
	parts.cylinder(DARK, Vector3.ZERO, 0.426, 0.31)
	for side in [-1, 1]:
		parts.cylinder(STEEL, Vector3(side * 0.155, 0, 0), 0.255, 0.024)
		parts.cylinder(DARK, Vector3(side * 0.165, 0, 0), 0.206, 0.014)
		parts.cylinder(TRIM, Vector3(side * 0.17, 0, 0), 0.09, 0.02)
		for i in 6:
			var spin := Basis(Vector3.RIGHT, i * TAU / 6)
			parts.box(STEEL, spin * Vector3(side * 0.17, 0.145, 0), Vector3(0.018, 0.155, 0.05), spin)
		for i in 22:
			var spin := Basis(Vector3.RIGHT, (i + side * 0.15) * TAU / 22)
			var rubber := MUD if i in [0, 1, 8, 15] else Color("#363532")
			parts.box(rubber, spin * Vector3(side * 0.086, 0.424, 0),
					Vector3(0.172, 0.062, 0.078), spin * Basis(Vector3.UP, side * 0.32))
	parts.attach(parent, "MudTire")
