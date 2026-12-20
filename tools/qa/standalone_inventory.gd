extends RefCounted
## QA-only packed-resource inventory. Never install this script in the shipping build.

static func _paths(folder: String, result: Array[String]) -> void:
	var directory: DirAccess = DirAccess.open(folder)
	if directory == null:
		return
	directory.include_hidden = true
	directory.include_navigational = false
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		var path: String = folder.path_join(entry)
		if directory.current_is_dir():
			_paths(path, result)
		else:
			result.append(path)
		entry = directory.get_next()
	directory.list_dir_end()

static func snapshot(validate_resources: bool = true) -> Dictionary:
	var files: Array[String] = []
	_paths("res://", files)
	files.sort()
	var inventory: Array[Dictionary] = []
	var logical: Dictionary = {}
	var problems: Array[String] = []
	for path: String in files:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file == null:
			problems.append("Unreadable packed file: " + path)
			continue
		var count: int = file.get_length()
		file.close()
		inventory.append({"path":path,"size":count,"sha256":FileAccess.get_sha256(path)})
		if path.ends_with(".import") or path.ends_with(".remap"):
			var config := ConfigFile.new()
			if config.load(path) != OK:
				problems.append("Unreadable import/remap descriptor: " + path)
				continue
			var original: String = path.trim_suffix(".import").trim_suffix(".remap")
			logical[original] = true
			if config.has_section("remap"):
				for key: String in config.get_section_keys("remap"):
					if key == "path" or key.begins_with("path."):
						var target: Variant = config.get_value("remap",key)
						if target is String and target.begins_with("res://") and not FileAccess.file_exists(target):
							problems.append("Missing packed remap target: " + str(target))
		elif not path.begins_with("res://.godot/"):
			logical[path] = true
	var resources: Array[Dictionary] = []
	var loadable_extensions: Array[String] = ["png","jpg","jpeg","webp","hdr","exr","wav","ogg","ogv","glb","tscn","tres","ttf","otf","gd","gdshader"]
	var names: Array = logical.keys()
	names.sort()
	for key: String in names:
		if key.get_extension().to_lower() == "json":
			var available_data: bool = FileAccess.file_exists(key)
			resources.append({"path":key,"exists":available_data,"sha256":FileAccess.get_sha256(key) if available_data else ""})
			if not available_data:
				problems.append("Missing packed content JSON: " + key)
			continue
		if not key.get_extension().to_lower() in loadable_extensions:
			continue
		var available: bool = ResourceLoader.exists(key)
		var actual: Resource = ResourceLoader.load(key) if available and validate_resources else null
		var good: bool = available and (actual != null or not validate_resources)
		resources.append({"path":key,"exists":available,"load_tested":validate_resources,"loaded":good,"resource_class":actual.get_class() if actual != null else ""})
		if not good:
			problems.append("Missing or unloadable runtime resource: " + key)
	var licenses: Dictionary = {}
	for method: String in ["get_license_text","get_license_info","get_copyright_info","get_author_info"]:
		if Engine.has_method(method):
			licenses[method] = Engine.call(method)
	var font: Font = ThemeDB.fallback_font
	return {
		"scope":"Packed files and logical resource remaps exposed by the running engine; no repository files are used by this inventory.",
		"engine":Engine.get_version_info(),"os":OS.get_name(),"executable":OS.get_executable_path(),
		"editor_feature":OS.has_feature("editor"),"debug_build":OS.is_debug_build(),
		"project_resource_root":ProjectSettings.globalize_path("res://"),"user_data_dir":OS.get_user_data_dir(),
		"display":DisplayServer.get_name(),"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),
		"files":inventory,"logical_resources":resources,"problems":problems,
		"builtin_fallback_font":{"class":font.get_class(),"resource_path":font.resource_path,"latin_glyph_width":font.get_string_size("Congratulazioni, Dottore!",HORIZONTAL_ALIGNMENT_LEFT,-1,20).x},
		"engine_legal_notices":licenses,
	}

static func write_snapshot(output: String, validate_resources: bool = true) -> Dictionary:
	var report: Dictionary = snapshot(validate_resources)
	if not output.is_absolute_path():
		report.problems.append("Inventory output must be an explicit absolute path")
		return report
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file: FileAccess = FileAccess.open(output,FileAccess.WRITE)
	if file == null:
		report.problems.append("Cannot write inventory output: " + output)
		return report
	file.store_string(JSON.stringify(report,"  "))
	return report
