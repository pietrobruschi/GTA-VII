extends Control
## Original deterministic final sprint. Mission progression belongs to the owner.

signal begin_requested
signal retry_requested
signal completed

const ART: Script = preload("res://ui/m04/runner_art.gd")
const SPEED: float = 132.0
const FINISH_DISTANCE: float = 3200.0
const JUMP_LEAD: float = 90.0
const JUMP_SPEED: float = 700.0
const GRAVITY: float = 800.0
const GROUND_Y: float = 554.0
const FRONT_X: float = 265.0
const ROBOT_X: float = 210.0
const CONFIRM_KEYS: Array[Key] = [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_UP, KEY_W]

var mode: StringName = &"closed"
var distance: float = 0.0
var collected_ids: Array[String] = []
var passed_ids: Array[String] = []
var obstacles: Array[Dictionary] = [
	{"id": "relatore", "label": "Relatore", "x": 820.0, "width": 38.0, "height": 92.0},
	{"id": "controrelatore", "label": "Controrelatore", "x": 1740.0, "width": 38.0, "height": 92.0},
	{"id": "madre", "label": "Madre", "x": 2660.0, "width": 38.0, "height": 92.0},
]
var collectibles: Array[Dictionary] = [
	{"id": "corona", "label": "Corona", "x": 840.0, "height": 300.0},
	{"id": "bottiglia", "label": "Bottiglia", "x": 1760.0, "height": 300.0},
	{"id": "festoni", "label": "Festoni", "x": 2680.0, "height": 300.0},
]

var _jump_height: float = 0.0
var _jump_velocity: float = 0.0
var _clock: float = 0.0
var _input_armed: bool = false
var _arm_remaining: float = 0.0
var _modal: PanelContainer
var _shade: ColorRect
var _title: Label
var _description: Label
var _primary: Button
var _font: Font
var _bold: FontVariation

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeDB.fallback_font
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 0.7
	_build_modal()
	resized.connect(_layout_modal)
	_layout_modal()
	hide()

func _build_modal() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.025, 0.065, 0.08, 0.63)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal = PanelContainer.new()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("12323f")
	frame.border_color = Color("edbd63")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(14)
	frame.content_margin_left = 28
	frame.content_margin_right = 28
	frame.content_margin_top = 25
	frame.content_margin_bottom = 25
	_modal.add_theme_stylebox_override("panel", frame)
	add_child(_modal)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	_modal.add_child(content)
	_title = Label.new()
	_title.add_theme_font_override("font", _bold)
	_title.add_theme_font_size_override("font_size", 32)
	_title.add_theme_color_override("font_color", Color("f6cf83"))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_title)
	_description = Label.new()
	_description.add_theme_font_size_override("font_size", 21)
	_description.add_theme_color_override("font_color", Color("fff3da"))
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_description)
	_primary = Button.new()
	_primary.custom_minimum_size.y = 56
	_primary.add_theme_font_size_override("font_size", 21)
	_primary.add_theme_color_override("font_color", Color("17323b"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("edbd63")
	normal.set_corner_radius_all(8)
	_primary.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color("ffe2a6")
	_primary.add_theme_stylebox_override("hover", hover)
	_primary.add_theme_stylebox_override("pressed", hover)
	var focus: StyleBoxFlat = normal.duplicate()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color("fff3da")
	focus.set_border_width_all(3)
	_primary.add_theme_stylebox_override("focus", focus)
	_primary.pressed.connect(_request_primary)
	content.add_child(_primary)

func _layout_modal() -> void:
	if _modal == null:
		return
	var width: float = minf(700.0, maxf(260.0, size.x - 42.0))
	_modal.size.x = width
	_modal.position.x = (size.x - width) * 0.5
	_modal.reset_size()
	_modal.size.x = width
	_modal.position.y = maxf(14.0, (size.y - _modal.size.y) * 0.5)

func show_intro() -> void:
	mode = &"intro"
	_reset_course()
	show()
	_show_modal("LA DISCUSSIONE", "Salta Relatore, Controrelatore e Madre. Raccogli corona, bottiglia e festoni, poi raggiungi la pergamena.\n\nSpazio, ↑, W o clic per saltare. Tu e il robottino saltate insieme.", "Inizia la corsa")

func start_run() -> void:
	_reset_course()
	mode = &"running"
	show()
	_modal.hide()
	_shade.hide()
	_input_armed = false
	_arm_remaining = 0.15
	queue_redraw()

func retry() -> void:
	start_run()

func close_panel() -> void:
	mode = &"closed"
	_input_armed = false
	hide()

func _reset_course() -> void:
	distance = 0.0
	collected_ids.clear()
	passed_ids.clear()
	_jump_height = 0.0
	_jump_velocity = 0.0
	_clock = 0.0
	_input_armed = false
	queue_redraw()

func _show_modal(title: String, description: String, button: String) -> void:
	_title.text = title
	_description.text = description
	_primary.text = button
	_modal.show()
	_shade.show()
	_layout_modal.call_deferred()
	_focus_primary.call_deferred()

func _focus_primary() -> void:
	if is_inside_tree() and not is_queued_for_deletion() and is_visible_in_tree() and _modal.visible:
		_primary.grab_focus()

func _request_primary() -> void:
	if get_tree().paused:
		return
	if mode == &"intro":
		begin_requested.emit()
	elif mode == &"failed":
		retry_requested.emit()

func _process(delta: float) -> void:
	if mode != &"running":
		return
	_arm_remaining = maxf(0.0, _arm_remaining - delta)
	if _arm_remaining == 0.0 and not _confirmation_held():
		_input_armed = true
	# Short deterministic substeps preserve thin obstacle and pickup intersections
	# even when rendering stalls. The game clock and shared pause remain untouched.
	var remaining: float = delta
	while remaining > 0.000001 and mode == &"running":
		var step: float = minf(remaining, 1.0 / 120.0)
		_step(step)
		remaining -= step
	queue_redraw()

func _step(delta: float) -> void:
	_clock += delta
	distance = minf(FINISH_DISTANCE, distance + SPEED * delta)
	_jump_height += _jump_velocity * delta - 0.5 * GRAVITY * delta * delta
	_jump_velocity -= GRAVITY * delta
	if _jump_height <= 0.0:
		_jump_height = 0.0
		_jump_velocity = 0.0
	for obstacle: Dictionary in obstacles:
		if str(obstacle.id) in passed_ids:
			continue
		var x: float = FRONT_X + float(obstacle.x) - distance
		var left: float = x - float(obstacle.width) * 0.5
		var right: float = x + float(obstacle.width) * 0.5
		var intersects: bool = (left <= FRONT_X + 21.0 and right >= FRONT_X - 21.0) or (left <= ROBOT_X + 23.0 and right >= ROBOT_X - 23.0)
		if intersects and _jump_height < float(obstacle.height):
			_fail("Hai urtato %s. Anticipa un poco il salto e riprova." % str(obstacle.label))
			return
		if right < ROBOT_X - 23.0:
			passed_ids.append(str(obstacle.id))
	for item: Dictionary in collectibles:
		if str(item.id) in collected_ids:
			continue
		var at := Vector2(FRONT_X + float(item.x) - distance, GROUND_Y - float(item.height))
		if _pickup_reached(at):
			collected_ids.append(str(item.id))
		elif at.x < ROBOT_X - 65.0:
			_fail("Oggetto mancato: %s. Raccoglilo durante il salto e riprova." % str(item.label))
			return
	if distance >= FINISH_DISTANCE:
		if passed_ids.size() == obstacles.size() and collected_ids.size() == collectibles.size():
			mode = &"complete"
			_input_armed = false
			completed.emit()
		else:
			_fail("Mancano ancora ostacoli o oggetti. Riprova per conquistare la pergamena.")

func _pickup_reached(at: Vector2) -> bool:
	var graduate := Rect2(Vector2(FRONT_X - 21.0, GROUND_Y - _jump_height - 98.0), Vector2(42.0, 98.0))
	var robot := Rect2(Vector2(ROBOT_X - 23.0, GROUND_Y - _jump_height - 77.0), Vector2(46.0, 77.0))
	return graduate.grow(34.0).has_point(at) or robot.grow(34.0).has_point(at)

func jump() -> void:
	if mode == &"running" and _jump_height == 0.0 and not get_tree().paused:
		_jump_velocity = JUMP_SPEED

func _fail(reason: String) -> void:
	mode = &"failed"
	_input_armed = false
	_show_modal("Ancora un salto!", reason, "Riprova")

func _confirmation_held() -> bool:
	if Input.is_action_pressed("interact") or Input.is_action_pressed("skip_cinematic") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return true
	for code: Key in CONFIRM_KEYS:
		if Input.is_physical_key_pressed(code) or Input.is_key_pressed(code):
			return true
	return false

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed:
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code not in CONFIRM_KEYS:
			return
		get_viewport().set_input_as_handled()
		if key.echo:
			return
		if mode in [&"intro", &"failed"]:
			_request_primary()
		elif mode == &"running" and _input_armed:
			jump()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and mode == &"running":
		get_viewport().set_input_as_handled()
		if _input_armed:
			jump()

func _draw() -> void:
	if _font == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("102e3a"))
	var scale_factor: float = minf(size.x / 1280.0, size.y / 720.0)
	var origin: Vector2 = (size - Vector2(1280.0, 720.0) * scale_factor) * 0.5
	draw_set_transform(origin, 0.0, Vector2.ONE * scale_factor)
	ART.draw_course(self, distance, _jump_height, _clock, obstacles, collectibles, collected_ids, _font)
	draw_rect(Rect2(0, 0, 1280, 118), Color("12323f"))
	draw_string(_bold, Vector2(46, 45), "LA DISCUSSIONE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 28, Color("f6d18b"))
	draw_string(_font, Vector2(46, 78), "Salta, raccogli, conquista la pergamena.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color("d5e6db"))
	draw_string(_bold, Vector2(700, 42), "OSTACOLI  %d / 3" % passed_ids.size(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color("fff3da"))
	for index: int in range(collectibles.size()):
		var item: Dictionary = collectibles[index]
		var x: float = 785.0 + index * 160.0
		var collected: bool = str(item.id) in collected_ids
		ART.draw_item(self, str(item.id), Vector2(x, 78), 0.48, collected)
		draw_string(_font, Vector2(x + 24, 84), str(item.label), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("f6d18b") if collected else Color("8ca5a5"))
	var progress: float = clampf(distance / FINISH_DISTANCE, 0.0, 1.0)
	draw_rect(Rect2(46, 103, 1188, 4), Color("36535b"))
	draw_rect(Rect2(46, 103, 1188 * progress, 4), Color("edbd63"))
	draw_rect(Rect2(0, 628, 1280, 92), Color("12323f"))
	draw_string(_bold, Vector2(45, 668), "SPAZIO / ↑ / W / CLIC  ·  SALTA", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, Color("fff0cd"))
	draw_string(_font, Vector2(45, 698), "Tre salti per l’ultimo traguardo. Il robottino salta insieme a te.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("b7d0c8"))
	draw_string(_font, Vector2(1138, 678), "ESC · PAUSA", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("b7d0c8"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
