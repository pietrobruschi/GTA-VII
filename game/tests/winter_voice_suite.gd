extends Node
## Focused integration. Road signal dispatches below are explicit bridge fixtures;
## road_voice_events_test separately verifies actual driving and impact physics.

const OUTPUT: String = "res://../artifacts/winter_voice"
var assertions: int = 0
var failures: int = 0
var captures: bool = false
var _started_usec: int = 0
var _save_backup: PackedByteArray
var _save_existed: bool = false
var _pictures: Array[Dictionary] = []
var _metrics: Dictionary = {}

func check(condition: bool, description: String) -> void:
	assertions += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + description)

func frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame

func seconds(duration: float) -> void:
	await get_tree().create_timer(duration, false).timeout
	await frames(2)

func _process(_delta: float) -> void:
	if _started_usec > 0 and Time.get_ticks_usec() - _started_usec > 180000000:
		printerr("FAIL: winter/voice watchdog expired")
		_restore_save()
		get_tree().quit(1)

func run_suite(graphical: bool = false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	captures = graphical
	_started_usec = Time.get_ticks_usec()
	_save_existed = FileAccess.file_exists(GameState.SAVE_PATH)
	if _save_existed:
		_save_backup = FileAccess.get_file_as_bytes(GameState.SAVE_PATH)
	if captures:
		get_tree().root.mode = Window.MODE_FULLSCREEN
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		get_tree().root.content_scale_size = Vector2i(1920,1080)
		DisplayServer.window_set_size(Vector2i(1920,1080))
		get_viewport().scaling_3d_scale = 1.0
	SceneRouter.return_to_menu()
	await frames(10)
	var voice: AudioStreamPlayer = UI.get("_meow") as AudioStreamPlayer
	check(voice != null and voice.has_method("say"), "Persistent UI uses the supplied-recording voice controller")
	check(not voice.playing and int(voice.get("queued_count")) == 0, "Menu has no speech or pending event voices")
	for cue: String in ["miao", "multi_miao", "yuppi"]:
		var stream: AudioStream = load("res://audio/voice/" + cue + ".wav") as AudioStream
		check(stream != null and stream.get_length() > 0.5, "Imported original voice is playable: " + cue)
	SceneRouter.go_to(&"village")
	await frames(18)
	var mission: Node3D = get_tree().current_scene as Node3D
	var world: Node3D = mission.get("world") as Node3D
	var snow: Node3D = world.get_node_or_null("VillageSnow") as Node3D
	check(snow != null, "The real Mission1 entry instantiates village snowfall")
	if snow == null:
		_restore_save()
		SceneRouter.quit_game(1)
		return
	check(int(snow.get("flake_count")) == 1400 and (snow.get("accumulation_surfaces") as Array).size() == 5, "Snow is bounded and covers ground, plaza, road and sidewalks")
	var idle_before: int = int(voice.get("played_counts").get(&"miao", 0))
	await seconds(11.25)
	check(int(voice.get("played_counts").get(&"miao", 0)) > idle_before, "The character spontaneously uses the supplied miao during exploration")
	voice.call("stop_all")
	UI.play_character_voice(&"yuppi")
	UI.show_pause()
	await frames(3)
	var snow_time: float = float(snow.get("simulation_time"))
	var voice_count: int = (voice.get("cue_history") as Array).size()
	await frames(20)
	check(is_equal_approx(float(snow.get("simulation_time")), snow_time), "Ordinary pause freezes falling snow")
	check(voice.stream_paused and (voice.get("cue_history") as Array).size() == voice_count, "Ordinary pause suspends recorded speech without new cues")
	UI.hide_pause()
	await frames(4)
	check(float(snow.get("simulation_time")) > snow_time, "Snowfall resumes after pause")
	if captures:
		get_tree().paused = true
		snow.hide()
		await capture("00_without_snow", "Same real camera and paused scene, weather hidden for comparison")
		snow.show()
		await capture("01_village_snow", "Normal player view: falling flakes and ground accumulation")
		get_tree().paused = false
		await measure_snow_frames()
		var camera := Camera3D.new()
		world.add_child(camera)
		camera.global_position = Vector3(24, 10, 23)
		camera.look_at(Vector3(8, 0, -10))
		camera.make_current()
		await frames(12)
		await capture("02_snowy_road", "Explicit QA camera: snow on the village road, plaza and sidewalks")
	# Mission's existing theft finalizer is used only as a short setup fixture.
	mission.set("state", 2)
	mission.call("_start_driving")
	mission.call("_enter_road")
	await frames(8)
	world = mission.get("world") as Node3D
	check(not world.has_node("VillageSnow"), "Village weather is removed on entering the Milan connector")
	var road: Node = mission.get("road_events") as Node
	check(road != null and road.is_connected("encounter_completed", Callable(mission,"_on_road_encounter")), "Real road events are connected to mission voice playback")
	voice.call("stop_all")
	var before: Dictionary = voice.get("requested_counts").duplicate()
	for kind: StringName in [&"exam_passed", &"exam_passed", &"ball_hit", &"ball_hit", &"pedestrian_hit"]:
		road.emit_signal("encounter_completed", kind, "explicit_audio_bridge_fixture")
	var requested: Dictionary = voice.get("requested_counts")
	check(int(requested[&"miao"]) - int(before[&"miao"]) == 2, "Exam and ball celebrations alternate to two supplied miao cues")
	check(int(requested[&"yuppi"]) - int(before[&"yuppi"]) == 2, "Exam and ball celebrations alternate to two supplied yuppi cues")
	check(int(requested[&"multi_miao"]) - int(before[&"multi_miao"]) == 1, "A pedestrian impact requests the supplied repeated meow")
	check(voice.playing and int(voice.get("queued_count")) == 4, "Close road encounters preserve five voices without overlap")
	if captures:
		var deadline: int = Time.get_ticks_msec() + 8500
		while (voice.playing or int(voice.get("queued_count")) > 0) and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		check(int(voice.get("queued_count")) == 0 and not voice.playing, "Real graphical audio playback drains every road-event recording")
	SceneRouter.go_to(&"classroom")
	await frames(20)
	mission = get_tree().current_scene as Node3D
	check(not voice.playing and int(voice.get("queued_count")) == 0 and not bool(voice.get("chatter_enabled")), "Classroom intro clears old road speech and disables idle chatter")
	check(mission.get_node_or_null("VillageSnow") == null, "Classroom has no inherited village weather")
	mission.call("_begin_attempt")
	var session: RefCounted = mission.get("session") as RefCounted
	var question: Dictionary = session.call("current_question")
	var success_before: int = int(voice.get("requested_counts")[&"yuppi"])
	mission.call("_answer_selected", str(question.correct_id))
	mission.call("_answer_selected", str(question.correct_id))
	check(int(voice.get("requested_counts")[&"yuppi"]) == success_before + 1, "A correct portrait plays one supplied yuppi despite repeated input")
	check(int(mission.get("state")) == 2, "Supplied voice preserves the normal correct-answer state")
	await seconds(1.35)
	question = session.call("current_question")
	var wrong: String = ""
	for asset: Dictionary in question.images:
		if not bool(asset.correct):
			wrong = str(asset.id)
			break
	var failure_before: int = int(voice.get("requested_counts")[&"multi_miao"])
	mission.call("_answer_selected", wrong)
	await seconds(0.45)
	check(int(voice.get("requested_counts")[&"multi_miao"]) == failure_before + 1, "WASTED's synchronized impact plays the supplied repeated meow")
	check(int(mission.get("state")) == 3, "Wrong portrait retains the full WASTED presentation")
	await capture("03_wasted_voice", "Normal WASTED presentation now accompanied by the supplied repeated meow")
	await seconds(2.5)
	check(int(mission.get("state")) == 1 and GameState.friend_ids.is_empty(), "Recorded failure sound preserves automatic full retry")
	SceneRouter.return_to_menu()
	await frames(10)
	check(not voice.playing and int(voice.get("queued_count")) == 0 and not bool(voice.get("chatter_enabled")), "Returning to menu cancels speech, queued cues and chatter")
	_restore_save()
	var output: String = ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output)
	var file: FileAccess = FileAccess.open(output.path_join("report_graphical.json" if captures else "report_headless.json"),FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"assertions":assertions,"failures":failures,"graphical":captures,"engine":Engine.get_version_info(),"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"render_target":str(get_viewport().get_texture().get_size()) if captures else "headless","performance":_metrics,"pictures":_pictures,"scope":"Actual village/classroom/voice integration. Road event dispatches and elevated road camera are explicit QA fixtures; separate road test verifies actual driving/impact detection."},"  "))
	voice.call("stop_all")
	OS.delay_msec(75)
	print("WINTER VOICE RESULT: %d assertions, %d failures, %.2fs wall time" % [assertions,failures,float(Time.get_ticks_usec()-_started_usec)/1000000.0])
	SceneRouter.quit_game(0 if failures == 0 else 1)

func capture(id: String, description: String) -> void:
	if not captures:
		return
	var paused: bool = get_tree().paused
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var output: String = ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(output)
	check(image.get_size() == Vector2i(1920,1080), "Native1920x1080 capture: " + id)
	check(image.save_png(output.path_join(id+".png")) == OK, "Real viewport saved: " + id)
	_pictures.append({"file":id+".png","description":description,"size":str(image.get_size())})
	get_tree().paused = paused

func measure_snow_frames() -> void:
	var samples: Array[float] = []
	var previous: int = Time.get_ticks_usec()
	for index: int in range(181):
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		if index > 0:
			samples.append(float(now-previous)/1000.0)
		previous = now
	var total: float = 0.0
	for sample: float in samples:
		total += sample
	samples.sort()
	_metrics = {"view":"snowy_player_spawn","frames":samples.size(),"seconds":total/1000.0,"presented_fps":samples.size()*1000.0/total,"p95_ms":samples[ceili(samples.size()*0.95)-1],"p99_ms":samples[ceili(samples.size()*0.99)-1],"vsync":DisplayServer.window_get_vsync_mode(),"scope":"Short presented-frame wall time with normal animation and snow; PNG readback excluded; not GPU timestamps or sustained-play ceiling."}
	print("SNOW PERFORMANCE: "+JSON.stringify(_metrics))

func _restore_save() -> void:
	if _save_existed:
		var file: FileAccess = FileAccess.open(GameState.SAVE_PATH,FileAccess.WRITE)
		if file != null:
			file.store_buffer(_save_backup)
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
