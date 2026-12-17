extends Node
## Runs real mission/UI input and physics. The entrance approach is a documented
## QA spawn fixture; question choices, feedback, exam and routing are production.

const OUTPUT: String = "res://../artifacts/m02"
var assertions: int = 0
var failures: int = 0
var captures: bool = false
var _movie: bool = false
var _started_usec: int = 0
var _game_time: float = 0.0
var _save_backup: PackedByteArray
var _save_existed: bool = false
var _mission: Node3D
var _completion_count: int = 0
var _impact_count: int = 0
var _layouts: Dictionary = {"gabri": {}, "mich": {}, "sam": {}}
var _pictures: Array[Dictionary] = []
var _metrics: Array[Dictionary] = []
var _exam_frames: Array[float] = []
var _measure_exam: bool = false
var _last_render_usec: int = 0
var _natural_final_position: Vector3
var _natural_written: int = 0
var _natural_exam_seconds: float = 0.0

func _process(delta: float) -> void:
	if not get_tree().paused:
		_game_time += delta
	if _started_usec > 0 and Time.get_ticks_usec() - _started_usec > 600000000:
		_started_usec = 0
		printerr("FAIL: Mission 2 QA watchdog expired")
		clear_input()
		get_tree().paused = false
		_restore_save()
		get_tree().quit(1)

func check(condition: bool, description: String) -> void:
	assertions += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + description)

func frames(count: int) -> void:
	for _index: int in range(count):
		await get_tree().physics_frame

func seconds(duration: float) -> void:
	# Mission feedback and hold input run in process time, not physics-tick counts.
	await get_tree().create_timer(duration, false).timeout
	await frames(2)

func key(code: int, pressed: bool, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)

func tap(code: int) -> void:
	key(code, true)
	await frames(2)
	key(code, false)
	await frames(2)

func clear_input() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"interact", &"pause", &"skip_cinematic", &"ui_accept"]:
		Input.action_release(action)
	for code: int in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_E, KEY_1, KEY_2, KEY_3, KEY_4]:
		key(code, false)

func run_suite(graphical: bool = false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	captures = graphical
	_movie = "--m02-movie" in OS.get_cmdline_user_args()
	_started_usec = Time.get_ticks_usec()
	_save_existed = FileAccess.file_exists(GameState.SAVE_PATH)
	if _save_existed:
		_save_backup = FileAccess.get_file_as_bytes(GameState.SAVE_PATH)
	if captures:
		get_tree().root.mode = Window.MODE_FULLSCREEN
		RenderingServer.frame_post_draw.connect(_on_rendered_frame)
	set_resolution(Vector2i(1920, 1080))
	print("M02 QA ENGINE: %s; GPU=%s; renderer=%s; graphical=%s; movie=%s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(), captures, _movie])
	clear_input()
	SceneRouter.return_to_menu()
	await frames(10)
	await test_save_contract()
	await test_missing_images()
	MissionManager.mission_completed.connect(_on_completed)
	await test_entrance()
	if is_instance_valid(_mission) and _mission.get("panel") != null:
		await test_navigation_and_latches()
		await test_wrong_choices()
		await test_restart()
		await test_natural_completion()
		await test_skipped_exam()
	clear_input()
	get_tree().paused = false
	CinematicDirector.cancel()
	SceneRouter.return_to_menu()
	await frames(10)
	_restore_save()
	var meow: AudioStreamPlayer = UI.get("_meow") as AudioStreamPlayer
	if is_instance_valid(meow):
		meow.stop()
		meow.stream = null
	# Accelerated fixed-FPS simulation still uses a real-clock audio mixer.
	# Let queued stop commands release the last playback voices before teardown.
	if not captures:
		OS.delay_msec(75)
		await get_tree().process_frame
	var report: Dictionary = {
		"assertions": assertions, "failures": failures, "graphical": captures, "movie": _movie,
		"engine": Engine.get_version_info(), "gpu": RenderingServer.get_video_adapter_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"render_target": str(get_viewport().get_texture().get_size()) if captures else "headless",
		"scaling_3d_scale": get_viewport().scaling_3d_scale,
		"vsync_mode": DisplayServer.window_get_vsync_mode() if captures else -1,
		"natural_exam_seconds": _natural_exam_seconds,
		"pictures": _pictures, "performance": _metrics,
		"scope": "Actual keyboard/mouse Mission 2 integration. Entrance last-metres spawn is a QA fixture; real interactions, attempt timings, 13s first-person exam and loading routes execute normally. Movie mode uses fixed30 simulation and is not a performance result.",
		"supporting_test": "tools/assets/test_m02_catalog.gd separately covers seeded permutations, all four correctness positions, every invalid manifest and atomic catalog failure.",
	}
	var output: String = ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output)
	var file: FileAccess = FileAccess.open(output.path_join("report_movie.json" if _movie else "report_graphical.json" if captures else "report_headless.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  "))
	var elapsed: float = float(Time.get_ticks_usec() - _started_usec) / 1000000.0
	print("M02 QA RESULT: %d assertions, %d failures, %.2fs wall time" % [assertions, failures, elapsed])
	SceneRouter.quit_game(0 if failures == 0 else 1)

func _restore_save() -> void:
	if _save_existed:
		var file: FileAccess = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_buffer(_save_backup)
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))

func set_resolution(value: Vector2i) -> void:
	var window: Window = get_tree().root
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_size = value
	if captures:
		DisplayServer.window_set_size(value)
	else:
		window.size = value
	get_viewport().scaling_3d_scale = 1.0

func _on_completed(id: StringName) -> void:
	if id == &"m02":
		_completion_count += 1

func _on_impact() -> void:
	_impact_count += 1

func _state_snapshot() -> Dictionary:
	return {"mission": str(GameState.mission_id), "objective": str(GameState.objective_id), "checkpoint": str(GameState.checkpoint), "friends": GameState.friend_ids.duplicate(), "quiz": GameState.quiz_progress, "companion": GameState.companion_unlocked, "completed": GameState.completed_missions.duplicate()}

func _save_payload(data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func test_save_contract() -> void:
	_save_payload({"version": 1, "mission_id": "m02_pending", "objective_id": "arrival", "checkpoint": "piazza", "friend_ids": ["legacy_friend"], "quiz_progress": 0, "companion_unlocked": false})
	check(GameState.load_checkpoint() and GameState.friend_ids == ["legacy_friend"] and GameState.completed_missions.is_empty(), "Legacy v1 checkpoint remains valid without completed_missions")
	_save_payload({"version": 1, "mission_id": "m03_pending", "objective_id": "robot_entry", "checkpoint": "lab", "friend_ids": ["gabri", "mich", "sam"], "quiz_progress": 1, "companion_unlocked": true, "completed_missions": ["m01", "m02", "m02"]})
	check(GameState.load_checkpoint() and GameState.friend_ids == ["gabri", "mich", "sam"] and GameState.completed_missions == ["m01", "m02"], "New save restores recruited gang and idempotent completion flags")
	var before: Dictionary = _state_snapshot()
	for invalid: Variant in [7, ["m02", 4], ["unknown_mission"]]:
		_save_payload({"version": 1, "checkpoint": "classroom", "friend_ids": [], "quiz_progress": 0, "companion_unlocked": false, "completed_missions": invalid})
		check(not GameState.load_checkpoint() and _state_snapshot() == before, "Corrupt completion data is rejected without partial state changes")
	GameState.reset_progress()
	GameState.mark_mission_completed(&"m01")
	GameState.save_checkpoint()

func test_missing_images() -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/content/m02_gang.json"))
	source.questions[2].images[0].path = "res://assets/minigames/gang_recognition/sam/sam_required_missing.png"
	source.questions[2].images[0].original_filename = "sam_required_missing.png"
	var path: String = "user://qa_m02_missing_manifest.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(source))
	file.close()
	var catalog: RefCounted = load("res://missions/m02/gang_catalog.gd").new() as RefCounted
	check(not bool(catalog.call("load_catalog", path)), "Missing required portrait prevents production-ready catalog")
	check("sam_required_missing.png" in " ".join(catalog.get("errors")), "Missing-asset diagnostic reports the exact filename")
	check((catalog.get("questions") as Array).is_empty() and (catalog.get("textures") as Dictionary).is_empty(), "Missing image cannot expose a partial playable catalog")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _wait_route(maximum: float = 15.0) -> bool:
	var start: float = _game_time
	while SceneRouter.transitioning and _game_time - start < maximum:
		await get_tree().process_frame
	await frames(3)
	return not SceneRouter.transitioning

func _wait_state(value: int, maximum: float = 6.0) -> bool:
	var start: float = _game_time
	while is_instance_valid(_mission) and int(_mission.get("state")) != value and _game_time - start < maximum:
		await get_tree().process_frame
	return is_instance_valid(_mission) and int(_mission.get("state")) == value

func _wait_input(maximum: float = 2.0) -> bool:
	var start: float = _game_time
	while is_instance_valid(_mission) and not bool(_mission.get("panel").get("input_enabled")) and _game_time - start < maximum:
		await get_tree().process_frame
	return is_instance_valid(_mission) and bool(_mission.get("panel").get("input_enabled"))

func _attach_mission() -> bool:
	_mission = get_tree().current_scene as Node3D
	var ready: bool = _mission != null and _mission.scene_file_path == "res://missions/m02/mission_02.tscn" and _mission.get("panel") != null
	check(ready, "Playable Mission 2 classroom and panel are available")
	if ready:
		var panel: Control = _mission.get("panel") as Control
		if not panel.is_connected("failure_impact", _on_impact):
			panel.connect("failure_impact", _on_impact)
	return ready

func test_entrance() -> void:
	SceneRouter.go_to(&"piazza")
	await _wait_route()
	var piazza: Node3D = get_tree().current_scene as Node3D
	check(piazza != null and piazza.get("entrance") != null, "Existing walkable Piazza exposes its university entrance interaction")
	if piazza == null or piazza.get("entrance") == null:
		return
	var player: PlayerController = piazza.get("player") as PlayerController
	player.teleport_to(Vector3(0, 0, -27))
	UI.block_gameplay_input(0.0)
	await seconds(0.3)
	key(KEY_W, true)
	await seconds(0.3)
	key(KEY_W, false)
	check(player.global_position.distance_to(piazza.get("entrance").global_position) < 3.2, "Keyboard walking reaches the entrance from a last-metres spawn fixture")
	await tap(KEY_E)
	check(bool(piazza.get("activated")) and not player.control_enabled and not bool(piazza.get("entrance").get("interaction_enabled")), "Entrance E locks movement and repeated interaction before fading")
	var before: Vector3 = player.global_position
	key(KEY_W, true)
	await seconds(0.20)
	key(KEY_W, false)
	check(player.global_position.distance_to(before) < 0.02, "Entrance transition ignores movement input")
	var start: float = _game_time
	while not UI.is_splash_visible() and _game_time - start < 2.0:
		await get_tree().process_frame
	check(UI.is_splash_visible() and SceneRouter.transitioning and CinematicDirector.get("_active_id") == &"splash_campus", "University entrance displays the dedicated Campus loading screen")
	await capture("00_entrance_loading", "Actual entrance loading transition", true)
	key(KEY_SPACE, true)
	await seconds(0.85)
	key(KEY_SPACE, false)
	await _wait_route()
	if not _attach_mission():
		return
	check(int(_mission.get("state")) == 0 and GameState.checkpoint == &"classroom", "Classroom begins at the Mission 2 introduction checkpoint")
	check(bool(_mission.get("catalog").get("production_ready")) and (_mission.get("catalog").get("textures") as Dictionary).size() == 12, "All twelve unchanged supplied portraits preload before recognition")
	check(bool(_mission.get("audio").get("_ambience").get("playing")), "Classroom ambience starts locally")
	await _wait_input()
	await capture("01_introduction", "Mission title and Italian introduction in the real classroom")
	await tap(KEY_ENTER)
	check(await _wait_state(1), "Intro Enter starts the first recognition question")
	await _wait_input()
	_record_layout()
	await capture("02_gabri_question", "Randomized Gabri recognition question with current-position numbers")
	await profile_view("recognition", 1.5)
	check(_labels_are_private(), "Visible interface exposes no filenames, asset IDs or correctness identifiers")

func _labels_are_private() -> bool:
	var pattern := RegEx.new()
	pattern.compile("(?i)(gabri|mich|sam)[_-]?[1-4]|\\.png|\\.jpe?g|res://|correct_id")
	var panel: Control = _mission.get("panel") as Control
	for node: Node in panel.find_children("*", "", true, false):
		if node is Control and node.is_visible_in_tree():
			if not node.tooltip_text.is_empty() and pattern.search(node.tooltip_text) != null:
				return false
			if node is Label and pattern.search(node.text) != null:
				return false
	return true

func _record_layout() -> void:
	var session: RefCounted = _mission.get("session") as RefCounted
	var question: Dictionary = session.call("current_question")
	var ids: Array[String] = []
	for choice: Dictionary in session.get("choices"):
		ids.append(str(choice.id))
	_layouts[str(question.id)]["|".join(ids)] = true

func _choice_index(correct: bool, variant: int = 0) -> int:
	var session: RefCounted = _mission.get("session") as RefCounted
	var question: Dictionary = session.call("current_question")
	var matched: int = 0
	var choices: Array = session.get("choices")
	for index: int in range(choices.size()):
		if (str(choices[index].id) == str(question.correct_id)) == correct:
			if matched == variant:
				return index
			matched += 1
	return -1

func _answer(correct: bool, variant: int = 0, mouse: bool = false) -> void:
	await _wait_input()
	_record_layout()
	var index: int = _choice_index(correct, variant)
	check(index >= 0 and index < 4, "Requested correct/distractor choice exists in the randomized layout")
	if index < 0:
		return
	if mouse:
		var card: Control = _mission.get("panel").get("cards")[index] as Control
		var at: Vector2 = card.get_global_rect().get_center()
		var motion := InputEventMouseMotion.new()
		motion.position = at
		motion.global_position = at
		Input.parse_input_event(motion)
		await frames(2)
		for pressed: bool in [true, false]:
			var button := InputEventMouseButton.new()
			button.position = at
			button.global_position = at
			button.button_index = MOUSE_BUTTON_LEFT
			button.pressed = pressed
			Input.parse_input_event(button)
			await frames(2)
	else:
		await tap(KEY_1 + index)

func test_navigation_and_latches() -> void:
	var panel: Control = _mission.get("panel") as Control
	check(int(panel.get("columns")) == 4, "Native1920 interface displays one row of four images")
	await tap(KEY_RIGHT)
	check(int(panel.get("selected_index")) == 1, "Right arrow moves visible selection")
	await tap(KEY_ESCAPE)
	check(get_tree().paused, "Escape pauses the recognition interface")
	await tap(KEY_LEFT)
	check(int(panel.get("selected_index")) == 1, "Paused UI does not move portrait selection")
	await tap(KEY_ESCAPE)
	await frames(5)
	check(not get_tree().paused and get_viewport().gui_get_focus_owner() == panel.get("cards")[1], "Resume restores focus to the selected portrait")
	set_resolution(Vector2i(1280, 720))
	await frames(5)
	check(int(panel.get("columns")) == 2, "1280px interface switches to responsive2x2 cards")
	await tap(KEY_S)
	check(int(panel.get("selected_index")) == 3, "WASD navigation moves by grid rows")
	set_resolution(Vector2i(1920, 1080))
	await frames(5)
	var index: int = _choice_index(true)
	while int(panel.get("selected_index")) != index:
		await tap(KEY_RIGHT)
	key(KEY_ENTER, true)
	check(await _wait_state(2, 0.6), "Enter confirms the selected correct portrait")
	key(KEY_ENTER, true, true)
	await seconds(1.45)
	check(int(_mission.get("state")) == 1 and int(_mission.get("session").get("question_index")) == 1 and not bool(panel.get("input_enabled")), "Held/repeated Enter cannot answer the next question")
	key(KEY_ENTER, false)
	await _wait_input()
	check(bool(panel.get("input_enabled")), "Releasing Enter rearms the next question")
	await _answer(false, 0, true)
	check(int(_mission.get("state")) == 3, "Actual mouse click can select a distractor and trigger WASTED")
	await _wait_state(1, 4.0)
	check(GameState.friend_ids.is_empty() and int(_mission.get("session").get("question_index")) == 0, "Failure after recruitment returns directly to Gabri with empty gang")

func test_wrong_choices() -> void:
	for question_index: int in range(3):
		for variant: int in range(3):
			for _previous: int in range(question_index):
				await _answer(true)
				if not await _wait_state(1, 2.0):
					check(false, "Correct feedback automatically advances to the requested wrong-answer question")
					return
			await _answer(false, variant)
			check(int(_mission.get("state")) == 3 and not bool(_mission.get("panel").get("input_enabled")), "Distractor %d on question%d fails immediately and locks input" % [variant + 1, question_index + 1])
			var attempt: int = _mission.get("session").get("attempt_count")
			var impact_before: int = _impact_count
			await tap(KEY_1)
			await tap(KEY_4)
			await seconds(0.60)
			check(int(_mission.get("state")) == 3 and _impact_count == impact_before + 1, "WASTED audiovisual impact is synchronized once despite repeated selections")
			if question_index == 0 and variant == 0:
				await capture("04_wasted", "Actual failure overlay: wrong card, grayscale, vignette and centered red text")
				await tap(KEY_ESCAPE)
				var remaining: float = _mission.get("feedback_remaining")
				var failure_time: float = _mission.get("panel").get("_failure_time")
				await frames(20)
				check(is_equal_approx(remaining, _mission.get("feedback_remaining")) and is_equal_approx(failure_time, _mission.get("panel").get("_failure_time")), "Pause freezes both WASTED effects and retry countdown")
				await tap(KEY_ESCAPE)
			check(await _wait_state(1, 4.0), "WASTED automatically starts a new unlimited attempt")
			await _wait_input()
			check(int(_mission.get("session").get("question_index")) == 0 and int(_mission.get("session").get("attempt_count")) == attempt + 1 and GameState.friend_ids.is_empty(), "Retry resets all recruitment and increments exactly one attempt")
			check(float(_mission.get("panel").get("failure_strength")) == 0.0 and not bool(_mission.get("panel").get("_failure_effect").get("visible")), "Retry removes grayscale and failure overlay before input resumes")
			check(_labels_are_private(), "Retry never reveals correct-answer IDs or filenames")
	for friend: String in ["gabri", "mich", "sam"]:
		check((_layouts[friend] as Dictionary).size() > 1, "Independent new attempts vary the visible layout for " + friend)

func test_restart() -> void:
	await _answer(true)
	await _wait_state(1, 2.0)
	var before: Node3D = _mission
	SceneRouter.restart_checkpoint()
	await _wait_route()
	if not _attach_mission():
		return
	check(_mission != before and int(_mission.get("state")) == 0 and GameState.checkpoint == &"classroom" and GameState.friend_ids.is_empty(), "Checkpoint restart reconstructs Mission2 intro without replaying Mission1")
	await _wait_input()
	await tap(KEY_ENTER)
	await _wait_state(1)
	await _wait_input()

func test_natural_completion() -> void:
	for question_index: int in range(3):
		await _answer(true, 0, question_index == 1)
		check(int(_mission.get("state")) == 2 and GameState.friend_ids.size() == question_index + 1, "Correct answer recruits the next friend exactly once")
		check(_mission.get("panel").get("_progress").get("text") == "GANG: %d/3" % (question_index + 1), "Recruitment counter and slots update immediately")
		if question_index == 0:
			await capture("03_correct_answer", "Actual gold/green recruitment feedback and filled gang slot")
		if question_index < 2:
			check(await _wait_state(1, 2.0), "Correct feedback advances without a confirmation screen")
			await _wait_input()
	check(await _wait_state(4, 2.0), "Three correct choices present the complete gang")
	await capture("05_gang_complete", "Three supplied correct portraits and gang-complete presentation")
	check(GameState.friend_ids == ["gabri", "mich", "sam"] and (_mission.get("panel").get("_team_cards") as Array).size() == 3, "Gabri, Mich and Sam are all recruited in the required order")
	check(await _wait_state(5, 4.0), "Team presentation automatically starts the examination cinematic")
	var stage: Node3D = _mission.get("stage") as Node3D
	var start: float = _game_time
	_measure_exam = captures and not _movie
	_last_render_usec = 0
	_exam_frames.clear()
	await seconds(1.0)
	check(stage.get("exam_phase") == &"begin" and get_viewport().get_camera_3d() == stage.get("exam_camera"), "Exam begins from the protagonist's seated first-person camera")
	await capture("06a_exam_begin", "First-person examination begins: sleeves, hands, pen, professor and desk")
	await seconds(3.0)
	check(stage.get("exam_phase") == &"struggle" and int(stage.get("written_characters")) == 0, "Struggle shot shows the initially unanswered paper")
	await capture("06b_exam_struggle", "First-person look down at the mostly empty paper")
	await seconds(3.5)
	check(stage.get("exam_phase") == &"friend" and str(stage.get("recruited_friend_id")) in GameState.friend_ids, "First-person head turn looks at a recruited friend's completed paper")
	await capture("06c_exam_friend", "First-person sideways glance at the recruited friend's completed equations")
	await seconds(3.0)
	check(stage.get("exam_phase") == &"copy" and int(stage.get("written_characters")) > 0, "Copy phase progressively writes the own examination paper")
	await capture("06d_exam_copy", "First-person animated copying with equations appearing on the own paper")
	check(await _wait_state(6, 4.0), "Natural thirteen-second exam reaches MISSION PASSED")
	_natural_exam_seconds = _game_time - start
	_measure_exam = false
	if not _exam_frames.is_empty():
		_metrics.append(_frame_report("natural_exam", _exam_frames))
	_natural_written = int(stage.get("written_characters"))
	_natural_final_position = (stage.get("exam_camera") as Camera3D).position
	check(_natural_exam_seconds >= 12.9 and _natural_exam_seconds < 13.4 and _natural_written > 150, "Natural cinematic keeps its production13s duration and fully written final paper")
	check(_completion_count == 0 and not bool(_mission.get("completed")), "Mission completion is deferred until the passed presentation ends")
	await capture("07_mission_passed", "Actual Mission2 passed banner and recruitment statistics")
	check(await _wait_state(7, 5.0), "Passed presentation automatically marks mission complete")
	check(GameState.checkpoint == &"lab" and GameState.completed_missions.has("m02") and _completion_count == 1, "Mission2 completion and laboratory checkpoint persist exactly once")
	check(not MissionManager.complete_mission(&"m02") and _completion_count == 1, "Repeated completion cannot emit duplicate mission success")
	var start_loading: float = _game_time
	while not UI.is_splash_visible() and _game_time - start_loading < 2.0:
		await get_tree().process_frame
	check(UI.is_splash_visible() and CinematicDirector.get("_active_id") == &"splash_politecnico", "Mission2 departure opens the Politecnico illustration")
	await capture("08_lab_loading", "Politecnico illustration before the robotics lab")
	CinematicDirector.skip()
	await _wait_route()
	check(get_tree().current_scene.scene_file_path == "res://missions/m03/mission_03.tscn" and GameState.friend_ids == ["gabri", "mich", "sam"], "Mission3 receives completed Mission2 and the recruited gang")
	check(GameState.load_checkpoint() and GameState.checkpoint == &"lab" and GameState.completed_missions.has("m02"), "Restarting from disk retains Mission2 completion and the Mission3 boundary")

func test_skipped_exam() -> void:
	SceneRouter.go_to(&"classroom")
	await _wait_route()
	if not _attach_mission():
		return
	await _wait_input()
	await tap(KEY_ENTER)
	await _wait_state(1)
	for question_index: int in range(3):
		await _answer(true)
		await _wait_state(1 if question_index < 2 else 4, 2.0)
	await _wait_state(5, 4.0)
	key(KEY_SPACE, true)
	await seconds(0.85)
	key(KEY_SPACE, false)
	check(int(_mission.get("state")) == 6, "Holding Space skips the examination into the passed presentation")
	var stage: Node3D = _mission.get("stage") as Node3D
	check(int(stage.get("written_characters")) == _natural_written and (stage.get("exam_camera") as Camera3D).position.distance_to(_natural_final_position) < 0.01, "Exam skip applies the same fully written final pose as natural completion")
	CinematicDirector.skip()
	CinematicDirector.skip()
	CinematicDirector.skip()
	await _wait_route()
	check(_completion_count == 2 and GameState.completed_missions.count("m02") == 1 and GameState.checkpoint == &"lab", "Rapid skips complete one mission run and preserve idempotent saved completion")

func _on_rendered_frame() -> void:
	if not _measure_exam:
		return
	var now: int = Time.get_ticks_usec()
	if _last_render_usec > 0 and not get_tree().paused:
		_exam_frames.append(float(now - _last_render_usec) / 1000.0)
	_last_render_usec = now

func _frame_report(id: String, values: Array[float]) -> Dictionary:
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	var total: float = 0
	for sample: float in sorted:
		total += sample
	return {"view": id, "frames": sorted.size(), "seconds": total / 1000.0, "presented_fps": sorted.size() * 1000.0 / maxf(total, 0.001), "p95_ms": sorted[mini(sorted.size() - 1, int(ceil(sorted.size() * 0.95)) - 1)], "p99_ms": sorted[mini(sorted.size() - 1, int(ceil(sorted.size() * 0.99)) - 1)], "scope": "Presented-frame wall time including CPU/driver/compositor; VSync setting reported separately. PNG readback/disk pauses excluded. Not GPU timestamp queries."}

func profile_view(id: String, duration: float) -> void:
	if not captures or _movie:
		return
	await frames(20)
	var values: Array[float] = []
	var start: int = Time.get_ticks_usec()
	var before: int = start
	while values.size() < 90 or float(Time.get_ticks_usec() - start) / 1000000.0 < duration:
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		values.append(float(now - before) / 1000.0)
		before = now
	_metrics.append(_frame_report(id, values))

func capture(id: String, description: String, entrance_fixture: bool = false) -> void:
	if not captures:
		return
	var was_paused: bool = get_tree().paused
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	var screenshot: Image = get_viewport().get_texture().get_image()
	check(screenshot.get_width() == 1920 and screenshot.get_height() == 1080, "Native1920x1080 capture: " + id)
	var output: String = ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output)
	check(screenshot.save_png(output.path_join(id + ".png")) == OK, "Actual gameplay viewport saved: " + id)
	_pictures.append({"file": id + ".png", "description": description, "entrance_spawn_fixture": entrance_fixture, "dimensions": str(screenshot.get_size()), "render_frame": Engine.get_frames_drawn()})
	get_tree().paused = was_paused
	_last_render_usec = 0 # PNG readback/disk time is not a presented-frame sample.
