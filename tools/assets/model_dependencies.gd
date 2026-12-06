extends SceneTree
## Enumerate the actual texture dependencies of imported, optimized GLBs.
var used: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _scan(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for index: int in range(node.mesh.get_surface_count()):
			var material: Material = node.get_active_material(index)
			if not material is StandardMaterial3D:
				continue
			for channel: String in ["albedo", "normal", "roughness", "metallic", "ao"]:
				var texture: Texture2D = material.get(channel + "_texture")
				if texture != null and texture.resource_path.begins_with("res://assets/models/") and texture.resource_path.ends_with(".png"):
					used[texture.resource_path] = channel
	for child: Node in node.get_children():
		_scan(child)

func _run() -> void:
	for role: String in ["tree", "tree_lod1", "urban_prop", "urban_prop_lod1"]:
		var packed: PackedScene = load("res://assets/models/%s.glb" % role)
		var node: Node = packed.instantiate()
		_scan(node)
		node.free()
	if used.size() < 10:
		push_error("Unexpected embedded-image dependency mode; refusing incomplete dependency report")
		quit(1)
		return
	var file: FileAccess = FileAccess.open("res://../assets_source/model_runtime_dependencies.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"textures": used}, "  "))
	print("MODEL RUNTIME TEXTURES: ", used.size())
	quit(0)
