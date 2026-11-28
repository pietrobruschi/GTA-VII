class_name CharacterArt
extends RefCounted
## Original, anonymous low-poly people. All faces are fictional placeholders.

static func material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.87
	return result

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
	var skin := Color("d9a67f")
	var trousers := Color("283948")
	box(person, "LeftLeg", Vector3(0.19, 0.65, 0.22), Vector3(-0.13, 0.4, 0.0), trousers)
	box(person, "RightLeg", Vector3(0.19, 0.65, 0.22), Vector3(0.13, 0.4, 0.0), trousers)
	box(person, "LeftShoe", Vector3(0.22, 0.15, 0.36), Vector3(-0.13, 0.08, -0.05), Color("e9e2cc"))
	box(person, "RightShoe", Vector3(0.22, 0.15, 0.36), Vector3(0.13, 0.08, -0.05), Color("e9e2cc"))
	box(person, "Torso", Vector3(0.57, 0.61, 0.35), Vector3(0, 1.0, 0), shirt)
	sphere(person, "Hood", 0.26, 0.34, Vector3(0, 1.28, 0.05), shirt.darkened(0.12))
	sphere(person, "Head", 0.23, 0.43, Vector3(0, 1.58, -0.015), skin)
	sphere(person, "Hair", 0.235, 0.24, Vector3(0, 1.73, 0.025), Color("382f2d") if role == "graduate" else Color("5c5145"))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "LeftArm" if side < 0 else "RightArm"
		arm.position = Vector3(side * 0.36, 1.23, 0)
		person.add_child(arm)
		box(arm, "Sleeve", Vector3(0.19, 0.43, 0.22), Vector3(0, -0.2, 0), shirt)
		sphere(arm, "Hand", 0.105, 0.21, Vector3(0, -0.45, 0), skin)
		sphere(person, "Eye", 0.027, 0.05, Vector3(side * 0.082, 1.61, -0.222), Color("222f36"))
	box(person, "Smile", Vector3(0.075, 0.015, 0.015), Vector3(0, 1.49, -0.222), Color("985b4e"))
	if role == "graduate":
		# Original cream cat badge: triangular ears, eyes and whiskers.
		box(person, "CatBadge", Vector3(0.27, 0.23, 0.016), Vector3(0, 1.03, -0.184), Color("f6e6bd"))
		for side: float in [-1.0, 1.0]:
			var ear := box(person, "CatEar", Vector3(0.09, 0.1, 0.018), Vector3(side * 0.09, 1.17, -0.185), Color("f6e6bd"))
			ear.rotation.z = side * 0.3
			box(person, "CatEye", Vector3(0.032, 0.045, 0.018), Vector3(side * 0.06, 1.05, -0.2), Color("263e43"))
			box(person, "Whisker", Vector3(0.1, 0.012, 0.02), Vector3(side * 0.115, 0.99, -0.2), Color("263e43"))
		box(person, "CatNose", Vector3(0.035, 0.025, 0.02), Vector3(0, 1.01, -0.2), Color("b84c45"))
	return person
