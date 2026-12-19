extends Node3D

const STEPS := 16
const RADIUS := 0.035
var rope := ImmediateMesh.new()


func _ready() -> void:
	var line := MeshInstance3D.new()
	line.mesh = rope
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	line.material_override = material
	add_child(line)
	visible = false


func update_line(recovery) -> void:
	visible = recovery.attached
	if not visible:
		return
	var start := to_local(recovery.fairlead())
	var end := to_local(recovery.hook_point())
	var span := end - start
	var slack := maxf(0, recovery.cable_length - span.length())
	var sag := minf(0.55, sqrt(slack * span.length() * 0.375)) if recovery.status == "Slack" else 0.0
	var side := span.cross(Vector3.UP).normalized()
	if side.is_zero_approx():
		side = Vector3.RIGHT
	# A dark underside keeps the bright rope readable over sand.
	rope.clear_surfaces()
	var up := side.cross(span).normalized()
	var edges := [side, up, -side, -up, side]
	for face in 4:
		rope.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		rope.surface_set_color(Color("ffca65") if face < 2 else Color("56391d"))
		for i in STEPS + 1:
			var t := float(i) / STEPS
			var center := start.lerp(end, t) + Vector3.DOWN * (4 * sag * t * (1 - t))
			rope.surface_add_vertex(center + edges[face] * RADIUS)
			rope.surface_add_vertex(center + edges[face + 1] * RADIUS)
		rope.surface_end()
