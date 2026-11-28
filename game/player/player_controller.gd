class_name PlayerController
extends CharacterBody3D
## Camera-relative keyboard controller. Foot origin; collision is world layer 1.

signal interaction_prompt_changed(text: String)
signal recovered_from_fall

@export var walking_speed: float = 5.0
@export var sprinting_speed: float = 8.2
@export var acceleration: float = 25.0
@export var braking: float = 32.0
@export var gravity: float = 24.0
@export var keyboard_orbit_speed: float = 1.9
@export var mouse_sensitivity: float = 0.004
@export var camera_distance: float = 5.2
@export var control_enabled: bool = true

var _visual: Node3D
var _camera_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _camera_yaw: float = 0.0
var _camera_pitch: float = -0.25
var _spawn_position: Vector3 = Vector3.ZERO
var _spawn_facing: float = 0.0
var _walk_phase: float = 0.0
var _current_interactable: Interactable
var _last_prompt: String = ""
var _interact_requested: bool = false
var _require_interact_release: bool = true
var _control_grace: float = 0.2


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(45.0)
	safe_margin = 0.01
	_spawn_position = global_position
	_spawn_facing = global_rotation.y
	_build_body()
	_build_camera()
	if control_enabled:
		_camera.make_current()


func _build_body() -> void:
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "BodyCollision"
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	var art_path: String = "res://characters/character_art.gd"
	if ResourceLoader.exists(art_path):
		var character_factory: Script = load(art_path)
		_visual = character_factory.call("create_person", "graduate", Color("c63d43")) as Node3D
	if _visual == null:
		_visual = _fallback_visual()
	_visual.name = "GraduateVisual"
	add_child(_visual)


func _fallback_visual() -> Node3D:
	# This temporary anonymous stand-in also permits isolated controller testing.
	var person: Node3D = Node3D.new()
	var torso: MeshInstance3D = MeshInstance3D.new()
	var torso_mesh: CapsuleMesh = CapsuleMesh.new()
	torso_mesh.radius = 0.3
	torso_mesh.height = 1.15
	torso.mesh = torso_mesh
	torso.position.y = 0.9
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.albedo_color = Color("c63d43")
	torso.material_override = red
	person.add_child(torso)
	var head: MeshInstance3D = MeshInstance3D.new()
	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	head.mesh = head_mesh
	head.position.y = 1.6
	var skin: StandardMaterial3D = StandardMaterial3D.new()
	skin.albedo_color = Color("d1a887")
	head.material_override = skin
	person.add_child(head)
	return person


func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	_camera_pivot.position.y = 1.55
	_camera_pivot.rotation = Vector3(_camera_pitch, _camera_yaw, 0.0)
	add_child(_camera_pivot)
	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "CameraCollisionArm"
	_spring_arm.spring_length = camera_distance
	_spring_arm.margin = 0.2
	_spring_arm.collision_mask = 1
	var camera_probe: SphereShape3D = SphereShape3D.new()
	camera_probe.radius = 0.2
	_spring_arm.shape = camera_probe
	_spring_arm.add_excluded_object(get_rid())
	_camera_pivot.add_child(_spring_arm)
	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.fov = 68.0
	_camera.near = 0.08
	_camera.far = 650.0
	_spring_arm.add_child(_camera)


func _unhandled_input(event: InputEvent) -> void:
	if not control_enabled or get_tree().paused or UI.is_gameplay_input_blocked():
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_camera_yaw -= event.relative.x * mouse_sensitivity * UI.camera_sensitivity
		_camera_pitch = clampf(_camera_pitch - event.relative.y * mouse_sensitivity * UI.camera_sensitivity, -0.8, 0.1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not event.is_echo():
		# GUI-handled Enter events never reach this method. A release latch also
		# prevents a held menu activation from interacting immediately on entry.
		if not _require_interact_release and _control_grace <= 0.0:
			_interact_requested = true
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if global_position.y < -8.0:
		teleport_to(_spawn_position, _spawn_facing)
		recovered_from_fall.emit()
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.15
	var direction: Vector3 = Vector3.ZERO
	if control_enabled and not UI.is_gameplay_input_blocked():
		_control_grace = maxf(_control_grace - delta, 0.0)
		if not Input.is_action_pressed("interact"):
			_require_interact_release = false
		_update_camera(delta)
		var movement: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		direction = Vector3(movement.x, 0.0, movement.y).rotated(Vector3.UP, _camera_pivot.global_rotation.y)
		var desired_speed: float = sprinting_speed if Input.is_action_pressed("sprint") else walking_speed
		var rate: float = acceleration if not direction.is_zero_approx() else braking
		velocity.x = move_toward(velocity.x, direction.x * desired_speed, rate * delta)
		velocity.z = move_toward(velocity.z, direction.z * desired_speed, rate * delta)
		_update_interaction()
	else:
		velocity.x = move_toward(velocity.x, 0.0, braking * delta)
		velocity.z = move_toward(velocity.z, 0.0, braking * delta)
		_interact_requested = false
	move_and_slide()
	_animate_visual(direction, delta)


func _update_camera(delta: float) -> void:
	var orbit: float = Input.get_axis("camera_left", "camera_right")
	_camera_yaw -= orbit * keyboard_orbit_speed * UI.camera_sensitivity * delta
	if Input.is_action_just_pressed("camera_reset"):
		_camera_yaw = _visual.rotation.y
		_camera_pitch = -0.25
	_camera_pivot.rotation = Vector3(_camera_pitch, _camera_yaw, 0.0)


func _animate_visual(direction: Vector3, delta: float) -> void:
	if not direction.is_zero_approx():
		var local_direction: Vector3 = direction.rotated(Vector3.UP, -global_rotation.y)
		var facing: float = atan2(-local_direction.x, -local_direction.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, facing, minf(12.0 * delta, 1.0))
	var planar_speed: float = Vector2(velocity.x, velocity.z).length()
	_walk_phase += planar_speed * delta * 2.0
	_visual.position.y = absf(sin(_walk_phase)) * minf(planar_speed * 0.006, 0.045)
	# Optional named joints let a richer art factory animate without changing
	# the controller's public contract; root bob works for all stand-ins.


func _update_interaction() -> void:
	_current_interactable = null
	var nearest_distance: float = INF
	for candidate: Node in get_tree().get_nodes_in_group("interactables"):
		if not candidate is Interactable:
			continue
		var interactable: Interactable = candidate as Interactable
		if not interactable.can_interact(self):
			continue
		var distance: float = global_position.distance_squared_to(interactable.global_position)
		if distance >= nearest_distance:
			continue
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 1.2,
			interactable.global_position + Vector3.UP * 0.8,
			1,
			[get_rid()]
		)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		nearest_distance = distance
		_current_interactable = interactable
	var prompt: String = ""
	if is_instance_valid(_current_interactable):
		prompt = _current_interactable.get_prompt()
	_publish_prompt(prompt)
	if _interact_requested:
		_interact_requested = false
		if is_instance_valid(_current_interactable):
			_current_interactable.interact(self)


func _publish_prompt(text: String) -> void:
	if text == _last_prompt:
		return
	_last_prompt = text
	interaction_prompt_changed.emit(text)
	UI.set_prompt(text)


func set_control_enabled(enabled: bool) -> void:
	control_enabled = enabled
	_interact_requested = false
	_require_interact_release = true
	_control_grace = 0.2
	if not enabled:
		velocity.x = 0.0
		velocity.z = 0.0
		_current_interactable = null
		_publish_prompt("")
	elif is_instance_valid(_camera):
		_camera.make_current()


func teleport_to(position: Vector3, facing: float = 0.0) -> void:
	global_position = position + Vector3.UP * 0.03
	global_rotation = Vector3(0.0, facing, 0.0)
	velocity = Vector3.ZERO
	_spawn_position = position
	_spawn_facing = facing
	_camera_yaw = 0.0
	_camera_pitch = -0.25
	if is_instance_valid(_camera_pivot):
		_camera_pivot.rotation = Vector3(_camera_pitch, _camera_yaw, 0.0)
	if is_instance_valid(_visual):
		_visual.rotation.y = 0.0
	_require_interact_release = true
	_control_grace = 0.2


func get_camera() -> Camera3D:
	return _camera
