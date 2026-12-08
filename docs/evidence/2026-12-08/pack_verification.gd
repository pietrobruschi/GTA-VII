extends SceneTree
var failures: int = 0
var checks: int = 0
func _initialize() -> void:
	call_deferred("_run")
func step(count: int) -> void:
	for i: int in range(count):
		await physics_frame
func check(condition: bool, label: String) -> void:
	checks += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + label)
func _run() -> void:
	var router: Node = root.get_node("SceneRouter")
	var ui: Node = root.get_node("UI")
	var cinema: Node = root.get_node("CinematicDirector")
	router.call("return_to_menu")
	await step(10)
	for path: String in ["res://assets/splashes/wimbledon.png", "res://assets/splashes/villa.png"]:
		var texture: Texture2D = load(path) as Texture2D
		check(texture != null and texture.get_width() > 1000, "Packed illustration loads: " + path)
	router.call("start_new_game")
	await step(5)
	check(ui.call("is_splash_visible"), "PCK displays Wimbledon before village")
	cinema.call("skip")
	await step(25)
	var mission: Node3D = current_scene as Node3D
	check(mission != null and mission.scene_file_path == "res://missions/m01/mission_01.tscn", "PCK loads playable village")
	if mission == null or mission.get("player") == null:
		router.call("quit_game", 1)
		return
	check((mission.get("world") as Node3D).has_node("ChurchLandmark"), "Packed village contains church")
	mission.call("_begin_greeting", mission.get("player"))
	cinema.call("skip")
	mission.call("recover_vehicle")
	mission.call("_begin_entering", mission.get("player"))
	cinema.call("skip")
	check(mission.get("state") == 3 and mission.get("_driver").get_meta("pulled_and_shoved", false), "Packed theft completes with knocked-down driver")
	mission.call("_enter_road")
	await step(5)
	var events: Node = mission.get("road_events")
	check(events != null and (events.get("obstacles") as Array).size() == 4, "PCK includes exam JSON and road encounter script")
	check((events.get("pedestrians") as Array).size() == 4 and (events.get("balls") as Array).size() == 6, "Packed crossing people and sports balls instantiate")
	router.call("go_to_with_splash", &"piazza", &"villa")
	await step(5)
	check(ui.call("is_splash_visible") and ui.get("_splash").get("splash_id") == &"villa", "PCK displays villa transition")
	cinema.call("skip")
	await step(25)
	check(current_scene != null and current_scene.scene_file_path == "res://core/piazza_arrival.tscn", "PCK reaches Piazza")
	var meow: AudioStreamPlayer = ui.get("_meow") as AudioStreamPlayer
	meow.stop()
	meow.stream = null
	print("PACK REVISION RESULT: %d checks, %d failures" % [checks, failures])
	router.call("quit_game", 0 if failures == 0 else 1)
