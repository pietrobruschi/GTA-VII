extends RefCounted
## Original vector illustration for the final academic courtyard sprint.

const PEOPLE: Script = preload("res://ui/m04/portraits/people_portraits.gd")
const GROUND: float = 554.0
const INK := Color("163746")
const CREAM := Color("fff3da")
const GOLD := Color("efba59")

static func draw_course(canvas: CanvasItem, distance: float, jump_height: float, clock: float, obstacles: Array[Dictionary], items: Array[Dictionary], collected: Array[String], font: Font) -> void:
	canvas.draw_rect(Rect2(0, 118, 1280, 436), Color("a9c7c6"))
	canvas.draw_circle(Vector2(1115, 226), 73, Color("f7dc9e"))
	canvas.draw_circle(Vector2(1115, 226), 54, Color("ffe9b7"))
	_cloud(canvas, Vector2(225 - fmod(distance * 0.035, 1550.0), 201), 1.0)
	_cloud(canvas, Vector2(851 - fmod(distance * 0.028, 1550.0), 175), 0.7)
	var drift: float = fmod(distance * 0.11, 176.0)
	for index: int in range(-1, 9):
		var x: float = float(index) * 176.0 - drift
		_building(canvas, Vector2(x, 309), index)
	canvas.draw_rect(Rect2(0, 493, 1280, 61), Color("91a78f"))
	for index: int in range(-1, 9):
		var x: float = float(index) * 182.0 - fmod(distance * 0.34, 182.0)
		canvas.draw_line(Vector2(x, 554), Vector2(x + 95, 512), Color("6f8d7e"), 2.0, true)
		canvas.draw_circle(Vector2(x + 32, 513), 13, Color("789b81"))
		canvas.draw_circle(Vector2(x + 18, 514), 10, Color("789b81"))
	canvas.draw_rect(Rect2(0, 552, 1280, 76), Color("d0b694"))
	canvas.draw_line(Vector2(0, GROUND), Vector2(1280, GROUND), INK, 4.0, true)
	canvas.draw_line(Vector2(0, GROUND + 8), Vector2(1280, GROUND + 8), Color("e8d0ab"), 2.0, true)
	for index: int in range(-1, 14):
		var x: float = float(index) * 110.0 - fmod(distance, 110.0)
		canvas.draw_line(Vector2(x, 590), Vector2(x + 62, 590), Color("ad9479"), 2.0, true)
		canvas.draw_line(Vector2(x + 48, 616), Vector2(x + 84, 616), Color("ad9479"), 2.0, true)
	for obstacle: Dictionary in obstacles:
		var x: float = 265.0 + float(obstacle.x) - distance
		if x < -220.0 or x > 1460.0:
			continue
		var id: String = str(obstacle.id)
		var shirt: Color = Color("51657d") if id == "relatore" else Color("778d74")
		if id == "madre":
			shirt = Color("b07989")
		draw_person(canvas, Vector2(x, GROUND), 0.97, shirt, 0.0, false, id)
		var label: String = str(obstacle.label)
		var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19).x
		canvas.draw_rect(Rect2(x - width * 0.5 - 12, GROUND - 158, width + 24, 31), INK)
		canvas.draw_string(font, Vector2(x - width * 0.5, GROUND - 136), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, CREAM)
	for item: Dictionary in items:
		if str(item.id) in collected:
			continue
		var x: float = 265.0 + float(item.x) - distance
		if x < -120.0 or x > 1400.0:
			continue
		var at := Vector2(x, GROUND - float(item.height))
		canvas.draw_circle(at, 36, Color(1.0, 0.9, 0.58, 0.48))
		canvas.draw_arc(at, 39.0, -0.5 + clock * 0.8, 3.8 + clock * 0.8, 32, Color("fff3c9"), 2.0, true)
		draw_item(canvas, str(item.id), at, 1.0, true)
	var finish_x: float = 265.0 + 3200.0 - distance
	if finish_x < 1460.0:
		_finish(canvas, Vector2(finish_x, GROUND), font)
	# A ground shadow keeps the shared jump readable for both characters.
	var shadow_width: float = lerpf(31.0, 16.0, clampf(jump_height / 307.0, 0.0, 1.0))
	canvas.draw_line(Vector2(265 - shadow_width, GROUND + 6), Vector2(265 + shadow_width, GROUND + 6), Color(0.06, 0.16, 0.20, 0.18), 7.0, true)
	canvas.draw_line(Vector2(210 - shadow_width * 0.8, GROUND + 6), Vector2(210 + shadow_width * 0.8, GROUND + 6), Color(0.06, 0.16, 0.20, 0.18), 7.0, true)
	var stride: float = 0.0 if jump_height > 0 else clock * 11.0
	draw_robot(canvas, Vector2(210, GROUND - jump_height), 0.96, stride)
	draw_person(canvas, Vector2(265, GROUND - jump_height), 1.0, Color("cf4955"), stride, true)

static func _cloud(canvas: CanvasItem, at: Vector2, scale: float) -> void:
	var color := Color(0.93, 0.96, 0.88, 0.69)
	canvas.draw_circle(at, 22.0 * scale, color)
	canvas.draw_circle(at + Vector2(24, -10) * scale, 29.0 * scale, color)
	canvas.draw_circle(at + Vector2(53, 1) * scale, 21.0 * scale, color)
	canvas.draw_rect(Rect2(at + Vector2(-4, 0) * scale, Vector2(60, 19) * scale), color)

static func _building(canvas: CanvasItem, at: Vector2, index: int) -> void:
	canvas.draw_rect(Rect2(at, Vector2(176, 184)), Color("d4c7ac"))
	canvas.draw_rect(Rect2(at + Vector2(0, -13), Vector2(176, 16)), Color("a58f73"))
	canvas.draw_rect(Rect2(at + Vector2(0, 4), Vector2(176, 5)), Color("eadbbd"))
	for x: float in [28.0, 117.0]:
		canvas.draw_rect(Rect2(at + Vector2(x, 29), Vector2(37, 46)), Color("638187"))
		canvas.draw_rect(Rect2(at + Vector2(x - 4, 74), Vector2(45, 6)), Color("eee0c2"))
		canvas.draw_line(at + Vector2(x + 18, 29), at + Vector2(x + 18, 75), Color("b4c3b9"), 2.0, true)
	for x: float in [25.0, 113.0]:
		canvas.draw_rect(Rect2(at + Vector2(x, 132), Vector2(40, 52)), Color("496871"))
		canvas.draw_circle(at + Vector2(x + 20, 132), 20, Color("496871"))
		canvas.draw_rect(Rect2(at + Vector2(x - 7, 111), Vector2(8, 73)), Color("e8d9b8"))
		canvas.draw_rect(Rect2(at + Vector2(x + 39, 111), Vector2(8, 73)), Color("e8d9b8"))
	if posmod(index, 3) == 1:
		canvas.draw_rect(Rect2(at + Vector2(70, 40), Vector2(34, 76)), Color("a8b49f"))
		canvas.draw_line(at + Vector2(86, 45), at + Vector2(86, 109), Color("e8d9b8"), 2.0, true)

static func draw_person(canvas: CanvasItem, base: Vector2, scale: float, shirt: Color, phase: float, graduate: bool, role: String = "") -> void:
	if not graduate and role in ["relatore", "controrelatore", "madre"]:
		PEOPLE.draw_person(canvas, base, scale, role)
		return
	var ink: Color = INK
	var skin := Color("e5ba95")
	var wave: float = sin(phase) * 10.0
	_line(canvas, base, scale, Vector2(-7, -33), Vector2(-9 + wave, -4), ink, 8)
	_line(canvas, base, scale, Vector2(7, -33), Vector2(9 - wave, -4), ink, 8)
	_line(canvas, base, scale, Vector2(-10 + wave, -3), Vector2(-1 + wave, -3), Color("f7ead0"), 5)
	_line(canvas, base, scale, Vector2(8 - wave, -3), Vector2(17 - wave, -3), Color("f7ead0"), 5)
	_poly(canvas, base, scale, [Vector2(-16, -69), Vector2(14, -69), Vector2(19, -35), Vector2(-18, -35)], shirt)
	_line(canvas, base, scale, Vector2(-14, -61), Vector2(-23 - wave * 0.6, -42), shirt, 10)
	_line(canvas, base, scale, Vector2(13, -60), Vector2(22 + wave * 0.6, -47), shirt, 10)
	canvas.draw_circle(base + Vector2(-23 - wave * 0.6, -40) * scale, 4.5 * scale, skin)
	canvas.draw_circle(base + Vector2(22 + wave * 0.6, -45) * scale, 4.5 * scale, skin)
	canvas.draw_circle(base + Vector2(0, -81) * scale, 14.0 * scale, skin)
	canvas.draw_circle(base + Vector2(-6, -85) * scale, 10.0 * scale, Color("533c36"))
	for curl: int in range(7):
		var angle: float = PI + float(curl) * PI / 6.0
		var at: Vector2 = base + (Vector2(0, -84) + Vector2.from_angle(angle) * 11.0) * scale
		canvas.draw_circle(at, 5.2 * scale, Color("533c36"))
	if role == "madre":
		canvas.draw_circle(base + Vector2(-12, -76) * scale, 7.0 * scale, Color("533c36"))
		canvas.draw_circle(base + Vector2(-14, -69) * scale, 5.5 * scale, Color("533c36"))
		canvas.draw_circle(base + Vector2(13, -75) * scale, 6.0 * scale, Color("533c36"))
	canvas.draw_circle(base + Vector2(7, -81) * scale, 1.8 * scale, ink)
	_line(canvas, base, scale, Vector2(5, -73), Vector2(10, -74), Color("9a6656"), 1.5)
	if graduate:
		canvas.draw_arc(base + Vector2(0, -67) * scale, 10.0 * scale, 0.0, PI, 12, Color("a92e42"), 4.0 * scale, true)
		_poly(canvas, base, scale, [Vector2(-5, -49), Vector2(-5, -57), Vector2(-1, -54), Vector2(4, -57), Vector2(6, -49)], Color("ffe3a3"))
		canvas.draw_circle(base + Vector2(0, -49) * scale, 5.0 * scale, Color("ffe3a3"))
	else:
		_line(canvas, base, scale, Vector2(0, -65), Vector2(0, -39), shirt.lightened(0.28), 2.0)
		if role != "madre":
			_poly(canvas, base, scale, [Vector2(-4, -66), Vector2(1, -59), Vector2(5, -66)], CREAM)

static func draw_robot(canvas: CanvasItem, base: Vector2, scale: float, phase: float) -> void:
	var bob: float = absf(sin(phase)) * 1.0
	base.y -= bob * scale
	canvas.draw_rect(Rect2(base + Vector2(-23, -10) * scale, Vector2(46, 9) * scale), INK)
	for x: float in [-14.0, 14.0]:
		canvas.draw_circle(base + Vector2(x, -2) * scale, 5.0 * scale, Color("283a43"))
	canvas.draw_rect(Rect2(base + Vector2(-12, -27) * scale, Vector2(24, 17) * scale), Color("263c45"))
	for rib: int in range(4):
		_line(canvas, base, scale, Vector2(-13, -13 - rib * 4), Vector2(13, -13 - rib * 4), Color("748a8e"), 1.7)
	canvas.draw_rect(Rect2(base + Vector2(-17, -48) * scale, Vector2(34, 25) * scale), Color("e9dec0"))
	canvas.draw_rect(Rect2(base + Vector2(-12, -44) * scale, Vector2(24, 16) * scale), Color("8ea6a7"))
	_line(canvas, base, scale, Vector2(-20, -44), Vector2(-23 - sin(phase) * 3, -27), INK, 5)
	_line(canvas, base, scale, Vector2(20, -44), Vector2(23 + sin(phase) * 3, -27), INK, 5)
	canvas.draw_rect(Rect2(base + Vector2(-23, -77) * scale, Vector2(46, 29) * scale), Color("eee4ca"))
	canvas.draw_rect(Rect2(base + Vector2(-19, -73) * scale, Vector2(38, 21) * scale), Color("163746"))
	for x: float in [-8.0, 8.0]:
		_line(canvas, base, scale, Vector2(x, -68), Vector2(x, -61), Color("9ae6dd"), 3.0)
	canvas.draw_arc(base + Vector2(0, -62) * scale, 6.0 * scale, 0.2, PI - 0.2, 12, Color("9ae6dd"), 1.5 * scale, true)
	_line(canvas, base, scale, Vector2(0, -78), Vector2(0, -84), INK, 2)
	canvas.draw_circle(base + Vector2(0, -85) * scale, 3.0 * scale, GOLD)

static func draw_item(canvas: CanvasItem, id: String, center: Vector2, scale: float, active: bool) -> void:
	var gold: Color = GOLD if active else Color("667f81")
	match id:
		"corona":
			var green: Color = Color("3b9070") if active else gold
			canvas.draw_arc(center, 20 * scale, -1.15, 4.29, 32, green, 3 * scale, true)
			for side: float in [-1.0, 1.0]:
				for index: int in range(7):
					var angle: float = -PI * 0.5 + float(index + 1) * PI / 8.0
					var leaf: Vector2 = Vector2(cos(angle) * side, sin(angle)) * 20.0
					var radial := Vector2(cos(angle) * side, sin(angle))
					var tangent := Vector2(-radial.y, radial.x)
					_poly(canvas, center, scale, [leaf - radial * 4.0, leaf + tangent * 5.0, leaf + radial * 10.0, leaf - tangent * 5.0], green)
			var ribbon: Color = Color("bd6173") if active else gold
			_poly(canvas, center, scale, [Vector2(-2, 17), Vector2(-15, 29), Vector2(-13, 15)], ribbon)
			_poly(canvas, center, scale, [Vector2(2, 17), Vector2(15, 29), Vector2(13, 15)], ribbon)
			canvas.draw_circle(center + Vector2(0, 18) * scale, 4.0 * scale, ribbon)
		"bottiglia":
			_poly(canvas, center, scale, [Vector2(-7, -26), Vector2(7, -26), Vector2(7, -11), Vector2(15, -3), Vector2(15, 25), Vector2(-15, 25), Vector2(-15, -3), Vector2(-7, -11)], Color("3b907e") if active else gold)
			canvas.draw_rect(Rect2(center + Vector2(-8, -31) * scale, Vector2(16, 7) * scale), gold)
			canvas.draw_rect(Rect2(center + Vector2(-13, 3) * scale, Vector2(26, 13) * scale), CREAM if active else Color("a5b2a8"))
			canvas.draw_line(center + Vector2(-8, 21) * scale, center + Vector2(-8, -1) * scale, Color("82bf9b") if active else gold, 2 * scale, true)
		"festoni":
			_poly(canvas, center, scale, [Vector2(-18, 22), Vector2(-9, 27), Vector2(16, -9), Vector2(2, -18)], Color("c66e7a") if active else gold)
			_line(canvas, center, scale, Vector2(4, -14), Vector2(13, -30), gold, 3)
			_line(canvas, center, scale, Vector2(8, -8), Vector2(31, -15), Color("4d9b9b") if active else gold, 3)
			_line(canvas, center, scale, Vector2(0, -17), Vector2(-8, -36), Color("a96c7c") if active else gold, 3)
			for at: Vector2 in [Vector2(-18, -25), Vector2(20, -30), Vector2(32, -4), Vector2(3, -38)]:
				canvas.draw_rect(Rect2(center + at * scale, Vector2(5, 5) * scale), gold)

static func _finish(canvas: CanvasItem, at: Vector2, font: Font) -> void:
	canvas.draw_line(at + Vector2(-34, 0), at + Vector2(-34, -176), INK, 5.0, true)
	canvas.draw_line(at + Vector2(34, 0), at + Vector2(34, -176), INK, 5.0, true)
	canvas.draw_rect(Rect2(at + Vector2(-42, -182), Vector2(84, 18)), GOLD)
	canvas.draw_rect(Rect2(at + Vector2(-29, -157), Vector2(58, 84)), CREAM)
	canvas.draw_circle(at + Vector2(-29, -148), 9, Color("d9bf92"))
	canvas.draw_circle(at + Vector2(29, -82), 9, Color("d9bf92"))
	canvas.draw_line(at + Vector2(-17, -137), at + Vector2(17, -137), Color("a8906b"), 2.0, true)
	canvas.draw_line(at + Vector2(-17, -126), at + Vector2(12, -126), Color("a8906b"), 2.0, true)
	canvas.draw_circle(at + Vector2(0, -101), 8, Color("c76463"))
	canvas.draw_line(at + Vector2(-5, -95), at + Vector2(-7, -82), Color("c76463"), 4.0, true)
	canvas.draw_line(at + Vector2(5, -95), at + Vector2(7, -82), Color("c76463"), 4.0, true)
	var label: String = "PERGAMENA"
	var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x
	canvas.draw_rect(Rect2(at + Vector2(-width * 0.5 - 10, -224), Vector2(width + 20, 29)), INK)
	canvas.draw_string(font, at + Vector2(-width * 0.5, -203), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, CREAM)

static func _line(canvas: CanvasItem, base: Vector2, scale: float, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	canvas.draw_line(base + from * scale, base + to * scale, color, width * scale, true)

static func _poly(canvas: CanvasItem, base: Vector2, scale: float, points: Array[Vector2], color: Color) -> void:
	var shape := PackedVector2Array()
	for point: Vector2 in points:
		shape.append(base + point * scale)
	canvas.draw_colored_polygon(shape, color)
