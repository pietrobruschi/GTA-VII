extends SceneTree
## Extract the notices actually compiled into the selected Godot binary.
## Build-time helper only; never included as a runtime dependency.

func _initialize() -> void:
	var output: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output-dir="):
			output = argument.trim_prefix("--output-dir=")
	if output.is_empty():
		printerr("Pass -- --output-dir=/absolute/output/directory")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Cannot create notice output directory")
		quit(2)
		return
	var version: Dictionary = Engine.get_version_info()
	var licenses: Dictionary = Engine.get_license_info()
	var copyrights: Array[Dictionary] = Engine.get_copyright_info()
	var header: String = "Godot Engine " + str(version.string) + "\n"
	var engine_text: String = header + "https://godotengine.org/license/\n\n" + Engine.get_license_text().strip_edges(false,true) + "\n"
	var notices: String = header + "Third-party copyright and license notices extracted from the engine binary.\n\n"
	for component: Dictionary in copyrights:
		notices += "============================================================\n" + str(component.get("name", "")) + "\n"
		for part: Dictionary in component.get("parts", []):
			notices += "\nFiles:\n"
			for path: String in part.get("files", []):
				notices += "  " + path + "\n"
			notices += "Copyright:\n"
			for notice: String in part.get("copyright", []):
				notices += "  " + notice + "\n"
			notices += "License: " + str(part.get("license", "")) + "\n"
	var names: Array = licenses.keys()
	names.sort()
	for name: String in names:
		notices += "\n============================================================\nLICENSE TEXT: " + name + "\n\n" + str(licenses[name]) + "\n"
	notices = notices.strip_edges(false,true) + "\n"
	var files: Dictionary = {
		"GODOT_LICENSE.txt": engine_text,
		"GODOT_THIRD_PARTY_NOTICES.txt": notices,
		"engine_notices.json": JSON.stringify({"engine": version, "copyrights": copyrights, "licenses": licenses}, "  ") + "\n",
	}
	for name: String in files:
		var file: FileAccess = FileAccess.open(output.path_join(name), FileAccess.WRITE)
		if file == null:
			printerr("Cannot write " + name)
			quit(2)
			return
		file.store_string(files[name])
	print("Exported %d component notices and %d full license texts from %s" % [copyrights.size(), licenses.size(), str(version.string)])
	quit(0)
