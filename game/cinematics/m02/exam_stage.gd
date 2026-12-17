class_name ExamStage
extends Node3D
## Original, fixed-camera classroom and a seated first-person comic examination.
## The mission owns routing, timing completion and skip; this node owns only art.

signal meow_requested

const EXAM_SECONDS: float = 13.0
const EYE_POSITION := Vector3(0, 1.30, 1.95)
const OWN_PAPER := Vector3(0, 0.827, 1.04)
const FRIEND_PAPER := Vector3(-1.6, 0.827, 1.04)
const QUESTION_TEXT: String = "AUTOMATICA · PROVA SCRITTA\n\n1. G(s) = 2 / [s (s + 1)]\n   Discutere la stabilità in anello chiuso.\n\n2. Tracciare il diagramma di Bode.\n\n3. Progettare un regolatore PI."
const ANSWER_TEXT: String = "1. 1 + K G(s) = 0\n   s² + s + 2K = 0\n   K > 0: poli nel semipiano sinistro\n\n2. |G(jω)|dB = 20 log |G(jω)|\n   fase = -90° - atan(ω)\n\n3. C(s) = Kp + Ki / s\n   T(s) = C(s)G(s) / [1 + C(s)G(s)]"

var exam_camera: Camera3D
var exam_elapsed: float = 0.0
var exam_phase: StringName = &"overview"
var written_characters: int = 0
var recruited_friend_id: String = "gabri"
var _overview: Camera3D
var _exam_active: bool = false
var _exam_finished: bool = false
var _confused_cue: bool = false
var _satisfied_cue: bool = false
var _materials: Dictionary = {}
var _rounded_meshes: Dictionary = {}
var _static_meshes: Array[MeshInstance3D] = []
var _hands: Node3D
var _writing_hand: Node3D
var _writing_hand_rest := Vector3(0.19, 0.869, 1.18)
var _answers: Label3D
var _friend_name: Label3D
var _friend_portrait: MeshInstance3D
var _friend_portrait_material: StandardMaterial3D
var _student_models: Array[Node3D] = []
var _professor: Node3D


func _ready() -> void:
	name = "ExamStage"
	_build_lighting()
	_build_room()
	_build_furniture()
	_build_board()
	_build_people()
	_build_exam_objects()
	_build_cameras()
	_batch_static_geometry()
	reset_to_overview()


func _process(delta: float) -> void:
	if not _exam_active:
		return
	var before: float = exam_elapsed
	seek_exam(minf(exam_elapsed + delta, EXAM_SECONDS))
	if before < 4.0 and exam_elapsed >= 4.0 and not _confused_cue:
		_confused_cue = true
		meow_requested.emit()
	if before < 12.65 and exam_elapsed >= 12.65 and not _satisfied_cue:
		_satisfied_cue = true
		meow_requested.emit()


func get_overview_camera() -> Camera3D:
	return _overview


func start_exam(friend_ids: Array[String], portraits: Dictionary = {}) -> void:
	_exam_active = true
	_exam_finished = false
	_confused_cue = false
	_satisfied_cue = false
	recruited_friend_id = friend_ids[0] if not friend_ids.is_empty() else "gabri"
	_friend_name.text = {"gabri": "gabri", "mich": "michael", "sam": "samu"}.get(recruited_friend_id, recruited_friend_id)
	var portrait: Texture2D = portraits.get(recruited_friend_id) as Texture2D
	_friend_portrait_material.albedo_texture = portrait
	_friend_portrait.visible = portrait != null
	if portrait != null:
		var aspect: float = float(portrait.get_width()) / maxf(float(portrait.get_height()), 1.0)
		var picture: QuadMesh = _friend_portrait.mesh as QuadMesh
		picture.size = Vector2(minf(0.16, 0.18 * aspect), minf(0.18, 0.16 / aspect))
	_hands.show()
	exam_camera.make_current()
	seek_exam(0.0)


func seek_exam(seconds: float) -> void:
	exam_elapsed = clampf(seconds, 0.0, EXAM_SECONDS)
	_apply_exam_pose(exam_elapsed)


func finish_exam() -> void:
	if _exam_finished:
		return
	_exam_finished = true
	_exam_active = false
	seek_exam(EXAM_SECONDS)
	exam_phase = &"finished"
	if not _satisfied_cue:
		_satisfied_cue = true
		meow_requested.emit()


func reset_to_overview() -> void:
	_exam_active = false
	_exam_finished = false
	_confused_cue = false
	_satisfied_cue = false
	exam_elapsed = 0.0
	exam_phase = &"overview"
	written_characters = 0
	if is_instance_valid(_hands):
		_hands.hide()
	if is_instance_valid(_answers):
		_answers.text = ""
	if is_instance_valid(_overview):
		_overview.make_current()


func _apply_exam_pose(t: float) -> void:
	var target := Vector3(0, 1.06, -4.7)
	var fov: float = 64.0
	var lean := Vector3.ZERO
	if t < 3.0:
		exam_phase = &"begin"
		var blend: float = smoothstep(0.2, 2.8, t)
		target = target.lerp(OWN_PAPER + Vector3(0, 0.0, -0.07), blend * 0.40)
	elif t < 5.5:
		exam_phase = &"struggle"
		var blend: float = smoothstep(3.0, 3.9, t)
		target = Vector3(0, 1.06, -4.7).lerp(OWN_PAPER + Vector3(0, 0, -0.07), 0.40).lerp(OWN_PAPER, blend)
		fov = lerpf(64.0, 53.0, blend)
	elif t < 9.0:
		exam_phase = &"friend"
		var blend: float = smoothstep(5.5, 6.8, t)
		target = OWN_PAPER.lerp(FRIEND_PAPER + Vector3(0, 0, -0.05), blend)
		fov = lerpf(53.0, 39.0, blend)
		lean.x = -0.075 * blend
	else:
		exam_phase = &"copy"
		var blend: float = smoothstep(9.0, 9.65, t)
		target = (FRIEND_PAPER + Vector3(0, 0, -0.05)).lerp(OWN_PAPER, blend)
		fov = lerpf(39.0, 53.0, blend)
		lean.x = -0.075 * (1.0 - blend)
		# A quick upward glance checks the anonymous supervising lecturer.
		var glance: float = smoothstep(11.9, 12.2, t) * (1.0 - smoothstep(12.45, 12.8, t))
		target = target.lerp(Vector3(2.6, 1.68, -5.2), glance)
	var breathing := Vector3(sin(t * 1.4) * 0.006, sin(t * 2.0) * 0.006, 0)
	exam_camera.position = EYE_POSITION + lean + breathing
	exam_camera.look_at(to_global(target), Vector3.UP)
	exam_camera.fov = fov
	var tapping: float = 1.0 if t >= 3.0 and t < 5.5 else 0.0
	var copying: float = 1.0 if t >= 9.0 and t < 12.8 else 0.0
	_writing_hand.position = _writing_hand_rest + Vector3(
		copying * sin(t * 24.0) * 0.027,
		tapping * absf(sin(t * 13.0)) * 0.015 + copying * 0.003,
		copying * (sin(t * 4.0) * 0.022 - 0.06))
	_writing_hand.rotation = Vector3(tapping * sin(t * 13.0) * 0.07, 0, copying * sin(t * 16.0) * 0.055)
	written_characters = int(clampf((t - 9.25) / 3.15, 0.0, 1.0) * ANSWER_TEXT.length())
	_answers.text = ANSWER_TEXT.left(written_characters)


func _plain(color: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s:%.2f:%.2f" % [color.to_html(), roughness, metallic]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		material.metallic = metallic
		_materials[key] = material
	return _materials[key] as StandardMaterial3D


func _surface(role: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var result: StandardMaterial3D = PBRLibrary.material(role, tint)
	return result if result != null else _plain(tint)


func _rounded_box(size: Vector3, radius: float = 0.035) -> ArrayMesh:
	var key: String = "%s:%.3f" % [str(size), radius]
	if _rounded_meshes.has(key):
		return _rounded_meshes[key] as ArrayMesh
	var bevel: float = minf(radius, minf(size.x, size.z) * 0.48)
	var points: Array[Vector2] = []
	for corner: int in range(4):
		var center := Vector2((1.0 if corner in [0, 3] else -1.0) * (size.x * 0.5 - bevel), (1.0 if corner < 2 else -1.0) * (size.z * 0.5 - bevel))
		for sample: int in range(5):
			var angle: float = float(corner) * PI * 0.5 + float(sample) * PI * 0.125
			points.append(center + Vector2(cos(angle), sin(angle)) * bevel)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(points.size()):
		var a: Vector2 = points[index]
		var b: Vector2 = points[(index + 1) % points.size()]
		var top_a := Vector3(a.x, size.y * 0.5, a.y)
		var top_b := Vector3(b.x, size.y * 0.5, b.y)
		var bottom_a := Vector3(a.x, -size.y * 0.5, a.y)
		var bottom_b := Vector3(b.x, -size.y * 0.5, b.y)
		_triangle(surface, Vector3(0, size.y * 0.5, 0), top_a, top_b, Vector3.UP)
		_triangle(surface, Vector3(0, -size.y * 0.5, 0), bottom_b, bottom_a, Vector3.DOWN)
		var normal := Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5).normalized()
		_triangle(surface, top_a, bottom_a, bottom_b, normal)
		_triangle(surface, top_a, bottom_b, top_b, normal)
	surface.generate_tangents()
	var mesh: ArrayMesh = surface.commit()
	_rounded_meshes[key] = mesh
	return mesh


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var vertices: Array[Vector3] = [a, b, c]
	if (b - a).cross(c - a).dot(normal) > 0.0:
		vertices = [a, c, b]
	for point: Vector3 in vertices:
		surface.set_normal(normal)
		if absf(normal.y) > 0.65:
			surface.set_uv(Vector2(point.x, point.z))
		elif absf(normal.x) > 0.65:
			surface.set_uv(Vector2(point.z, -point.y))
		else:
			surface.set_uv(Vector2(point.x, -point.y))
		surface.add_vertex(point)


func _box(label: String, at: Vector3, size: Vector3, material: Material, rounded: bool = false, parent: Node3D = null, is_static: bool = true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = _rounded_box(size) if rounded else PBRLibrary.metric_box(size, at)
	instance.material_override = material
	instance.position = at
	(parent if parent != null else self).add_child(instance)
	if is_static:
		_static_meshes.append(instance)
	return instance


func _tube(label: String, a: Vector3, b: Vector3, radius: float, material: Material, parent: Node3D = null, is_static: bool = true) -> MeshInstance3D:
	var primitive := CylinderMesh.new()
	primitive.top_radius = radius
	primitive.bottom_radius = radius
	primitive.height = a.distance_to(b)
	primitive.radial_segments = 12
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = PBRLibrary.metric_cylinder(primitive)
	mesh.material_override = material
	mesh.position = (a + b) * 0.5
	mesh.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	(parent if parent != null else self).add_child(mesh)
	if is_static:
		_static_meshes.append(mesh)
	return mesh


func _sphere(label: String, at: Vector3, scale_value: Vector3, material: Material, parent: Node3D, is_static: bool = false) -> MeshInstance3D:
	var primitive := SphereMesh.new()
	primitive.radius = 1.0
	primitive.height = 2.0
	primitive.radial_segments = 16
	primitive.rings = 8
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = primitive
	mesh.material_override = material
	mesh.position = at
	mesh.scale = scale_value
	parent.add_child(mesh)
	if is_static:
		_static_meshes.append(mesh)
	return mesh


func _label(text: String, at: Vector3, size: int = 38, pixel: float = 0.003) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.font_size = size
	label.pixel_size = pixel
	label.modulate = Color("e4e6d8")
	label.outline_size = 0
	label.shaded = true
	add_child(label)
	return label


func _paper_text(text: String, at: Vector3, font_size: int = 30, pixel: float = 0.00054) -> Label3D:
	var label: Label3D = _label(text, at, font_size, pixel)
	label.rotation.x = -PI / 2.0
	label.modulate = Color("17242c")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return label


func _build_lighting() -> void:
	var environment := WorldEnvironment.new()
	environment.name = "ClassroomDaylight"
	var settings := Environment.new()
	settings.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	if ResourceLoader.exists("res://assets/materials/outdoor_sky.tres"):
		sky.sky_material = load("res://assets/materials/outdoor_sky.tres")
	else:
		var procedural := ProceduralSkyMaterial.new()
		procedural.sky_top_color = Color("6797bd")
		procedural.sky_horizon_color = Color("d5dfdf")
		sky.sky_material = procedural
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	settings.sky = sky
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	settings.ambient_light_energy = 0.55
	settings.ambient_light_sky_contribution = 1.0
	settings.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	settings.tonemap_mode = Environment.TONE_MAPPER_ACES if RenderingServer.get_current_rendering_method() != "gl_compatibility" else Environment.TONE_MAPPER_LINEAR
	environment.environment = settings
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.name = "WindowSun"
	sun.rotation_degrees = Vector3(-38, -60, 0)
	sun.light_color = Color("fff3dc")
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30
	sun.shadow_bias = 0.04
	add_child(sun)
	GraphicsQuality.apply(get_viewport(), settings, sun)
	sun.directional_shadow_max_distance = 30
	for z: float in [-3.0, 3.0]:
		var fill := OmniLight3D.new()
		fill.name = "WindowFillFront" if z < 0 else "WindowFillBack"
		fill.position = Vector3(-5.4, 2.7, z)
		fill.light_color = Color("d5e9f4")
		fill.light_energy = 0.45
		fill.omni_range = 11
		fill.omni_attenuation = 1.6
		fill.shadow_enabled = false
		add_child(fill)


func _build_room() -> void:
	var floor_material: StandardMaterial3D = _surface("concrete", Color("a9aba4")).duplicate() as StandardMaterial3D
	floor_material.roughness = 0.62
	var plaster: StandardMaterial3D = _surface("plaster", Color("e5e3d8"))
	var frame: StandardMaterial3D = _plain(Color("e2e4df"), 0.55, 0.25)
	_box("TerrazzoFloor", Vector3(0, -0.08, 0.5), Vector3(15, 0.16, 13.6), floor_material)
	_box("Ceiling", Vector3(0, 4.5, 0.5), Vector3(15, 0.18, 13.6), plaster)
	_box("FrontWall", Vector3(0, 2.2, -6.2), Vector3(15, 4.6, 0.24), plaster)
	_box("RightWall", Vector3(7.5, 2.2, 0.5), Vector3(0.2, 4.6, 13.6), plaster)
	_box("BackWall", Vector3(0, 2.2, 7.2), Vector3(15, 4.6, 0.2), plaster)
	# Window openings are real gaps, rather than glass pasted onto a solid wall.
	_box("WindowSillWall", Vector3(-7.5, 0.43, 0.5), Vector3(0.24, 0.86, 13.6), plaster)
	_box("WindowHeaderWall", Vector3(-7.5, 4.15, 0.5), Vector3(0.24, 0.75, 13.6), plaster)
	for z: float in [-6.1, -2.75, 0.6, 3.95, 7.1]:
		_box("WindowPier", Vector3(-7.5, 2.2, z), Vector3(0.32, 3.6, 0.24), plaster)
	var glass := _plain(Color(0.60, 0.78, 0.88, 0.12), 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for z: float in [-4.425, -1.075, 2.275, 5.625]:
		var pane := _box("WindowGlass", Vector3(-7.46, 2.30, z), Vector3(0.025, 2.8, 3.03), glass)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for y: float in [0.9, 2.2, 3.7]:
			_box("WindowHorizontalFrame", Vector3(-7.36, y, z), Vector3(0.12, 0.06, 3.14), frame)
		_box("WindowMullion", Vector3(-7.34, 2.3, z), Vector3(0.11, 2.8, 0.065), frame)
		_box("DeepWindowSill", Vector3(-7.22, 0.88, z), Vector3(0.62, 0.12, 3.2), frame, true)
		for section: int in range(14):
			_box("RadiatorFin", Vector3(-7.14, 0.39, z - 1.17 + section * 0.18), Vector3(0.12, 0.6, 0.08), frame, true)
	# A quiet, original courtyard silhouette outside the windows.
	var outside := _surface("plaster", Color("c8c0ab"))
	_box("CourtyardBuilding", Vector3(-17, 4.5, -0.5), Vector3(1.0, 9.0, 25), outside)
	for z: int in range(-10, 12, 3):
		for y: float in [2.4, 5.2, 8.0]:
			_box("CourtyardWindow", Vector3(-16.46, y, z), Vector3(0.035, 1.8, 1.1), _plain(Color("526e7b"), 0.32))
	var skirting: StandardMaterial3D = _surface("wood", Color("68665d"))
	_box("FrontSkirting", Vector3(0, 0.12, -6.03), Vector3(15, 0.23, 0.08), skirting)
	_box("RightSkirting", Vector3(7.36, 0.12, 0.5), Vector3(0.08, 0.23, 13.2), skirting)
	_box("DoorLeaf", Vector3(7.36, 1.2, 5.1), Vector3(0.08, 2.4, 1.1), _surface("wood", Color("9c8870")), true)
	_tube("DoorHandle", Vector3(7.26, 1.1, 4.85), Vector3(7.26, 1.1, 5.1), 0.025, _plain(Color("b5b8b2"), 0.25, 0.8))
	var fixture: StandardMaterial3D = _plain(Color("f4f1de"), 0.4)
	fixture.emission_enabled = true
	fixture.emission = Color("e5e4ce")
	fixture.emission_energy_multiplier = 0.6
	for z: float in [-3.4, 0.2, 3.8]:
		for x: float in [-3.0, 3.0]:
			_tube("FixtureCable", Vector3(x, 4.4, z), Vector3(x, 3.95, z), 0.008, _plain(Color("586069")))
			_box("LinearLightHousing", Vector3(x, 3.91, z), Vector3(2.2, 0.11, 0.24), frame, true)
			_box("LinearLightDiffuser", Vector3(x, 3.84, z), Vector3(2.05, 0.025, 0.18), fixture, true)


func _desk(at: Vector3) -> void:
	var oak: StandardMaterial3D = _surface("wood", Color("bea17c"))
	var steel: StandardMaterial3D = _plain(Color("555e63"), 0.48, 0.55)
	_box("RoundedOakDesktop", at + Vector3(0, 0.78, 0), Vector3(1.40, 0.065, 0.88), oak, true)
	for side: float in [-1.0, 1.0]:
		_tube("DeskLeg", at + Vector3(side * 0.57, 0.03, -0.32), at + Vector3(side * 0.57, 0.75, -0.32), 0.023, steel)
		_tube("DeskLeg", at + Vector3(side * 0.57, 0.03, 0.32), at + Vector3(side * 0.57, 0.75, 0.32), 0.023, steel)
		_tube("DeskSideRail", at + Vector3(side * 0.57, 0.32, -0.32), at + Vector3(side * 0.57, 0.32, 0.32), 0.017, steel)
	_tube("DeskBrace", at + Vector3(-0.57, 0.66, -0.32), at + Vector3(0.57, 0.66, -0.32), 0.018, steel)
	var chair_at: Vector3 = at + Vector3(0, 0, 0.83)
	var seat: StandardMaterial3D = _surface("wood", Color("8b7259"))
	_box("CurvedChairSeat", chair_at + Vector3(0, 0.46, 0), Vector3(0.48, 0.06, 0.47), seat, true)
	var back: MeshInstance3D = _box("RoundedChairBack", chair_at + Vector3(0, 0.88, 0.22), Vector3(0.49, 0.055, 0.4), seat, true)
	back.rotation.x = PI * 0.5 - 0.09
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.16, 0.17]:
			_tube("ChairTubularLeg", chair_at + Vector3(side * 0.18, 0.02, z), chair_at + Vector3(side * 0.18, 0.46, z), 0.017, steel)
		_tube("ChairBackUpright", chair_at + Vector3(side * 0.18, 0.35, 0.19), chair_at + Vector3(side * 0.18, 1.03, 0.25), 0.016, steel)


func _build_furniture() -> void:
	for row: int in range(5):
		for column: int in range(7):
			var at := Vector3(-4.8 + column * 1.6, 0, -2.95 + row * 2.10)
			_desk(at)
			if not (row == 2 and column in [2, 3]):
				_box("StudentNotebook", at + Vector3(-0.13, 0.822, -0.04), Vector3(0.30, 0.014, 0.40), _plain(Color("e7e5d7")), true)
				if (row + column) % 4 == 0:
					_box("ClosedControlTextbook", at + Vector3(0.32, 0.838, -0.13), Vector3(0.27, 0.048, 0.35), _plain(Color("416b78")), true)
	_box("LecturerPlatform", Vector3(0, 0.08, -4.75), Vector3(9.0, 0.16, 2.25), _surface("wood", Color("938671")), true)
	_box("LecturerDesktop", Vector3(0.2, 0.99, -4.7), Vector3(2.4, 0.09, 0.95), _surface("wood", Color("a68c68")), true)
	for x: float in [-0.78, 1.18]:
		_box("LecturerPedestal", Vector3(x, 0.56, -4.7), Vector3(0.38, 0.80, 0.73), _plain(Color("596970")), true)
	_box("LecturerModestyPanel", Vector3(0.2, 0.66, -5.03), Vector3(1.8, 0.58, 0.04), _surface("wood", Color("a68c68")))
	var laptop: StandardMaterial3D = _plain(Color("3e4b54"), 0.45, 0.35)
	_box("LaptopKeyboard", Vector3(-0.33, 1.055, -4.6), Vector3(0.48, 0.025, 0.33), laptop, true)
	var lid: MeshInstance3D = _box("LaptopLid", Vector3(-0.33, 1.22, -4.77), Vector3(0.48, 0.31, 0.025), laptop, true)
	lid.rotation.x = -0.18
	_box("LecturerNotes", Vector3(0.57, 1.045, -4.53), Vector3(0.33, 0.012, 0.42), _plain(Color("eee9d9")), true)
	for index: int in range(3):
		_box("StackedTextbook", Vector3(0.85, 1.065 + index * 0.045, -4.86), Vector3(0.28, 0.04, 0.33), _plain([Color("a45c4e"), Color("55777b"), Color("c3a86f")][index]), true)


func _line(a: Vector3, b: Vector3, thickness: float, color: Color) -> void:
	_tube("ChalkStroke", a, b, thickness, _plain(color))


func _feedback_loop(at: Vector3, scale_value: float, color: Color, on_paper: bool = false) -> Node3D:
	# One drawing serves the chalkboard and both papers. Local +Y is the top
	# of the diagram; rotating the entire drawing lays it flat on a desk.
	var diagram := Node3D.new()
	diagram.name = "BoardNegativeFeedback"
	if on_paper:
		diagram.name = "PaperNegativeFeedbackFriend" if at.x < -0.8 else "PaperNegativeFeedbackOwn"
	diagram.position = at
	diagram.scale = Vector3.ONE * scale_value
	if on_paper:
		diagram.rotation.x = -PI / 2.0
	add_child(diagram)
	var ink: StandardMaterial3D = _plain(color)
	var paths: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-3.0, 0), Vector2(-2.44, 0)]),
		PackedVector2Array([Vector2(-2.16, 0), Vector2(-1.62, 0)]),
		PackedVector2Array([Vector2(-0.72, 0), Vector2(-0.05, 0)]),
		PackedVector2Array([Vector2(1.05, 0), Vector2(2.42, 0)]),
		PackedVector2Array([Vector2(1.66, 0), Vector2(1.66, -0.75), Vector2(-2.3, -0.75), Vector2(-2.3, -0.14)]),
	]
	for path: PackedVector2Array in paths:
		for i: int in range(path.size() - 1):
			_diagram_line(diagram, path[i], path[i + 1], ink)
		_diagram_arrow(diagram, path[path.size() - 2], path[path.size() - 1], ink)
	for frame: Rect2 in [Rect2(-1.62, -0.22, 0.90, 0.44), Rect2(-0.05, -0.22, 1.10, 0.44)]:
		var corners := PackedVector2Array([frame.position, frame.position + Vector2(frame.size.x, 0), frame.end, frame.position + Vector2(0, frame.size.y), frame.position])
		for i: int in range(4):
			_diagram_line(diagram, corners[i], corners[i + 1], ink)
	for i: int in range(24):
		var a := Vector2(-2.3, 0) + Vector2.from_angle(float(i) * TAU / 24.0) * 0.14
		var b := Vector2(-2.3, 0) + Vector2.from_angle(float(i + 1) * TAU / 24.0) * 0.14
		_diagram_line(diagram, a, b, ink)
	var labels: Dictionary = {
		"r(s)": Vector2(-2.84, 0.23), "e(s)": Vector2(-1.92, 0.23),
		"C(s)": Vector2(-1.17, 0), "u(s)": Vector2(-0.39, 0.23),
		"G(s)": Vector2(0.5, 0), "y(s)": Vector2(2.13, 0.23),
		"+": Vector2(-2.63, -0.01), "−": Vector2(-2.52, -0.35),
		"RETROAZIONE UNITARIA": Vector2(-0.35, -1.02),
	}
	for words: String in labels:
		var position2d: Vector2 = labels[words]
		var label := Label3D.new()
		label.text = words
		label.position = Vector3(position2d.x, position2d.y, 0.016)
		label.font_size = 34 if words.length() < 7 else 25
		label.pixel_size = 0.0058
		label.modulate = color
		label.outline_size = 0
		label.shaded = true
		diagram.add_child(label)
	diagram.set_meta("topology", "r -> (+,-) -> C(s) -> G(s) -> y; y -> negative input")
	return diagram


func _diagram_line(diagram: Node3D, a: Vector2, b: Vector2, ink: Material) -> void:
	_tube("FeedbackStroke", Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), 0.009, ink, diagram)


func _diagram_arrow(diagram: Node3D, a: Vector2, b: Vector2, ink: Material) -> void:
	var direction: Vector2 = (b - a).normalized()
	var side := Vector2(-direction.y, direction.x)
	_diagram_line(diagram, b - direction * 0.12 + side * 0.055, b, ink)
	_diagram_line(diagram, b - direction * 0.12 - side * 0.055, b, ink)


func _build_board() -> void:
	_box("BlackboardWoodFrame", Vector3(0, 2.45, -6.00), Vector3(8.7, 2.35, 0.14), _surface("wood", Color("695b46")), true)
	_box("BlackboardWritingSurface", Vector3(0, 2.45, -5.91), Vector3(8.45, 2.12, 0.045), _plain(Color("173b38"), 0.98), true)
	_box("ChalkTray", Vector3(0, 1.31, -5.78), Vector3(8.5, 0.09, 0.23), _plain(Color("b7bdb7"), 0.5, 0.5), true)
	_label("AUTOMATICA  /  L'ULTIMO ESAME", Vector3(-0.35, 3.22, -5.869), 52, 0.0031)
	var equation: Label3D = _label("G(s) = 2 / [s(s+1)]\nT(s) = C(s)G(s) / [1 + C(s)G(s)]", Vector3(-2.0, 2.80, -5.865), 36, 0.0026)
	equation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_loop(Vector3(-1.50, 2.18, -5.84), 0.72, Color("e6c97b"))
	_label("BODE", Vector3(2.72, 2.82, -5.865), 30, 0.0025)
	var chalk := Color("d5dfc7")
	_line(Vector3(1.4, 1.78, -5.85), Vector3(3.75, 1.78, -5.85), 0.008, chalk)
	_line(Vector3(1.43, 1.78, -5.85), Vector3(1.43, 2.65, -5.85), 0.008, chalk)
	for index: int in range(18):
		var x1: float = 1.48 + index * 0.12
		var x2: float = x1 + 0.12
		var y1: float = 2.55 - 0.11 * index - maxf(float(index) - 7.0, 0.0) * 0.018
		var y2: float = 2.55 - 0.11 * (index + 1) - maxf(float(index + 1) - 7.0, 0.0) * 0.018
		_line(Vector3(x1, maxf(y1, 1.87), -5.84), Vector3(x2, maxf(y2, 1.86), -5.84), 0.010, Color("e6c97b"))
	_label("ω [rad/s]", Vector3(3.35, 1.62, -5.86), 23, 0.002)
	# Academic notice and a quiet door sign are original, generic decoration.
	var poster: MeshInstance3D = _box("ControlLabPoster", Vector3(7.36, 2.42, 0.5), Vector3(0.035, 1.5, 1.05), _plain(Color("e6dfc9")))
	var notice: Label3D = _label("SISTEMI\nE CONTROLLI\n\nAnello chiuso\ne(s) = r(s) − y(s)\n\nC(s) · G(s)\n───────────\n1 + C(s)G(s)", Vector3(7.32, 2.42, 0.5), 30, 0.0024)
	notice.rotation.y = -PI / 2.0
	notice.modulate = Color("264951")
	poster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var door_sign: Label3D = _label("AULA 02", Vector3(7.28, 2.73, 5.1), 28, 0.002)
	door_sign.rotation.y = -PI / 2.0


func _seated_student(at: Vector3, shirt: Color) -> Node3D:
	var person: Node3D = CharacterArt.create_person("student", shirt)
	person.position = at + Vector3(0, -0.25, 0.78)
	for path: String in ["LeftLeg", "RightLeg", "LeftShoe", "RightShoe", "LeftArm", "RightArm"]:
		person.get_node(path).hide()
	add_child(person)
	_student_models.append(person)
	# Close-up classroom framing needs a visible neck between the factory head
	# and shirt; keep this local to M02 rather than changing the approved M01 art.
	_tube("StudentNeck", Vector3(0, 1.24, 0), Vector3(0, 1.44, 0), 0.079, CharacterArt.material(Color("d9a67f")), person, false)
	# Real seated lower legs and shoes sit below the desktop, rather than a
	# standing avatar intersecting the seat. The camera concentrates on papers.
	var trousers: StandardMaterial3D = _plain(Color("303c49"))
	for side: float in [-1.0, 1.0]:
		_box("SeatedThigh", at + Vector3(side * 0.13, 0.49, 0.48), Vector3(0.19, 0.19, 0.44), trousers, true)
		_box("SeatedShin", at + Vector3(side * 0.13, 0.26, 0.27), Vector3(0.17, 0.45, 0.18), trousers, true)
		_box("SeatedShoe", at + Vector3(side * 0.13, 0.065, 0.19), Vector3(0.20, 0.12, 0.34), _plain(Color("a7aaa0")), true)
		_tube("StudentSleeve", at + Vector3(side * 0.35, 1.00, 0.69), at + Vector3(side * 0.29, 0.86, 0.20), 0.082, _plain(shirt))
		_sphere("StudentHand", at + Vector3(side * 0.28, 0.856, 0.14), Vector3(0.055, 0.032, 0.09), _plain(Color("d3a17b")), self, true)
	return person


func _build_people() -> void:
	_seated_student(Vector3(-1.6, 0, 1.25), Color("5a8479"))
	for index: int in range(6):
		var positions: Array[Vector3] = [Vector3(-3.2, 0, -0.85), Vector3(1.6, 0, -0.85), Vector3(4.8, 0, -2.95), Vector3(-4.8, 0, -2.95), Vector3(3.2, 0, 3.35), Vector3(-3.2, 0, 5.45)]
		_seated_student(positions[index], [Color("667b8f"), Color("a58761"), Color("796d88")][index % 3])
	_professor = CharacterArt.create_person("professor", Color("3e535f"))
	_professor.name = "AnonymousLecturer"
	_professor.position = Vector3(2.6, 0.16, -5.2)
	_professor.rotation.y = PI
	add_child(_professor)
	_tube("LecturerNeck", Vector3(0, 1.24, 0), Vector3(0, 1.44, 0), 0.079, CharacterArt.material(Color("d9a67f")), _professor, false)
	var books: StandardMaterial3D = _plain(Color("b99a66"))
	_box("LecturerFolder", Vector3(2.25, 1.20, -5.35), Vector3(0.08, 0.36, 0.25), books, true)
	# Static, distant figures share geometry batches; their curls remain a single
	# instanced draw each. No unsupported personal likeness is fabricated.
	for person: Node3D in _student_models + [_professor]:
		for child: Node in person.find_children("*", "MeshInstance3D", true, false):
			if child is MeshInstance3D and (child as MeshInstance3D).is_visible_in_tree():
				_static_meshes.append(child as MeshInstance3D)


func _hand(parent: Node3D, color: Color, holding_pen: bool) -> void:
	var skin: StandardMaterial3D = _plain(Color("d8aa85"), 0.75)
	_sphere("Palm", Vector3.ZERO, Vector3(0.052, 0.026, 0.078), skin, parent)
	for finger: int in range(4):
		var x: float = -0.032 + finger * 0.021
		var length: float = [0.060, 0.076, 0.069, 0.052][finger]
		var tip := Vector3(x, -0.004 if holding_pen else 0.0, -0.075 - length)
		_tube("Finger", Vector3(x, 0, -0.045), tip, 0.010, skin, parent, false)
		_sphere("Fingertip", tip, Vector3(0.011, 0.011, 0.011), skin, parent)
	_sphere("Thumb", Vector3(-0.056, 0.002, -0.015), Vector3(0.018, 0.023, 0.043), skin, parent)
	_tube("RedCuff", Vector3(0, 0.0, 0.065), Vector3(0, 0.0, 0.14), 0.067, _plain(color.darkened(0.10)), parent, false)
	if holding_pen:
		_tube("WritingPen", Vector3(-0.004, 0.030, -0.015), Vector3(-0.073, -0.029, -0.155), 0.007, _plain(Color("203442"), 0.3), parent, false)
		_tube("PenNib", Vector3(-0.073, -0.029, -0.155), Vector3(-0.080, -0.035, -0.169), 0.003, _plain(Color("b8b9b1"), 0.25, 0.7), parent, false)


func _build_exam_objects() -> void:
	var paper: StandardMaterial3D = _plain(Color("eeeadd"), 0.94)
	for position: Vector3 in [OWN_PAPER, FRIEND_PAPER]:
		_box("ExaminationSheet", position, Vector3(0.43, 0.006, 0.55), paper, true)
	for position: Vector3 in [OWN_PAPER, FRIEND_PAPER]:
		_paper_text(QUESTION_TEXT, position + Vector3(-0.184, 0.005, -0.235), 23, 0.00045)
		_feedback_loop(position + Vector3(0.014, 0.008, -0.034), 0.060, Color("203c4d"), true)
		_paper_text("RISPOSTE:", position + Vector3(-0.183, 0.008, 0.046), 23, 0.00045)
	_answers = _paper_text("", OWN_PAPER + Vector3(-0.183, 0.009, 0.072), 22, 0.00039)
	_answers.name = "ProgressiveOwnAnswers"
	_paper_text(ANSWER_TEXT, FRIEND_PAPER + Vector3(-0.183, 0.009, 0.072), 22, 0.00039)
	_friend_name = _paper_text("gabri", FRIEND_PAPER + Vector3(0.09, 0.008, 0.244), 23, 0.00045)
	_friend_name.name = "RecruitedNeighbourName"
	_friend_portrait_material = _plain(Color.WHITE).duplicate() as StandardMaterial3D
	_friend_portrait_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_friend_portrait = MeshInstance3D.new()
	_friend_portrait.name = "RecruitedNeighbourPortrait"
	var picture := QuadMesh.new()
	picture.size = Vector2(0.14, 0.17)
	_friend_portrait.mesh = picture
	_friend_portrait.material_override = _friend_portrait_material
	_friend_portrait.position = Vector3(-2.10, 0.94, 1.0)
	_friend_portrait.rotation.x = -0.22
	_friend_portrait.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_friend_portrait)
	_friend_portrait.hide()
	_box("FriendPhotoStand", Vector3(-2.10, 0.84, 0.99), Vector3(0.18, 0.035, 0.13), _plain(Color("58656b")), true)
	_hands = Node3D.new()
	_hands.name = "FirstPersonHoodieHands"
	add_child(_hands)
	var red := Color("bc363c")
	_tube("LeftHoodieSleeve", Vector3(-0.35, 1.02, 2.10), Vector3(-0.26, 0.87, 1.29), 0.105, _plain(red), _hands, false)
	_tube("RightHoodieSleeve", Vector3(0.36, 1.02, 2.10), Vector3(0.20, 0.87, 1.30), 0.105, _plain(red), _hands, false)
	var left := Node3D.new()
	left.name = "RestingLeftHand"
	left.position = Vector3(-0.26, 0.865, 1.16)
	_hands.add_child(left)
	_hand(left, red, false)
	_writing_hand = Node3D.new()
	_writing_hand.name = "AnimatedWritingHand"
	_writing_hand.position = _writing_hand_rest
	_hands.add_child(_writing_hand)
	_hand(_writing_hand, red, true)


func _build_cameras() -> void:
	_overview = Camera3D.new()
	_overview.name = "ClassroomOverviewCamera"
	_overview.position = Vector3(6.6, 3.25, 6.6)
	_overview.fov = 66
	_overview.near = 0.05
	_overview.far = 70
	add_child(_overview)
	_overview.look_at(to_global(Vector3(-1.3, 1.3, -1.9)))
	exam_camera = Camera3D.new()
	exam_camera.name = "FirstPersonExamCamera"
	exam_camera.position = EYE_POSITION
	exam_camera.near = 0.035
	exam_camera.far = 55
	exam_camera.fov = 64
	add_child(exam_camera)


func _batch_static_geometry() -> void:
	set_meta("source_static_meshes", _static_meshes.size())
	var groups: Dictionary = {}
	for instance: MeshInstance3D in _static_meshes:
		if instance.material_override == null:
			continue
		var material: Material = instance.material_override
		var key: int = material.get_instance_id()
		if not groups.has(key):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key] = {"surface": surface, "material": material}
		var transform: Transform3D = global_transform.affine_inverse() * instance.global_transform
		groups[key].surface.append_from(instance.mesh, 0, transform)
		instance.hide()
		instance.queue_free()
	var batch_index: int = 0
	for key: int in groups:
		var item: Dictionary = groups[key]
		item.surface.index()
		var batch := MeshInstance3D.new()
		batch.name = "ClassroomStaticBatch%02d" % batch_index
		batch.mesh = item.surface.commit()
		batch.material_override = item.material
		add_child(batch)
		batch_index += 1
	set_meta("static_batch_count", groups.size())
	_static_meshes.clear()
