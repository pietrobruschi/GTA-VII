extends CharacterBody3D
## An articulated lab robot with a compact wheeled base and a reusable follower.

const ART = preload("res://characters/robot/robot_art.gd")
const BODY_CENTER: float = 0.48
const FOLLOW_DISTANCE: float = 1.65
const TRAIL_STEP: float = 0.42
const TRAIL_LIMIT: int = 48
const FOLLOW_SPEED: float = 9.4

var _variant: StringName = &"companion"
var _active: bool = false
var _disabled: bool = false
var _armed: bool = false
var _rig: Node3D
var _head: Node3D
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []
var _eye_material: StandardMaterial3D
var _idle_color: Color
var _powered_color: Color
var _blaster: Node3D
var _muzzle: Marker3D
var _phase: float = 0.0
var _target: Node3D
var _trail: Array[Vector3] = []
var _body_shape: CapsuleShape3D
var _stall_time: float = 0.0
var _catchup_delay: float = 0.0


func configure(variant: StringName) -> void:
	_variant = variant


func _ready() -> void:
	# Collide with the world only. The companion never blocks the player/camera.
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 0.32
	process_physics_priority = 10
	_body_shape = CapsuleShape3D.new()
	_body_shape.radius = 0.32
	_body_shape.height = BODY_CENTER * 2.0
	var collision := CollisionShape3D.new()
	collision.position.y = BODY_CENTER
	collision.shape = _body_shape
	add_child(collision)
	var model: Dictionary = ART.build(self, _variant)
	_rig = model.rig
	_head = model.head
	_shoulders.assign(model.shoulders)
	_elbows.assign(model.elbows)
	_eyes.assign(model.eyes)
	_eye_material = model.eye_material
	_idle_color = model.idle_color
	_powered_color = model.powered_color
	_blaster = model.blaster
	_muzzle = model.muzzle
	_apply_display()
	_apply_pose()
	set_physics_process(is_instance_valid(_target))


func set_active(enabled: bool) -> void:
	_active = enabled
	_apply_display()


func set_blaster_visible(enabled: bool) -> void:
	_armed = enabled
	if is_instance_valid(_blaster):
		_apply_pose()


func aim_at(target: Vector3) -> void:
	var direction: Vector3 = target - global_position
	if Vector2(direction.x, direction.z).length_squared() > 0.001:
		global_rotation.y = atan2(-direction.x, -direction.z)
	if is_instance_valid(_rig):
		_apply_pose()


func set_disabled(disabled: bool) -> void:
	_disabled = disabled
	if disabled:
		stop()
	_apply_display()
	if is_instance_valid(_rig):
		_apply_pose()


func muzzle_position() -> Vector3:
	return _muzzle.global_position if is_instance_valid(_muzzle) else global_position + Vector3.UP


func follow(target: Node3D) -> void:
	_target = target
	_trail.clear()
	_stall_time = 0.0
	_catchup_delay = 0.0
	set_physics_process(is_instance_valid(target) and not _disabled)


func stop() -> void:
	_target = null
	_trail.clear()
	velocity = Vector3.ZERO
	set_physics_process(false)


func _process(delta: float) -> void:
	if _disabled:
		return
	_phase += delta
	_apply_pose()


func _apply_display() -> void:
	if _eye_material == null:
		return
	var color: Color = _powered_color if _active else _idle_color
	_eye_material.albedo_color = color if not _disabled else Color("27333d")
	_eye_material.emission = color
	_eye_material.emission_enabled = not _disabled
	_eye_material.emission_energy_multiplier = 1.25 if _active else 0.58


func _apply_pose() -> void:
	_blaster.visible = _armed and not _disabled
	if _disabled:
		_rig.rotation = Vector3(-0.15, 0.0, -0.22)
		_head.rotation = Vector3(-0.27, 0.16, -0.14)
		for shoulder: Node3D in _shoulders:
			shoulder.rotation = Vector3.ZERO
		for elbow: Node3D in _elbows:
			elbow.rotation.x = 0.03
		return
	var travel: float = clampf(Vector2(velocity.x, velocity.z).length() / 4.0, 0.0, 1.0)
	var articulation: float = 1.0 if _active else 0.42
	_rig.rotation = Vector3(-0.045 * travel, 0.0, sin(_phase * 2.0) * 0.025 * articulation)
	_head.rotation = Vector3(sin(_phase * 2.3) * 0.035, sin(_phase * 1.33) * 0.1 * articulation, 0.0)
	for index: int in range(_shoulders.size()):
		var side: float = -1.0 if index == 0 else 1.0
		var swing: float = sin(_phase * (2.6 + travel * 3.2) + float(index) * PI)
		_shoulders[index].rotation = Vector3(0.13 + swing * (0.08 + 0.14 * travel) * articulation, 0.0, side * 0.17)
		_elbows[index].rotation.x = 0.24 + swing * 0.10 * articulation
	# Eyelids are expressed directly on the display as a brief narrowing of the eyes.
	var blink: float = smoothstep(0.0, 0.11, absf(fmod(_phase + 2.1, 4.3) - 0.13))
	for eye: MeshInstance3D in _eyes:
		eye.scale.y = lerpf(0.18, 1.0, blink)
	if _armed:
		_rig.rotation = Vector3.ZERO
		_head.rotation = Vector3(0.08, -0.10, 0.0)
		_shoulders[1].rotation = Vector3(0.88, 0.0, 0.03)
		_elbows[1].rotation.x = PI * 0.5 - 0.88


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_target) or _disabled:
		stop()
		return
	var target_position: Vector3 = _target.global_position
	_record_trail(target_position)
	var distance: float = _planar(target_position - global_position).length()
	var goal: Vector3 = _find_goal(target_position, distance)
	var step: Vector3 = _planar(goal - global_position)
	var desired: Vector3 = step.normalized() * minf(FOLLOW_SPEED, step.length() * 5.2)
	velocity.x = move_toward(velocity.x, desired.x, 33.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, 33.0 * delta)
	velocity.y = -0.15 if is_on_floor() else maxf(velocity.y - 22.0 * delta, -18.0)
	if step.length_squared() > 0.035:
		var facing: float = atan2(-step.x, -step.z)
		global_rotation.y = lerp_angle(global_rotation.y, facing, minf(delta * 9.0, 1.0))
	var previous: Vector3 = global_position
	move_and_slide()
	var moved: bool = _planar(global_position - previous).length() > delta * 0.25
	_stall_time = 0.0 if moved or distance <= 2.8 else _stall_time + delta
	_catchup_delay = maxf(_catchup_delay - delta, 0.0)
	if _catchup_delay == 0.0 and (distance > 16.0 or _stall_time > 2.8 or global_position.y < -3.0):
		_catchup_delay = 0.35
		_try_catch_up(target_position)


func _record_trail(target_position: Vector3) -> void:
	if not _trail.is_empty():
		var movement: float = _trail.back().distance_to(target_position)
		if movement < TRAIL_STEP:
			return
		if movement > 3.0:
			_trail.clear()
	_trail.append(target_position)
	if _trail.size() > TRAIL_LIMIT:
		_trail.pop_front()


func _find_goal(target_position: Vector3, distance: float) -> Vector3:
	if distance <= FOLLOW_DISTANCE:
		return global_position
	var direction: Vector3 = _planar(target_position - global_position).normalized()
	var near_target: Vector3 = target_position - direction * FOLLOW_DISTANCE
	if _path_clear(near_target):
		return near_target
	# When a bench/wall blocks a straight path, use the newest reachable place
	# the player actually walked through. Older points carry the route around it.
	for index: int in range(_trail.size() - 1, -1, -1):
		var point: Vector3 = _trail[index]
		if _planar(point - target_position).length() < FOLLOW_DISTANCE:
			continue
		if _planar(point - global_position).length() < 0.20:
			continue
		if _path_clear(point):
			return point
	return global_position


func _path_clear(point: Vector3) -> bool:
	# Follow the target's elevation when checking ramps. A flat sweep would
	# mistake the rising floor for an obstacle before move_and_slide can climb it.
	var motion: Vector3 = point - global_position
	# The small lift keeps the body sweep from counting its own floor contact.
	var start := Transform3D(global_basis, global_position + Vector3.UP * 0.04)
	return not test_move(start, motion)


func _try_catch_up(target_position: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var away: Vector3 = _planar(global_position - target_position).normalized()
	if away.is_zero_approx():
		away = Vector3.BACK
	# Candidates stay separated from the player, have verified support, and fit
	# the companion collider. Try the old side of the player first.
	for angle: float in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
		var site: Vector3 = target_position + away.rotated(Vector3.UP, angle) * 2.25
		var ray := PhysicsRayQueryParameters3D.create(site + Vector3.UP, site + Vector3.DOWN * 1.6, 1)
		var floor_hit: Dictionary = space.intersect_ray(ray)
		if floor_hit.is_empty() or floor_hit.normal.y < 0.65:
			continue
		var floor_point: Vector3 = floor_hit.position
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = _body_shape
		query.collision_mask = 1
		query.transform.origin = floor_point + Vector3.UP * (BODY_CENTER + 0.07)
		if not space.intersect_shape(query, 1).is_empty():
			continue
		global_position = floor_point + Vector3.UP * 0.06
		velocity = Vector3.ZERO
		_stall_time = 0.0
		return


static func _planar(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)
