extends Node

signal objective_changed(id: StringName, text: String)
signal mission_completed(id: StringName)
var completed: Dictionary = {}

func start_mission(id: StringName) -> void:
	GameState.mission_id = id
	completed.erase(id)

func set_objective(id: StringName, text: String) -> void:
	GameState.objective_id = id
	objective_changed.emit(id, text)
	UI.set_objective(text)

func complete_mission(id: StringName) -> bool:
	if completed.get(id, false):
		return false
	completed[id] = true
	GameState.mark_mission_completed(id)
	mission_completed.emit(id)
	return true
