class_name GangPanel
extends Control
## Mission-owned, pausable recognition presentation. Selection carries an opaque
## asset ID only through the signal; labels always describe screen positions.

signal begin_requested
signal answer_selected(asset_id: String)
signal failure_impact

const CREAM := Color("fff1cf")
const GOLD := Color("f6c970")
const MINT := Color("91bcab")
const CARD_SCRIPT: Script = preload("res://ui/m02/portrait_card.gd")
const FAILURE_SHADER: Shader = preload("res://ui/m02/wasted.gdshader")

var cards: Array[Control] = []
var selected_index: int = 0
var columns: int = 4
var mode: StringName = &"closed"
var failure_strength: float = 0.0
var input_enabled: bool = false

var _shade: ColorRect
var _chrome: Control
var _eyebrow: Label
var _title: Label
var _question: Label
var _progress: Label
var _rule: ColorRect
var _footer: Label
var _slot_host: Control
var _slot_controls: Array[Control] = []
var _cards_host: Control
var _intro_host: Control
var _intro_title: Label
var _intro_subtitle: Label
var _intro_text: Label
var _intro_button: Button
var _team_host: Control
var _team_cards: Array[Control] = []
var _failure_effect: ColorRect
var _failure_material: ShaderMaterial
var _wasted: Label
var _failure_hint: Label
var _choices: Array = []
var _recruited: Array = []
var _question_record: Dictionary = {}
var _presentation: Tween
var _card_tweens: Dictionary = {}
var _arming: bool = false
var _arm_delay: float = 0.0
var _failure_time: float = 0.0
var _impact_emitted: bool = false
var _team_time: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_layout)
	get_window().size_changed.connect(_layout)
	_layout()
	hide()

func _label(text: String, font_size: int, color: Color = CREAM, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_y", 2)
	if bold:
		var font := FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.65
		label.add_theme_font_override("font", font)
	return label

func _build() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.012, 0.028, 0.038, 0.60)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chrome = Control.new()
	_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chrome)
	_eyebrow = _label("02 / L'ULTIMO ESAME", 16, GOLD, true)
	_title = _label("RADUNA LA GANG", 44, CREAM, true)
	_question = _label("", 25)
	_progress = _label("GANG: 0/3", 25, GOLD, true)
	for label: Label in [_eyebrow, _title, _question, _progress]:
		_chrome.add_child(label)
	_rule = ColorRect.new()
	_rule.color = Color(0.96, 0.78, 0.42, 0.7)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome.add_child(_rule)
	_slot_host = Control.new()
	_slot_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome.add_child(_slot_host)
	_cards_host = Control.new()
	_cards_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards_host)
	_team_host = Control.new()
	_team_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_team_host)
	_intro_host = Control.new()
	_intro_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_intro_host)
	_intro_title = _label("L'ULTIMO ESAME", 68, CREAM, true)
	_intro_subtitle = _label("Raduna la gang", 32, GOLD)
	_intro_text = _label("", 23)
	_intro_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_button = Button.new()
	_intro_button.text = "RADUNA LA GANG  →"
	_intro_button.add_theme_font_size_override("font_size", 21)
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("f6c970")
	button_style.set_corner_radius_all(3)
	for style: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		_intro_button.add_theme_stylebox_override(style, button_style)
	_intro_button.add_theme_color_override("font_color", Color("132f3b"))
	_intro_button.add_theme_color_override("font_hover_color", Color("132f3b"))
	_intro_button.add_theme_color_override("font_focus_color", Color("132f3b"))
	_intro_button.pressed.connect(_begin)
	for control: Control in [_intro_title, _intro_subtitle, _intro_text, _intro_button]:
		_intro_host.add_child(control)
	_footer = _label("", 16, MINT)
	add_child(_footer)
	_failure_material = ShaderMaterial.new()
	_failure_material.shader = FAILURE_SHADER
	_failure_effect = ColorRect.new()
	_failure_effect.material = _failure_material
	_failure_effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_failure_effect)
	_failure_effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wasted = _label("WASTED", 160, Color("df4141"), true)
	_wasted.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wasted.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_wasted)
	_failure_hint = _label("La gang ti aspetta. Riprova.", 22, Color("c4c6c6"))
	_failure_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_failure_hint)
	_clear_failure()

func _cancel_tweens() -> void:
	if _presentation != null and _presentation.is_running():
		_presentation.kill()
	for tween: Tween in _card_tweens.values():
		if tween != null and tween.is_running():
			tween.kill()
	_card_tweens.clear()

func _clear_failure() -> void:
	_failure_time = 0
	_impact_emitted = false
	failure_strength = 0
	if _failure_effect != null:
		_failure_effect.hide()
		_wasted.hide()
		_failure_hint.hide()
		_failure_material.set_shader_parameter("strength", 0.0)
		_failure_material.set_shader_parameter("vignette", 0.0)
		_failure_material.set_shader_parameter("shake_pixels", Vector2.ZERO)

func _switch(next_mode: StringName) -> void:
	_cancel_tweens()
	_clear_failure()
	mode = next_mode
	input_enabled = false
	_arming = false
	show()
	_intro_host.visible = mode == &"intro"
	_cards_host.visible = mode in [&"question", &"correct", &"failure"]
	_team_host.visible = mode == &"team"
	_chrome.visible = mode != &"intro"
	_footer.show()
	_layout()

func show_intro(text: String) -> void:
	_switch(&"intro")
	_intro_text.text = text
	_footer.text = "INVIO · INIZIA   /   ESC · PAUSA"
	_intro_button.disabled = true
	_intro_host.modulate.a = 0
	_presentation = create_tween()
	_presentation.tween_property(_intro_host, "modulate:a", 1.0, 0.35)
	set_input_enabled(true)

func show_question(question: Dictionary, choices: Array, recruited: Array) -> void:
	_switch(&"question")
	_question_record = question
	_choices = choices.duplicate()
	_recruited = recruited.duplicate()
	_title.text = "RADUNA LA GANG"
	_question.text = "Qual è il vero %s?" % str(question.get("display_name", "compagno"))
	_footer.text = "FRECCE / WASD · SCEGLI   /   INVIO · CONFERMA   /   1–4 · SCELTA RAPIDA   /   MOUSE · SELEZIONA   /   ESC · PAUSA"
	_build_slots(_recruited)
	_clear_cards()
	for index: int in range(_choices.size()):
		var card: Control = CARD_SCRIPT.new() as Control
		card.name = "PortraitCard%d" % (index + 1)
		_cards_host.add_child(card)
		card.call("configure", _choices[index].get("texture") as Texture2D, index + 1)
		var button: Button = card as Button
		button.pressed.connect(func() -> void: _choose(index))
		button.focus_entered.connect(func() -> void: _select(index, false))
		button.mouse_entered.connect(func() -> void:
			if input_enabled:
				_select(index, true))
		cards.append(card)
	selected_index = 0
	_layout()
	_select(0, false)
	_cards_host.modulate.a = 0
	_presentation = create_tween()
	_presentation.tween_property(_cards_host, "modulate:a", 1.0, 0.22)
	set_input_enabled(true)

func _clear_cards() -> void:
	for child: Node in _cards_host.get_children():
		(child as Control).hide()
		child.queue_free()
	cards.clear()

func _build_slots(recruited: Array) -> void:
	for child: Node in _slot_host.get_children():
		(child as Control).hide()
		child.queue_free()
	_slot_controls.clear()
	_progress.text = "GANG: %d/3" % mini(recruited.size(), 3)
	for index: int in range(3):
		var holder := PanelContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color("102a32")
		style.border_color = GOLD if index < recruited.size() else Color("46636b")
		style.set_border_width_all(2 if index < recruited.size() else 1)
		holder.add_theme_stylebox_override("panel", style)
		_slot_host.add_child(holder)
		if index < recruited.size():
			var image := TextureRect.new()
			image.texture = recruited[index].get("texture") as Texture2D
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(image)
		else:
			var unknown := _label("?", 38, Color("54747c"), true)
			unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			holder.add_child(unknown)
		_slot_controls.append(holder)
	_layout_slots()

func show_correct(selected_id: String, friend_name: String, recruited: Array) -> void:
	_switch(&"correct")
	_build_slots(recruited)
	_question.text = friend_name.to_upper() + " RECLUTATO"
	_footer.text = "Un altro compagno nella gang."
	for index: int in range(cards.size()):
		var selected: bool = str(_choices[index].get("id", "")) == selected_id
		(cards[index] as Button).disabled = true
		cards[index].call("set_selected", selected)
		cards[index].call("set_feedback", &"correct" if selected else &"neutral")
		cards[index].modulate = Color.WHITE if selected else Color(0.40, 0.43, 0.45, 0.65)
		if selected:
			selected_index = index
			var tween: Tween = create_tween()
			tween.tween_property(cards[index], "scale", Vector2.ONE * 1.035, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_card_tweens[index] = tween

func show_failure(selected_id: String) -> void:
	_switch(&"failure")
	_footer.text = ""
	for index: int in range(cards.size()):
		(cards[index] as Button).disabled = true
		var wrong: bool = str(_choices[index].get("id", "")) == selected_id
		cards[index].call("set_selected", wrong)
		cards[index].call("set_feedback", &"wrong" if wrong else &"neutral")
	_failure_effect.show()
	_wasted.modulate.a = 0
	_wasted.scale = Vector2.ONE * 1.08
	_failure_hint.modulate.a = 0
	_wasted.show()
	_failure_hint.show()

func show_team(recruited: Array) -> void:
	_switch(&"team")
	_build_slots(recruited)
	_title.text = "GANG COMPLETA"
	_question.text = "La gang è al completo. È ora di affrontare l'ultimo esame."
	_footer.text = ""
	for child: Node in _team_host.get_children():
		(child as Control).hide()
		child.queue_free()
	_team_cards.clear()
	for index: int in range(recruited.size()):
		var card: Control = CARD_SCRIPT.new() as Control
		card.name = "RecruitedFriend%d" % (index + 1)
		_team_host.add_child(card)
		card.call("configure", recruited[index].get("texture") as Texture2D, index + 1)
		card.call("show_name", str(recruited[index].get("display_name", "Compagno")))
		card.call("set_selected", true)
		(card as Button).disabled = true
		_team_cards.append(card)
	_team_time = 0
	_layout()

func set_input_enabled(value: bool) -> void:
	input_enabled = false
	_arming = value and mode in [&"question", &"intro"]
	_arm_delay = 0.15
	if _intro_button != null:
		_intro_button.disabled = true

func _confirmation_held() -> bool:
	if Input.is_action_pressed("ui_accept") or Input.is_action_pressed("interact") or Input.is_action_pressed("skip_cinematic"):
		return true
	for code: int in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4]:
		if Input.is_physical_key_pressed(code):
			return true
	return false

func _process(delta: float) -> void:
	if not visible:
		return
	if _arming:
		_arm_delay = maxf(_arm_delay - delta, 0)
		if _arm_delay <= 0 and not _confirmation_held():
			_arming = false
			input_enabled = true
			if mode == &"intro":
				_intro_button.disabled = false
				_intro_button.grab_focus()
			elif not cards.is_empty():
				(cards[selected_index] as Button).grab_focus()
	if mode == &"failure":
		_failure_time += delta
		var exit_fade: float = 1.0 - smoothstep(2.45, 2.8, _failure_time)
		failure_strength = clampf((_failure_time - 0.10) / 0.65, 0, 1) * exit_fade
		_failure_material.set_shader_parameter("strength", failure_strength)
		_failure_material.set_shader_parameter("vignette", minf(_failure_time * 2.4, 0.78) * exit_fade)
		var shake: float = maxf(0, 1.0 - _failure_time / 0.45)
		_failure_material.set_shader_parameter("shake_pixels", Vector2(sin(_failure_time * 97) * 8, cos(_failure_time * 83) * 6) * shake)
		var reveal: float = clampf((_failure_time - 0.30) / 0.22, 0, 1)
		_wasted.modulate.a = reveal * exit_fade
		_wasted.scale = Vector2.ONE * lerpf(1.08, 1.0, clampf((_failure_time - 0.30) / 1.5, 0, 1))
		_failure_hint.modulate.a = reveal * exit_fade
		if not _impact_emitted and _failure_time >= 0.30:
			_impact_emitted = true
			failure_impact.emit()
	elif mode == &"team":
		_team_time += delta
		for index: int in range(_team_cards.size()):
			var amount: float = clampf((_team_time - index * 0.12) / 0.38, 0, 1)
			_team_cards[index].modulate.a = amount
			_team_cards[index].scale = Vector2.ONE * lerpf(0.96, 1.0, ease(amount, 0.4))

func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused or not input_enabled or not event is InputEventKey:
		return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	var code: int = key.physical_keycode if key.physical_keycode != 0 else key.keycode
	if mode == &"intro":
		if code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			_begin()
		return
	if mode != &"question" or cards.is_empty():
		return
	var next: int = selected_index
	match code:
		KEY_LEFT, KEY_A: next = posmod(selected_index - 1, cards.size())
		KEY_RIGHT, KEY_D: next = (selected_index + 1) % cards.size()
		KEY_UP, KEY_W: next = maxi(0, selected_index - columns) if columns < cards.size() else selected_index
		KEY_DOWN, KEY_S: next = mini(cards.size() - 1, selected_index + columns) if columns < cards.size() else selected_index
		KEY_ENTER, KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_choose(selected_index)
			return
		KEY_1, KEY_2, KEY_3, KEY_4:
			get_viewport().set_input_as_handled()
			_choose(code - KEY_1)
			return
		KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4:
			get_viewport().set_input_as_handled()
			_choose(code - KEY_KP_1)
			return
		_: return
	get_viewport().set_input_as_handled()
	_select(next, true)

func _begin() -> void:
	if mode != &"intro" or not input_enabled:
		return
	set_input_enabled(false)
	begin_requested.emit()

func _choose(index: int) -> void:
	if mode != &"question" or not input_enabled or index < 0 or index >= _choices.size():
		return
	_select(index, true)
	set_input_enabled(false)
	answer_selected.emit(str(_choices[index].get("id", "")))

func _select(index: int, take_focus: bool) -> void:
	if index < 0 or index >= cards.size():
		return
	selected_index = index
	for card_index: int in range(cards.size()):
		var selected: bool = card_index == index
		cards[card_index].call("set_selected", selected)
		if mode == &"question":
			if _card_tweens.has(card_index) and (_card_tweens[card_index] as Tween).is_running():
				(_card_tweens[card_index] as Tween).kill()
			var tween: Tween = create_tween()
			tween.tween_property(cards[card_index], "scale", Vector2.ONE * (1.018 if selected else 1.0), 0.13)
			_card_tweens[card_index] = tween
	if take_focus:
		(cards[index] as Button).grab_focus()

func close_panel() -> void:
	set_input_enabled(false)
	_cancel_tweens()
	_clear_failure()
	mode = &"closed"
	hide()

func restore_focus() -> void:
	if not visible or not input_enabled or get_tree().paused:
		return
	if mode == &"intro":
		_intro_button.grab_focus()
	elif mode == &"question" and not cards.is_empty():
		(cards[selected_index] as Button).grab_focus()

func _layout_slots() -> void:
	for index: int in range(_slot_controls.size()):
		_slot_controls[index].position = Vector2(index * 78, 0)
		_slot_controls[index].size = Vector2(65, 74)

func _layout() -> void:
	if _chrome == null:
		return
	var available: Vector2 = size if size.x > 0 else get_viewport_rect().size
	var margin: float = clampf(available.x * 0.037, 24, 80)
	var compact: bool = available.y < 800
	# Canvas-items stretching can retain a 1280-unit UI on a real 1920px
	# window. Choose the portrait row from displayed pixels in that mode.
	# An explicit viewport render size (QA/movie) remains its own layout size.
	var displayed_width: float = available.x
	if get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:
		displayed_width = maxf(displayed_width, float(get_window().size.x))
	columns = 4 if displayed_width >= 1500 else 2
	var header_height: float = 153 if compact else 184
	_chrome.position = Vector2.ZERO
	_chrome.size = available
	_eyebrow.position = Vector2(margin, 20 if compact else 29)
	_title.position = Vector2(margin, 44 if compact else 58)
	_title.add_theme_font_size_override("font_size", 35 if compact else 44)
	_question.position = Vector2(margin, 99 if compact else 125)
	_question.size = Vector2(available.x - margin * 2, 38)
	_question.add_theme_font_size_override("font_size", 19 if compact else 25)
	_progress.position = Vector2(available.x - margin - 235, 21 if compact else 29)
	_slot_host.position = Vector2(available.x - margin - 232, 60 if compact else 76)
	_rule.position = Vector2(margin, header_height - 7)
	_rule.size = Vector2(available.x - margin * 2, 2)
	_footer.position = Vector2(margin, available.y - 43)
	_footer.size = Vector2(available.x - margin * 2, 31)
	_footer.add_theme_font_size_override("font_size", 12 if available.x < 1400 else 16)
	var top: float = header_height + 17
	var bottom: float = available.y - 70
	var rows: int = 1 if columns == 4 else 2
	var gap: float = 22 if columns == 4 else 16
	var card_width: float = (available.x - margin * 2 - gap * (columns - 1)) / columns
	var card_height: float = (bottom - top - gap * (rows - 1)) / rows
	for index: int in range(cards.size()):
		cards[index].position = Vector2(margin + (index % columns) * (card_width + gap), top + (index / columns) * (card_height + gap))
		cards[index].size = Vector2(card_width, card_height)
		cards[index].pivot_offset = cards[index].size * 0.5
	_intro_host.position = Vector2(margin + 15, available.y * 0.19)
	_intro_host.size = Vector2(available.x - margin * 2 - 30, available.y * 0.68)
	_intro_title.position = Vector2(0, 0)
	_intro_title.add_theme_font_size_override("font_size", 49 if compact else 68)
	_intro_subtitle.position = Vector2(0, 85 if not compact else 65)
	_intro_text.position = Vector2(0, 158 if not compact else 128)
	_intro_text.size = Vector2(minf(available.x - margin * 2 - 50, 900), 170 if not compact else 130)
	_intro_text.add_theme_font_size_override("font_size", 20 if compact else 23)
	_intro_button.position = Vector2(0, 375 if not compact else 285)
	_intro_button.size = Vector2(370, 58)
	var team_width: float = minf(430, (available.x - margin * 2 - 44) / 3)
	var team_height: float = maxf(220, bottom - top)
	var team_x: float = (available.x - team_width * 3 - 44) * 0.5
	for index: int in range(_team_cards.size()):
		_team_cards[index].position = Vector2(team_x + index * (team_width + 22), top)
		_team_cards[index].size = Vector2(team_width, team_height)
		_team_cards[index].pivot_offset = _team_cards[index].size * 0.5
	_wasted.position = Vector2(0, available.y * 0.33)
	_wasted.size = Vector2(available.x, available.y * 0.23)
	_wasted.pivot_offset = _wasted.size * 0.5
	_wasted.add_theme_font_size_override("font_size", 118 if compact else 160)
	_failure_hint.position = Vector2(0, available.y * 0.59)
	_failure_hint.size = Vector2(available.x, 40)
	_layout_slots()
