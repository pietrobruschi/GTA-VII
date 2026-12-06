extends Node

signal scene_loaded(id: StringName)
const SCENES: Dictionary = {
	&"village": "res://missions/m01/mission_01.tscn",
	&"piazza": "res://core/piazza_arrival.tscn",
	&"lab": "res://core/lab_preview.tscn",
	&"graduation": "res://missions/m04/mission_04.tscn",
}
var spawn_id: StringName = &"default"
var transitioning: bool = false
var _quitting: bool = false

func _ready() -> void:
	get_tree().auto_accept_quit = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

func quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	get_tree().paused = false
	CinematicDirector.cancel()
	var scene: Node = get_tree().current_scene
	get_tree().current_scene = null
	if is_instance_valid(scene):
		scene.queue_free()
	await get_tree().process_frame
	PBRLibrary.clear_cache()
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	get_tree().quit()

func start_new_game() -> void:
	GameState.reset_progress()
	GameState.save_checkpoint()
	go_to(&"village")

func continue_game() -> void:
	if GameState.load_checkpoint():
		go_to(GameState.checkpoint)
	else:
		start_new_game()

func go_to(scene_id: StringName, requested_spawn: StringName = &"default") -> void:
	if transitioning or not SCENES.has(scene_id):
		return
	transitioning = true
	spawn_id = requested_spawn
	get_tree().paused = false
	UI.show_hud()
	call_deferred("_load_scene", scene_id)

func _load_scene(scene_id: StringName) -> void:
	var error: Error = get_tree().change_scene_to_file(SCENES[scene_id])
	if error != OK:
		push_error("Scene load failed: %s (%s)" % [scene_id, error])
		transitioning = false
		return
	await get_tree().process_frame
	transitioning = false
	scene_loaded.emit(scene_id)

func restart_checkpoint() -> void:
	CinematicDirector.cancel()
	go_to(GameState.checkpoint)

func return_to_menu() -> void:
	CinematicDirector.cancel()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://core/bootstrap.tscn")
