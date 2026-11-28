extends SceneTree
## Run without --headless and without --fixed-fps for real renderer evidence.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Graphical capture requires a display; headless images are not evidence")
		quit(1)
		return
	var script: Script = load("res://tests/smoke_suite.gd")
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var suite: Node = script.new()
	root.add_child(suite)
	suite.call_deferred("run_suite", true)
