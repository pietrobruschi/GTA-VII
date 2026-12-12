extends RefCounted
## Original shell, joints, face display and wheel base inspired by the local reference.

static func build(actor: Node3D, variant: StringName) -> Dictionary:
	var rival: bool = variant == &"rival"
	var housing: StandardMaterial3D = _material(Color("b5ccce") if rival else Color("eee0bc"), 0.18, 0.32)
	var charcoal: StandardMaterial3D = _material(Color("24313b"), 0.24, 0.42)
	var rubber: StandardMaterial3D = _material(Color("141b25"), 0.05, 0.65)
	var hardware: StandardMaterial3D = _material(Color("6a8090"), 0.65, 0.34)
	var trim_color: Color = Color("67f4dc") if rival else Color("ffb453")
	var trim: StandardMaterial3D = _material(trim_color.darkened(0.23), 0.38, 0.34)
	var lit_trim: StandardMaterial3D = _emissive(trim_color, 0.72)
	var idle_color := Color("85e3f6")
	var powered_color: Color = Color("47fae1") if rival else Color("ff594d")
	var eyes: StandardMaterial3D = _emissive(idle_color, 0.7)
	var screen: StandardMaterial3D = _material(Color("111e31"), 0.3, 0.20)
	var chassis: Node3D = _joint(actor, "WheeledBase", Vector3.ZERO)
	_rbox(chassis, "BaseShell", Vector3(0, 0.136, 0), Vector3(0.70, 0.23, 0.58), 0.085, charcoal)
	_rbox(chassis, "TopRim", Vector3(0, 0.217, 0), Vector3(0.61, 0.072, 0.49), 0.032, housing)
	_rbox(chassis, "FrontStatusBar", Vector3(0, 0.15, -0.282), Vector3(0.31, 0.035, 0.018), 0.008, lit_trim)
	for side: float in [-1.0, 1.0]:
		var roller: MeshInstance3D = _cylinder(chassis, "Roller", Vector3(side * 0.274, 0.095, 0.0), 0.092, 0.151, rubber)
		roller.rotation.z = PI * 0.5
		var hub: MeshInstance3D = _cylinder(chassis, "Hub", Vector3(side * 0.353, 0.095, 0.0), 0.043, 0.016, hardware)
		hub.rotation.z = PI * 0.5
	_rbox(actor, "RibbedColumnCore", Vector3(0, 0.452, 0), Vector3(0.402, 0.44, 0.32), 0.08, rubber)
	for rib: int in range(10):
		var depth: float = 0.363 + absf(float(rib) - 4.5) * 0.004
		_rbox(actor, "ColumnBellow", Vector3(0, 0.275 + float(rib) * 0.039, 0), Vector3(0.453, 0.025, depth), 0.0105, charcoal)

	var rig: Node3D = _joint(actor, "BodyPivot", Vector3(0, 0.64, 0))
	_rbox(rig, "ChestHousing", Vector3(0, 0.27, 0), Vector3(0.58, 0.56, 0.40), 0.106, housing)
	_rbox(rig, "ChestInset", Vector3(0, 0.29, -0.196), Vector3(0.40, 0.37, 0.045), 0.018, charcoal)
	_rbox(rig, "ServicePlate", Vector3(0, 0.29, -0.22), Vector3(0.365, 0.33, 0.043), 0.018, housing)
	_rbox(rig, "ChestStripe", Vector3(0, 0.19, -0.245), Vector3(0.24, 0.028, 0.012), 0.005, trim)
	_label(rig, "R-02" if rival else "R-01", Vector3(0, 0.32, -0.246))
	for slot: int in range(3):
		_rbox(rig, "RearVent", Vector3(0, 0.23 + float(slot) * 0.045, 0.201), Vector3(0.26, 0.015, 0.012), 0.005, rubber)
	_cylinder(rig, "Collar", Vector3(0, 0.551, 0), 0.177, 0.049, housing)
	_cylinder(rig, "NeckJoint", Vector3(0, 0.61, 0), 0.093, 0.111, charcoal)

	var head: Node3D = _joint(rig, "HeadPivot", Vector3(0, 0.673, 0))
	_rbox(head, "HeadHousing", Vector3(0, 0.17, 0), Vector3(0.63, 0.416, 0.393), 0.085, housing)
	_rbox(head, "DisplayBezel", Vector3(0, 0.162, -0.193), Vector3(0.547, 0.321, 0.064), 0.03, charcoal)
	_rbox(head, "FaceDisplay", Vector3(0, 0.162, -0.229), Vector3(0.498, 0.278, 0.034), 0.015, screen)
	_rbox(head, "TopSensor", Vector3(0, 0.375, -0.021), Vector3(0.18, 0.032, 0.115), 0.014, charcoal)
	_rbox(head, "SensorLens", Vector3(0.022, 0.375, -0.08), Vector3(0.044, 0.015, 0.01), 0.004, lit_trim)
	var main_eyes: Array[MeshInstance3D] = []
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = _rbox(head, "PillEye", Vector3(side * 0.105, 0.196, -0.249), Vector3(0.057, 0.107, 0.013), 0.006, eyes)
		eye.rotation.z = -side * 0.13 if not rival else 0.0
		main_eyes.append(eye)
		var cap: MeshInstance3D = _cylinder(head, "HeadSideCap", Vector3(side * 0.317, 0.155, 0.032), 0.082, 0.031, hardware)
		cap.rotation.z = PI * 0.5
		var led: MeshInstance3D = _cylinder(head, "HeadSideLight", Vector3(side * 0.334, 0.155, 0.032), 0.046, 0.014, lit_trim)
		led.rotation.z = PI * 0.5
	# A small display smile breaks the flat faceplate silhouette.
	for segment: int in range(5):
		var offset: float = float(segment - 2)
		var mouth: MeshInstance3D = _rbox(head, "Smile", Vector3(offset * 0.025, 0.079 + offset * offset * 0.003, -0.249), Vector3(0.028, 0.013, 0.012), 0.005, eyes)
		mouth.rotation.z = 0.16 * offset

	var shoulders: Array[Node3D] = []
	var elbows: Array[Node3D] = []
	var wrist: Node3D
	for side: float in [-1.0, 1.0]:
		var shoulder: Node3D = _joint(rig, "ShoulderLeft" if side < 0 else "ShoulderRight", Vector3(side * 0.335, 0.427, 0.005))
		shoulders.append(shoulder)
		var motor: MeshInstance3D = _cylinder(shoulder, "ShoulderMotor", Vector3.ZERO, 0.118, 0.15, charcoal)
		motor.rotation.z = PI * 0.5
		var plate: MeshInstance3D = _cylinder(shoulder, "ShoulderCap", Vector3(side * 0.085, 0, 0), 0.079, 0.034, housing)
		plate.rotation.z = PI * 0.5
		_rbox(shoulder, "UpperArm", Vector3(0, -0.148, 0), Vector3(0.152, 0.288, 0.162), 0.065, charcoal)
		var elbow: Node3D = _joint(shoulder, "Elbow", Vector3(0, -0.28, 0))
		elbows.append(elbow)
		var hinge: MeshInstance3D = _cylinder(elbow, "ElbowHinge", Vector3.ZERO, 0.08, 0.15, hardware)
		hinge.rotation.z = PI * 0.5
		_rbox(elbow, "Forearm", Vector3(0, -0.126, 0), Vector3(0.142, 0.245, 0.145), 0.055, charcoal)
		_rbox(elbow, "ArmCuff", Vector3(0, -0.221, 0), Vector3(0.148, 0.056, 0.151), 0.022, trim)
		wrist = _joint(elbow, "Wrist", Vector3(0, -0.26, 0))
		_rbox(wrist, "GripperPalm", Vector3(0, -0.02, 0), Vector3(0.106, 0.085, 0.099), 0.03, hardware)
		for finger: float in [-1.0, 1.0]:
			var gripper: MeshInstance3D = _rbox(wrist, "GripperJaw", Vector3(finger * 0.047, -0.069, -0.017), Vector3(0.031, 0.072, 0.045), 0.013, charcoal)
			gripper.rotation.z = -finger * 0.24

	var emitter: Dictionary = _build_emitter(wrist, charcoal, housing, trim)
	return {
		"rig": rig, "head": head, "shoulders": shoulders, "elbows": elbows,
		"eyes": main_eyes, "eye_material": eyes, "idle_color": idle_color, "powered_color": powered_color,
		"blaster": emitter.blaster, "muzzle": emitter.muzzle,
	}


static func _build_emitter(wrist: Node3D, dark: StandardMaterial3D, shell: StandardMaterial3D, trim: StandardMaterial3D) -> Dictionary:
	# Rounded oversized coils and a luminous cap identify a fictional pulse prop.
	var blaster: Node3D = _joint(wrist, "PulseEmitter", Vector3(0, -0.045, -0.047))
	blaster.rotation.x = -PI * 0.5
	blaster.hide()
	var light: StandardMaterial3D = _emissive(Color("a3efff"), 1.8)
	_rbox(blaster, "PulseHousing", Vector3(0, 0.067, -0.08), Vector3(0.196, 0.153, 0.285), 0.056, shell)
	_rbox(blaster, "PulseGrip", Vector3(0, -0.005, 0.005), Vector3(0.099, 0.161, 0.103), 0.043, dark)
	for index: int in range(3):
		var coil: MeshInstance3D = _cylinder(blaster, "PulseCoil", Vector3(0, 0.063, -0.124 - float(index) * 0.065), 0.088, 0.027, trim)
		coil.rotation.x = PI * 0.5
	var lens: MeshInstance3D = _cylinder(blaster, "PulseLens", Vector3(0, 0.063, -0.29), 0.072, 0.05, light)
	lens.rotation.x = PI * 0.5
	var muzzle := Marker3D.new()
	muzzle.name = "PulseOrigin"
	muzzle.position = Vector3(0, 0.063, -0.319)
	blaster.add_child(muzzle)
	return {"blaster": blaster, "muzzle": muzzle}


static func _label(parent: Node3D, code: String, position: Vector3) -> void:
	var label := Label3D.new()
	label.name = "SerialNumber"
	label.text = code
	label.font_size = 24
	label.pixel_size = 0.0017
	label.outline_size = 0
	label.modulate = Color("35424d")
	label.position = position
	label.rotation.y = PI
	parent.add_child(label)


static func _joint(parent: Node3D, label: String, position: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = position
	parent.add_child(pivot)
	return pivot


static func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat


static func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = _material(color, 0.0, 0.32)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat


static func _cylinder(parent: Node3D, label: String, position: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 20
	cylinder.rings = 0
	return _mesh(parent, label, position, cylinder, mat)


static func _rbox(parent: Node3D, label: String, position: Vector3, size: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	return _mesh(parent, label, position, _rounded_box(size, radius), mat)


static func _mesh(parent: Node3D, label: String, position: Vector3, shape: Mesh, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = shape
	instance.material_override = mat
	instance.position = position
	parent.add_child(instance)
	return instance


static func _rounded_box(size: Vector3, bevel: float) -> ArrayMesh:
	# Project each face grid onto the surface of an inset box rounded by a sphere.
	var half: Vector3 = size * 0.5
	var radius: float = minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.98)
	var inside: Vector3 = half - Vector3.ONE * radius
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for normal: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		var u: Vector3 = Vector3.RIGHT if absf(normal.y) > 0.5 else Vector3.UP
		var v: Vector3 = normal.cross(u)
		var columns: PackedFloat32Array = _bevel_axis(half.dot(u.abs()), radius)
		var rows: PackedFloat32Array = _bevel_axis(half.dot(v.abs()), radius)
		var start: int = verts.size()
		for y: float in rows:
			for x: float in columns:
				var corner: Vector3 = normal * half.dot(normal.abs()) + u * x + v * y
				var center: Vector3 = corner.clamp(-inside, inside)
				var surface_normal: Vector3 = (corner - center).normalized()
				verts.append(center + surface_normal * radius)
				normals.append(surface_normal)
		for row: int in range(rows.size() - 1):
			for col: int in range(columns.size() - 1):
				var a: int = start + row * columns.size() + col
				var b: int = a + columns.size()
				indices.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return result


static func _bevel_axis(half: float, radius: float) -> PackedFloat32Array:
	var inset: float = half - radius
	return PackedFloat32Array([-half, -inset - radius * 0.66, -inset - radius * 0.33, -inset, inset, inset + radius * 0.33, inset + radius * 0.66, half])
