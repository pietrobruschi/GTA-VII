extends SceneTree
## Run from /tmp with --main-pack <PCK> and this external verification script.
var checks: int = 0
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame
func check(condition: bool, message: String) -> void:
	checks += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + message)
func _run() -> void:
	var router: Node = root.get_node("SceneRouter")
	var cinema: Node = root.get_node("CinematicDirector")
	var ui: Node = root.get_node("UI")
	var state: Node = root.get_node("GameState")
	router.call("go_to", &"piazza")
	await frames(25)
	check(current_scene != null and current_scene.get("entrance") != null, "Pack exposes the real university entrance")
	var entry: Node3D = current_scene as Node3D
	var player: Node3D = entry.get("player") as Node3D
	var entrance: Node3D = entry.get("entrance") as Node3D
	player.call("teleport_to", entrance.global_position + Vector3(0,0,1.8))
	await frames(20)
	entrance.call("interact", player)
	check(bool(entry.get("activated")), "Packed entrance activates and disables movement")
	cinema.call("skip")
	await frames(3)
	check(ui.call("is_splash_visible") and cinema.get("_active_id") == &"splash_campus", "Pack displays the dedicated local campus loading artwork")
	cinema.call("skip")
	await frames(25)
	var mission: Node = current_scene
	check(mission != null and mission.scene_file_path == "res://missions/m02/mission_02.tscn", "Pack loads the Mission2 classroom")
	if mission == null or mission.get("catalog") == null:
		router.call("quit_game", 1)
		return
	var catalog: RefCounted = mission.get("catalog") as RefCounted
	check(bool(catalog.get("production_ready")) and (catalog.get("textures") as Dictionary).size() == 12, "All twelve portrait remaps preload from the PCK")
	check((catalog.get("errors") as Array).is_empty(), "Pack has no missing-image or integrity diagnostics")
	var names: Array[String] = []
	for question: Dictionary in catalog.get("questions"):
		names.append(str(question.display_name))
	check(names == ["gabri", "michael", "samu"], "Pack includes the three final gang display names")
	mission.call("_begin_attempt")
	for index: int in range(3):
		var session: RefCounted = mission.get("session") as RefCounted
		var question: Dictionary = session.call("current_question")
		mission.call("_answer_selected", str(question.correct_id))
		check((state.get("friend_ids") as Array).size() == index + 1, "Packed recognition recruits friend %d" % (index+1))
		await frames(95)
	check(int(mission.get("state")) == 4, "Packed mission presents the complete gang")
	await frames(170)
	check(int(mission.get("state")) == 5, "Packed classroom starts the first-person examination")
	cinema.call("skip")
	check(int(mission.get("state")) == 6 and int(mission.get("stage").get("written_characters")) > 150, "Packed exam skip applies written answers and passed presentation")
	cinema.call("skip")
	check(bool(mission.get("completed")) and (state.get("completed_missions") as Array).has("m02"), "Pack persists Mission2 completion exactly once")
	cinema.call("skip")
	await frames(3)
	check(ui.call("is_splash_visible") and cinema.get("_active_id") == &"splash_politecnico", "Pack displays the Politecnico loading illustration")
	cinema.call("skip")
	await frames(25)
	check(current_scene != null and current_scene.scene_file_path == "res://missions/m03/mission_03.tscn", "Pack reaches the playable Mission3 entry")
	check(state.call("load_checkpoint") and (state.get("friend_ids") as Array) == ["gabri","mich","sam"] and state.get("checkpoint") == &"lab", "Exported checkpoint restores the recruited gang and laboratory")
	var lab: Node = current_scene
	var questions: Array = lab.get("questions")
	check(str(questions[0].answers[1]).contains("25000") and ResourceLoader.exists(str(questions[0].answer_images["0"])), "Pack includes the supplied equation and word count")
	var tiago: Label3D = (lab.get("rival") as Node).get_node_or_null("TiagoNameplate") as Label3D
	check(tiago != null and tiago.text == "Tiago", "Packed rival has the Tiago nameplate")
	var robot_trigger: Node3D = lab.get("entrance")
	if robot_trigger == null:
		router.call("quit_game", 1)
		return
	player = lab.get("player")
	player.call("teleport_to", robot_trigger.global_position + Vector3(0, 0, 1.4))
	robot_trigger.call("interact", player)
	for answer: int in [0, 1, 2]:
		lab.get("panel").emit_signal("answer_selected", answer)
		await frames(67)
	check(int(lab.get("state")) == 3 and state.get("quiz_progress") == 3, "All three packed quiz answers advance to the duel")
	cinema.call("skip")
	check(bool(state.get("companion_unlocked")) and int(lab.get("state")) == 4, "Packed duel unlocks the companion")
	var exit_trigger: Node3D = lab.get("exit")
	player.call("teleport_to", exit_trigger.global_position + Vector3(0, 0, 1.4))
	exit_trigger.call("interact", player)
	cinema.call("skip")
	await frames(3)
	check(ui.call("is_splash_visible") and cinema.get("_active_id") == &"splash_robot_boss", "Pack displays the boss and robot illustration")
	cinema.call("skip")
	await frames(25)
	check(current_scene.get("companion") != null and state.get("checkpoint") == &"graduation", "Packed finale restores the follower")
	check(ResourceLoader.exists("res://assets/content/m04/rocco.jpg") and ResourceLoader.exists("res://assets/content/m04/ferrarini.jpg") and ResourceLoader.exists("res://assets/content/m04/madre.jpg"), "Pack includes all three supplied final-runner faces")
	var finale: Node = current_scene
	var desk: Node3D = finale.get("desk")
	player = finale.get("player")
	player.call("teleport_to", desk.global_position + Vector3(0, 0, 1.4))
	desk.call("interact", player)
	finale.call("_start_runner")
	var runner: Control = finale.get("runner")
	var jumped: Dictionary = {}
	for tick: int in range(2200):
		if int(finale.get("state")) != 1 or runner.get("mode") != &"running":
			break
		for obstacle: Dictionary in runner.get("obstacles"):
			if not jumped.has(obstacle.id) and float(runner.get("distance")) >= float(obstacle.x) - 90.0:
				jumped[obstacle.id] = true
				runner.call("jump")
		await physics_frame
	check(jumped.size() == 3 and (runner.get("collected_ids") as Array).size() == 3, "Packed runner clears three figures and collects all celebration items")
	check(int(finale.get("state")) == 2 and (state.get("completed_missions") as Array).has("m04"), "Packed pergamena completes the last mission")
	check(finale.get("ending").get("mode") == &"drumroll" and (finale.get("ending").get("_drumroll") as AudioStreamPlayer).stream != null, "Packed supplied film is preceded by the original drumroll")
	var video_deadline: int = Time.get_ticks_msec() + 28000
	while int(finale.get("state")) == 2 and Time.get_ticks_msec() < video_deadline:
		OS.delay_msec(10)
		await process_frame
	check(int(finale.get("state")) == 3 and state.get("mission_id") == &"complete", "Packed supplied video reaches congratulations")
	check(state.call("load_checkpoint") and state.get("objective_id") == &"congratulations", "Packed completed ending restores from disk")
	var meow: AudioStreamPlayer = ui.get("_meow") as AudioStreamPlayer
	meow.stop()
	meow.stream = null
	OS.delay_msec(75)
	print("M02–M04 PACK RESULT: %d checks, %d failures" % [checks, failures])
	router.call("quit_game", 0 if failures == 0 else 1)
