extends Node3D
## Original procedural parts. Batch rigid pieces by finish, keeping pivots independent.

const FACE := Vector3(PI / 2, 0, 0)
const SIDE := Vector3(0, 0, PI / 2)
const PAINT := "958243"
const TRIM := "242725"
const STEEL := "99978a"
const VINYL := "42443d"
const THREAD := "b09972"
const LIGHT := "f5e2b2"
const ORANGE := "ff6629"
const GLASS := "516666"

var batches := {}
var counts := {}
var grain: Texture2D


func _finish_for(tint: String) -> String:
	match tint:
		PAINT, STEEL, "c7bc98": return "satin"
		LIGHT, ORANGE, "aee9bd": return "lit"
		GLASS: return "glass"
		_: return "grain"


func _material(kind: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.82
	match kind:
		"satin":
			mat.metallic = 0.38
			mat.roughness = 0.36
		"lit":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"glass":
			mat.roughness = 0.18
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.42
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		"grain":
			if not grain:
				var img := Image.create_empty(128, 128, false, Image.FORMAT_L8)
				var rng := RandomNumberGenerator.new()
				rng.seed = 173
				for y in 128:
					for x in 128:
						var shade := rng.randf_range(0.74, 1.0) - 0.06 * ((x + y) % 3)
						img.set_pixel(x, y, Color(shade, shade, shade))
				img.generate_mipmaps()
				grain = ImageTexture.create_from_image(img)
			mat.albedo_texture = grain
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3.ONE * 6.0
			mat.emission_enabled = true
			mat.emission = Color("191b19")
	return mat


func part(shape: PrimitiveMesh, at: Vector3, tint: String, rot := Vector3.ZERO,
		half := Vector3.ZERO, radius := 0.0) -> void:
	var kind := _finish_for(tint)
	if not batches.has(kind):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_material(_material(kind))
		batches[kind] = batch
	var surface: SurfaceTool = batches[kind]
	var arrays := shape.get_mesh_arrays()
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var basis_local := Basis.from_euler(rot)
	var start: int = counts.get(kind, 0)
	counts[kind] = start + positions.size()
	surface.set_color(Color(tint))
	for i in positions.size():
		var p := positions[i]
		var n := normals[i]
		if radius > 0:
			# Project the outer rows of a subdivided box onto a rolled edge.
			var core := half - Vector3.ONE * radius
			# Keep the flat portion planar even on very long, thin parts.
			var inner := core * p.sign()
			for axis in 3:
				if absf(p[axis]) < half[axis] * 0.8:
					p[axis] = inner[axis]
			n = (p - inner).normalized()
			p = inner + n * radius
		surface.set_normal(basis_local * n)
		surface.add_vertex(at + basis_local * p)
	for i in arrays[Mesh.ARRAY_INDEX]:
		surface.add_index(start + i)


func box(at: Vector3, size: Vector3, tint: String, bevel := 0.0, rot := Vector3.ZERO) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	if bevel > 0:
		shape.subdivide_width = 2
		shape.subdivide_depth = 2
		shape.subdivide_height = 2
	part(shape, at, tint, rot, size / 2, minf(bevel, size[size.min_axis_index()] * 0.32))


func cylinder(at: Vector3, r: float, length: float, tint: String, rot := FACE, sides := 32) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = r
	shape.bottom_radius = r
	shape.height = length
	shape.radial_segments = sides
	shape.rings = 0
	part(shape, at, tint, rot)


func ring(at: Vector3, r: float, tube: float, tint: String, rot := FACE, segments := 48) -> void:
	var shape := TorusMesh.new()
	shape.inner_radius = r - tube
	shape.outer_radius = r + tube
	shape.rings = segments
	shape.ring_segments = 12
	part(shape, at, tint, rot)


func flush(parent: Node3D, title: String) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for batch: SurfaceTool in batches.values():
		batch.commit(mesh)
	batches.clear()
	counts.clear()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	parent.add_child(node)
	return node
