extends SceneTree
## Run headlessly with isolated XDG state; appearance is separately GPU-reviewed.

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	failures += 0 if condition else 1
	print(("PASS: " if condition else "FAIL: ") + message)

func _frames(count: int) -> void:
	for index: int in range(count):
		await process_frame

func _colliders(node: Node) -> int:
	var result: int = 1 if node is CollisionObject3D else 0
	for child: Node in node.get_children():
		result += _colliders(child)
	return result

func _run() -> void:
	var village: Node3D = load("res://world/santomobono/village.tscn").instantiate() as Node3D
	root.add_child(village)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 3, 10)
	village.add_child(camera)
	camera.make_current()
	await _frames(3)
	var snow: Node3D = village.get_node_or_null("VillageSnow") as Node3D
	_check(snow != null, "Village alone creates local snow")
	if snow == null:
		root.get_node("SceneRouter").call("quit_game", 1)
		return
	_check(int(snow.get("flake_count")) == 1400, "Bounded 1400-flake budget")
	var flakes: MultiMeshInstance3D = snow.get("flakes") as MultiMeshInstance3D
	_check(flakes.multimesh.instance_count == 1400 and flakes.multimesh.use_custom_data, "One MultiMesh carries deterministic flake seeds")
	_check((snow.get("accumulation_surfaces") as Array).size() == 5, "Five ground/plaza/road/sidewalk layers")
	_check(_colliders(snow) == 0, "Snow creates no collision or physics proxies")
	_check((snow.get("building_footprints") as Array).size() == 9, "Seven houses, church and clock tower are masked from flakes")
	_check((village.get_node("Markers/PlayerSpawn") as Node3D).position == Vector3(0,0,10), "Player spawn preserved")
	_check((village.get_node("Markers/Departure") as Node3D).position == Vector3(12,0,-75), "Driving departure preserved")
	var time_before: float = float(snow.get("simulation_time"))
	await _frames(3)
	_check(float(snow.get("simulation_time")) > time_before, "Snow time advances normally")
	paused = true
	time_before = float(snow.get("simulation_time"))
	await _frames(3)
	_check(is_equal_approx(float(snow.get("simulation_time")), time_before), "Game pause freezes snowfall")
	paused = false
	camera.position.x = 50
	await _frames(3)
	var shader: ShaderMaterial = snow.get("snow_material") as ShaderMaterial
	_check(is_equal_approx((shader.get_shader_parameter("field_center") as Vector3).x, 50.0), "Bounded field follows the active camera")
	for scene: String in ["road/road", "piazza_leo/piazza", "lab/lab", "graduation/graduation"]:
		var world: Node3D = load("res://world/"+scene+".tscn").instantiate() as Node3D
		root.add_child(world)
		_check(world.get_node_or_null("VillageSnow") == null, scene+" remains snow-free")
		world.queue_free()
	village.queue_free()
	await _frames(3)
	_check(not is_instance_valid(snow), "Scene teardown removes all snowfall/layers")
	print("SNOW CONTRACT RESULT: %d checks, %d failures" % [checks, failures])
	root.get_node("SceneRouter").call("quit_game", 0 if failures == 0 else 1)
