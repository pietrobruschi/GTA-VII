extends SceneTree
## Logic-only regression. Run after Godot import, with an isolated user directory.

var checks: int = 0
var failures: int = 0
var _catalog_script: Script
var _session_script: Script
var _manifest: Dictionary


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _new_session(catalog: RefCounted, seed: int = 1) -> RefCounted:
	var session: RefCounted = _session_script.new()
	session.call("setup", catalog, seed)
	session.call("start_attempt")
	return session


func _run() -> void:
	_catalog_script = load("res://missions/m02/gang_catalog.gd")
	_session_script = load("res://missions/m02/gang_session.gd")
	if _catalog_script == null or _session_script == null or not _catalog_script.can_instantiate() or not _session_script.can_instantiate():
		printerr("FAIL: Catalog/session scripts did not compile")
		quit(1)
		return
	var source: FileAccess = FileAccess.open("res://data/content/m02_gang.json", FileAccess.READ)
	_manifest = JSON.parse_string(source.get_as_text())
	var catalog: RefCounted = _catalog_script.new()
	var ready: bool = catalog.call("load_catalog")
	check(ready, "All twelve actual user portraits preload and validate")
	if not ready:
		printerr(JSON.stringify(catalog.get("errors")))
		quit(1)
		return
	check(bool(catalog.get("production_ready")) and (catalog.get("textures") as Dictionary).size() == 12, "Production readiness requires all twelve textures")
	var questions: Array = catalog.get("questions")
	check(questions.size() == 3 and questions[0].id == "gabri" and questions[1].id == "mich" and questions[2].id == "sam", "Manifest controls Gabri/Mich/Sam question order")
	for question: Dictionary in questions:
		for image: Dictionary in question.images:
			var texture: Texture2D = image.texture
			check(texture != null and texture.get_width() > 0 and texture.get_height() > 0, "Actual portrait texture dimensions: " + str(image.id))
	_test_happy_path(catalog)
	_test_failures(catalog)
	_test_permutations(catalog)
	_test_invalid_manifests()
	var invalid: RefCounted = _catalog_script.new()
	var invalid_session: RefCounted = _new_session(invalid)
	check(bool(invalid_session.get("locked")) and (invalid_session.get("choices") as Array).is_empty(), "Invalid catalog cannot start a selectable attempt")
	print("M02 CATALOG/SESSION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _test_happy_path(catalog: RefCounted) -> void:
	var session: RefCounted = _new_session(catalog, 91)
	check(session.get("attempt_count") == 1 and session.get("question_index") == 0, "First attempt begins at Gabri")
	check(session.call("select_asset", "not-an-image") == &"ignored" and not session.get("locked"), "Unknown asset IDs do not consume the question")
	check(not session.call("advance"), "Cannot advance without a correct selection")
	for index: int in range(3):
		var question: Dictionary = session.call("current_question")
		check(session.call("select_asset", question.correct_id) == &"correct", "Correct underlying asset recruits at question %d" % index)
		check(bool(session.get("locked")), "Valid input locks immediately")
		check((session.get("friend_ids") as Array).size() == index + 1, "Exactly one recruit per answer")
		check(session.call("select_asset", question.correct_id) == &"ignored", "Repeated confirm cannot duplicate recruitment")
		check((session.call("recruited") as Array).size() == index + 1, "Recruitment slots match progress")
		if index < 2:
			check(session.call("advance") and not session.get("locked"), "Feedback advance opens the next question")
		else:
			check(session.call("is_complete") and not session.call("advance") and session.get("locked"), "Third recruit completes and keeps input locked")
	var recruits: Array = session.call("recruited")
	check(recruits[0].id == "gabri" and recruits[1].id == "mich" and recruits[2].id == "sam", "Recruitment presentation keeps the canonical friend order")
	for entry: Dictionary in recruits:
		check(entry.texture is Texture2D and not entry.has("path") and not entry.has("correct"), "Slot presentation has image/name without correctness/filepath")
	session = null


func _test_failures(catalog: RefCounted) -> void:
	for fail_question: int in range(3):
		for wrong_variant: int in range(3):
			var session: RefCounted = _new_session(catalog, 100 + fail_question * 10 + wrong_variant)
			for passed: int in range(fail_question):
				var previous: Dictionary = session.call("current_question")
				session.call("select_asset", previous.correct_id)
				session.call("advance")
			var question: Dictionary = session.call("current_question")
			var wrong: Array[String] = []
			for image: Dictionary in session.get("choices"):
				if str(image.id) != str(question.correct_id):
					wrong.append(str(image.id))
			check(session.call("select_asset", wrong[wrong_variant]) == &"wrong", "Each distractor fails at question %d" % fail_question)
			check(session.get("locked") and not session.call("advance"), "Failure cannot advance through feedback")
			check(session.call("select_asset", question.correct_id) == &"ignored", "Correct key after a mistake cannot bypass the failure")
			check((session.get("friend_ids") as Array).size() == fail_question, "Failure never recruits its selected distractor")
			session.call("start_attempt")
			check(session.get("attempt_count") == 2 and session.get("question_index") == 0, "Retry restarts at first friend")
			check((session.get("friend_ids") as Array).is_empty() and (session.call("recruited") as Array).is_empty(), "Retry clears counter and every recruitment slot")
			check(not session.get("locked") and not session.call("is_complete"), "Retry restores input without completion")
	var repeated: RefCounted = _new_session(catalog, 410)
	for attempt: int in range(20):
		var question: Dictionary = repeated.call("current_question")
		for image: Dictionary in repeated.get("choices"):
			if str(image.id) != str(question.correct_id):
				repeated.call("select_asset", image.id)
				break
		repeated.call("start_attempt")
	check(repeated.get("attempt_count") == 21 and not repeated.get("locked"), "Repeated failures have no retry cap or stale lock")


func _test_permutations(catalog: RefCounted) -> void:
	var positions: Array[Dictionary] = [{}, {}, {}]
	var layouts: Array[Dictionary] = [{}, {}, {}]
	for seed: int in range(96):
		var session: RefCounted = _new_session(catalog, seed)
		for index: int in range(3):
			var question: Dictionary = session.call("current_question")
			var ids: Array[String] = []
			for slot: int in range(4):
				var image: Dictionary = session.get("choices")[slot]
				ids.append(str(image.id))
				if str(image.id) == str(question.correct_id):
					positions[index][slot] = true
			layouts[index][",".join(ids)] = true
			check(ids.size() == 4 and ids[0] != ids[1] and ids[1] != ids[2] and ids[2] != ids[3], "Shuffle preserves distinct underlying assets")
			session.call("select_asset", question.correct_id)
			session.call("advance")
	for index: int in range(3):
		check(positions[index].size() == 4, "Correct image occupies all four screen positions for friend %d" % index)
		check(layouts[index].size() > 12, "Each friend receives varied independent layouts")
	var first: RefCounted = _new_session(catalog, 312)
	var second: RefCounted = _new_session(catalog, 312)
	for attempt: int in range(8):
		check(_choice_ids(first) == _choice_ids(second), "Private seeded RNG reproduces a diagnostic attempt")
		first.call("start_attempt")
		second.call("start_attempt")


func _choice_ids(session: RefCounted) -> Array[String]:
	var result: Array[String] = []
	for image: Dictionary in session.get("choices"):
		result.append(str(image.id))
	return result


func _check_invalid(data: Dictionary, description: String, expected_filename: String = "") -> void:
	var path: String = "user://m02-invalid-catalog.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var catalog: RefCounted = _catalog_script.new()
	check(not catalog.call("load_catalog", path), description)
	check(not catalog.get("production_ready") and (catalog.get("questions") as Array).is_empty() and (catalog.get("textures") as Dictionary).is_empty(), "Invalid load publishes no partial catalog")
	if not expected_filename.is_empty():
		check(expected_filename in " ".join(catalog.get("errors")), "Diagnostic reports the exact missing/damaged filename")


func _test_invalid_manifests() -> void:
	var missing: RefCounted = _catalog_script.new()
	check(not missing.call("load_catalog", "user://does-not-exist.json"), "Missing manifest is rejected")
	var file: FileAccess = FileAccess.open("user://m02-corrupt-catalog.json", FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	check(not missing.call("load_catalog", "user://m02-corrupt-catalog.json"), "Corrupt JSON is rejected")
	_check_invalid({"questions": {}}, "Non-array questions rejected")
	var data: Dictionary = _manifest.duplicate(true)
	data.questions.pop_back()
	_check_invalid(data, "Missing friend rejected")
	data = _manifest.duplicate(true)
	data.questions[0].images.pop_back()
	_check_invalid(data, "Three-card question rejected")
	data = _manifest.duplicate(true)
	data.questions[0].images[0].correct = false
	_check_invalid(data, "Question without a correct answer rejected")
	data = _manifest.duplicate(true)
	data.questions[0].images[1].correct = true
	_check_invalid(data, "Question with two correct answers rejected")
	data = _manifest.duplicate(true)
	data.questions[0].images[1].correct = "false"
	_check_invalid(data, "String correctness flag rejected")
	data = _manifest.duplicate(true)
	data.questions[1].id = "gabri"
	_check_invalid(data, "Duplicate friend IDs rejected")
	data = _manifest.duplicate(true)
	data.questions[0].images[1].id = "gabri_1"
	_check_invalid(data, "Duplicate portrait IDs rejected")
	data = _manifest.duplicate(true)
	data.questions[0].images[1].path = data.questions[0].images[0].path
	_check_invalid(data, "Reused portrait files rejected")
	data = _manifest.duplicate(true)
	data.questions[0].images[0].path = "res://assets/minigames/gang_recognition/gabri/gabri_missing.png"
	data.questions[0].images[0].original_filename = "gabri_missing.png"
	_check_invalid(data, "Missing original portrait rejected", "gabri_missing.png")
	data = _manifest.duplicate(true)
	data.questions[0].images[0].sha256 = "0".repeat(64)
	_check_invalid(data, "Wrong original source hash rejected", "gabri1_ritagliata.png")
