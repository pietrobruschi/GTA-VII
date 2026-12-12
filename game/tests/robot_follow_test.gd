extends SceneTree
## Real companion physics around a wall and after a target relocation.

var failures: int = 0
var checks: int = 0
var _world: Node3D
var _robot: CharacterBody3D
var _target: Node3D
var _crossed_wall: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + message)

func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)
	_world.add_child(body)

func _walk(destination: Vector3) -> void:
	for index: int in range(300):
		_target.position = _target.position.move_toward(destination, 0.08)
		await physics_frame
		if absf(_robot.position.x) < 2.30 and absf(_robot.position.z + 2.0) < 0.49:
			_crossed_wall = true
		if _target.position.distance_to(destination) < 0.01:
			break

func _wait_frames(count: int) -> void:
	for index: int in range(count):
		await physics_frame

func _run() -> void:
	root.get_node("UI").call("show_hud")
	_world = Node3D.new()
	root.add_child(_world)
	_solid(Vector3(0, -0.15, 0), Vector3(40, 0.3, 40))
	_solid(Vector3(0, 1.0, -2.0), Vector3(4.0, 2.0, 0.4))
	_target = Node3D.new()
	_world.add_child(_target)
	_target.position = Vector3(0, 0, 1.0)
	_robot = load("res://characters/robot/robot_actor.gd").new()
	_robot.call("configure", &"companion")
	_world.add_child(_robot)
	_robot.position = Vector3(0, 0.05, 4)
	_robot.call("set_active", true)
	_robot.call("follow", _target)
	await _wait_frames(60)
	_check(_robot.position.distance_to(_target.position) < 2.2, "Companion settles behind a stationary target")
	await _walk(Vector3(3.0, 0, 0))
	await _walk(Vector3(3.0, 0, -4.5))
	await _walk(Vector3(0.0, 0, -6.0))
	await _wait_frames(150)
	_check(not _crossed_wall, "Companion collider stays outside the solid wall")
	_check(_robot.position.z < -3 and _robot.position.distance_to(_target.position) < 3.0, "Companion follows the player's trail around a corner")
	_robot.call("stop")
	var stopped: Vector3 = _robot.position
	await _walk(Vector3(4.0, 0, -8.0))
	await _wait_frames(30)
	_check(_robot.position.is_equal_approx(stopped), "stop keeps the robot at its current position")
	_robot.call("follow", _target)
	root.get_node("UI").call("show_pause")
	var paused: Vector3 = _robot.position
	await _wait_frames(30)
	_check(_robot.position.is_equal_approx(paused), "Pause freezes companion physics")
	root.get_node("UI").call("hide_pause")
	_target.position = Vector3(15, 0, 12)
	await _wait_frames(210)
	_check(_robot.position.distance_to(_target.position) < 3.0 and _robot.position.y > -0.1, "Safe catch-up finds supported space after relocation")
	_robot.call("set_disabled", true)
	stopped = _robot.position
	await _walk(Vector3(13.0, 0, 15.0))
	await _wait_frames(30)
	_check(_robot.position.is_equal_approx(stopped), "Disabled robot stops following")
	_world.queue_free()
	await process_frame
	_check(not is_instance_valid(_robot), "World teardown frees the companion and its trail")
	print("ROBOT FOLLOW RESULT: %d checks, %d failures" % [checks,failures])
	root.get_node("UI").call("stop_character_voice")
	OS.delay_msec(75)
	root.get_node("SceneRouter").call("quit_game", 0 if failures == 0 else 1)
