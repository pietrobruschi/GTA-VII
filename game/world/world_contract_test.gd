extends SceneTree
## Standalone geometry/marker contract check; run after project import.

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _ray(world: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return world.get_world_3d().direct_space_state.intersect_ray(query)

func _run() -> void:
	for scene_path: String in ["santomobono/village", "road/road", "piazza_leo/piazza", "lab/lab", "graduation/graduation"]:
		var packed: PackedScene = load("res://world/%s.tscn" % scene_path)
		_check(packed != null, "World must load: " + scene_path)
		if packed == null:
			continue
		var world: Node3D = packed.instantiate()
		root.add_child(world)
		await physics_frame
		await physics_frame
		var markers: Node3D = world.get_node_or_null("Markers")
		_check(markers != null, "Marker root missing: " + scene_path)
		if markers != null:
			for marker: Node3D in markers.get_children():
				var from: Vector3 = marker.global_position + Vector3(0, 2, 0)
				_check(not _ray(world, from, from - Vector3(0, 4, 0)).is_empty(), "No floor at %s/%s" % [scene_path, marker.name])
		if scene_path == "road/road":
			for z: int in range(-1190, 25, 25):
				_check(not _ray(world, Vector3(0, 2, z), Vector3(0, -2, z)).is_empty(), "Road floor gap at Z=%s" % z)
				for side: float in [-1.0, 1.0]:
					_check(not _ray(world, Vector3(0, 0.7, z), Vector3(side * 12, 0.7, z)).is_empty(), "Road guardrail gap at %s/%s" % [side, z])
		if scene_path == "santomobono/village":
			for z: int in range(-90, 20, 5):
				var hit: Dictionary = _ray(world, Vector3(12, 2, z), Vector3(12, -2, z))
				_check(not hit.is_empty(), "Village road floor gap at Z=%s" % z)
				if not hit.is_empty():
					_check(float(hit.position.y) < 0.2, "Village route obstruction at Z=%s" % z)
		print("WORLD CONTRACT: %s loaded, marker floors and required route proxies checked" % scene_path)
		world.queue_free()
		await process_frame
	print("WORLD CONTRACT FAILURES: %s" % failures)
	quit(0 if failures == 0 else 1)
