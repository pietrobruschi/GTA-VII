extends Node3D
## Mission 1 has explicit, repeat-safe stages.

const ROAD_PROFILE: Script = preload("res://world/road/road_profile.gd")

enum State { GREETING, APPROACH_CAR, ENTERING, DRIVING, ARRIVAL, COMPLETE }

var state: State = State.GREETING
var player: PlayerController
var car: VehicleController
var world: Node3D
var drive_elapsed: float = 0.0
var drive_distance: float = 0.0
var drive_seconds: float = 50.0
var minimum_distance: float = 800.0
var on_road: bool = false
var road_events: Node3D
var _content: Dictionary = {}
var _parents: Node3D
var _parent_models: Array[Node3D] = []
var _driver: Node3D
var _parents_interaction: Interactable
var _car_interaction: Interactable
var _objective_marker: Node3D
var _shot_camera: Camera3D
var _car_approach: Tween
var _entry_tween: Tween
var _greeting_started: bool = false
var _completed: bool = false
var _transition_started: bool = false
var _wave_time: float = 0.0
var _car_stop: Vector3 = Vector3(12, 0, 2)
var _arrival_z: float = -1000.0
var _last_progress: float = 0.0


func _ready() -> void:
	_load_content()
	MissionManager.start_mission(&"m01")
	GameState.checkpoint = &"village"
	world = load("res://world/santomobono/village.tscn").instantiate() as Node3D
	add_child(world)
	player = load("res://player/player.tscn").instantiate() as PlayerController
	add_child(player)
	player.teleport_to(_marker_position("PlayerSpawn", Vector3(0, 0, 10)))
	_car_stop = _marker_position("CarStop", Vector3(12, 0, 2))
	_build_parents()
	_build_car()
	_build_objective_marker()
	_shot_camera = Camera3D.new()
	_shot_camera.name = "MissionShotCamera"
	_shot_camera.fov = 60
	add_child(_shot_camera)
	CinematicDirector.finished.connect(_on_cinematic_finished)
	UI.show_hud()
	UI.set_drive_status(0, 0, 0)
	MissionManager.set_objective(&"greeting", "Saluta i genitori prima della partenza.")
	UI.show_banner("01 / LA PARTENZA", "Sant'Omobono Terme", 3.0)


func _load_content() -> void:
	var file: FileAccess = FileAccess.open("res://data/content/project.json", FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			_content = parsed.get("m01", {})
	drive_seconds = clampf(float(_content.get("drive_seconds", 50.0)), 45.0, 60.0)
	minimum_distance = clampf(float(_content.get("minimum_distance_metres", 800.0)), 500.0, 1000.0)
	if OS.is_debug_build() and "--dev-fast" in OS.get_cmdline_user_args():
		drive_seconds = 4.0
		minimum_distance = 45.0
		_arrival_z = -65.0


func _marker_position(id: String, fallback: Vector3) -> Vector3:
	var marker: Node3D = world.get_node_or_null("Markers/" + id) as Node3D
	return marker.global_position if marker != null else fallback


func _build_parents() -> void:
	_parents = Node3D.new()
	_parents.name = "PlaceholderParents"
	add_child(_parents)
	_parents.position = _marker_position("Parents", Vector3(0, 0, 3))
	for side: float in [-1.0, 1.0]:
		var person: Node3D = CharacterArt.create_person("father" if side < 0 else "mother", Color("718888") if side < 0 else Color("d5a469"))
		person.position.x = side * 0.85
		person.rotation.y = PI
		_parents.add_child(person)
		_parent_models.append(person)
		_label(person, "Padre" if side < 0 else "Madre", Vector3(0, 2.25, 0), Color("f7e5be"))
	_parents_interaction = Interactable.new()
	_parents_interaction.name = "GreetParents"
	_parents_interaction.prompt_text = "E / Invio · Saluta i genitori"
	_parents_interaction.interaction_range = 3.6
	_parents.add_child(_parents_interaction)
	_parents_interaction.interacted.connect(_begin_greeting)


func _build_car() -> void:
	car = load("res://vehicles/car.tscn").instantiate() as VehicleController
	car.name = "MissionCar"
	add_child(car)
	car.reset_to(_car_stop + Vector3(0, 0, 20))
	car.set_control_enabled(false)
	_driver = CharacterArt.create_person("driver", Color("537983"))
	_driver.name = "FictionalDriver"
	_driver.scale = Vector3.ONE * 0.62
	_driver.position = Vector3(-0.4, 0.28, 0)
	car.add_child(_driver)
	_car_interaction = Interactable.new()
	_car_interaction.name = "EnterCar"
	_car_interaction.prompt_text = "E / Invio · Ruba l'auto"
	_car_interaction.interaction_range = 3.0
	_car_interaction.interaction_enabled = false
	_car_interaction.position = Vector3(-1.3, 0, 0.1)
	car.add_child(_car_interaction)
	_car_interaction.interacted.connect(_begin_entering)


func _label(parent: Node3D, text: String, at: Vector3, color: Color) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = text
	label.position = at
	label.font_size = 34
	label.pixel_size = 0.009
	label.modulate = color
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
	return label


func _build_objective_marker() -> void:
	_objective_marker = Node3D.new()
	_objective_marker.name = "ObjectiveBeacon"
	add_child(_objective_marker)
	var icon: MeshInstance3D = MeshInstance3D.new()
	var diamond: SphereMesh = SphereMesh.new()
	diamond.radius = 0.35
	diamond.height = 0.9
	diamond.radial_segments = 4
	diamond.rings = 1
	icon.mesh = diamond
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color("f4c76b")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	icon.material_override = material
	icon.position.y = 3.4
	_objective_marker.add_child(icon)


func _process(delta: float) -> void:
	_wave_time += delta
	if is_instance_valid(_parents) and _parents.visible:
		for index: int in range(_parent_models.size()):
			var model: Node3D = _parent_models[index]
			CharacterArt.set_wave_pose(model, _wave_time, float(index))
	if is_instance_valid(_objective_marker):
		_objective_marker.rotation.y += delta * 1.5
		_objective_marker.position = _objective_position()
	if is_instance_valid(player) and is_instance_valid(car):
		var origin: Vector3 = car.global_position if state >= State.DRIVING else player.global_position
		var heading: float = car.global_rotation.y if state >= State.DRIVING else player.get_camera().global_rotation.y
		UI.set_navigation(_objective_position(), origin, heading)


func _objective_position() -> Vector3:
	match state:
		State.GREETING:
			return _parents.global_position
		State.APPROACH_CAR, State.ENTERING:
			return car.global_position
		State.DRIVING:
			return Vector3(0, ROAD_PROFILE.height_at(_arrival_z), _arrival_z) if on_road else Vector3(12, 0, -75)
		_:
			return car.global_position


func _begin_greeting(_actor: Node3D) -> void:
	if state != State.GREETING or _greeting_started:
		return
	_greeting_started = true
	_parents_interaction.interaction_enabled = false
	player.set_control_enabled(false)
	UI.set_subtitle(str(_content.get("greeting_speaker", "Padre e Madre")), str(_content.get("greeting", "Buon viaggio Ric! Non dimenticarti la giacca!")))
	UI.play_meow()
	CinematicDirector.play(&"m01_greeting", 4.5)


func _start_car_encounter() -> void:
	if state != State.GREETING:
		return
	state = State.APPROACH_CAR
	UI.set_subtitle("", "")
	player.set_control_enabled(true)
	UI.block_gameplay_input()
	MissionManager.set_objective(&"get_car", "Procurati un'auto: raggiungila e premi E / Invio per rubarla.")
	_car_approach = create_tween()
	_car_approach.tween_property(car, "global_position", _car_stop + Vector3.UP * 0.08, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_car_approach.finished.connect(func() -> void:
		if state == State.APPROACH_CAR:
			_car_interaction.interaction_enabled = true
			UI.show_banner("SERVE UN'AUTO!", "Raggiungi la portiera del conducente", 2.8)
	)


func _begin_entering(_actor: Node3D) -> void:
	if state != State.APPROACH_CAR or not _car_interaction.interaction_enabled:
		return
	state = State.ENTERING
	_car_interaction.interaction_enabled = false
	player.set_control_enabled(false)
	car.set_driver_door_open(true)
	_driver.reparent(self, true)
	_driver.scale = Vector3.ONE
	_driver.global_position = car.global_position + Vector3(-0.9, 0.28, 0.1)
	_driver.rotation = Vector3(0, PI / 2.0, 0)
	player.teleport_to(car.global_position + Vector3(-1.65, 0, 0.35))
	var visual: Node3D = player.get_node("GraduateVisual") as Node3D
	visual.rotation.y = -PI / 2.0
	_set_grab_pose(true)
	UI.show_banner("FURTO D'AUTO", "", 2.2)
	UI.set_subtitle("Conducente", str(_content.get("driver", "Ehi! Quella è la mia macchina!")))
	_shot_camera.global_position = car.global_position + Vector3(-7.2, 3.8, 6.6)
	_shot_camera.look_at(car.global_position + Vector3(-1.5, 1.0, 0.4))
	_shot_camera.make_current()
	# Reach -> pull the driver through the open door -> shove/fall -> enter.
	# One tween is killed on skip; finalization applies exactly the same poses.
	_entry_tween = create_tween()
	_entry_tween.tween_interval(0.45)
	_entry_tween.tween_property(_driver, "global_position", car.global_position + Vector3(-2.15, 0.03, 0.3), 0.9)
	_entry_tween.parallel().tween_property(player, "global_position", car.global_position + Vector3(-2.9, 0.03, 0.4), 0.9)
	# Step around the extracted driver before pushing outwards, avoiding a
	# through-the-body crossover between the two procedural figures.
	_entry_tween.tween_property(player, "global_position", car.global_position + Vector3(-1.5, 0.03, 1.1), 0.45)
	_entry_tween.parallel().tween_property(visual, "rotation:y", PI / 2.0, 0.3)
	_entry_tween.tween_property(_driver, "global_position", car.global_position + Vector3(-3.9, 0.36, 1.1), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_entry_tween.parallel().tween_property(_driver, "rotation:z", PI / 2.0, 0.65)
	_entry_tween.parallel().tween_property(player, "global_position", car.global_position + Vector3(-2.25, 0.03, 1.1), 0.45)
	_entry_tween.tween_callback(func() -> void: _set_grab_pose(false))
	_entry_tween.tween_interval(0.8)
	_entry_tween.tween_property(player, "global_position", car.global_position + Vector3(-0.95, 0.03, 0.2), 1.4)
	_entry_tween.parallel().tween_property(visual, "rotation:y", -PI / 2.0, 0.3)
	CinematicDirector.play(&"m01_enter", 5.4)


func _set_grab_pose(enabled: bool) -> void:
	var visual: Node3D = player.get_node("GraduateVisual") as Node3D
	for joint_name: String in ["LeftArm", "RightArm"]:
		var arm: Node3D = visual.get_node_or_null(joint_name) as Node3D
		if arm != null:
			arm.rotation.x = PI * 0.48 if enabled else 0.0


func _apply_driver_ground_pose() -> void:
	_driver.global_position = car.global_position + Vector3(-3.9, 0.36, 1.1)
	_driver.rotation = Vector3(0, PI / 2.0, PI / 2.0)
	_driver.set_meta("pulled_and_shoved", true)


func _start_driving() -> void:
	if state != State.ENTERING:
		return
	if _entry_tween != null and _entry_tween.is_running():
		_entry_tween.kill()
	_apply_driver_ground_pose()
	_set_grab_pose(false)
	player.hide()
	player.set_control_enabled(false)
	car.set_driver_door_open(false)
	car.set_control_enabled(true)
	state = State.DRIVING
	UI.block_gameplay_input()
	UI.set_subtitle("", "")
	UI.set_prompt("W / ↑ · Accelera   S / ↓ · Frena e retro   A D / ← → · Sterza   R · Recupera auto")
	MissionManager.set_objective(&"departure", "Segui la strada verso Milano e lascia il paese.")
	UI.show_banner("SI PARTE!", "Guida con WASD o con le frecce", 2.5)


func _physics_process(delta: float) -> void:
	if state != State.DRIVING:
		return
	if not on_road:
		if car.global_position.z <= -72.0 and absf(car.global_position.x - 12.0) < 9.0:
			_enter_road()
		elif car.global_position.y < -5.0 or absf(car.global_position.x) > 78 or car.global_position.z > 60:
			recover_vehicle()
		return
	var current_progress: float = maxf(0.0, 10.0 - car.global_position.z)
	if current_progress > _last_progress + 0.2 * delta and car.speed > 0.5:
		drive_elapsed += delta
		_last_progress = current_progress
		drive_distance = current_progress
	UI.set_drive_status(drive_elapsed, drive_seconds, car.speed)
	if car.global_position.y < ROAD_PROFILE.height_at(car.global_position.z) - 5.0 or absf(car.global_position.x) > 11.0 or car.global_position.z > 40.0:
		recover_vehicle()
	if drive_elapsed >= drive_seconds and drive_distance >= minimum_distance and car.global_position.z <= _arrival_z:
		_begin_arrival()


func _enter_road() -> void:
	if on_road or state != State.DRIVING:
		return
	on_road = true
	remove_child(world)
	world.queue_free()
	world = load("res://world/road/road.tscn").instantiate() as Node3D
	add_child(world)
	road_events = load("res://missions/m01/road_events.gd").new() as Node3D
	world.add_child(road_events)
	road_events.call("configure", car)
	road_events.connect("event_occurred", _on_road_event)
	road_events.connect("encounter_completed", _on_road_encounter)
	_parents.hide()
	_driver.hide()
	car.reset_to(Vector3(0, 0, 10))
	# Reserve enough road for the full configurable 45–60s requirement even
	# when the accelerator is held continuously. Progress never decreases,
	# including after recovery; reversing cannot farm the journey timer.
	if drive_seconds >= 45.0:
		car.maximum_speed = minf(car.maximum_speed, 1100.0 / (drive_seconds + 1.0))
	car.set_control_enabled(true)
	_last_progress = 0.0
	UI.show_banner("VERSO MILANO", "Schiva gli esami · attenzione agli attraversamenti!", 3.0)
	MissionManager.set_objective(&"drive", "Guida verso Milano: evita gli esami sulla strada. R recupera l'auto.")


func _on_road_event(text: String) -> void:
	if state == State.DRIVING:
		UI.show_banner(text, "", 1.8)

func _on_road_encounter(kind: StringName, _actor_id: String) -> void:
	if state != State.DRIVING:
		return
	match kind:
		&"exam_passed", &"ball_hit":
			UI.play_character_celebration()
		&"pedestrian_hit":
			UI.play_character_voice(&"multi_miao")


func recover_vehicle() -> void:
	if state == State.APPROACH_CAR:
		if _car_approach != null and _car_approach.is_running():
			_car_approach.kill()
		car.reset_to(_car_stop)
		_car_interaction.interaction_enabled = true
		UI.show_banner("AUTO RECUPERATA", "L'auto ti aspetta al punto di partenza", 2.0)
	elif state == State.DRIVING:
		if on_road:
			var resume_z: float = clampf(10.0 - _last_progress, -1160.0, 10.0)
			var safe: Vector3 = road_events.call("safe_recovery_position", resume_z) if is_instance_valid(road_events) else Vector3(0, ROAD_PROFILE.height_at(resume_z) + 0.12, resume_z)
			car.reset_to(safe)
		else:
			car.reset_to(Vector3(12, 0, clampf(car.global_position.z, -65.0, 2.0)))
		car.set_control_enabled(true)
		UI.show_banner("DI NUOVO IN STRADA", "Progressi del tragitto conservati", 1.8)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_vehicle") and not event.is_echo() and not UI.is_gameplay_input_blocked():
		recover_vehicle()
		get_viewport().set_input_as_handled()


func _begin_arrival() -> void:
	if state != State.DRIVING:
		return
	state = State.ARRIVAL
	car.set_control_enabled(false)
	UI.set_prompt("")
	UI.set_drive_status(0, 0, 0)
	UI.set_subtitle("", "Milano, prossima fermata: Piazza Leonardo.")
	_shot_camera.global_position = car.global_position + Vector3(-7, 4.5, -6)
	_shot_camera.look_at(car.global_position + Vector3.UP)
	_shot_camera.make_current()
	CinematicDirector.play(&"m01_arrival", 3.0)


func _on_cinematic_finished(id: StringName) -> void:
	match id:
		&"m01_greeting":
			_start_car_encounter()
		&"m01_enter":
			_start_driving()
		&"m01_arrival":
			_finish_mission()
		&"m01_success":
			_transition_to_piazza()


func _finish_mission() -> void:
	if state != State.ARRIVAL or _completed:
		return
	_completed = true
	state = State.COMPLETE
	MissionManager.complete_mission(&"m01")
	GameState.checkpoint = &"piazza"
	GameState.mission_id = &"m02"
	GameState.objective_id = &"arrival"
	GameState.save_checkpoint()
	UI.set_subtitle("", "")
	UI.show_banner("MISSION PASSED", "La Partenza · benvenuto a Milano", 3.5)
	CinematicDirector.play(&"m01_success", 2.8)


func _transition_to_piazza() -> void:
	if state != State.COMPLETE or _transition_started:
		return
	_transition_started = true
	SceneRouter.go_to_with_splash(&"piazza", &"villa")
