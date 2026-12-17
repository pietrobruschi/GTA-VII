extends Node
## Real keyboard/scene integration. Use isolated GTA_LOCAL_STATE_DIR for this run.

const LAB_PATH: String = "res://missions/m03/mission_03.tscn"
const QUIZ: int = 1
const ACCEPTED: int = 2
const DUEL: int = 3
const ESCORT: int = 4
var assertions: int = 0
var failures: int = 0
var completion_count: int = 0
var capture: bool
var _saved: PackedByteArray
var _had_save: bool
var _started: int

func run_suite() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started = Time.get_ticks_msec()
	capture = "--m03-capture" in OS.get_cmdline_user_args()
	_had_save = GameState.has_checkpoint()
	if _had_save:
		_saved = FileAccess.get_file_as_bytes(GameState.SAVE_PATH)
	if capture and DisplayServer.get_name() == "headless":
		check(false, "Graphical viewport available")
		_finish()
		return
	if capture:
		var window: Window = get_tree().root
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		window.content_scale_size = Vector2i(1280, 720)
		window.size = Vector2i(1280, 720)
	MissionManager.mission_completed.connect(_on_completion)
	GameState.reset_progress()
	GameState.friend_ids.assign(["gabri", "mich", "sam"])
	GameState.mark_mission_completed(&"m02")
	SceneRouter.go_to_with_splash(&"lab", &"politecnico")
	await frames(3)
	check(UI.is_splash_visible() and CinematicDirector.get("_active_id") == &"splash_politecnico", "Politecnico illustration opens before the lab")
	await picture("01_politecnico")
	CinematicDirector.skip()
	await frames(15)
	var lab: Node3D = get_tree().current_scene as Node3D
	check(lab.scene_file_path == LAB_PATH and GameState.mission_id == &"m03", "Lab is the playable Mission 3 checkpoint")
	if lab.scene_file_path != LAB_PATH or lab.get("entrance") == null:
		_finish()
		return
	var player: PlayerController = lab.get("player")
	var near: Interactable = lab.get("entrance")
	var exit: Interactable = lab.get("exit")
	check(not near.can_interact(player) and not exit.interaction_enabled, "Walk to the near robot before quiz or exit")
	check(GameState.friend_ids == ["gabri", "mich", "sam"], "Mission 2 gang remains in progress state")
	await seconds(0.35)
	await walk_to(near, player)
	check(near.can_interact(player), "Keyboard walking reaches the robot through the lab entrance")
	await picture("02_lab")
	await key(KEY_ENTER, true)
	check(int(lab.get("state")) == QUIZ and not player.control_enabled, "Enter starts the quiz and suspends walking")
	check(GameState.quiz_progress == 0, "Opening Enter does not select an answer")
	await key(KEY_ENTER, false)
	await seconds(0.15)
	var panel: Control = lab.get("panel")
	panel.emit_signal("answer_selected", -1)
	panel.emit_signal("answer_selected", 3)
	check(GameState.quiz_progress == 0, "Out-of-range selections leave the question open")
	await picture("03_quiz")
	await tap(KEY_1)
	check(int(lab.get("state")) == ACCEPTED and GameState.quiz_progress == 1, "Option one is accepted")
	panel.emit_signal("answer_selected", 2)
	check(GameState.quiz_progress == 1, "Repeated events cannot advance past feedback")
	await seconds(1.05)
	await picture("03b_question_claude")
	await tap(KEY_2)
	check(GameState.quiz_progress == 2, "Option two is accepted")
	await seconds(1.05)
	await picture("03c_question_grades")
	await tap(KEY_3)
	check(GameState.quiz_progress == 3, "Option three is accepted")
	await seconds(1.1)
	check(int(lab.get("state")) == DUEL and CinematicDirector.is_playing(), "All three answers trigger the scripted duel")
	var duel: Node3D = lab.get("duel")
	await seconds(2.6)
	await picture("04_scanner")
	UI.show_pause()
	var before: float = duel.get("elapsed")
	await frames(20)
	check(is_equal_approx(before, float(duel.get("elapsed"))), "Pause freezes duel and director")
	UI.hide_pause()
	var duel_constants: Dictionary = (duel.get_script() as Script).get_script_constant_map()
	while float(duel.get("elapsed")) < float(duel_constants.EQUIP_AT) + 1.5 and int(lab.get("state")) == DUEL:
		await get_tree().process_frame
	await picture("04b_aim")
	while float(duel.get("elapsed")) < float(duel_constants.PULSE_AT) + 0.1 and int(lab.get("state")) == DUEL:
		await get_tree().process_frame
	await picture("05_pulse")
	while float(duel.get("elapsed")) < float(duel_constants.SHUTDOWN_AT) + 1.2 and int(lab.get("state")) == DUEL:
		await get_tree().process_frame
	await picture("05b_tiago_shutdown")
	await seconds(float(duel_constants.DURATION) - float(duel.get("elapsed")) + 0.3)
	check(int(lab.get("state")) == ESCORT and bool(duel.get("pulse_fired")), "Natural duel fires once and returns player control")
	check(GameState.companion_unlocked and GameState.quiz_progress == 3 and completion_count == 1, "Duel completes Mission 3 and unlocks the companion once")
	check(GameState.load_checkpoint() and GameState.checkpoint == &"lab" and GameState.completed_missions.has("m03"), "Lab checkpoint retains the unlocked companion")
	await walk_to(exit, player)
	var robot: Node3D = lab.get("companion")
	check(exit.can_interact(player), "Player can walk to the exit after the duel")
	check(robot.global_position.distance_to(player.global_position) < 6.5, "Robot follows actual player movement toward the exit")
	await picture("06_companion")
	await tap(KEY_E)
	await seconds(0.8)
	check(UI.is_splash_visible() and CinematicDirector.get("_active_id") == &"splash_robot_boss", "Exit uses the boss and robot illustration")
	await picture("07_boss")
	CinematicDirector.skip()
	await frames(15)
	var finale: Node3D = get_tree().current_scene as Node3D
	check(finale.scene_file_path == "res://missions/m04/mission_04.tscn" and finale.get("companion") != null, "Final space respawns the same companion")
	check(GameState.load_checkpoint() and GameState.checkpoint == &"graduation" and GameState.companion_unlocked, "Companion persists to the next saved checkpoint")
	SceneRouter.restart_checkpoint()
	await frames(15)
	finale = get_tree().current_scene as Node3D
	robot = finale.get("companion")
	check(robot != null, "Checkpoint restart restores the follower")
	if robot != null:
		var before_follow: Vector3 = robot.global_position
		OS.delay_msec(300)
		await seconds(0.35)
		Input.action_press("move_forward")
		await seconds(1.1)
		Input.action_release("move_forward")
		player = finale.get("player")
		check(robot.global_position.distance_to(before_follow) > 2.0 and robot.global_position.distance_to(player.global_position) < 4.0, "Restored follower moves with player in the next 3D space")
	await picture("08_graduation")
	if not capture:
		await _test_resume_and_skip()
	_finish()

func _test_resume_and_skip() -> void:
	SceneRouter.go_to(&"lab")
	await frames(15)
	var lab: Node3D = get_tree().current_scene as Node3D
	check(int(lab.get("state")) == ESCORT and completion_count == 1, "Re-entering the completed lab resumes escort without duplicate completion")
	for answer_order: Array in [[2, 0, 1], [1, 2, 0]]:
		GameState.reset_progress()
		SceneRouter.go_to(&"lab")
		await frames(15)
		lab = get_tree().current_scene as Node3D
		var player: PlayerController = lab.get("player")
		var near: Interactable = lab.get("entrance")
		player.teleport_to(near.global_position + Vector3(0, 0, 1.4))
		near.interact(player)
		var panel: Control = lab.get("panel")
		for index: int in answer_order:
			panel.emit_signal("answer_selected", index)
			await seconds(1.02)
		check(int(lab.get("state")) == DUEL, "Answer combination %s also enters the duel" % str(answer_order))
		var before: int = completion_count
		CinematicDirector.skip()
		CinematicDirector.skip()
		check(int(lab.get("state")) == ESCORT and GameState.companion_unlocked and completion_count == before + 1, "Duel skip applies the same escort state exactly once")

func check(condition: bool, description: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
	print(("PASS: " if condition else "FAIL: ") + description)

func frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame

func seconds(duration: float) -> void:
	await get_tree().create_timer(duration, false).timeout
	await frames(2)

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await frames(3)

func tap(code: int) -> void:
	await key(code, true)
	await key(code, false)

func walk_to(trigger: Interactable, player: PlayerController) -> void:
	# Input latches use the real clock even in accelerated fixed-FPS tests.
	OS.delay_msec(300)
	await frames(3)
	Input.action_press("move_forward")
	for index: int in range(250):
		if trigger.can_interact(player):
			break
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await frames(6)
	print("WALK EVIDENCE player=%s target=%s" % [player.global_position, trigger.global_position])

func picture(name: String) -> void:
	if not capture:
		return
	await get_tree().process_frame
	# A desktop compositor can occlude the QA window. Render the real viewport
	# explicitly instead of waiting indefinitely for a presented frame.
	RenderingServer.force_draw(false)
	var output: String = ProjectSettings.globalize_path("res://../artifacts/m03")
	DirAccess.make_dir_recursive_absolute(output)
	var image: Image = get_viewport().get_texture().get_image()
	check(image.save_png(output.path_join(name + ".png")) == OK, "Captured " + name)

func _on_completion(id: StringName) -> void:
	if id == &"m03":
		completion_count += 1

func _process(_delta: float) -> void:
	if _started > 0 and Time.get_ticks_msec() - _started > 115000:
		check(false, "Mission 3 verification watchdog")
		_finish()

func _finish() -> void:
	_started = 0
	Input.action_release("move_forward")
	CinematicDirector.cancel()
	UI.stop_character_voice()
	if _had_save:
		var file: FileAccess = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_buffer(_saved)
	elif GameState.has_checkpoint():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	# Accelerated simulation can finish before the real audio mixer releases
	# the last yuppi/activation playback; allow its queued stop to settle.
	OS.delay_msec(100)
	print("M03 RESULT: %d assertions, %d failures" % [assertions, failures])
	SceneRouter.quit_game(0 if failures == 0 else 1)
