extends Node

const SAVE_PATH: String = "user://checkpoint.json"
const SAVE_VERSION: int = 1
var mission_id: StringName = &"m01"
var objective_id: StringName = &"greeting"
var checkpoint: StringName = &"village"
var friend_ids: Array[String] = []
var quiz_progress: int = 0
var companion_unlocked: bool = false
var completed_missions: Array[String] = []
var last_save_error: String = ""

func reset_progress() -> void:
	mission_id = &"m01"
	objective_id = &"greeting"
	checkpoint = &"village"
	friend_ids.clear()
	quiz_progress = 0
	companion_unlocked = false
	completed_missions.clear()

func mark_mission_completed(id: StringName) -> void:
	if str(id) not in completed_missions:
		completed_missions.append(str(id))

func save_checkpoint() -> bool:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		last_save_error = "Checkpoint non scrivibile: %s" % FileAccess.get_open_error()
		return false
	file.store_string(JSON.stringify({"version": SAVE_VERSION, "mission_id": str(mission_id), "objective_id": str(objective_id), "checkpoint": str(checkpoint), "friend_ids": friend_ids, "quiz_progress": quiz_progress, "companion_unlocked": companion_unlocked, "completed_missions": completed_missions}))
	last_save_error = ""
	return true

func has_checkpoint() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_checkpoint() -> bool:
	if not has_checkpoint():
		return false
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return false
	var data: Variant = parser.data
	if not data is Dictionary or data.get("version") != SAVE_VERSION:
		return false
	var location: String = str(data.get("checkpoint", ""))
	if location not in ["village", "piazza", "classroom", "lab", "graduation"]:
		return false
	# Validate the complete payload before changing any live state.
	var friends: Variant = data.get("friend_ids", [])
	var progress: Variant = data.get("quiz_progress", 0)
	if not friends is Array or not (progress is int or progress is float):
		return false
	if not data.get("companion_unlocked", false) is bool:
		return false
	for value: Variant in friends:
		if not value is String:
			return false
	# Optional v1 extension: old checkpoints without this key remain valid.
	var finished: Variant = data.get("completed_missions", [])
	if not finished is Array:
		return false
	for value: Variant in finished:
		if not value is String or value not in ["m01", "m02", "m03", "m04"]:
			return false
	checkpoint = StringName(location)
	mission_id = StringName(str(data.get("mission_id", "m01")))
	objective_id = StringName(str(data.get("objective_id", "greeting")))
	friend_ids.clear()
	for value: String in friends:
		friend_ids.append(value)
	quiz_progress = clampi(int(progress), 0, 3)
	companion_unlocked = bool(data.get("companion_unlocked", false))
	completed_missions.clear()
	for value: String in finished:
		if value not in completed_missions:
			completed_missions.append(value)
	return true
