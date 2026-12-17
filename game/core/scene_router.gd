extends Node

signal scene_loaded(id: StringName)
const SCENES: Dictionary = {
	&"village": "res://missions/m01/mission_01.tscn",
	&"piazza": "res://core/piazza_arrival.tscn",
	&"classroom": "res://missions/m02/mission_02.tscn",
	&"lab": "res://missions/m03/mission_03.tscn",
	&"graduation": "res://missions/m04/mission_04.tscn",
}
var spawn_id: StringName = &"default"
var transitioning: bool = false
var _quitting: bool = false
const SPLASH_SECONDS: float = 10.0
const SPLASH_IMAGES: Dictionary = {
	&"wimbledon": "res://assets/splashes/wimbledon.png",
	&"villa": "res://assets/splashes/villa.png",
	&"campus": "res://assets/splashes/campus.png",
	&"politecnico": "res://assets/splashes/politecnico.png",
	&"robot_boss": "res://assets/splashes/robot_boss.png",
}
var _splash_scene: StringName = &""
var _splash_cinematic: StringName = &""
var _request_serial: int = 0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_connect_splash.call_deferred()

func _connect_splash() -> void:
	CinematicDirector.finished.connect(_on_splash_finished)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

func quit_game(exit_code: int = 0) -> void:
	if _quitting:
		return
	_quitting = true
	get_tree().paused = false
	CinematicDirector.cancel()
	_cancel_splash()
	var scene: Node = get_tree().current_scene
	get_tree().current_scene = null
	if is_instance_valid(scene):
		scene.queue_free()
	await get_tree().process_frame
	PBRLibrary.clear_cache()
	CharacterArt.clear_cache()
	var preload_script: Script = load("res://missions/m02/m02_resources.gd")
	preload_script.call("clear_cache")
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		# Flush freed scene resources even if an occluded/minimized window no
		# longer presents frames. Quitting must not await a compositor redraw.
		RenderingServer.force_draw(false)
	get_tree().quit(exit_code)

func start_new_game() -> void:
	if transitioning:
		return
	GameState.reset_progress()
	GameState.save_checkpoint()
	go_to_with_splash(&"village", &"wimbledon")

func continue_game() -> void:
	if GameState.load_checkpoint():
		if GameState.checkpoint == &"village":
			go_to_with_splash(&"village", &"wimbledon")
		else:
			go_to(GameState.checkpoint)
	else:
		start_new_game()

func go_to_with_splash(scene_id: StringName, splash_id: StringName) -> void:
	if transitioning or not SCENES.has(scene_id) or not SPLASH_IMAGES.has(splash_id):
		return
	transitioning = true
	_request_serial += 1
	spawn_id = &"default"
	_splash_scene = scene_id
	_splash_cinematic = StringName("splash_" + splash_id)
	get_tree().paused = false
	UI.show_hud()
	var texture: Texture2D = load(SPLASH_IMAGES[splash_id]) as Texture2D
	var caption: String = "La partenza" if splash_id == &"wimbledon" else "Milano · Piazza Leonardo"
	if scene_id == &"classroom":
		caption = "L'ultimo esame · Raduna la gang"
	elif scene_id == &"lab":
		caption = "Il robot · Laboratorio di ricerca"
	elif splash_id == &"robot_boss":
		caption = "La laurea · Insieme al robottino"
	UI.show_splash(splash_id, texture, caption, SPLASH_SECONDS)
	CinematicDirector.play(_splash_cinematic, SPLASH_SECONDS)

func _on_splash_finished(id: StringName) -> void:
	if id != _splash_cinematic or _splash_scene == &"":
		return
	var destination: StringName = _splash_scene
	_splash_scene = &""
	_splash_cinematic = &""
	UI.hide_splash()
	call_deferred("_load_scene", destination, _request_serial)

func _cancel_splash() -> void:
	# Also invalidate a load queued in the frame that a splash completed.
	_request_serial += 1
	_splash_scene = &""
	_splash_cinematic = &""
	transitioning = false
	UI.hide_splash()

func go_to(scene_id: StringName, requested_spawn: StringName = &"default") -> void:
	if transitioning or not SCENES.has(scene_id):
		return
	transitioning = true
	_request_serial += 1
	spawn_id = requested_spawn
	get_tree().paused = false
	UI.show_hud()
	call_deferred("_load_scene", scene_id, _request_serial)

func _load_scene(scene_id: StringName, serial: int) -> void:
	if serial != _request_serial:
		return
	var error: Error = get_tree().change_scene_to_file(SCENES[scene_id])
	if error != OK:
		push_error("Scene load failed: %s (%s)" % [scene_id, error])
		transitioning = false
		return
	await get_tree().process_frame
	if serial != _request_serial:
		return
	transitioning = false
	scene_loaded.emit(scene_id)

func restart_checkpoint() -> void:
	CinematicDirector.cancel()
	_cancel_splash()
	go_to(GameState.checkpoint)

func return_to_menu() -> void:
	CinematicDirector.cancel()
	_cancel_splash()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://core/bootstrap.tscn")
