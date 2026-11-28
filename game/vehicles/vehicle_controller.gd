class_name VehicleController
extends CharacterBody3D
## Deliberately simple, original arcade car. No rigid-body simulation or combat.

signal distance_advanced(metres: float)

@export var maximum_speed: float = 22.0
@export var reverse_speed: float = 6.0
@export var acceleration: float = 15.0
@export var braking: float = 26.0
@export var steering_speed: float = 1.25
var control_enabled: bool = false
var speed: float = 0.0
var _camera: Camera3D
var _camera_arm: SpringArm3D
var _wheels: Array[MeshInstance3D] = []
var _driver_door: Node3D
var _safe_position: Vector3
var _safe_facing: float = 0.0


func _ready() -> void:
	add_to_group("vehicle")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(40.0)
	safe_margin = 0.015
	_safe_position = global_position
	_build_car()
	_build_camera()


func _material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	return material


func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance


func _build_car() -> void:
	var collision: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.8, 1.4, 3.6)
	collision.shape = box
	collision.position.y = 0.75
	add_child(collision)
	_box(self, Vector3(0, 0.68, 0), Vector3(1.85, 0.62, 3.7), Color("277e89"))
	_box(self, Vector3(0, 1.15, 0.2), Vector3(1.55, 0.65, 1.85), Color("e8d8ad"))
	_box(self, Vector3(0, 1.45, 0.2), Vector3(1.69, 0.1, 1.95), Color("f6e9c6"))
	_box(self, Vector3(0, 1.17, -0.75), Vector3(1.32, 0.43, 0.04), Color("344c5a"))
	_box(self, Vector3(0, 1.17, 1.15), Vector3(1.32, 0.43, 0.04), Color("344c5a"))
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(side * 0.79, 1.16, 0.2), Vector3(0.025, 0.42, 1.45), Color("405c66"))
		_box(self, Vector3(side * 0.63, 0.78, -1.87), Vector3(0.42, 0.2, 0.05), Color("fff3bb"))
		_box(self, Vector3(side * 0.65, 0.77, 1.87), Vector3(0.35, 0.15, 0.05), Color("d76854"))
		for z: float in [-1.15, 1.17]:
			var wheel: MeshInstance3D = MeshInstance3D.new()
			var cylinder: CylinderMesh = CylinderMesh.new()
			cylinder.top_radius = 0.34
			cylinder.bottom_radius = 0.34
			cylinder.height = 0.2
			cylinder.radial_segments = 12
			wheel.mesh = cylinder
			wheel.material_override = _material(Color("27343b"))
			wheel.position = Vector3(side * 0.94, 0.36, z)
			wheel.rotation.z = PI / 2.0
			add_child(wheel)
			_wheels.append(wheel)
			var hub: MeshInstance3D = wheel.duplicate() as MeshInstance3D
			hub.scale = Vector3(0.56, 1.08, 0.56)
			hub.material_override = _material(Color("c5c6b5"))
			add_child(hub)
	_box(self, Vector3(0, 0.48, -1.9), Vector3(1.85, 0.15, 0.12), Color("d7d4c1"))
	_box(self, Vector3(0, 0.48, 1.9), Vector3(1.85, 0.15, 0.12), Color("d7d4c1"))
	_box(self, Vector3(0, 0.7, 1.935), Vector3(0.7, 0.2, 0.025), Color("f5e9c7"))
	_driver_door = Node3D.new()
	_driver_door.name = "DriverDoor"
	_driver_door.position = Vector3(-0.95, 0.7, -0.65)
	add_child(_driver_door)
	_box(_driver_door, Vector3(0, 0, 0.65), Vector3(0.08, 0.55, 1.3), Color("338d94"))


func _build_camera() -> void:
	var pivot: Node3D = Node3D.new()
	pivot.name = "ChasePivot"
	pivot.position.y = 1.5
	pivot.rotation.x = -0.21
	add_child(pivot)
	_camera_arm = SpringArm3D.new()
	_camera_arm.name = "CameraCollisionArm"
	_camera_arm.spring_length = 7.5
	_camera_arm.margin = 0.2
	_camera_arm.collision_mask = 1
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 0.25
	_camera_arm.shape = sphere
	_camera_arm.add_excluded_object(get_rid())
	pivot.add_child(_camera_arm)
	_camera = Camera3D.new()
	_camera.name = "VehicleCamera"
	_camera.fov = 70.0
	_camera.near = 0.1
	_camera.far = 650.0
	_camera_arm.add_child(_camera)


func _physics_process(delta: float) -> void:
	if not control_enabled:
		return
	if global_position.y < -8.0:
		reset_to(_safe_position, _safe_facing)
	var throttle: float = 0.0
	var steer: float = 0.0
	if not UI.is_gameplay_input_blocked():
		throttle = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_left", "move_right")
	if throttle > 0.0:
		speed = move_toward(speed, maximum_speed, (braking if speed < 0.0 else acceleration) * delta)
	elif throttle < 0.0:
		speed = move_toward(speed, -reverse_speed, (braking if speed > 0.0 else acceleration) * delta)
	else:
		speed = move_toward(speed, 0.0, 7.0 * delta)
	if absf(speed) > 0.3:
		var steering_factor: float = clampf(absf(speed) / maximum_speed, 0.15, 1.0)
		rotation.y -= steer * steering_speed * steering_factor * signf(speed) * delta
	var before: Vector3 = global_position
	var direction: Vector3 = -global_basis.z
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = -0.3 if is_on_floor() else velocity.y - 25.0 * delta
	move_and_slide()
	var distance: float = Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if distance > 0.001:
		distance_advanced.emit(distance)
	# A wall drains commanded speed, so releasing the steering key is enough
	# to recover from a glancing scrape; R always provides a deterministic reset.
	if is_on_wall() and distance < absf(speed) * delta * 0.25:
		speed = move_toward(speed, 0.0, 55.0 * delta)
	for wheel: MeshInstance3D in _wheels:
		wheel.rotate_object_local(Vector3.UP, speed * delta / 0.34)
	_camera.fov = lerpf(_camera.fov, 70.0 + absf(speed) * 0.18, minf(2.0 * delta, 1.0))


func set_control_enabled(enabled: bool) -> void:
	control_enabled = enabled
	if not enabled:
		speed = 0.0
		velocity = Vector3.ZERO
	elif is_instance_valid(_camera):
		_camera.make_current()


func reset_to(position: Vector3, facing: float = 0.0) -> void:
	global_position = position + Vector3.UP * 0.08
	global_rotation = Vector3(0.0, facing, 0.0)
	speed = 0.0
	velocity = Vector3.ZERO
	_safe_position = position
	_safe_facing = facing
	reset_physics_interpolation()


func set_driver_door_open(open: bool) -> void:
	if is_instance_valid(_driver_door):
		_driver_door.rotation.y = -0.95 if open else 0.0


func get_camera() -> Camera3D:
	return _camera
