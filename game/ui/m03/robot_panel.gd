extends Control
## Quiz interaction and the cinematic equipment scanner. Progress belongs to the mission.

signal answer_selected(index: int)

const CREAM := Color("fff1cf")
const MINT := Color("a0c9bd")
const GOLD := Color("f6c970")
const CHOICE_COUNT: int = 3
const CONFIRM_KEYS := [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E, KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3]

var mode: StringName = &"closed"
var buttons: Array[Button] = []
var selected_index: int = 0
var input_enabled: bool = false

var _quiz: PanelContainer
var _shade: TextureRect
var _heading: Label
var _counter: Label
var _question: Label
var _hint: Label
var _progress: ProgressBar
var _answer_labels: Array[Label] = []
var _answer_images: Array[TextureRect] = []
var _has_answer_image: bool = false
var _number_labels: Array[Label] = []
var _markers: Array[Label] = []
var _scanner: Control
var _arm_time: float = 0.0
var _arming: bool = false
var _choice_count: int = CHOICE_COUNT
var _normal: StyleBoxFlat
var _focused: StyleBoxFlat
var _accepted: StyleBoxFlat
var _bold_font: FontVariation


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bold_font = FontVariation.new()
	_bold_font.base_font = ThemeDB.fallback_font
	_bold_font.variation_embolden = 0.65
	_build_shade()
	_build_quiz()
	_scanner = preload("res://ui/m03/equipment_scanner.gd").new()
	add_child(_scanner)
	_scanner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scanner.hide()
	resized.connect(_layout)
	_layout()
	hide()


func _build_shade() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(0.012, 0.03, 0.045, 0.9), Color(0.018, 0.038, 0.05, 0.57), Color(0.018, 0.038, 0.05, 0.12)])
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	_shade = TextureRect.new()
	_shade.texture = texture
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_quiz() -> void:
	_normal = _box(Color("18343f"), Color("3b5d65"), 7, 1)
	_focused = _box(Color("2f484b"), GOLD, 7, 2)
	_accepted = _box(Color("244a44"), MINT, 7, 2)
	_quiz = PanelContainer.new()
	_quiz.name = "QuizConsole"
	var frame: StyleBoxFlat = _box(Color("ed112731"), Color("66899b"), 12, 1)
	frame.bg_color = Color(0.033, 0.086, 0.116, 0.96)
	frame.content_margin_left = 22
	frame.content_margin_right = 22
	frame.content_margin_top = 18
	frame.content_margin_bottom = 18
	frame.border_width_top = 3
	frame.shadow_color = Color(0.006, 0.016, 0.02, 0.6)
	frame.shadow_size = 12
	frame.shadow_offset = Vector2(0, 5)
	_quiz.add_theme_stylebox_override("panel", frame)
	add_child(_quiz)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	_quiz.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	_heading = _label("COLLAUDO DEL ROBOT", 16, MINT, true)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_heading)
	_counter = _label("01 / 03", 16, GOLD, true)
	header.add_child(_counter)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.max_value = 3
	_progress.custom_minimum_size.y = 3
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.add_theme_stylebox_override("background", _box(Color("294750"), Color.TRANSPARENT, 2, 0))
	_progress.add_theme_stylebox_override("fill", _box(GOLD, Color.TRANSPARENT, 2, 0))
	content.add_child(_progress)
	_question = _label("", 29, CREAM, true)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_question)
	for index: int in range(CHOICE_COUNT):
		var button := Button.new()
		button.name = "Answer%d" % (index + 1)
		button.custom_minimum_size.y = 64
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", _focused)
		button.add_theme_stylebox_override("pressed", _focused)
		button.pressed.connect(_choose.bind(index))
		button.focus_entered.connect(_select.bind(index, false))
		content.add_child(button)
		buttons.append(button)
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 14)
		button.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 14
		line.offset_right = -14
		line.offset_top = 6
		line.offset_bottom = -6
		var number := _label("%02d" % (index + 1), 18, MINT, true)
		number.custom_minimum_size.x = 30
		line.add_child(number)
		_number_labels.append(number)
		var answer := _label("", 19, CREAM)
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		answer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(answer)
		_answer_labels.append(answer)
		var illustration := TextureRect.new()
		illustration.name = "AnswerIllustration%d" % (index + 1)
		illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		illustration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
		illustration.hide()
		line.add_child(illustration)
		_answer_images.append(illustration)
		var marker := _label("", 22, GOLD, true)
		marker.custom_minimum_size.x = 19
		line.add_child(marker)
		_markers.append(marker)
		answer.minimum_size_changed.connect(_fit_answers)
	_hint = _label("", 13, MINT)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_hint)


func _label(words: String, font_size: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_override("font", _bold_font)
	return label


func _box(fill: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_corner_radius_all(radius)
	box.set_border_width_all(width)
	return box


func _fit_answers() -> void:
	for index: int in range(buttons.size()):
		var height: float = maxf(62.0, _answer_labels[index].get_minimum_size().y + 22.0)
		var illustration: TextureRect = _answer_images[index]
		if illustration.visible and illustration.texture != null:
			var ratio: float = float(illustration.texture.get_height()) / maxf(float(illustration.texture.get_width()), 1.0)
			illustration.custom_minimum_size.y = maxf(90.0, (_quiz.size.x - 144.0) * ratio)
			height = illustration.custom_minimum_size.y + 22.0
		buttons[index].custom_minimum_size.y = height


func _layout() -> void:
	var compact: bool = size.x < 860 or size.y < 560
	var margin: float = clampf(size.x * 0.044, 18.0, 72.0)
	var width: float = minf(800, size.x - margin * 2.0) if compact else minf(800, size.x * 0.60)
	var height: float = minf(size.y - 36.0, 660.0 if _has_answer_image else (409.0 if compact else 460.0))
	_quiz.position = Vector2((size.x - width) * 0.5 if compact else margin, (size.y - height) * 0.5)
	_quiz.size = Vector2(width, height)
	_question.add_theme_font_size_override("font_size", 24 if compact else 29)
	for answer: Label in _answer_labels:
		answer.add_theme_font_size_override("font_size", 16 if compact else 19)
	_fit_answers.call_deferred()


func show_question(index: int, total: int, question: String, answers: Array[String], answer_images: Dictionary = {}) -> void:
	mode = &"question"
	input_enabled = false
	_arming = true
	_arm_time = 0.10
	_choice_count = mini(answers.size(), buttons.size())
	_show_display(true)
	_counter.text = "%02d / %02d" % [index + 1, total]
	_progress.max_value = total
	_progress.value = index + 1
	_question.text = question
	_hint.text = "↑ ↓ / W S   Scegli     ·     Invio   Conferma     ·     1–3   Risposta diretta"
	_hint.add_theme_color_override("font_color", MINT)
	_has_answer_image = false
	for row: int in range(buttons.size()):
		buttons[row].visible = row < _choice_count
		buttons[row].disabled = true
		_answer_labels[row].text = answers[row] if row < _choice_count else ""
		var image_path: String = str(answer_images.get(str(row), ""))
		var image: Texture2D = load(image_path) as Texture2D if image_path.begins_with("res://") and ResourceLoader.exists(image_path) else null
		_answer_images[row].texture = image
		_answer_images[row].visible = image != null and row < _choice_count
		_answer_labels[row].visible = image == null
		_has_answer_image = _has_answer_image or _answer_images[row].visible
	_select(0, false)
	_layout()
	_fit_answers.call_deferred()


func show_accepted(index: int) -> void:
	mode = &"accepted"
	input_enabled = false
	_arming = false
	_select(index, false)
	_hint.text = "✓  Risposta registrata"
	_hint.add_theme_color_override("font_color", GOLD)
	for button: Button in buttons:
		button.disabled = true


func show_selector(progress: float) -> void:
	if mode != &"selector":
		mode = &"selector"
		input_enabled = false
		_arming = false
		_show_display(false)
	_scanner.call("set_scan_progress", progress)


func _show_display(quiz: bool) -> void:
	show()
	_quiz.visible = quiz
	_scanner.visible = not quiz
	_shade.self_modulate.a = 1.0 if quiz else 0.75


func close_panel() -> void:
	mode = &"closed"
	input_enabled = false
	_arming = false
	hide()


func _process(delta: float) -> void:
	if not _arming or not is_visible_in_tree():
		return
	_arm_time -= delta
	if _arm_time > 0.0 or _confirmation_held():
		return
	_arming = false
	input_enabled = true
	for index: int in range(_choice_count):
		buttons[index].disabled = false
	if _choice_count > 0:
		buttons[selected_index].grab_focus()


func _confirmation_held() -> bool:
	if Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return true
	for code: Key in CONFIRM_KEYS:
		if Input.is_physical_key_pressed(code) or Input.is_key_pressed(code):
			return true
	return false


func _input(event: InputEvent) -> void:
	if mode not in [&"question", &"accepted"] or not is_visible_in_tree() or get_tree().paused:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	var direction: int = 0
	var choice: int = -1
	match code:
		KEY_UP, KEY_W, KEY_LEFT, KEY_A:
			direction = -1
		KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D:
			direction = 1
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			choice = selected_index
		KEY_1, KEY_2, KEY_3:
			choice = code - KEY_1
		KEY_KP_1, KEY_KP_2, KEY_KP_3:
			choice = code - KEY_KP_1
		KEY_E:
			pass
		_:
			return
	get_viewport().set_input_as_handled()
	if not input_enabled or key.echo or _choice_count == 0:
		return
	if direction != 0:
		_select(posmod(selected_index + direction, _choice_count), true)
	elif choice >= 0:
		_choose(choice)


func _choose(index: int) -> void:
	if mode != &"question" or not input_enabled or index < 0 or index >= _choice_count or get_tree().paused:
		return
	show_accepted(index)
	answer_selected.emit(index)


func _select(index: int, focus: bool) -> void:
	if index < 0 or index >= _choice_count:
		return
	selected_index = index
	for row: int in range(buttons.size()):
		var selected: bool = row == index
		var style: StyleBoxFlat = _normal
		if selected:
			style = _accepted if mode == &"accepted" else _focused
		buttons[row].add_theme_stylebox_override("normal", style)
		buttons[row].add_theme_stylebox_override("disabled", style)
		_number_labels[row].add_theme_color_override("font_color", GOLD if selected else MINT)
		_markers[row].text = ("✓" if mode == &"accepted" else "›") if selected else ""
	if focus:
		buttons[index].grab_focus()
