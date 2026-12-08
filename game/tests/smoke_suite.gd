extends Node
## Exercises running scene state and actual input. No external services required.

var failures: int = 0
var assertions: int = 0
var captures: bool = false
var _save_backup: PackedByteArray
var _save_existed: bool = false
var _cinematic_finished: int = 0
var _interactions: int = 0
var _completed: int = 0
var _started_usec: int = 0
var _metrics: Array[Dictionary] = []
var _watchdog_seconds: float = 180.0
var _drive_render_times: Array[float] = []
var _drive_last_usec: int = 0
var _measure_drive: bool = false

func _on_rendered_frame() -> void:
	if not _measure_drive:
		return
	var now: int = Time.get_ticks_usec()
	if _drive_last_usec > 0:
		_drive_render_times.append(float(now - _drive_last_usec) / 1000.0)
	_drive_last_usec = now

func _write_drive_measurement() -> void:
	if not captures or _drive_render_times.is_empty():
		return
	var total_ms: float = 0.0
	for value: float in _drive_render_times:
		total_ms += value
	var sorted: Array[float] = _drive_render_times.duplicate()
	sorted.sort()
	var report: Dictionary = {
		"gpu": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(),
		"render_target": str(get_viewport().get_texture().get_size()), "scaling_3d_scale": get_viewport().scaling_3d_scale,
		"frames": sorted.size(), "seconds": total_ms / 1000.0, "average_fps": sorted.size() * 1000.0 / total_ms,
		"p95_ms": sorted[mini(int(sorted.size() * 0.95), sorted.size()-1)],
		"p99_ms": sorted[mini(int(sorted.size() * 0.99), sorted.size()-1)],
		"scope": "Actual forward-driving section of the normal 50-second M01 keyboard playthrough; presented-frame wall time, vsync enabled."
	}
	var output: String = ProjectSettings.globalize_path("res://../artifacts/visual_upgrade/gameplay_drive.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file: FileAccess = FileAccess.open(output, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	print("DRIVING RENDER EVIDENCE: ", JSON.stringify(report))

func _process(_delta: float) -> void:
	if _started_usec == 0:
		return
	if float(Time.get_ticks_usec() - _started_usec) / 1000000.0 > _watchdog_seconds:
		_started_usec = 0
		printerr("FAIL: QA wall-clock watchdog expired; a coroutine or runtime error prevented completion")
		clear_input()
		get_tree().paused = false
		_restore_save()
		get_tree().quit(1)

func check(condition: bool, description: String) -> void:
	assertions += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		failures += 1

func frames(count: int) -> void:
	for _i: int in range(count):
		await get_tree().physics_frame

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func tap(code: int) -> void:
	key(code, true)
	await frames(2)
	key(code, false)
	await frames(2)

func clear_input() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"interact", &"camera_left", &"camera_right", &"camera_reset", &"skip_cinematic", &"reset_vehicle", &"ui_accept", &"pause"]:
		Input.action_release(action)
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_E, KEY_ENTER, KEY_SPACE, KEY_SHIFT, KEY_ESCAPE, KEY_Q, KEY_C, KEY_F, KEY_R]:
		key(code, false)

func unlock_gameplay() -> void:
	clear_input()
	UI.block_gameplay_input(0.0)
	await frames(20)

func run_suite(graphical: bool = false) -> void:
	_started_usec = Time.get_ticks_usec()
	captures = graphical
	if captures:
		var window: Window = get_tree().root
		window.mode = Window.MODE_FULLSCREEN
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		window.content_scale_size = Vector2i(1920, 1080)
		DisplayServer.window_set_size(Vector2i(1920, 1080))
		RenderingServer.frame_post_draw.connect(_on_rendered_frame)
	_watchdog_seconds = 300.0 if graphical else 180.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	_save_existed = FileAccess.file_exists(GameState.SAVE_PATH)
	if _save_existed:
		_save_backup = FileAccess.get_file_as_bytes(GameState.SAVE_PATH)
	print("QA ENGINE: %s; display=%s; fixed FPS is simulation-only" % [Engine.get_version_info().string, DisplayServer.get_name()])
	await test_state()
	await test_inputs_and_resources()
	await test_cinematics()
	await test_worlds()
	await test_player()
	await test_ui_bounds()
	await test_menu()
	await test_mission()
	await test_pending_entries()
	clear_input()
	get_tree().paused = false
	_restore_save()
	# Audio mixing follows a real clock even during accelerated fixed-FPS QA.
	# Flush playback before engine teardown rather than leaving a live WAV.
	var meow: AudioStreamPlayer = UI.get("_meow") as AudioStreamPlayer
	if is_instance_valid(meow):
		meow.stop()
		meow.stream = null
	await get_tree().process_frame
	await get_tree().process_frame
	OS.delay_msec(50)
	var elapsed: float = float(Time.get_ticks_usec() - _started_usec) / 1000000.0
	print("QA RESULT: %d assertions, %d failures, %.2fs wall time" % [assertions, failures, elapsed])
	if captures:
		var output: String = ProjectSettings.globalize_path("res://../artifacts/screenshots")
		DirAccess.make_dir_recursive_absolute(output)
		var file: FileAccess = FileAccess.open(output.path_join("metrics.json"), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({"engine": Engine.get_version_info(), "display": DisplayServer.get_name(), "assertions": assertions, "failures": failures, "render_measurements": _metrics}, "  "))
	SceneRouter.quit_game(0 if failures == 0 else 1)

func _restore_save() -> void:
	if _save_existed:
		var file: FileAccess = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_buffer(_save_backup)
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))

func test_state() -> void:
	GameState.reset_progress()
	check(GameState.checkpoint == &"village" and not GameState.companion_unlocked, "New game starts at village with companion locked")
	GameState.friend_ids.append("fixture_friend")
	GameState.quiz_progress = 2
	GameState.companion_unlocked = true
	check(GameState.save_checkpoint(), "Checkpoint writes locally")
	GameState.reset_progress()
	check(GameState.load_checkpoint(), "Checkpoint reloads")
	check(GameState.friend_ids == ["fixture_friend"] and GameState.quiz_progress == 2 and GameState.companion_unlocked, "Checkpoint preserves future friend/quiz/companion contract")
	for payload: String in ["{broken", "{}", '{"version":1,"checkpoint":"unknown"}', '{"version":1,"checkpoint":"village","friend_ids":7}', '{"version":1,"checkpoint":"village","quiz_progress":"broken"}', '{"version":1,"checkpoint":"village","companion_unlocked":"yes"}']:
		var file: FileAccess = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		file.store_string(payload)
		file.close()
		check(not GameState.load_checkpoint(), "Malformed checkpoint rejected: %s" % payload)
	check(GameState.companion_unlocked, "Invalid checkpoint does not partially mutate state")
	GameState.reset_progress()
	GameState.save_checkpoint()

func test_inputs_and_resources() -> void:
	for record: Array in [["move_forward", KEY_W, KEY_UP], ["move_back", KEY_S, KEY_DOWN], ["move_left", KEY_A, KEY_LEFT], ["move_right", KEY_D, KEY_RIGHT], ["interact", KEY_E, KEY_ENTER]]:
		for code: int in [record[1], record[2]]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			check(InputMap.action_has_event(record[0], event), "%s accepts physical key %s" % [record[0], OS.get_keycode_string(code)])
	for path: String in ["res://player/player.tscn", "res://vehicles/car.tscn", "res://missions/m01/mission_01.tscn", "res://core/piazza_arrival.tscn", "res://core/lab_preview.tscn", "res://missions/m04/mission_04.tscn"]:
		check(ResourceLoader.exists(path), "Scene resource available: " + path)
	var quiz: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/content/quiz.json"))
	check(quiz is Dictionary and quiz.questions.size() == 3, "Editable quiz reserves exactly three labeled placeholders")
	check(not DirAccess.dir_exists_absolute("res://references/private"), "Private raw references are outside runtime project")

func test_cinematics() -> void:
	CinematicDirector.finished.connect(_on_cinematic_finished)
	CinematicDirector.play(&"qa_skip", 10.0)
	CinematicDirector.skip()
	CinematicDirector.skip()
	check(_cinematic_finished == 1 and not CinematicDirector.is_playing(), "Repeated skip finalizes a cinematic exactly once")
	CinematicDirector.play(&"qa_cancel", 10.0)
	CinematicDirector.cancel()
	check(_cinematic_finished == 1, "Teardown cancel never emits completion")
	CinematicDirector.play(&"qa_hold", 10.0)
	key(KEY_SPACE, true)
	await get_tree().create_timer(0.25, false).timeout
	check(CinematicDirector.is_playing(), "Brief Space press does not skip")
	# Hold-to-skip runs in _process, so its test must use process time too.
	# A fixed number of physics ticks is unreliable during shader compilation.
	await get_tree().create_timer(0.65, false).timeout
	key(KEY_SPACE, false)
	check(not CinematicDirector.is_playing() and _cinematic_finished == 2, "Holding Space skips after threshold")
	CinematicDirector.finished.disconnect(_on_cinematic_finished)

func _on_cinematic_finished(_id: StringName) -> void:
	_cinematic_finished += 1

func test_worlds() -> void:
	for relative: String in ["santomobono/village", "road/road", "piazza_leo/piazza", "lab/lab", "graduation/graduation"]:
		var packed: PackedScene = load("res://world/%s.tscn" % relative)
		var world: Node3D = packed.instantiate()
		add_child(world)
		await frames(2)
		var markers: Node3D = world.get_node_or_null("Markers")
		check(markers != null and markers.get_child_count() >= 3, "World exposes marker contract: " + relative)
		for marker: Node3D in markers.get_children():
			var query := PhysicsRayQueryParameters3D.create(marker.global_position + Vector3.UP * 2, marker.global_position - Vector3.UP * 2, 1)
			check(not world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(), "Solid floor at %s/%s" % [relative, marker.name])
		world.queue_free()
		await get_tree().process_frame

func _box(parent: Node3D, position: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = position
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)

func test_player() -> void:
	UI.show_hud()
	await unlock_gameplay()
	var arena := Node3D.new()
	add_child(arena)
	_box(arena, Vector3(0,-.5,0), Vector3(80,1,80))
	_box(arena, Vector3(0,2,-12), Vector3(10,4,1))
	_box(arena, Vector3(0,2,2), Vector3(10,4,1))
	var packed: PackedScene = load("res://player/player.tscn")
	var player: CharacterBody3D = packed.instantiate()
	arena.add_child(player)
	player.teleport_to(Vector3.ZERO)
	await frames(25)
	check(player.is_on_floor() and absf(player.global_position.y) < 0.1, "Player foot capsule grounds on floor")
	check(player.get_camera().global_position.z < 2.0, "Camera collision arm retracts in front of wall")
	key(KEY_W, true)
	await frames(60)
	key(KEY_W, false)
	var walked: float = -player.global_position.z
	check(walked > 4 and walked < 5.5, "W produces real walking displacement")
	player.teleport_to(Vector3.ZERO)
	await frames(20)
	key(KEY_UP, true)
	key(KEY_SHIFT, true)
	await frames(60)
	key(KEY_UP, false)
	key(KEY_SHIFT, false)
	check(-player.global_position.z > walked * 1.4, "Arrow + Shift produces faster sprint")
	key(KEY_W, true)
	await frames(120)
	key(KEY_W, false)
	check(player.global_position.z > -11.4, "Sprint cannot pass a solid wall")
	player.set_control_enabled(false)
	var stopped: Vector3 = player.global_position
	key(KEY_W, true)
	await frames(30)
	key(KEY_W, false)
	check(player.global_position.distance_to(stopped) < 0.05, "Disabled player ignores movement")
	player.set_control_enabled(true)
	player.teleport_to(Vector3.ZERO)
	await frames(20)
	var camera_before: Vector3 = player.get_camera().global_position
	key(KEY_Q, true)
	await frames(25)
	key(KEY_Q, false)
	check(player.get_camera().global_position.distance_to(camera_before) > 0.5, "Keyboard camera orbit changes camera position")
	await tap(KEY_F)
	var target: Node3D = load("res://core/interactable.gd").new()
	target.position = Vector3(0,0,-1.6)
	arena.add_child(target)
	target.interacted.connect(func(_actor: Node3D) -> void: _interactions += 1)
	await frames(25)
	await tap(KEY_E)
	await tap(KEY_ENTER)
	check(_interactions == 2, "Both E and Enter trigger contextual interaction")
	player.global_position.y = -12
	await frames(3)
	check(player.global_position.y > -1 and player.global_position.distance_to(Vector3.ZERO) < 0.2, "Falling outside map safely restores player spawn")
	arena.queue_free()
	await get_tree().process_frame

func _control_in_view(control: Control, description: String) -> void:
	var valid: bool = is_instance_valid(control)
	if valid:
		var bounds: Rect2 = control.get_global_rect()
		valid = control.is_visible_in_tree() and bounds.size.x > 0 and bounds.size.y > 0 and get_viewport().get_visible_rect().grow(1).encloses(bounds)
	check(valid, description)

func test_ui_bounds() -> void:
	# These screen-space invariants caught real graphical clipping at integration.
	UI.show_hud()
	UI.show_banner("VERIFICA INTERFACCIA", "Un banner leggibile al centro dello schermo", 10.0)
	UI.set_subtitle("Segnaposto", "I sottotitoli devono rimanere completamente dentro lo schermo.")
	UI.set_prompt("E / Invio · Interagisci")
	UI.set_navigation(Vector3(10,0,0), Vector3.ZERO, 0.0)
	UI.set_drive_status(25.0, 50.0, 12.0)
	await frames(3)
	_control_in_view(UI.get("_banner"), "Mission banner is fully inside viewport")
	_control_in_view(UI.get("_subtitle_panel"), "Subtitle panel is fully inside viewport")
	_control_in_view(UI.get("_prompt"), "Interaction prompt is fully inside viewport")
	_control_in_view(UI.get("_navigation_label").get_parent(), "Navigation arrow and distance are fully inside viewport")
	_control_in_view(UI.get("_drive"), "Driving timer and controls are fully inside viewport")
	var arrow_angle: float = UI.get("_arrow").get("angle")
	check(arrow_angle > 1.5 and arrow_angle < 1.65, "Eastward objective points right when facing north")
	UI.show_pause()
	await frames(3)
	var pause_panel: Control
	for child: Node in UI.get("_modal").get_children():
		if child is PanelContainer:
			pause_panel = child
	_control_in_view(pause_panel, "Pause menu panel is fully inside viewport")
	UI.hide_pause()
	UI.show_main_menu()
	await frames(3)

func test_menu() -> void:
	UI.show_main_menu()
	await frames(3)
	var focus: Control = get_viewport().gui_get_focus_owner()
	check(focus is Button and "GIOCA" in focus.text, "Title screen gives keyboard focus to Play")
	await capture("01_menu")
	await tap(KEY_ENTER)
	check(UI.get("_page") == "instructions", "Play opens controls before gameplay")
	check(not get_tree().paused, "Instructions do not leave tree paused")
	await capture("02_instructions")
	UI.show_settings()
	await frames(3)
	check(get_viewport().gui_get_focus_owner() is HSlider, "Settings first slider has keyboard focus")
	var volume_before: float = UI.master_volume
	await tap(KEY_LEFT if volume_before >= 0.95 else KEY_RIGHT)
	check(not is_equal_approx(UI.master_volume, volume_before), "Keyboard arrows adjust actual audio settings")
	UI.master_volume = volume_before
	UI.call("_apply_volume")
	UI.call("_save_settings")
	await capture("03_settings")
	UI.show_main_menu()
	await frames(3)

func capture(label: String) -> void:
	if not captures:
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	var output: String = ProjectSettings.globalize_path("res://../artifacts/screenshots")
	DirAccess.make_dir_recursive_absolute(output)
	var result: Error = get_viewport().get_texture().get_image().save_png(output.path_join(label + ".png"))
	check(result == OK, "Saved real graphical viewport " + label)
	# Time stable views only; a short cinematic can finish during 120 draws.
	if label in ["05_greeting", "06_car_entry", "09_mission_passed"]:
		return
	await frames(20)
	var start: int = Time.get_ticks_usec()
	var count: int = 120
	for _i: int in range(count):
		await RenderingServer.frame_post_draw
	var seconds: float = float(Time.get_ticks_usec() - start) / 1000000.0
	var average: float = float(count) / maxf(seconds, 0.000001)
	print("RENDER MEASUREMENT %s: %d frames / %.3fs = %.1f presented FPS" % [label, count, seconds, average])
	_metrics.append({"scene": label, "frames": count, "seconds": seconds, "presented_fps": average, "viewport": str(get_viewport().get_visible_rect().size)})

func test_mission() -> void:
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await frames(25)
	check(UI.is_splash_visible() and SceneRouter.transitioning, "New game displays Wimbledon before loading village")
	check(is_equal_approx(SceneRouter.SPLASH_SECONDS, 10.0) and CinematicDirector.get("_remaining") > 9.0, "Intro transition starts with ten production seconds")
	await capture("00_wimbledon")
	await tap(KEY_ESCAPE)
	var splash_remaining: float = CinematicDirector.get("_remaining")
	await frames(30)
	check(is_equal_approx(CinematicDirector.get("_remaining"), splash_remaining), "Pause freezes splash countdown")
	await tap(KEY_ESCAPE)
	for _i: int in range(660):
		if not SceneRouter.transitioning:
			break
		await frames(1)
	var mission: Node3D = get_tree().current_scene as Node3D
	check(mission != null and mission.scene_file_path == "res://missions/m01/mission_01.tscn", "Keyboard Play -> instructions -> Mission 1 scene")
	if mission == null or mission.get("car") == null:
		check(false, "Mission 1 public actors available")
		return
	check(is_equal_approx(mission.drive_seconds, 50.0), "Normal journey uses production 50 second default")
	check(mission.state == 0, "Mission starts at greeting objective")
	await unlock_gameplay()
	await capture("04_village")
	var player: CharacterBody3D = mission.player
	key(KEY_UP, true)
	await frames(54)
	key(KEY_UP, false)
	await frames(6)
	check(player.global_position.z < 6.2 and player.global_position.z > 4.5, "Arrow movement reaches parents from spawn")
	await tap(KEY_E)
	check(CinematicDirector.is_playing() and not player.control_enabled, "Greeting interaction starts staged subtitle sequence")
	await capture("05_greeting")
	key(KEY_SPACE, true)
	await get_tree().create_timer(0.85, false).timeout
	key(KEY_SPACE, false)
	check(mission.state == 1, "Greeting skip advances safely to car encounter")
	await unlock_gameplay()
	await frames(200)
	check(mission.car.global_position.distance_to(Vector3(12,0,2)) < .3, "Scripted car stops at deterministic accessible point")
	key(KEY_RIGHT, true)
	await frames(119)
	key(KEY_RIGHT, false)
	await frames(6)
	key(KEY_UP, true)
	await frames(34)
	key(KEY_UP, false)
	await frames(8)
	check(player.global_position.distance_to(mission.car.global_position + Vector3(-1.3,0,.1)) < 3.0, "Arrow movement reaches car interaction")
	await tap(KEY_ENTER)
	check(mission.state == 2, "Enter begins explicit staged car theft")
	await tap(KEY_E)
	check(mission.state == 2, "Repeated interaction cannot duplicate entry")
	await capture("06_car_entry")
	key(KEY_SPACE, true)
	await get_tree().create_timer(0.85, false).timeout
	key(KEY_SPACE, false)
	check(mission.state == 3 and not player.visible and mission.car.control_enabled, "Entry skip finalizes player-to-car control handoff")
	check(mission.get("_driver").get_meta("pulled_and_shoved", false), "Skipped theft leaves the driver on the ground")
	await unlock_gameplay()
	var car: CharacterBody3D = mission.car
	var car_before: Vector3 = car.global_position
	car.set_control_enabled(false)
	key(KEY_UP, true)
	await frames(30)
	key(KEY_UP, false)
	check(car.global_position.distance_to(car_before) < 0.02, "Disabled car remains stationary")
	car.set_control_enabled(true)
	await tap(KEY_ESCAPE)
	check(get_tree().paused, "Escape pauses gameplay")
	var pause_before: Vector3 = car.global_position
	key(KEY_UP, true)
	await frames(30)
	key(KEY_UP, false)
	check(car.global_position.distance_to(pause_before) < 0.02, "Pause freezes vehicle simulation")
	await capture("07_pause")
	await tap(KEY_ESCAPE)
	check(not get_tree().paused, "Escape resumes gameplay")
	await unlock_gameplay()
	key(KEY_UP, true)
	for _i: int in range(600):
		await frames(1)
		if mission.on_road:
			break
	key(KEY_UP, false)
	check(mission.on_road and mission.state == 3, "Manual village driving reaches fictional connector")
	await frames(30)
	var stopped_elapsed: float = mission.drive_elapsed
	car.set_control_enabled(false)
	await frames(120)
	check(absf(mission.drive_elapsed - stopped_elapsed) < 0.02, "Stopped journey cannot complete by waiting")
	car.set_control_enabled(true)
	# Exercise recovery from a sideways car without altering progression values.
	var progress_before: float = mission.drive_distance
	car.global_position.x = 8.0
	car.rotation.y = 1.3
	await tap(KEY_R)
	check(absf(car.global_position.x) < .1 and absf(car.rotation.y) < .01, "R restores car to clear lane and heading")
	check(mission.drive_distance >= progress_before, "Recovery preserves journey progress")
	key(KEY_W, true)
	await frames(120)
	key(KEY_W, false)
	key(KEY_S, true)
	await frames(150)
	check(car.speed < -1.0, "S brakes and engages simplified reverse")
	var reverse_elapsed: float = mission.drive_elapsed
	await frames(90)
	key(KEY_S, false)
	check(is_equal_approx(mission.drive_elapsed, reverse_elapsed), "Sustained reverse cannot farm journey time")
	await tap(KEY_R)
	# Drive into a lateral boundary, then recover through the actual R action.
	car.rotation.y = -PI / 2.0
	key(KEY_W, true)
	await frames(120)
	key(KEY_W, false)
	check(car.global_position.x < 9.5, "Road guardrail prevents vehicle leaving map")
	await tap(KEY_R)
	key(KEY_W, true)
	key(KEY_D, true)
	await frames(30)
	key(KEY_W, false)
	key(KEY_D, false)
	check(car.rotation.y < -0.01, "D steers the moving vehicle")
	await tap(KEY_R)
	await capture("08_road")
	await unlock_gameplay()
	key(KEY_W, true)
	var drive_frames: int = 0
	_measure_drive = captures
	_drive_last_usec = 0
	for _i: int in range(4200):
		# Drive the actual directional keys through alternating bypass lanes.
		# No teleport, timer shortening or production automation is used.
		var lane: float = mission.road_events.call("get_clear_lane_x", car.global_position.z)
		var desired_yaw: float = clampf(-atan2(lane - car.global_position.x, 14.0), -0.28, 0.28)
		var yaw_error: float = angle_difference(car.rotation.y, desired_yaw)
		key(KEY_A, yaw_error > 0.025)
		key(KEY_D, yaw_error < -0.025)
		await frames(1)
		drive_frames += 1
		if mission.state != 3:
			break
	_measure_drive = false
	_write_drive_measurement()
	key(KEY_W, false)
	key(KEY_A, false)
	key(KEY_D, false)
	check(mission.state == 4, "Actual forward driving reaches arrival without leaving bounded road")
	check(mission.road_events.obstacle_hits == 0, "Keyboard steering avoids all four solid exam obstacles")
	check(mission.drive_elapsed >= 50.0 and mission.drive_distance >= 800.0, "Arrival requires both full journey time and meaningful distance")
	print("JOURNEY EVIDENCE: %.3fs progress, %.1fm, %d driven physics frames" % [mission.drive_elapsed, mission.drive_distance, drive_frames])
	MissionManager.mission_completed.connect(_on_mission_complete)
	CinematicDirector.skip()
	check(mission.state == 5 and _completed == 1, "Arrival skip completes Mission 1")
	check(not MissionManager.complete_mission(&"m01") and _completed == 1, "Repeated Mission 1 completion stays idempotent")
	check(GameState.checkpoint == &"piazza", "Successful departure persists university checkpoint")
	await capture("09_mission_passed")
	CinematicDirector.skip()
	await frames(2)
	check(UI.is_splash_visible() and CinematicDirector.get("_active_id") == &"splash_villa", "Villa illustration appears between driving and Piazza")
	await capture("09b_villa")
	for _i: int in range(660):
		if not SceneRouter.transitioning:
			break
		await frames(1)
	await frames(25)
	check(get_tree().current_scene.scene_file_path == "res://core/piazza_arrival.tscn", "Mission completion loads separate Piazza world")
	check(GameState.mission_id == &"m02_pending", "University endpoint correctly marks Mission 2 pending")
	await capture("10_piazza")
	MissionManager.mission_completed.disconnect(_on_mission_complete)
	var previous_scene: Node = get_tree().current_scene
	SceneRouter.restart_checkpoint()
	await frames(20)
	check(get_tree().current_scene != previous_scene and GameState.checkpoint == &"piazza", "Checkpoint restart reconstructs safe university entry")
	SceneRouter.return_to_menu()
	await frames(20)
	check(UI.get("_page") == "menu" and get_viewport().gui_get_focus_owner() is Button, "Return to menu restores keyboard focus")
	SceneRouter.continue_game()
	await frames(20)
	check(get_tree().current_scene.scene_file_path == "res://core/piazza_arrival.tscn", "Continue reloads completed Mission 1 checkpoint")
	SceneRouter.start_new_game()
	await frames(20)
	CinematicDirector.skip()
	await frames(20)
	await unlock_gameplay()
	var restarting: Node3D = get_tree().current_scene
	restarting.player.teleport_to(Vector3(0,0,5))
	await unlock_gameplay()
	await tap(KEY_E)
	check(CinematicDirector.is_playing(), "Restart fixture enters real greeting cinematic")
	await tap(KEY_ESCAPE)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await frames(25)
	check(get_tree().current_scene != restarting and get_tree().current_scene.state == 0, "Pause menu restart reconstructs initial Mission 1")
	check(not CinematicDirector.is_playing(), "Restart cancels departing cinematic without stale completion")

func _on_mission_complete(id: StringName) -> void:
	if id == &"m01":
		_completed += 1

func test_pending_entries() -> void:
	check(ResourceLoader.exists("res://missions/m04/mission_04.tscn"), "Mission 4 has real pending scene entry")
	SceneRouter.go_to(&"lab")
	await frames(20)
	check(GameState.mission_id == &"m03_pending" and get_tree().current_scene.get("player") != null, "Laboratory preview has playable entry and honest pending status")
	GameState.companion_unlocked = true
	SceneRouter.go_to(&"graduation")
	await frames(20)
	check(GameState.mission_id == &"m04_pending", "Graduation scene does not claim unspecified mission completed")
	check(get_tree().current_scene.get_node_or_null("CompanionSpawnReserved") != null, "Graduation preserves companion-unlocked spawn reservation")
