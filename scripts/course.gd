extends Node3D

# Illustrative centerline only. M1 supplies the drivable surface and scale.
func point_at(fraction: float) -> Vector3:
	var x := lerpf(-8.0, 8.0, fraction)
	return Vector3(x, 0.4 * cos(x), 2.1 * sin(x * 0.7))


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("c2d584")
	var strip := BoxMesh.new()
	strip.size = Vector3(0.72, 0.10, 0.38)
	strip.material = material
	for i in range(96):
		var marker := MeshInstance3D.new()
		marker.mesh = strip
		add_child(marker)
		marker.position = point_at(i / 96.0)
		marker.look_at(point_at((i + 1) / 96.0))
