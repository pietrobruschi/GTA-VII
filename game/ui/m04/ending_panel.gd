extends Control
## Local graduation film, original drumroll and congratulations presentation.

signal ending_finished
signal replay_requested
signal menu_requested

const INK := Color("102b35")
const CREAM := Color("fff1cf")
const GOLD := Color("f6c970")
const MINT := Color("9fd7c2")

var mode: StringName = &"closed"
var duration: float = 6.0
var elapsed: float = 0.0
var video_player: VideoStreamPlayer
var drumroll_seconds: float = 2.0
var _drumroll: AudioStreamPlayer
var skip_button: Button
var replay_button: Button
var menu_button: Button

var _title: Label
var _message: Label
var _hint: Label
var _actions: VBoxContainer
var _bold_font: FontVariation
var _art_time: float = 0.0
var _arm_time: float = 0.0
var _input_armed: bool = false
var _skip_hold: float = 0.0
var _finished: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bold_font = FontVariation.new()
	_bold_font.base_font = ThemeDB.fallback_font
	_bold_font.variation_embolden = 0.65
	_build_interface()
	resized.connect(_layout)
	_layout()
	hide()


func _build_interface() -> void:
	_drumroll = AudioStreamPlayer.new()
	_drumroll.name = "GraduationDrumroll"
	_drumroll.bus = &"Master"
	if ResourceLoader.exists("res://audio/finale/drumroll.wav"):
		_drumroll.stream = load("res://audio/finale/drumroll.wav") as AudioStream
	add_child(_drumroll)
	video_player = VideoStreamPlayer.new()
	video_player.name = "FinalVideo"
	video_player.expand = true
	video_player.bus = &"Master"
	video_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video_player.finished.connect(_on_video_finished)
	add_child(video_player)
	video_player.hide()
	_title = _label(44, CREAM, true)
	_title.name = "EndingTitle"
	add_child(_title)
	_message = _label(22, MINT)
	_message.name = "EndingMessage"
	add_child(_message)
	_hint = _label(13, MINT)
	add_child(_hint)
	skip_button = _button("Salta video · Invio")
	skip_button.name = "SkipFinalVideo"
	skip_button.pressed.connect(_skip_requested)
	add_child(skip_button)
	_actions = VBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions.add_theme_constant_override("separation", 10)
	add_child(_actions)
	menu_button = _button("Torna al menu")
	menu_button.name = "EndingMenu"
	menu_button.pressed.connect(_request_menu)
	_actions.add_child(menu_button)
	replay_button = _button("Rigioca la discussione")
	replay_button.name = "EndingReplay"
	replay_button.pressed.connect(_request_replay)
	_actions.add_child(replay_button)
	menu_button.focus_neighbor_bottom = menu_button.get_path_to(replay_button)
	menu_button.focus_next = menu_button.get_path_to(replay_button)
	replay_button.focus_neighbor_top = replay_button.get_path_to(menu_button)
	replay_button.focus_next = replay_button.get_path_to(menu_button)


func _label(font_size: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_override("font", _bold_font)
	return label


func _button(words: String) -> Button:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size = Vector2(220, 45)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_focus_color", GOLD)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("21434a") if state != "pressed" else Color("315c57")
		style.border_color = GOLD if state in ["hover", "focus"] else Color("53756e")
		style.set_border_width_all(2 if state == "focus" else 1)
		style.set_corner_radius_all(7)
		style.content_margin_left = 18
		style.content_margin_right = 18
		button.add_theme_stylebox_override(state, style)
	return button


func _layout() -> void:
	var scale_factor: float = clampf(minf(size.x / 1280.0, size.y / 720.0), 0.7, 1.35)
	var margin: float = maxf(20.0, size.x * 0.065)
	_title.position = Vector2(margin, size.y * 0.075)
	_title.size = Vector2(size.x - margin * 2.0, 84.0 * scale_factor)
	_title.add_theme_font_size_override("font_size", roundi(44.0 * scale_factor))
	_message.position = Vector2(margin, _title.position.y + _title.size.y + 4.0)
	_message.size = Vector2(size.x - margin * 2.0, 78.0 * scale_factor)
	_message.add_theme_font_size_override("font_size", roundi(22.0 * scale_factor))
	var action_width: float = minf(340.0, size.x - margin * 2.0)
	_actions.position = Vector2((size.x - action_width) * 0.5, size.y - 126.0)
	_actions.size = Vector2(action_width, 100)
	skip_button.position = Vector2((size.x - action_width) * 0.5, size.y - 94.0)
	skip_button.size = Vector2(action_width, 45)
	_hint.position = Vector2(margin, size.y - 38.0)
	_hint.size = Vector2(size.x - margin * 2.0, 26)
	_layout_video()
	queue_redraw()


func _layout_video() -> void:
	var native := Vector2(16.0, 9.0)
	var texture: Texture2D = video_player.get_video_texture()
	if texture != null and texture.get_width() > 0 and texture.get_height() > 0:
		native = texture.get_size()
	var available := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	var fit: float = minf(available.x / native.x, available.y / native.y)
	video_player.size = native * fit
	video_player.position = (size - video_player.size) * 0.5


func show_ending(video_path: String = "") -> void:
	cancel()
	mode = &"placeholder"
	_finished = false
	elapsed = 0.0
	_art_time = 0.0
	_title.text = "LA PERGAMENA È TUA"
	_message.text = "La discussione è conclusa. Ora si festeggia!"
	_hint.text = "Tieni premuto Spazio per saltare"
	_title.show()
	_message.show()
	_hint.show()
	_actions.hide()
	skip_button.show()
	var stream: VideoStream = null
	if not video_path.is_empty() and video_path.get_extension().to_lower() in ["ogv", "ogg"] and ResourceLoader.exists(video_path):
		stream = load(video_path) as VideoStream
	if stream != null:
		mode = &"drumroll"
		video_player.stream = stream
		if _drumroll.stream != null:
			_drumroll.play()
	_arm_input()
	show()
	_layout()


func _start_video() -> void:
	if mode != &"drumroll" or _finished:
		return
	_drumroll.stop()
	mode = &"video"
	elapsed = 0.0
	_title.hide()
	_message.hide()
	video_player.show()
	video_player.play()
	_layout_video()
	queue_redraw()


func show_congratulations(message: String) -> void:
	cancel()
	mode = &"congratulations"
	_art_time = 0.0
	_title.text = "Congratulazioni, Dottore!"
	_message.text = message if not message.strip_edges().is_empty() else "Hai raggiunto la pergamena.\nUn nuovo viaggio ti aspetta, insieme al tuo robottino."
	_title.show()
	_message.show()
	_hint.hide()
	skip_button.hide()
	_actions.show()
	_arm_input()
	show()
	_layout()


func _arm_input() -> void:
	_input_armed = false
	_arm_time = 0.18
	_skip_hold = 0.0
	_set_buttons_enabled(false)


func _set_buttons_enabled(enabled: bool) -> void:
	skip_button.disabled = not enabled
	menu_button.disabled = not enabled
	replay_button.disabled = not enabled


func _confirmation_held() -> bool:
	return Input.is_action_pressed("interact") or Input.is_action_pressed("ui_accept") or Input.is_action_pressed("skip_cinematic") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _input(event: InputEvent) -> void:
	if mode not in [&"drumroll", &"video", &"placeholder"] or not is_visible_in_tree() or get_tree().paused:
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and (key.physical_keycode == KEY_SPACE or key.keycode == KEY_SPACE):
		# Space belongs to the hold gesture, so it cannot click the focused button.
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if mode in [&"closed", &"finished"] or not is_visible_in_tree():
		return
	_art_time += delta
	if not _input_armed:
		_arm_time -= delta
		if _arm_time <= 0.0 and not _confirmation_held():
			_input_armed = true
			_set_buttons_enabled(true)
			if mode == &"congratulations":
				menu_button.grab_focus()
			elif mode in [&"drumroll", &"video", &"placeholder"]:
				skip_button.grab_focus()
	if mode == &"drumroll":
		elapsed += delta
		if elapsed >= drumroll_seconds:
			_start_video()
	elif mode == &"placeholder":
		elapsed += delta
		if elapsed >= duration:
			_finish_ending()
	elif mode == &"video":
		elapsed = video_player.stream_position
		_layout_video()
	if _input_armed and mode in [&"drumroll", &"video", &"placeholder"]:
		_skip_hold = _skip_hold + delta if Input.is_action_pressed("skip_cinematic") else 0.0
		if _skip_hold >= 0.7:
			_finish_ending()
	queue_redraw()


func _skip_requested() -> void:
	if _input_armed and mode in [&"drumroll", &"video", &"placeholder"]:
		_finish_ending()


func _on_video_finished() -> void:
	if mode == &"video":
		_finish_ending()


func _finish_ending() -> void:
	if _finished or mode not in [&"placeholder", &"drumroll", &"video"]:
		return
	_finished = true
	mode = &"finished"
	_input_armed = false
	_set_buttons_enabled(false)
	_stop_video()
	skip_button.hide()
	_hint.hide()
	ending_finished.emit()


func _request_menu() -> void:
	if _accept_final_action():
		menu_requested.emit()


func _request_replay() -> void:
	if _accept_final_action():
		replay_requested.emit()


func _accept_final_action() -> bool:
	if mode != &"congratulations" or not _input_armed or get_tree().paused:
		return false
	_input_armed = false
	_set_buttons_enabled(false)
	return true


func _stop_video() -> void:
	if is_instance_valid(_drumroll):
		_drumroll.stop()
	if is_instance_valid(video_player):
		video_player.stop()
		video_player.stream = null
		video_player.hide()


func cancel() -> void:
	mode = &"closed"
	_finished = true
	_input_armed = false
	_skip_hold = 0.0
	_stop_video()
	hide()


func close_panel() -> void:
	cancel()


func _exit_tree() -> void:
	cancel()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b2029"))
	if mode == &"video":
		return
	var stage_y: float = size.y * 0.76
	var scale_factor: float = minf(size.x / 1280.0, size.y / 720.0)
	var center := Vector2(size.x * 0.5, stage_y)
	for index: int in range(5):
		var radius: float = 210.0 + float(index) * 62.0
		draw_arc(center - Vector2(0, 80) * scale_factor, radius * scale_factor, PI, TAU, 80, Color(0.18, 0.32, 0.31, 0.28 - float(index) * 0.035), 1.5, true)
	draw_rect(Rect2(Vector2(0, stage_y + 7.0), Vector2(size.x, size.y - stage_y)), INK)
	draw_line(Vector2(size.x * 0.12, stage_y + 7.0), Vector2(size.x * 0.88, stage_y + 7.0), Color(0.65, 0.76, 0.62, 0.5), 2.0, true)
	_draw_confetti(scale_factor)
	_draw_graduate(center + Vector2(-74.0, -sin(_art_time * 2.4) * 2.0) * scale_factor, scale_factor)
	_draw_robot(center + Vector2(122.0, -sin(_art_time * 2.4 + 0.6) * 2.0) * scale_factor, scale_factor)
	_draw_scroll(center + Vector2(-5.0, -95.0) * scale_factor, scale_factor)
	if mode == &"placeholder":
		var width: float = minf(440.0, size.x * 0.64)
		var origin := Vector2((size.x - width) * 0.5, stage_y + 27.0 * scale_factor)
		draw_rect(Rect2(origin, Vector2(width, 3.0)), Color("315258"))
		draw_rect(Rect2(origin, Vector2(width * clampf(elapsed / maxf(duration, 0.01), 0.0, 1.0), 3.0)), GOLD)


func _draw_confetti(scale_factor: float) -> void:
	var colors: Array[Color] = [GOLD, MINT, Color("e37c6c"), Color("d5e7ee")]
	for index: int in range(62):
		var seed: float = float(index)
		var x: float = fposmod(seed * 131.7, maxf(size.x, 1.0))
		var y: float = fposmod(seed * 49.3 + _art_time * (32.0 + fmod(seed * 7.0, 24.0)), maxf(size.y * 0.75, 1.0))
		var wave: float = sin(_art_time * 1.3 + seed) * 9.0 * scale_factor
		var angle: float = seed + _art_time * 1.4
		var length: float = maxf(3.0, 7.0 * scale_factor)
		var start := Vector2(x + wave, y)
		draw_line(start, start + Vector2.from_angle(angle) * length, colors[index % colors.size()] * Color(1, 1, 1, 0.65), maxf(1.0, 3.0 * scale_factor), true)


func _draw_graduate(at: Vector2, scale_factor: float) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * scale_factor)
	var skin := Color("d6af87")
	var hair := Color("382e29")
	draw_rect(Rect2(-24, -54, 18, 54), Color("283947"))
	draw_rect(Rect2(7, -54, 18, 54), Color("283947"))
	draw_rect(Rect2(-28, -5, 23, 8), CREAM)
	draw_rect(Rect2(5, -5, 25, 8), CREAM)
	draw_rect(Rect2(-31, -132, 62, 81), Color("c83e49"))
	draw_line(Vector2(-28, -118), Vector2(-64, -143), Color("c83e49"), 17, true)
	draw_line(Vector2(28, -118), Vector2(60, -125), Color("c83e49"), 17, true)
	draw_circle(Vector2(-66, -145), 8, skin)
	draw_circle(Vector2(65, -126), 8, skin)
	draw_circle(Vector2(0, -155), 25, skin)
	for index: int in range(11):
		var angle: float = PI + float(index) * PI / 10.0
		draw_circle(Vector2(cos(angle) * 22.0, -156.0 + sin(angle) * 24.0), 8.0, hair)
	draw_circle(Vector2(-8, -156), 2.0, hair)
	draw_circle(Vector2(8, -156), 2.0, hair)
	draw_arc(Vector2(0, -149), 9, 0.2, PI - 0.2, 16, hair, 1.8, true)
	for side: float in [-1.0, 1.0]:
		for leaf: int in range(4):
			var y: float = -163.0 - float(leaf) * 6.5
			var x: float = side * (26.0 - float(leaf) * 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 5.0, y), Vector2(x, y - 3.0), Vector2(x + 5.0, y), Vector2(x, y + 3.0)]), Color("80b986"))
	draw_set_transform(Vector2.ZERO)


func _draw_robot(at: Vector2, scale_factor: float) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * scale_factor)
	var dark := Color("263c49")
	draw_rect(Rect2(-30, -12, 60, 12), dark)
	draw_circle(Vector2(-22, -1), 8, Color("172a35"))
	draw_circle(Vector2(22, -1), 8, Color("172a35"))
	for rib: int in range(7):
		draw_rect(Rect2(-22, -47 + rib * 5, 44, 3), Color("527079"))
	draw_rect(Rect2(-26, -98, 52, 48), CREAM)
	draw_rect(Rect2(-19, -90, 38, 29), dark)
	draw_rect(Rect2(-6, -78, 12, 6), GOLD)
	draw_line(Vector2(-29, -85), Vector2(-42, -55), dark, 11, true)
	draw_line(Vector2(29, -85), Vector2(41, -119), dark, 11, true)
	draw_circle(Vector2(43, -124), 7, CREAM)
	draw_rect(Rect2(-35, -151, 70, 43), CREAM)
	draw_rect(Rect2(-28, -145, 56, 31), dark)
	draw_rect(Rect2(-15, -138, 7, 11), MINT)
	draw_rect(Rect2(9, -138, 7, 11), MINT)
	draw_arc(Vector2(0, -128), 9, 0.1, PI - 0.1, 12, MINT, 1.6, true)
	draw_set_transform(Vector2.ZERO)


func _draw_scroll(at: Vector2, scale_factor: float) -> void:
	draw_set_transform(at, -0.07 + sin(_art_time * 1.1) * 0.015, Vector2.ONE * scale_factor)
	draw_rect(Rect2(-26, -34, 52, 57), CREAM)
	draw_line(Vector2(-28, -34), Vector2(28, -34), Color("d8bc88"), 8, true)
	draw_line(Vector2(-28, 23), Vector2(28, 23), Color("d8bc88"), 8, true)
	for line: int in range(4):
		draw_line(Vector2(-16, -21 + line * 7), Vector2(15 - line * 2, -21 + line * 7), Color("9b8764"), 1.5, true)
	draw_circle(Vector2(0, 9), 8, Color("cc5960"))
	draw_set_transform(Vector2.ZERO)
