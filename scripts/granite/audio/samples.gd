extends RefCounted

# Original Mud County synthesis, distributed under the project MIT license.
# Bake once at startup. No audio callbacks, external samples or file cache.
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
	var paths := [1.0, 0.72, 0.94, 0.83, 0.68, 1.04]
	var air := 0.0
	var pressure := 0.0
	var last := -1
	for i in samples.size():
		var t := float(i) / RATE
		var phase := 75 * t + 0.035 * sin(11 * t) + 0.014 * sin(31 * t)
		var firing := floori(phase)
		if firing != last:
			pressure = paths[firing % 6] * rng.randf_range(0.89, 1.11)
			last = firing
		var age := (phase - firing) / 75
		air = lerpf(air, rng.randf_range(-1, 1), 0.31)
		var ring := sin(TAU * age * (270 if intake else 112))
		ring += 0.38 * sin(TAU * age * (495 if intake else 217))
		ring += air * (1.2 if intake else 0.23)
		var envelope := sin(PI * age * 75) * exp(-age * (325 if intake else 190))
		samples[i] = pressure * envelope * ring
		samples[i] += (0.05 if intake else 0.19) * sin(TAU * phase)
		samples[i] += 0.04 * sin(PI * phase)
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
		bed: float, splash := false) -> AudioStreamWAV:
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
			gain *= (1 - exp(-90 * t)) * exp(-6 * t)
		samples[i] = (fast - slow) * gain
	return _wave(samples, not splash)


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
