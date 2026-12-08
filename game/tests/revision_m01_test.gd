extends SceneTree
## Focused regression entry point. Capture mode requires an actual display.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var captures: bool = "--revision-capture" in OS.get_cmdline_user_args()
	if captures and DisplayServer.get_name() == "headless":
		push_error("Revision screenshots require a real graphical viewport")
		quit(1)
		return
	var script: Script = load("res://tests/revision_m01_suite.gd")
	if script == null or not script.can_instantiate():
		push_error("Revision suite failed to compile")
		quit(1)
		return
	var suite: Node = script.new()
	root.add_child(suite)
	suite.call_deferred("run_suite", captures)
