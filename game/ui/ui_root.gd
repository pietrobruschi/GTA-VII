extends CanvasLayer
## Persistent Italian UI. Public methods are frozen in AGENTS.md.

const CREAM: Color = Color("fff1cf")
const INK: Color = Color("132f3b")
const MINT: Color = Color("91bcab")
const GOLD: Color = Color("f6c970")
const PAPRIKA: Color = Color("dd765a")
const CONFIG_PATH: String = "user://settings.cfg"

var camera_sensitivity: float = 1.0
var master_volume: float = 0.65
var _root: Control
var _screen: Control
var _hud: Control
var _modal: Control
var _objective: Label
var _prompt: Label
var _subtitle: Label
var _subtitle_speaker: Label
var _subtitle_panel: PanelContainer
var _banner: PanelContainer
var _banner_title: Label
var _banner_subtitle: Label
var _banner_remaining: float = 0.0
var _navigation_label: Label
var _arrow: Control
var _drive: VBoxContainer
var _drive_panel: PanelContainer
var _drive_label: Label
var _drive_bar: ProgressBar
var _pause_active: bool = false
var _page: String = "menu"
var _block_until: int = 0
var _wait_for_interact_release: bool = false
var _meow: AudioStreamPlayer
var _skip_label: Label
var _config: ConfigFile = ConfigFile.new()
var _splash: Control
var _mission_overlay: bool = false
var _resume_focus: WeakRef
var _fade: ColorRect
var _exploration_panels: Array[Control] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.theme = _create_theme()
	_config.load(CONFIG_PATH)
	camera_sensitivity = clampf(float(_config.get_value("controls", "camera_sensitivity", 1.0)), 0.35, 1.5)
	master_volume = clampf(float(_config.get_value("audio", "volume", 0.65)), 0.0, 1.0)
	GraphicsQuality.set_preset(str(_config.get_value("graphics", "preset", "medium")))
	_apply_volume()
	_meow = preload("res://audio/voice/protagonist_voice.gd").new()
	add_child(_meow)
	_build_hud()

func _create_theme() -> Theme:
	var result: Theme = Theme.new()
	result.default_font_size = 19
	result.set_color("font_color", "Label", CREAM)
	result.set_color("font_color", "Button", CREAM)
	result.set_color("font_hover_color", "Button", INK)
	result.set_color("font_focus_color", "Button", INK)
	result.set_color("font_pressed_color", "Button", INK)
	result.set_color("font_disabled_color", "Button", Color("687e80"))
	result.set_stylebox("normal", "Button", _box(Color("244854"), 8, Color("55716f")))
	result.set_stylebox("hover", "Button", _box(GOLD, 8, GOLD))
	result.set_stylebox("pressed", "Button", _box(PAPRIKA, 8, PAPRIKA))
	result.set_stylebox("focus", "Button", _box(GOLD, 8, GOLD, 3))
	result.set_stylebox("disabled", "Button", _box(Color("1d3943"), 8, Color("34515b")))
	result.set_stylebox("panel", "PanelContainer", _box(Color("193944"), 12, Color("426064")))
	result.set_constant("separation", "VBoxContainer", 12)
	result.set_constant("separation", "HBoxContainer", 16)
	return result

func _box(fill: Color, radius: int = 8, border: Color = Color.TRANSPARENT, width: int = 1) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	style.border_color = border
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _label(text: String, font_size: int = 19, color: Color = CREAM) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.04, 0.10, 0.13, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 47)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(action)
	return button

func _full_control(parent: Node) -> Control:
	var control: Control = Control.new()
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return control

func _anchor_rect(control: Control, preset: Control.LayoutPreset, rect: Rect2) -> void:
	# Offsets are relative to anchors; Control.position is absolute in its parent.
	control.set_anchors_and_offsets_preset(preset)
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y

func _clear_screen() -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()
	_screen = _full_control(_root)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	if is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null
	_pause_active = false

func _title() -> String:
	var file: FileAccess = FileAccess.open("res://data/content/project.json", FileAccess.READ)
	if file != null:
		var data: Variant = JSON.parse_string(file.get_as_text())
		if data is Dictionary and data.get("title", null) is String:
			return data["title"]
	return "Grand Thesis Auto"

func show_main_menu() -> void:
	stop_character_voice()
	_mission_overlay = false
	clear_fade()
	hide_splash()
	get_tree().paused = false
	_page = "menu"
	_clear_screen()
	_hud.hide()
	var backdrop: Control = preload("res://ui/menu_backdrop.gd").new()
	_screen.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content: VBoxContainer = VBoxContainer.new()
	content.position = Vector2(74, 42)
	content.size = Vector2(540, 612)
	content.add_theme_constant_override("separation", 8)
	_screen.add_child(content)
	content.add_child(_label("UN'AVVENTURA DI LAUREA", 15, MINT))
	var title: Label = _label(_title().replace(" — Graduation Edition", "").replace("Grand Thesis Auto", "GRAND\nTHESIS AUTO"), 54)
	title.add_theme_constant_override("line_spacing", -4)
	content.add_child(title)
	content.add_child(_label("G R A D U A T I O N   E D I T I O N", 17, GOLD))
	var description: Label = _label("Dalla valle alla laurea.\nPrima, però, serve un passaggio.", 18, Color("c3d2c7"))
	description.add_theme_constant_override("line_spacing", 4)
	content.add_child(description)
	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = 2
	content.add_child(spacer)
	var actions: VBoxContainer = VBoxContainer.new()
	actions.custom_minimum_size.x = 360
	actions.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	actions.add_theme_constant_override("separation", 7)
	content.add_child(actions)
	var play: Button = _button("01   GIOCA", func() -> void: show_instructions(true))
	actions.add_child(play)
	if GameState.has_checkpoint():
		actions.add_child(_button("02   CONTINUA", _continue_game))
	actions.add_child(_button("?     ISTRUZIONI", func() -> void: show_instructions(false)))
	actions.add_child(_button("+     IMPOSTAZIONI", show_settings))
	actions.add_child(_button("×     ESCI", func() -> void: SceneRouter.quit_game()))
	for child: Node in actions.get_children():
		(child as Control).custom_minimum_size.y = 43
	var footer: Label = _label("PROTOTIPO · PERSONAGGI PROVVISORI  /  ASSET CC0: POLY HAVEN + AMBIENTCG", 11, MINT)
	footer.position = Vector2(74, 684)
	_screen.add_child(footer)
	play.grab_focus.call_deferred()
	block_gameplay_input()

func show_instructions(start_after: bool = false) -> void:
	_page = "instructions"
	_clear_screen()
	_hud.hide()
	var panel: VBoxContainer = _page_panel("PRIMA DI PARTIRE", "Tutto si può giocare con la tastiera.")
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 45)
	panel.add_child(columns)
	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	left.add_child(_label("A PIEDI", 16, GOLD))
	_key_row(left, "W A S D  /  FRECCE", "Cammina e cambia direzione")
	_key_row(left, "MAIUSC", "Corri")
	_key_row(left, "E  /  INVIO", "Parla, sali in auto, interagisci")
	_key_row(left, "Q  /  C    ·    F", "Ruota la camera · ricentra")
	_key_row(left, "MOUSE DESTRO", "Trascina per la camera (facoltativo)")
	var right: VBoxContainer = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(_label("IN AUTO E NEI MENU", 16, GOLD))
	_key_row(right, "W / ↑     S / ↓", "Accelera · frena / retromarcia")
	_key_row(right, "A / ←     D / →", "Sterza")
	_key_row(right, "R", "Rimetti l'auto sulla strada")
	_key_row(right, "FRECCE  +  INVIO", "Scegli ritratti, risposte e pulsanti")
	_key_row(right, "ESC    ·    SPAZIO 0,7 s", "Pausa · tieni premuto per saltare scene")
	var notice: Label = _label("Schiva gli esami sulla strada e fai attenzione agli attraversamenti. Le palle possono volare se colpite.\nNella corsa finale salta con Spazio / ↑ / W / clic e raccogli i tre oggetti. Dalla pausa puoi ricominciare il checkpoint.", 16, MINT)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(notice)
	var buttons: HBoxContainer = HBoxContainer.new()
	panel.add_child(buttons)
	var primary: Button = _button("CI SIAMO · INIZIA" if start_after else "TORNA AL MENU", _start_game if start_after else show_main_menu)
	primary.custom_minimum_size.x = 310
	buttons.add_child(primary)
	if start_after:
		buttons.add_child(_button("INDIETRO", show_main_menu))
	primary.grab_focus.call_deferred()

func _key_row(parent: Node, keys: String, description: String) -> void:
	var row: VBoxContainer = VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	parent.add_child(row)
	row.add_child(_label(keys, 15, CREAM))
	row.add_child(_label(description, 16, Color("acc4bd")))

func _page_panel(eyebrow: String, title: String) -> VBoxContainer:
	var background: ColorRect = ColorRect.new()
	background.color = INK
	_screen.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin: MarginContainer = MarginContainer.new()
	_screen.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 72)
	margin.add_theme_constant_override("margin_right", 72)
	margin.add_theme_constant_override("margin_top", 42)
	margin.add_theme_constant_override("margin_bottom", 40)
	var panel: VBoxContainer = VBoxContainer.new()
	panel.add_theme_constant_override("separation", 23)
	margin.add_child(panel)
	panel.add_child(_label(eyebrow, 15, GOLD))
	panel.add_child(_label(title, 32))
	return panel

func show_settings() -> void:
	_page = "settings"
	_clear_screen()
	_hud.hide()
	var panel: VBoxContainer = _page_panel("IMPOSTAZIONI LOCALI", "Una partenza comoda.")
	panel.add_theme_constant_override("separation", 16)
	panel.add_child(_label("Volume generale", 20))
	var volume: HSlider = HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = master_volume
	volume.custom_minimum_size = Vector2(600, 30)
	volume.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	volume.value_changed.connect(func(value: float) -> void:
		master_volume = value
		_apply_volume()
		_save_settings())
	panel.add_child(volume)
	panel.add_child(_label("Sensibilità camera (tastiera e mouse)", 20))
	var sensitivity: HSlider = HSlider.new()
	sensitivity.min_value = 0.35
	sensitivity.max_value = 1.5
	sensitivity.step = 0.05
	sensitivity.value = camera_sensitivity
	sensitivity.custom_minimum_size = Vector2(600, 30)
	sensitivity.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sensitivity.value_changed.connect(func(value: float) -> void:
		camera_sensitivity = value
		_save_settings())
	panel.add_child(sensitivity)
	var fullscreen: CheckButton = CheckButton.new()
	fullscreen.text = "Schermo intero"
	fullscreen.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen.toggled.connect(func(enabled: bool) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED))
	panel.add_child(fullscreen)
	var resolution: OptionButton = OptionButton.new()
	resolution.add_item("Finestra 1280 × 720", 0)
	resolution.add_item("Finestra 1920 × 1080", 1)
	resolution.custom_minimum_size = Vector2(600, 47)
	resolution.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	resolution.item_selected.connect(func(index: int) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1280,720) if index == 0 else Vector2i(1920,1080))
		fullscreen.button_pressed = false)
	panel.add_child(resolution)
	var quality := OptionButton.new()
	quality.add_item("Grafica bassa · risoluzione 3D ridotta", 0)
	quality.add_item("Grafica media · dettaglio standard / MSAA 2×", 1)
	quality.add_item("Grafica alta · dettaglio elevato / MSAA 4×", 2)
	quality.select(["low", "medium", "high"].find(GraphicsQuality.current))
	quality.custom_minimum_size = Vector2(600, 47)
	quality.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	quality.item_selected.connect(func(index: int) -> void:
		GraphicsQuality.set_preset(["low", "medium", "high"][index])
		_save_settings())
	panel.add_child(quality)
	panel.add_child(_label("Impostazioni solo locali · asset CC0: Poly Haven e ambientCG.\nNessun servizio online durante il gioco.", 15, MINT))
	var back: Button = _button("SALVA E TORNA AL MENU", show_main_menu)
	back.custom_minimum_size.x = 600
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.add_child(back)
	volume.grab_focus.call_deferred()

func _save_settings() -> void:
	_config.set_value("audio", "volume", master_volume)
	_config.set_value("controls", "camera_sensitivity", camera_sensitivity)
	_config.set_value("graphics", "preset", GraphicsQuality.current)
	_config.save(CONFIG_PATH)

func _apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(0, master_volume <= 0.0)

func _start_game() -> void:
	block_gameplay_input()
	get_viewport().set_input_as_handled()
	SceneRouter.start_new_game()
	play_meow()

func _continue_game() -> void:
	block_gameplay_input()
	get_viewport().set_input_as_handled()
	SceneRouter.continue_game()

func _build_hud() -> void:
	_hud = _full_control(_root)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.hide()
	var objective_panel: PanelContainer = PanelContainer.new()
	objective_panel.position = Vector2(28,26)
	objective_panel.custom_minimum_size = Vector2(495, 92)
	objective_panel.add_theme_stylebox_override("panel", _box(Color(0.075,0.17,0.2,0.93), 10, Color(0.57,0.74,0.67,.5)))
	_hud.add_child(objective_panel)
	_exploration_panels.append(objective_panel)
	var objective_box: VBoxContainer = VBoxContainer.new()
	objective_box.add_theme_constant_override("separation", 4)
	objective_panel.add_child(objective_box)
	objective_box.add_child(_label("IL TUO OBIETTIVO", 12, GOLD))
	_objective = _label("", 21)
	_objective.custom_minimum_size.x = 460
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_box.add_child(_objective)
	var navigation_panel := PanelContainer.new()
	_hud.add_child(navigation_panel)
	_exploration_panels.append(navigation_panel)
	_anchor_rect(navigation_panel, Control.PRESET_TOP_RIGHT, Rect2(-270,20,250,80))
	navigation_panel.add_theme_stylebox_override("panel", _box(Color(.075,.17,.2,.93), 10))
	var navigation: HBoxContainer = HBoxContainer.new()
	navigation_panel.add_child(navigation)
	_arrow = preload("res://ui/navigation_arrow.gd").new()
	_arrow.custom_minimum_size = Vector2(56,56)
	navigation.add_child(_arrow)
	_navigation_label = _label("OBIETTIVO\n— m",16)
	navigation.add_child(_navigation_label)
	_drive = VBoxContainer.new()
	_drive_panel = PanelContainer.new()
	_hud.add_child(_drive_panel)
	_anchor_rect(_drive_panel, Control.PRESET_TOP_RIGHT, Rect2(-312,112,292,128))
	_drive_panel.add_theme_stylebox_override("panel", _box(Color(.075,.17,.2,.93), 10))
	_drive_panel.add_child(_drive)
	_drive_label = _label("",19,GOLD)
	_drive.add_child(_drive_label)
	_drive_bar = ProgressBar.new()
	_drive_bar.custom_minimum_size = Vector2(250,8)
	_drive_bar.show_percentage = false
	_drive_bar.add_theme_stylebox_override("background",_box(Color("284c56"),3))
	_drive_bar.add_theme_stylebox_override("fill",_box(GOLD,3))
	_drive.add_child(_drive_bar)
	_drive.add_child(_label("WASD / FRECCE · GUIDA\nR · RIMETTI IN STRADA",12,MINT))
	_drive.hide()
	_drive_panel.hide()
	_prompt = _label("",22)
	_hud.add_child(_prompt)
	_anchor_rect(_prompt, Control.PRESET_CENTER_BOTTOM, Rect2(-435,-230,870,70))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.add_theme_color_override("font_shadow_color", INK)
	_prompt.add_theme_constant_override("shadow_outline_size", 5)
	_subtitle_panel = PanelContainer.new()
	_hud.add_child(_subtitle_panel)
	_anchor_rect(_subtitle_panel, Control.PRESET_CENTER_BOTTOM, Rect2(-435,-145,870,95))
	_subtitle_panel.add_theme_stylebox_override("panel",_box(Color(.075,.17,.2,.94),9,Color(.57,.74,.67,.4)))
	var subbox: VBoxContainer = VBoxContainer.new()
	subbox.add_theme_constant_override("separation",2)
	_subtitle_panel.add_child(subbox)
	_subtitle_speaker = _label("",13,GOLD)
	subbox.add_child(_subtitle_speaker)
	_subtitle = _label("",20)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subbox.add_child(_subtitle)
	_subtitle_panel.hide()
	_banner = PanelContainer.new()
	_hud.add_child(_banner)
	_anchor_rect(_banner, Control.PRESET_CENTER_TOP, Rect2(-330,150,660,120))
	_banner.add_theme_stylebox_override("panel",_box(Color(.075,.17,.2,.96),12,GOLD,2))
	var banner_box: VBoxContainer = VBoxContainer.new()
	_banner.add_child(banner_box)
	_banner_title = _label("",31,GOLD)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box.add_child(_banner_title)
	_banner_subtitle = _label("",17)
	_banner_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_box.add_child(_banner_subtitle)
	_banner.hide()
	var footer: Label = _label("PROTOTIPO · CONTENUTI PROVVISORI",11,CREAM)
	_hud.add_child(footer)
	_anchor_rect(footer, Control.PRESET_BOTTOM_LEFT, Rect2(28,-29,340,22))
	var pause_hint: Label = _label("ESC · PAUSA",13,CREAM)
	_hud.add_child(pause_hint)
	_anchor_rect(pause_hint, Control.PRESET_BOTTOM_RIGHT, Rect2(-150,-30,130,24))
	_skip_label = _label("TIENI SPAZIO 0,7 s · SALTA SCENA",13,GOLD)
	_hud.add_child(_skip_label)
	_anchor_rect(_skip_label, Control.PRESET_CENTER_BOTTOM, Rect2(-220,-30,440,24))
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_label.hide()

func show_hud() -> void:
	stop_character_voice()
	set_cinematic_hud(false)
	_mission_overlay = false
	clear_fade()
	hide_splash()
	get_tree().paused = false
	_page = "game"
	if is_instance_valid(_screen):
		_screen.queue_free()
	_screen = null
	if is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null
	_pause_active = false
	_hud.show()
	set_objective("")
	set_prompt("")
	set_subtitle("", "")
	_drive.hide()
	_drive_panel.hide()
	_banner.hide()
	block_gameplay_input()

func show_splash(id: StringName, texture: Texture2D, caption: String, duration: float) -> void:
	stop_character_voice()
	clear_fade()
	hide_splash()
	_page = "game"
	_hud.hide()
	_splash = preload("res://ui/splash_screen.gd").new()
	_root.add_child(_splash)
	_splash.call("setup", id, texture, caption, duration)
	block_gameplay_input()

func hide_splash() -> void:
	if is_instance_valid(_splash):
		_splash.hide()
		_splash.queue_free()
	_splash = null
	if is_instance_valid(_hud) and _page == "game" and not _mission_overlay:
		_hud.show()
	block_gameplay_input()

func is_splash_visible() -> bool:
	return is_instance_valid(_splash) and _splash.visible

func set_mission_overlay(active: bool) -> void:
	_mission_overlay = active
	_hud.visible = not active and not is_splash_visible()
	block_gameplay_input()

func set_cinematic_hud(active: bool) -> void:
	for control: Control in _exploration_panels:
		control.visible = not active
	if is_instance_valid(_prompt):
		_prompt.visible = not active

func fade_to_black(seconds: float = 0.6) -> void:
	clear_fade()
	_fade = ColorRect.new()
	_fade.name = "SceneFade"
	_fade.process_mode = Node.PROCESS_MODE_PAUSABLE
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 100
	_root.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.create_tween().tween_property(_fade, "color:a", 1.0, seconds)

func clear_fade() -> void:
	if is_instance_valid(_fade):
		_fade.hide()
		_fade.queue_free()
	_fade = null

func set_objective(text: String) -> void:
	_objective.text = text

func set_prompt(text: String) -> void:
	_prompt.text = text

func set_subtitle(speaker: String, text: String) -> void:
	_subtitle_speaker.text = speaker.to_upper()
	_subtitle.text = text
	_subtitle_panel.visible = not text.is_empty()

func show_banner(title: String, subtitle: String = "", duration: float = 3.0) -> void:
	_banner_title.text = title
	_banner_subtitle.text = subtitle
	_banner_remaining = maxf(duration,0.01)
	_banner.show()

func set_navigation(target: Vector3, origin: Vector3, heading: float) -> void:
	var direction: Vector3 = target-origin
	_navigation_label.text = "OBIETTIVO\n%d m" % int(Vector2(direction.x,direction.z).length())
	_arrow.angle = atan2(direction.x, -direction.z) + heading
	_arrow.queue_redraw()

func set_drive_status(elapsed: float, total: float, speed: float) -> void:
	_drive.visible = total > 0.0
	_drive_panel.visible = total > 0.0
	if total <= 0.0:
		return
	_drive_label.text = "%02d / %02d s   ·   %02d km/h" % [int(minf(elapsed,total)),int(total),int(absf(speed)*3.6)]
	_drive_bar.max_value = total
	_drive_bar.value = elapsed

func show_pause() -> void:
	if _page != "game" or _pause_active:
		return
	_pause_active = true
	var previous_focus: Control = get_viewport().gui_get_focus_owner()
	_resume_focus = weakref(previous_focus) if previous_focus != null else null
	get_tree().paused = true
	_modal = _full_control(_root)
	_modal.z_index = 200
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(.025,.075,.10,.78)
	_modal.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	_modal.add_child(panel)
	_anchor_rect(panel, Control.PRESET_CENTER, Rect2(-225,-200,450,400))
	var buttons: VBoxContainer = VBoxContainer.new()
	panel.add_child(buttons)
	buttons.add_child(_label("UNA PICCOLA PAUSA",15,GOLD))
	buttons.add_child(_label("Il viaggio ti aspetta.",27))
	var resume: Button = _button("RIPRENDI",hide_pause)
	buttons.add_child(resume)
	buttons.add_child(_button("RICOMINCIA CHECKPOINT",func() -> void:
		hide_pause()
		SceneRouter.restart_checkpoint()))
	buttons.add_child(_button("TORNA AL MENU",func() -> void:
		hide_pause()
		SceneRouter.return_to_menu()))
	buttons.add_child(_label("ESC · RIPRENDI",12,MINT))
	resume.grab_focus.call_deferred()
	block_gameplay_input()

func hide_pause() -> void:
	get_tree().paused = false
	_pause_active = false
	if is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null
	_restore_mission_focus.call_deferred()
	block_gameplay_input()

func _restore_mission_focus() -> void:
	if _resume_focus == null:
		return
	var control: Control = _resume_focus.get_ref() as Control
	_resume_focus = null
	if is_instance_valid(control) and control.is_inside_tree() and control.is_visible_in_tree():
		control.grab_focus()

func block_gameplay_input(seconds: float = 0.25) -> void:
	_block_until = Time.get_ticks_msec() + int(maxf(seconds,0.0)*1000.0)
	_wait_for_interact_release = true

func is_gameplay_input_blocked() -> bool:
	return is_splash_visible() or _page != "game" or _pause_active or Time.get_ticks_msec() < _block_until or _wait_for_interact_release

func play_meow() -> void:
	play_character_voice(&"miao")

func play_character_voice(cue: StringName) -> void:
	if is_instance_valid(_meow):
		_meow.call("say", cue)

func play_character_celebration() -> void:
	if is_instance_valid(_meow):
		_meow.call("celebrate")

func stop_character_voice() -> void:
	if is_instance_valid(_meow):
		_meow.call("stop_all")

func _exit_tree() -> void:
	if is_instance_valid(_meow):
		stop_character_voice()

func _process(delta: float) -> void:
	if is_instance_valid(_meow):
		var chatter: bool = _page == "game" and not get_tree().paused and not _mission_overlay and not is_splash_visible() and not CinematicDirector.is_playing()
		_meow.call("set_chatter_enabled", chatter)
	if _wait_for_interact_release and not Input.is_action_pressed("interact"):
		_wait_for_interact_release = false
	if not get_tree().paused and _banner_remaining > 0.0:
		_banner_remaining -= delta
		if _banner_remaining <= 0.0:
			_banner.hide()
	_skip_label.visible = _page == "game" and CinematicDirector.is_playing()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	get_viewport().set_input_as_handled()
	if _page == "game":
		if _pause_active:
			hide_pause()
		else:
			show_pause()
	elif _page != "menu":
		show_main_menu()
