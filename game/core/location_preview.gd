extends Node3D
## Optional location exploration entry, separate from the playable mission routes.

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
		MissionManager.set_objective(&"explore", "Piazza Leonardo · raggiungi l'ingresso del Politecnico.")
		UI.show_banner("BENVENUTO A MILANO", "Piazza Leonardo da Vinci", 5.0)
	else:
		MissionManager.set_objective(&"robot_entry", "Il robot · esplora il laboratorio di ricerca.")
		UI.show_banner("03 / IL ROBOT", "Laboratorio di ricerca", 5.0)
	var goal := Interactable.new()
	goal.name = "LocationObjective"
	goal.prompt_text = "E / Invio · Esplora la destinazione"
	goal.position = world.get_node("Markers/Objective").position
	add_child(goal)
	goal.interacted.connect(_show_status)

func _process(_delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(world):
		UI.set_navigation(world.get_node("Markers/Objective").global_position, player.global_position, player.get_camera().global_rotation.y)

func _show_status(_actor: Node3D) -> void:
	UI.set_subtitle("IL ROBOT", "Sei arrivato al laboratorio. Esplora la sala insieme al tuo robottino.")
