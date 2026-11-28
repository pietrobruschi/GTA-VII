extends Node3D
## Deferred content entry. Companion position is reserved without inventing a story.

func _ready() -> void:
	var scene: PackedScene = load("res://world/graduation/graduation.tscn")
	var world: Node3D = scene.instantiate()
	add_child(world)
	var player_scene: PackedScene = load("res://player/player.tscn")
	var player: CharacterBody3D = player_scene.instantiate()
	add_child(player)
	player.teleport_to(world.get_node("Markers/PlayerSpawn").global_position)
	GameState.checkpoint = &"graduation"
	MissionManager.start_mission(&"m04_pending")
	MissionManager.set_objective(&"brief_pending", "La Laurea · missione in attesa del brief. Finale temporaneo.")
	UI.show_hud()
	UI.show_banner("FINALE TEMPORANEO", "Missione 4 da definire · Esc per il menu", 8.0)
	if GameState.companion_unlocked:
		var reserved := Node3D.new()
		reserved.name = "CompanionSpawnReserved"
		add_child(reserved)
		reserved.global_position = world.get_node("Markers/CompanionSpawn").global_position
		# A3 replaces this visibly labeled proxy with CompanionController later.
		var proxy: Node3D = CharacterArt.create_person("robot_proxy", Color("d9e3d7"))
		reserved.add_child(proxy)
		var label := Label3D.new()
		label.text = "COMPAGNO · SEGNAPOSTO"
		label.position.y = 2.2
		label.font_size = 42
		reserved.add_child(label)
