extends Node
## Focused Mission 1 regression. Impact pictures are explicitly staged QA fixtures;
## each impact still uses running vehicle/actor physics and the production effects.

var failures: int = 0
var assertions: int = 0
var captures: bool = false
var _save_backup: PackedByteArray
var _save_existed: bool = false
var _started_usec: int = 0
var _game_time: float = 0.0
var _pictures: Array[Dictionary] = []
var _timings: Array[Dictionary] = []

func _process(delta: float) -> void:
	if not get_tree().paused:
		_game_time += delta
	if _started_usec > 0 and Time.get_ticks_usec() - _started_usec > 400000000:
		_started_usec = 0
		printerr("FAIL: revision suite watchdog expired")
		clear_input()
		get_tree().paused = false
		_restore_save()
		get_tree().quit(1)

func check(condition: bool, description: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
	print(("PASS: " if condition else "FAIL: ") + description)

func frames(count: int) -> void:
	for _index: int in range(count):
		await get_tree().physics_frame

func clear_input() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"interact", &"skip_cinematic", &"pause"]:
		Input.action_release(action)

func run_suite(graphical: bool = false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	captures = graphical
	if captures:
		var root_window: Window = get_tree().root
		root_window.borderless = true
		root_window.mode = Window.MODE_FULLSCREEN
		root_window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		root_window.content_scale_size = Vector2i(1920, 1080)
		DisplayServer.window_set_size(Vector2i(1920, 1080))
		get_viewport().scaling_3d_scale = 1.0
	_started_usec = Time.get_ticks_usec()
	_save_existed = FileAccess.file_exists(GameState.SAVE_PATH)
	if _save_existed:
		_save_backup = FileAccess.get_file_as_bytes(GameState.SAVE_PATH)
	clear_input()
	SceneRouter.return_to_menu()
	await frames(10)
	print("REVISION QA ENGINE: %s; GPU=%s; renderer=%s; captures=%s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(), captures])
	test_characters()
	await test_intro_and_theft()
	await test_road_events()
	await test_villa_and_cancellation()
	clear_input()
	get_tree().paused = false
	CinematicDirector.cancel()
	SceneRouter.return_to_menu()
	await frames(10)
	_restore_save()
	var report: Dictionary = {
		"assertions": assertions, "failures": failures, "captures": captures,
		"engine": Engine.get_version_info(), "gpu": RenderingServer.get_video_adapter_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"render_target": str(get_viewport().get_texture().get_size()) if captures else "headless",
		"scaling_3d_scale": get_viewport().scaling_3d_scale,
		"timings": _timings, "pictures": _pictures,
		"scope": "Focused revision tests; impact screenshots use deterministic staged QA placements and production physics, not a normal unmodified playthrough.",
	}
	var output: String = ProjectSettings.globalize_path("res://../artifacts/revision_m01")
	DirAccess.make_dir_recursive_absolute(output)
	var file: FileAccess = FileAccess.open(output.path_join("report_graphical.json" if captures else "report_headless.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  "))
	print("REVISION QA RESULT: %d assertions, %d failures, %.2fs wall time" % [assertions, failures, float(Time.get_ticks_usec() - _started_usec) / 1000000.0])
	SceneRouter.quit_game(0 if failures == 0 else 1)

func _restore_save() -> void:
	if _save_existed:
		var file: FileAccess = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_buffer(_save_backup)
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))

func capture(id: String, description: String, fixture: bool = true) -> void:
	if not captures:
		return
	# Freeze the current *real* simulation state only for image readback.
	var was_paused: bool = get_tree().paused
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	var output: String = ProjectSettings.globalize_path("res://../artifacts/revision_m01")
	DirAccess.make_dir_recursive_absolute(output)
	var image: Image = get_viewport().get_texture().get_image()
	check(image.get_size() == Vector2i(1920, 1080), "Native 1920x1080 image dimensions: " + id)
	var result: Error = image.save_png(output.path_join(id + ".png"))
	check(result == OK, "Actual graphical viewport saved: " + id)
	_pictures.append({"file": id + ".png", "description": description, "staged_qa_fixture": fixture, "dimensions": str(image.get_size())})
	get_tree().paused = was_paused

func test_characters() -> void:
	var minimum_clearance: float = INF
	for role: String in ["graduate", "father", "mother", "parent", "driver", "pedestrian"]:
		var person: Node3D = CharacterArt.create_person(role, Color("718888"))
		var curls: MultiMeshInstance3D = person.get_node_or_null("CurlyHair") as MultiMeshInstance3D
		check(curls != null and curls.multimesh.instance_count >= 30, "Curly hair available for " + role)
		if role == "father":
			check(person.has_node("TennisRacketBadge"), "Father retains a visible racket shirt graphic")
		if role == "mother":
			check(person.has_node("ShoulderBlanket/BackWrap") and person.has_node("ShoulderBlanket/SideWrap"), "Mother blanket wraps front, back and sides")
			check(curls != null and curls.multimesh.instance_count > 80, "Mother has longer shoulder-length curls")
		if role == "graduate":
			check(person.has_node("CatBadge"), "Graduate original cat hoodie survives revision")
		var sleeve: MeshInstance3D = person.get_node("RightArm/Sleeve") as MeshInstance3D
		var arm: Node3D = person.get_node("RightArm") as Node3D
		var torso: MeshInstance3D = person.get_node("Torso") as MeshInstance3D
		var torso_edge: float = torso.position.x + torso.mesh.get_aabb().end.x
		var clear: bool = true
		for sample: int in range(120):
			CharacterArt.set_wave_pose(person, float(sample) * 0.023)
			var aabb: AABB = sleeve.mesh.get_aabb()
			for corner: int in range(8):
				var point: Vector3 = (arm.transform * sleeve.transform) * aabb.get_endpoint(corner)
				minimum_clearance = minf(minimum_clearance, point.x - torso_edge)
				clear = clear and point.x > torso_edge
		check(clear, "Wave sleeve stays outside torso over its complete cycle: " + role)
		person.free()
	print("WAVE GEOMETRY EVIDENCE: minimum sleeve/torso separation %.5fm" % minimum_clearance)

func _wait_route(maximum_frames: int = 900) -> int:
	var elapsed_frames: int = 0
	while SceneRouter.transitioning and elapsed_frames < maximum_frames:
		await frames(1)
		elapsed_frames += 1
	await frames(3)
	return elapsed_frames

func _camera(parent: Node3D, at: Vector3, target: Vector3) -> Camera3D:
	if captures:
		get_viewport().scaling_3d_scale = 1.0
	var camera := Camera3D.new()
	camera.fov = 58
	camera.far = 750
	parent.add_child(camera)
	camera.global_position = at
	camera.look_at(target)
	camera.make_current()
	return camera

func test_intro_and_theft() -> void:
	var before: Node = get_tree().current_scene
	var start_time: float = _game_time
	SceneRouter.start_new_game()
	await frames(25)
	check(UI.is_splash_visible() and SceneRouter.transitioning, "New game displays Wimbledon before the first world")
	check(get_tree().current_scene == before, "Village is not loaded beneath the initial splash")
	check(UI.is_gameplay_input_blocked(), "Splash blocks gameplay input")
	var splash: Control = UI.get("_splash") as Control
	check(splash != null and splash.get("splash_id") == &"wimbledon", "First transition uses Wimbledon artwork")
	var remaining: float = CinematicDirector.get("_remaining")
	UI.show_pause()
	await frames(30)
	check(is_equal_approx(remaining, float(CinematicDirector.get("_remaining"))), "Pause freezes splash countdown")
	UI.hide_pause()
	await capture("01_wimbledon", "Wimbledon transition before the initial village", false)
	var waited: int = await _wait_route()
	var elapsed: float = _game_time - start_time
	_timings.append({"transition": "wimbledon", "unpaused_simulation_seconds": elapsed, "wait_frames": waited})
	check(not SceneRouter.transitioning and not UI.is_splash_visible(), "Wimbledon ends naturally and removes its overlay")
	check(elapsed >= 9.9 and elapsed < 10.3, "Wimbledon default lasts ten unpaused simulation seconds")
	var mission: Node3D = get_tree().current_scene as Node3D
	check(mission != null and mission.scene_file_path == "res://missions/m01/mission_01.tscn", "Natural intro loads playable Mission 1")
	if mission == null or mission.get("player") == null:
		return
	var world: Node3D = mission.get("world") as Node3D
	check(world.has_node("ChurchLandmark"), "Village contains a church in the former shop footprint")
	check(world.find_children("Fontana*", "", true, false).is_empty(), "Village has no fountain geometry")
	var mountain_name: Label3D = world.get_node_or_null("ResegoneMountain/MountainName") as Label3D
	check(mountain_name != null and mountain_name.text == "RESEGONE", "Jagged background mountain has its requested name")
	var people: Array = mission.get("_parent_models")
	var names: Array[String] = []
	for person: Node3D in people:
		for child: Node in person.get_children():
			if child is Label3D:
				names.append(child.text)
	check(names.has("Padre") and names.has("Madre") and not names.has("GENITORI"), "Parents carry separate Padre/Madre labels")
	var player: PlayerController = mission.get("player") as PlayerController
	player.set_control_enabled(false)
	await frames(200) # Let the normal mission-title banner finish before detail shots.
	var shot: Camera3D = _camera(mission, Vector3(0, 2.0, 7.3), Vector3(0, 1.15, 3))
	await frames(3)
	await capture("02_parents", "Front view of the father racket and mother blanket; procedural role models")
	if captures:
		mission.set_process(false)
		for person: Node3D in people:
			CharacterArt.set_wave_pose(person, PI * 0.1)
		await capture("02a_wave_extreme_high", "QA sampled upper wave extreme using production CharacterArt pose helper")
		for person: Node3D in people:
			CharacterArt.set_wave_pose(person, PI * 0.3)
		await capture("02b_wave_extreme_low", "QA sampled lower wave extreme using production CharacterArt pose helper")
		mission.set_process(true)
	shot.global_position = Vector3(0, 3.2, 15.5)
	shot.look_at(Vector3(-11, 5, -24))
	await capture("03_church_resegone", "Actual village church, bell tower and labeled stylized mountain")
	shot.queue_free()
	player.set_control_enabled(true)
	await _prepare_theft(mission)
	var driver: Node3D = mission.get("_driver") as Node3D
	var car: VehicleController = mission.get("car") as VehicleController
	var door_position: Vector3 = driver.global_position
	await frames(65)
	check(mission.get("state") == 2 and driver.global_position.x < door_position.x - 0.3, "Theft visibly pulls the driver out before entering")
	check(not player.control_enabled and not car.control_enabled, "Theft temporarily owns both controls")
	await capture("04_theft_pull", "Natural theft tween at the pull-out stage")
	await frames(95)
	check(absf(driver.global_basis.y.dot(Vector3.UP)) < 0.1, "Shove lays the driver on the ground during the cinematic")
	await capture("05_theft_ground", "Natural theft tween after the shove, before driver control handoff")
	for _index: int in range(400):
		if mission.get("state") == 3:
			break
		await frames(1)
	check(mission.get("state") == 3 and car.control_enabled and not player.visible, "Natural theft finish hands over to driving exactly once")
	check(bool(driver.get_meta("pulled_and_shoved", false)), "Natural finish keeps the driver knockdown outcome")
	var final_offset: Vector3 = driver.global_position - car.global_position
	var final_rotation: Basis = driver.basis
	SceneRouter.restart_checkpoint()
	await frames(25)
	mission = get_tree().current_scene as Node3D
	await _prepare_theft(mission)
	CinematicDirector.skip()
	driver = mission.get("_driver") as Node3D
	car = mission.get("car") as VehicleController
	check(mission.get("state") == 3 and car.control_enabled, "Skipping theft still grants vehicle control")
	check((driver.global_position - car.global_position).distance_to(final_offset) < 0.03 and driver.basis.is_equal_approx(final_rotation), "Skip applies the same knocked-down driver pose as natural completion")
	var after_skip: Transform3D = driver.global_transform
	CinematicDirector.skip()
	check(driver.global_transform.is_equal_approx(after_skip), "Repeated skip cannot duplicate or move the driver outcome")
	SceneRouter.return_to_menu()
	await frames(15)

func _prepare_theft(mission: Node3D) -> void:
	clear_input()
	var player: PlayerController = mission.get("player") as PlayerController
	mission.call("_begin_greeting", player)
	CinematicDirector.skip()
	mission.call("recover_vehicle")
	var car: VehicleController = mission.get("car") as VehicleController
	player.teleport_to(car.global_position + Vector3(-2.0, 0, 0))
	await frames(3)
	var interaction: Interactable = mission.get("_car_interaction") as Interactable
	interaction.interact(player)
	check(mission.get("state") == 2, "Fixture reaches real car interaction and theft cinematic")

func test_road_events() -> void:
	var script: Script = load("res://missions/m01/road_events.gd")
	var world: Node3D = load("res://world/road/road.tscn").instantiate() as Node3D
	add_child(world)
	var car: VehicleController = load("res://vehicles/car.tscn").instantiate() as VehicleController
	world.add_child(car)
	var events: Node3D = script.new()
	world.add_child(events)
	events.call("configure", car)
	UI.show_hud()
	UI.block_gameplay_input(0)
	await frames(20)
	var obstacles: Array = events.get("obstacles")
	var pedestrians: Array = events.get("pedestrians")
	var balls: Array = events.get("balls")
	check(obstacles.size() == 4 and pedestrians.size() == 4 and balls.size() == 6, "Pinned exam, pedestrian and sports-ball encounters instantiate")
	events.call("configure", car)
	check((events.get("obstacles") as Array).size() == 4 and (events.get("balls") as Array).size() == 6, "Repeated road configuration is idempotent")
	check(script.call("_segment_rect", Vector2(0, 5), Vector2(0, -5), Vector2(1, 2)), "Swept impact catches tunneling through the car footprint")
	check(not script.call("_segment_rect", Vector2(3, 5), Vector2(3, -5), Vector2(1, 2)), "Swept impact rejects a clean bypass")
	for obstacle: StaticBody3D in obstacles:
		var clear: Vector3 = events.call("safe_recovery_position", obstacle.position.z)
		var required: float = float(obstacle.get_meta("width")) * 0.5 + 0.9
		check(absf(clear.x - obstacle.position.x) > required and absf(clear.x) < 5.0, "Recovery avoids collider " + obstacle.name)
	car.reset_to(Vector3(0, 0, -165))
	car.set_control_enabled(true)
	Input.action_press("move_forward")
	await capture("06_exam_obstacle", "Exam placeholder obstacle as seen from the actual chase camera")
	await frames(150)
	check(car.position.z > -178 and int(events.get("obstacle_hits")) == 1, "Exam obstacle physically blocks a straight car exactly once")
	car.reset_to(Vector3(3.8, 0, -165))
	await frames(150)
	check(car.position.z < -190, "Exam obstacle has a drivable bypass")
	Input.action_release("move_forward")
	car.set_control_enabled(false)
	var person: Node3D = pedestrians[0]
	person.position.x = 0
	car.reset_to(person.position + Vector3(0, 0, 5))
	car.set_control_enabled(true)
	car.speed = 22
	Input.action_press("move_forward")
	var shot: Camera3D = _camera(world, person.global_position + Vector3(-5, 3.8, 7), person.global_position + Vector3.UP)
	await frames(15)
	check(int(events.get("pedestrian_hits")) == 1 and person.get_meta("hit"), "Crossing pedestrian hit is detected by actual moving car")
	check((events.get("_blood_bursts") as Array).size() == 1, "Impact creates its bounded red particle burst")
	if captures:
		await frames(12) # Show the burst expanded after the initial contact frame.
	await capture("07_pedestrian_impact", "Staged center-lane crossing hit; actual production red particles and knockdown physics")
	await frames(12)
	check(int(events.get("pedestrian_hits")) == 1, "Pedestrian cannot receive duplicate impacts")
	Input.action_release("move_forward")
	car.set_control_enabled(false)
	await frames(90)
	check((events.get("_blood_bursts") as Array).is_empty(), "Blood particle burst expires and frees its visual")
	var ball: RigidBody3D = balls[0] as RigidBody3D
	ball.position.x = 0
	car.reset_to(ball.position + Vector3(0, 0, 5))
	car.set_control_enabled(true)
	car.speed = 22
	Input.action_press("move_forward")
	await frames(15)
	check(int(events.get("ball_hits")) == 1 and not ball.freeze, "Tennis ball releases into real rigid-body flight")
	check(ball.position.y > 0.8, "Tennis impact launches the ball above the road")
	shot.global_position = ball.global_position + Vector3(-2.8, 1.5, 3.8)
	shot.look_at(ball.global_position)
	shot.make_current()
	await capture("08_tennis_flight", "Staged tennis collision with actual impulse, elevated ball and rotating seam texture")
	var before: Vector3 = ball.position
	get_tree().paused = true
	await frames(15)
	check(ball.position.is_equal_approx(before), "Pause freezes rigid-body ball flight")
	get_tree().paused = false
	Input.action_release("move_forward")
	car.set_control_enabled(false)
	await frames(5)
	var volleyball: RigidBody3D = balls[1] as RigidBody3D
	volleyball.position.x = 0
	car.reset_to(volleyball.position + Vector3(0, 0, 5))
	car.set_control_enabled(true)
	car.speed = 22
	Input.action_press("move_forward")
	await frames(15)
	check(int(events.get("ball_hits")) == 2 and not volleyball.freeze, "Volleyball has an independent physical impulse and hit state")
	check(volleyball.position.y > 0.9, "Volleyball flies visibly above the road")
	shot.global_position = volleyball.global_position + Vector3(-2.8, 1.5, 3.8)
	shot.look_at(volleyball.global_position)
	shot.make_current()
	await capture("09_volleyball_flight", "Staged volleyball collision with actual impulse and visible panel markings")
	Input.action_release("move_forward")
	car.set_control_enabled(false)
	world.queue_free()
	await frames(5)
	check(not is_instance_valid(events) and not is_instance_valid(ball), "Road deletion frees encounter actors and effects")

func test_villa_and_cancellation() -> void:
	var before: Node = get_tree().current_scene
	var start_time: float = _game_time
	SceneRouter.go_to_with_splash(&"piazza", &"villa")
	await frames(25)
	check(UI.is_splash_visible() and get_tree().current_scene == before, "Villa artwork appears before loading Piazza")
	var splash: Control = UI.get("_splash") as Control
	check(splash != null and splash.get("splash_id") == &"villa", "Second transition uses the supplied villa artwork")
	await capture("10_villa", "Villa transition before Piazza Leonardo", false)
	var waited: int = await _wait_route()
	var elapsed: float = _game_time - start_time
	_timings.append({"transition": "villa", "unpaused_simulation_seconds": elapsed, "wait_frames": waited})
	check(elapsed >= 9.9 and elapsed < 10.3, "Villa default lasts ten unpaused simulation seconds")
	check(not UI.is_splash_visible() and get_tree().current_scene.scene_file_path == "res://core/piazza_arrival.tscn", "Natural villa transition opens the walkable Piazza")
	SceneRouter.start_new_game()
	await frames(10)
	Input.action_press("skip_cinematic")
	await get_tree().create_timer(0.25, false).timeout
	Input.action_release("skip_cinematic")
	check(UI.is_splash_visible(), "A short Space press cannot accidentally skip the splash")
	await frames(5)
	Input.action_press("skip_cinematic")
	await get_tree().create_timer(0.85, false).timeout
	Input.action_release("skip_cinematic")
	await frames(20)
	check(not UI.is_splash_visible() and get_tree().current_scene.scene_file_path == "res://missions/m01/mission_01.tscn", "Holding Space skips once and opens the destination")
	var mission: Node3D = get_tree().current_scene as Node3D
	check(mission.get("state") == 0, "Skip input never propagates into the first gameplay interaction")
	SceneRouter.go_to_with_splash(&"piazza", &"villa")
	await frames(10)
	UI.show_pause()
	SceneRouter.return_to_menu()
	await frames(15)
	check(not get_tree().paused and not UI.is_splash_visible() and not SceneRouter.transitioning and not CinematicDirector.is_playing(), "Returning to menu cancels paused transition and releases input")
	await frames(630)
	check(get_tree().current_scene.scene_file_path == "res://core/bootstrap.tscn" and UI.get("_page") == "menu", "Canceled transition cannot load a stale destination later")
	SceneRouter.go_to_with_splash(&"piazza", &"villa")
	await frames(3)
	CinematicDirector.skip() # Queues a deferred scene load in this exact frame.
	SceneRouter.return_to_menu()
	await frames(15)
	check(get_tree().current_scene.scene_file_path == "res://core/bootstrap.tscn" and not SceneRouter.transitioning, "Cancel on splash completion invalidates the already queued scene load")
