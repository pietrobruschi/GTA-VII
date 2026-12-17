extends Node
## Real room approach and keyboard runner inputs. Use isolated local test state.

var assertions: int = 0
var failures: int = 0
var captures: bool = false
var _had_save: bool = false
var _save: PackedByteArray
var _started: int = 0
var _completions: int = 0

func run_suite() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started = Time.get_ticks_msec()
	captures = "--m04-capture" in OS.get_cmdline_user_args()
	if captures and DisplayServer.get_name() == "headless":
		check(false, "Graphical viewport available")
		_finish()
		return
	if captures:
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		get_tree().root.content_scale_size = Vector2i(1280,720)
		get_tree().root.size = Vector2i(1280,720)
	_had_save = GameState.has_checkpoint()
	if _had_save:
		_save = FileAccess.get_file_as_bytes(GameState.SAVE_PATH)
	GameState.reset_progress()
	GameState.companion_unlocked = true
	GameState.mark_mission_completed(&"m03")
	MissionManager.mission_completed.connect(_on_completion)
	SceneRouter.go_to(&"graduation")
	await frames(20)
	var mission: Node3D = get_tree().current_scene as Node3D
	check(GameState.mission_id == &"m04" and int(mission.get("state")) == 0, "Graduation starts the final discussion mission")
	if mission.get("desk") == null:
		check(false, "Discussion desk is available")
		_finish()
		return
	var player: PlayerController = mission.get("player")
	var companion: Node3D = mission.get("companion")
	var desk: Interactable = mission.get("desk")
	check(companion != null and not desk.can_interact(player), "Graduate and robot start away from the commission")
	await picture("01_lecture_theatre")
	OS.delay_msec(300)
	await frames(3)
	var spawn: Vector3 = player.global_position
	Input.action_press("move_forward")
	for index: int in range(600):
		if desk.can_interact(player):
			break
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await frames(8)
	check(desk.can_interact(player) and player.global_position.y < spawn.y - 1.0, "Real keyboard walking descends the aisle and reaches the cattedra")
	check(companion.global_position.distance_to(player.global_position) < 6.0, "Companion descends toward the commission with the graduate")
	if not captures:
		await _test_ramp_return(player, companion, desk)
	await picture("02_commission")
	await key(KEY_ENTER,true)
	await frames(15)
	var runner: Control = mission.get("runner")
	check(int(mission.get("state")) == 1 and not player.control_enabled, "Cattedra interaction opens the runner introduction")
	check(runner.get("mode") == &"intro", "Held opening Enter does not immediately start the runner")
	await key(KEY_ENTER,false)
	await seconds(0.2)
	await picture("03_runner_intro")
	await tap(KEY_ENTER)
	check(runner.get("mode") == &"running", "Keyboard confirmation starts the paired runner")
	UI.show_pause()
	var before: float = float(runner.get("distance"))
	await frames(25)
	check(is_equal_approx(before,float(runner.get("distance"))), "Pause freezes runner movement and jump physics")
	UI.hide_pause()
	for index: int in range(700):
		if runner.get("mode") == &"failed":
			break
		await get_tree().physics_frame
	check(runner.get("mode") == &"failed" and not GameState.completed_missions.has("m04"), "Not jumping hits the first human obstacle without completing the game")
	await picture("04_retry")
	await seconds(0.25)
	await tap(KEY_ENTER)
	check(runner.get("mode") == &"running" and (runner.get("collected_ids") as Array).is_empty(), "Retry starts only this minigame with clear collection progress")
	var obstacles: Array = runner.get("obstacles")
	var jumped: Dictionary = {}
	var captured_pickups: int = 0
	for tick: int in range(2200):
		if int(mission.get("state")) != 1 or runner.get("mode") != &"running":
			break
		for obstacle: Dictionary in obstacles:
			var id: String = str(obstacle.id)
			if not jumped.has(id) and float(runner.get("distance")) >= float(obstacle.x) - 90.0:
				jumped[id] = true
				await tap(KEY_SPACE)
		var pickup_count: int = (runner.get("collected_ids") as Array).size()
		if pickup_count > captured_pickups:
			captured_pickups = pickup_count
			await picture(["05_jump_and_crown", "05b_ferrarini_and_bottle", "05c_madre_and_confetti"][pickup_count - 1])
		await get_tree().physics_frame
	check(jumped.size() == 3, "Real jump inputs are issued for all three labeled figures")
	check((runner.get("passed_ids") as Array).size() == 3, "Relatore, Controrelatore and Madre are all cleared")
	check((runner.get("collected_ids") as Array).size() == 3, "Corona, Bottiglia and Festoni are all collected")
	check(int(mission.get("state")) == 2 and GameState.completed_missions.has("m04") and _completions == 1, "Pergamena completes Mission4 once and starts the final video")
	if int(mission.get("state")) != 2:
		_finish()
		return
	var ending: Control = mission.get("ending")
	await seconds(0.8)
	check(ending.get("mode") == &"drumroll" and (ending.get("_drumroll") as AudioStreamPlayer).playing, "Original drumroll precedes the supplied graduation video")
	await picture("06a_drumroll")
	UI.show_pause()
	var elapsed: float = float(ending.get("elapsed"))
	await frames(20)
	check(is_equal_approx(elapsed,float(ending.get("elapsed"))), "Pause freezes the finale drumroll")
	UI.hide_pause()
	await seconds(4.0)
	check(ending.get("mode") == &"video" and (ending.get("video_player") as VideoStreamPlayer).is_playing(), "The supplied local video plays after the drumroll")
	await picture("06_video_finale")
	UI.show_pause()
	var video_at: float = (ending.get("video_player") as VideoStreamPlayer).stream_position
	await frames(25)
	check(is_equal_approx(video_at, (ending.get("video_player") as VideoStreamPlayer).stream_position), "Pause freezes the supplied video playback")
	UI.hide_pause()
	# Video audio/decoder clocks continue in real time even when game simulation
	# is accelerated with --fixed-fps. Await the actual natural finish signal.
	var video_deadline: int = Time.get_ticks_msec() + 26000
	while int(mission.get("state")) == 2 and Time.get_ticks_msec() < video_deadline:
		if not captures:
			OS.delay_msec(10)
		await get_tree().process_frame
	check(int(mission.get("state")) == 3 and GameState.objective_id == &"congratulations", "Supplied graduation video ends naturally on congratulations")
	check(GameState.load_checkpoint() and GameState.completed_missions.has("m04") and GameState.companion_unlocked, "Completed game and companion persist in the checkpoint")
	await picture("07_congratulations")
	runner.emit_signal("completed")
	check(_completions == 1 and int(mission.get("state")) == 3, "Repeated finish signals cannot complete the game twice")
	SceneRouter.restart_checkpoint()
	await frames(20)
	mission = get_tree().current_scene as Node3D
	check(int(mission.get("state")) == 3 and _completions == 1, "Continue or checkpoint restart restores the completed ending")
	ending = mission.get("ending")
	ending.emit_signal("replay_requested")
	runner = mission.get("runner")
	check(int(mission.get("state")) == 1 and runner.get("mode") == &"intro", "Final replay returns to the runner without replaying earlier missions")
	if not captures:
		await _test_missing_item(mission, runner)
	SceneRouter.return_to_menu()
	await frames(10)
	check(not get_tree().paused and GameState.completed_missions.has("m04"), "Returning to the main menu retains finished progress")
	_finish()

func _test_ramp_return(player: PlayerController, companion: Node3D, desk: Interactable) -> void:
	Input.action_press("move_back")
	for index: int in range(600):
		if player.global_position.z >= 12.0:
			break
		await get_tree().physics_frame
	Input.action_release("move_back")
	await frames(60)
	check(player.global_position.y > 2.9 and companion.global_position.y > 2.6 and companion.global_position.distance_to(player.global_position) < 3.0, "Companion follows uphill back to the entrance")
	Input.action_press("move_forward")
	for index: int in range(600):
		if desk.can_interact(player):
			break
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await frames(8)
	check(desk.can_interact(player), "The central aisle remains usable after the uphill return")

func _test_missing_item(mission: Node, runner: Control) -> void:
	# An elevated-item fixture exercises loss independently of obstacle contact.
	var items: Array = runner.get("collectibles")
	var original_height: float = float(items[0].height)
	items[0].height = 500.0
	mission.call("_start_runner")
	var jumped: bool = false
	for tick: int in range(750):
		if runner.get("mode") != &"running":
			break
		if not jumped and float(runner.get("distance")) >= 730.0:
			jumped = true
			await tap(KEY_SPACE)
		await get_tree().physics_frame
	check(runner.get("mode") == &"failed" and (runner.get("passed_ids") as Array).size() == 1, "Missing a collectible fails independently after clearing the human obstacle")
	check((runner.get("collected_ids") as Array).is_empty() and _completions == 1, "A missing object cannot complete another game")
	items[0].height = original_height
	runner.emit_signal("completed")
	check(int(mission.get("state")) == 1, "Failure cannot trigger the final video through an extra finish event")
	mission.call("_retry_runner")
	check(runner.get("mode") == &"running" and (runner.get("passed_ids") as Array).is_empty(), "Retry after a missed object resets the course")

func check(condition: bool, description: String) -> void:
	assertions += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + description)

func frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame

func seconds(duration: float) -> void:
	await get_tree().create_timer(duration,false).timeout
	await frames(2)

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await frames(3)

func tap(code: int) -> void:
	await key(code,true)
	await key(code,false)

func picture(id: String) -> void:
	if not captures:
		return
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	var output: String = ProjectSettings.globalize_path("res://../artifacts/m04")
	DirAccess.make_dir_recursive_absolute(output)
	var image: Image = get_viewport().get_texture().get_image()
	check(image.save_png(output.path_join(id+".png")) == OK, "Captured "+id)

func _on_completion(id: StringName) -> void:
	if id == &"m04":
		_completions += 1

func _process(_delta: float) -> void:
	if _started > 0 and Time.get_ticks_msec() - _started > 150000:
		check(false,"Mission4 test watchdog")
		_finish()

func _finish() -> void:
	_started = 0
	Input.action_release("move_forward")
	Input.action_release("skip_cinematic")
	UI.stop_character_voice()
	if _had_save:
		var file: FileAccess = FileAccess.open(GameState.SAVE_PATH,FileAccess.WRITE)
		if file != null:
			file.store_buffer(_save)
	elif GameState.has_checkpoint():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	OS.delay_msec(75)
	print("M04 RESULT: %d assertions, %d failures" % [assertions,failures])
	SceneRouter.quit_game(0 if failures == 0 else 1)
