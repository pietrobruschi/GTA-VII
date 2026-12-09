extends SceneTree
## CPU/headless contract and composition checks; no invented graphical results.

var checks: int = 0
var failures: int = 0
var meows: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	checks += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + description)

func _frames(count: int) -> void:
	for index: int in range(count):
		await physics_frame

func _run() -> void:
	var script: Script = load("res://cinematics/m02/exam_stage.gd")
	if script == null or not script.can_instantiate():
		push_error("ExamStage failed to compile")
		quit(1)
		return
	var stage: Node3D = script.new()
	root.add_child(stage)
	await _frames(3)
	stage.connect("meow_requested", func() -> void: meows += 1)
	check(stage.call("get_overview_camera") == root.get_camera_3d(), "Classroom opens on the fixed overview")
	check(stage.get("exam_phase") == &"overview", "Overview does not start the exam")
	var batch_count: int = int(stage.get_meta("static_batch_count"))
	var source_count: int = int(stage.get_meta("source_static_meshes"))
	check(batch_count < source_count / 5 and batch_count < 80, "Static desks/props reduce over fivefold into bounded material batches")
	check(stage.find_children("WindowFill*", "OmniLight3D", true, false).size() == 2, "Two inexpensive unshadowed daylight fills")
	var ids: Array[String] = ["gabri", "mich", "sam"]
	stage.call("start_exam", ids, {})
	var camera: Camera3D = stage.get("exam_camera") as Camera3D
	check(camera == root.get_camera_3d(), "Exam activates the seated first-person camera")
	check(stage.get("recruited_friend_id") == "gabri", "The neighbour is a recruited friend")
	check(stage.get("written_characters") == 0, "Own paper starts mostly empty")
	var max_head_displacement: float = 0.0
	for index: int in range(131):
		var time: float = float(index) * 0.1
		stage.call("seek_exam", time)
		max_head_displacement = maxf(max_head_displacement, camera.position.distance_to(Vector3(0, 1.3, 1.95)))
	check(max_head_displacement < 0.10, "Every shot stays at seated eye level with only a small head lean")
	stage.call("seek_exam", 4.3)
	check(stage.get("exam_phase") == &"struggle" and not camera.is_position_behind(Vector3(0, 0.827, 1.04)), "Struggle shot faces the empty exam sheet")
	check(root.get_visible_rect().has_point(camera.unproject_position(Vector3(0, 0.827, 1.04))), "Own answer sheet projects inside the first-person frame")
	stage.call("seek_exam", 7.8)
	check(stage.get("exam_phase") == &"friend" and not camera.is_position_behind(Vector3(-1.6, 0.827, 1.04)), "Head turn faces the recruited neighbour's completed sheet")
	check(root.get_visible_rect().has_point(camera.unproject_position(Vector3(-1.6, 0.827, 1.04))), "Neighbour's completed sheet projects inside the turned-head frame")
	stage.call("seek_exam", 10.1)
	var early_count: int = stage.get("written_characters")
	stage.call("seek_exam", 11.6)
	check(stage.get("written_characters") > early_count and early_count > 0, "Writing progressively fills the own answer sheet")
	var hand: Node3D = stage.find_child("AnimatedWritingHand", true, false) as Node3D
	var first_position: Vector3 = hand.position
	stage.call("seek_exam", 11.7)
	check(hand.position.distance_to(first_position) > 0.001, "Writing hand and attached pen move through the copy phase")
	stage.call("finish_exam")
	var completed: int = stage.get("written_characters")
	var first_meows: int = meows
	stage.call("finish_exam")
	check(stage.get("exam_phase") == &"finished" and completed > 150, "Skip/finalization applies the fully written final paper")
	check(meows == first_meows, "Repeated exam finalization cannot duplicate the satisfied meow")
	stage.call("reset_to_overview")
	check(stage.get("written_characters") == 0 and stage.call("get_overview_camera") == root.get_camera_3d(), "Reset restores overview and empty paper")
	stage.call("start_exam", ids, {})
	stage.call("seek_exam", 3.8)
	var before: float = stage.get("exam_elapsed")
	paused = true
	await _frames(10)
	check(is_equal_approx(stage.get("exam_elapsed"), before), "Pause freezes cinematic motion")
	paused = false
	await _frames(20)
	check(stage.get("exam_elapsed") > before, "Unpausing resumes the exam")
	var cues_before: int = meows
	stage.call("start_exam", ids, {})
	await _frames(795)
	check(is_equal_approx(stage.get("exam_elapsed"), 13.0), "Natural stage motion clamps at the thirteen-second contract")
	check(meows - cues_before == 2, "Natural exam requests exactly the confused and satisfied meows")
	stage.call("finish_exam")
	check(meows - cues_before == 2, "Natural completion does not duplicate its already-played end cue")
	print("EXAM STAGE EVIDENCE: max seated-eye displacement=%.4fm; source static meshes=%d; static batches=%d; mesh nodes=%d" % [max_head_displacement, source_count, batch_count, stage.find_children("*", "MeshInstance3D", true, false).size()])
	stage.queue_free()
	await _frames(3)
	var pbr: Script = load("res://core/pbr_library.gd")
	pbr.call("clear_cache")
	print("EXAM STAGE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
