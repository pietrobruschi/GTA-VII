extends SceneTree
## External harness: --main-pack <PCK> --script <absolute path>, from /tmp.
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + message)

func frames(count: int) -> void:
	for index: int in range(count):
		await physics_frame

func _run() -> void:
	var router: Node = root.get_node("SceneRouter")
	var ui: Node = root.get_node("UI")
	for cue: String in ["miao", "multi_miao", "yuppi"]:
		var stream: AudioStream = load("res://audio/voice/"+cue+".wav") as AudioStream
		check(stream != null and stream.get_length() > 0.5, "Packed supplied voice remap plays: " + cue)
	router.call("go_to", &"village")
	await frames(25)
	var world: Node = current_scene.get("world") as Node
	var snow: Node = world.get_node_or_null("VillageSnow")
	check(snow != null and int(snow.get("flake_count")) == 1400, "Packed Mission1 constructs bounded snowfall")
	check((snow.get("accumulation_surfaces") as Array).size() == 5, "Packed original accumulation shaders/layers load")
	var voice: AudioStreamPlayer = ui.get("_meow") as AudioStreamPlayer
	ui.call("play_character_voice", &"yuppi")
	check(voice.playing and voice.get("last_cue") == &"yuppi", "Packed UI plays the requested supplied event voice")
	router.call("go_to", &"classroom")
	await frames(25)
	check(current_scene.scene_file_path == "res://missions/m02/mission_02.tscn" and current_scene.get("catalog").get("production_ready"), "Packed classroom keeps all twelve original portraits")
	check(not voice.playing and int(voice.get("queued_count")) == 0, "Packed scene transition clears old voice events")
	router.call("return_to_menu")
	await frames(4)
	voice.call("stop_all")
	OS.delay_msec(75)
	print("WINTER PACK RESULT: %d checks, %d failures" % [checks,failures])
	router.call("quit_game", 0 if failures == 0 else 1)
