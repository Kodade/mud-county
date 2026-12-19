extends Node3D

const Batch := preload("res://scripts/granite/contact/batch.gd")
const PITCH := 0.26

class Tire:
	var angle := 0.0
	var point := Vector3.ZERO
	var surface := ""
	var spacing := 0.0
	var scatter := 0.0
	var wet := 0.0
	var clay := 0.0

var prints := Batch.new(Batch.Kind.PRINT, 320)
var drips := Batch.new(Batch.Kind.DRIP, 64)
var waves := Batch.new(Batch.Kind.RIPPLE, 64)
var debris := Batch.new(Batch.Kind.DEBRIS, 128)
var tires: Array[Tire] = []
var previous := Vector3.INF
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_child(prints)
	add_child(drips)
	add_child(waves)
	add_child(debris)
	reset()


func reset() -> void:
	previous = Vector3.INF
	tires.clear()
	for i in 4:
		tires.append(Tire.new())
	prints.clear()
	drips.clear()
	waves.clear()
	debris.clear()


func update_effects(truck, delta: float) -> void:
	if delta <= 0.0:
		return
	if previous.is_finite() and previous.distance_to(truck.global_position) > 1.5:
		reset()
	prints.advance(delta)
	drips.advance(delta)
	waves.advance(delta)
	debris.advance(delta)
	for i in 4:
		_sample(truck, i, delta)
	previous = truck.global_position


func _sample(truck, i: int, delta: float) -> void:
	var tire := tires[i]
	var roll: float = (tire.angle - truck.wheel_angles[i]) * truck.RADIUS
	tire.angle = truck.wheel_angles[i]
	tire.wet = maxf(0.0, tire.wet - delta * 0.12)
	if not truck.wheel_contacts[i]:
		tire.surface = ""
		return

	# Match the suspension ray, including chassis roll on cross slopes.
	var center: Vector3 = truck.to_global(truck.wheel_centers[i])
	var up: Vector3 = truck.global_basis.y
	var ray := PhysicsRayQueryParameters3D.create(center + up * 0.1, center - up * (truck.RADIUS + 0.15), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < 0.35:
		tire.surface = ""
		return
	var point: Vector3 = hit.position
	var normal: Vector3 = hit.normal
	var surface: String = hit.collider.get_meta("surface", "sand")
	var level: float = hit.collider.get_meta("water_level", 0.0)
	if surface == "water" and point.y >= level:
		surface = "sand"
	var travel := (point - tire.point).slide(normal)
	tire.point = point
	if tire.surface.is_empty() or travel.length() > 1.2:
		tire.surface = surface
		tire.spacing = 0.0
		tire.scatter = 0.0
		return
	var heading: Vector3 = -truck.global_basis.z
	if i < 2:
		heading = heading.rotated(up, truck.steer_angle)
	var forward := heading.slide(normal).normalized()
	var side := forward.cross(normal)
	var outward := side if i % 2 == 1 else -side
	var distance := travel.length()
	var spin := 0.0
	if truck.slip > 0.025:
		spin = clampf(roll - travel.dot(forward), -1.0, 1.0)
	if maxf(distance, absf(spin)) < 0.0004:
		return
	if tire.surface != surface:
		tire.surface = surface
		tire.spacing = 0.0
		tire.scatter = 0.0
		# Start at the new patch, never project the old material across the seam.
		distance = 0.0
	var speed := absf(truck.speed_mps)
	var direction := signf(roll if absf(roll) > 0.001 else travel.dot(forward))
	var back := -forward * direction
	if surface == "water":
		point.y = level + 0.016
		_creek(tire, point, back, outward, distance, absf(spin), speed)
		return

	var mud := surface == "mud"
	if mud:
		tire.clay = 1.0
		tire.wet = 0.0
	else:
		tire.wet = maxf(0.0, tire.wet - distance * 0.18)
		tire.clay = maxf(0.0, tire.clay - distance * 0.21)
	var frame := Basis(side, normal, -forward)
	while tire.spacing <= distance:
		var at := point - travel.normalized() * (distance - tire.spacing)
		_stamp(tire, at + normal * 0.012, frame, mud)
		tire.spacing += PITCH
	tire.spacing -= distance

	# Excess circumference is per wheel, so an unloaded axle can't fling mud
	# just because another wheel is slipping.
	if mud:
		tire.scatter += absf(spin) * 5.0
	elif speed > 1.2:
		tire.scatter += distance * 0.46
	while tire.scatter >= 1.0:
		tire.scatter -= 1.0
		var scatter := outward * rng.randf_range(0.1, 0.95)
		var size := rng.randf_range(0.022, 0.075) if mud else rng.randf_range(0.009, 0.026)
		var tint := Color("442e20") if mud else Color("776d5c")
		var kick := rng.randf_range(1.2, 2.9) if mud else rng.randf_range(0.5, 1.1)
		var velocity := normal * kick + scatter + back * kick * 0.85
		_throw(point + normal * 0.05 + back * 0.24, velocity, size, tint, kick)


func _stamp(tire: Tire, point: Vector3, frame: Basis, mud: bool) -> void:
	var tint := Color("21160e") if tire.clay > 0 else Color("172021")
	tint.a = (0.14 + tire.clay * 0.72 + tire.wet * 0.5) * rng.randf_range(0.8, 1.0)
	var size := Vector3(0.365, 1, PITCH * 1.08)
	prints.emit(Transform3D(frame.scaled_local(size), point), tint, 18.0 if mud else 6.0)
	if tire.wet > 0.15:
		var offset := frame.x * rng.randf_range(-0.24, 0.24)
		var drop := rng.randf_range(0.025, 0.085)
		drips.emit(Transform3D(frame.scaled_local(Vector3(drop, 1, drop * 1.4)), point + offset), tint, 3.0)


func _creek(tire: Tire, point: Vector3, back: Vector3, outward: Vector3, distance: float, spin: float, speed: float) -> void:
	tire.wet = 1.0
	tire.clay = 0.0
	var strength := clampf(speed / 6.0, 0.0, 1.0)
	var wake := back.slide(Vector3.UP).normalized()
	if wake.is_zero_approx():
		wake = Vector3.BACK
	while tire.spacing <= distance:
		var at := point + wake * (distance - tire.spacing)
		var frame := Basis(Vector3.UP.cross(wake), Vector3.UP, wake)
		var size := Vector3(0.39 + strength * 0.2, 1, 0.36)
		var foam := Color(0.81, 0.92, 0.91, 0.33 + strength * 0.32)
		waves.emit(Transform3D(frame.scaled_local(size), at), foam, 0.86)
		tire.spacing += 0.32
	tire.spacing -= distance + spin
	tire.spacing = maxf(tire.spacing, 0.0)
	tire.scatter += (distance + spin) * (2.0 + strength * 6.0)
	while tire.scatter >= 1.0:
		tire.scatter -= 1.0
		var kick := rng.randf_range(0.6, 1.1) + strength * rng.randf_range(0.4, 1.8)
		var velocity := Vector3.UP * kick + outward * rng.randf_range(0.45, 1.65)
		var size := rng.randf_range(0.011, 0.043)
		_throw(point + outward * 0.14, velocity + wake * strength, size, Color(0.8, 0.94, 1, 0.68), kick)


func _throw(point: Vector3, velocity: Vector3, size: float, tint: Color, kick: float) -> void:
	var shape := Basis.from_scale(Vector3(1, 1.65, 0.8) * size)
	debris.emit(Transform3D(shape, point), tint, kick * 2.0 / 9.8, velocity)
