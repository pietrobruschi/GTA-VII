extends SceneTree

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	var script: Script = load("res://tests/m04_suite.gd")
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var suite: Node = script.new()
	root.add_child(suite)
	suite.run_suite()
