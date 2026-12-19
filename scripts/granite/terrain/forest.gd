extends RefCounted

var _rng: RandomNumberGenerator


func plant(trail: Node3D, rng: RandomNumberGenerator) -> void:
	_rng = rng
	var pine := StandardMaterial3D.new()
	pine.vertex_color_use_as_albedo = true
	pine.cull_mode = BaseMaterial3D.CULL_DISABLED
	pine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pine.alpha_scissor_threshold = 0.46
	pine.albedo_texture = _spray()
	var bark := ShaderMaterial.new()
	bark.shader = preload("bark.gdshader")
	bark.set_shader_parameter("grain", trail._stone.get_shader_parameter("grain"))
	var grass := StandardMaterial3D.new()
	grass.vertex_color_use_as_albedo = true
	grass.metallic_specular = 0.0
	grass.albedo_color = Color("c4c5af")
	grass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for variant in 6:
		var tree := _pine(bark, pine, variant >= 4)
		var batch := _batch(trail, tree, 48)
		for i in 44:
			var x := rng.randf_range(4.2, 14.0) if variant < 4 else rng.randf_range(14, 34)
			x *= -1 if i % 2 else 1
			var z := rng.randf_range(-94, 14)
			if absf(z + 26) < 5:
				z -= 11
			if z < -76 and absf(x) < 11:
				x *= 2.4
			var at := Vector3(x, trail.height_at(x,z) - 0.55, z)
			var scale := rng.randf_range(0.43,1.33)
			var pose := Basis.from_euler(Vector3(rng.randf_range(-0.06,0.06), i, 0))
			batch.set_instance_transform(i, Transform3D(pose.scaled_local(Vector3.ONE * scale), at))
			if absf(x) < 15:
				var trunk := CylinderShape3D.new()
				trunk.radius = scale * 0.27
				trunk.height = 8
				trail._shape(trail._solid, trunk, Transform3D(pose, at + pose.y * 4))
		for i in 4:
			var x := variant * 5.3 - 13 + sin(i * 4 + variant) * 2.5
			var z := 19 + i * 3.4 + cos(variant * 2.4)
			var at := Vector3(x, trail.height_at(x, z) - 0.65, z)
			var pose := Basis(Vector3.UP, x).scaled(Vector3.ONE * (0.83 + sin(z) * 0.24))
			batch.set_instance_transform(44 + i, Transform3D(pose, at))
	for kind in 3:
		var bush := _understory(pine, grass, kind)
		var batch := _batch(trail, bush, 1050 if kind else 149)
		for i in batch.instance_count:
			var x := rng.randf_range(2.1, 9 if kind != 2 else 4)
			x *= -1 if i % 2 else 1
			var z := rng.randf_range(-92, 10)
			if absf(z + 26) < 4:
				z += 9
			var at := Vector3(x, trail.height_at(x,z) - 0.024, z)
			var size := rng.randf_range(0.42,1.32)
			batch.set_instance_transform(i, Transform3D(Basis(Vector3.UP,i).scaled(Vector3.ONE * size), at))


func _batch(parent: Node3D, mesh: Mesh, count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.mesh = mesh
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	parent.add_child(node)
	return batch


# Draw a single feathery bough with sunlit tips. UV.x follows the limb.
func _spray() -> Texture2D:
	var image := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	for x in 506:
		for y in range(-4,5):
			if abs(y) < 5.0 - x * 0.008:
				image.set_pixel(x,128+y,Color("806146"))
	for i in 90:
		var root := Vector2(_rng.randf_range(4,460),128)
		var reach := (1.0 - root.x / 540) * _rng.randf_range(0.45,1)
		var arm := Vector2(134, 116 if i % 2 else -116) * reach
		for j in 100:
			var base := root + arm * (j * 0.01)
			var tint := Color("526345").lerp(Color("dae09b"), _rng.randf_range(0,0.54) + j * 0.004)
			var needle := arm.normalized().rotated(_rng.randf_range(-1.1,1.1))
			for k in _rng.randi_range(6,23):
				var p := Vector2i(base + needle * k)
				if i % 3 != 0 and p.x > 0 and p.x < 510 and p.y > 0 and p.y < 254:
					image.set_pixelv(p,tint)
					image.set_pixelv(p + Vector2i.ONE,tint)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	st.set_color(color)
	st.set_normal((c-a).cross(b-a).normalized())
	for i in [0,1,2,0,2,3]:
		st.set_uv([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN][i])
		st.add_vertex([a,b,c,d][i])


func _pine(bark: Material, pine: Material, distant: bool) -> ArrayMesh:
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	trunk.set_material(bark)
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i+1) * TAU / 16)
		var tint := Color("694833").lerp(Color("896347"), _rng.randf())
		_quad(trunk,a*0.34,b*0.34,b*0.05+Vector3.UP*18,a*0.05+Vector3.UP*18,tint)
	var tree := trunk.commit()
	var limbs := SurfaceTool.new()
	limbs.begin(Mesh.PRIMITIVE_TRIANGLES)
	limbs.set_material(pine)
	var count := 54 if distant else 136
	var low := _rng.randf_range(3,7.5)
	for i in count:
		var t := float(i) / count
		var root := Vector3.UP * lerpf(low,18.2,t)
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + _rng.randf_range(-0.5,0.5))
		var reach := (0.54 + 2.62 * pow(1-t,0.68)) * _rng.randf_range(0.58,1.16)
		var tip := root + axis * reach + Vector3.UP * (_rng.randf_range(-0.97,0.02) + t)
		var tint := Color("435945").lerp(Color("96aa6f"), t * 0.53 + _rng.randf_range(0,0.43))
		var twist := 0.62 * sin(i * 4.1 + low)
		for roll in [twist - 0.42,twist + 0.68]:
			var spread := axis.cross(Vector3.UP).rotated(axis, roll) * reach * (0.43 if distant else 0.26 + 0.09 * cos(i * 3.7))
			_quad(limbs,root-spread,tip-spread,tip+spread,root+spread,tint)
	return limbs.commit(tree)


func _understory(pine: Material, grass: Material, kind: int) -> ArrayMesh:
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_material(pine if kind == 0 else grass)
	for i in 19:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var start := axis * _rng.randf_range(0,0.18)
		var tip := start + axis * _rng.randf_range(0.14,0.63) + Vector3.UP * _rng.randf_range(0.26,0.97)
		var width := 0.094
		var tint := Color("637438").lerp(Color("bec074"), _rng.randf())
		if kind == 0:
			start.y = 0.03
			tip.y *= 0.52
			tint = Color("4b643d").lerp(Color("a49b5b"), absf(sin(i)))
		elif kind == 1:
			tip = start.lerp(tip,0.45)
			width = 0.014
		elif kind == 2:
			start.y = 0.034
			tip = start + axis * 0.14
			width = 0.004
			tint = Color("966237")
		var side := axis.cross(Vector3.UP) * width
		var end := side * (0.61 if kind == 0 else 0.08)
		_quad(leaves,start-side,tip-end,tip+end,start+side,tint)
	return leaves.commit()
