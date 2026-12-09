extends Node3D
## Local decorative winter weather: no colliders, gameplay state or networking.
## One bounded MultiMesh draw; five non-colliding, metre-scaled snow layers.

const FLAKE_COUNT: int = 1400
var flake_count: int = FLAKE_COUNT
var simulation_time: float = 0.0
var building_footprints: Array[Rect2] = []
var flakes: MultiMeshInstance3D
var snow_material: ShaderMaterial
var accumulation_surfaces: Array[MeshInstance3D] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	name = "VillageSnow"
	_build_falling_snow()
	# Existing terrain top=-0.05, piazza=.005, road=.045, sidewalk=.16.
	_accumulation("GroundDusting", Vector3(0.0, -0.040, -15.0), Vector2(170.0, 190.0), 0.59)
	_accumulation("PiazzaDusting", Vector3(-6.0, 0.016, 5.0), Vector2(34.0, 35.0), 0.50)
	_accumulation("RoadDusting", Vector3(12.0, 0.051, -35.0), Vector2(8.0, 120.0), 0.45, true)
	for side: float in [-1.0, 1.0]:
		_accumulation("SidewalkDusting", Vector3(12.0 + side * 5.3, 0.169, -35.0), Vector2(2.4, 120.0), 0.67)

func _build_falling_snow() -> void:
	flakes = MultiMeshInstance3D.new()
	flakes.name = "FallingFlakes"
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_custom_data = true
	instances.instance_count = flake_count
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	instances.mesh = quad
	instances.custom_aabb = AABB(Vector3(-85, -1, -105), Vector3(170, 24, 175))
	var rng := RandomNumberGenerator.new()
	rng.seed = 190912
	for index: int in range(flake_count):
		instances.set_instance_transform(index, Transform3D.IDENTITY)
		instances.set_instance_custom_data(index, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	flakes.multimesh = instances
	snow_material = ShaderMaterial.new()
	snow_material.shader = preload("res://world/weather/falling_snow.gdshader")
	var roofs := PackedVector4Array()
	for index: int in range(10):
		if index < building_footprints.size():
			var footprint: Rect2 = building_footprints[index]
			roofs.append(Vector4(footprint.position.x, footprint.position.y, footprint.end.x, footprint.end.y))
		else:
			roofs.append(Vector4.ZERO)
	snow_material.set_shader_parameter("building_rects", roofs)
	snow_material.set_shader_parameter("building_count", mini(building_footprints.size(), 10))
	flakes.material_override = snow_material
	add_child(flakes)

func _accumulation(label: String, at: Vector3, size: Vector2, coverage: float, road: bool = false) -> void:
	var layer := MeshInstance3D.new()
	layer.name = label
	var plane := PlaneMesh.new()
	plane.size = size
	layer.mesh = plane
	layer.position = at
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/weather/snow_accumulation.gdshader")
	material.set_shader_parameter("coverage", coverage)
	material.set_shader_parameter("road_surface", road)
	layer.material_override = material
	add_child(layer)
	accumulation_surfaces.append(layer)

func _process(delta: float) -> void:
	simulation_time += delta
	snow_material.set_shader_parameter("snow_time", simulation_time)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var center: Vector3 = camera.global_position - camera.global_basis.z * 9.0
		center.y = 0.0
		snow_material.set_shader_parameter("field_center", center)
		snow_material.set_shader_parameter("eye_position", camera.global_position)
