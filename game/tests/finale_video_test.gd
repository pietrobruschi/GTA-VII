extends SceneTree
## User cancellation, pause and held-input behavior for the actual supplied film.
var checks: int = 0
var failures: int = 0
var finishes: int = 0
var menus: int = 0

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for i: int in range(n):
		await physics_frame

func check(ok: bool, words: String) -> void:
	checks += 1
	failures += 0 if ok else 1
	print(("PASS: " if ok else "FAIL: ") + words)

func run() -> void:
	var panel: Control = load("res://ui/m04/ending_panel.gd").new()
	root.add_child(panel)
	panel.connect("ending_finished",func() -> void: finishes += 1)
	panel.connect("menu_requested",func() -> void: menus += 1)
	var path: String = JSON.parse_string(FileAccess.get_file_as_string("res://data/content/m04_finale.json")).video_path
	panel.call("show_ending",path)
	await frames(25)
	check(panel.get("mode") == &"drumroll" and (panel.get("_drumroll") as AudioStreamPlayer).playing, "Actual supplied film starts with the original drumroll")
	panel.call("_skip_requested")
	panel.call("_skip_requested")
	check(finishes == 1 and panel.get("mode") == &"finished", "Skipping the drumroll finishes exactly once")
	panel.call("show_ending",path)
	await frames(145)
	var player: VideoStreamPlayer = panel.get("video_player")
	check(panel.get("mode") == &"video" and player.is_playing(), "Reopening starts the supplied video after the drumroll")
	paused = true
	var position: float = player.stream_position
	await frames(20)
	check(is_equal_approx(position,player.stream_position), "Pause holds the actual video stream position")
	panel.call("cancel")
	paused = false
	await frames(145)
	check(finishes == 1 and panel.get("mode") == &"closed" and player.stream == null, "Cancellation during playback has no delayed completion")
	Input.action_press("interact")
	panel.call("show_ending",path)
	await frames(145)
	panel.call("_skip_requested")
	check(finishes == 1 and panel.get("mode") == &"video", "An opening held confirmation cannot skip the film")
	Input.action_release("interact")
	await frames(20)
	Input.action_press("skip_cinematic")
	await frames(52)
	Input.action_release("skip_cinematic")
	await frames(20)
	check(finishes == 2 and panel.get("mode") == &"finished", "Holding Space skips the actual video exactly once")
	panel.call("show_ending",path)
	await frames(10)
	panel.call("cancel")
	await frames(145)
	check(finishes == 2 and not (panel.get("_drumroll") as AudioStreamPlayer).playing and player.stream == null, "Cancellation during drumroll never starts the film")
	panel.call("show_congratulations","La pergamena è tua!")
	await frames(25)
	(panel.get("menu_button") as Button).emit_signal("pressed")
	(panel.get("menu_button") as Button).emit_signal("pressed")
	check(menus == 1, "Congratulations menu action is guarded against repeated activation")
	panel.call("cancel")
	panel.queue_free()
	await frames(5)
	OS.delay_msec(100)
	print("FINALE VIDEO RESULT: %d checks, %d failures" % [checks,failures])
	root.get_node("SceneRouter").call("quit_game",0 if failures == 0 else 1)
