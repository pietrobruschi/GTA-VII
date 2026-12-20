extends SceneTree
## Build-time probe of the exact shipping executable's embedded PCK.
## Run with the Godot editor binary, from a directory without project.godot.

var _files: Array[Dictionary] = []

func _walk(folder: String) -> void:
	var directory: DirAccess = DirAccess.open(folder)
	if directory == null:
		return
	directory.include_hidden = true
	directory.list_dir_begin()
	var name: String = directory.get_next()
	while not name.is_empty():
		var path: String = folder.path_join(name)
		if directory.current_is_dir():
			_walk(path)
		else:
			var handle: FileAccess = FileAccess.open(path,FileAccess.READ)
			if handle != null and handle.get_error() == OK:
				var size: int = handle.get_length()
				handle.close()
				_files.append({"path":path,"exists":true,"size":size,"sha256":FileAccess.get_sha256(path)})
			else:
				_files.append({"path":path,"exists":false})
		name = directory.get_next()
	directory.list_dir_end()

func _initialize() -> void:
	var args: Dictionary = {}
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.split("=",true,1)
		if parts.size()==2:
			args[parts[0]]=parts[1]
	var binary: String = str(args.get("--binary",""))
	var output: String = str(args.get("--output",""))
	if binary.is_empty() or output.is_empty() or not output.is_absolute_path():
		printerr("Usage: --binary=/absolute/export --output=/absolute/report.json")
		quit(2)
		return
	var mounted: bool = ProjectSettings.load_resource_pack(binary,true)
	if mounted:
		_walk("res://")
	_files.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return str(a.path)<str(b.path))
	var report: Dictionary = {"binary":binary,"mounted":mounted,"files":_files,"count":_files.size(),"errors":[]}
	for needed: String in ["res://project.binary","res://data/content/m02_gang.json","res://data/content/m03_quiz.json","res://data/content/m04_finale.json"]:
		if not FileAccess.file_exists(needed):
			report.errors.append("Missing: "+needed)
	for path: String in ["res://qa/standalone_release_test.gd","res://qa/standalone_inventory.gd","res://tests/smoke_test.gd"]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path+".remap"):
			report.errors.append("QA/development file shipped: "+path)
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file: FileAccess = FileAccess.open(output,FileAccess.WRITE)
	if file == null:
		quit(2)
		return
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("SHIPPING PCK: mounted=",mounted," files=",_files.size()," errors=",report.errors.size())
	quit(0 if mounted and report.errors.is_empty() else 1)
