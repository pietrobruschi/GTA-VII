extends Node3D
## Safe entry points for later missions. No unimplemented mission is marked complete.

@export var world_path: String
@export var location_id: StringName = &"piazza"
@export var pending_mission: StringName = &"m02_pending"
var player: CharacterBody3D
var world: Node3D

func _ready() -> void:
	var scene: PackedScene = load(world_path)
	world = scene.instantiate()
	add_child(world)
	var player_scene: PackedScene = load("res://player/player.tscn")
	player = player_scene.instantiate()
	add_child(player)
	var marker: Marker3D = world.get_node("Markers/PlayerSpawn")
	player.teleport_to(marker.global_position, marker.global_rotation.y)
	GameState.checkpoint = location_id
	MissionManager.start_mission(pending_mission)
	GameState.save_checkpoint()
	UI.show_hud()
	if location_id == &"piazza":
		MissionManager.set_objective(&"prototype_endpoint", "Piazza Leonardo · esplora il blocco. Missione 2 in sviluppo.")
		UI.show_banner("BENVENUTO A MILANO", "Prima vertical slice completata · Missione 2 in sviluppo", 5.0)
	else:
		MissionManager.set_objective(&"robot_entry", "Il robot · Esplora il laboratorio. La prossima missione è in preparazione.")
		UI.show_banner("03 / IL ROBOT", "Laboratorio di ricerca · Missione in preparazione", 5.0)
	var goal := Interactable.new()
	goal.name = "PrototypeEndpoint"
	goal.prompt_text = "E / Invio · Stato del prototipo"
	goal.position = world.get_node("Markers/Objective").position
	add_child(goal)
	goal.interacted.connect(_show_status)

func _process(_delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(world):
		UI.set_navigation(world.get_node("Markers/Objective").global_position, player.global_position, player.get_camera().global_rotation.y)

func _show_status(_actor: Node3D) -> void:
	UI.set_subtitle("IL ROBOT", "Sei arrivato al laboratorio. La Missione 3 è in preparazione. Esc: pausa e checkpoint.")
