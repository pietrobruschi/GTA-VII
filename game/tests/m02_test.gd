extends SceneTree
## Integration/capture entry point; mission resources load after the autoloads.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var captures: bool = "--m02-capture" in OS.get_cmdline_user_args()
	if captures and "--m02-movie" not in OS.get_cmdline_user_args():
		for argument: String in OS.get_cmdline_args():
			if argument.begins_with("--fixed-fps"):
				push_error("Measured M02 captures cannot use fixed FPS; use explicit movie mode for offline recording")
				quit(1)
				return
	if captures and DisplayServer.get_name() == "headless":
		push_error("M02 captures require an actual graphical viewport")
		quit(1)
		return
	var script: Script = load("res://tests/m02_suite.gd")
	if script == null or not script.can_instantiate():
		push_error("Mission 2 integration suite failed to compile")
		quit(1)
		return
	var suite: Node = script.new()
	root.add_child(suite)
	suite.call_deferred("run_suite", captures)
