class_name M02Audio
extends Node
## Original local synthesis. No recordings, external services or borrowed music.

const SAMPLE_RATE: int = 22050
const DURATIONS: Dictionary = {
	"success": 0.34,
	"failure": 2.35,
	"team": 1.25,
	"passed": 2.30,
	"ambience": 6.0,
}

## An explicitly authorized local WAV/OGG may be assigned by the mission/inspector.
## Its provenance must be recorded separately; the synthesized default remains local.
@export var authorized_failure: AudioStream

var _streams: Dictionary = {}
var _effects: AudioStreamPlayer
var _ambience: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for kind: String in DURATIONS:
		_streams[kind] = _synthesize(kind)
	_effects = AudioStreamPlayer.new()
	_effects.name = "MissionEffects"
	_effects.bus = &"Master"
	_effects.volume_db = -7.0
	_effects.max_polyphony = 1
	add_child(_effects)
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "ClassroomAmbience"
	_ambience.bus = &"Master"
	_ambience.volume_db = -24.0
	_ambience.max_polyphony = 1
	_ambience.stream = _streams.ambience
	add_child(_ambience)


func play_success() -> void:
	_play("success")


func play_failure() -> void:
	if is_instance_valid(_effects) and authorized_failure != null:
		_effects.stop()
		_effects.stream = authorized_failure
		_effects.play()
	else:
		_play("failure")


func play_team() -> void:
	_play("team")


func play_passed() -> void:
	_play("passed")


func start_ambience() -> void:
	if is_instance_valid(_ambience) and not _ambience.playing:
		_ambience.stream = _streams.get("ambience")
		_ambience.play()


func stop_ambience() -> void:
	if is_instance_valid(_ambience):
		_ambience.stop()


func stop_all() -> void:
	if is_instance_valid(_effects):
		_effects.stop()
		_effects.stream = null
	if is_instance_valid(_ambience):
		_ambience.stop()
		_ambience.stream = null


func _play(kind: String) -> void:
	if not is_instance_valid(_effects) or not _streams.has(kind):
		return
	# One local effects voice bounds even accidental repeated API calls. Mission
	# state/input locks determine which cue is allowed; audio never changes state.
	_effects.stop()
	_effects.stream = _streams[kind]
	_effects.play()


func _exit_tree() -> void:
	stop_all()
	_streams.clear()
	authorized_failure = null


static func _synthesize(kind: String) -> AudioStreamWAV:
	var duration: float = float(DURATIONS[kind])
	var count: int = roundi(duration * SAMPLE_RATE)
	var values := PackedFloat32Array()
	values.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 88271 + ["success", "failure", "team", "passed", "ambience"].find(kind) * 101
	var filtered_noise: float = 0.0
	var previous_noise: float = 0.0
	for index: int in range(count):
		var time: float = float(index) / SAMPLE_RATE
		var noise: float = rng.randf_range(-1.0, 1.0)
		filtered_noise = lerpf(filtered_noise, noise, 0.14)
		var value: float = 0.0
		match kind:
			"success":
				value = _pluck(time, 0.00, 523.251, 14.0) * 0.45
				value += _pluck(time, 0.045, 659.255, 14.0) * 0.40
				value += _pluck(time, 0.095, 783.991, 13.0) * 0.37
			"failure":
				# Low cinematic transient, a falling tonal body and room echoes.
				value = sin(TAU * 49.0 * time) * exp(-time * 13.0) * 0.90
				value += filtered_noise * exp(-time * 35.0) * 0.65
				var fall: float = time - 0.08
				if fall >= 0.0 and fall < 1.65:
					var phase: float = TAU * (170.0 * fall + (42.0 - 170.0) * fall * fall / 3.30)
					value += sin(phase) * exp(-fall * 1.75) * minf(fall / 0.025, 1.0) * 0.45
				value += sin(TAU * 31.0 * time) * exp(-time * 3.5) * 0.14
			"team":
				var notes: Array[float] = [392.0, 493.883, 587.330, 783.991]
				for note: int in range(notes.size()):
					value += _pluck(time, float(note) * 0.17, notes[note], 5.2) * 0.42
			"passed":
				# Original six-note phrase, then a soft consonant chord. This is
				# newly synthesized material, not a reconstruction of a game jingle.
				var notes: Array[float] = [329.628, 493.883, 440.0, 659.255, 587.330, 783.991]
				var starts: Array[float] = [0.0, 0.18, 0.35, 0.64, 0.85, 1.08]
				for note: int in range(notes.size()):
					value += _pluck(time, starts[note], notes[note], 4.1) * 0.34
				for pitch: float in [392.0, 523.251, 659.255]:
					value += _pluck(time, 1.32, pitch, 3.3) * 0.24
			"ambience":
				# Quiet ventilation, dry paper rustles and three little pen taps.
				# No speech, sampled classroom material or identifiable voices.
				value = filtered_noise * 0.035
				for start: float in [1.10, 4.15]:
					var rustle: float = time - start
					if rustle >= 0.0 and rustle < 0.30:
						value += (noise - previous_noise) * sin(PI * rustle / 0.30) * 0.065
				for start: float in [2.40, 2.62, 4.82]:
					value += _pluck(time, start, 1680.0, 105.0) * 0.12
		previous_noise = noise
		var attack: float = 0.035 if kind == "ambience" else 0.006
		var release: float = 0.080 if kind == "ambience" else 0.10
		var envelope: float = minf(time / attack, 1.0) * minf((duration - time) / release, 1.0)
		values[index] = value * maxf(envelope, 0.0)
	if kind in ["failure", "passed"]:
		var dry: PackedFloat32Array = values.duplicate()
		var delays: Array[float] = [0.076, 0.141, 0.233, 0.365]
		var gains: Array[float] = [0.28, 0.19, 0.12, 0.07]
		for echo: int in range(delays.size()):
			var offset: int = roundi(delays[echo] * SAMPLE_RATE)
			for index: int in range(offset, count):
				var end_fade: float = clampf((duration - float(index) / SAMPLE_RATE) / 0.10, 0.0, 1.0)
				values[index] += dry[index - offset] * gains[echo] * end_fade
	var peak: float = 0.0
	for value: float in values:
		peak = maxf(peak, absf(value))
	var limit: float = 0.18 if kind == "ambience" else 0.74
	var gain: float = minf(1.0, limit / maxf(peak, 0.00001))
	var data := PackedByteArray()
	data.resize(count * 2)
	for index: int in range(count):
		data.encode_s16(index * 2, roundi(clampf(values[index] * gain, -0.999, 0.999) * 32767.0))
	data.encode_s16(0, 0)
	data.encode_s16((count - 1) * 2, 0)
	var result := AudioStreamWAV.new()
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.mix_rate = SAMPLE_RATE
	result.stereo = false
	result.data = data
	if kind == "ambience":
		result.loop_mode = AudioStreamWAV.LOOP_FORWARD
		result.loop_begin = 0
		result.loop_end = count
	return result


static func _pluck(time: float, start: float, frequency: float, decay: float) -> float:
	var elapsed: float = time - start
	if elapsed < 0.0:
		return 0.0
	var attack: float = minf(elapsed / 0.004, 1.0)
	var phase: float = TAU * frequency * elapsed
	return (sin(phase) + sin(phase * 2.0) * 0.15) * exp(-elapsed * decay) * attack
