class_name CharacterArt
extends RefCounted
## Original procedural people. Role details come from the user's direction;
## faces remain fictional, with no identity inferred from reference photographs.

static var _materials: Dictionary = {}

static func clear_cache() -> void:
	_materials.clear()

static func material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _materials.has(key):
		var result := StandardMaterial3D.new()
		result.albedo_color = color
		result.roughness = 0.87
		_materials[key] = result
	return _materials[key]

static func box(parent: Node3D, label: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material(color)
	instance.position = pos
	parent.add_child(instance)
	return instance

static func sphere(parent: Node3D, label: String, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 5
	instance.mesh = mesh
	instance.material_override = material(color)
	instance.position = pos
	parent.add_child(instance)
	return instance

static func create_person(role: String, shirt: Color) -> Node3D:
	var person := Node3D.new()
	person.name = role.capitalize()
	person.set_meta("character_role", role)
	var skin := Color("d9a67f")
	var trousers := Color("283948")
	box(person, "LeftLeg", Vector3(0.19, 0.65, 0.22), Vector3(-0.13, 0.4, 0.0), trousers)
	box(person, "RightLeg", Vector3(0.19, 0.65, 0.22), Vector3(0.13, 0.4, 0.0), trousers)
	box(person, "LeftShoe", Vector3(0.22, 0.15, 0.36), Vector3(-0.13, 0.08, -0.05), Color("e9e2cc"))
	box(person, "RightShoe", Vector3(0.22, 0.15, 0.36), Vector3(0.13, 0.08, -0.05), Color("e9e2cc"))
	box(person, "Torso", Vector3(0.57, 0.61, 0.35), Vector3(0, 1.0, 0), shirt)
	if role == "graduate":
		sphere(person, "Hood", 0.26, 0.34, Vector3(0, 1.28, 0.05), shirt.darkened(0.12))
	sphere(person, "Head", 0.23, 0.43, Vector3(0, 1.58, -0.015), skin)
	_curly_hair(person, role)
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "LeftArm" if side < 0 else "RightArm"
		# Shoulder sits outside the torso; the right-arm wave uses positive Z.
		arm.position = Vector3(side * 0.39, 1.23, 0)
		person.add_child(arm)
		box(arm, "Sleeve", Vector3(0.19, 0.43, 0.22), Vector3(0, -0.2, 0), shirt)
		sphere(arm, "Hand", 0.105, 0.21, Vector3(0, -0.45, 0), skin)
		sphere(person, "Eye", 0.027, 0.05, Vector3(side * 0.082, 1.61, -0.222), Color("222f36"))
	box(person, "Smile", Vector3(0.075, 0.015, 0.015), Vector3(0, 1.49, -0.222), Color("985b4e"))
	if role == "graduate":
		_cat_badge(person)
	elif role == "father":
		_tennis_badge(person)
	elif role == "mother":
		_blanket(person)
	return person

static func set_wave_pose(person: Node3D, time: float, phase: float = 0.0) -> void:
	var arm: Node3D = person.get_node_or_null("RightArm") as Node3D
	if arm == null:
		return
	# The sleeve points along -Y. Positive Z swings it towards +X, away from
	# this shoulder and face. Negative Z was the old through-the-torso wave.
	arm.rotation = Vector3(0.0, 0.0, 2.25 + sin(time * 5.0 + phase) * 0.22)

static func _curly_hair(person: Node3D, role: String) -> void:
	var color := Color("382f2d") if role == "graduate" else Color("5c5145")
	if role == "mother":
		color = Color("503729")
	var points: Array[Vector3] = []
	# A fitted cap under the curls prevents holes without covering the eyes.
	sphere(person, "Hair", 0.233, 0.24, Vector3(0, 1.73, 0.025), color)
	for ring: int in range(4):
		var elevation: float = 0.15 + float(ring) * 0.40
		var count: int = 15 if ring < 3 else 9
		for index: int in range(count):
			var angle: float = TAU * float(index) / float(count) + float(ring % 2) * 0.18
			var radial: float = cos(elevation)
			points.append(Vector3(cos(angle) * radial * 0.225,
				1.70 + sin(elevation) * 0.135,
				0.022 + sin(angle) * radial * 0.218))
	if role == "mother":
		# Back and side ringlets extend to the shoulders, leaving the face free.
		for layer: int in range(5):
			for index: int in range(10):
				var angle: float = PI * float(index) / 9.0
				var radius: float = 0.225 + sin(float(layer) * 0.8) * 0.025
				points.append(Vector3(cos(angle) * radius,
					1.61 - float(layer) * 0.072,
					0.028 + sin(angle) * 0.225))
	var curl_mesh := SphereMesh.new()
	curl_mesh.radius = 0.062
	curl_mesh.height = 0.112
	curl_mesh.radial_segments = 7
	curl_mesh.rings = 3
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = curl_mesh
	instances.instance_count = points.size()
	for index: int in range(points.size()):
		var size: float = 0.88 + float(index % 5) * 0.045
		var basis := Basis.IDENTITY.scaled(Vector3(size, 1.05 + float(index % 3) * 0.07, size))
		instances.set_instance_transform(index, Transform3D(basis, points[index]))
	var curls := MultiMeshInstance3D.new()
	curls.name = "CurlyHair"
	curls.multimesh = instances
	curls.material_override = material(color)
	person.add_child(curls)

static func _cat_badge(person: Node3D) -> void:
	# Original cream cat badge: triangular ears, eyes and whiskers.
	box(person, "CatBadge", Vector3(0.27, 0.23, 0.016), Vector3(0, 1.03, -0.184), Color("f6e6bd"))
	for side: float in [-1.0, 1.0]:
		var ear := box(person, "CatEar", Vector3(0.09, 0.1, 0.018), Vector3(side * 0.09, 1.17, -0.185), Color("f6e6bd"))
		ear.rotation.z = side * 0.3
		box(person, "CatEye", Vector3(0.032, 0.045, 0.018), Vector3(side * 0.06, 1.05, -0.2), Color("263e43"))
		box(person, "Whisker", Vector3(0.1, 0.012, 0.02), Vector3(side * 0.115, 0.99, -0.2), Color("263e43"))
	box(person, "CatNose", Vector3(0.035, 0.025, 0.02), Vector3(0, 1.01, -0.2), Color("b84c45"))

static func _mark_segment(surface: SurfaceTool, a: Vector2, b: Vector2, width: float, z: float) -> void:
	var normal: Vector2 = (b - a).normalized().orthogonal() * width * 0.5
	var points: Array[Vector2] = [a + normal, a - normal, b - normal, a + normal, b - normal, b + normal]
	for point: Vector2 in points:
		surface.set_normal(Vector3.FORWARD)
		surface.add_vertex(Vector3(point.x, point.y, z))

static func _tennis_badge(person: Node3D) -> void:
	var art := SurfaceTool.new()
	art.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector2(0.0, 1.105)
	var radius := Vector2(0.126, 0.152)
	for index: int in range(32):
		var a: float = TAU * float(index) / 32.0
		var b: float = TAU * float(index + 1) / 32.0
		_mark_segment(art, center + Vector2(cos(a), sin(a)) * radius,
			center + Vector2(cos(b), sin(b)) * radius, 0.014, -0.184)
	# Clipped strings and the shaft/grip form a racket printed on the shirt.
	for index: int in range(-3, 4):
		var x: float = float(index) * 0.028
		var extent: float = radius.y * sqrt(1.0 - pow(x / radius.x, 2.0))
		_mark_segment(art, center + Vector2(x, -extent), center + Vector2(x, extent), 0.0045, -0.186)
	for index: int in range(-4, 5):
		var y: float = float(index) * 0.028
		var extent: float = radius.x * sqrt(1.0 - pow(y / radius.y, 2.0))
		_mark_segment(art, center + Vector2(-extent, y), center + Vector2(extent, y), 0.0045, -0.186)
	_mark_segment(art, Vector2(0, 0.955), Vector2(0, 0.81), 0.020, -0.184)
	_mark_segment(art, Vector2(0, 0.86), Vector2(0, 0.775), 0.042, -0.185)
	var badge := MeshInstance3D.new()
	badge.name = "TennisRacketBadge"
	badge.mesh = art.commit()
	var ink: StandardMaterial3D = material(Color("fff0cc")).duplicate() as StandardMaterial3D
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	badge.material_override = ink
	badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	person.add_child(badge)
	var ball := sphere(person, "TennisBallBadge", 0.036, 0.072, Vector3(0.18, 1.01, -0.184), Color("d6ed68"))
	ball.scale.z = 0.18
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _blanket(person: Node3D) -> void:
	var blanket := Node3D.new()
	blanket.name = "ShoulderBlanket"
	person.add_child(blanket)
	var fabric := Color("8b658a")
	var border := Color("dfc3ad")
	# Closed back/sides and overlapping front panels read as a wrapped blanket,
	# with the right arm free above the shoulder for its outward wave.
	box(blanket, "BackWrap", Vector3(0.73, 0.84, 0.08), Vector3(0, 1.02, 0.21), fabric)
	for side: float in [-1.0, 1.0]:
		box(blanket, "SideWrap", Vector3(0.07, 0.73, 0.43), Vector3(side * 0.33, 0.98, 0.025), fabric)
		var panel := box(blanket, "FrontFold", Vector3(0.34, 0.79, 0.055), Vector3(side * 0.15, 0.99, -0.211), fabric.lightened(0.035 if side < 0 else 0.0))
		panel.rotation.z = side * 0.035
		box(blanket, "CreamEdging", Vector3(0.035, 0.78, 0.012), Vector3(side * 0.286, 0.985, -0.246), border)
		for stripe: int in range(3):
			box(blanket, "WovenStripe", Vector3(0.32, 0.021, 0.012), Vector3(side * 0.15, 0.72 + float(stripe) * 0.20, -0.247), border.darkened(0.14))
	# Small hanging fringe establishes soft cloth rather than a solid coat.
	for index: int in range(9):
		box(blanket, "Fringe", Vector3(0.022, 0.075, 0.022), Vector3(-0.28 + float(index) * 0.07, 0.57, -0.23), border)
