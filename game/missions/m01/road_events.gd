class_name RoadEvents
extends Node3D
## Deterministic, bounded roadside encounters. No mission/progression state lives here.
## Human impacts are fictional cartoon knockdowns with a short red particle burst.

signal event_occurred(text: String)
## Audio/UI consumers receive stable event kinds, never parse the Italian banner.
signal encounter_completed(kind: StringName, actor_id: String)

const CONTENT_PATH: String = "res://data/content/m01_road_events.json"
const ROAD_PROFILE: Script = preload("res://world/road/road_profile.gd")
const CAR_HALF_WIDTH: float = 0.9
const CAR_HALF_LENGTH: float = 1.8
const MAX_BLOOD_BURSTS: int = 4
const DROPLETS_PER_BURST: int = 32

var obstacles: Array[StaticBody3D] = []
var pedestrians: Array[Node3D] = []
var balls: Array[RigidBody3D] = []
var obstacle_hits: int = 0
var exam_passes: int = 0
var pedestrian_hits: int = 0
var ball_hits: int = 0

var _car: VehicleController
var _configured: bool = false
var _last_car_position: Vector3
var _travel_since_check: float = 0.0
var _pedestrian_data: Array[Dictionary] = []
var _ball_data: Array[Dictionary] = []
var _blood_bursts: Array[Dictionary] = []
var _materials: Dictionary = {}
var _ball_materials: Dictionary = {}
var _time: float = 0.0


func _ready() -> void:
	# Run after the car so sweeps span its actual move_and_slide displacement.
	process_physics_priority = 100


func configure(car: VehicleController) -> void:
	if _configured or not is_instance_valid(car):
		return
	_car = car
	_last_car_position = car.global_position
	_car.distance_advanced.connect(_on_car_distance_advanced)
	_configured = true
	var content: Dictionary = {}
	var file: FileAccess = FileAccess.open(CONTENT_PATH, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			content = parsed
	for entry: Dictionary in content.get("obstacles", []):
		_build_obstacle(entry)
	for index: int in range(content.get("pedestrians", []).size()):
		_build_pedestrian(content.pedestrians[index], index)
	for entry: Dictionary in content.get("balls", []):
		_build_ball(entry)


func _material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.82
		_materials[key] = material
	return _materials[key] as StandardMaterial3D


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(color)
	visual.position = at
	parent.add_child(visual)
	return visual


func _build_obstacle(entry: Dictionary) -> void:
	var obstacle := StaticBody3D.new()
	obstacle.name = "Obstacle_" + str(entry.get("id", obstacles.size()))
	obstacle.position = Vector3(float(entry.get("x", 0)), 0, float(entry.get("z", -180)))
	obstacle.position.y = ROAD_PROFILE.height_at(obstacle.position.z)
	obstacle.collision_layer = 1
	obstacle.collision_mask = 4
	var width: float = clampf(float(entry.get("width", 6)), 2.0, 6.0)
	obstacle.set_meta("width", width)
	obstacle.set_meta("exam_label", str(entry.get("label", "Esame")))
	obstacle.set_meta("hit", false)
	obstacle.set_meta("encounter_id", str(entry.get("id", obstacle.name)))
	obstacle.set_meta("passed", false)
	obstacle.set_meta("pass_armed", false)
	obstacle.set_meta("bypass_clear", false)
	add_child(obstacle)
	obstacles.append(obstacle)
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 2.1, 1.5)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.1
	obstacle.add_child(collision)
	_box(obstacle, Vector3(width, 0.6, 1.5), Vector3(0, 0.4, 0), Color("dd9b47"))
	_box(obstacle, Vector3(width, 1.35, 0.35), Vector3(0, 1.4, 0.3), Color("173d4a"))
	for index: int in range(int(width / 0.6)):
		var stripe: MeshInstance3D = _box(obstacle, Vector3(0.23, 0.5, 0.035), Vector3(-width * 0.45 + index * 0.6, 0.4, 0.77), Color("49352a"))
		stripe.rotation.z = -0.5
	var label := Label3D.new()
	label.name = "ExamName"
	label.text = str(entry.get("label", "Esame"))
	label.font_size = 44
	label.pixel_size = 0.009
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = width * 0.90 / label.pixel_size
	label.position = Vector3(0, 1.4, 0.51)
	label.outline_size = 6
	label.modulate = Color("fff0ce")
	label.no_depth_test = false
	obstacle.add_child(label)
	# A small advance warning is visible while the bypass is still comfortable.
	var warning := Label3D.new()
	warning.text = "↗" if obstacle.position.x <= 0 else "↖"
	warning.font_size = 80
	warning.pixel_size = 0.013
	warning.position = Vector3(_bypass_x(obstacle) - obstacle.position.x, 1.1 + ROAD_PROFILE.height_at(obstacle.position.z + 15.0) - obstacle.position.y, 15.0)
	warning.modulate = Color("ffe393")
	obstacle.add_child(warning)


func _build_pedestrian(entry: Dictionary, index: int) -> void:
	var person: Node3D = CharacterArt.create_person("pedestrian", [Color("6e95b3"), Color("d8b15e"), Color("aa729e"), Color("5d987f")][index % 4])
	person.name = "CrossingPedestrian%02d" % index
	var side: float = signf(float(entry.get("side", -1)))
	person.position = Vector3(side * 7.3, 0.1, float(entry.get("z", -275)))
	person.position.y += ROAD_PROFILE.height_at(person.position.z)
	person.rotation.y = side * PI / 2.0
	person.set_meta("hit", false)
	add_child(person)
	pedestrians.append(person)
	_pedestrian_data.append({
		"node": person, "side": side, "speed": clampf(float(entry.get("speed", 2.1)), 1.5, 3.0),
		"active": false, "hit": false, "settled": false, "phase": float(index),
		"velocity": Vector3.ZERO, "fall": 0.0,
	})
	# Road markings make each crossing legible without adding collision.
	for stripe_index: int in range(8):
		var stripe: MeshInstance3D = _box(self, Vector3(0.68, 0.018, 2.6), Vector3(-5.3 + stripe_index * 1.5, ROAD_PROFILE.height_at(person.position.z) + 0.069, person.position.z), Color("e9e5d7"))
		stripe.rotation.x = -atan(ROAD_PROFILE.slope_at(person.position.z))


func _ball_material(kind: String) -> StandardMaterial3D:
	if _ball_materials.has(kind):
		return _ball_materials[kind] as StandardMaterial3D
	# Tiny original procedural texture: visible seams/panels rotate with the ball.
	var image := Image.create(128, 64, false, Image.FORMAT_RGB8)
	for y: int in range(64):
		for x: int in range(128):
			var u: float = float(x) / 128.0
			var v: float = float(y) / 64.0
			var color := Color("d5ed42")
			if kind == "tennis":
				var seam: float = 0.5 + 0.29 * sin(u * TAU * 2.0)
				if absf(v - seam) < 0.025:
					color = Color("fffbe2")
			else:
				var panel: int = int(floor(u * 6.0 + floor(v * 3.0) * 0.5)) % 3
				color = [Color("f6eed5"), Color("e8bb38"), Color("346fa8")][panel]
				if fposmod(u * 6.0 + floor(v * 3.0) * 0.5, 1.0) < 0.035 or fposmod(v * 3.0, 1.0) < 0.035:
					color = Color("283e5b")
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.roughness = 0.8
	_ball_materials[kind] = material
	return material


func _build_ball(entry: Dictionary) -> void:
	var kind: String = str(entry.get("kind", "tennis"))
	var radius: float = 0.23 if kind == "tennis" else 0.37
	var side: float = signf(float(entry.get("side", 1)))
	var ball := RigidBody3D.new()
	ball.name = ("TennisBall" if kind == "tennis" else "Volleyball") + str(balls.size())
	ball.mass = 0.09 if kind == "tennis" else 0.27
	# Only the road reacts physically. The car's swept encounter launches the ball
	# once; the ball cannot act as an unexpected solid wall in the arcade car.
	ball.collision_layer = 8
	ball.collision_mask = 1
	ball.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	ball.freeze = true
	ball.continuous_cd = true
	ball.linear_damp = 0.15
	ball.angular_damp = 0.1
	ball.physics_material_override = PhysicsMaterial.new()
	ball.physics_material_override.bounce = 0.72
	ball.physics_material_override.friction = 0.45
	ball.position = Vector3(side * 7.4, radius + 0.13, float(entry.get("z", -145)))
	ball.position.y += ROAD_PROFILE.height_at(ball.position.z)
	ball.set_meta("kind", kind)
	ball.set_meta("hit", false)
	add_child(ball)
	balls.append(ball)
	var shape := SphereShape3D.new()
	shape.radius = radius
	var collision := CollisionShape3D.new()
	collision.shape = shape
	ball.add_child(collision)
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _ball_material(kind)
	ball.add_child(visual)
	_ball_data.append({"node": ball, "radius": radius, "side": side, "active": false, "hit": false, "age": 0.0})


func _physics_process(delta: float) -> void:
	if not _configured or not is_instance_valid(_car):
		return
	_time += delta
	_update_blood(delta)
	var current_car: Vector3 = _car.global_position
	var moving: bool = _car.control_enabled and absf(_car.speed) > 1.0
	var continuous: bool = current_car.distance_to(_last_car_position) < 12.0
	if _car.control_enabled:
		_check_obstacles()
	_check_exam_passes(current_car)
	for item: Dictionary in _pedestrian_data:
		_update_pedestrian(item, delta, moving and continuous)
	for item: Dictionary in _ball_data:
		_update_ball(item, delta, moving and continuous)
	_last_car_position = current_car
	_travel_since_check = 0.0


func _on_car_distance_advanced(metres: float) -> void:
	# This existing vehicle signal measures move_and_slide travel only. reset_to
	# does not emit it, so even a short recovery jump cannot count as a pass.
	_travel_since_check += maxf(metres, 0.0)


func _check_exam_passes(current_car: Vector3) -> void:
	var delta: Vector3 = current_car - _last_car_position
	var planar_distance: float = Vector2(delta.x, delta.z).length()
	var physics_travel: bool = absf(planar_distance - _travel_since_check) <= 0.025
	var on_route: bool = absf(current_car.x) < 9.0 and absf(_last_car_position.x) < 9.0 and absf(current_car.y - ROAD_PROFILE.height_at(current_car.z)) < 1.0 and absf(_last_car_position.y - ROAD_PROFILE.height_at(_last_car_position.z)) < 1.0
	var valid_path: bool = _car.control_enabled and physics_travel and on_route
	var forward: bool = valid_path and _car.speed > 1.0 and delta.z < -0.0001
	for obstacle: StaticBody3D in obstacles:
		if bool(obstacle.get_meta("passed", false)):
			continue
		if not valid_path or delta.z > 0.0001:
			obstacle.set_meta("pass_armed", false)
			obstacle.set_meta("bypass_clear", false)
			continue
		if not forward:
			continue
		# The obstacle is 1.5m deep. Require a real approach and enough clearance
		# for the entire 3.6m car, including a swept crossing at low frame rates.
		var center_z: float = obstacle.global_position.z
		var approach_z: float = center_z + 0.75 + CAR_HALF_LENGTH
		var clear_z: float = center_z - 0.75 - CAR_HALF_LENGTH
		if _last_car_position.z >= approach_z:
			obstacle.set_meta("pass_armed", true)
			obstacle.set_meta("bypass_clear", false)
		if not bool(obstacle.get_meta("pass_armed", false)):
			continue
		if _last_car_position.z >= center_z and current_car.z < center_z:
			var ratio: float = (_last_car_position.z - center_z) / -delta.z
			var crossing_x: float = lerpf(_last_car_position.x, current_car.x, ratio)
			var lateral_radius: float = CAR_HALF_WIDTH * absf(_car.global_basis.x.x) + CAR_HALF_LENGTH * absf(_car.global_basis.z.x)
			var safe_width: float = float(obstacle.get_meta("width")) * 0.5 + lateral_radius
			obstacle.set_meta("bypass_clear", absf(crossing_x - obstacle.global_position.x) >= safe_width - 0.02)
		if _last_car_position.z > clear_z and current_car.z <= clear_z and bool(obstacle.get_meta("bypass_clear", false)):
			# An earlier bump does not prohibit a later legitimate drive around it.
			obstacle.set_meta("passed", true)
			obstacle.set_meta("pass_armed", false)
			exam_passes += 1
			encounter_completed.emit(&"exam_passed", str(obstacle.get_meta("encounter_id")))


func _check_obstacles() -> void:
	for index: int in range(_car.get_slide_collision_count()):
		var body: Object = _car.get_slide_collision(index).get_collider()
		if body is StaticBody3D and obstacles.has(body) and not bool(body.get_meta("hit", false)):
			body.set_meta("hit", true)
			obstacle_hits += 1
			event_occurred.emit("Esame in mezzo alla strada! Aggiralo o premi R per recuperare l'auto.")


func _update_pedestrian(item: Dictionary, delta: float, can_hit: bool) -> void:
	var person: Node3D = item.node
	if bool(item.hit):
		if bool(item.settled):
			return
		var velocity: Vector3 = item.velocity
		velocity.y -= 16.0 * delta
		person.position += velocity * delta
		item.fall = minf(float(item.fall) + delta * 4.0, PI * 0.5)
		person.rotation.x = float(item.fall)
		var ground_y: float = ROAD_PROFILE.height_at(person.position.z) + 0.14
		if person.position.y <= ground_y:
			person.position.y = ground_y
			velocity.y = 0
			velocity.x = move_toward(velocity.x, 0, 12.0 * delta)
			velocity.z = move_toward(velocity.z, 0, 12.0 * delta)
			if velocity.length_squared() < 0.01 and float(item.fall) >= PI * 0.5:
				item.settled = true
		person.position.x = clampf(person.position.x, -8.5, 8.5)
		item.velocity = velocity
		return
	var ahead: float = _car.global_position.z - person.global_position.z
	if not bool(item.active) and _car.control_enabled and ahead > 0.0 and ahead < 62.0:
		item.active = true
	if not bool(item.active) or not _car.control_enabled:
		return
	var previous: Vector3 = person.global_position
	var target_x: float = -float(item.side) * 7.3
	person.position.x = move_toward(person.position.x, target_x, float(item.speed) * delta)
	person.position.y = ROAD_PROFILE.height_at(person.position.z) + 0.1 + absf(sin(_time * 9.0 + float(item.phase))) * 0.045
	for arm_name: String in ["LeftArm", "RightArm"]:
		var arm: Node3D = person.get_node_or_null(arm_name) as Node3D
		if arm != null:
			arm.rotation.x = sin(_time * 8.0 + float(item.phase)) * (0.32 if arm_name == "LeftArm" else -0.32)
	if can_hit and _sweep_hits(previous, person.global_position, 0.32):
		item.hit = true
		person.set_meta("hit", true)
		person.rotation = Vector3(0, _car.global_rotation.y, 0)
		item.velocity = -_car.global_basis.z * clampf(absf(_car.speed) * 0.35, 3.0, 8.0) + Vector3(0, 3.2, 0)
		pedestrian_hits += 1
		_blood_burst(person.global_position + Vector3.UP * 0.9)
		event_occurred.emit("Attraversamento! Attenzione ai pedoni.")
		encounter_completed.emit(&"pedestrian_hit", str(person.name))


func _update_ball(item: Dictionary, delta: float, can_hit: bool) -> void:
	var ball: RigidBody3D = item.node
	if bool(item.hit):
		item.age = float(item.age) + delta
		if float(item.age) > 12.0 and not ball.freeze:
			ball.freeze = true
			ball.hide()
		return
	var ahead: float = _car.global_position.z - ball.global_position.z
	if not bool(item.active) and _car.control_enabled and ahead > 0.0 and ahead < 55.0:
		item.active = true
	if not bool(item.active) or not _car.control_enabled:
		return
	var previous: Vector3 = ball.global_position
	var travel: float = -float(item.side) * 2.8 * delta
	if absf(ball.position.x) < 7.6:
		ball.position.x += travel
		ball.rotate_z(-travel / float(item.radius))
	if can_hit and _sweep_hits(previous, ball.global_position, float(item.radius)):
		item.hit = true
		ball.set_meta("hit", true)
		ball.freeze = false
		ball.sleeping = false
		var launch: Vector3 = -_car.global_basis.z * clampf(absf(_car.speed) * 1.1, 8.0, 26.0) + Vector3(-float(item.side) * 3.0, 6.0, 0)
		ball.apply_central_impulse(launch * ball.mass)
		ball.angular_velocity = Vector3(4, 6, 8)
		ball_hits += 1
		event_occurred.emit("Palla da tennis!" if str(ball.get_meta("kind")) == "tennis" else "Pallone da pallavolo!")
		encounter_completed.emit(&"ball_hit", str(ball.name))


func _sweep_hits(actor_before: Vector3, actor_after: Vector3, radius: float) -> bool:
	if absf(actor_after.y - _car.global_position.y) > 2.0:
		return false
	var inverse: Basis = _car.global_basis.inverse()
	var start: Vector3 = inverse * (actor_before - _last_car_position)
	var finish: Vector3 = inverse * (actor_after - _car.global_position)
	return _segment_rect(Vector2(start.x, start.z), Vector2(finish.x, finish.z), Vector2(CAR_HALF_WIDTH + radius, CAR_HALF_LENGTH + radius))


static func _segment_rect(start: Vector2, finish: Vector2, half_size: Vector2) -> bool:
	# Slab test of a swept relative segment against the expanded car footprint.
	var low: float = 0.0
	var high: float = 1.0
	var delta: Vector2 = finish - start
	for axis: int in range(2):
		if absf(delta[axis]) < 0.00001:
			if absf(start[axis]) > half_size[axis]:
				return false
		else:
			var enter: float = (-half_size[axis] - start[axis]) / delta[axis]
			var leave: float = (half_size[axis] - start[axis]) / delta[axis]
			if enter > leave:
				var swap: float = enter
				enter = leave
				leave = swap
			low = maxf(low, enter)
			high = minf(high, leave)
			if low > high:
				return false
	return true


func _blood_burst(at: Vector3) -> void:
	if _blood_bursts.size() >= MAX_BLOOD_BURSTS:
		var expired: Dictionary = _blood_bursts.pop_front()
		(expired.node as Node3D).queue_free()
	var droplet := SphereMesh.new()
	droplet.radius = 0.08
	droplet.height = 0.16
	droplet.radial_segments = 6
	droplet.rings = 2
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.mesh = droplet
	mesh.instance_count = DROPLETS_PER_BURST
	var visual := MultiMeshInstance3D.new()
	visual.name = "BloodBurst"
	visual.multimesh = mesh
	visual.material_override = _material(Color("c4132c"))
	visual.position = at
	add_child(visual)
	var positions: Array[Vector3] = []
	var velocities: Array[Vector3] = []
	for index: int in range(DROPLETS_PER_BURST):
		var angle: float = index * 2.39996323
		var upward: float = 1.6 + float(index % 7) * 0.48
		var outward: float = 1.4 + float(index % 5) * 0.55
		positions.append(Vector3.ZERO)
		velocities.append(Vector3(cos(angle) * outward, upward, sin(angle) * outward))
		mesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3.ZERO))
	_blood_bursts.append({"node": visual, "positions": positions, "velocities": velocities, "age": 0.0})


func _update_blood(delta: float) -> void:
	for burst_index: int in range(_blood_bursts.size() - 1, -1, -1):
		var item: Dictionary = _blood_bursts[burst_index]
		item.age = float(item.age) + delta
		var visual: MultiMeshInstance3D = item.node as MultiMeshInstance3D
		if float(item.age) > 1.4:
			visual.queue_free()
			_blood_bursts.remove_at(burst_index)
			continue
		var positions: Array[Vector3] = item.positions
		var velocities: Array[Vector3] = item.velocities
		for index: int in range(positions.size()):
			velocities[index].y -= 12.0 * delta
			positions[index] += velocities[index] * delta
			var floor_y: float = ROAD_PROFILE.height_at(visual.position.z + positions[index].z) + 0.12 - visual.position.y
			if positions[index].y < floor_y:
				positions[index].y = floor_y
				velocities[index] = Vector3.ZERO
			var scale_factor: float = maxf(0.05, 1.0 - maxf(float(item.age) - 0.9, 0.0) * 1.9)
			visual.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_factor), positions[index]))


func _bypass_x(obstacle: StaticBody3D) -> float:
	return 3.8 if obstacle.position.x <= 0 else -3.8


func get_clear_lane_x(z: float) -> float:
	for obstacle: StaticBody3D in obstacles:
		var distance_ahead: float = z - obstacle.position.z
		if distance_ahead >= -12.0 and distance_ahead <= 85.0:
			return _bypass_x(obstacle)
	return 0.0


func safe_recovery_position(z: float) -> Vector3:
	var safe_z: float = clampf(z, -1160.0, 10.0)
	return Vector3(get_clear_lane_x(safe_z), ROAD_PROFILE.height_at(safe_z) + 0.12, safe_z)
