extends "res://scripts/granite/vehicle/coachwork.gd"

const DRIVER := -0.44
const EYE := Vector3(DRIVER, 0.91, 0.26)
const LOOK := -0.080
const CREAM := "c7bc98"
const BLACK := "151916"

var camera := Camera3D.new()
var steering: MeshInstance3D
var wheels: Array[MeshInstance3D] = []
var axles: Array[MeshInstance3D] = []
var needles: Array[MeshInstance3D] = []
var range_plate: Label3D
var glazing: MeshInstance3D
var engine_rpm := 760.0
var mirrors := SubViewport.new()
var rear := Camera3D.new()
var refresh_in := 0.0


func _ready() -> void:
	_body()
	_cabin()
	_panel()
	_running_gear()
	_mirrors()
	camera.name = "DriverCamera"
	camera.near = 0.025
	camera.fov = 68
	camera.position = EYE
	camera.rotation.x = LOOK
	add_child(camera)
	camera.make_current()


func _mirrors() -> void:
	mirrors.size = Vector2i(384, 192)
	mirrors.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirrors.audio_listener_enable_3d = false
	add_child(mirrors)
	rear.fov = 49
	rear.far = 65
	rear.set_cull_mask_value(2, false)
	mirrors.add_child(rear)
	rear.make_current()
	# The rear camera sees the driver's verge on the right of its image.
	_mirror(Vector3(0, 1.161, -0.300), Vector2(0.228, 0.060), Vector2(0.50, 0.47), 0.76)
	_mirror(Vector3(-0.923 * 1.22, 0.699, -0.536), Vector2(0.134, 0.189), Vector2(0.80, 0.56), 0.30)


func _mirror(at: Vector3, size: Vector2, center: Vector2, width: float) -> void:
	var height := width * mirrors.size.aspect() / size.aspect()
	var silver := StandardMaterial3D.new()
	silver.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silver.albedo_texture = mirrors.get_texture()
	silver.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	silver.texture_repeat = false
	silver.uv1_scale = Vector3(-width, height, 1)
	silver.uv1_offset = Vector3(center.x + width / 2, center.y - height / 2, 0)
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = silver
	face.mesh = quad
	face.position = at
	face.layers = 2
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)


func _update_mirrors(delta: float, in_cab: bool) -> void:
	if not in_cab:
		mirrors.render_target_update_mode = SubViewport.UPDATE_DISABLED
		refresh_in = 0
		return
	refresh_in -= delta
	if refresh_in > 0 and delta > 0:
		return
	# Past the spare, tipped down to include the ground just behind the truck.
	rear.global_transform = global_transform * Transform3D(
		Basis.from_euler(Vector3(-0.17, PI, 0)), Vector3(0, 0.88, 2.62))
	mirrors.render_target_update_mode = SubViewport.UPDATE_ONCE
	refresh_in = 1.0 / 20.0


func update_vehicle(truck, delta: float, in_cab: bool) -> void:
	_update_mirrors(delta, in_cab)
	glazing.visible = not in_cab
	for i in 4:
		wheels[i].position = truck.wheel_centers[i]
		wheels[i].rotation = Vector3(truck.wheel_angles[i], truck.steer_angle if i < 2 else 0, 0)
	for i in 2:
		var left := wheels[i * 2].position
		var right := wheels[i * 2 + 1].position
		axles[i].position = (left + right) / 2
		axles[i].rotation.z = atan2(right.y - left.y, right.x - left.x)
	steering.rotation.z = truck.steer_angle * 4.4
	range_plate.text = truck.range_name
	var road: float = absf(truck.speed_mps)
	needles[0].rotation.z = _angle(road * 2.23694 / 40)
	needles[1].rotation.z = _angle(engine_rpm / 6000)
	needles[2].rotation.z = _angle(truck.fuel / 100.0)
	# Follow grades, taking just the edge off short chassis rotations.
	var up := global_basis.inverse() * Vector3.UP
	var correction := Vector3(
		clampf(up.z * 0.18, -0.036, 0.036), 0, clampf(-up.x * 0.25, -0.055, 0.055)
	)
	camera.rotation = camera.rotation.lerp(Vector3(LOOK, 0, 0) + correction, 1 - exp(-7 * delta))


func _angle(fraction: float) -> float:
	return deg_to_rad(125 - 250 * clampf(fraction, 0, 1))


func _legend(parent: Node3D, at: Vector3, caption: String, height: float) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 48
	label.pixel_size = height / 36
	label.outline_size = 0
	label.modulate = Color(LIGHT)
	label.position = at
	parent.add_child(label)
	return label


func _dial(panel: Node3D, x: float, r: float, title: String, divisions: int, step: int) -> void:
	var center := Vector3(x, 0, 0)
	cylinder(center, r, 0.026, BLACK, FACE, 64)
	ring(center + Vector3.BACK * 0.014, r, 0.004, STEEL)
	ring(center + Vector3.BACK * 0.016, r * 0.935, 0.003, TRIM)
	for i in divisions * 5 + 1:
		var a: float = _angle(float(i) / (divisions * 5))
		var radial := Vector3.UP.rotated(Vector3.BACK, a)
		var major := i % 5 == 0
		var ink := ORANGE if title == "RPM" and i >= 25 else LIGHT
		box(center + radial * r * (0.81 if major else 0.85) + Vector3.BACK * 0.014,
			Vector3(0.0026 if major else 0.0013, r * (0.16 if major else 0.075), 0.001),
			ink, 0, Vector3(0, 0, a))
		if major:
			var caption := str(i / 5 * step)
			if title == "FUEL":
				caption = ["E", "½", "F"][i / 5]
			_legend(panel, center + radial * r * 0.60 + Vector3.BACK * 0.016, caption, r * 0.196)
	_legend(panel, center + Vector3(0, -r * 0.42, 0.016), title, r * 0.16)
	if title == "RPM":
		_legend(panel, center + Vector3(0, -r * 0.63, 0.016), "×1000", r * 0.12)
	cylinder(center + Vector3.BACK * 0.024, r * 0.115, 0.009, STEEL)
	flush(panel, title)
	box(Vector3(0, r * 0.32, 0), Vector3(0.004, r, 0.003), ORANGE)
	var pointer := flush(panel, title + "Hand")
	pointer.position = center + Vector3.BACK * 0.02
	needles.append(pointer)


func _panel() -> void:
	var panel := Node3D.new()
	panel.position = Vector3(DRIVER, 0.48, -0.49)
	panel.rotation.x = -0.36
	add_child(panel)
	box(Vector3(0, 0, -0.046), Vector3(0.55, 0.224, 0.093), TRIM, 0.022)
	box(Vector3(0, 0.111, -0.035), Vector3(0.565, 0.026, 0.187), VINYL, 0.008)
	box(Vector3(0, 0.101, 0.058), Vector3(0.55, 0.005, 0.005), BLACK, 0.001)
	for i in 54:
		box(Vector3((i - 26.5) * 0.01, 0.11, 0.059), Vector3(0.006, 0.002, 0.002), THREAD)
	for x in [-0.254, 0.254]:
		for y in [-0.084, 0.084]:
			cylinder(Vector3(x, y, 0.004), 0.005, 0.004, STEEL, FACE, 6)
	flush(panel, "Cluster")
	_dial(panel, -0.098, 0.091, "MPH", 8, 5)
	_dial(panel, 0.098, 0.091, "RPM", 6, 1)
	_dial(panel, 0.349, 0.049, "FUEL", 2, 1)
	box(Vector3(0.349, 0, -0.053), Vector3(0.128, 0.139, 0.103), TRIM, 0.015)
	box(Vector3(0, 0.062, 0.012), Vector3(0.069, 0.037, 0.013), BLACK, 0.004)
	range_plate = _legend(panel, Vector3(0, 0.062, 0.021), "4L", 0.027)
	range_plate.modulate = Color("ffb453")
	flush(panel, "Range")
	_wheel()


func _wheel() -> void:
	var column := Node3D.new()
	column.position = Vector3(DRIVER, 0.514, -0.23)
	column.rotation.x = -0.42
	add_child(column)
	cylinder(Vector3(0, 0, -0.114), 0.04, 0.217, TRIM)
	for side in [-1, 1]:
		cylinder(Vector3(side * 0.116, 0, -0.087), 0.008, 0.16, STEEL, SIDE)
		cylinder(Vector3(side * 0.209, 0, -0.087), 0.018, 0.075, TRIM, SIDE)
	flush(column, "Column")
	ring(Vector3.ZERO, 0.215, 0.020, "604431", FACE, 96)
	ring(Vector3(0, 0, 0.012), 0.199, 0.0025, "32261f", FACE, 96)
	for i in 144:
		var a: float = TAU * i / 144
		box(Vector3(0, 0.202, 0.0155).rotated(Vector3.BACK, a),
			Vector3(0.006, 0.0018, 0.0016), THREAD, 0, Vector3(0, 0, a + 0.27))
	for a in [PI / 2 + 0.13, -PI / 2 - 0.13, PI]:
		var spoke := Vector3.UP.rotated(Vector3.BACK, a)
		box(spoke * 0.126, Vector3(0.045, 0.176, 0.016), STEEL, 0.005, Vector3(0, 0, a))
		for j in 3:
			cylinder(spoke * (0.086 + j * 0.03) + Vector3.BACK * 0.009, 0.011 - j * 0.001, 0.003, BLACK)
	cylinder(Vector3.ZERO, 0.069, 0.055, TRIM)
	ring(Vector3(0, 0, 0.029), 0.054, 0.003, STEEL)
	cylinder(Vector3(0, 0, 0.032), 0.048, 0.016, VINYL)
	steering = flush(column, "LeatherWheel")


func _cabin() -> void:
	# Padded crash rail, painted fascia, glove box and radio.
	box(Vector3(0, 0.313, -0.746), Vector3(1.83, 0.398, 0.358), PAINT, 0.038)
	box(Vector3(0, 0.49, -0.751), Vector3(1.83, 0.079, 0.414), VINYL, 0.022)
	box(Vector3(0, 0.456, -0.545), Vector3(1.8, 0.007, 0.007), BLACK, 0.002)
	for i in 180:
		box(Vector3((i - 89.5) * 0.01, 0.501, -0.543), Vector3(0.006, 0.002, 0.002), THREAD)
	box(Vector3(0.555, 0.325, -0.48), Vector3(0.56, 0.211, 0.022), TRIM, 0.005)
	box(Vector3(0.555, 0.325, -0.465), Vector3(0.55, 0.2, 0.018), VINYL, 0.005)
	box(Vector3(0.555, 0.39, -0.444), Vector3(0.102, 0.023, 0.024), STEEL, 0.006)
	for x in [-0.798, 0.028, 0.165, 0.8]:
		box(Vector3(x, 0.502, -0.475), Vector3(0.132, 0.09, 0.076), BLACK, 0.016)
		for i in 5:
			box(Vector3(x, 0.474 + i * 0.014, -0.435), Vector3(0.114, 0.005, 0.022), VINYL, 0.001)
		box(Vector3(x, 0.5, -0.42), Vector3(0.026, 0.01, 0.012), STEEL, 0.003)
	box(Vector3(0.06, 0.329, -0.465), Vector3(0.35, 0.123, 0.082), TRIM, 0.014)
	for i in 6:
		var x: float = -0.064 + 0.05 * i
		box(Vector3(x, 0.329, -0.418), Vector3(0.038, 0.071, 0.03), VINYL, 0.006, Vector3(0.22, 0, 0))
		box(Vector3(x, 0.349, -0.397), Vector3(0.018, 0.004, 0.003), ORANGE if i == 2 else STEEL)
	for side in [-1, 1]:
		var x: float = side * 0.445
		for z in [0.56, 1.46]:
			box(Vector3(x, 0.11, z), Vector3(0.6, 0.19, 0.53), "79674f", 0.06)
			box(Vector3(x, 0.409, z), Vector3(0.59, 0.65, 0.16), "79674f", 0.05, Vector3(0.14, 0, 0))
			box(Vector3(x, 0.85, z + 0.06), Vector3(0.318, 0.2, 0.16), "675842", 0.048)
			for j in 6:
				box(Vector3(x - 0.175 + j * 0.07, 0.43, z - 0.082),
					Vector3(0.062, 0.48, 0.035), "89775d", 0.01, Vector3(0.14, 0, 0))
		box(Vector3(side * 0.876, 0.28, 0.004), Vector3(0.084, 0.492, 1.32), VINYL, 0.023)
		box(Vector3(side * 0.807, 0.344, 0.14), Vector3(0.092, 0.065, 0.46), TRIM, 0.02)
		box(Vector3(side * 0.87, 0.492, -0.05), Vector3(0.112, 0.045, 1.34), TRIM, 0.014)
		# Parked pantograph arms with separate rubber blades.
		var pivot: float = side * 0.428
		cylinder(Vector3(pivot - 0.21, 0.508, -0.843), 0.022, 0.05, TRIM)
		box(Vector3(pivot - 0.1, 0.533, -0.853), Vector3(0.245, 0.012, 0.018), TRIM, 0, Vector3(0, 0, 0.18))
		box(Vector3(pivot + 0.052, 0.558, -0.84), Vector3(0.612, 0.015, 0.019), BLACK, 0.004, Vector3(0, 0, 0.035))
	box(Vector3(0, 1.227, -0.346), Vector3(0.028, 0.132, 0.034), TRIM)
	box(Vector3(0, 1.161, -0.328), Vector3(0.255, 0.083, 0.04), TRIM, 0.012)
	box(Vector3(0, 1.161, -0.305), Vector3(0.233, 0.065, 0.009), STEEL, 0.003)
	flush(self, "Cabin")


func _body() -> void:
	box(Vector3(0, 0.014, 0), Vector3(1.47, 0.426, 4.32), TRIM, 0.05)
	box(Vector3(0, 0.247, 2.05), Vector3(1.858, 0.435, 0.21), PAINT, 0.049)
	for side in [-1, 1]:
		box(Vector3(side * 0.892, 0.247, 0.641), Vector3(0.146, 0.435, 3.032), PAINT, 0.035)
	# Recessed bonnet between raised wing tops.
	box(Vector3(0, 0.299, -1.49), Vector3(1.42, 0.15, 1.344), PAINT, 0.047, Vector3(-0.069, 0, 0))
	box(Vector3(0, 1.311, 0.919), Vector3(1.904, 0.111, 2.558), CREAM, 0.034)
	box(Vector3(0, 1.253, 0.919), Vector3(1.895, 0.024, 2.552), TRIM, 0.007)
	for side in [-1, 1]:
		var x: float = side * 0.923
		box(Vector3(side * 0.848, 0.299, -1.493), Vector3(0.291, 0.198, 1.345), PAINT, 0.046, Vector3(-0.057, 0, 0))
		box(Vector3(side * 0.666, 0.386, -1.474), Vector3(0.023, 0.016, 1.24), PAINT, 0.005, Vector3(-0.069, 0, 0))
		box(Vector3(x, 0.843, -0.616), Vector3(0.069, 0.942, 0.083), PAINT, 0.026, Vector3(0.5, 0, 0))
		box(Vector3(x * 0.97, 0.843, -0.601), Vector3(0.035, 0.955, 0.075), VINYL, 0.015, Vector3(0.5, 0, 0))
		for z in [0.61, 1.453, 2.093]:
			box(Vector3(x, 0.844, z), Vector3(0.082, 0.849, 0.123), PAINT, 0.023)
		box(Vector3(side * 0.879, 0.022, 1.995), Vector3(0.165, 0.378, 0.309), PAINT, 0.037)
		box(Vector3(side * 0.883, 0.062, -2.046), Vector3(0.181, 0.366, 0.224), PAINT, 0.034)
		box(Vector3(x, 0.466, 0.649), Vector3(0.088, 0.059, 3.013), TRIM, 0.015)
		box(Vector3(x, -0.092, 0), Vector3(0.11, 0.683, 1.74), PAINT, 0.025)
		for z in [-0.769, 0.599, 1.443]:
			box(Vector3(x * 1.061, 0.237, z), Vector3(0.009, 0.415, 0.011), BLACK)
			box(Vector3(x * 1.071, 0.349, z - 0.159), Vector3(0.041, 0.044, 0.187), TRIM, 0.013)
		box(Vector3(x * 1.107, -0.411, 0), Vector3(0.176, 0.063, 1.682), TRIM, 0.018)
		box(Vector3(x * 1.102, 0.606, -0.594), Vector3(0.243, 0.036, 0.048), TRIM, 0.011)
		box(Vector3(x * 1.22, 0.699, -0.59), Vector3(0.16, 0.219, 0.084), TRIM, 0.025)
		box(Vector3(x * 1.22, 0.699, -0.543), Vector3(0.14, 0.195, 0.012), STEEL, 0.003)
		for z in [-1.44, 1.44]:
			for j in 13:
				var a: float = (j - 6) * PI / 13
				var center := Vector3(side * 0.968, -0.46 + 0.582 * cos(a), z + 0.582 * sin(a))
				box(center, Vector3(0.283, 0.109, 0.161), TRIM, 0.016, Vector3(a, 0, 0))
		box(Vector3(x * 0.9, 1.422, 0.88), Vector3(0.046, 0.051, 2.371), TRIM, 0.014)
		for z in [-0.18, 1.868]:
			box(Vector3(x * 0.9, 1.384, z), Vector3(0.071, 0.083, 0.115), TRIM, 0.016)
	for i in 7:
		box(Vector3((i - 3) * 0.199, 1.366, 0.91), Vector3(0.073, 0.022, 2.276), CREAM, 0.007)
	_ends()
	flush(self, "Coachwork")
	for side in [-1, 1]:
		box(Vector3(side * 0.92, 0.858, 0.848), Vector3(0.004, 0.76, 2.49), GLASS)
	box(Vector3(0, 0.855, 2.108), Vector3(1.8, 0.77, 0.004), GLASS)
	box(Vector3(0, 0.858, -0.623), Vector3(1.79, 0.865, 0.004), GLASS, 0, Vector3(0.5, 0, 0))
	glazing = flush(self, "Glass")
	glazing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ends() -> void:
	box(Vector3(0, 0.063, -2.15), Vector3(1.89, 0.469, 0.11), PAINT, 0.034)
	box(Vector3(0, 0.077, -2.213), Vector3(1.077, 0.329, 0.034), BLACK, 0.011)
	for i in 8:
		box(Vector3(0, -0.061 + i * 0.039, -2.239), Vector3(1.026, 0.014, 0.02), STEEL)
	for side in [-1, 1]:
		cylinder(Vector3(side * 0.737, 0.105, -2.213), 0.143, 0.086, TRIM)
		cylinder(Vector3(side * 0.737, 0.105, -2.261), 0.112, 0.016, LIGHT)
		ring(Vector3(side * 0.737, 0.105, -2.275), 0.117, 0.01, STEEL)
		box(Vector3(side * 0.808, 0.137, 2.166), Vector3(0.166, 0.48, 0.077), TRIM, 0.022)
		for i in 3:
			box(Vector3(side * 0.808, -0.001 + i * 0.142, 2.212), Vector3(0.133, 0.122, 0.042),
				["d5cdad", "a43221", "d88532"][i], 0.013)
		box(Vector3(0, -0.221, side * 2.177), Vector3(2.05, 0.176, 0.204), TRIM, 0.046)
		for x in [-0.56, 0.56]:
			box(Vector3(x, -0.24, side * 2.27), Vector3(0.092, 0.139, 0.128), STEEL, 0.023)
			ring(Vector3(x, -0.313, side * 2.33), 0.062, 0.014, "b64b24")
	box(Vector3(0, -0.113, -2.316), Vector3(0.495, 0.199, 0.183), TRIM, 0.032)
	cylinder(Vector3(0, -0.113, -2.403), 0.066, 0.316, STEEL, SIDE)
	box(Vector3(0, 0.181, 2.169), Vector3(1.384, 0.553, 0.063), PAINT, 0.02)
	box(Vector3(0.482, 0.268, 2.222), Vector3(0.21, 0.066, 0.055), TRIM, 0.016)
	box(Vector3(0, 1.227, 2.136), Vector3(0.35, 0.049, 0.052), "a43221", 0.014)


func _running_gear() -> void:
	cylinder(Vector3.ZERO, 0.188, 0.292, BLACK, SIDE)
	ring(Vector3.ZERO, 0.329, 0.117, TRIM, SIDE)
	for side in [-1, 1]:
		cylinder(Vector3(side * 0.108, 0, 0), 0.239, 0.063, STEEL, SIDE)
		ring(Vector3(side * 0.126, 0, 0), 0.234, 0.016, CREAM, SIDE)
		ring(Vector3(side * 0.104, 0, 0), 0.299, 0.015, TRIM, SIDE)
		cylinder(Vector3(side * 0.149, 0, 0), 0.078, 0.082, TRIM, SIDE)
		for i in 10:
			var a: float = TAU * i / 10
			cylinder(Vector3(side * 0.141, 0.171 * cos(a), 0.171 * sin(a)), 0.032, 0.005, BLACK, SIDE, 12)
			cylinder(Vector3(side * 0.149, 0.098 * cos(a), 0.098 * sin(a)), 0.012, 0.019, STEEL, SIDE, 6)
		for i in 36:
			var a: float = TAU * (i + side * 0.18) / 36
			box(Vector3(side * 0.072, 0.424 * cos(a), 0.424 * sin(a)),
				Vector3(0.157, 0.065, 0.052), "30312c", 0, Vector3(a, 0, 0))
			box(Vector3(side * 0.133, 0.38 * cos(a), 0.38 * sin(a)),
				Vector3(0.049, 0.113, 0.043), TRIM, 0, Vector3(a, 0, 0))
	var spare := flush(self, "Spare")
	spare.position = Vector3(-0.154, 0.421, 2.356)
	spare.rotation.y = PI / 2
	for i in 4:
		var wheel := MeshInstance3D.new()
		wheel.mesh = spare.mesh
		add_child(wheel)
		wheels.append(wheel)
		wheel.position = Vector3(-0.91 if i % 2 == 0 else 0.91, -0.49, -1.44 if i < 2 else 1.44)
	for i in 2:
		cylinder(Vector3.ZERO, 0.068, 1.808, TRIM, SIDE)
		cylinder(Vector3.ZERO, 0.151, 0.28, VINYL, SIDE)
		for x in [-0.568, 0.568]:
			cylinder(Vector3(x, 0.197, 0), 0.037, 0.462, STEEL, Vector3.ZERO)
			for j in 7:
				ring(Vector3(x, 0.06 + j * 0.042, 0), 0.078, 0.012, "946032", Vector3.ZERO, 16)
		var axle := flush(self, "Axle" + str(i))
		axle.position = Vector3(0, -0.49, -1.44 if i == 0 else 1.44)
		axles.append(axle)
