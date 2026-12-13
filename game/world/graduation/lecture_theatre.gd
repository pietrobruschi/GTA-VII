extends Node3D
## Original lecture theatre. The centre aisle is a ramp between the seating tiers.

const RAMP_START_Z: float = -7.0
const RAMP_END_Z: float = 11.0
const BACK_HEIGHT: float = 3.0
const AISLE_HALF_WIDTH: float = 1.9

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _collision: StaticBody3D
var _static_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_make_materials()
	_collision = StaticBody3D.new()
	_collision.name = "TheatreCollision"
	_collision.collision_layer = 1
	_collision.collision_mask = 0
	add_child(_collision)
	_build_structure()
	_build_seating()
	_build_commission()
	_build_lighting()
	_build_markers()
	_batch_static_geometry()


func _make_materials() -> void:
	_materials["floor"] = PBRLibrary.material("concrete", Color("b8c5c6"))
	_materials["wood"] = PBRLibrary.material("wood", Color("b5a183"))
	_materials["wall"] = PBRLibrary.material("plaster", Color("d5d9cd"))
	_materials["tier"] = _material(Color("a6b1ae"), 0.9)
	_materials["metal"] = _material(Color("4f6570"), 0.49, 0.48)
	_materials["dark"] = _material(Color("273e47"), 0.75)
	_materials["seat"] = _material(Color("356774"), 0.78)
	_materials["gold"] = _material(Color("d9b677"), 0.58)
	_materials["paper"] = _material(Color("f3eee1"), 0.95)
	_materials["glass"] = _glowing(Color("a6cedb"), 0.16)
	_materials["light"] = _glowing(Color("f3ecd5"), 0.75)
	_materials["screen"] = _material(Color("17333e"), 0.78)


func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _glowing(color: Color, energy: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = _material(color, 0.5)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _box(label: String, at: Vector3, size: Vector3, finish: String, solid: bool = false) -> void:
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = PBRLibrary.metric_box(size, at) if finish in ["floor", "wood", "wall"] else _box_mesh(size)
	visual.material_override = _materials[finish]
	visual.position = at
	add_child(visual)
	_static_meshes.append(visual)
	if solid:
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		collider.position = at
		_collision.add_child(collider)


func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _sign(words: String, at: Vector3, height: float, color: Color = Color("fff0ce")) -> void:
	var label := Label3D.new()
	label.text = words
	label.position = at
	label.font_size = 56
	label.pixel_size = height / float(label.font_size)
	label.outline_size = 0
	label.modulate = color
	add_child(label)


func _build_structure() -> void:
	_box("FrontFloor", Vector3(0, -0.25, -12.5), Vector3(22, 0.5, 11), "floor", true)
	_box("BackLanding", Vector3(0, 1.3, 13), Vector3(22, 3.4, 4), "floor", true)
	_build_ramp()
	for side: float in [-1.0, 1.0]:
		_box("LowerSideWall", Vector3(side * 11.1, 1.95, -1.5), Vector3(0.3, 3.9, 33), "wall", true)
		_box("UpperSideWall", Vector3(side * 11.1, 7.3, -1.5), Vector3(0.3, 1.4, 33), "wall", true)
		for z: float in [-17.8, -9.8, -1.8, 6.2, 14.7]:
			_box("WindowPillar", Vector3(side * 11.1, 5.3, z), Vector3(0.3, 2.8, 0.35), "wall", true)
		for z: float in [-13.8, -5.8, 2.2, 10.4]:
			_box("DaylightWindow", Vector3(side * 11.06, 5.32, z), Vector3(0.065, 2.55, 7.45), "glass")
			_box("WindowSill", Vector3(side * 10.93, 4.0, z), Vector3(0.33, 0.12, 7.6), "metal")
			_box("WindowMullion", Vector3(side * 10.99, 5.3, z), Vector3(0.16, 2.65, 0.075), "metal")
	_box("FrontWall", Vector3(0, 4.0, -18.1), Vector3(22.5, 8, 0.3), "wall", true)
	_box("BackWall", Vector3(0, 4.0, 15.1), Vector3(22.5, 8, 0.3), "wall", true)
	_box("Ceiling", Vector3(0, 8.15, -1.5), Vector3(22.5, 0.3, 33.5), "wall", true)
	_box("ProjectionPanel", Vector3(0, 3.65, -17.87), Vector3(13.2, 3.9, 0.13), "screen")
	_sign("POLITECNICO DI MILANO", Vector3(0, 5.36, -17.77), 0.23, Color("a9c9c6"))
	_sign("DISCUSSIONE DELLA TESI", Vector3(0, 4.85, -17.77), 0.54)
	_sign("LAUREA MAGISTRALE", Vector3(0, 3.97, -17.77), 0.34, Color("a9c9c6"))
	_sign("AUTOMAZIONE E CONTROLLO", Vector3(0, 2.54, -17.77), 0.23, Color("c4d6d3"))
	# A small original control block diagram ties the room to the degree subject.
	for x: float in [-2.4, 0.0, 2.4]:
		_box("ControlBlock", Vector3(x, 3.21, -17.74), Vector3(1.7, 0.49, 0.035), "metal")
		_sign("R" if x < -1 else ("C(s)" if x < 1 else "G(s)"), Vector3(x, 3.24, -17.69), 0.23)
	for x: float in [-1.2, 1.2]:
		_box("DiagramConnector", Vector3(x, 3.21, -17.69), Vector3(0.69, 0.035, 0.025), "gold")
	_box("EntranceDoor", Vector3(0, 4.25, 14.89), Vector3(2.7, 2.5, 0.12), "dark")
	_box("DoorSplit", Vector3(0, 4.25, 14.81), Vector3(0.045, 2.4, 0.035), "metal")
	# The front face of the room is +Z. This back-wall sign faces the aisle.
	var back_sign := Label3D.new()
	back_sign.text = "INGRESSO"
	back_sign.font_size = 42
	back_sign.pixel_size = 0.005
	back_sign.position = Vector3(0, 5.82, 14.78)
	back_sign.rotation.y = PI
	add_child(back_sign)


func _build_ramp() -> void:
	var a := Vector3(-AISLE_HALF_WIDTH, 0, RAMP_START_Z)
	var b := Vector3(AISLE_HALF_WIDTH, 0, RAMP_START_Z)
	var c := Vector3(-AISLE_HALF_WIDTH, BACK_HEIGHT, RAMP_END_Z)
	var d := Vector3(AISLE_HALF_WIDTH, BACK_HEIGHT, RAMP_END_Z)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal := Vector3(0, 1, -BACK_HEIGHT / (RAMP_END_Z - RAMP_START_Z)).normalized()
	for point: Vector3 in [a, b, d, a, d, c]:
		surface.set_normal(normal)
		surface.set_uv(Vector2(point.x, point.z))
		surface.add_vertex(point)
	surface.generate_tangents()
	var visual := MeshInstance3D.new()
	visual.name = "CentralRamp"
	visual.mesh = surface.commit()
	visual.material_override = _materials["floor"]
	add_child(visual)
	_static_meshes.append(visual)
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([a, b, c, d, Vector3(a.x, -0.3, a.z), Vector3(b.x, -0.3, b.z), Vector3(c.x, -0.3, c.z), Vector3(d.x, -0.3, d.z)])
	var collision := CollisionShape3D.new()
	collision.name = "CentralRampCollision"
	collision.shape = shape
	_collision.add_child(collision)
	for side: float in [-1.0, 1.0]:
		var strip := MeshInstance3D.new()
		strip.mesh = _box_mesh(Vector3(0.07, 0.016, sqrt(18.0 * 18.0 + 3.0 * 3.0)))
		strip.material_override = _materials["gold"]
		strip.position = Vector3(side * 1.74, 1.515, 2.0)
		strip.rotation.x = -atan2(BACK_HEIGHT, RAMP_END_Z - RAMP_START_Z)
		add_child(strip)
		_static_meshes.append(strip)


func _build_seating() -> void:
	for row: int in range(6):
		var z: float = -5.5 + float(row) * 3.0
		var y: float = float(row + 1) * 0.5
		for side: float in [-1.0, 1.0]:
			_box("SeatingTier", Vector3(side * 6.5, (y - 0.3) * 0.5, z), Vector3(9, y + 0.3, 3), "tier", true)
			_box("TierEdge", Vector3(side * 6.5, y + 0.018, z - 1.41), Vector3(8.9, 0.032, 0.07), "gold")
			for column: int in range(4):
				var x: float = side * (3.0 + float(column) * 2.03)
				_box("StudentDesktop", Vector3(x, y + 0.80, z - 0.44), Vector3(1.72, 0.095, 0.72), "wood", true)
				for leg: float in [-0.62, 0.62]:
					_box("DeskSupport", Vector3(x + leg, y + 0.39, z - 0.44), Vector3(0.055, 0.77, 0.39), "metal")
				_box("ChairSeat", Vector3(x, y + 0.44, z + 0.43), Vector3(0.64, 0.11, 0.57), "seat")
				_box("ChairBack", Vector3(x, y + 0.87, z + 0.69), Vector3(0.66, 0.73, 0.09), "seat")
				_box("ChairPedestal", Vector3(x, y + 0.21, z + 0.45), Vector3(0.09, 0.42, 0.35), "metal")


func _build_commission() -> void:
	_box("CommissionDesk", Vector3(0, 0.45, -13.6), Vector3(9.0, 0.9, 1.38), "wood", true)
	_box("DeskTop", Vector3(0, 0.96, -13.6), Vector3(9.2, 0.13, 1.55), "wood")
	_box("DeskFrontInset", Vector3(0, 0.49, -12.895), Vector3(8.7, 0.58, 0.045), "dark")
	_sign("COMMISSIONE", Vector3(0, 0.50, -12.855), 0.26)
	for index: int in range(3):
		var x: float = float(index - 1) * 2.65
		var shirt: Color = [Color("4d6470"), Color("59665c"), Color("6c5661")][index]
		var person: Node3D = CharacterArt.create_person("commission", shirt)
		person.name = "CommissionMember%d" % (index + 1)
		person.position = Vector3(x, 0, -15.0)
		person.rotation.y = PI
		add_child(person)
		_box("CommissionChair", Vector3(x, 0.95, -15.37), Vector3(0.75, 1.0, 0.16), "seat")
		_box("CommissionChairSeat", Vector3(x, 0.46, -15.1), Vector3(0.73, 0.13, 0.65), "seat")
		_box("ThesisPaper", Vector3(x - 0.21, 1.035, -13.30), Vector3(0.4, 0.015, 0.29), "paper")
		_box("MicrophoneBase", Vector3(x + 0.43, 1.05, -13.62), Vector3(0.15, 0.05, 0.14), "dark")
		_box("MicrophoneStem", Vector3(x + 0.43, 1.2, -13.62), Vector3(0.025, 0.27, 0.025), "metal")
		_box("MicrophoneHead", Vector3(x + 0.43, 1.35, -13.62), Vector3(0.065, 0.08, 0.09), "dark")


func _build_lighting() -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("a9c6d0")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("e4e6d9")
	settings.ambient_light_energy = 0.52
	settings.ambient_light_sky_contribution = 0.0
	settings.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.environment = settings
	add_child(environment)
	for z: float in [-13, -5, 3, 11]:
		_box("CeilingBeam", Vector3(0, 7.89, z), Vector3(21.3, 0.19, 0.23), "metal")
		_box("CeilingPanel", Vector3(0, 7.77, z), Vector3(6.6, 0.065, 0.55), "light")
		var light := OmniLight3D.new()
		light.position = Vector3(0, 6.6, z)
		light.light_color = Color("fff0d3")
		light.light_energy = 1.05
		light.omni_range = 12.0
		light.omni_attenuation = 0.7
		add_child(light)
	for x: float in [-7.5, 7.5]:
		var daylight := OmniLight3D.new()
		daylight.position = Vector3(x, 5.5, -3)
		daylight.light_color = Color("c8e7f2")
		daylight.light_energy = 0.72
		daylight.omni_range = 15.0
		add_child(daylight)
	var focus := SpotLight3D.new()
	focus.position = Vector3(0, 5.8, -10.0)
	focus.light_color = Color("ffecd0")
	focus.light_energy = 1.0
	focus.spot_angle = 52.0
	focus.spot_range = 13.0
	focus.shadow_enabled = true
	add_child(focus)
	focus.look_at(Vector3(0, 0.8, -14.6))


func _build_markers() -> void:
	var markers := Node3D.new()
	markers.name = "Markers"
	add_child(markers)
	_marker(markers, "PlayerSpawn", Vector3(0, 3.0, 12))
	_marker(markers, "CompanionSpawn", Vector3(1.0, 3.0, 12.7))
	_marker(markers, "Objective", Vector3(0, 0, -10.9))
	_marker(markers, "Commission", Vector3(0, 0, -15.0))


func _marker(parent: Node3D, id: String, at: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = id
	marker.position = at
	parent.add_child(marker)


func _batch_static_geometry() -> void:
	var groups: Dictionary = {}
	for mesh: MeshInstance3D in _static_meshes:
		var finish: Material = mesh.material_override
		if not groups.has(finish):
			groups[finish] = []
		groups[finish].append(mesh)
	for finish: Material in groups:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for visual: MeshInstance3D in groups[finish]:
			surface.append_from(visual.mesh, 0, visual.transform)
			visual.hide()
			visual.queue_free()
		var batch := MeshInstance3D.new()
		batch.mesh = surface.commit()
		batch.material_override = finish
		batch.name = "TheatreSurface"
		add_child(batch)
	_static_meshes.clear()
