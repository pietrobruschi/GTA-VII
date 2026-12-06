extends Node
## Deterministic camera paths over real Mission 1 geometry. Timing is wall-clock
## presented-frame latency, not GPU timestamp-query timing or gameplay completion.

const WIDTH: int = 1920
const HEIGHT: int = 1080
const WARMUP_FRAMES: int = 120
const MIN_SAMPLE_FRAMES: int = 300
const STABLE_SECONDS: float = 5.0
const ORBIT_SECONDS: float = 10.0

var _phase: String = "before"
var _output: String
var _started: int = 0
var _camera: Camera3D
var _mission: Node3D
var _measurements: Array[Dictionary] = []
var _adapter: String
var _renderer: String
var _scene_nodes: int = 0
var _preview: bool = false

func _process(_delta: float) -> void:
	if _started > 0 and Time.get_ticks_usec() - _started > 240000000:
		printerr("ERROR: Visual benchmark exceeded 240-second wall-clock watchdog")
		get_tree().quit(1)

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started = Time.get_ticks_usec()
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--preview":
			_preview = true
		if argument.begins_with("--phase="):
			_phase = argument.trim_prefix("--phase=")
	if not _phase.is_valid_filename() or "/" in _phase or "\\" in _phase or _phase.is_empty():
		_fail("Unsafe benchmark phase")
		return
	_adapter = RenderingServer.get_video_adapter_name()
	_renderer = RenderingServer.get_current_rendering_method()
	if not "NVIDIA" in _adapter.to_upper() or not "1650" in _adapter:
		_fail("Dedicated GTX 1650 required; actual adapter: " + _adapter)
		return
	print("BENCHMARK GPU: %s; renderer=%s; engine=%s" % [_adapter, _renderer, Engine.get_version_info().string])
	if Engine.get_frames_per_second() < 0:
		_fail("Invalid engine FPS monitor")
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# Desktop window managers may shrink an oversized decorated window. Render
	# into an explicit 1080p viewport, and remove decorations/fullscreen the
	# presentation so viewport workload is independent of usable-window bounds.
	var root_window: Window = get_tree().root
	root_window.borderless = true
	root_window.mode = Window.MODE_FULLSCREEN
	root_window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root_window.content_scale_size = Vector2i(WIDTH, HEIGHT)
	DisplayServer.window_set_size(Vector2i(WIDTH, HEIGHT))
	_output = ProjectSettings.globalize_path("res://../artifacts/visual_upgrade/%s/%s" % [_phase, _renderer])
	if FileAccess.file_exists(_output.path_join("metrics.json")):
		_fail("Existing benchmark evidence will not be overwritten: " + _output)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	var packed: PackedScene = load("res://missions/m01/mission_01.tscn")
	_mission = packed.instantiate()
	get_tree().root.add_child(_mission)
	get_tree().current_scene = _mission
	for _i: int in range(15):
		await get_tree().physics_frame
	_mission.player.set_control_enabled(false)
	_mission.set_process(false)
	_mission.get("_objective_marker").hide()
	UI.get("_banner").hide()
	var player_camera: Camera3D = _mission.player.get_camera()
	_camera = Camera3D.new()
	_camera.name = "MatchedBenchmarkCamera"
	_mission.add_child(_camera)
	_camera.global_transform = player_camera.global_transform
	_camera.fov = player_camera.fov
	_camera.near = player_camera.near
	_camera.far = player_camera.far
	_camera.make_current()
	_scene_nodes = _mission.get_tree().get_node_count()
	await _measure("01_player_spawn", false)
	UI.visible = false
	_set_camera(Vector3(14, 1.25, 14), Vector3(12, 0.1, -12), 65.0)
	await _measure("02_asphalt", false)
	_set_camera(Vector3(-5.5, 2.2, -2), Vector3(-14, 4, -18), 60.0)
	await _measure("03_facade", false)
	await _measure("04_plaza_orbit", true)
	if _phase != "before":
		_set_camera(Vector3(-14, 2.0, 28), Vector3(-19, 1.4, 20), 65.0)
		for _i: int in range(15):
			await RenderingServer.frame_post_draw
		await _capture("05_vegetation")
		_set_camera(Vector3(-2, 1.2, 19), Vector3(-3, 0.45, 15), 60.0)
		for _i: int in range(15):
			await RenderingServer.frame_post_draw
		await _capture("06_urban_prop")
	if not _preview:
		_write_report()
	print("VISUAL BENCHMARK PASS: %s / %s; %d measurements -> %s" % [_phase, _renderer, _measurements.size(), _output])
	get_tree().current_scene = null
	_mission.queue_free()
	await get_tree().process_frame
	PBRLibrary.clear_cache()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().quit(0)

func _set_camera(at: Vector3, target: Vector3, fov: float) -> void:
	_camera.global_position = at
	_camera.look_at(target)
	_camera.fov = fov

func _measure(label: String, orbit: bool) -> void:
	if orbit:
		_set_orbit(0.0)
	for _i: int in range(WARMUP_FRAMES):
		await RenderingServer.frame_post_draw
	await _capture(label)
	if _preview:
		return
	var frame_times: Array[float] = []
	var draw_calls: Array[float] = []
	var primitives: Array[float] = []
	var objects: Array[float] = []
	var duration: float = ORBIT_SECONDS if orbit else STABLE_SECONDS
	var start: int = Time.get_ticks_usec()
	var previous: int = start
	var peak_texture_bytes: float = 0.0
	var peak_buffer_bytes: float = 0.0
	var peak_video_bytes: float = 0.0
	while frame_times.size() < MIN_SAMPLE_FRAMES or float(Time.get_ticks_usec() - start) / 1000000.0 < duration:
		if orbit:
			_set_orbit(float(Time.get_ticks_usec() - start) / 1000000.0 / ORBIT_SECONDS)
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		frame_times.append(float(now - previous) / 1000.0)
		previous = now
		draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		peak_texture_bytes = maxf(peak_texture_bytes, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
		peak_buffer_bytes = maxf(peak_buffer_bytes, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED))
		peak_video_bytes = maxf(peak_video_bytes, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	var elapsed: float = float(previous - start) / 1000000.0
	var camera_transform: Array[float] = _transform_values(_camera.global_transform)
	frame_times.sort()
	var result: Dictionary = {
		"name": label, "motion": "ten_second_camera_orbit" if orbit else "stationary",
		"frames": frame_times.size(), "seconds": elapsed,
		"average_fps": float(frame_times.size()) / elapsed,
		"frame_ms_p50": _percentile(frame_times, 0.50), "frame_ms_p95": _percentile(frame_times, 0.95), "frame_ms_p99": _percentile(frame_times, 0.99),
		"draw_calls_average": _mean(draw_calls), "primitives_average": _mean(primitives), "objects_average": _mean(objects),
		"texture_memory_peak_bytes": peak_texture_bytes, "buffer_memory_peak_bytes": peak_buffer_bytes, "video_memory_monitor_peak_bytes": peak_video_bytes,
		"camera_global_transform": camera_transform, "camera_fov": _camera.fov,
	}
	_measurements.append(result)
	print("BENCHMARK %s: %.1f FPS, frame p50/p95/p99 %.2f/%.2f/%.2f ms, %.0f draw calls, %.0f primitives, %.1f MiB textures" % [label, result.average_fps, result.frame_ms_p50, result.frame_ms_p95, result.frame_ms_p99, result.draw_calls_average, result.primitives_average, peak_texture_bytes / 1048576.0])

func _set_orbit(progress: float) -> void:
	var angle: float = TAU * progress
	_set_camera(Vector3(1 + sin(angle) * 10, 4.5, 6 + cos(angle) * 10), Vector3(0, 1.5, 3), 68.0)

func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var viewport_image: Image = get_viewport().get_texture().get_image()
	if viewport_image.get_width() != WIDTH or viewport_image.get_height() != HEIGHT:
		_fail("Native 1080p image required, got %dx%d" % [viewport_image.get_width(), viewport_image.get_height()])
		return
	if viewport_image.save_png(_output.path_join(label + ".png")) != OK:
		_fail("Cannot save rendered viewport " + label)

func _write_report() -> void:
	var report: Dictionary = {
		"phase": _phase, "renderer": _renderer, "gpu": _adapter, "engine": Engine.get_version_info(),
		"resolution": [WIDTH, HEIGHT], "vsync": "disabled", "warmup_frames_per_view": WARMUP_FRAMES,
		"window_size": _vector2i_values(DisplayServer.window_get_size()),
		"screen_size": _vector2i_values(DisplayServer.screen_get_size()),
		"render_quality": {"msaa_3d": get_viewport().msaa_3d, "scaling_3d_scale": get_viewport().scaling_3d_scale, "scaling_3d_mode": get_viewport().scaling_3d_mode, "screen_space_aa": get_viewport().screen_space_aa},
		"scene": "res://missions/m01/mission_01.tscn", "scene_nodes": _scene_nodes,
		"resources": _scene_resources(),
		"measurements": _measurements,
		"limits": ["Presented-frame wall-clock measurements include CPU, driver and compositor; not GPU timestamp-query timing.", "Stable views and a repeatable camera orbit benchmark geometry rendering; they are not a complete driving or mission-duration benchmark.", "Godot memory monitors are engine estimates. External NVIDIA telemetry records whole-GPU usage including desktop applications.", "No fixed FPS or Engine.time_scale acceleration is used."],
	}
	var file: FileAccess = FileAccess.open(_output.path_join("metrics.json"), FileAccess.WRITE)
	if file == null:
		_fail("Cannot write metrics report")
		return
	file.store_string(JSON.stringify(report, "  "))

func _vector2i_values(value: Vector2i) -> Array[int]:
	return [value.x, value.y]

func _scene_resources() -> Dictionary:
	var pending: Array[Node] = [_mission]
	var mesh_ids: Dictionary = {}
	var material_ids: Dictionary = {}
	var mesh_nodes: int = 0
	var multimesh_instances: int = 0
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children())
		if node is MeshInstance3D and node.mesh != null:
			mesh_nodes += 1
			mesh_ids[node.mesh.get_instance_id()] = true
			if node.material_override != null:
				material_ids[node.material_override.get_instance_id()] = true
			for index: int in range(node.mesh.get_surface_count()):
				var material: Material = node.get_active_material(index)
				if material != null:
					material_ids[material.get_instance_id()] = true
		elif node is MultiMeshInstance3D and node.multimesh != null:
			multimesh_instances += node.multimesh.instance_count
			if node.multimesh.mesh != null:
				mesh_ids[node.multimesh.mesh.get_instance_id()] = true
	return {"mesh_nodes": mesh_nodes, "unique_meshes": mesh_ids.size(), "unique_active_materials": material_ids.size(), "multimesh_instances": multimesh_instances}

func _transform_values(value: Transform3D) -> Array[float]:
	return [value.basis.x.x, value.basis.x.y, value.basis.x.z, value.basis.y.x, value.basis.y.y, value.basis.y.z, value.basis.z.x, value.basis.z.y, value.basis.z.z, value.origin.x, value.origin.y, value.origin.z]

func _percentile(sorted: Array[float], quantile: float) -> float:
	return sorted[clampi(int(ceil(quantile * sorted.size())) - 1, 0, sorted.size() - 1)]

func _mean(values: Array[float]) -> float:
	var total: float = 0.0
	for value: float in values:
		total += value
	return total / maxf(values.size(), 1.0)

func _fail(message: String) -> void:
	printerr("ERROR: " + message)
	get_tree().quit(1)
