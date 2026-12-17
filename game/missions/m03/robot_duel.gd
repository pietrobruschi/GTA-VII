extends Node3D
## Single staged pulse between the two robots, timed by the shared director.

const DURATION: float = 14.0
const SELECT_AT: float = 1.4
const EQUIP_AT: float = 5.5
const PULSE_AT: float = 8.6
const SHUTDOWN_AT: float = 9.0

var elapsed: float = 0.0
var pulse_fired: bool = false
var _equipped: bool = false
var _disabled: bool = false
var _near: Node3D
var _far: Node3D
var _panel: Control
var _camera: Camera3D
var _beam: MeshInstance3D
var _charge: MeshInstance3D
var _sparks: MultiMeshInstance3D
var _sound: AudioStreamPlayer
var _spark_origins: Array[Vector3] = []
var _impact: Vector3
var _quiz_position: Vector3
var _quiz_rotation: Quaternion

func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = 52.0
	add_child(_camera)
	_sound = AudioStreamPlayer.new()
	_sound.volume_db = -12.0
	add_child(_sound)
	set_process(false)

func frame_quiz(robot: Node3D) -> void:
	var at: Vector3 = robot.global_position
	_camera.global_position = at + Vector3(-1.0, 0.92, 3.65)
	_camera.look_at(at + Vector3(-1.5, 0.96, 0.0))
	_camera.make_current()

func begin(near_robot: Node3D, far_robot: Node3D, panel: Control) -> void:
	_near = near_robot
	_far = far_robot
	_panel = panel
	elapsed = 0.0
	pulse_fired = false
	_equipped = false
	_disabled = false
	_spark_origins.clear()
	_near.call("set_active", true)
	_far.call("set_active", true)
	frame_quiz(_near)
	_quiz_position = _camera.global_position
	_quiz_rotation = _camera.global_basis.get_rotation_quaternion()
	UI.set_subtitle("ROBOTTINO", "Attivazione riuscita.")
	_play_sweep(320.0, 780.0, 0.38)
	set_process(true)
	CinematicDirector.play(&"m03_duel", DURATION)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= SELECT_AT and elapsed < EQUIP_AT:
		_panel.call("show_selector", (elapsed - SELECT_AT) / (EQUIP_AT - SELECT_AT))
		UI.set_subtitle("", "")
	if elapsed >= EQUIP_AT and not _equipped:
		_equipped = true
		_panel.call("close_panel")
		_near.call("set_blaster_visible", true)
		_near.call("aim_at", _far.global_position + Vector3.UP)
		_make_charge()
		UI.set_subtitle("ROBOTTINO", "Emettitore carico. Bersaglio: Tiago.")
		_play_sweep(480.0, 850.0, 0.28)
	if _equipped:
		_update_camera()
		if not pulse_fired:
			_charge.global_position = _near.call("muzzle_position")
			var strength: float = smoothstep(EQUIP_AT, PULSE_AT, elapsed)
			_charge.scale = Vector3.ONE * (0.32 + strength * 0.75 + sin(elapsed * 12.0) * 0.05)
	if elapsed >= PULSE_AT and not pulse_fired:
		pulse_fired = true
		_charge.hide()
		_impact = _far.global_position + Vector3.UP * 1.12
		_make_pulse(_near.call("muzzle_position"), _impact)
		UI.set_subtitle("ROBOTTINO", "Impulso!")
		_play_sweep(850.0, 105.0, 0.42)
	if pulse_fired:
		var age: float = elapsed - PULSE_AT
		_beam.visible = age < 0.38
		_update_sparks(age)
	if elapsed >= SHUTDOWN_AT and not _disabled:
		_disabled = true
		_far.call("set_disabled", true)
		UI.set_subtitle("TIAGO", "Spegnimento imprevisto…")
		_play_sweep(290.0, 58.0, 0.56)
	elif elapsed >= 11.5:
		UI.set_subtitle("ROBOTTINO", "Da adesso vengo con te.")

func _update_camera() -> void:
	var midpoint: Vector3 = _near.global_position.lerp(_far.global_position, 0.5)
	var wide: Vector3 = midpoint + Vector3(3.6, 2.1, 3.15)
	var focus: Vector3 = midpoint + Vector3.UP * 0.97
	var reveal: float = smoothstep(EQUIP_AT, EQUIP_AT + 1.1, elapsed)
	_camera.global_position = _quiz_position.lerp(wide, reveal)
	_camera.look_at(focus)
	var wide_rotation: Quaternion = _camera.global_basis.get_rotation_quaternion()
	_camera.global_basis = Basis(_quiz_rotation.slerp(wide_rotation, reveal))
	# Hold both robots in one shot throughout charging, the shot and the impact.
	# The aftermath cuts closer to Tiago, then returns to the surviving pair.
	if elapsed >= SHUTDOWN_AT + 0.65 and elapsed < 11.5:
		var close_blend: float = smoothstep(SHUTDOWN_AT + 0.65, SHUTDOWN_AT + 1.25, elapsed)
		var close: Vector3 = _far.global_position + Vector3(1.7, 1.7, 2.65)
		_camera.global_position = wide.lerp(close, close_blend)
		_camera.look_at(focus.lerp(_far.global_position + Vector3.UP * 0.95, close_blend))

func _make_charge() -> void:
	_charge = MeshInstance3D.new()
	_charge.name = "EmitterCharge"
	var orb := SphereMesh.new()
	orb.radius = 0.12
	orb.height = 0.24
	orb.radial_segments = 12
	orb.rings = 6
	_charge.mesh = orb
	_charge.material_override = _glow(Color("82e4f0"))
	_charge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_charge)

func apply_final_pose(near_robot: Node3D, far_robot: Node3D, panel: Control) -> void:
	set_process(false)
	panel.call("close_panel")
	near_robot.call("set_active", true)
	near_robot.call("set_blaster_visible", false)
	far_robot.call("set_disabled", true)
	if is_instance_valid(_beam):
		_beam.hide()
	if is_instance_valid(_charge):
		_charge.hide()
	if is_instance_valid(_sparks):
		_sparks.hide()
	_sound.stop()
	_sound.stream = null

func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material

func _make_pulse(from: Vector3, to: Vector3) -> void:
	var travel: Vector3 = to - from
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.048
	mesh.bottom_radius = 0.073
	mesh.height = travel.length()
	mesh.radial_segments = 8
	_beam = MeshInstance3D.new()
	_beam.mesh = mesh
	_beam.material_override = _glow(Color("fff3a5"))
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_beam.global_position = (from + to) * 0.5
	_beam.basis = Basis(Quaternion(Vector3.UP, travel.normalized()))

	var shards := MultiMesh.new()
	shards.transform_format = MultiMesh.TRANSFORM_3D
	var spark := BoxMesh.new()
	spark.size = Vector3(0.055, 0.11, 0.055)
	shards.mesh = spark
	shards.instance_count = 21
	shards.custom_aabb = AABB(_impact - Vector3.ONE * 3.0, Vector3.ONE * 6.0)
	_sparks = MultiMeshInstance3D.new()
	_sparks.multimesh = shards
	_sparks.material_override = _glow(Color("ffad54"))
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3017
	for index: int in range(shards.instance_count):
		_spark_origins.append(Vector3(rng.randf_range(-2.4, 2.4), rng.randf_range(0.5, 3.5), rng.randf_range(-1.9, 1.9)))

func _update_sparks(age: float) -> void:
	_sparks.visible = age < 0.78
	if not _sparks.visible:
		return
	var size: float = 1.0 - smoothstep(0.15, 0.78, age)
	for index: int in range(_spark_origins.size()):
		var offset: Vector3 = _spark_origins[index] * age - Vector3.UP * 3.1 * age * age
		var at: Vector3 = _impact + offset
		at.y = maxf(at.y, 0.06)
		var orientation := Basis(Vector3(0.4, 0.3, 0.8).normalized(), float(index) + age * 10.0)
		_sparks.multimesh.set_instance_transform(index, Transform3D(orientation.scaled(Vector3.ONE * size), at))

func _play_sweep(start: float, finish: float, duration: float) -> void:
	const RATE: int = 22050
	var count: int = roundi(duration * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for index: int in range(count):
		var ratio: float = float(index) / count
		phase += TAU * lerpf(start, finish, ratio) / RATE
		var envelope: float = minf(ratio * 24.0, 1.0) * pow(1.0 - ratio, 1.6)
		var sample: float = (sin(phase) + sin(phase * 2.0) * 0.22) * envelope * 0.5
		data.encode_s16(index * 2, roundi(sample * 32767.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = data
	_sound.stop()
	_sound.stream = clip
	_sound.play()
