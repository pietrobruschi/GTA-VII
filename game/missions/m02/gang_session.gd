class_name GangSession
extends RefCounted
## Attempt state only. Presentation owns the feedback delay and failure restart.

var choices: Array[Dictionary] = []
var friend_ids: Array[String] = []
var question_index: int = 0
var attempt_count: int = 0
var locked: bool = true

var _questions: Array[Dictionary] = []
var _layouts: Array[Array] = []
var _rng := RandomNumberGenerator.new()
var _last_was_correct: bool = false


func setup(catalog: RefCounted, seed: int = -1) -> void:
	_questions.clear()
	_layouts.clear()
	choices.clear()
	friend_ids.clear()
	question_index = 0
	attempt_count = 0
	locked = true
	_last_was_correct = false
	if seed < 0:
		_rng.randomize()
	else:
		_rng.seed = seed
	if catalog == null or not bool(catalog.get("production_ready")):
		return
	var source: Variant = catalog.get("questions")
	if source is Array:
		for question: Dictionary in source:
			_questions.append(question.duplicate(true))


func start_attempt() -> void:
	question_index = 0
	friend_ids.clear()
	choices.clear()
	_layouts.clear()
	_last_was_correct = false
	locked = true
	if _questions.is_empty():
		return
	attempt_count += 1
	# Each question receives its own Fisher-Yates draw on every attempt. Layouts
	# are never derived from the previous question or from a correctness position.
	for question: Dictionary in _questions:
		_layouts.append(_shuffle(question.images))
	choices.assign(_layouts[0])
	locked = false


func current_question() -> Dictionary:
	if question_index < 0 or question_index >= _questions.size():
		return {}
	return _questions[question_index]


func select_asset(id: String) -> StringName:
	if locked or choices.is_empty():
		return &"ignored"
	var valid_id: bool = false
	for choice: Dictionary in choices:
		if str(choice.id) == id:
			valid_id = true
			break
	if not valid_id:
		return &"ignored"
	locked = true
	var question: Dictionary = current_question()
	_last_was_correct = id == str(question.get("correct_id", ""))
	if not _last_was_correct:
		return &"wrong"
	var friend_id: String = str(question.id)
	if not friend_ids.has(friend_id):
		friend_ids.append(friend_id)
	return &"correct"


func advance() -> bool:
	if not locked or not _last_was_correct or is_complete():
		return false
	question_index += 1
	if question_index >= _questions.size():
		return false
	choices.assign(_layouts[question_index])
	_last_was_correct = false
	locked = false
	return true


func is_complete() -> bool:
	return not _questions.is_empty() and friend_ids.size() == _questions.size()


func recruited() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for question: Dictionary in _questions:
		if not friend_ids.has(str(question.id)):
			continue
		for image: Dictionary in question.images:
			if str(image.id) == str(question.correct_id):
				result.append({"id": str(question.id), "display_name": str(question.display_name), "texture": image.texture})
				break
	return result


func _shuffle(source: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for image: Dictionary in source:
		result.append(image.duplicate())
	for index: int in range(result.size() - 1, 0, -1):
		var other: int = _rng.randi_range(0, index)
		var swap: Dictionary = result[index]
		result[index] = result[other]
		result[other] = swap
	return result
