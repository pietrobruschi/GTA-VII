extends Node

signal started(id: StringName)
signal finished(id: StringName)

const SKIP_HOLD_SECONDS: float = 0.7
var _active_id: StringName = &""
var _remaining: float = 0.0
var _skip_hold: float = 0.0
var _playing: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE

func play(id: StringName, duration: float) -> void:
	if _playing:
		skip()
	_active_id = id
	_remaining = maxf(duration, 0.01)
	_skip_hold = 0.0
	_playing = true
	started.emit(id)

func _process(delta: float) -> void:
	if not _playing:
		return
	_remaining -= delta
	if Input.is_action_pressed("skip_cinematic"):
		_skip_hold += delta
	else:
		_skip_hold = 0.0
	if _remaining <= 0.0 or _skip_hold >= SKIP_HOLD_SECONDS:
		_finish()

func skip() -> void:
	_finish()

func is_playing() -> bool:
	return _playing

func cancel() -> void:
	# Router teardown must not execute a departing mission's completion callback.
	_playing = false
	_active_id = &""
	_skip_hold = 0.0
	_remaining = 0.0

func _finish() -> void:
	if not _playing:
		return
	var completed_id: StringName = _active_id
	_playing = false
	_active_id = &""
	_skip_hold = 0.0
	_remaining = 0.0
	finished.emit(completed_id)
