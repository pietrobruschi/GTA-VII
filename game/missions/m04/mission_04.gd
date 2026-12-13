extends Node3D
## The discussion finishes the game through a runner, final video and congratulations.

enum State { APPROACH, RUNNER, VIDEO, CONGRATULATIONS }
const ROBOT: Script = preload("res://characters/robot/robot_actor.gd")
const RUNNER: Script = preload("res://missions/m04/thesis_runner.gd")
const ENDING: Script = preload("res://ui/m04/ending_panel.gd")
const CONTENT_PATH: String = "res://data/content/m04_finale.json"

var state: State = State.APPROACH
var player: PlayerController
var companion: Node3D
var world: Node3D
var desk: Interactable
var runner: Control
var ending: Control
var _completed: bool = false
var _beacon: Node3D
var _content: Dictionary = {}
var _last_collected: int = 0

func _ready() -> void:
	var content: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONTENT_PATH))
	if content is Dictionary:
		_content = content
	world = load("res://world/graduation/graduation.tscn").instantiate()
	add_child(world)
	player = load("res://player/player.tscn").instantiate()
	add_child(player)
	var spawn: Marker3D = world.get_node("Markers/PlayerSpawn")
	player.teleport_to(spawn.global_position, spawn.global_rotation.y)
	companion = ROBOT.new()
	companion.name = "RobotCompanion"
	companion.call("configure", &"companion")
	add_child(companion)
	companion.global_transform = world.get_node("Markers/CompanionSpawn").global_transform
	companion.call("set_active", true)
	companion.call("follow", player)
	GameState.companion_unlocked = true
	desk = Interactable.new()
	desk.name = "DiscussionDesk"
	desk.prompt_text = "E / Invio · Inizia la discussione"
	desk.interaction_range = 2.8
	add_child(desk)
	desk.global_position = world.get_node("Markers/Objective").global_position
	desk.interacted.connect(_begin_discussion)
	_beacon = _make_beacon()
	var canvas := CanvasLayer.new()
	canvas.layer = 20
	add_child(canvas)
	runner = RUNNER.new()
	canvas.add_child(runner)
	runner.connect("begin_requested", _start_runner)
	runner.connect("retry_requested", _retry_runner)
	runner.connect("completed", _runner_completed)
	ending = ENDING.new()
	canvas.add_child(ending)
	ending.connect("ending_finished", _congratulate)
	ending.connect("replay_requested", _replay)
	ending.connect("menu_requested", SceneRouter.return_to_menu)
	_completed = "m04" in GameState.completed_missions
	GameState.checkpoint = &"graduation"
	UI.show_hud()
	MissionManager.start_mission(&"m04")
	if _completed:
		if GameState.objective_id == &"final_video":
			_start_ending()
		else:
			_congratulate()
	else:
		MissionManager.set_objective(&"discussion", "Raggiungi la cattedra insieme al robottino e inizia la discussione.")
		UI.show_banner("04 / LA DISCUSSIONE", "L’ultimo traguardo ti aspetta davanti alla commissione.", 4.5)
	GameState.save_checkpoint()

func _make_beacon() -> Node3D:
	var icon := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 4
	mesh.rings = 1
	mesh.radius = 0.16
	mesh.height = 0.5
	icon.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ffd17e")
	icon.material_override = material
	add_child(icon)
	icon.position = desk.position + Vector3.UP * 1.65
	return icon

func _begin_discussion(actor: Node3D) -> void:
	if actor != player or state != State.APPROACH:
		return
	state = State.RUNNER
	_lock_world()
	runner.call("show_intro")

func _lock_world() -> void:
	player.set_control_enabled(false)
	companion.call("stop")
	desk.interaction_enabled = false
	_beacon.hide()
	UI.set_prompt("")
	UI.set_mission_overlay(true)
	UI.stop_character_voice()

func _start_runner() -> void:
	if state != State.RUNNER or runner.get("mode") != &"intro":
		return
	_last_collected = 0
	runner.call("start_run")

func _retry_runner() -> void:
	if state != State.RUNNER or runner.get("mode") != &"failed":
		return
	_last_collected = 0
	runner.call("retry")

func _runner_completed() -> void:
	if state != State.RUNNER or runner.get("mode") != &"complete":
		return
	if not _completed:
		_completed = true
		MissionManager.complete_mission(&"m04")
	GameState.mission_id = &"complete"
	GameState.objective_id = &"final_video"
	GameState.save_checkpoint()
	_start_ending()
	UI.play_character_voice(&"yuppi")

func _start_ending() -> void:
	state = State.VIDEO
	_lock_world()
	runner.call("close_panel")
	ending.call("show_ending", str(_content.get("video_path", "")))

func _congratulate() -> void:
	if not _completed:
		return
	state = State.CONGRATULATIONS
	_lock_world()
	runner.call("close_panel")
	ending.call("show_congratulations", str(_content.get("congratulations", "Hai raggiunto la tua pergamena. Ora si festeggia!")))
	GameState.mission_id = &"complete"
	GameState.objective_id = &"congratulations"
	GameState.save_checkpoint()

func _replay() -> void:
	if state != State.CONGRATULATIONS:
		return
	ending.call("close_panel")
	state = State.RUNNER
	runner.call("show_intro")

func _process(delta: float) -> void:
	if state == State.APPROACH:
		_beacon.rotate_y(delta * 1.35)
		UI.set_navigation(desk.global_position, player.global_position, player.get_camera().global_rotation.y)
	elif state == State.RUNNER:
		var count: int = (runner.get("collected_ids") as Array).size()
		if count > _last_collected:
			_last_collected = count
			UI.play_character_voice(&"yuppi")

func _exit_tree() -> void:
	if is_instance_valid(ending):
		ending.call("cancel")
