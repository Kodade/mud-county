extends MultiMeshInstance3D

# One draw per material. Recycle the oldest slot when a burst fills the batch.
enum Kind { PRINT, DRIP, RIPPLE, DEBRIS }

class Slot:
	var pose: Transform3D
	var color: Color
	var velocity: Vector3
	var age: float
	var lifetime: float

var kind: Kind
var slots: Array[Slot] = []
var cursor := 0
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)


func _init(type: Kind, capacity: int) -> void:
	kind = type
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.62
	var geometry: PrimitiveMesh
	if kind == Kind.DEBRIS:
		var pebble := SphereMesh.new()
		pebble.radial_segments = 6
		pebble.rings = 3
		geometry = pebble
	else:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		geometry = plane
		material.albedo_texture = _mask()
		material.render_priority = 2
		if kind == Kind.RIPPLE:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	geometry.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = geometry
	multimesh.instance_count = capacity
	for i in capacity:
		slots.append(Slot.new())
	clear()


func clear() -> void:
	cursor = 0
	multimesh.visible_instance_count = 0
	for slot in slots:
		slot.lifetime = 0.0


func emit(pose: Transform3D, color: Color, lifetime: float, velocity := Vector3.ZERO) -> void:
	var slot := slots[cursor]
	slot.pose = pose
	slot.color = color
	slot.velocity = velocity
	slot.age = 0.0
	slot.lifetime = lifetime
	multimesh.set_instance_transform(cursor, pose)
	multimesh.set_instance_color(cursor, color)
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, cursor + 1)
	cursor = (cursor + 1) % slots.size()


func advance(delta: float) -> void:
	var active := false
	for i in multimesh.visible_instance_count:
		var slot := slots[i]
		if slot.lifetime <= 0.0:
			continue
		slot.age += delta
		var t := slot.age / slot.lifetime
		if t >= 1.0:
			slot.lifetime = 0.0
			multimesh.set_instance_transform(i, HIDDEN)
			continue
		active = true
		var pose := slot.pose
		if kind == Kind.DEBRIS:
			pose.origin += (slot.velocity + Vector3.DOWN * 4.9 * slot.age) * slot.age
			pose.basis = pose.basis.rotated(Vector3.RIGHT, slot.age * 12.0)
		elif kind == Kind.RIPPLE:
			pose.basis = pose.basis.scaled(Vector3.ONE * (1.0 + 2.4 * t))
		elif t < 0.72:
			continue
		var tint := slot.color
		tint.a *= 1.0 - smoothstep(0.0 if kind == Kind.RIPPLE else 0.72, 1.0, t)
		multimesh.set_instance_color(i, tint)
		if kind == Kind.DEBRIS or kind == Kind.RIPPLE:
			multimesh.set_instance_transform(i, pose)
	if not active:
		clear()


# Original soft-edged twin wave crests and staggered shoulder/center tread blocks.
func _mask() -> ImageTexture:
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 734
	for row in 128:
		for col in 128:
			var x := (col - 63.5) / 64.0
			var y := (row - 63.5) / 64.0
			var alpha: float
			if kind == Kind.DRIP:
				alpha = 1.0 - smoothstep(0.5, 0.95, Vector2(x, y).length())
			elif kind == Kind.RIPPLE:
				var angle := atan2(y, x)
				var r := Vector2(x, y).length() + 0.023 * sin(7 * angle + x * 6)
				var crest := 1.0 - smoothstep(0.01, 0.09, absf(r - 0.87))
				var echo := 1.0 - smoothstep(0.0, 0.12, absf(r - 0.59))
				alpha = (crest + echo * 0.42) * (0.64 + 0.36 * sin(angle * 5 + r * 8))
			else:
				var u := absf(x)
				var shoulder := u > 0.51
				var phase := y + (0.21 if x > 0 else 0.0)
				phase += -0.33 * u if shoulder else 0.56 * u
				var lug := absf(fposmod(phase + 0.5, 1.0) - 0.5)
				var groove := minf(absf(u - 0.51), u)
				alpha = 0.23 + 0.77 * smoothstep(0.025, 0.09, groove) * (1.0 - smoothstep(0.29, 0.38, lug))
				alpha *= 1.0 - smoothstep(0.84, 0.98, u + 0.07 * sin(phase * 6))
				alpha *= 1.0 - smoothstep(0.87, 1.0, absf(y))
			image.set_pixel(col, row, Color(1, 1, 1, alpha * rng.randf_range(0.62, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
