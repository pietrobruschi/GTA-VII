extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var captures: bool = "--winter-capture" in OS.get_cmdline_user_args()
	if captures and DisplayServer.get_name() == "headless":
		push_error("Winter capture requires a graphical viewport")
		quit(1)
		return
	var script: Script = load("res://tests/winter_voice_suite.gd")
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var suite: Node = script.new()
	root.add_child(suite)
	suite.call_deferred("run_suite", captures)
