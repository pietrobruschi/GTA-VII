extends SceneTree
## Focused real-engine PCM, queue, idle, event preemption and pause checks.

var checks: int = 0
var failures: int = 0
var voice: AudioStreamPlayer

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
	print(("PASS: " if condition else "FAIL: ") + description)

func frames(count: int) -> void:
	for index: int in range(count):
		await process_frame

func _run() -> void:
	voice = load("res://audio/voice/protagonist_voice.gd").new() as AudioStreamPlayer
	root.add_child(voice)
	await frames(3)
	check(voice != null and voice.process_mode == Node.PROCESS_MODE_PAUSABLE, "AudioStreamPlayer compatibility and explicit pausable mode")
	check(voice.max_polyphony == 1, "One active character voice")
	for cue: StringName in [&"miao", &"multi_miao", &"yuppi"]:
		var stream: AudioStreamWAV = load("res://audio/voice/%s.wav" % str(cue)) as AudioStreamWAV
		check(stream != null and stream.get_length() > 0.5, "Supplied %s imports and has sound duration" % str(cue))
		# The source is verified PCM16 by prepare_character_voice.py. Godot's
		# normal WAV importer may compress its internal sample representation.
		check(stream.mix_rate == 44100 and not stream.stereo, "Supplied %s imports as native mono44.1k audio" % str(cue))
	check(not voice.call("say", &"unrecognized"), "Unknown cues are rejected without playback")
	check(voice.call("say", &"miao") and voice.get("last_cue") == &"miao", "Explicit miao starts immediately")
	check(int(voice.get("requested_counts")[&"miao"]) == 1 and int(voice.get("played_counts")[&"miao"]) == 1, "Accepted and started event diagnostics agree")
	for index: int in range(14):
		voice.call("say", &"multi_miao" if index % 2 == 0 else &"yuppi")
	check(int(voice.get("queued_count")) == 14, "All fourteen normal road events fit the bounded queue")
	check((voice.get("cue_history") as Array).size() == 1, "Queued explicit events do not overlap or truncate the active event")
	check(int(voice.get("requested_counts")[&"multi_miao"]) == 7 and int(voice.get("requested_counts")[&"yuppi"]) == 7, "Every accepted event is observable before real-clock playback")
	voice.call("stop_all")
	check(int(voice.get("queued_count")) == 0 and not voice.playing and voice.stream == null, "Scene cancellation stops playback and clears pending events")
	check(not bool(voice.get("chatter_enabled")), "Scene cancellation disables incidental chatter")
	voice.call("set_chatter_enabled", true)
	check(float(voice.get("chatter_remaining")) >= 7.0 and float(voice.get("chatter_remaining")) <= 11.0, "Idle interval stays between seven and eleven unpaused seconds")
	voice.set("chatter_remaining", 0.001)
	await frames(4)
	check(voice.playing and voice.get("last_cue") == &"miao", "Enabled idle timer plays the actual supplied miao")
	var history_size: int = (voice.get("cue_history") as Array).size()
	voice.call("say", &"yuppi")
	check(voice.get("last_cue") == &"yuppi" and int(voice.get("queued_count")) == 0 and (voice.get("cue_history") as Array).size() == history_size + 1, "Explicit event preempts incidental miao immediately")
	paused = true
	await frames(3)
	var paused_position: float = voice.get_playback_position()
	var paused_timer: float = float(voice.get("chatter_remaining"))
	OS.delay_msec(100)
	await frames(3)
	check(absf(voice.get_playback_position() - paused_position) < 0.05, "Real audio cursor stays frozen while game is paused")
	check(float(voice.get("chatter_remaining")) == paused_timer, "Idle timer stays frozen while game is paused")
	voice.call("say", &"multi_miao")
	check(voice.get("last_cue") == &"yuppi" and int(voice.get("queued_count")) == 1, "An event received during pause waits without playing")
	paused = false
	voice.pitch_scale = 8.0 # Only this test accelerates playback, never game assets.
	voice.call("set_chatter_enabled", false)
	voice.call("say", &"miao")
	voice.call("say", &"multi_miao")
	var deadline: int = Time.get_ticks_msec() + 5000
	while (voice.playing or int(voice.get("queued_count")) > 0) and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not voice.playing and int(voice.get("queued_count")) == 0, "Real mixer completes queued playback without a stale voice")
	var history: Array = voice.get("cue_history")
	check(history.slice(history.size() - 4) == [&"yuppi", &"multi_miao", &"miao", &"multi_miao"], "All explicit cues preserve their exact FIFO playback order")
	voice.call("stop_all")
	voice.call("celebrate")
	check(voice.get("last_cue") == &"miao", "First road celebration uses miao")
	voice.call("stop_all")
	voice.call("celebrate")
	check(voice.get("last_cue") == &"yuppi", "Next road celebration alternates to yuppi")
	voice.call("stop_all")
	voice.queue_free()
	await frames(4)
	OS.delay_msec(75)
	print("CHARACTER VOICE RESULT: %d checks, %d failures" % [checks, failures])
	root.get_node("SceneRouter").call("quit_game", 0 if failures == 0 else 1)
