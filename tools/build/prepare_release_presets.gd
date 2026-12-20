extends SceneTree
## Build-time only: adapt a staged copy, never the user's project or presets.
func _initialize() -> void:
	var values: Dictionary = {}
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.split("=",true,1)
		if parts.size() == 2:
			values[parts[0]] = parts[1]
	var source: String = str(values.get("--presets",""))
	var target: String = str(values.get("--output",""))
	var templates: String = str(values.get("--templates",""))
	var export_dir: String = str(values.get("--export-dir",""))
	var config := ConfigFile.new()
	if config.load(source) != OK or target.is_empty() or templates.is_empty() or export_dir.is_empty():
		push_error("Missing release preset arguments")
		quit(2)
		return
	for index: int in [0,1]:
		var section: String = "preset.%d" % index
		var windows: bool = config.get_value(section,"platform","") == "Windows Desktop"
		var options: String = section + ".options"
		var filename: String = "GrandThesisAuto.exe" if windows else "GrandThesisAuto.x86_64"
		config.set_value(section,"export_path",export_dir.path_join("windows" if windows else "linux").path_join(filename))
		config.set_value(section,"exclude_filter","tests/*,world/world_contract_test.gd,world/world_contract_test.gd.uid")
		config.set_value(section,"include_filter","data/content/*.json")
		config.set_value(options,"binary_format/embed_pck",true)
		config.set_value(options,"binary_format/architecture","x86_64")
		config.set_value(options,"custom_template/release",templates.path_join("windows_release_x86_64.exe" if windows else "linux_release.x86_64"))
		config.set_value(options,"ssh_remote_deploy/enabled",false)
		if windows:
			# Resolve the user's imported icon through the staged resource tree.
			# Only the build-time preset changes; image and gameplay stay untouched.
			var icon: String = str(config.get_value(options,"application/icon",""))
			if icon.begins_with("uid://"):
				var path: String = ResourceUID.get_id_path(ResourceUID.text_to_id(icon))
				if not path.is_empty():
					config.set_value(options,"application/icon",path)
			config.set_value(options,"application/file_version","1.0.0.0")
			config.set_value(options,"application/product_version","1.0.0.0")
	if config.save(target) != OK:
		quit(1)
		return
	print("Staged x86_64 release presets: embedded PCK, original renderer/quality and icon, no QA resources.")
	quit(0)
