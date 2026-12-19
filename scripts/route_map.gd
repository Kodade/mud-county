extends RefCounted

const INK := Color("0e211b")
const PAPER := Color("f6f0da")
const ORANGE := Color("fa8739")
const CREEK := Color("b6dbe7")
const FADED := Color("51634f")
const SHEET := Vector2(1088, 624)

var paths := [Curve2D.new(), Curve2D.new()]
var lengths := [0.0, 0.0]
var crossing := Vector2.ZERO
var depth := 0.0
var bounds := Rect2()
var landing: Rect2
var canvas: Control
var projection: Transform2D


func _init(course) -> void:
	landing = Rect2(-course.DROP_HALF_WIDTH, course.DROP_MIN_Z, 2 * course.DROP_HALF_WIDTH,
			course.DROP_MAX_Z - course.DROP_MIN_Z)
	for i in 2:
		var points: PackedVector3Array = course.route_points(i == 1)
		for j in points.size():
			var p := _flat(points[j])
			paths[i].add_point(p)
			bounds = bounds.expand(p)
			if j > 0:
				lengths[i] += points[j].distance_to(points[j - 1])
	# Sample between waypoints too, since a single segment can span the ford.
	var offset := 0.0
	while offset < paths[1].get_baked_length():
		var p: Vector2 = paths[1].sample_baked(offset)
		var water: float = course.water_depth_at(p.x, p.y)
		if water > depth:
			depth = water
			crossing = p
		offset += 0.5


func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


func direction(truck, sand: bool) -> String:
	var path: Curve2D = paths[int(sand)]
	var here := _flat(truck.global_position)
	var ahead := path.sample_baked(minf(path.get_closest_offset(here) + 9, path.get_baked_length()))
	var turn := _flat(-truck.global_basis.z).angle_to(ahead - here)
	if absf(turn) > deg_to_rad(135):
		return "Turn back"
	if absf(turn) < deg_to_rad(12):
		return "Straight"
	return "Left" if turn < 0 else "Right"


func paint(display: Control, game, pad: bool) -> void:
	canvas = display
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(INK, 0.72))
	canvas.draw_set_transform(((canvas.size - SHEET) / 2).floor())
	canvas.draw_rect(Rect2(Vector2(5, 7), SHEET), Color(INK, 0.65))
	canvas.draw_rect(Rect2(Vector2.ZERO, SHEET), PAPER)
	canvas.draw_rect(Rect2(12, 12, 1064, 600), FADED, false, 1)
	canvas.draw_line(Vector2(600, 12), Vector2(600, 612), FADED)
	_chart(game)
	_key(game, pad)
	canvas.draw_set_transform(Vector2.ZERO)


func _label(x: float, y: float, text: String, pixels := 16, color := INK) -> void:
	canvas.draw_string(ThemeDB.fallback_font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, pixels, color)


func _chart(game) -> void:
	var truck := _flat(game.truck.global_position)
	var pickup := _flat(game.recovery.pickup.global_position)
	var area := bounds.expand(truck).expand(pickup)
	var scale := minf(292 / maxf(area.size.x, 1), 464 / area.size.y)
	projection = Transform2D(0, Vector2.ONE * scale, 0, Vector2(296, 316) - area.get_center() * scale)
	for x in range(48, 600, 48):
		canvas.draw_line(Vector2(x, 13), Vector2(x, 611), Color(FADED, 0.12))
	for y in range(48, 612, 48):
		canvas.draw_line(Vector2(13, y), Vector2(599, y), Color(FADED, 0.12))
	_label(36, 49, "MUD COUNTY   /   FL", 15, FADED)
	_label(57, 91, "N", 18)
	_arrow(Vector2(64, 120), 0, INK)
	var feet := 50 * scale / 3.28084
	_label(40, 564, "50 ft", 15, FADED)
	canvas.draw_line(Vector2(40, 578), Vector2(40 + feet, 578), INK, 2)
	for x in [40, 40 + feet / 2, 40 + feet]:
		canvas.draw_line(Vector2(x, 572), Vector2(x, 582), INK, 2)

	var selected := int(game.sand_route)
	if depth > 0:
		var ford := projection * crossing
		for i in range(-2, 3):
			var wave := PackedVector2Array()
			for x in range(-48, 49, 3):
				wave.append(ford + Vector2(x, i * 7 + sin(x * 0.2) * 2))
			canvas.draw_polyline(wave, CREEK, 8, true)
			canvas.draw_polyline(wave, FADED, 1, true)
		# Pencil strokes along the waterline.
		for bank in [Vector2(-36, -19), Vector2(32, 20)]:
			var base: Vector2 = ford + bank
			for tip in [Vector2(-9, -13), Vector2(-3, -20), Vector2(5, -15), Vector2(12, -9)]:
				canvas.draw_line(base, base + tip, FADED, 1.5, true)
			canvas.draw_line(base - Vector2(13, 0), base + Vector2(14, 0), FADED, 1.5)
		_label(ford.x - 123, ford.y + 6, "Ford")
		_label(ford.x - 123, ford.y + 26, "%.1f in" % (depth * 39.37))
	_trail(paths[1 - selected], false)
	_trail(paths[selected], true)
	var zone := projection * landing
	canvas.draw_rect(zone, Color("b7c89c"))
	canvas.draw_rect(zone, INK, false, 2)
	_callout(zone.get_center(), "Landing")
	var target := projection * pickup
	canvas.draw_arc(target, 13, 0, TAU, 40, INK, 4, true)
	var rise := mini(0, roundi(zone.get_center().y - target.y - 32))
	_callout(target, "Delivered" if game.recovery.delivered else "Pickup", rise)
	_callout(projection * paths[0].get_point_position(0), "Start")
	var heading := Vector2.UP.angle_to(_flat(-game.truck.global_basis.z))
	_arrow(projection * truck, heading, ORANGE)


func _callout(at: Vector2, text: String, rise := 0) -> void:
	var end := Vector2(480, at.y + rise)
	canvas.draw_line(at + Vector2(20, 0), end, FADED, 1.5, true)
	_label(end.x + 8, end.y + 6, text)


func _arrow(at: Vector2, angle: float, color: Color) -> void:
	var shape := PackedVector2Array([Vector2(0, -17), Vector2(11, 13), Vector2(0, 7), Vector2(-11, 13)])
	var arrow := Transform2D(angle, at) * shape
	canvas.draw_colored_polygon(arrow, color)
	arrow.append(arrow[0])
	canvas.draw_polyline(arrow, INK, 2, true)


func _trail(path: Curve2D, active: bool) -> void:
	if active:
		var line := projection * path.get_baked_points()
		canvas.draw_polyline(line, INK, 10, true)
		canvas.draw_polyline(line, ORANGE, 6, true)
		return
	# Keep the dash spacing continuous around bends and across short segments.
	var step := 1.0 / projection.x.length()
	var d := 0.0
	while d < path.get_baked_length():
		var a := projection * path.sample_baked(d)
		var b := projection * path.sample_baked(minf(d + 10 * step, path.get_baked_length()))
		canvas.draw_line(a, b, INK, 3, true)
		d += 17 * step


func _key(game, pad: bool) -> void:
	_label(632, 52, "RECOVERY   /   PAUSED", 15, FADED)
	_label(632, 94, "County routes", 32)
	_label(632, 128, ("D-pad left / right" if pad else "A / D") + "   Choose guidance", 18)
	for i in 2:
		var y := 148 + i * 88
		var active := i == int(game.sand_route)
		var color := PAPER if active else INK
		if active:
			canvas.draw_rect(Rect2(632, y, 412, 80), INK)
			canvas.draw_rect(Rect2(632, y, 5, 80), ORANGE)
			canvas.draw_line(Vector2(652, y + 26), Vector2(700, y + 26), ORANGE, 6)
		else:
			canvas.draw_dashed_line(Vector2(652, y + 26), Vector2(700, y + 26), INK, 3, 10)
		_label(716, y + 33, "Mud Cut" if i == 0 else "Sand Loop", 22, color)
		_label(956, y + 32, "%d ft" % roundi(lengths[i] * 3.28084), 18, color)
		_label(716, y + 62, "Soft mud  /  steep grade" if i == 0 else "Firm sand  /  shallow water", 16, color)
	canvas.draw_line(Vector2(632, 336), Vector2(1044, 336), FADED)
	var change: bool = game.can_change_tires()
	var tires := "Mud tires" if game.truck.mud_tires else "Stock tires"
	_label(632, 374, tires, 21)
	_label(832, 374, ("Y" if pad else "T") + "   Change tires", 18, INK if change else FADED)
	_label(632, 403, "Stop at Start to change tires" if not change else "Ready to change at Start", 16, FADED)
	_label(632, 452, ("X" if pad else "K") + "   Save job", 18)
	if game.saves.has_save():
		_label(832, 452, ("B" if pad else "J") + "   Resume job", 18)
	else:
		_label(832, 452, "No saved job", 18, FADED)
	canvas.draw_line(Vector2(632, 476), Vector2(1044, 476), FADED)
	canvas.draw_multiline_string(ThemeDB.fallback_font, Vector2(632, 508), game.notice,
			HORIZONTAL_ALIGNMENT_LEFT, 412, 16, 2, INK)
	_label(632, 582, ("View / Start" if pad else "M / Esc") + "   Close map", 18)
