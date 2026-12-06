extends SceneTree
## Offline asset integration gate; run after acquisition/generation/import.
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + label)

func _run() -> void:
	var library: Script = load("res://core/pbr_library.gd")
	check(library != null and library.can_instantiate(), "PBR geometry/material library compiles")
	if library == null or not library.can_instantiate():
		quit(1)
		return
	var road: ArrayMesh = library.call("metric_box", Vector3(8, 0.08, 120), Vector3(12, 0, -35))
	check(road != null and road.get_surface_count() == 1, "Metric road geometry is valid")
	var arrays: Array = road.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	check(tangents.size() == vertices.size() * 4, "Tangent basis regenerated for normal maps")
	var floor_uvs: Array[Vector2] = []
	for index: int in range(vertices.size()):
		if normals[index].y > 0.9:
			floor_uvs.append(uvs[index])
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for uv: Vector2 in floor_uvs:
		minimum = minimum.min(uv)
		maximum = maximum.max(uv)
	check((maximum - minimum).is_equal_approx(Vector2(8, 120)), "Road UVs measure 8 by 120 metres, avoiding stretched texture")
	for role: String in ["asphalt", "concrete", "plaster", "terracotta", "stone", "grass", "wood", "metal"]:
		var material: StandardMaterial3D = library.call("material", role)
		check(material != null, "Generated material exists: " + role)
		if material == null:
			continue
		check(material.albedo_texture != null and material.normal_texture != null and material.roughness_texture != null, "PBR maps linked: " + role)
		check(material.normal_enabled and material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC, "Normal and mip/aniso filtering enabled: " + role)
		if role != "metal":
			check(is_zero_approx(material.metallic), "Dielectric surface remains non-metallic: " + role)
		check(material == library.call("material", role), "Shared resource is reused: " + role)
	check(ResourceLoader.exists("res://assets/hdri/outdoor.hdr"), "HDRI is packaged locally")
	for role: String in ["tree", "tree_lod1", "urban_prop", "urban_prop_lod1"]:
		var scene: PackedScene = library.call("model", role)
		check(scene != null, "Optimized GLB imports: " + role)
		if scene != null:
			var instance: Node = scene.instantiate()
			check(instance != null, "Optimized GLB instantiates: " + role)
			instance.free()
	print("PBR VALIDATION: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
