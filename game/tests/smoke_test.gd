extends SceneTree
## Dynamic loading lets project autoloads initialize before suite compilation.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script: Script = load("res://tests/smoke_suite.gd")
	if script == null or not script.can_instantiate():
		push_error("Smoke suite failed to compile")
		quit(1)
		return
	var suite: Node = script.new()
	root.add_child(suite)
	suite.call_deferred("run_suite", false)
