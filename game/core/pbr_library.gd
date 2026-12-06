class_name PBRLibrary
extends RefCounted
## Shared offline materials and metre-space UVs. Physics/collision stay separate.

static var _materials: Dictionary = {}
static var _models: Dictionary = {}

static func clear_cache() -> void:
	_materials.clear()
	_models.clear()

static func material(role: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key: String = role + tint.to_html()
	if _materials.has(key):
		return _materials[key]
	var path: String = "res://assets/materials/%s.tres" % role
	if not ResourceLoader.exists(path):
		return null
	var result: StandardMaterial3D = load(path) as StandardMaterial3D
	if tint != Color.WHITE:
		result = result.duplicate() as StandardMaterial3D
		result.albedo_color = tint
	_materials[key] = result
	return result

static func model(role: String) -> PackedScene:
	if _models.has(role):
		return _models[role]
	var path: String = "res://assets/models/%s.glb" % role
	if not ResourceLoader.exists(path):
		return null
	var result: PackedScene = load(path) as PackedScene
	_models[role] = result
	return result

static func metric_box(size: Vector3, origin: Vector3) -> ArrayMesh:
	var primitive := BoxMesh.new()
	primitive.size = size
	var arrays: Array = primitive.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv := PackedVector2Array()
	uv.resize(vertices.size())
	for index: int in range(vertices.size()):
		var point: Vector3 = vertices[index] + origin
		var normal: Vector3 = normals[index]
		if absf(normal.y) > 0.5:
			uv[index] = Vector2(point.x, point.z)
		elif absf(normal.x) > 0.5:
			uv[index] = Vector2(point.z, -point.y)
		else:
			uv[index] = Vector2(point.x, -point.y)
	arrays[Mesh.ARRAY_TEX_UV] = uv
	return _with_tangents(arrays)

static func metric_cylinder(primitive: CylinderMesh) -> ArrayMesh:
	var arrays: Array = primitive.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for index: int in range(vertices.size()):
		if absf(normals[index].y) > 0.95:
			uv[index] = Vector2(vertices[index].x, vertices[index].z)
		else:
			uv[index] *= Vector2(TAU * primitive.bottom_radius, primitive.height)
	arrays[Mesh.ARRAY_TEX_UV] = uv
	return _with_tangents(arrays)

static func _with_tangents(arrays: Array) -> ArrayMesh:
	# Recompute after UV replacement, otherwise tangent-space normals face the
	# wrong direction on some walls. No per-frame mesh work is needed.
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := SurfaceTool.new()
	surface.create_from(mesh, 0)
	surface.generate_tangents()
	return surface.commit()

static func roof_mesh(width: float, depth: float, rise: float) -> ArrayMesh:
	var half: float = width * 0.5
	var front: float = depth * 0.5
	var a := Vector3(-half, 0, -front)
	var b := Vector3(half, 0, -front)
	var c := Vector3(0, rise, -front)
	var d := Vector3(-half, 0, front)
	var e := Vector3(half, 0, front)
	var f := Vector3(0, rise, front)
	var triangles: Array[Vector3] = [a, d, f, a, f, c, b, c, f, b, f, e, a, c, b, d, e, f]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slope: float = sqrt(1.0 + pow(rise / half, 2.0))
	for index: int in range(0, triangles.size(), 3):
		var normal: Vector3 = (triangles[index + 1] - triangles[index]).cross(triangles[index + 2] - triangles[index]).normalized()
		for corner: int in range(3):
			# Godot front faces use clockwise winding; keep the authored outward
			# normal while reversing the cross-product order used above.
			var point: Vector3 = triangles[index + [0, 2, 1][corner]]
			surface.set_normal(normal)
			surface.set_uv(Vector2(point.z, absf(point.x) * slope) if index < 12 else Vector2(point.x, -point.y))
			surface.add_vertex(point)
	surface.generate_tangents()
	return surface.commit()
