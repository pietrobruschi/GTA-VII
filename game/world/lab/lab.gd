extends Node3D
## Authored robotics bay in metres, with an open partition between the corridor and room.

const NEAR_BAY := Vector3(-1.65, 0.0, -4.4)
const FAR_BAY := Vector3(2.6, 0.0, -7.5)
const BAY_CEILING: float = 4.2

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _collision: StaticBody3D


func _ready() -> void:
	_build_materials()
	_collision = StaticBody3D.new()
	_collision.name = "BuildingCollision"
	_collision.collision_layer = 1
	_collision.collision_mask = 0
	add_child(_collision)
	_build_structure()
	_build_bays()
	_build_furniture()
	_build_lighting()
	_build_markers()


func _build_materials() -> void:
	_materials["floor"] = PBRLibrary.material("concrete", Color("84999e"))
	_materials["ceiling"] = _material(Color("34454e"), 0.65)
	_materials["wall"] = _material(Color("b5c5c6"), 0.75)
	_materials["cladding"] = _material(Color("446975"), 0.54)
	_materials["steel"] = _material(Color("657c89"), 0.44, 0.38)
	_materials["graphite"] = _material(Color("263946"), 0.6, 0.24)
	_materials["cream"] = _material(Color("e8e4d8"), 0.58)
	_materials["rubber"] = _material(Color("263c45"), 0.92)
	_materials["gold"] = _material(Color("e7ae54"), 0.62)
	_materials["blue"] = _material(Color("64bccb"), 0.58)
	_materials["screen"] = _material(Color("122f39"), 0.37)
	_materials["aqua_light"] = _glowing(Color("63ddce"), 0.85)
	_materials["amber_light"] = _glowing(Color("edb86b"), 0.85)
	_materials["white_light"] = _glowing(Color("dbefee"), 1.0)


func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _glowing(color: Color, energy: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = _material(color, 0.49)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _block(at: Vector3, size: Vector3, finish: String, solid: bool = false) -> void:
	var visual := MeshInstance3D.new()
	if finish == "floor":
		visual.mesh = PBRLibrary.metric_box(size, at)
	else:
		var mesh := BoxMesh.new()
		mesh.size = size
		visual.mesh = mesh
	visual.material_override = _materials[finish]
	visual.position = at
	add_child(visual)
	if solid:
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		collider.position = at
		_collision.add_child(collider)


func _sign(text: String, at: Vector3, glyph_height: float, color: Color = Color("e4f1ef")) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.font_size = 56
	label.pixel_size = glyph_height / float(label.font_size)
	label.modulate = color
	label.outline_size = 0
	add_child(label)


func _build_structure() -> void:
	_block(Vector3(0, -0.25, -3), Vector3(17.5, 0.5, 26.5), "floor", true)
	_block(Vector3(0, BAY_CEILING + 0.16, -3), Vector3(17.5, 0.32, 26.5), "ceiling", true)
	_block(Vector3(0, 2.1, -16), Vector3(17.5, 4.2, 0.3), "wall", true)
	_block(Vector3(0, 2.1, 10), Vector3(17.5, 4.2, 0.3), "wall", true)
	for side: float in [-1.0, 1.0]:
		_block(Vector3(side * 8.5, 2.1, -3), Vector3(0.3, 4.2, 26), "wall", true)
		_block(Vector3(side * 2.27, 2.1, 5.55), Vector3(0.32, 4.2, 8.9), "wall", true)
		_block(Vector3(side * 5.30, 2.1, 1), Vector3(6.4, 4.2, 0.32), "wall", true)
		_block(Vector3(side * 2.05, 0.54, 5.55), Vector3(0.12, 1.06, 8.9), "cladding")
		_block(Vector3(side * 1.99, 1.08, 5.55), Vector3(0.035, 0.045, 8.9), "blue")
		_block(Vector3(side * 8.31, 0.6, -7.35), Vector3(0.08, 1.20, 16.65), "cladding")
		_block(Vector3(side * 8.22, 1.22, -7.35), Vector3(0.11, 0.04, 16.65), "steel")
		_block(Vector3(side * 2.05, 1.55, 1.05), Vector3(0.21, 3.1, 0.67), "graphite", true)
		_block(Vector3(side * 1.93, 1.62, 1.32), Vector3(0.035, 2.72, 0.036), "aqua_light")
		for z: float in [-13.0, -8.7, -4.4, -0.15]:
			_block(Vector3(side * 8.18, 2.1, z), Vector3(0.24, 4.2, 0.17), "steel")
	_block(Vector3(0, 3.67, 1.05), Vector3(4.35, 1.06, 0.7), "graphite", true)
	_block(Vector3(0, 3.16, 1.38), Vector3(3.83, 0.046, 0.05), "aqua_light")
	_sign("LABORATORIO DI ROBOTICA", Vector3(0, 3.62, 1.415), 0.25)
	_block(Vector3(0, 3.09, -15.79), Vector3(12.45, 1.15, 0.12), "graphite")
	_block(Vector3(0, 2.54, -15.70), Vector3(12.45, 0.038, 0.04), "aqua_light")
	_sign("SALA COLLAUDI", Vector3(0, 3.18, -15.70), 0.46)
	_block(Vector3(0, 1.10, -15.77), Vector3(2.4, 2.2, 0.23), "cladding", true)
	_block(Vector3(0, 1.1, -15.64), Vector3(0.035, 2.15, 0.02), "graphite")
	_block(Vector3(0, 2.37, -15.61), Vector3(1.38, 0.26, 0.17), "graphite")
	_sign("USCITA", Vector3(0, 2.37, -15.51), 0.14)
	for z: float in [7.0, 4.3, 1.7]:
		for side: float in [-1.0, 1.0]:
			_block(Vector3(side * 1.57, 0.006, z), Vector3(0.055, 0.009, 1.5), "blue")
	for x: float in [-3.6, 3.6]:
		_block(Vector3(x, 4.04, -7.5), Vector3(0.33, 0.22, 16.75), "graphite")
		_block(Vector3(x, 3.923, -7.5), Vector3(0.12, 0.035, 16.75), "steel")


func _build_bays() -> void:
	_bay(NEAR_BAY, "gold", "BANCO A", "amber_light")
	_bay(FAR_BAY, "blue", "BANCO B", "aqua_light")
	for z: float in [0.8, -10.6, -13.1]:
		for x: float in [-0.75, 0.75]:
			_block(Vector3(x, 0.009, z), Vector3(0.1, 0.011, 1.2), "blue")


func _bay(at: Vector3, finish: String, title: String, accent: String) -> void:
	# Flush rubber mats and painted corners leave the robot and player on y=0.
	_block(at + Vector3(0, 0.004, 0), Vector3(2.80, 0.007, 2.65), "rubber")
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			_block(at + Vector3(side * 1.18, 0.013, end * 1.22), Vector3(0.42, 0.012, 0.055), finish)
			_block(at + Vector3(side * 1.36, 0.013, end * 1.02), Vector3(0.055, 0.012, 0.45), finish)
	var table: Vector3 = Vector3(at.x, 0, -11.9)
	_block(table + Vector3(0, 0.42, 0), Vector3(1.63, 0.84, 0.71), "graphite", true)
	_block(table + Vector3(0, 0.86, 0), Vector3(1.72, 0.09, 0.78), "steel")
	_block(table + Vector3(0, 0.68, 0.368), Vector3(1.40, 0.16, 0.037), "cladding")
	_block(table + Vector3(-0.49, 0.68, 0.393), Vector3(0.062, 0.062, 0.022), accent)
	_sign(title, table + Vector3(0.05, 0.68, 0.398), 0.095)


func _build_furniture() -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [-5.0, -10.5]:
			_workbench(Vector3(side * 6.35, 0, z))
		_rack(Vector3(side * 6.35, 0, -14.9))
		_block(Vector3(side * 6.3, 2.66, -15.65), Vector3(2.95, 1.03, 0.21), "graphite")
		_block(Vector3(side * 6.3, 2.66, -15.53), Vector3(2.79, 0.87, 0.032), "screen")
		_sign("DIAGNOSTICA" if side < 0.0 else "AREA PROTOTIPI", Vector3(side * 6.3, 2.68, -15.50), 0.20, Color("79e3cb"))


func _workbench(at: Vector3) -> void:
	_block(at + Vector3(0, 0.45, 0), Vector3(2.75, 0.9, 1.13), "graphite", true)
	_block(at + Vector3(0, 0.94, 0), Vector3(2.84, 0.11, 1.20), "cream")
	_block(at + Vector3(0, 1.51, -0.45), Vector3(2.75, 1.05, 0.15), "steel")
	_block(at + Vector3(0, 2.04, -0.42), Vector3(2.82, 0.08, 0.25), "graphite")
	_block(at + Vector3(0, 1.98, -0.31), Vector3(2.65, 0.04, 0.07), "white_light")
	for x: float in [-0.9, 0.0, 0.9]:
		_block(at + Vector3(x, 0.55, 0.581), Vector3(0.77, 0.46, 0.07), "cladding")
		_block(at + Vector3(x, 0.67, 0.630), Vector3(0.24, 0.045, 0.055), "steel")
	_block(at + Vector3(-0.71, 1.42, -0.24), Vector3(0.96, 0.56, 0.14), "graphite")
	_block(at + Vector3(-0.71, 1.42, -0.158), Vector3(0.86, 0.46, 0.023), "screen")
	_sign("SERVO\nSTANDBY", at + Vector3(-0.71, 1.42, -0.139), 0.086, Color("79e3cb"))
	for x: float in [0.22, 0.58, 0.94]:
		_block(at + Vector3(x, 1.085, -0.11), Vector3(0.29, 0.17, 0.39), "cladding")
		_block(at + Vector3(x, 1.112, 0.093), Vector3(0.19, 0.045, 0.028), "cream")


func _rack(at: Vector3) -> void:
	_block(at + Vector3(0, 1.04, 0), Vector3(1.51, 2.08, 0.86), "graphite", true)
	for y: float in [0.32, 0.66, 1.0, 1.34, 1.68]:
		_block(at + Vector3(0, y, 0.439), Vector3(1.35, 0.29, 0.06), "steel")
		_block(at + Vector3(-0.55, y, 0.478), Vector3(0.071, 0.044, 0.028), "aqua_light")
		_block(at + Vector3(0.13, y, 0.475), Vector3(0.79, 0.079, 0.025), "graphite")
	_sign("CONTROLLO", at + Vector3(0, 1.95, 0.443), 0.11)


func _build_lighting() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("1e2b34")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d0e8ed")
	environment.ambient_light_energy = 0.62
	environment.ambient_light_sky_contribution = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world_environment.environment = environment
	add_child(world_environment)
	for fixture: Vector3 in [Vector3(0, 4, 7.3), Vector3(0, 4, 3.6), Vector3(0, 4, -2.4), Vector3(0, 4, -8), Vector3(0, 4, -13.3)]:
		var span: float = 2.3 if fixture.z > 1.0 else 6.4
		_block(fixture, Vector3(span, 0.12, 0.45), "graphite")
		_block(fixture - Vector3.UP * 0.077, Vector3(span - 0.18, 0.036, 0.28), "white_light")
		var light := OmniLight3D.new()
		light.position = fixture - Vector3.UP * 0.26
		light.light_color = Color("daeef8")
		light.light_energy = 1.15
		light.omni_range = 8.0
		light.omni_attenuation = 0.95
		add_child(light)
	# A small pair of soft fills makes both coloured test bays read in close-up.
	_bay_light(NEAR_BAY, Color("ffe1b4"))
	_bay_light(FAR_BAY, Color("acf0f8"))


func _bay_light(at: Vector3, color: Color) -> void:
	var light := SpotLight3D.new()
	light.position = at + Vector3(0.25, 3.78, 1.3)
	light.light_color = color
	light.light_energy = 1.20
	light.spot_range = 6.0
	light.spot_angle = 33.0
	light.shadow_enabled = true
	light.shadow_bias = 0.055
	add_child(light)
	light.look_at(at + Vector3.UP * 0.3)


func _build_markers() -> void:
	var markers := Node3D.new()
	markers.name = "Markers"
	add_child(markers)
	_marker(markers, "PlayerSpawn", Vector3(0, 0, 8))
	_marker(markers, "Objective", NEAR_BAY)
	_marker(markers, "RobotNear", NEAR_BAY, PI)
	_marker(markers, "RobotFar", FAR_BAY, PI)
	_marker(markers, "CompanionSpawn", Vector3(-0.5, 0, -3))
	_marker(markers, "Exit", Vector3(0, 0, -13.5))


func _marker(parent: Node3D, label: String, at: Vector3, yaw: float = 0.0) -> void:
	var marker := Marker3D.new()
	marker.name = label
	marker.position = at
	marker.rotation.y = yaw
	parent.add_child(marker)
