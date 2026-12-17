extends SceneTree
## Focused release-content and composition checks. Rendering is verified separately.
## Run through tools/godot.sh with GTA_LOCAL_STATE_DIR set to isolated test state.

var _saved: PackedByteArray
var _had_save: bool = false
var _save_path: String = ""
var _started: int = 0
var _finishing: bool = false

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, words: String) -> void:
	checks += 1
	failures += 0 if ok else 1
	print(("PASS: " if ok else "FAIL: ") + words)

func frames(n: int) -> void:
	for i: int in range(n):
		await physics_frame

func _run() -> void:
	if OS.get_environment("GTA_LOCAL_STATE_DIR").is_empty():
		push_error("Run final_lab_exam_test with GTA_LOCAL_STATE_DIR set to an isolated test directory.")
		quit(2)
		return
	_started = Time.get_ticks_msec()
	var state: Node = root.get_node("GameState")
	_save_path = str(state.get_script().get_script_constant_map()["SAVE_PATH"])
	_had_save = FileAccess.file_exists(_save_path)
	if _had_save:
		_saved = FileAccess.get_file_as_bytes(_save_path)
	var router: Node = root.get_node("SceneRouter")
	state.call("reset_progress")
	router.call("go_to", &"lab")
	await frames(25)
	var lab: Node3D = current_scene
	var content: Array = lab.get("questions")
	check(content.size() == 3 and content[0].answers[1].contains("25000"), "Word count supplied as 25000 without placeholder")
	var nameplate: Label3D = (lab.get("rival") as Node).get_node_or_null("TiagoNameplate") as Label3D
	check(nameplate != null and nameplate.text == "Tiago", "Rival has the Tiago nameplate")
	var player: Node3D = lab.get("player")
	var entrance: Node3D = lab.get("entrance")
	player.call("teleport_to", entrance.global_position + Vector3(0,0,1.4))
	entrance.call("interact", player)
	await frames(12)
	var panel: Control = lab.get("panel")
	var images: Array = panel.get("_answer_images")
	check((images[0] as TextureRect).visible and (images[0] as TextureRect).texture != null, "Supplied equation renders as option one")
	var labels: Array = panel.get("_answer_labels")
	check(not (labels[0] as Label).visible and (labels[1] as Label).text.contains("25000"), "Equation occupies the answer instead of a placeholder label")
	var buttons: Array = panel.get("buttons")
	var quiz: Control = panel.get("_quiz")
	print("LAYOUT: quiz="+str(quiz.get_global_rect())+" lastbutton="+str((buttons[2] as Button).get_global_rect())+" equation="+str((images[0] as TextureRect).get_global_rect()))
	check((buttons[2] as Button).get_global_rect().end.y < quiz.get_global_rect().end.y, "Third answer fits below the full equation at 720p")
	for answer: int in [0,1,2]:
		lab.call("_accept_answer", answer)
		await frames(64)
	var duel: Node3D = lab.get("duel")
	check(int(lab.get("state")) == 3, "Supplied quiz answers still enter the duel")
	await frames(360)
	check(bool(duel.get("_equipped")) and not bool(duel.get("pulse_fired")), "Long aim stage equips the emitter before firing")
	var charge: MeshInstance3D = duel.get("_charge")
	check(charge != null and charge.visible, "Charged emitter is visible during aim hold")
	await frames(185)
	check(bool(duel.get("pulse_fired")) and bool((lab.get("rival") as Node).get("_disabled")), "Single pulse disables Tiago after the deliberate aim")
	await frames(310)
	check(int(lab.get("state")) == 4 and bool(state.get("companion_unlocked")), "Natural 14-second duel restores control and follower")
	check(not charge.visible and not bool((lab.get("companion") as Node).get("_armed")), "Finalization removes charge and holsters emitter")
	var stage: Node3D = load("res://cinematics/m02/exam_stage.gd").new()
	root.add_child(stage)
	await frames(3)
	var diagrams: Array[Node] = stage.find_children("*NegativeFeedback*", "Node3D", true, false)
	check(diagrams.size() == 3, "Board and both exam papers carry the feedback loop")
	var symbols_present: bool = diagrams.size() == 3
	for diagram: Node in diagrams:
		var words: Array[String] = []
		for label: Label3D in diagram.find_children("*", "Label3D", true, false):
			words.append(label.text)
		for required: String in ["r(s)", "e(s)", "u(s)", "y(s)", "C(s)", "G(s)", "+", "−"]:
			symbols_present = symbols_present and words.has(required)
	check(symbols_present, "Every loop has controller, plant, named signals and both summing inputs")
	var ids: Array[String] = ["mich"]
	stage.call("start_exam", ids, {})
	var friend_label: Label3D = stage.get("_friend_name")
	check(friend_label.text == "michael", "Neighbour's display name is michael with stable saved ID")
	stage.queue_free()
	await frames(4)
	print("FINAL LAB/EXAM RESULT: %d checks, %d failures" % [checks,failures])
	_finish()

func _process(_delta: float) -> bool:
	if _started > 0 and Time.get_ticks_msec() - _started > 60000:
		check(false, "Focused lab/exam verification watchdog")
		_finish()
	return false

func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	_started = 0
	root.get_node("CinematicDirector").call("cancel")
	root.get_node("UI").call("stop_character_voice")
	if _had_save:
		var file: FileAccess = FileAccess.open(_save_path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(_saved)
		else:
			push_error("Could not restore isolated checkpoint bytes")
			failures += 1
	elif FileAccess.file_exists(_save_path):
		var error: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(_save_path))
		if error != OK:
			push_error("Could not remove isolated test checkpoint")
			failures += 1
	OS.delay_msec(100)
	root.get_node("SceneRouter").call("quit_game", 0 if failures == 0 else 1)
