extends Node3D
## Orchestrates the mission; catalog, presentation, sound and exam art are separate.
enum State { INTRODUCTION, QUESTION_ACTIVE, CORRECT_ANSWER, WASTED, GANG_COMPLETE, EXAM_CINEMATIC, MISSION_PASSED, TRANSITION }
const RESOURCES: Script = preload("res://missions/m02/m02_resources.gd")
const INTRO: String = "È arrivato il momento dell'ultimo esame. Ma prima devi radunare la gang. Riuscirai a riconoscere i tuoi compagni tra tutti questi impostori?"
const CORRECT_SECONDS: float = 1.25
const WASTED_SECONDS: float = 2.8
const TEAM_SECONDS: float = 2.6
const EXAM_SECONDS: float = 13.0
const PASSED_SECONDS: float = 3.5

var state: State = State.INTRODUCTION
var catalog: RefCounted
var session: RefCounted
var panel: Control
var stage: Node3D
var audio: Node
var feedback_remaining: float = 0.0
var completed: bool = false
var _leaving: bool = false

func _ready() -> void:
	UI.show_hud()
	UI.set_mission_overlay(true)
	MissionManager.start_mission(&"m02")
	GameState.checkpoint = &"classroom"
	GameState.friend_ids.clear()
	MissionManager.set_objective(&"gang_intro", "Raduna la gang prima dell'ultimo esame.")
	GameState.save_checkpoint()
	catalog = RESOURCES.call("get_catalog") as RefCounted
	session = load("res://missions/m02/gang_session.gd").new() as RefCounted
	session.call("setup", catalog)
	stage = load("res://cinematics/m02/exam_stage.gd").new() as Node3D
	stage.name = "ExamClassroom"
	add_child(stage)
	stage.connect("meow_requested", _on_meow)
	audio = load("res://audio/m02/m02_audio.gd").new() as Node
	add_child(audio)
	audio.call("start_ambience")
	var canvas := CanvasLayer.new()
	canvas.layer = 20
	canvas.name = "GangInterface"
	add_child(canvas)
	panel = load("res://ui/m02/gang_panel.gd").new() as Control
	canvas.add_child(panel)
	panel.connect("begin_requested", _begin_attempt)
	panel.connect("answer_selected", _answer_selected)
	panel.connect("failure_impact", _on_failure_impact)
	CinematicDirector.finished.connect(_on_cinematic_finished)
	if bool(catalog.get("production_ready")):
		panel.call("show_intro", INTRO)
	else:
		for diagnostic: String in catalog.get("errors"):
			printerr("M02 ASSET: " + diagnostic)
		panel.call("show_intro", "Alcuni ritratti necessari non sono disponibili. Ripristina le immagini e ricarica il checkpoint per iniziare.")

func _begin_attempt() -> void:
	if state != State.INTRODUCTION or not bool(catalog.get("production_ready")):
		return
	session.call("start_attempt")
	_show_question()

func _show_question() -> void:
	state = State.QUESTION_ACTIVE
	GameState.friend_ids.assign(session.get("friend_ids"))
	var question: Dictionary = session.call("current_question")
	MissionManager.set_objective(StringName("recruit_" + str(question.get("id", ""))), "Riconosci %s." % str(question.get("display_name", "il compagno")))
	panel.call("show_question", question, session.get("choices"), session.call("recruited"))

func _answer_selected(asset_id: String) -> void:
	if state != State.QUESTION_ACTIVE or get_tree().paused:
		return
	var result: StringName = session.call("select_asset", asset_id)
	if result == &"correct":
		state = State.CORRECT_ANSWER
		GameState.friend_ids.assign(session.get("friend_ids"))
		var question: Dictionary = session.call("current_question")
		panel.call("show_correct", asset_id, str(question.get("display_name", "Compagno")), session.call("recruited"))
		audio.call("play_success")
		UI.play_character_voice(&"yuppi")
		feedback_remaining = CORRECT_SECONDS
	elif result == &"wrong":
		state = State.WASTED
		panel.call("show_failure", asset_id)
		feedback_remaining = WASTED_SECONDS

func _on_failure_impact() -> void:
	if state == State.WASTED:
		audio.call("play_failure")
		UI.play_character_voice(&"multi_miao")

func _process(delta: float) -> void:
	if feedback_remaining <= 0.0:
		return
	feedback_remaining = maxf(feedback_remaining - delta, 0.0)
	if feedback_remaining > 0.0:
		return
	match state:
		State.CORRECT_ANSWER:
			if bool(session.call("is_complete")):
				state = State.GANG_COMPLETE
				panel.call("show_team", session.call("recruited"))
				audio.call("play_team")
				feedback_remaining = TEAM_SECONDS
			elif bool(session.call("advance")):
				_show_question()
		State.WASTED:
			GameState.friend_ids.clear()
			session.call("start_attempt")
			_show_question()
		State.GANG_COMPLETE:
			_start_exam()

func _start_exam() -> void:
	if state != State.GANG_COMPLETE:
		return
	state = State.EXAM_CINEMATIC
	panel.call("close_panel")
	UI.set_mission_overlay(false)
	UI.set_cinematic_hud(true)
	UI.set_subtitle("", "")
	var portraits: Dictionary = {}
	for friend: Dictionary in session.call("recruited"):
		portraits[friend.id] = friend.texture
	stage.call("start_exam", GameState.friend_ids, portraits)
	CinematicDirector.play(&"m02_exam", EXAM_SECONDS)

func _on_meow() -> void:
	if state == State.EXAM_CINEMATIC:
		UI.play_meow()

func _on_cinematic_finished(id: StringName) -> void:
	if id == &"m02_exam" and state == State.EXAM_CINEMATIC:
		stage.call("finish_exam")
		state = State.MISSION_PASSED
		UI.show_banner("MISSION PASSED", "L'ultimo esame", PASSED_SECONDS)
		UI.set_subtitle("", "Amici reclutati: 3/3 · Preparazione: discutibile\nSpirito di squadra: 100%")
		audio.call("play_passed")
		CinematicDirector.play(&"m02_passed", PASSED_SECONDS)
	elif id == &"m02_passed" and state == State.MISSION_PASSED:
		_complete_mission()
	elif id == &"m02_departure_fade" and state == State.TRANSITION:
		SceneRouter.go_to_with_splash(&"lab", &"wimbledon")

func _complete_mission() -> void:
	if completed or _leaving:
		return
	completed = true
	_leaving = true
	state = State.TRANSITION
	MissionManager.complete_mission(&"m02")
	GameState.friend_ids.assign(session.get("friend_ids"))
	GameState.mission_id = &"m03_pending"
	GameState.objective_id = &"robot_entry"
	GameState.checkpoint = &"lab"
	GameState.save_checkpoint()
	UI.set_subtitle("", "")
	UI.fade_to_black(0.65)
	CinematicDirector.play(&"m02_departure_fade", 0.65)

func _unhandled_input(event: InputEvent) -> void:
	if state == State.MISSION_PASSED and event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		CinematicDirector.skip()

func _exit_tree() -> void:
	if is_instance_valid(audio):
		audio.call("stop_all")
