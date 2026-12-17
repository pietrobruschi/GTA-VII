class_name WorldBlockout
extends Node3D
## Original deterministic geometry. Coordinates anchor the fiction, not surveyed facades.

@export_enum("village", "piazza", "road", "lab", "graduation") var world_kind: String = "village"
var _materials: Dictionary = {}
var _markers: Node3D
var _production: bool = false
var _batch_meshes: Array[MeshInstance3D] = []
var _snow_buildings: Array[Rect2] = []

func _ready() -> void:
	_production = world_kind in ["village", "road"] and ResourceLoader.exists("res://assets/materials/asphalt.tres")
	_markers = Node3D.new()
	_markers.name = "Markers"
	add_child(_markers)
	_lighting(world_kind == "lab")
	match world_kind:
		"village": _village()
		"piazza": _piazza()
		"road": _road()
		"lab": _lab()
		"graduation": _graduation()
	if _production:
		_batch_static_visuals()
	if world_kind == "village":
		var snow: Node3D = preload("res://world/weather/village_snow.gd").new() as Node3D
		snow.set("building_footprints", _snow_buildings)
		add_child(snow)

func _material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		_materials[key] = material
	return _materials[key]

func _surface(label: String, color: Color) -> StandardMaterial3D:
	if not _production:
		return _material(color)
	var role: String = ""
	var tint := Color.WHITE
	if label in ["ViaDellaPartenza", "StradaFittizia"]:
		role = "asphalt"
		tint = Color(0.42, 0.42, 0.42)
	elif label in ["Marciapiede", "Piazzetta", "Banchina", "FontanaBasamento", "FontanaColonna", "FontanaCima", "Cornicione", "Davanzale"]:
		role = "concrete"
	elif label in ["Valle", "TerrenoConnettore"]:
		role = "grass"
	elif label in ["TettoTerracotta", "TettoTorre"]:
		role = "terracotta"
	elif label in ["Intonaco"]:
		role = "plaster"
		tint = color.lerp(Color.WHITE, 0.68)
	elif label in ["Zoccolo", "TorreDellaValle", "ConfineNord", "ConfineSud", "ConfineOvest", "ConfineEst", "FinePercorso", "InizioPercorso"]:
		role = "stone"
	elif label in ["PersianaSX", "PersianaDX", "Portone", "Panchina", "Schienale", "Tronco"]:
		role = "wood"
	elif label in ["Guardrail", "PaloCartello", "Grondaia", "Pluviale", "Ringhiera"]:
		role = "metal"
	if not role.is_empty():
		var result: StandardMaterial3D = PBRLibrary.material(role, tint)
		if result != null:
			return result
	if label == "Finestra":
		var glass: StandardMaterial3D = _material(Color("243137"))
		glass.roughness = 0.16
		glass.metallic_specular = 0.85
		return glass
	if label == "Acqua":
		var water: StandardMaterial3D = _material(Color("597b7e"))
		water.roughness = 0.08
		return water
	if label in ["Mezzeria", "TrattoMezzeria", "StriscePedonali"]:
		return _material(Color("dcdad0"))
	return _material(color)

func _box(label: String, at: Vector3, size: Vector3, color: Color, solid: bool = false) -> MeshInstance3D:
	var body: Node3D = self
	if solid:
		var static_body := StaticBody3D.new()
		static_body.name = label + "Collision"
		static_body.collision_layer = 1
		static_body.collision_mask = 0
		static_body.position = at
		add_child(static_body)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		static_body.add_child(collision)
		body = static_body
	var mesh := MeshInstance3D.new()
	mesh.name = label
	if _production:
		mesh.mesh = PBRLibrary.metric_box(size, at)
	else:
		var cube := BoxMesh.new()
		cube.size = size
		mesh.mesh = cube
	mesh.material_override = _surface(label, color)
	if not solid:
		mesh.position = at
	body.add_child(mesh)
	if _production:
		_batch_meshes.append(mesh)
	return mesh

func _cylinder(label: String, at: Vector3, radius: float, height: float, color: Color, top_radius: float = -1.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = radius
	cylinder.top_radius = radius if top_radius < 0.0 else top_radius
	cylinder.height = height
	cylinder.radial_segments = 10
	mesh.mesh = PBRLibrary.metric_cylinder(cylinder) if _production else cylinder
	mesh.material_override = _surface(label, color)
	mesh.position = at
	add_child(mesh)
	if _production:
		_batch_meshes.append(mesh)
	return mesh

func _label(text: String, at: Vector3, size: int = 50, color: Color = Color("fff4da")) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.font_size = size
	label.pixel_size = 0.012
	label.modulate = color
	label.outline_size = 6
	label.no_depth_test = false
	add_child(label)
	return label

func _marker(label: String, at: Vector3, yaw: float = 0.0) -> void:
	var marker := Marker3D.new()
	marker.name = label
	marker.position = at
	marker.rotation.y = yaw
	_markers.add_child(marker)

func _lighting(interior: bool) -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("92c9d7") if not interior else Color("172b3b")
	if not interior:
		var sky_material := ProceduralSkyMaterial.new()
		sky_material.sky_top_color = Color("6faebb")
		sky_material.sky_horizon_color = Color("d4d9bc")
		sky_material.ground_bottom_color = Color("7c976e")
		sky_material.ground_horizon_color = Color("c5d2b0")
		var sky := Sky.new()
		sky.sky_material = sky_material
		settings.sky = sky
		settings.background_mode = Environment.BG_SKY
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("c2d6dc")
	# Compatibility renders to a low-dynamic-range target: keep total lighting
	# near unity so pale plaster/skin retain their authored colours instead of clipping.
	settings.ambient_light_energy = 0.28 if not interior else 0.45
	settings.ambient_light_sky_contribution = 0.0
	settings.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	settings.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.environment = settings
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.name = "GoldenHour"
	sun.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
	sun.light_color = Color("fff1d1")
	sun.light_energy = 0.8 if not interior else 0.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)
	if _production and ResourceLoader.exists("res://assets/materials/outdoor_sky.tres"):
		var sky := Sky.new()
		sky.sky_material = load("res://assets/materials/outdoor_sky.tres")
		sky.radiance_size = Sky.RADIANCE_SIZE_128
		settings.sky = sky
		settings.background_mode = Environment.BG_SKY
		settings.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		settings.ambient_light_energy = 0.7
		settings.ambient_light_sky_contribution = 1.0
		settings.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		settings.tonemap_mode = Environment.TONE_MAPPER_ACES if RenderingServer.get_current_rendering_method() != "gl_compatibility" else Environment.TONE_MAPPER_LINEAR
		sun.light_color = Color("fff2db")
		sun.light_energy = 0.9
		sun.shadow_bias = 0.04
		GraphicsQuality.apply(get_viewport(), settings, sun)

func _boundaries(center: Vector3, half_x: float, half_z: float) -> void:
	# Solid collision proxies at map edges; hedge is visible so the limit is legible.
	_box("ConfineNord", center + Vector3(0, 1, -half_z), Vector3(half_x * 2, 2, 1), Color("416e52"), true)
	_box("ConfineSud", center + Vector3(0, 1, half_z), Vector3(half_x * 2, 2, 1), Color("416e52"), true)
	_box("ConfineOvest", center + Vector3(-half_x, 1, 0), Vector3(1, 2, half_z * 2), Color("416e52"), true)
	_box("ConfineEst", center + Vector3(half_x, 1, 0), Vector3(1, 2, half_z * 2), Color("416e52"), true)

func _tree(at: Vector3, scale_factor: float = 1.0) -> void:
	if _production and _place_model("tree", at, scale_factor, at.x * 0.37 + at.z * 0.13):
		return
	_cylinder("Tronco", at + Vector3(0, 1.2 * scale_factor, 0), 0.22 * scale_factor, 2.4 * scale_factor, Color("71543d"))
	_cylinder("Chioma", at + Vector3(0, 3.1 * scale_factor, 0), 1.65 * scale_factor, 3.8 * scale_factor, Color("417d5a"), 0.0)
	_cylinder("ChiomaAlta", at + Vector3(0, 4.5 * scale_factor, 0), 1.2 * scale_factor, 2.8 * scale_factor, Color("579164"), 0.0)

func _place_model(role: String, at: Vector3, scale_factor: float, yaw: float) -> bool:
	var packed: PackedScene = PBRLibrary.model(role)
	if packed == null:
		return false
	var container := Node3D.new()
	container.name = "Licensed" + role.capitalize()
	container.position = at
	container.rotation.y = yaw
	container.scale = Vector3.ONE * scale_factor
	add_child(container)
	var near_model: Node3D = packed.instantiate()
	container.add_child(near_model)
	var far_packed: PackedScene = PBRLibrary.model(role + "_lod1")
	_configure_model_range(near_model, 0.0, 42.0 if far_packed != null else 180.0)
	if far_packed != null:
		var far_model: Node3D = far_packed.instantiate()
		container.add_child(far_model)
		_configure_model_range(far_model, 42.0, 180.0)
	return true

func _configure_model_range(node: Node, near_distance: float, far_distance: float) -> void:
	if node is GeometryInstance3D:
		node.visibility_range_begin = near_distance
		node.visibility_range_end = far_distance
		node.visibility_range_begin_margin = 2.0
		node.visibility_range_end_margin = 2.0
	for child: Node in node.get_children():
		_configure_model_range(child, near_distance, far_distance)

func _batch_static_visuals() -> void:
	# Collapse decorative boxes by shared material and 32m spatial cell. Keep
	# collider proxies and per-object vegetation LOD/culling independent.
	var groups: Dictionary = {}
	for mesh: MeshInstance3D in _batch_meshes:
		var cell := Vector2i(floori(mesh.global_position.x / 32.0), floori(mesh.global_position.z / 32.0))
		var key: String = "%s:%s" % [mesh.material_override.get_instance_id(), cell]
		if not groups.has(key):
			groups[key] = {"surface": SurfaceTool.new(), "material": mesh.material_override}
			groups[key].surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var transform: Transform3D = global_transform.affine_inverse() * mesh.global_transform
		groups[key].surface.append_from(mesh.mesh, 0, transform)
		mesh.hide()
		mesh.queue_free()
	for key: String in groups:
		var item: Dictionary = groups[key]
		item.surface.index()
		var batch := MeshInstance3D.new()
		batch.name = "StaticSurfaceBatch"
		batch.mesh = item.surface.commit()
		batch.material_override = item.material
		add_child(batch)
	_batch_meshes.clear()

func _house(at: Vector3, width: float, height: float, depth: float, color: Color, title: String = "") -> void:
	if world_kind == "village":
		_snow_buildings.append(Rect2(Vector2(at.x - width * 0.5 - 0.45, at.z - depth * 0.5 - 0.45), Vector2(width + 0.9, depth + 0.9)))
	_box("Intonaco", at + Vector3(0, height / 2, 0), Vector3(width, height, depth), color, true)
	_box("Zoccolo", at + Vector3(0, 0.3, 0), Vector3(width + 0.12, 0.6, depth + 0.12), Color("b2a48d"))
	if _production:
		var roof := MeshInstance3D.new()
		roof.name = "TettoTerracotta"
		roof.mesh = PBRLibrary.roof_mesh(width + 0.9, depth + 0.9, width * 0.22)
		roof.position = at + Vector3(0, height, 0)
		roof.material_override = _surface("TettoTerracotta", Color.WHITE)
		add_child(roof)
		_batch_meshes.append(roof)
		for side: float in [-1.0, 1.0]:
			_box("Grondaia", at + Vector3(side * (width / 2 + 0.35), height - 0.04, 0), Vector3(0.16, 0.15, depth + 1.0), Color("6b6b62"))
			_box("Pluviale", at + Vector3(side * (width / 2 + 0.09), height / 2, depth / 2), Vector3(0.11, height, 0.11), Color("6b6b62"))
	else:
		_box("TettoTerracotta", at + Vector3(0, height + 0.22, 0), Vector3(width + 0.8, 0.5, depth + 0.8), Color("98583f"))
	_box("Cornicione", at + Vector3(0, height - 0.25, depth / 2 + 0.1), Vector3(width + 0.15, 0.28, 0.25), Color("efd5b0"))
	var front: float = depth / 2 + 0.03
	for floor_index: int in range(int(height / 2.9)):
		for window_index: int in range(maxi(2, int(width / 2.5))):
			var window_x: float = -width / 2 + 1.1 + float(window_index) * (width - 2.2) / float(maxi(1, int(width / 2.5) - 1))
			var pos: Vector3 = at + Vector3(window_x, 1.8 + floor_index * 2.7, front)
			_box("Finestra", pos, Vector3(0.9, 1.35, 0.08), Color("314a50"))
			_box("PersianaSX", pos + Vector3(-0.6, 0, 0.05), Vector3(0.28, 1.4, 0.12), Color("61796a"))
			_box("PersianaDX", pos + Vector3(0.6, 0, 0.05), Vector3(0.28, 1.4, 0.12), Color("61796a"))
			if _production:
				_box("Davanzale", pos + Vector3(0, -0.76, 0.12), Vector3(1.65, 0.11, 0.42), Color("c5c3b7"))
	if _production:
		# Windows on road-facing sides, with solid architecture collision unchanged.
		for side: float in [-1.0, 1.0]:
			for level: int in range(int(height / 2.9)):
				for index: int in range(3):
					var point: Vector3 = at + Vector3(side * (width / 2 + 0.04), 1.8 + level * 2.7, -depth * 0.3 + index * depth * 0.3)
					_box("Finestra", point, Vector3(0.08, 1.35, 0.9), Color("314a50"))
					_box("Davanzale", point + Vector3(side * 0.09, -0.76, 0), Vector3(0.38, 0.11, 1.2), Color("c5c3b7"))
	_box("Portone", at + Vector3(0, 1.2, front + 0.03), Vector3(1.5, 2.4, 0.14), Color("584a3b"))
	if not title.is_empty():
		var sign_y: float = 3.25 if _production else 3.7
		_box("Insegna", at + Vector3(0, sign_y, front + 0.13), Vector3(width * 0.85, 0.65, 0.15), Color("285962"))
		_label(title, at + Vector3(0, sign_y, front + 0.23), 36)

func _hill(at: Vector3, width: float, height: float, color: Color) -> void:
	var hill := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 12
	shape.rings = 6
	hill.mesh = shape
	hill.material_override = _material(color)
	if _production and ResourceLoader.exists("res://assets/materials/grass_distant.tres"):
		hill.material_override = load("res://assets/materials/grass_distant.tres")
	hill.position = at
	hill.scale = Vector3(width, height, width * 0.7)
	add_child(hill)

func _church(at: Vector3) -> void:
	_snow_buildings.append(Rect2(Vector2(at.x - 6.5, at.z - 5.5), Vector2(13.0, 11.0)))
	# Requested recognisable landmark, on the former shop footprint. This is
	# original stage geometry, not a reconstruction of a surveyed parish facade.
	var church := Node3D.new()
	church.name = "ChurchLandmark"
	church.position = at
	church.set_meta("landmark", "church")
	church.set_meta("surveyed", false)
	add_child(church)
	var body: MeshInstance3D = _box("Intonaco", at + Vector3(0, 3.75, 0), Vector3(12, 7.5, 10), Color("ead6b8"), true)
	body.get_parent().name = "ChurchBodyCollision"
	body.get_parent().reparent(church, true)
	_box("Zoccolo", at + Vector3(0, 0.3, 0), Vector3(12.14, 0.6, 10.14), Color("b2a48d"))
	var roof := MeshInstance3D.new()
	roof.name = "ChurchTileRoof"
	roof.position = at + Vector3(0, 7.5, 0)
	roof.mesh = PBRLibrary.roof_mesh(13.0, 11.0, 3.0)
	roof.material_override = _surface("TettoTerracotta", Color("98583f"))
	add_child(roof)
	if _production:
		_batch_meshes.append(roof)
	# Pale triangular pediment fronts the tile-covered pitched roof.
	var pediment := MeshInstance3D.new()
	pediment.name = "ChurchPediment"
	pediment.position = at + Vector3(0, 7.5, 5.6)
	var front := SurfaceTool.new()
	front.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Clockwise when seen from +Z, matching the outward +Z normal. Place
	# this face beyond the roof's +5.5m end, otherwise its tile gable occludes it.
	for vertex: Vector3 in [Vector3(-6, 0, 0), Vector3(0, 3.0, 0), Vector3(6, 0, 0)]:
		front.set_normal(Vector3.BACK)
		front.set_uv(Vector2(vertex.x, -vertex.y))
		front.add_vertex(vertex)
	front.generate_tangents()
	pediment.mesh = front.commit()
	# A thin facade sheet must remain visible from both sides of the roof edge.
	var pediment_material: StandardMaterial3D = _surface("Intonaco", Color("ead6b8")).duplicate() as StandardMaterial3D
	pediment_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	pediment.material_override = pediment_material
	add_child(pediment)
	if _production:
		_batch_meshes.append(pediment)
	_box("Cornicione", at + Vector3(0, 7.46, 5.2), Vector3(12.4, 0.28, 0.4), Color("eee0c8"))
	# Arched main portal, with a round upper arch and stone jambs.
	_box("Portone", at + Vector3(0, 1.75, 5.16), Vector3(2.4, 3.5, 0.18), Color("584332"))
	var arch: MeshInstance3D = _cylinder("Zoccolo", at + Vector3(0, 3.4, 5.12), 1.48, 0.18, Color("cbb997"))
	arch.rotation_degrees.x = 90
	var upper_door: MeshInstance3D = _cylinder("Portone", at + Vector3(0, 3.4, 5.24), 1.18, 0.12, Color("584332"))
	upper_door.rotation_degrees.x = 90
	for side: float in [-1.0, 1.0]:
		_box("Zoccolo", at + Vector3(side * 1.36, 1.7, 5.2), Vector3(0.3, 3.4, 0.38), Color("cbb997"))
		_box("Cornicione", at + Vector3(side * 4.7, 3.95, 5.15), Vector3(0.52, 7.1, 0.28), Color("eee0c8"))
		_box("ChurchDoorHandle", at + Vector3(side * 0.2, 1.6, 5.3), Vector3(0.08, 0.2, 0.05), Color("b9a875"))
	_box("ChurchDoorJoin", at + Vector3(0, 1.75, 5.265), Vector3(0.035, 3.5, 0.025), Color("2b2723"))
	# The rose window and rooftop cross make this read as a church at gameplay distance.
	var rose_frame: MeshInstance3D = _cylinder("Zoccolo", at + Vector3(0, 6.05, 5.15), 1.02, 0.16, Color("eee0c8"))
	rose_frame.rotation_degrees.x = 90
	var glass: MeshInstance3D = _cylinder("ChurchRoseGlass", at + Vector3(0, 6.05, 5.26), 0.81, 0.08, Color("2b5665"))
	glass.rotation_degrees.x = 90
	for index: int in range(4):
		var spoke: MeshInstance3D = _box("ChurchRoseLead", at + Vector3(0, 6.05, 5.32), Vector3(0.065, 1.58, 0.04), Color("ddcda6"))
		spoke.rotation.z = float(index) * PI / 4.0
	_box("ChurchCrossUpright", at + Vector3(0, 11.12, 0.15), Vector3(0.21, 1.7, 0.21), Color("6b523d"))
	_box("ChurchCrossArms", at + Vector3(0, 11.4, 0.15), Vector3(1.2, 0.21, 0.21), Color("6b523d"))
	var title: Label3D = _label("CHIESA", at + Vector3(0, 8.18, 5.68), 38)
	title.name = "ChurchName"
	title.reparent(church, true)

func _resegone() -> void:
	# Named stage silhouette, deliberately stylised and geographically unverified.
	var mountain := Node3D.new()
	mountain.name = "ResegoneMountain"
	mountain.position = Vector3(15, -9, -240)
	mountain.set_meta("landmark", "Resegone")
	mountain.set_meta("surveyed", false)
	add_child(mountain)
	var profile: Array[Vector2] = [
		Vector2(-116, 22), Vector2(-88, 55), Vector2(-68, 76),
		Vector2(-59, 66), Vector2(-48, 93), Vector2(-37, 76),
		Vector2(-26, 107), Vector2(-15, 82), Vector2(-4, 113),
		Vector2(7, 88), Vector2(18, 118), Vector2(29, 86),
		Vector2(41, 109), Vector2(52, 73), Vector2(66, 94),
		Vector2(83, 60), Vector2(112, 22),
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(profile.size() - 1):
		var left: Vector2 = profile[index]
		var right: Vector2 = profile[index + 1]
		var a := Vector3(left.x, left.y * 0.82, -sin(float(index) * 0.8) * 6.0)
		var b := Vector3(right.x, right.y * 0.82, -sin(float(index + 1) * 0.8) * 6.0)
		var c := Vector3(right.x, -4.0, 48.0)
		var d := Vector3(left.x, -4.0, 48.0)
		var triangles: Array[Vector3] = [a, b, c, a, c, d]
		for first: int in [0, 3]:
			var normal: Vector3 = -(triangles[first + 1] - triangles[first]).cross(triangles[first + 2] - triangles[first]).normalized()
			for corner: int in range(3):
				surface.set_normal(normal)
				surface.set_color(Color("8a8b7d").lightened(float(index % 3) * 0.045))
				surface.add_vertex(triangles[first + corner])
	var mesh := MeshInstance3D.new()
	mesh.name = "JaggedRidge"
	mesh.mesh = surface.commit()
	var rock := StandardMaterial3D.new()
	rock.vertex_color_use_as_albedo = true
	rock.albedo_color = Color(0.30, 0.33, 0.32)
	rock.roughness = 0.98
	mesh.material_override = rock
	mountain.add_child(mesh)
	var title := Label3D.new()
	title.name = "MountainName"
	title.text = "RESEGONE"
	title.font_size = 64
	title.pixel_size = 0.09
	title.position = Vector3(15, 62, 45)
	title.modulate = Color("fff4da")
	title.outline_modulate = Color("24343a")
	title.outline_size = 10
	title.no_depth_test = false
	mountain.add_child(title)

func _village() -> void:
	_box("Valle", Vector3(0, -0.55, -15), Vector3(170, 1, 190), Color("8ba076"), true)
	_boundaries(Vector3(0, 0, -15), 80, 85)
	_box("Piazzetta", Vector3(-6, -0.025, 5), Vector3(34, 0.06, 35), Color("d5c2a2"))
	# Road is exactly X=12; no geometry or bollards obstruct the car encounter.
	_box("ViaDellaPartenza", Vector3(12, 0.005, -35), Vector3(8, 0.08, 120), Color("414c50"))
	for side: float in [-1.0, 1.0]:
		_box("Marciapiede", Vector3(12 + side * 5.3, 0.08, -35), Vector3(2.4, 0.16, 120), Color("c3bfa8"))
	for z: int in range(-90, 24, 9):
		_box("Mezzeria", Vector3(12, 0.055, z), Vector3(0.14, 0.02, 3.2), Color("f2dfac"))
	for z: int in range(1, 7):
		_box("StriscePedonali", Vector3(12, 0.07, z * 0.75), Vector3(7.2, 0.025, 0.38), Color("eae4cb"))
	_church(Vector3(-14, 0, -18))
	_house(Vector3(-27, 0, 9), 10, 7.2, 11, Color("e6ca92"), "CAFFÈ TESI")
	_house(Vector3(31, 0, -11), 12, 8, 11, Color("e4b88a"))
	_house(Vector3(32, 0, -37), 14, 10, 12, Color("d88e75"))
	_house(Vector3(-15, 0, -49), 13, 9, 13, Color("e4c9a7"))
	_house(Vector3(30, 0, 19), 12, 6.5, 10, Color("d5b99a"))
	_house(Vector3(-42, 0, -36), 11, 7, 10, Color("c1bc95"))
	_house(Vector3(-47, 0, 33), 14, 8, 12, Color("d8ae89"))
	# Clock tower silhouette, deliberately fictional and not a surveyed landmark.
	_snow_buildings.append(Rect2(Vector2(-36.5, -18.5), Vector2(5.0, 5.0)))
	_box("TorreDellaValle", Vector3(-34, 7.3, -16), Vector3(4.5, 14.6, 4.5), Color("c4aa80"), true)
	_box("CampanileApertura", Vector3(-34, 12.8, -13.72), Vector3(1.8, 2.3, 0.1), Color("394b4d"))
	_cylinder("TettoTorre", Vector3(-34, 16, -16), 3.7, 3.2, Color("8c6146"), 0.0)
	var clock := _cylinder("Orologio", Vector3(-34, 9.5, -13.68), 0.9, 0.08, Color("f2e2bb"))
	clock.rotation_degrees.x = 90
	_box("Lancetta", Vector3(-34, 9.8, -13.61), Vector3(0.1, 0.6, 0.08), Color("334b50"))
	_box("LancettaCorta", Vector3(-33.8, 9.5, -13.59), Vector3(0.5, 0.1, 0.08), Color("334b50"))
	# Keep the requested piazzetta open: the previous fountain was removed.
	set_meta("fountain_removed", true)
	for x: float in [-18.0, -3.0]:
		if not (_production and _place_model("urban_prop", Vector3(x, 0, 15), 1.0, 0.0)):
			_box("Panchina", Vector3(x, 0.5, 15), Vector3(3, 0.25, 0.9), Color("8e6446"))
			_box("Schienale", Vector3(x, 1, 15.35), Vector3(3, 0.8, 0.16), Color("8e6446"))
	for i: int in range(12):
		_tree(Vector3(-62 + (i % 3) * 13, 0, -72 + (i / 3) * 31), 1.1 + (i % 3) * 0.15)
	for i: int in range(10):
		_tree(Vector3(48 + (i % 2) * 13, 0, -85 + (i / 2) * 32), 1.2)
	for i: int in range(8):
		var x: float = -190.0 + i * 55.0
		# Lower the central foothills so the named jagged ridge can be read from spawn.
		var height: float = 30.0 + (i % 3) * 5.0 if absf(x) < 90.0 else 60.0 + (i % 3) * 16.0
		_hill(Vector3(x, -9, -175 - absf(x) * 0.12), 80, height, Color("678b80"))
	_resegone()
	_hill(Vector3(-150, -3, 10), 85, 62, Color("6d9278"))
	_hill(Vector3(155, -3, -30), 92, 72, Color("6c8b79"))
	_box("CartelloMilano", Vector3(18.2, 3.2, -62), Vector3(5.2, 1.6, 0.25), Color("276971"))
	_label("MILANO\n↑", Vector3(18.2, 3.2, -61.8), 38)
	_cylinder("PaloCartello", Vector3(18.2, 1.4, -62), 0.08, 2.8, Color("6c7c7b"))
	if not _production:
		_label("SANT'OMOBONO TERME", Vector3(-7, 7.5, -12.8), 42)
	_marker("PlayerSpawn", Vector3(0, 0, 10))
	_marker("Parents", Vector3(0, 0, 3))
	_marker("CarStop", Vector3(12, 0, 2))
	_marker("Departure", Vector3(12, 0, -75))
	if _production:
		_place_model("tree", Vector3(-19, 0, 20), 0.8, 0.4)
		_place_model("tree", Vector3(23, 0, 9), 0.9, 1.9)

func _road() -> void:
	# One shared grade drives collision, PBR geometry, actors and recovery.
	# The continuous mesh avoids tiny vertical steps at the downhill joints.
	_road_band("TerrenoConnettore", 0.0, 100.0, -0.05, 1.0, Color("91a178"), true)
	_road_band("StradaFittizia", 0.0, 12.0, 0.045, 0.08, Color("414c50"), true)
	for side: float in [-1.0, 1.0]:
		_road_band("Banchina", side * 8.0, 4.0, 0.06, 0.08, Color("c3bda1"))
		_road_band("Guardrail", side * 10.0, 0.3, 1.4, 1.4, Color("9eaca8"), true)
	for z: int in range(-1200, 40, 12):
		var marking: MeshInstance3D = _box("TrattoMezzeria", Vector3(0, _road_y(z) + 0.06, z), Vector3(0.15, 0.02, 4), Color("f3e3b7"))
		marking.rotation.x = -atan(preload("res://world/road/road_profile.gd").slope_at(z))
	for i: int in range(28):
		var z: float = 20 - i * 45.0
		_tree(Vector3(-20 - (i % 3) * 4, _road_y(z), z), 1.25)
		_tree(Vector3(22 + (i % 2) * 6, _road_y(z - 18), z - 18), 1.45)
	for i: int in range(12):
		_hill(Vector3(-75 if i % 2 == 0 else 75, _road_y(-i * 110) - 4.0, -i * 110), 58, 42 + (i % 3) * 10, Color("799480"))
	for i: int in range(1, 7):
		var z: float = -i * 170.0
		_box("Indicazione", Vector3(7.5, _road_y(z) + 2.6, z), Vector3(3, 1.5, 0.2), Color("285f70"))
		_label("MILANO\n↑", Vector3(7.5, _road_y(z) + 2.6, z + 0.13), 30)
	_box("FinePercorso", Vector3(0, _road_y(-1214) + 1.0, -1214), Vector3(20, 2, 1), Color("416e52"), true)
	_box("InizioPercorso", Vector3(0, 1, 43), Vector3(20, 2, 1), Color("416e52"), true)
	_marker("PlayerSpawn", Vector3(0, 0, 10))
	_marker("CarSpawn", Vector3(0, 0, 10))
	_marker("Departure", Vector3(0, _road_y(-1100), -1100))
	_marker("Objective", Vector3(0, _road_y(-1100), -1100))

func _road_y(z: float) -> float:
	return preload("res://world/road/road_profile.gd").height_at(z)

func _road_band(label: String, center_x: float, width: float, top_offset: float, thickness: float, color: Color, solid: bool = false) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sample_z: Array[float] = [-1215.0, -405.0, -205.0, 45.0]
	for z: int in range(-1215, 46, 5):
		if not sample_z.has(float(z)):
			sample_z.append(float(z))
	sample_z.sort()
	var left: float = center_x - width * 0.5
	var right: float = center_x + width * 0.5
	for index: int in range(sample_z.size() - 1):
		var far_z: float = sample_z[index]
		var near_z: float = sample_z[index + 1]
		var far_y: float = _road_y(far_z) + top_offset
		var near_y: float = _road_y(near_z) + top_offset
		var a := Vector3(left, near_y, near_z)
		var b := Vector3(right, near_y, near_z)
		var c := Vector3(right, far_y, far_z)
		var d := Vector3(left, far_y, far_z)
		var drop := Vector3.DOWN * thickness
		_road_quad(surface, [a, b, c, d], Vector3.UP)
		_road_quad(surface, [a + drop, b + drop, c + drop, d + drop], Vector3.DOWN)
		_road_quad(surface, [a, a + drop, d + drop, d], Vector3.LEFT)
		_road_quad(surface, [b, b + drop, c + drop, c], Vector3.RIGHT)
		if index == 0:
			_road_quad(surface, [c, c + drop, d + drop, d], Vector3.FORWARD)
		if index == sample_z.size() - 2:
			_road_quad(surface, [a, a + drop, b + drop, b], Vector3.BACK)
	surface.generate_tangents()
	var mesh: ArrayMesh = surface.commit()
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = _surface(label, color)
	add_child(visual)
	if _production:
		_batch_meshes.append(visual)
	if solid:
		var body := StaticBody3D.new()
		body.name = label + "Collision"
		body.collision_layer = 1
		body.collision_mask = 0
		var collision := CollisionShape3D.new()
		var shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
		shape.backface_collision = true
		collision.shape = shape
		body.add_child(collision)
		add_child(body)

func _road_quad(surface: SurfaceTool, corners: Array[Vector3], outward: Vector3) -> void:
	var normal: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
	# Godot fronts are clockwise; explicit outward normals retain PBR lighting.
	var order: Array[int] = [0, 2, 1, 0, 3, 2]
	if normal.dot(outward) < 0.0:
		normal = -normal
		order = [0, 1, 2, 0, 2, 3]
	for index: int in order:
		var point: Vector3 = corners[index]
		surface.set_normal(normal)
		if absf(normal.y) > 0.5:
			surface.set_uv(Vector2(point.x, point.z))
		elif absf(normal.x) > 0.5:
			surface.set_uv(Vector2(point.z, -point.y))
		else:
			surface.set_uv(Vector2(point.x, -point.y))
		surface.add_vertex(point)

func _piazza() -> void:
	_box("Piazza", Vector3(0, -0.5, -18), Vector3(180, 1, 180), Color("c9c4b2"), true)
	_boundaries(Vector3(0, 0, -18), 88, 88)
	_box("Passaggio", Vector3(0, 0.015, 0), Vector3(8, 0.04, 75), Color("e1d6b9"))
	# Broad palazzo with central entrance and a portico; fictional simplified facade.
	_box("FacciataUniversita", Vector3(0, 9, -45), Vector3(72, 18, 10), Color("d6c3a2"), true)
	_box("CorniceUniversita", Vector3(0, 18.3, -45), Vector3(75, 0.7, 12), Color("aa9a81"))
	_box("Ingresso", Vector3(0, 3.5, -39.9), Vector3(8, 7, 0.2), Color("294c57"))
	_box("Architrave", Vector3(0, 7.6, -37), Vector3(16, 1.0, 6), Color("e8d7b3"))
	for x: float in [-6.0, -3.7, 3.7, 6.0]:
		_cylinder("ColonnaIngresso", Vector3(x, 3.7, -35.5), 0.45, 7.4, Color("eadfc7"))
	for i: int in range(14):
		var x: float = -32.5 + i * 5
		for y: float in [5.0, 11.5]:
			if absf(x) < 5 and y < 6:
				continue
			_box("FinestraAteneo", Vector3(x, y, -39.85), Vector3(2.0, 3.0, 0.15), Color("55767c"))
	_label("POLITECNICO\nPIAZZA LEONARDO", Vector3(0, 13.5, -39.7), 52)
	for x: float in [-26.0, 26.0]:
		_box("Prato", Vector3(x, 0.06, 5), Vector3(25, 0.14, 48), Color("84a076"))
		for z: float in [-15.0, 5.0, 24.0]:
			_tree(Vector3(x, 0, z), 1.6)
			_box("Seduta", Vector3(x - 4, 0.5, z + 4), Vector3(3, 0.8, 1), Color("9f8d73"))
	_label("PIAZZA LEO", Vector3(0, 3, 28), 55)
	_marker("PlayerSpawn", Vector3(0, 0, 20))
	_marker("Objective", Vector3(0, 0, -31))
	_marker("CompanionSpawn", Vector3(2, 0, 22))

func _lab() -> void:
	_box("PavimentoLab", Vector3(0, -0.4, -12), Vector3(24, 0.8, 48), Color("809c9f"), true)
	_box("PareteSinistra", Vector3(-12, 2, -12), Vector3(0.5, 4, 48), Color("c9dfdc"), true)
	_box("PareteDestra", Vector3(12, 2, -12), Vector3(0.5, 4, 48), Color("c9dfdc"), true)
	_box("PareteFondo", Vector3(0, 2, -36), Vector3(24, 4, 0.5), Color("c9dfdc"), true)
	_box("PareteIngresso", Vector3(0, 2, 12), Vector3(24, 4, 0.5), Color("c9dfdc"), true)
	for x: float in [-7.0, 7.0]:
		_box("PareteCorridoio", Vector3(x, 2, 1), Vector3(7, 4, 0.5), Color("d9e5d7"), true)
		for z: float in [-10.0, -24.0]:
			_box("BancoLab", Vector3(x, 0.9, z), Vector3(5, 1.8, 2), Color("426c78"), true)
			_box("DisplayLab", Vector3(x, 2.3, z), Vector3(1.8, 1.0, 0.25), Color("27404c"))
			_box("SegnaleDisplay", Vector3(x, 2.3, z + 0.15), Vector3(1.4, 0.12, 0.03), Color("87d7b7"))
	_box("TelaioPorta", Vector3(0, 3.6, 1), Vector3(7, 0.8, 0.7), Color("36717a"))
	_label("LABORATORIO\nROBOTICA", Vector3(0, 3.5, 1.5), 40)
	for z: float in [5.0, -7.0, -21.0]:
		_box("LuceSoffitto", Vector3(0, 4.1, z), Vector3(5, 0.12, 1), Color("e6f4d7"))
	_marker("PlayerSpawn", Vector3(0, 0, 8))
	_marker("Objective", Vector3(0, 0, 2))
	_marker("CompanionSpawn", Vector3(3, 0, -12))

func _graduation() -> void:
	_box("SpazioFinale", Vector3(0, -0.5, 0), Vector3(40, 1, 40), Color("d2c6a7"), true)
	_boundaries(Vector3.ZERO, 19, 19)
	_box("FondaleTemporaneo", Vector3(0, 3, -10), Vector3(22, 6, 0.6), Color("285f70"), true)
	_label("LA LAUREA\nMissione 4 · contenuto da definire", Vector3(0, 3.3, -9.65), 40)
	for x: float in [-14.0, 14.0]:
		_tree(Vector3(x, 0, -8), 1.4)
	_marker("PlayerSpawn", Vector3(0, 0, 8))
	_marker("Objective", Vector3(0, 0, -6))
	_marker("CompanionSpawn", Vector3(2, 0, 8))
