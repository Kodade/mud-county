extends RefCounted

# Original Mud County synthesis, distributed under the project MIT license.
# Bake once at startup. No audio callbacks, external samples or file cache.
enum TextureKind { DRY, CREEK, MUD, SPLASH }
const RATE := 22050
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 49368


func _wave(samples: PackedFloat32Array, loop := true) -> AudioStreamWAV:
	# Fold the extra tail over the start for a continuous loop, including noise.
	var overlap := int(RATE * 0.05) if loop else 0
	var count := samples.size() - overlap
	for i in overlap:
		samples[i] = lerpf(samples[count + i], samples[i], float(i) / overlap)
	var mean := 0.0
	if loop:
		for i in count:
			mean += samples[i]
		mean /= count
	var peak := 0.001
	for i in count:
		samples[i] -= mean
		peak = maxf(peak, absf(samples[i]))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	for i in count:
		pcm.encode_s16(2 * i, roundi(samples[i] * 30000 / peak))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = pcm
	if loop:
		wave.loop_end = count
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return wave


func motor(intake: bool) -> AudioStreamWAV:
	# Four-stroke six at 1500 rpm. Uneven exhaust paths and combustion
	# pressure vary each pulse. The intake has a shorter, brighter resonance.
	var samples := PackedFloat32Array()
	samples.resize(roundi(RATE * 2.45))
	var paths := [1.0, 0.74, 0.86, 1.07, 0.67, 0.92]
	var air := 0.0
	var body := 0.0
	var pressure := 0.0
	var last := -1
	var phase := 0.0
	var resonance := 0.0
	for i in samples.size():
		var t := float(i) / RATE
		phase += (75 + 0.47 * sin(11 * t) + 0.36 * sin(31 * t)) / RATE
		var firing := floori(phase)
		if firing != last:
			pressure = paths[firing % 6] * rng.randf_range(0.71, 1.29)
			resonance = rng.randf_range(0.91, 1.09) * (188 if intake else 95)
			last = firing
		var age := (phase - firing) / 75
		air = lerpf(air, rng.randf_range(-1, 1), 0.18 if intake else 0.085)
		body = lerpf(body, air, 0.046)
		var ring := sin(TAU * age * resonance)
		ring += 0.32 * sin(TAU * age * resonance * 1.76)
		var pulse := sin(PI * age * 75) * exp(-age * (300 if intake else 175))
		var breath := (air - body) * (2.8 if intake else 0.9)
		samples[i] = pressure * pulse * (ring + breath)
		samples[i] += body * 0.65 + breath * 0.12
		if not intake:
			samples[i] += 0.085 * sin(PI * phase) + 0.045 * sin(TAU * phase)
	return _wave(samples)


func gears() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(roundi(RATE * 1.05))
	for i in samples.size():
		var t := TAU * i / RATE
		var mesh := 362 * t + 0.58 * sin(13 * t)
		samples[i] = (sin(mesh) + 0.26 * sin(2 * mesh)) * (0.76 + 0.24 * sin(17 * t))
	return _wave(samples)


# Two low passes with different time constants form a broad noise band.
# Random bursts stand in for loose stones, tread suction and water droplets.
func texture(seconds: float, low: float, high: float, bursts: float, decay: float,
		bed: float, kind := TextureKind.DRY) -> AudioStreamWAV:
	var splash := kind == TextureKind.SPLASH
	var samples := PackedFloat32Array()
	samples.resize(roundi(RATE * (seconds if splash else seconds + 0.05)))
	var slow := 0.0
	var fast := 0.0
	var pulse := 0.0
	var fall := exp(-1.0 / (RATE * decay))
	for i in samples.size():
		var noise := rng.randf_range(-1, 1)
		fast = lerpf(fast, noise, high)
		slow = lerpf(slow, noise, low)
		pulse *= fall
		if rng.randf() < bursts / RATE:
			pulse += rng.randf_range(0.2, 1)
		var t := float(i) / RATE
		var gain := bed + pulse
		if splash:
			gain *= (1 - exp(-17 * t)) * exp(-3.8 * t)
		samples[i] = (fast - slow) * gain
	if kind == TextureKind.MUD or kind == TextureKind.CREEK:
		_bubbles(samples, kind == TextureKind.MUD)
	return _wave(samples, not splash)


# Layer short swept resonances over filtered flow. Larger trapped air
# pockets release more slowly under the tread than at the creek surface.
func _bubbles(samples: PackedFloat32Array, mud: bool) -> void:
	var count := roundi(samples.size() * (9.0 if mud else 54.0) / RATE)
	for drop in count:
		var start := rng.randi_range(0, samples.size() - 1)
		var hz := rng.randf_range(95, 360) if mud else rng.randf_range(480, 2180)
		var length := rng.randf_range(0.026, 0.069) if mud else rng.randf_range(0.012, 0.048)
		var gain := rng.randf_range(0.12, 0.36) if mud else rng.randf_range(0.18, 0.79)
		for i in mini(roundi(length * RATE), samples.size() - start):
			var t := float(i) / RATE
			var u := t / length
			var phase := hz * t * (1 + u * 0.38)
			samples[start + i] += gain * sin(TAU * phase) * sin(PI * u) * exp(-3 * u)


func bump() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(roundi(RATE * 0.48))
	for i in samples.size():
		var t := float(i) / RATE
		var body := sin(TAU * (62 + 31 * exp(-40 * t)) * t) * exp(-17 * t)
		var spring := sin(TAU * 171 * t) * exp(-24 * t)
		var rattle := rng.randf_range(-1, 1) * exp(-95 * absf(t - 0.046))
		samples[i] = body + 0.37 * spring + 0.24 * rattle
	return _wave(samples, false)
