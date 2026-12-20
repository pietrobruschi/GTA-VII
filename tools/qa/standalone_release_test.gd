extends Node
## QA-only autoload for a separate, instrumented RELEASE export. Never ship it.
## Official 4.7.2 release templates disable --script/--main-pack overrides.
## Root stages this file and standalone_inventory.gd under res://qa/ in a QA copy.
## Required: GTA_STANDALONE_QA_ROOT=/absolute/isolated/state containing XDG data.
## Optional user args: --qa-output=/absolute/report.json --qa-capture

var checks: int = 0
var failures: int = 0
var _results: Array[Dictionary] = []
var _fixtures: Array[String] = []
var _pictures: Array[String] = []
var _started: int = 0
var _sim: float = 0.0
var _finishing: bool = false
var _capture: bool = false
var _output: String
var _qa_root: String
var _voice_started: Dictionary = {}
var _phase: String = "startup"
var _meta: Dictionary = {}
var ui: Node
var state: Node
var router: Node
var cinema: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _process(delta: float) -> void:
	if not get_tree().paused:
		_sim += delta
	if _started > 0 and Time.get_ticks_msec()-_started > 480000:
		check(false,"Standalone QA watchdog; phase="+_phase)
		_finish()

func check(ok: bool, words: String) -> void:
	checks += 1
	failures += 0 if ok else 1
	_results.append({"ok":ok,"description":words,"phase":_phase,"simulation_seconds":_sim})
	print(("PASS: " if ok else "FAIL: ") + words)

func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().physics_frame

func _seconds(duration: float) -> void:
	await get_tree().create_timer(duration,false).timeout
	await _frames(2)

func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func _tap(code: int) -> void:
	_key(code,true)
	await _frames(2)
	_key(code,false)
	await _frames(2)

func _clear_movement() -> void:
	for action: StringName in [&"move_forward",&"move_back",&"move_left",&"move_right",&"sprint",&"interact",&"skip_cinematic",&"ui_accept"]:
		Input.action_release(action)
	for code: int in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_E,KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:
		_key(code,false)

func _unlock() -> void:
	_clear_movement()
	# Menu/gameplay input latches use a real clock in accelerated headless QA.
	if DisplayServer.get_name() == "headless":
		OS.delay_msec(350)
	await _seconds(0.35)

func _wait_state(actor: Node, expected: int, timeout: float) -> bool:
	var until: float = _sim+timeout
	while is_instance_valid(actor) and int(actor.get("state")) != expected and _sim < until and not _finishing:
		await get_tree().process_frame
	return is_instance_valid(actor) and int(actor.get("state")) == expected

func _wait_scene(path: String, timeout: float) -> bool:
	var until: float = _sim+timeout
	while _sim < until and not _finishing:
		var scene: Node = get_tree().current_scene
		if scene != null and scene.scene_file_path == path and not bool(router.get("transitioning")):
			await _frames(5)
			return true
		await get_tree().process_frame
	return false

func _splash(id: StringName, timeout: float) -> bool:
	var until: float = _sim+timeout
	while _sim < until and not _finishing:
		if ui.call("is_splash_visible") and cinema.get("_active_id") == StringName("splash_"+str(id)):
			check(true,"Loading illustration: "+str(id))
			await _seconds(0.4)
			await _picture("loading_"+str(id))
			return true
		await get_tree().process_frame
	check(false,"Loading illustration appears: "+str(id))
	return false

func _walk_to(actor: Node3D, trigger: Node3D, timeout: float) -> bool:
	await _unlock()
	var until: float = _sim+timeout
	while not bool(trigger.call("can_interact",actor)) and _sim < until:
		var offset: Vector3 = trigger.global_position-actor.global_position
		# All route cameras start facing -Z; no camera/actor teleport is used.
		Input.action_press("move_right") if offset.x > 0.3 else Input.action_release("move_right")
		Input.action_press("move_left") if offset.x < -0.3 else Input.action_release("move_left")
		Input.action_press("move_forward") if offset.z < -0.3 else Input.action_release("move_forward")
		Input.action_press("move_back") if offset.z > 0.3 else Input.action_release("move_back")
		await get_tree().physics_frame
	_clear_movement()
	await _frames(5)
	return bool(trigger.call("can_interact",actor))

func _picture(name: String) -> void:
	if not _capture or DisplayServer.get_name() == "headless":
		return
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	var output: String = _output.get_base_dir().path_join("screenshots/"+name+".png")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var image: Image = get_viewport().get_texture().get_image()
	check(image.save_png(output)==OK,"Captured actual QA-export viewport: "+name)
	_pictures.append(output)

func _voice(cue: StringName) -> void:
	_voice_started[str(cue)] = int(_voice_started.get(str(cue),0))+1

func _run() -> void:
	_qa_root = OS.get_environment("GTA_STANDALONE_QA_ROOT").simplify_path().trim_suffix("/")
	if _qa_root.is_empty() or not _qa_root.is_absolute_path() or not OS.get_user_data_dir().simplify_path().begins_with(_qa_root+"/"):
		printerr("Standalone QA requires isolated GTA_STANDALONE_QA_ROOT and XDG data paths beneath it; personal saves were not touched.")
		get_tree().quit(2)
		return
	_output = _qa_root.path_join("standalone_report.json")
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--qa-output="):
			_output = argument.trim_prefix("--qa-output=")
		elif argument == "--qa-capture":
			_capture = true
	if not _output.is_absolute_path():
		get_tree().quit(2)
		return
	_started = Time.get_ticks_msec()
	await _frames(15)
	ui = get_tree().root.get_node("UI")
	state = get_tree().root.get_node("GameState")
	router = get_tree().root.get_node("SceneRouter")
	cinema = get_tree().root.get_node("CinematicDirector")
	var voice: AudioStreamPlayer = ui.get("_meow")
	voice.connect("cue_started",_voice)
	_meta = {"engine":Engine.get_version_info(),"os":OS.get_name(),"executable":OS.get_executable_path(),"executable_sha256":FileAccess.get_sha256(OS.get_executable_path()),"editor":OS.has_feature("editor"),"debug":OS.is_debug_build(),"display":DisplayServer.get_name(),"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),"user_data_dir":OS.get_user_data_dir(),"scope":"QA-only autoload inside a separate official RELEASE export. Shipping game resources must be compared separately with the shipping artifact. Not an unchanged shipping-binary UI-input test.","physical_audio_output_tested":false}
	var source_validation: bool = OS.get_environment("GTA_STANDALONE_QA_SOURCE_VALIDATION") == "1"
	check(source_validation or (not OS.has_feature("editor") and not OS.is_debug_build()),"Official release runtime has no editor/debug features (source validation is explicitly flagged in metadata if used)")
	_meta["source_validation"] = source_validation
	var inventory_script: Script = load(get_script().resource_path.get_base_dir().path_join("standalone_inventory.gd"))
	var inventory: Dictionary = inventory_script.call("write_snapshot",_output.get_base_dir().path_join("packed_inventory.json"),true)
	check((inventory.get("problems",[]) as Array).is_empty(),"Every packed remap and recognized asset resource loads")
	if inventory.get("problems",[]).size() > 0:
		_finish()
		return
	var stages: Array[Callable] = [_menus,_mission_one,_mission_two,_mission_three,_mission_four]
	for stage: Callable in stages:
		var passed: bool = await stage.call()
		if not passed:
			check(false,"Standalone QA phase could not finish: "+_phase)
			_finish()
			return
	_finish()

func _menus() -> bool:
	_phase = "menu_and_instructions"
	ui.call("show_main_menu")
	await _unlock()
	check(ui.get("_page") == "menu" and get_viewport().gui_get_focus_owner() is Button,"Main menu starts with keyboard focus")
	await _picture("01_main_menu")
	await _tap(KEY_ENTER)
	check(ui.get("_page") == "instructions","Enter opens the instructions from Gioca")
	await _picture("02_instructions")
	await _tap(KEY_ENTER)
	if not await _splash(&"wimbledon",2.0):
		return false
	await _tap(KEY_ESCAPE)
	var remaining: float = float(cinema.get("_remaining"))
	await _frames(20)
	check(get_tree().paused and is_equal_approx(remaining,float(cinema.get("_remaining"))),"Escape pauses the initial loading cinematic")
	await _tap(KEY_ESCAPE)
	return await _wait_scene("res://missions/m01/mission_01.tscn",12.0)

func _mission_one() -> bool:
	_phase = "mission_one"
	var mission: Node3D = get_tree().current_scene
	check(int(mission.get("state")) == 0 and is_equal_approx(float(mission.get("drive_seconds")),50.0),"Mission 1 keeps the production 50-second journey")
	var player: Node3D = mission.get("player")
	if not await _walk_to(player,mission.get("_parents_interaction"),6.0):
		check(false,"Keyboard walking reaches the parents")
		return false
	await _tap(KEY_E)
	check(cinema.call("is_playing") and not bool(player.get("control_enabled")),"Parent greeting starts through actual E input")
	await _picture("03_parent_greeting")
	if not await _wait_state(mission,1,6.0):
		check(false,"Natural greeting completes")
		return false
	check(_voice_started.has("miao"),"Supplied miao recording starts during greeting")
	var ready_until: float = _sim+5.0
	while not bool(mission.get("_car_interaction").get("interaction_enabled")) and _sim < ready_until:
		await get_tree().process_frame
	check(bool(mission.get("_car_interaction").get("interaction_enabled")),"Deterministic passing car becomes interactable")
	if not await _walk_to(player,mission.get("_car_interaction"),8.0):
		check(false,"Keyboard walking reaches the car door")
		return false
	await _tap(KEY_ENTER)
	check(int(mission.get("state"))==2,"Enter starts the complete theft cinematic")
	await _picture("04_car_cinematic")
	if not await _wait_state(mission,3,7.0):
		check(false,"Natural theft transfers control to the car")
		return false
	var car: Node3D = mission.get("car")
	check(bool(car.get("control_enabled")) and not player.visible and bool(mission.get("_driver").get_meta("pulled_and_shoved",false)),"Natural theft ends with the same grounded driver and enabled car")
	await _unlock()
	Input.action_press("move_forward")
	var road_until: float = _sim+12.0
	while not bool(mission.get("on_road")) and _sim<road_until:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	check(bool(mission.get("on_road")),"Actual driving leaves the village for the connector")
	if not bool(mission.get("on_road")):
		return false
	await _tap(KEY_ESCAPE)
	var parked: Vector3 = car.global_position
	await _frames(20)
	check(get_tree().paused and car.global_position.distance_to(parked)<0.02,"Pause freezes the vehicle")
	await _tap(KEY_ESCAPE)
	await _unlock()
	Input.action_press("move_forward")
	for tick: int in range(4600):
		var lane: float = mission.get("road_events").call("get_clear_lane_x",car.global_position.z)
		var desired: float = clampf(-atan2(lane-car.global_position.x,14.0),-0.28,0.28)
		var error: float = angle_difference(car.rotation.y,desired)
		Input.action_press("move_left") if error>0.025 else Input.action_release("move_left")
		Input.action_press("move_right") if error< -0.025 else Input.action_release("move_right")
		await get_tree().physics_frame
		if int(mission.get("state")) != 3:
			break
	_clear_movement()
	var events: Node = mission.get("road_events")
	check(int(mission.get("state"))==4 and float(mission.get("drive_elapsed"))>=50.0 and float(mission.get("drive_distance"))>=800.0,"Full real-control 50s drive reaches arrival with meaningful distance")
	check(int(events.get("exam_passes"))==4 and int(events.get("obstacle_hits"))==0,"Steering avoids all four named exams and passes them once")
	_meta["road"] = {"seconds":mission.get("drive_elapsed"),"distance":mission.get("drive_distance"),"exam_passes":events.get("exam_passes"),"obstacle_hits":events.get("obstacle_hits")}
	await _picture("05_arrival")
	if not await _splash(&"villa",8.0):
		return false
	check((state.get("completed_missions") as Array).has("m01"),"Mission 1 completion is saved before Piazza")
	return await _wait_scene("res://core/piazza_arrival.tscn",12.0)

func _mission_two() -> bool:
	_phase = "mission_two"
	var piazza: Node3D = get_tree().current_scene
	check(state.get("checkpoint")==&"piazza","Piazza checkpoint is active")
	if not await _walk_to(piazza.get("player"),piazza.get("entrance"),16.0):
		check(false,"Keyboard walking crosses Piazza to the entrance")
		return false
	await _tap(KEY_E)
	if not await _splash(&"campus",3.0):
		return false
	if not await _wait_scene("res://missions/m02/mission_02.tscn",12.0):
		check(false,"Campus loading reaches the classroom")
		return false
	var mission: Node = get_tree().current_scene
	var catalog: RefCounted = mission.get("catalog")
	check(bool(catalog.get("production_ready")) and (catalog.get("textures") as Dictionary).size()==12,"All twelve supplied recognition portraits preload in the standalone export")
	await _seconds(0.3)
	await _tap(KEY_ENTER)
	check(int(mission.get("state"))==1,"Keyboard confirmation begins the recognition minigame")
	await _seconds(0.3)
	var session: RefCounted = mission.get("session")
	var choices: Array = session.get("choices")
	var question: Dictionary = session.call("current_question")
	var wrong: int = 0
	while str(choices[wrong].id)==str(question.correct_id):
		wrong+=1
	await _tap(KEY_1+wrong)
	check(int(mission.get("state"))==3,"Wrong portrait triggers the full WASTED attempt")
	await _seconds(0.45)
	await _picture("06_wasted")
	if not await _wait_state(mission,1,4.0):
		check(false,"WASTED returns to a fresh attempt")
		return false
	check((state.get("friend_ids") as Array).is_empty() and _voice_started.has("multi_miao"),"WASTED clears recruitment and starts the supplied failure voice")
	for index: int in range(3):
		await _seconds(0.25)
		choices = session.get("choices")
		question = session.call("current_question")
		var correct: int = -1
		for position: int in range(choices.size()):
			if str(choices[position].id)==str(question.correct_id):
				correct=position
		check(correct>=0,"Correct portrait is present in shuffled question "+str(index+1))
		if correct<0:
			return false
		await _tap(KEY_1+correct)
		check(int(mission.get("state"))==2 and (state.get("friend_ids") as Array).size()==index+1,"Number-key answer recruits friend "+str(index+1))
		if not await _wait_state(mission,4 if index==2 else 1,3.0):
			check(false,"Correct-feedback progression advances")
			return false
	check((state.get("friend_ids") as Array)==["gabri","mich","sam"],"Three stable recruited IDs survive the final display-name revision")
	await _picture("07_gang_complete")
	if not await _wait_state(mission,5,4.0):
		return false
	var exam_start: float = _sim
	await _seconds(6.6)
	check(mission.get("stage").get("exam_phase")==&"copying" or float(mission.get("stage").get("exam_elapsed"))>6.0,"First-person examination reaches the friend's paper and copying phase")
	await _picture("08_exam")
	if not await _wait_state(mission,6,9.0):
		check(false,"Natural 13s first-person examination completes")
		return false
	check(_sim-exam_start>=12.8 and int(mission.get("stage").get("written_characters"))>150,"Complete natural 13s exam applies fully written answers")
	if not await _splash(&"politecnico",6.0):
		return false
	check((state.get("completed_missions") as Array).has("m02"),"Mission 2 transition persists completion")
	return await _wait_scene("res://missions/m03/mission_03.tscn",12.0)

func _mission_three() -> bool:
	_phase = "mission_three"
	var mission: Node3D = get_tree().current_scene
	var player: Node3D = mission.get("player")
	if not await _walk_to(player,mission.get("entrance"),7.0):
		check(false,"Keyboard walking reaches the nearer robot")
		return false
	await _tap(KEY_E)
	check(int(mission.get("state"))==1,"Robot interaction opens the supplied thesis quiz")
	var images: Array = mission.get("panel").get("_answer_images")
	check((images[0] as TextureRect).texture!=null and (images[0] as TextureRect).visible,"Supplied equation texture is visible in the first answer")
	await _picture("09_equation")
	for key: int in [KEY_1,KEY_2,KEY_3]:
		await _seconds(0.25)
		await _tap(key)
		check(int(mission.get("state"))==2,"Quiz accepts supplied answer position "+str(key-KEY_1+1))
		await _seconds(1.05)
	check(int(mission.get("state"))==3,"Three answers start the staged duel")
	var duel: Node = mission.get("duel")
	var until: float = _sim+12.0
	while float(duel.get("elapsed"))<7.0 and _sim<until:
		await get_tree().process_frame
	check(not bool(duel.get("pulse_fired")) and bool(duel.get("_equipped")),"Long duel visibly aims/charges before firing")
	await _picture("10_tiago_aim")
	if not await _wait_state(mission,4,9.0):
		check(false,"Natural14sduel reaches the escort")
		return false
	check(bool(duel.get("pulse_fired")) and float(duel.get("elapsed"))>=13.8 and bool(state.get("companion_unlocked")),"Natural14sduel fires at Tiago and unlocks the survivor")
	if not await _walk_to(player,mission.get("exit"),7.0):
		check(false,"Graduate can walk to the marked exit after the duel")
		return false
	check((mission.get("companion") as Node3D).global_position.distance_to(player.global_position)<6.5,"Surviving robot follows the actual walking graduate")
	await _picture("11_companion")
	await _tap(KEY_E)
	if not await _splash(&"robot_boss",3.0):
		return false
	check((state.get("completed_missions") as Array).has("m03"),"Mission 3 completion is saved before graduation")
	return await _wait_scene("res://missions/m04/mission_04.tscn",12.0)

func _mission_four() -> bool:
	_phase = "mission_four"
	var mission: Node3D = get_tree().current_scene
	var player: Node3D = mission.get("player")
	check(mission.get("companion")!=null and state.get("checkpoint")==&"graduation","Graduation restores the persistent companion")
	if not await _walk_to(player,mission.get("desk"),9.0):
		check(false,"Graduate and companion descend the aisle to the cattedra")
		return false
	await _tap(KEY_E)
	var runner: Control = mission.get("runner")
	check(runner.get("mode")==&"intro","Cattedra interaction opens final runner instructions")
	await _seconds(0.3)
	await _tap(KEY_ENTER)
	check(runner.get("mode")==&"running","Keyboard confirmation starts the paired runner")
	var until: float = _sim+9.0
	while runner.get("mode")==&"running" and _sim<until:
		await get_tree().process_frame
	check(runner.get("mode")==&"failed" and not (state.get("completed_missions") as Array).has("m04"),"Missing the first jump fails without completing the game")
	await _seconds(0.3)
	await _tap(KEY_ENTER)
	check(runner.get("mode")==&"running","Retry restarts only the final course")
	var jumped: Dictionary = {}
	var obstacles: Array = runner.get("obstacles")
	for tick: int in range(2200):
		if runner.get("mode")!=&"running":
			break
		for obstacle: Dictionary in obstacles:
			if not jumped.has(obstacle.id) and float(runner.get("distance"))>=float(obstacle.x)-90.0:
				jumped[obstacle.id]=true
				await _tap(KEY_SPACE)
		await get_tree().physics_frame
	check(jumped.size()==3 and (runner.get("passed_ids") as Array).size()==3 and (runner.get("collected_ids") as Array).size()==3,"Real Space inputs clear all three people and collect all three celebration objects")
	check(int(mission.get("state"))==2 and (state.get("completed_missions") as Array).has("m04"),"Pergamena completes the final mission and starts the ending")
	if int(mission.get("state"))!=2:
		return false
	var ending: Control = mission.get("ending")
	check(ending.get("mode")==&"drumroll" and (ending.get("_drumroll") as AudioStreamPlayer).playing,"Original drumroll precedes the supplied graduation film")
	await _seconds(0.45)
	await _tap(KEY_ESCAPE)
	var before: float = float(ending.get("elapsed"))
	await _frames(20)
	check(get_tree().paused and is_equal_approx(before,float(ending.get("elapsed"))),"Pause freezes final drumroll progression")
	await _tap(KEY_ESCAPE)
	await _seconds(4.0)
	var film: VideoStreamPlayer = ending.get("video_player")
	check(ending.get("mode")==&"video" and film.stream!=null and film.is_playing(),"Supplied local film/audio starts after the drumroll")
	await _picture("12_supplied_video")
	await _tap(KEY_ESCAPE)
	var film_at: float = film.stream_position
	await _frames(20)
	check(get_tree().paused and is_equal_approx(film_at,film.stream_position),"Pause freezes actual video playback")
	await _tap(KEY_ESCAPE)
	var deadline: int = Time.get_ticks_msec()+30000
	while int(mission.get("state"))==2 and Time.get_ticks_msec()<deadline:
		if DisplayServer.get_name()=="headless":
			OS.delay_msec(10)
		await get_tree().process_frame
	check(int(mission.get("state"))==3 and state.get("objective_id")==&"congratulations","Full supplied film ends naturally on congratulations")
	await _picture("13_congratulations")
	check(state.call("load_checkpoint") and (state.get("completed_missions") as Array).size()==4 and state.get("mission_id")==&"complete","Completed game with all four missions reloads from disk")
	check(_voice_started.has("miao") and _voice_started.has("yuppi") and _voice_started.has("multi_miao"),"All three supplied character recordings actually start during the full journey")
	_phase = "saved_continue"
	router.call("return_to_menu")
	await _frames(15)
	await _unlock()
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	if not await _wait_scene("res://missions/m04/mission_04.tscn",5.0):
		check(false,"Keyboard Continue opens the saved completed graduation")
		return false
	check(int(get_tree().current_scene.get("state"))==3,"Continue restores congratulations instead of replaying earlier missions")
	return failures==0

func _finish() -> void:
	if _finishing:
		return
	_finishing=true
	_clear_movement()
	get_tree().paused=false
	if is_instance_valid(cinema):
		cinema.call("cancel")
	if is_instance_valid(ui):
		ui.call("stop_character_voice")
	var report: Dictionary = {"checks":checks,"failures":failures,"wall_seconds":float(Time.get_ticks_msec()-_started)/1000.0,"simulation_seconds":_sim,"metadata":_meta,"assertions":_results,"fixtures":_fixtures,"screenshots":_pictures,"voice_starts":_voice_started,"limitation":"QA-only autoload was added only to a separate test export. Exact shipping binary external-input/UI test is a separate procedure. Headless audio start/decoder checks do not prove physical speaker output."}
	DirAccess.make_dir_recursive_absolute(_output.get_base_dir())
	var file: FileAccess = FileAccess.open(_output,FileAccess.WRITE)
	if file!=null:
		file.store_string(JSON.stringify(report,"  "))
	else:
		failures+=1
	OS.delay_msec(100)
	print("STANDALONE QA RESULT: %d checks, %d failures" % [checks,failures])
	if is_instance_valid(router):
		router.call("quit_game",0 if failures==0 else 1)
	else:
		get_tree().quit(1)
