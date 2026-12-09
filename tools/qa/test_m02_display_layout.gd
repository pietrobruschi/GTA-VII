extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var factory: Script = load("res://ui/m02/gang_panel.gd")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1920, 1080)
	var canvas := CanvasLayer.new()
	root.add_child(canvas)
	var panel: Control = factory.new()
	canvas.add_child(panel)
	for i: int in range(3):
		await process_frame
	print("LAYOUT NATIVE: window=",root.size," UI=",panel.size," columns=",panel.get("columns"))
	var okay: bool = int(panel.get("columns")) == 4
	root.size = Vector2i(1280, 720)
	for i: int in range(3):
		await process_frame
	print("LAYOUT COMPACT: window=",root.size," UI=",panel.size," columns=",panel.get("columns"))
	okay = okay and int(panel.get("columns")) == 2
	canvas.queue_free()
	await process_frame
	root.get_node("SceneRouter").call("quit_game", 0 if okay else 1)
