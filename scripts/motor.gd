extends Node

const RATE := 16000
var engine: AudioStreamPlayer
var sand: AudioStreamPlayer
var mud: AudioStreamPlayer
var winch: AudioStreamPlayer


func _ready() -> void:
	# Bake seamless one-second loops once, keeping audio offline.
	var rumble := PackedByteArray()
	var hiss := PackedByteArray()
	var slap := PackedByteArray()
	var whine := PackedByteArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 65
	var filtered := 0.0
	for i in RATE:
		var t := TAU * i / RATE
		var pulse := 48 * t + 0.25 * sin(12 * t)
		var noise := rng.randf_range(-1, 1)
		filtered = lerpf(filtered, noise, 0.12)
		rumble.append(int(60 * sin(pulse) + 32 * sin(2 * pulse) + 18 * sin(3 * pulse) + 12 * filtered))
		hiss.append(int(52 * noise))
		slap.append(int(110 * filtered * pow(0.5 + 0.5 * cos(7 * t), 3)))
		whine.append(int(55 * sin(210 * t + 0.4 * sin(14 * t)) + 24 * sin(420 * t) + 12 * sin(840 * t)))
	engine = _loop(rumble)
	sand = _loop(hiss)
	mud = _loop(slap)
	winch = _loop(whine)
	winch.volume_linear = 0.0


func _loop(data: PackedByteArray) -> AudioStreamPlayer:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = RATE
	wav.data = data
	var voice := AudioStreamPlayer.new()
	voice.stream = wav
	voice.volume_db = -60
	add_child(voice)
	if DisplayServer.get_name() != "headless":
		voice.play()
	return voice


func update_sound(truck: RigidBody3D, throttle: float, wet: bool) -> void:
	var speed := absf(truck.speed_mps)
	var tread := minf(1, speed / 8 + truck.slip)
	engine.pitch_scale = 0.9 + speed * 0.12 + absf(throttle) * 0.32 + truck.slip * 1.6
	engine.volume_linear = 0.16 + absf(throttle) * 0.16
	sand.volume_linear = 0.0 if wet else tread * 0.18
	mud.volume_linear = tread if wet else 0.0
	mud.pitch_scale = 0.6 + tread


func update_winch(recovery, reel: float) -> void:
	winch.pitch_scale = 1.35 - 0.55 * recovery.tension
	winch.volume_linear = absf(reel) * (0.18 + 0.12 * recovery.tension) if recovery.attached else 0.0
