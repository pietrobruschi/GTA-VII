extends SceneTree
## Offline low-resolution derivatives for distant terrain. Run after acquisition.

func _initialize() -> void:
	var target: String = "res://assets/textures/background"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target))
	var source: String = "res://assets/textures/grass/albedo.jpg"
	if not FileAccess.file_exists(source):
		push_error("Acquire grass/albedo.jpg first")
		quit(1)
		return
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(source))
	if image == null or image.is_empty():
		quit(1)
		return
	image.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	var error: Error = image.save_jpg(target.path_join("grass_albedo.jpg"), 0.88)
	quit(0 if error == OK else 1)
