extends SceneTree
## Developer diagnostic: clamp/downsample a provider HDR to inspect source content.
func _initialize() -> void:
	var source: String = ProjectSettings.globalize_path("res://assets/hdri/outdoor.hdr")
	var preview: Image = Image.load_from_file(source)
	preview.convert(Image.FORMAT_RGB8)
	preview.resize(1024, 512, Image.INTERPOLATE_LANCZOS)
	var output: String = ProjectSettings.globalize_path("res://../artifacts/visual_upgrade/hdri_source_preview.png")
	preview.save_png(output)
	quit(0)
