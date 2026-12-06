extends SceneTree
## Real graphical measurements, deliberately separate from accelerated smoke tests.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var suite_script: Script = load("res://tests/visual_benchmark_suite.gd")
	if suite_script == null or not suite_script.can_instantiate():
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		printerr("ERROR: Visual benchmark requires a real graphical display")
		quit(1)
		return
	var suite: Node = suite_script.new()
	root.add_child(suite)
	suite.call_deferred("run")
