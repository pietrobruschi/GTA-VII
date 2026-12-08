extends Control
## User-provided illustrations, displayed whole; their embedded text is artwork.

var elapsed: float = 0.0
var duration: float = 10.0
var splash_id: StringName
var _picture: TextureRect
var _status: Label

func setup(id: StringName, texture: Texture2D, caption: String, seconds: float) -> void:
	splash_id = id
	duration = seconds
	name = "LoadingSplash"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = Color.BLACK
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture = TextureRect.new()
	_picture.texture = texture
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var plate := PanelContainer.new()
	add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	plate.offset_left = -260
	plate.offset_right = 260
	plate.offset_top = -76
	plate.offset_bottom = -18
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.04, 0.88)
	style.set_corner_radius_all(8)
	plate.add_theme_stylebox_override("panel", style)
	_status = Label.new()
	_status.text = caption + "\nTieni Spazio 0,7 s per saltare · Esc pausa"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 16)
	plate.add_child(_status)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	elapsed += delta
	_picture.modulate.a = minf(elapsed / 0.35, 1.0)
