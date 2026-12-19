extends Node3D

signal sampled(delta: float)

const Batch := preload("res://scripts/granite/contact/batch.gd")
const PITCH := 0.26

class Tire:
	var angle := 0.0
	var point := Vector3.ZERO
	var surface := ""
	var spacing := 0.0
	var scatter := 0.0
	var depth := 0.0
	var wet := 0.0
	var clay := 0.0

var vehicle
var prints := Batch.new(Batch.Kind.PRINT, 320)
var drips := Batch.new(Batch.Kind.DRIP, 256)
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


func _physics_process(delta: float) -> void:
	if vehicle:
		update_effects(vehicle, delta)
		sampled.emit(delta)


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
	tire.depth = 0.0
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
	if surface == "water":
		tire.depth = maxf(0.0, level - point.y)
		if tire.depth == 0.0:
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
	var entered := tire.surface != surface
	if entered:
		tire.surface = surface
		tire.spacing = 0.0
		tire.scatter = 0.0
		# Start at the new patch, never project the old material across the seam.
		distance = 0.0
	var speed := absf(truck.speed_mps)
	if speed < 0.08 and absf(spin) < delta * 0.12:
		return
	if not entered and maxf(distance, absf(spin)) < 0.0004:
		return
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
		var force := clampf(speed / 3.0, 0.0, 1.0)
		tire.scatter += distance * 4.5 * force + absf(spin) * 7.0
		if entered:
			tire.scatter += 9.0 * force
	elif speed > 1.2:
		tire.scatter += distance * 0.46
	while tire.scatter >= 1.0:
		tire.scatter -= 1.0
		var scatter := outward * rng.randf_range(0.45, 1.65)
		var size := rng.randf_range(0.025, 0.092) if mud else rng.randf_range(0.009, 0.026)
		var tint := Color("442e20") if mud else Color("776d5c")
		var kick := rng.randf_range(1.35, 3.5) if mud else rng.randf_range(0.5, 1.1)
		var velocity := normal * kick + scatter + back * kick * rng.randf_range(0.6, 1.3)
		_throw(point + normal * 0.05 + back * 0.24, velocity, size, tint, kick)


func _stamp(tire: Tire, point: Vector3, frame: Basis, mud: bool) -> void:
	var tint := Color("21160e") if tire.clay > 0 else Color("172021")
	tint.a = (0.14 + tire.clay * 0.72 + tire.wet * 0.5) * rng.randf_range(0.8, 1.0)
	if mud:
		# Compressed earth under the tread, with a ragged wet shoulder.
		var width := rng.randf_range(0.43, 0.54)
		var base := frame.scaled_local(Vector3(width, 1, PITCH * 2.1))
		drips.emit(Transform3D(base, point), Color(0.036, 0.019, 0.01, 0.85), 14.0)
		tint = Color("100904")
	var size := Vector3(0.39, 1, PITCH * 1.08)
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
		var bank := outward.slide(Vector3.UP).normalized()
		at += bank * rng.randf_range(-0.13, 0.19)
		var axis := (wake + bank * rng.randf_range(-0.32, 0.85)).normalized()
		var frame := Basis(Vector3.UP.cross(axis), Vector3.UP, axis)
		var size := Vector3(rng.randf_range(0.32, 0.63), 1, rng.randf_range(0.58, 1.14))
		var foam := Color(0.70, 0.85, 0.81, rng.randf_range(0.13, 0.32) * (0.55 + strength))
		var drift := bank * rng.randf_range(0.2, 0.9) + Vector3.RIGHT * 0.24
		waves.emit(Transform3D(frame.scaled_local(size), at), foam, rng.randf_range(0.62, 1.18), drift)
		tire.spacing += rng.randf_range(0.17, 0.39)
	tire.spacing -= distance + spin
	tire.spacing = maxf(tire.spacing, 0.0)
	tire.scatter += (distance + spin) * (4.0 + strength * 14.0)
	while tire.scatter >= 1.0:
		tire.scatter -= 1.0
		var kick := rng.randf_range(0.6, 1.1) + strength * rng.randf_range(0.4, 1.8)
		var velocity := Vector3.UP * kick + outward * rng.randf_range(0.65, 2.2)
		var size := rng.randf_range(0.013, 0.052)
		_throw(point + outward * 0.14, velocity + wake * rng.randf_range(-0.45, 1.7), size, Color(0.8, 0.94, 1, 0.68), kick)


func _throw(point: Vector3, velocity: Vector3, size: float, tint: Color, kick: float) -> void:
	var shape := Basis.from_scale(Vector3(1, 1.65, 0.8) * size)
	debris.emit(Transform3D(shape, point), tint, kick * 2.0 / 9.8, velocity)
