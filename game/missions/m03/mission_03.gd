extends Node3D

enum State { APPROACH, QUIZ, ACCEPTED, DUEL, ESCORT, DEPARTING }

const LAB: PackedScene = preload("res://world/lab/lab.tscn")
const PLAYER: PackedScene = preload("res://player/player.tscn")
const ROBOT: Script = preload("res://characters/robot/robot_actor.gd")
const PANEL: Script = preload("res://ui/m03/robot_panel.gd")
const DUEL: Script = preload("res://missions/m03/robot_duel.gd")
const QUIZ_PATH: String = "res://data/content/m03_quiz.json"
const DEPARTURE_CUE: StringName = &"m03_departure"

var state: State = State.APPROACH
var world: Node3D
var player: PlayerController
var companion: Node3D
var rival: Node3D
var panel: Control
var entrance: Interactable
var exit: Interactable
var duel: Node3D
var questions: Array[Dictionary] = []
var _feedback_remaining: float = 0.0
var _beacon: Node3D

func _ready() -> void:
	world = LAB.instantiate()
	add_child(world)
	player = PLAYER.instantiate()
	add_child(player)
	var spawn: Marker3D = _marker("PlayerSpawn")
	player.teleport_to(spawn.global_position, spawn.global_rotation.y)
	companion = _place_robot(&"companion", _marker("RobotNear"))
	rival = _place_robot(&"rival", _marker("RobotFar"))
	var nameplate := Label3D.new()
	nameplate.name = "TiagoNameplate"
	nameplate.text = "Tiago"
	nameplate.font_size = 34
	nameplate.pixel_size = 0.006
	nameplate.position = Vector3(0, 1.94, 0)
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.modulate = Color("fff1cf")
	nameplate.outline_modulate = Color("13232e")
	nameplate.outline_size = 9
	rival.add_child(nameplate)
	entrance = _interactable("RobotInteraction", companion.global_position, "E / Invio · Attiva il robottino", _begin_quiz)
	exit = _interactable("LabExit", _marker("Exit").global_position, "E / Invio · Prosegui con il robottino", _depart)
	exit.interaction_enabled = false
	_beacon = _make_beacon()
	var canvas := CanvasLayer.new()
	canvas.layer = 20
	add_child(canvas)
	panel = PANEL.new()
	canvas.add_child(panel)
	panel.connect("answer_selected", _accept_answer)
	duel = DUEL.new()
	add_child(duel)
	CinematicDirector.finished.connect(_on_cinematic_finished)
	UI.show_hud()
	MissionManager.start_mission(&"m03")
	GameState.checkpoint = &"lab"
	if GameState.companion_unlocked and "m03" in GameState.completed_missions:
		_start_escort(false)
	else:
		GameState.quiz_progress = 0
		questions = _read_quiz()
		if questions.is_empty():
			entrance.interaction_enabled = false
		MissionManager.set_objective(&"robot_entry", "Avvicinati al primo robottino e attivalo.")
		UI.show_banner("03 / IL ROBOT", "Rispondi a tre domande per attivare il robottino.", 5.0)
	GameState.save_checkpoint()

func _marker(id: String) -> Marker3D:
	return world.get_node("Markers/" + id) as Marker3D

func _place_robot(variant: StringName, marker: Marker3D) -> Node3D:
	var robot: Node3D = ROBOT.new()
	robot.name = "RobotCompanion" if variant == &"companion" else "RobotRival"
	robot.call("configure", variant)
	add_child(robot)
	robot.global_transform = marker.global_transform
	return robot

func _interactable(id: String, at: Vector3, prompt: String, action: Callable) -> Interactable:
	var trigger := Interactable.new()
	trigger.name = id
	trigger.prompt_text = prompt
	trigger.interaction_range = 2.45
	add_child(trigger)
	trigger.global_position = at
	trigger.interacted.connect(action)
	return trigger

func _make_beacon() -> Node3D:
	var icon := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 4
	mesh.rings = 1
	mesh.radius = 0.14
	mesh.height = 0.48
	icon.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffc772")
	icon.material_override = mat
	add_child(icon)
	return icon

func _read_quiz() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(QUIZ_PATH))
	if parsed is Dictionary:
		var entries: Variant = parsed.get("questions")
		if entries is Array and entries.size() == 3:
			for entry: Variant in entries:
				if not entry is Dictionary or not entry.get("prompt") is String or not entry.get("answers") is Array:
					break
				var answers: Array = entry.answers
				if answers.size() != 3 or answers.any(func(answer: Variant) -> bool: return not answer is String or answer.strip_edges().is_empty()):
					break
				result.append(entry)
	if result.size() == 3:
		return result
	push_error("Missione 3: servono tre domande con tre risposte in " + QUIZ_PATH)
	return []

func _begin_quiz(actor: Node3D) -> void:
	if actor != player or state != State.APPROACH or questions.is_empty():
		return
	entrance.interaction_enabled = false
	player.set_control_enabled(false)
	UI.set_prompt("")
	UI.set_mission_overlay(true)
	UI.stop_character_voice()
	duel.call("frame_quiz", companion)
	_show_question()

func _show_question() -> void:
	state = State.QUIZ
	var index: int = GameState.quiz_progress
	var question: Dictionary = questions[index]
	var answers: Array[String] = []
	answers.assign(question.answers)
	panel.call("show_question", index, questions.size(), question.prompt, answers, question.get("answer_images", {}))

func _accept_answer(index: int) -> void:
	if state != State.QUIZ or get_tree().paused or index < 0 or index >= 3:
		return
	state = State.ACCEPTED
	GameState.quiz_progress += 1
	panel.call("show_accepted", index)
	UI.play_character_voice(&"yuppi")
	_feedback_remaining = 0.95

func _process(delta: float) -> void:
	match state:
		State.APPROACH, State.ESCORT:
			var target: Vector3 = entrance.global_position if state == State.APPROACH else exit.global_position
			_beacon.position = target + Vector3.UP * 1.95
			_beacon.rotate_y(delta * 1.4)
			UI.set_navigation(target, player.global_position, player.get_camera().global_rotation.y)
		State.ACCEPTED:
			_feedback_remaining -= delta
			if _feedback_remaining <= 0.0:
				if GameState.quiz_progress == questions.size():
					_start_duel()
				else:
					_show_question()

func _start_duel() -> void:
	state = State.DUEL
	panel.call("close_panel")
	_beacon.hide()
	UI.set_mission_overlay(false)
	UI.set_cinematic_hud(true)
	duel.call("begin", companion, rival, panel)

func _on_cinematic_finished(id: StringName) -> void:
	if id == &"m03_duel" and state == State.DUEL:
		_start_escort(true)
	elif id == DEPARTURE_CUE and state == State.DEPARTING:
		SceneRouter.go_to_with_splash(&"graduation", &"robot_boss")

func _start_escort(complete_now: bool) -> void:
	state = State.ESCORT
	entrance.interaction_enabled = false
	duel.call("apply_final_pose", companion, rival, panel)
	companion.call("follow", player)
	GameState.companion_unlocked = true
	GameState.quiz_progress = 3
	if complete_now:
		MissionManager.complete_mission(&"m03")
	exit.interaction_enabled = true
	_beacon.show()
	player.set_control_enabled(true)
	player.get_camera().make_current()
	UI.set_cinematic_hud(false)
	UI.set_subtitle("", "")
	UI.block_gameplay_input()
	MissionManager.set_objective(&"escort_robot", "Il robottino ti segue. Raggiungi l’uscita del laboratorio.")
	if complete_now:
		GameState.save_checkpoint()
		UI.show_banner("MISSION PASSED", "Il robottino si è unito a te", 3.5)

func _depart(actor: Node3D) -> void:
	if actor != player or state != State.ESCORT:
		return
	state = State.DEPARTING
	exit.interaction_enabled = false
	player.set_control_enabled(false)
	companion.call("stop")
	GameState.checkpoint = &"graduation"
	GameState.mission_id = &"m04"
	GameState.objective_id = &"discussion"
	GameState.save_checkpoint()
	UI.fade_to_black(0.65)
	CinematicDirector.play(DEPARTURE_CUE, 0.65)
