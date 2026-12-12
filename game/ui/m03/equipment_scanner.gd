extends Control
## Original three-sector maintenance scanner for the equipment cue.

const MINT := Color("a0c9bd")
const GOLD := Color("f6c970")
const CREAM := Color("fff1cf")
const TOOL_NAMES := ["SONDA", "CHIAVE", "IMPULSO"]
const TOOLS := ["Sonda diagnostica", "Chiave di servizio", "Emettitore a impulsi"]

var _progress: float = 0.0
var _font: FontVariation


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.65
	resized.connect(queue_redraw)


func set_scan_progress(progress: float) -> void:
	_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if _font == null:
		return
	var radius: float = clampf(minf(size.x * 0.16, size.y * 0.25), 48.0, 171.0)
	var center := Vector2(size.x * (0.50 if size.x < 740.0 else 0.27), size.y * 0.50)
	var sweep: float = lerpf(-PI * 0.5, 5.0 * PI / 6.0, smoothstep(0.0, 0.70, _progress))
	var selected: int = clampi(roundi((sweep + PI * 0.5) / (TAU / 3.0)), 0, 2)
	var locked: bool = _progress >= 0.70
	draw_circle(center, radius + 8.0, Color(0.015, 0.037, 0.05, 0.94), true, -1.0, true)
	draw_arc(center, radius + 10.0, 0.0, TAU, 96, Color("456b74"), 1.5, true)
	for index: int in range(48):
		var tick: Vector2 = Vector2.from_angle(index * TAU / 48.0)
		var length: float = 7.0 if index % 4 == 0 else 3.0
		draw_line(center + tick * (radius + 14.0), center + tick * (radius + 14.0 + length), MINT, 1.0, true)
	for index: int in range(3):
		var angle: float = -PI * 0.5 + index * TAU / 3.0
		var hot: bool = index == selected
		_sector(center, radius, angle, hot)
		var tool_center: Vector2 = center + Vector2.from_angle(angle) * radius * 0.67
		_icon(index, tool_center - Vector2(0, radius * 0.04), radius / 166.0, GOLD if hot else MINT)
		_center_text(TOOL_NAMES[index], tool_center + Vector2(0, radius * 0.19), clampi(roundi(radius / 12.0), 8, 14), GOLD if hot else CREAM)
	draw_circle(center, radius * 0.27, Color("142f3b"), true, -1.0, true)
	draw_arc(center, radius * 0.27, 0.0, TAU, 48, Color("5d8791"), 1.0, true)
	var needle: Vector2 = Vector2.from_angle(sweep)
	draw_line(center + needle * (radius + 10.0), center + needle * (radius + 25.0), GOLD, 3.0, true)
	_center_text("✓" if locked else "%d%%" % roundi(_progress / 0.70 * 100.0), center + Vector2(0, 9.0), maxi(12, roundi(radius / 6.0)), GOLD)
	_center_text("SELEZIONE ATTREZZATURA", center - Vector2(0, radius + 39.0), maxi(11, roundi(radius / 9.0)), MINT)
	_center_text(TOOLS[selected], center + Vector2(0, radius + 42.0), maxi(14, roundi(radius / 6.5)), CREAM)
	_center_text("INNESTATO" if locked else "SCANSIONE IN CORSO", center + Vector2(0, radius + 65.0), 12, GOLD if locked else MINT)


func _sector(center: Vector2, radius: float, angle: float, hot: bool) -> void:
	var points := PackedVector2Array()
	var half_arc: float = PI / 3.0 - 0.053
	for step: int in range(21):
		var theta: float = lerpf(angle - half_arc, angle + half_arc, float(step) / 20.0)
		points.append(center + Vector2.from_angle(theta) * radius)
	for step: int in range(20, -1, -1):
		var theta: float = lerpf(angle - half_arc, angle + half_arc, float(step) / 20.0)
		points.append(center + Vector2.from_angle(theta) * radius * 0.33)
	draw_colored_polygon(points, Color("3d4d47") if hot else Color("193b47"))
	points.append(points[0])
	draw_polyline(points, GOLD if hot else Color("41616c"), 2.0 if hot else 1.0, true)


func _icon(index: int, center: Vector2, scale_factor: float, ink: Color) -> void:
	match index:
		0:
			# Inspection probe with two fixed sensor pads.
			draw_rect(Rect2(center + Vector2(-14, -19) * scale_factor, Vector2(28, 31) * scale_factor), ink, false, 2.0)
			draw_rect(Rect2(center + Vector2(-9, -14) * scale_factor, Vector2(18, 8) * scale_factor), ink)
			draw_line(center + Vector2(0, 12) * scale_factor, center + Vector2(0, 20) * scale_factor, ink, 3.0, true)
		1:
			# Service key, shaped like a short open-jaw tool.
			var points := PackedVector2Array()
			for point: Vector2 in [Vector2(-16, 13), Vector2(3, -6), Vector2(2, -15), Vector2(10, -20), Vector2(10, -11), Vector2(16, -9), Vector2(23, -15), Vector2(23, -6), Vector2(15, 2), Vector2(7, 0), Vector2(-10, 19)]:
				points.append(center + point * scale_factor)
			draw_colored_polygon(points, ink)
		2:
			# Fictional emitter with open coils and a luminous pulse at the tip.
			var points := PackedVector2Array()
			for point: Vector2 in [Vector2(-22, -9), Vector2(4, -9), Vector2(9, -4), Vector2(9, 6), Vector2(-6, 6), Vector2(-9, 16), Vector2(-17, 16), Vector2(-15, 6), Vector2(-22, 6)]:
				points.append(center + point * scale_factor)
			draw_colored_polygon(points, ink)
			for coil: float in [14.0, 20.0]:
				draw_arc(center + Vector2(coil, -1) * scale_factor, 7.0 * scale_factor, -1.04, 1.04, 12, ink, 2.0, true)


func _center_text(words: String, baseline: Vector2, font_size: int, ink: Color) -> void:
	var width: float = _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	draw_string(_font, baseline - Vector2(width * 0.5, 0.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, ink)
