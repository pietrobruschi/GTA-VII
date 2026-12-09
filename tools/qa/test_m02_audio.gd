extends SceneTree

var checks: int = 0
var failures: int = 0
var measurements: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + message)
	if not condition:
		failures += 1

func wait_real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout

func _run() -> void:
	var script: Script = load("res://audio/m02/m02_audio.gd")
	if script == null or not script.can_instantiate():
		printerr("FAIL: Audio script did not compile")
		quit(1)
		return
	var master_db: float = AudioServer.get_bus_volume_db(0)
	var started: int = Time.get_ticks_usec()
	var audio: Node = script.new()
	root.add_child(audio)
	measurements["synthesis_milliseconds"] = float(Time.get_ticks_usec() - started) / 1000.0
	await process_frame
	var streams: Dictionary = audio.get("_streams")
	check(streams.size() == 5, "Five original streams generated")
	var reports: Dictionary = {}
	for kind: String in ["success", "failure", "team", "passed", "ambience"]:
		var stream: AudioStreamWAV = streams[kind] as AudioStreamWAV
		check(stream != null and stream.format == AudioStreamWAV.FORMAT_16_BITS and stream.mix_rate == 22050 and not stream.stereo, kind + " PCM16 mono / 22050 Hz")
		var data: PackedByteArray = stream.data
		var count: int = data.size() / 2
		var duration: float = float(count) / stream.mix_rate
		var bounds: Vector2 = {"success": Vector2(0.20, 0.50), "failure": Vector2(2.0, 3.0), "team": Vector2(0.9, 1.5), "passed": Vector2(1.7, 2.6), "ambience": Vector2(5.0, 8.0)}[kind]
		check(data.size() > 0 and data.size() % 2 == 0 and duration >= bounds.x and duration <= bounds.y, kind + " nonempty duration within the cue brief")
		var peak: float = 0.0
		var energy: float = 0.0
		var dc: float = 0.0
		var clipped: int = 0
		for index: int in range(count):
			var sample: int = data.decode_s16(index * 2)
			var value: float = float(sample) / 32767.0
			peak = maxf(peak, absf(value))
			energy += value * value
			dc += value
			if abs(sample) >= 32767:
				clipped += 1
		var rms: float = sqrt(energy / count)
		check(peak <= (0.181 if kind == "ambience" else 0.741) and clipped == 0, kind + " bounded unclipped peak")
		check(rms > 0.002 and rms < 0.5 and absf(dc / count) < 0.005, kind + " signal energy / DC offset")
		check(data.decode_s16(0) == 0 and data.decode_s16(data.size() - 2) == 0, kind + " zero-valued faded boundaries")
		if kind == "ambience":
			check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_begin == 0 and stream.loop_end == count, "Ambience has a full bounded seamless loop")
		else:
			check(stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, kind + " is a one-shot cue")
		var hashing := HashingContext.new()
		hashing.start(HashingContext.HASH_SHA256)
		hashing.update(data)
		reports[kind] = {"seconds": duration, "samples": count, "bytes": data.size(), "peak": peak, "rms": rms, "mean_dc": dc / count, "clipped_samples": clipped, "pcm_sha256": hashing.finish().hex_encode(), "loop": kind == "ambience"}
	measurements["streams"] = reports
	var effects: AudioStreamPlayer = audio.get("_effects") as AudioStreamPlayer
	var ambience: AudioStreamPlayer = audio.get("_ambience") as AudioStreamPlayer
	check(effects.bus == &"Master" and ambience.bus == &"Master", "Existing master volume controls both players")
	check(effects.max_polyphony == 1 and ambience.max_polyphony == 1 and audio.get_child_count() == 2, "Playback voice count stays bounded")
	for kind: String in ["success", "failure", "team", "passed"]:
		audio.call("play_" + kind)
		await wait_real(0.03)
		check(effects.playing and effects.stream == streams[kind], kind + " public method starts its expected cue")
	audio.call("start_ambience")
	await wait_real(0.08)
	check(ambience.playing and ambience.stream == streams.ambience, "Ambience starts")
	var identity: int = ambience.get_instance_id()
	audio.call("start_ambience")
	check(ambience.get_instance_id() == identity and audio.get_child_count() == 2, "Repeated ambience start reuses its player")
	var before_pause: float = ambience.get_playback_position()
	paused = true
	await wait_real(0.14)
	var during_pause: float = ambience.get_playback_position()
	check(not audio.can_process() and ambience.stream_paused, "Scene pause automatically pauses mission audio")
	check(absf(during_pause - before_pause) < 0.045, "Paused ambience playback clock stays frozen")
	paused = false
	await wait_real(0.10)
	check(not ambience.stream_paused and ambience.get_playback_position() > during_pause + 0.025, "Resume continues ambience playback")
	audio.call("stop_ambience")
	check(not ambience.playing, "stop_ambience halts its loop")
	audio.set("authorized_failure", streams.success)
	audio.call("play_failure")
	await wait_real(0.02)
	check(effects.stream == streams.success, "Explicit authorized override is supported without filesystem searching")
	audio.set("authorized_failure", null)
	audio.call("stop_all")
	check(not effects.playing and not ambience.playing and effects.stream == null and ambience.stream == null, "stop_all stops and releases live stream references")
	audio.call("start_ambience")
	audio.call("play_failure")
	await wait_real(0.02)
	check(ambience.playing and effects.playing, "Playback can restart after stop_all")
	check(is_equal_approx(master_db, AudioServer.get_bus_volume_db(0)), "No master bus mutation")
	audio.queue_free()
	await process_frame
	await process_frame
	await wait_real(0.10)
	check(not is_instance_valid(audio) and not is_instance_valid(effects) and not is_instance_valid(ambience), "Tree teardown frees audio node and both players")
	var output: FileAccess = FileAccess.open("/tmp/gta_m02_audio_measurements.json", FileAccess.WRITE)
	measurements["checks"] = checks
	measurements["failures"] = failures
	measurements["engine"] = Engine.get_version_info().string
	output.store_string(JSON.stringify(measurements, "  "))
	print("M02 AUDIO RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
