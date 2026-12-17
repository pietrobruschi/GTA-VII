extends SceneTree
## Production-content screenshots; placements/details are explicit QA fixtures.
var checks: int = 0
var failures: int = 0
var capture: bool = false
var ui: Node
var router: Node
var cinema: Node
var _saved: PackedByteArray
var _had_save: bool = false
var _path: String
var _started: int

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, words: String) -> void:
	checks += 1
	failures += 0 if ok else 1
	print(("PASS: " if ok else "FAIL: ") + words)

func frames(n: int) -> void:
	for i: int in range(n):
		await physics_frame

func run() -> void:
	if OS.get_environment("GTA_LOCAL_STATE_DIR").is_empty():
		printerr("Use an isolated GTA_LOCAL_STATE_DIR through tools/godot.sh")
		quit(2)
		return
	_started = Time.get_ticks_msec()
	capture = "--final-capture" in OS.get_cmdline_user_args()
	if capture and DisplayServer.get_name() == "headless":
		quit(2)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = Vector2i(1280,720)
	root.size = Vector2i(1280,720)
	ui = root.get_node("UI")
	router = root.get_node("SceneRouter")
	cinema = root.get_node("CinematicDirector")
	var state: Node = root.get_node("GameState")
	_path = str(state.get_script().get_script_constant_map().SAVE_PATH)
	_had_save = FileAccess.file_exists(_path)
	if _had_save:
		_saved = FileAccess.get_file_as_bytes(_path)
	state.call("reset_progress")
	ui.call("show_main_menu")
	await frames(5)
	check(_release_words(ui), "Main menu has no development disclaimers")
	await picture("01_main_menu")
	router.call("go_to", &"village")
	await frames(20)
	var mission: Node3D = current_scene
	var player: Node3D = mission.get("player")
	var parents: Node3D = mission.get("_parents_interaction")
	player.call("teleport_to", parents.global_position + Vector3(0,0,2.4))
	parents.call("interact", player)
	await frames(6)
	check(str((ui.get("_subtitle") as Label).text) == "Buon viaggio Ric! Non dimenticarti la giacca!", "Actual parent interaction shows the supplied greeting")
	check(_release_words(ui), "Village HUD and dialogue have no development disclaimers")
	await frames(185)
	await picture("02_parent_greeting")
	cinema.call("cancel")
	mission.set("state",3)
	mission.call("_enter_road")
	await frames(8)
	ui.call("set_subtitle","","")
	ui.set("_banner_remaining",0.0)
	(ui.get("_banner") as Control).hide()
	var car: Node3D = mission.get("car")
	var events: Node = mission.get("road_events")
	var profile: Script = load("res://world/road/road_profile.gd")
	var expected: Array[String] = ["Analisi 1", "Modellistica di Sistemi Meccanici", "Model Identification and Data Analysis", "Software Engineering"]
	var obstacles: Array = events.get("obstacles")
	for index: int in range(obstacles.size()):
		var obstacle: Node3D = obstacles[index]
		check(str(obstacle.get_meta("exam_label")) == expected[index], "Road exam order: " + expected[index])
		var z: float = obstacle.position.z + 9.0
		car.call("reset_to", Vector3(obstacle.position.x,profile.height_at(z)+0.15,z))
		await frames(20)
		await picture("03_exam_%d" % (index+1))
	ui.call("stop_character_voice")
	router.call("go_to",&"piazza")
	await frames(20)
	var entry: Node3D = current_scene
	var entrance: Node3D = entry.get("entrance")
	player = entry.get("player")
	player.call("teleport_to",entrance.global_position + Vector3(0,0,1.8))
	entrance.call("interact",player)
	cinema.call("skip")
	await frames(4)
	check(ui.call("is_splash_visible") and cinema.get("_active_id") == &"splash_campus", "Campus image is reserved for the university entrance")
	await frames(35)
	await picture("04_campus_loading")
	cinema.call("skip")
	await frames(25)
	var classroom: Node = current_scene
	classroom.call("_begin_attempt")
	await frames(5)
	await picture("05_gang_question")
	var catalog: RefCounted = classroom.get("catalog")
	var questions: Array = catalog.get("questions")
	var names: Array[String] = []
	for question: Dictionary in questions:
		names.append(str(question.display_name))
	check(names == ["gabri","michael","samu"], "All gang display names match the supplied names")
	var stage: Node3D = classroom.get("stage")
	(classroom.get("panel") as Control).hide()
	var ids: Array[String] = ["mich"]
	stage.call("start_exam",ids,{})
	stage.call("seek_exam",8.5)
	stage.set_process(false)
	ui.call("set_mission_overlay",true)
	classroom.set_process(false)
	await frames(5)
	await picture("06_exam_production_view")
	var camera: Camera3D = stage.get("exam_camera")
	var paper: Vector3 = (stage.get_script() as Script).get_script_constant_map().OWN_PAPER
	camera.global_position = paper + Vector3(0,0.65,0.16)
	camera.look_at(paper)
	camera.fov = 52.0
	await frames(5)
	check((stage.get("_friend_name") as Label3D).text == "michael", "Exam paper uses michael rather than the saved internal ID")
	await picture("07_feedback_detail_fixture")
	var preview := Control.new()
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.draw.connect(_draw_people.bind(preview))
	var layer := CanvasLayer.new()
	layer.layer = 40
	root.add_child(layer)
	layer.add_child(preview)
	await frames(5)
	await picture("08_photo_detail_fixture")
	layer.queue_free()
	await frames(3)
	ui.call("stop_character_voice")
	cinema.call("cancel")
	# Release the standalone stage/portrait preview before renderer shutdown,
	# as the normal game does when leaving the classroom for the laboratory.
	catalog = null
	stage = null
	classroom = null
	router.call("return_to_menu")
	await frames(12)
	if _had_save:
		var file: FileAccess = FileAccess.open(_path,FileAccess.WRITE)
		file.store_buffer(_saved)
	elif FileAccess.file_exists(_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))
	OS.delay_msec(100)
	print("FINAL PRESENTATION RESULT: %d checks, %d failures; GPU=%s; renderer=%s; viewport=%s" % [checks,failures,RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_method(),str(root.size)])
	router.call("quit_game",0 if failures == 0 else 1)

func _release_words(node: Node) -> bool:
	var bad := RegEx.new()
	bad.compile("(?i)provvisor|prototipo|segnaposto")
	if node is Label and (node as Label).is_visible_in_tree() and bad.search((node as Label).text) != null:
		return false
	for child: Node in node.get_children():
		if not _release_words(child):
			return false
	return true

func _draw_people(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0,0,1280,720),Color("173440"))
	var people: Script = load("res://ui/m04/portraits/people_portraits.gd")
	var font: Font = ThemeDB.fallback_font
	canvas.draw_string(font,Vector2(70,65),"Dettaglio QA · stessi volti e abiti del minigioco",HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("f6c970"))
	var roles: Array[String] = ["relatore","controrelatore","madre"]
	for index: int in range(3):
		var x: float = 260.0+index*380.0
		people.draw_person(canvas,Vector2(x,620),3.7,roles[index])
		canvas.draw_string(font,Vector2(x-110,675),["Rocco · Relatore","Ferrarini · Controrelatore","Madre"][index],HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("fff1cf"))

func picture(name: String) -> void:
	if not capture:
		return
	await process_frame
	RenderingServer.force_draw(false)
	var folder: String = ProjectSettings.globalize_path("res://../artifacts/final_release/captures")
	DirAccess.make_dir_recursive_absolute(folder)
	check(root.get_texture().get_image().save_png(folder.path_join(name+".png")) == OK,"Captured "+name)

func _process(_delta: float) -> bool:
	if _started > 0 and Time.get_ticks_msec()-_started > 90000:
		printerr("Final presentation watchdog")
		quit(1)
	return false
