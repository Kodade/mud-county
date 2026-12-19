extends Node3D

const Parts := preload("res://scripts/truck_visual.gd").Parts
const PINE := Color("0e211b")
const PAPER := Color("f6f0da")
const ORANGE := Color("fa8739")
const AMBER := Color("ffbf39")
const STEEL := Color("98a59d")
const RUBBER := Color("23292a")
const PUMP := Color("278e91")

var bed := Node3D.new()
var landed := Node3D.new()
var delivery := Node3D.new()
var hill := Node3D.new()
var bog := Node3D.new()


func setup(truck: Node3D, course: Node3D) -> void:
	truck.add_child(bed)
	bed.position = Vector3(0, 0.06, 1.36)
	add_child(delivery)
	delivery.add_child(landed)
	landed.position = Vector3(-4, course.height_at(-4, -62), -62)
	landed.rotation.y = 0.55
	_build_pump()
	_sign(delivery, course, 3.8, -62, "UNLOAD")
	add_child(hill)
	add_child(bog)
	_lane(hill, course, course.FLAG_HALF_WIDTH, 0, -course.FINISH, "HILL CLIMB")
	_lane(bog, course, 3, -26, -48, "MUD BOG")
	show_event(0, false)


func show_event(mode: int, cargo: bool) -> void:
	delivery.visible = mode == 1
	bed.visible = mode == 1 and cargo
	landed.visible = mode == 1 and not cargo
	hill.visible = mode == 2
	bog.visible = mode == 3


func _build_pump() -> void:
	var kit := Parts.new()
	# Tubular skid with a raised cage around the tank and motor.
	for side: int in [-1, 1]:
		for y in [0.04, 0.94]:
			kit.cylinder(RUBBER, Vector3(side * 0.49, y, 0), 0.04, 1.32, Vector3.BACK)
			kit.cylinder(RUBBER, Vector3(0, y, side * 0.62), 0.04, 0.98)
		for z in [-0.62, 0.62]:
			kit.cylinder(RUBBER, Vector3(side * 0.49, 0.49, z), 0.04, 0.9, Vector3.UP)
	kit.box(STEEL, Vector3(0, 0.1, 0), Vector3(1, 0.05, 1.22))
	kit.box(RUBBER, Vector3(0.12, 0.38, -0.2), Vector3(0.52, 0.52, 0.58))
	for i in 5:
		kit.box(STEEL, Vector3(0.12, 0.32 + i * 0.055, -0.2), Vector3(0.59, 0.022, 0.6))
	kit.box(PAPER, Vector3(0.12, 0.74, -0.2), Vector3(0.64, 0.22, 0.66),
			Basis.IDENTITY, Vector3.ZERO, 0.04)
	kit.cylinder(RUBBER, Vector3(0.21, 0.88, -0.28), 0.087, 0.06, Vector3.UP)
	# Cast impeller housing, intake flange and brass discharge collar.
	kit.cylinder(PUMP, Vector3(0.12, 0.43, 0.26), 0.305, 0.38, Vector3.BACK)
	kit.cylinder(STEEL, Vector3(0.12, 0.43, 0.47), 0.225, 0.05, Vector3.BACK)
	kit.cylinder(PUMP, Vector3(0.12, 0.43, 0.54), 0.14, 0.13, Vector3.BACK)
	kit.cylinder(PINE, Vector3(0.12, 0.43, 0.607), 0.1, 0.01, Vector3.BACK)
	kit.cylinder(PUMP, Vector3(0.21, 0.74, 0.28), 0.113, 0.23, Vector3.UP)
	kit.cylinder(AMBER, Vector3(0.21, 0.86, 0.28), 0.143, 0.07, Vector3.UP)
	kit.cylinder(PINE, Vector3(0.21, 0.895, 0.28), 0.098, 0.01, Vector3.UP)
	var hose := TorusMesh.new()
	hose.inner_radius = 0.29
	hose.outer_radius = 0.39
	hose.rings = 24
	hose.ring_segments = 8
	for x in [-0.39, -0.28]:
		kit.surface.set_color(PUMP.darkened(0.35))
		for point in hose.get_faces():
			kit.surface.add_vertex(Vector3(x, 0.515, 0) + point.rotated(Vector3.BACK, PI / 2))
	kit.attach(bed, "FieldPump")
	landed.add_child(bed.get_node("FieldPump").duplicate())

	var straps := Parts.new()
	for z in [-0.43, 0.44]:
		straps.box(AMBER, Vector3(0, 0.987, z), Vector3(1.04, 0.016, 0.09))
		for side: int in [-1, 1]:
			straps.box(AMBER, Vector3(side * 0.686, 0.68, z), Vector3(0.016, 0.63, 0.09),
					Basis.IDENTITY, Vector3(-side * 0.35, 0, 0))
			straps.box(STEEL, Vector3(side * 0.86, 0.38, z), Vector3(0.1, 0.05, 0.14))
		straps.box(RUBBER, Vector3(-0.22, 1.0, z), Vector3(0.17, 0.035, 0.13))
		straps.box(STEEL, Vector3(-0.22, 1.023, z), Vector3(0.11, 0.02, 0.08))
	straps.attach(bed, "TieDowns")


func _sign(parent: Node3D, course: Node3D, x: float, z: float, title: String) -> void:
	var base := Vector3(x, course.height_at(x, z), z)
	var board := Parts.new()
	board.box(PINE, base + Vector3.UP * 0.83, Vector3(0.12, 1.8, 0.12))
	board.box(ORANGE, base + Vector3.UP * 1.65, Vector3(2.26, 0.68, 0.11))
	board.box(PINE, base + Vector3(0, 1.65, 0.06), Vector3(2.15, 0.57, 0.02))
	board.attach(parent, "TrailBoard")
	var label := Label3D.new()
	label.text = title
	label.modulate = PAPER
	label.font_size = 64
	label.pixel_size = 0.005
	label.outline_size = 0
	label.position = base + Vector3(0, 1.65, 0.08)
	parent.add_child(label)


func _lane(parent: Node3D, course: Node3D, width: float, start: int, finish: int, title: String) -> void:
	_sign(parent, course, width + 0.3, start - 3, title)
	var lane := Parts.new()
	for side: int in [-1, 1]:
		var x := side * width
		for z in range(start, finish, -6):
			# The hill already has orange posts every 12 m and flags at 65 m.
			if parent == hill and z != start and z % 12 == 0:
				continue
			var foot := Vector3(x, course.height_at(x, z), z)
			var height := 2.1 if z == start else 1.18
			lane.box(PINE, foot + Vector3.UP * (height / 2 - 0.03), Vector3(0.07, height + 0.06, 0.07))
			lane.box(PAPER, foot + Vector3.UP * (height - 0.48), Vector3(0.08, 0.13, 0.08))
			# Taper the cloth outwards, leaving the driving line clear.
			var seam := foot + Vector3.UP * (height - 0.21)
			var turn := Basis(Vector3.BACK, -side * PI / 2)
			lane.box(PAPER, seam + Vector3.RIGHT * side * 0.06, Vector3(0.42, 0.12, 0.035), turn)
			lane.box(ORANGE, seam + Vector3.RIGHT * side * 0.49, Vector3(0.42, 0.74, 0.035),
					turn, Vector3.ZERO, 0.20)
		if parent == bog:
			var pole := Vector3(x, course.height_at(x, finish), finish)
			lane.box(PINE, pole + Vector3.UP * 1.31, Vector3(0.1, 2.7, 0.1))
			for i in 5:
				for j in 3:
					var offset := Vector3(-side * (i + 0.5) * 0.25, 2.53 - j * 0.25, 0)
					lane.box(PAPER if (i + j) % 2 else PINE, pole + offset, Vector3(0.25, 0.25, 0.05))
	lane.attach(parent, "Lane")
