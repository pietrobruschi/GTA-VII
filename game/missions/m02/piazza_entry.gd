extends Node3D
## Preserve the walkable M01 destination; M02 activates at the university door.
var player: PlayerController
var world: Node3D
var entrance: Interactable
var activated: bool = false
const RESOURCES: Script = preload("res://missions/m02/m02_resources.gd")

func _ready() -> void:
	world = load("res://world/piazza_leo/piazza.tscn").instantiate() as Node3D
	add_child(world)
	player = load("res://player/player.tscn").instantiate() as PlayerController
	add_child(player)
	var spawn: Marker3D = world.get_node("Markers/PlayerSpawn") as Marker3D
	player.teleport_to(spawn.global_position, spawn.global_rotation.y)
	GameState.checkpoint = &"piazza"
	MissionManager.start_mission(&"m02")
	MissionManager.set_objective(&"university_entrance", "Raggiungi l'ingresso del Politecnico per l'ultimo esame.")
	GameState.save_checkpoint()
	UI.show_hud()
	UI.set_objective("Raggiungi l'ingresso del Politecnico per l'ultimo esame.")
	UI.show_banner("L'ULTIMO ESAME", "Raggiungi l'ingresso · Raduna la gang", 3.5)
	entrance = Interactable.new()
	entrance.name = "UniversityEntrance"
	entrance.position = world.get_node("Markers/Objective").position
	entrance.prompt_text = "E / Invio · Entra per l'ultimo esame"
	entrance.interaction_range = 3.2
	add_child(entrance)
	entrance.interacted.connect(_enter_classroom)
	CinematicDirector.finished.connect(_on_cinematic_finished)

func _process(_delta: float) -> void:
	if not activated and is_instance_valid(player):
		UI.set_navigation(entrance.global_position, player.global_position, player.get_camera().global_rotation.y)

func _enter_classroom(_actor: Node3D) -> void:
	if activated:
		return
	activated = true
	entrance.interaction_enabled = false
	player.set_control_enabled(false)
	UI.set_prompt("")
	RESOURCES.call("request_preload")
	UI.fade_to_black(0.6)
	CinematicDirector.play(&"m02_entrance_fade", 0.6)

func _on_cinematic_finished(id: StringName) -> void:
	if id == &"m02_entrance_fade" and activated:
		SceneRouter.go_to_with_splash(&"classroom", &"campus")
