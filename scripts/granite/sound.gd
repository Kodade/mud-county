extends Node3D

const Samples := preload("res://scripts/granite/audio/samples.gd")
const ROCK := 0
const MUD := 1
const WATER := 2

var exhaust: AudioStreamPlayer3D
var intake: AudioStreamPlayer3D
var gears: AudioStreamPlayer3D
var breeze: AudioStreamPlayer3D
var needles: AudioStreamPlayer3D
var creek: AudioStreamPlayer3D
var tires: Array[AudioStreamPlayer3D] = []
var splashes: Array[AudioStreamPlayer3D] = []
var bumps: Array[AudioStreamPlayer3D] = []
const TIRE_GAIN := [0.21, 0.265, 0.18]
var contacts: Array = []
var wet := [false, false]
var cooldown := [0.0, 0.0]
var travel := PackedFloat32Array()
var angles := PackedFloat32Array()
var rolling := [0.0, 0.0, 0.0, 0.0]
var elapsed := 0.0
var clock := 0.0
var rpm := 760.0
var load_factor := 0.0
var previous_range := ""
var previous_velocity := Vector3.ZERO
var previous_position := Vector3.ZERO
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	var bank := Samples.new()
	exhaust = _voice(bank.motor(false), Vector3(0.34, -0.4, 2.1))
	intake = _voice(bank.motor(true), Vector3(-0.25, 0, -1.5))
	gears = _voice(bank.gears(), Vector3(0, -0.3, 0))
	breeze = _voice(bank.texture(4.7, 0.012, 0.073, 1, 0.4, 0.9), Vector3(-6, 4, 1))
	needles = _voice(bank.texture(3.6, 0.13, 0.55, 3, 0.18, 0.56), Vector3(7, 3, -4))
	creek = _voice(bank.texture(4.1, 0.031, 0.32, 30, 0.05, 0.95, Samples.TextureKind.CREEK), Vector3.ZERO)
	creek.top_level = true
	creek.global_position = Vector3(3, 0, -26)
	var surfaces := [
		bank.texture(2.8, 0.009, 0.117, 67, 0.012, 0.37),
		bank.texture(3.2, 0.004, 0.038, 19, 0.046, 0.29, Samples.TextureKind.MUD),
		bank.texture(2.6, 0.019, 0.27, 51, 0.024, 0.47),
	]
	var splash := bank.texture(1.35, 0.045, 0.45, 74, 0.021, 0.64, Samples.TextureKind.SPLASH)
	var bump := bank.bump()
	for axle in 2:
		var center := Vector3(0, -0.46, -1.44 if axle == 0 else 1.44)
		splashes.append(_voice(splash, center))
		bumps.append(_voice(bump, center))
	for i in 4:
		for surface in surfaces:
			tires.append(_voice(surface, Vector3.ZERO, 0.51 * i))


func _voice(sample: AudioStreamWAV, offset: Vector3, seek := 0.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = sample
	player.position = offset
	# Both camera distances are mixed explicitly, including the creek approach.
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	player.panning_strength = 1.35
	player.volume_linear = 0
	add_child(player)
	if sample.loop_mode != AudioStreamWAV.LOOP_DISABLED:
		player.play(seek)
	return player


func _mix(player: AudioStreamPlayer3D, gain: float, delta: float, pitch := 1.0) -> void:
	player.volume_linear = lerpf(player.volume_linear, gain, 1 - exp(-18 * delta))
	player.pitch_scale = pitch


func _hit(player: AudioStreamPlayer3D, gain: float) -> void:
	player.pitch_scale = rng.randf_range(0.83, 1.13)
	player.volume_linear = gain
	player.play()


func _exit_tree() -> void:
	for player in get_children():
		player.stop()


func reset() -> void:
	angles.clear()
	wet.fill(false)
	cooldown.fill(0.0)
	previous_range = ""
	load_factor = 0.0
	rpm = 760.0
	for player in bumps + splashes:
		player.stop()
	for player in get_children():
		player.volume_linear = 0.0


func update_sound(truck, throttle: float, delta: float, in_cab: bool) -> void:
	if delta <= 0:
		return
	clock += delta
	var speed := absf(truck.speed_mps)
	if previous_position.distance_to(truck.global_position) > 3:
		reset()
	var starting := angles.is_empty()
	if starting:
		angles = PackedFloat32Array(truck.wheel_angles)
		travel.resize(4)
		rolling.fill(speed)
		previous_velocity = truck.linear_velocity
		rpm = 760
		elapsed = 0
	previous_position = truck.global_position
	# Average across physics ticks even when the renderer runs faster.
	elapsed += delta
	if elapsed >= 0.06:
		for i in 4:
			var distance: float = absf(truck.wheel_angles[i] - angles[i]) * truck.RADIUS
			rolling[i] = minf(16, distance / elapsed)
			angles[i] = truck.wheel_angles[i]
		elapsed = 0
	_motor(truck, throttle, speed, delta, in_cab)
	_contacts(truck, speed, delta, in_cab, starting)
	var outside := 0.64 if in_cab else 1.0
	var gust := 0.72 + 0.19 * sin(clock * 0.58) + 0.09 * sin(clock * 1.43)
	_mix(breeze, outside * (0.095 * gust + speed * 0.005), delta)
	_mix(needles, outside * 0.051 * gust, delta, 0.91 + 0.1 * gust)
	var distance_sq := global_position.distance_squared_to(creek.global_position)
	_mix(creek, outside * 0.285 / (1 + distance_sq / 159), delta)


func _motor(truck, throttle: float, speed: float, delta: float, cab: bool) -> void:
	if truck.fuel <= 0:
		rpm = 0
		load_factor = 0
		for player in [exhaust, intake, gears]:
			player.volume_linear = 0
		return
	var low: bool = truck.range_name == "4L"
	var shaft: float = (rolling[2] + rolling[3]) * 0.5
	if truck.range_name != "2H":
		shaft = (shaft * 2 + rolling[0] + rolling[1]) * 0.25
	# Between physics ticks the apparent angular velocity can jump by a
	# whole tick. Trust the chassis when the tires have traction.
	shaft = lerpf(speed, shaft, minf(1, truck.slip * 6))
	var pedal := clampf(absf(throttle), 0, 1)
	# Match the torque taper in truck._drive_axle. The same pedal position
	# works harder climbing than it does rolling down into the ford.
	var top := (4.5 if low else 10.0) * (0.55 if throttle < 0 else 1.0)
	var torque := clampf((top - speed) / (top * 0.4), 0, 1)
	var grade := clampf(truck.linear_velocity.y / maxf(speed, 1), -0.3, 0.3)
	var effort := clampf(0.38 + 0.62 * torque + grade, 0.22, 1)
	var demand: float = pedal * effort * (1 - 0.45 * truck.slip)
	load_factor = lerpf(load_factor, demand, 1 - exp(-9 * delta))
	var target := 760 + shaft * (290 if low else 142) + 260 * pedal
	target += 21 * sin(clock * 4.3) + 12 * sin(clock * 7.1) - 155 * grade
	if previous_range != truck.range_name:
		if previous_range != "":
			_hit(bumps[1], 0.12)
		previous_range = truck.range_name
		load_factor = 0
	rpm = lerpf(rpm, minf(4200, target), 1 - exp(-delta * (6 if target > rpm else 3)))
	var coast := (1 - load_factor) * clampf(speed / 4, 0, 1)
	var pitch := rpm / 1500
	var rumble := 0.105 + 0.127 * load_factor + 0.036 * coast
	_mix(exhaust, rumble * (0.78 if cab else 1.0), delta, pitch)
	_mix(intake, (0.029 + 0.134 * load_factor) * (0.8 if cab else 1.0), delta, pitch)
	var whine := (0.004 + 0.009 * coast) * (1.0 if cab else 0.53)
	_mix(gears, whine * minf(1, shaft / 2), delta, 0.35 + shaft * (0.26 if low else 0.13))


func _contacts(truck, speed: float, delta: float, cab: bool, starting: bool) -> void:
	var outside := 0.79 if cab else 1.0
	var shock := previous_velocity.distance_to(truck.linear_velocity)
	previous_velocity = truck.linear_velocity
	for axle in 2:
		var submerged := false
		var grounded := false
		var impact := maxf(0, shock - 1.4) if axle == 0 else 0.0
		for i in range(2 * axle, 2 * axle + 2):
			var local: Vector3 = truck.wheel_centers[i]
			var surface := -1
			var depth := 0.0
			if not contacts.is_empty() and not contacts[i].surface.is_empty():
				grounded = true
				depth = contacts[i].depth
				surface = MUD if contacts[i].surface == "mud" else ROCK
				if depth > 0:
					surface = WATER
					submerged = true
				impact = maxf(impact, (local.y - travel[i]) / maxf(delta, 0.016) - 0.82)
			travel[i] = local.y
			var spin := minf(truck.slip * 10, maxf(0, rolling[i] - speed))
			var motion := clampf(speed / 7 + spin / 4, 0, 1)
			var pressure := clampf(1 + (local.y + 0.49) * 3, 0.35, 1.25)
			for kind in 3:
				var voice := tires[i * 3 + kind]
				voice.position = local
				var gain: float = TIRE_GAIN[kind] if surface == kind else 0.0
				if kind == WATER:
					gain *= 0.32 + 0.68 * smoothstep(0.0, 0.32, depth)
				_mix(voice, gain * outside * sqrt(motion) * pressure, delta, 0.64 + 0.6 * motion + i * 0.017)
		if not grounded:
			submerged = wet[axle]
		if submerged != wet[axle] and not starting and speed > 0.2:
			var spray := 0.235 if submerged else 0.112
			_hit(splashes[axle], spray * outside * minf(1, speed / 4))
			splashes[axle].pitch_scale = rng.randf_range(0.93, 1.06) if axle == 0 else rng.randf_range(0.72, 0.84)
		wet[axle] = submerged
		cooldown[axle] -= delta
		if not starting and impact > 0 and cooldown[axle] <= 0:
			_hit(bumps[axle], minf(0.075 if submerged else 0.135, 0.026 + impact * 0.05))
			cooldown[axle] = rng.randf_range(0.19, 0.32)
