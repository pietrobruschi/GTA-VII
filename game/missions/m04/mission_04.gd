extends Node3D
## Deferred content entry with the persistent companion.

const ROBOT: Script = preload("res://characters/robot/robot_actor.gd")
var player: PlayerController
var companion: Node3D
var world: Node3D

func _ready() -> void:
	var scene: PackedScene = load("res://world/graduation/graduation.tscn")
	world = scene.instantiate()
	add_child(world)
	var player_scene: PackedScene = load("res://player/player.tscn")
	player = player_scene.instantiate()
	add_child(player)
	player.teleport_to(world.get_node("Markers/PlayerSpawn").global_position)
	GameState.checkpoint = &"graduation"
	UI.show_hud()
	MissionManager.start_mission(&"m04_pending")
	MissionManager.set_objective(&"brief_pending", "La Laurea · missione in attesa del brief. Finale temporaneo.")
	UI.show_banner("FINALE TEMPORANEO", "Missione 4 da definire · Esc per il menu", 8.0)
	if GameState.companion_unlocked:
		companion = ROBOT.new()
		companion.name = "RobotCompanion"
		companion.call("configure", &"companion")
		add_child(companion)
		companion.global_transform = world.get_node("Markers/CompanionSpawn").global_transform
		companion.call("set_active", true)
		companion.call("follow", player)
	GameState.save_checkpoint()

func _process(_delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(world):
		var destination: Vector3 = world.get_node("Markers/Objective").global_position
		UI.set_navigation(destination, player.global_position, player.get_camera().global_rotation.y)
