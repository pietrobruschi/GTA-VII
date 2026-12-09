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
	check(ui.call("is_splash_visible"), "Pack displays its local classroom loading artwork")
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
	check(ui.call("is_splash_visible"), "Pack displays the local Il Robot loading transition")
	cinema.call("skip")
	await frames(25)
	check(current_scene != null and current_scene.scene_file_path == "res://core/lab_preview.tscn", "Pack reaches the separated Mission3 entry")
	check(state.call("load_checkpoint") and (state.get("friend_ids") as Array) == ["gabri","mich","sam"] and state.get("checkpoint") == &"lab", "Exported checkpoint restores the recruited gang and laboratory")
	var meow: AudioStreamPlayer = ui.get("_meow") as AudioStreamPlayer
	meow.stop()
	meow.stream = null
	OS.delay_msec(75)
	print("M02 PACK RESULT: %d checks, %d failures" % [checks, failures])
	router.call("quit_game", 0 if failures == 0 else 1)
