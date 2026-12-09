extends Button
## A screen-position card. It deliberately has no asset-identifying UI text.

const INK := Color("0d2028")
const NEUTRAL := Color("54717a")
const GOLD := Color("f6c970")
const GREEN := Color("91dfb1")
const RED := Color("e35b58")

var portrait: TextureRect
var number_label: Label
var status_label: Label
var feedback: StringName = &"neutral"
var selected: bool = false
var _display_number: int = 1

func _ready() -> void:
	text = ""
	tooltip_text = ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	number_label = Label.new()
	number_label.add_theme_font_size_override("font_size", 26)
	number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(number_label)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status_label)
	resized.connect(_layout)
	_update_style()
	_layout()

func configure(texture: Texture2D, display_number: int) -> void:
	_display_number = display_number
	portrait.texture = texture
	number_label.text = str(display_number)
	status_label.text = "SELEZIONA"
	_layout()

func show_name(display_name: String) -> void:
	number_label.hide()
	status_label.text = display_name.to_upper()
	status_label.add_theme_font_size_override("font_size", 22)
	_layout()

func set_selected(value: bool) -> void:
	selected = value
	_update_style()

func set_feedback(value: StringName) -> void:
	feedback = value
	status_label.text = "RECLUTATO" if value == &"correct" else "SCELTA ERRATA" if value == &"wrong" else "SELEZIONA"
	_update_style()

func _layout() -> void:
	if portrait == null:
		return
	portrait.position = Vector2(12, 12)
	portrait.size = Vector2(maxf(size.x - 24, 1), maxf(size.y - 66, 1))
	number_label.position = Vector2(17, size.y - 45)
	number_label.size = Vector2(34, 34)
	status_label.position = Vector2(59 if number_label.visible else 17, size.y - 34 if number_label.visible else size.y - 43)
	status_label.size = Vector2(maxf(size.x - status_label.position.x - 12, 1), 32)
	pivot_offset = size * 0.5

func _update_style() -> void:
	var border: Color = GREEN if feedback == &"correct" else RED if feedback == &"wrong" else GOLD if selected else NEUTRAL
	for state: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = INK
		style.border_color = border
		style.set_border_width_all(3 if selected or feedback != &"neutral" else 1)
		style.shadow_color = Color(0, 0, 0, 0.42)
		style.shadow_size = 12 if selected else 6
		style.set_corner_radius_all(3)
		add_theme_stylebox_override(state, style)
	if number_label != null:
		number_label.modulate = border if selected or feedback != &"neutral" else Color("fff1cf")
		status_label.modulate = border if selected or feedback != &"neutral" else Color("b7c8c8")
