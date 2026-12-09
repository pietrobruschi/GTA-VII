class_name ProtagonistVoice
extends AudioStreamPlayer
## User-supplied character recordings. One active voice, bounded FIFO event queue.
## Audio never changes mission state. The persistent UI owns routing/chatter gates.

signal cue_requested(cue: StringName)
signal cue_started(cue: StringName)

const MAX_QUEUED_EVENTS: int = 32
const MAX_HISTORY: int = 64
const CUE_PATHS: Dictionary = {
	&"miao": "res://audio/voice/miao.wav",
	&"multi_miao": "res://audio/voice/multi_miao.wav",
	&"yuppi": "res://audio/voice/yuppi.wav",
}

var last_cue: StringName = &""
var played_counts: Dictionary = {&"miao": 0, &"multi_miao": 0, &"yuppi": 0}
var requested_counts: Dictionary = {&"miao": 0, &"multi_miao": 0, &"yuppi": 0}
var cue_history: Array[StringName] = []
var chatter_enabled: bool = false
var chatter_remaining: float = 7.0
var queued_count: int:
	get:
		return _queue.size()

var _streams: Dictionary = {}
var _queue: Array[StringName] = []
var _idle_voice: bool = false
var _celebration_index: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# The UI parent always processes menus; its voice must still pause normally.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	bus = &"Master"
	volume_db = -3.0
	max_polyphony = 1
	_rng.seed = 923411
	for cue: StringName in CUE_PATHS:
		_streams[cue] = load(CUE_PATHS[cue]) as AudioStream
	finished.connect(_on_voice_finished)
	_reset_chatter_timer()


func say(cue: StringName, priority: int = 1) -> bool:
	if not _streams.has(cue) or _streams[cue] == null:
		return false
	if priority <= 0:
		# Idle requests never queue, interrupt explicit events or run in a menu.
		if not chatter_enabled or playing or not _queue.is_empty() or get_tree().paused:
			return false
		_start(cue, true)
		return true
	if _queue.size() >= MAX_QUEUED_EVENTS:
		push_warning("Coda voce personaggio piena; evento ignorato.")
		return false
	requested_counts[cue] = int(requested_counts[cue]) + 1
	cue_requested.emit(cue)
	# Explicit events can replace incidental idle chatter, never another event.
	if _idle_voice:
		stop()
		_idle_voice = false
	_queue.append(cue)
	_drain_queue()
	return true


func celebrate() -> void:
	var cue: StringName = &"miao" if _celebration_index % 2 == 0 else &"yuppi"
	_celebration_index += 1
	say(cue)


func set_chatter_enabled(enabled: bool) -> void:
	if chatter_enabled == enabled:
		return
	chatter_enabled = enabled
	_reset_chatter_timer()
	if not enabled and _idle_voice:
		stop()
		stream = null
		_idle_voice = false


func stop_all() -> void:
	chatter_enabled = false
	_queue.clear()
	_idle_voice = false
	stop()
	stream = null
	_reset_chatter_timer()


func _process(delta: float) -> void:
	_drain_queue()
	if not chatter_enabled or playing or not _queue.is_empty():
		return
	chatter_remaining -= delta
	if chatter_remaining <= 0.0:
		_start(&"miao", true)


func _drain_queue() -> void:
	if not is_inside_tree() or get_tree().paused or playing or _queue.is_empty():
		return
	_start(_queue.pop_front(), false)


func _start(cue: StringName, idle: bool) -> void:
	stream = _streams[cue]
	_idle_voice = idle
	last_cue = cue
	played_counts[cue] = int(played_counts[cue]) + 1
	cue_history.append(cue)
	if cue_history.size() > MAX_HISTORY:
		cue_history.pop_front()
	_reset_chatter_timer()
	play()
	cue_started.emit(cue)


func _on_voice_finished() -> void:
	_idle_voice = false
	stream = null
	_drain_queue()


func _reset_chatter_timer() -> void:
	chatter_remaining = _rng.randf_range(7.0, 11.0)


func _exit_tree() -> void:
	stop_all()
	_streams.clear()
