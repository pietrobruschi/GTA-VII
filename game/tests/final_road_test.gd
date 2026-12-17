extends SceneTree
## Production-length road/grade checks using actual controller input and physics.
## Requires tools/godot.sh with GTA_LOCAL_STATE_DIR so personal saves are untouched.

var checks: int = 0
var failures: int = 0
var profile: Script
var mission: Node3D

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	failures += 0 if ok else 1
	print(("PASS: " if ok else "FAIL: ") + message)

func frames(n: int) -> void:
	for _i: int in range(n):
		await physics_frame

func run() -> void:
	var isolated_state: String = OS.get_environment("GTA_LOCAL_STATE_DIR").simplify_path().trim_suffix("/")
	if isolated_state.is_empty() or not isolated_state.is_absolute_path() or not OS.get_user_data_dir().simplify_path().begins_with(isolated_state + "/"):
		printerr("FINAL ROAD: run with GTA_LOCAL_STATE_DIR=/tmp/gta-final-road-check bash tools/godot.sh --headless --fixed-fps 60 --script res://tests/final_road_test.gd; personal saves were not touched")
		quit(2)
		return
	profile = load("res://world/road/road_profile.gd")
	check(profile != null and is_equal_approx(profile.height_at(-180.0), 0.0), "Analisi 1 remains on the level road")
	check(is_equal_approx(profile.height_at(-305.0), -2.0) and is_equal_approx(profile.height_at(-405.0), -4.0), "Smooth descent reaches 2m at midpoint and 4m below start")
	check(is_zero_approx(profile.slope_at(-205)) and is_zero_approx(profile.slope_at(-405)) and is_equal_approx(profile.slope_at(-305), 0.03), "Entry/exit are smooth and maximum grade is 3 percent")
	var state: Node = root.get_node("GameState")
	state.call("reset_progress")
	mission = load("res://missions/m01/mission_01.tscn").instantiate()
	root.add_child(mission)
	await frames(3)
	mission.set("state", 3)
	mission.call("_enter_road")
	await frames(30)
	var car: CharacterBody3D = mission.get("car")
	var events: Node3D = mission.get("road_events")
	var labels: Array[String] = []
	for obstacle: StaticBody3D in events.get("obstacles"):
		labels.append(str(obstacle.get_meta("exam_label")))
		check(absf(obstacle.position.y - profile.height_at(obstacle.position.z)) < 0.001, "Obstacle matches road height: " + str(obstacle.get_meta("exam_label")))
	check(labels == ["Analisi 1", "Modellistica di Sistemi Meccanici", "Model Identification and Data Analysis", "Software Engineering"], "All four names retain the requested order")
	var space: PhysicsDirectSpaceState3D = car.get_world_3d().direct_space_state
	for z: float in [-180.0, -205.0, -230.0, -305.0, -380.0, -405.0, -850.0, -1100.0]:
		var expected_y: float = profile.height_at(z) + 0.045
		var lane_x: float = events.call("get_clear_lane_x", z)
		var query := PhysicsRayQueryParameters3D.create(Vector3(lane_x, expected_y + 3.0, z), Vector3(lane_x, expected_y - 3.0, z), 1)
		var hit: Dictionary = space.intersect_ray(query)
		check(not hit.is_empty() and absf((hit.position as Vector3).y - expected_y) < 0.005, "Continuous road collision at z=%s" % z)
	for person: Node3D in events.get("pedestrians"):
		check(absf(person.position.y - profile.height_at(person.position.z) - 0.1) < 0.001, "Crossing person starts on the grade")
	for ball: RigidBody3D in events.get("balls"):
		check(ball.position.y > profile.height_at(ball.position.z) + 0.15 and ball.position.y < profile.height_at(ball.position.z) + 0.6, "Ball starts above the graded surface")
	root.get_node("UI").call("set_prompt", "")
	await frames(30)
	Input.action_press("move_forward")
	var lowest: float = 0.0
	var max_floor_error: float = 0.0
	var actual_downhill_frames: int = 0
	var discontinuities: int = 0
	var before: Vector3 = car.global_position
	for _i: int in range(4300):
		var lane: float = events.call("get_clear_lane_x", car.global_position.z)
		var desired_yaw: float = clampf(-atan2(lane - car.global_position.x, 14.0), -0.28, 0.28)
		var yaw_error: float = angle_difference(car.rotation.y, desired_yaw)
		if yaw_error > 0.025:
			Input.action_press("move_left")
		else:
			Input.action_release("move_left")
		if yaw_error < -0.025:
			Input.action_press("move_right")
		else:
			Input.action_release("move_right")
		await frames(1)
		lowest = minf(lowest, car.global_position.y)
		if car.global_position.z < -205 and car.global_position.z > -405:
			actual_downhill_frames += 1
			max_floor_error = maxf(max_floor_error, absf(car.global_position.y - profile.height_at(car.global_position.z)))
		if car.global_position.z > before.z + 1.0 or car.global_position.y > before.y + 0.5:
			discontinuities += 1
		before = car.global_position
		if int(mission.get("state")) != 3:
			break
	for action: StringName in [&"move_forward", &"move_left", &"move_right"]:
		Input.action_release(action)
	check(actual_downhill_frames > 400 and max_floor_error < 0.15, "Actual car physics traverses the 200m descent without losing road contact")
	check(lowest < -3.8 and discontinuities == 0, "Actual movement descends four metres without fall-reset jumps")
	check(int(events.get("exam_passes")) == 4 and int(events.get("obstacle_hits")) == 0, "Real forward keyboard-equivalent driving passes all four exams once without collision")
	check(int(mission.get("state")) == 4 and float(mission.get("drive_elapsed")) >= 50.0 and float(mission.get("drive_distance")) >= 1000, "Production 50s journey finishes after the downhill")
	mission.set("state", 3)
	for z: float in [-305, -400, -630, -850]:
		mission.set("_last_progress", 10.0 - z)
		mission.call("recover_vehicle")
		check(absf(car.global_position.y - profile.height_at(z) - 0.2) < 0.001 and absf(car.global_position.z - z) < 0.001, "Recovery keeps grade elevation and progress at z=%s" % z)
	print("ROAD METRICS: downhill_frames=%d max_floor_error=%.6f lowest_y=%.6f discontinuities=%d drive_seconds=%.6f distance=%.6f" % [actual_downhill_frames, max_floor_error, lowest, discontinuities, float(mission.get("drive_elapsed")), float(mission.get("drive_distance"))])
	root.get_node("CinematicDirector").call("cancel")
	car.call("set_control_enabled", false)
	mission.queue_free()
	await frames(5)
	profile = null
	root.get_node("UI").call("stop_character_voice")
	await frames(5)
	OS.delay_msec(75)
	print("FINAL ROAD RESULT: %d checks, %d failures" % [checks, failures])
	root.get_node("SceneRouter").call("quit_game", 0 if failures == 0 else 1)
