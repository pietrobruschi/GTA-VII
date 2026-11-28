extends Control
## Original procedural poster illustration, no imported artwork.

var _time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var scale_factor: Vector2 = size / Vector2(1280.0, 720.0)
	draw_set_transform(Vector2.ZERO, 0.0, scale_factor)
	draw_rect(Rect2(0, 0, 1280, 720), Color("132f3b"))
	draw_rect(Rect2(750, 0, 530, 720), Color("234853"))
	draw_circle(Vector2(1040, 173), 92.0, Color("f6c970"))
	draw_circle(Vector2(1040, 173), 110.0, Color(0.96, 0.79, 0.44, 0.06))
	draw_colored_polygon(PackedVector2Array([Vector2(630, 400), Vector2(825, 144), Vector2(1030, 400)]), Color("345b61"))
	draw_colored_polygon(PackedVector2Array([Vector2(900, 420), Vector2(1130, 240), Vector2(1390, 420)]), Color("426c6b"))
	draw_colored_polygon(PackedVector2Array([Vector2(715, 480), Vector2(885, 305), Vector2(1090, 480)]), Color("6c8980"))
	draw_rect(Rect2(710, 465, 570, 255), Color("81998a"))
	_house(Vector2(770, 415), Vector2(102, 112), Color("dfa679"))
	_house(Vector2(899, 377), Vector2(115, 150), Color("f0cf9d"))
	_house(Vector2(1040, 408), Vector2(135, 119), Color("d37f63"))
	draw_rect(Rect2(1222, 330, 35, 197), Color("e9c295"))
	draw_colored_polygon(PackedVector2Array([Vector2(1213,330), Vector2(1239,292), Vector2(1266,330)]), Color("b66048"))
	draw_circle(Vector2(1239, 356), 10.0, Color("f7e1b0"))
	draw_line(Vector2(1239,356), Vector2(1239,349), Color("234853"), 2.0)
	draw_line(Vector2(1239,356), Vector2(1245,356), Color("234853"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(970, 525), Vector2(1050, 525), Vector2(1295, 720), Vector2(720,720)]), Color("3c5559"))
	draw_line(Vector2(1010,540), Vector2(1015,566), Color("f8e2b4"), 4.0)
	draw_line(Vector2(1019,591), Vector2(1025,626), Color("f8e2b4"), 5.0)
	draw_line(Vector2(1032,657), Vector2(1041,704), Color("f8e2b4"), 7.0)
	_tree(Vector2(735,510), 0.95)
	_tree(Vector2(1195,550), 1.2)
	_tree(Vector2(862,590), 0.7)
	# Tiny original compact car, a lighthearted journey motif.
	var bob: float = sin(_time * 1.8) * 1.5
	draw_rect(Rect2(1009, 587 + bob, 95, 38), Color("e9b74f"))
	draw_colored_polygon(PackedVector2Array([Vector2(1026,587+bob), Vector2(1036,565+bob), Vector2(1074,565+bob), Vector2(1090,587+bob)]), Color("e9b74f"))
	draw_rect(Rect2(1038, 569+bob, 34, 17), Color("315766"))
	draw_circle(Vector2(1030,626+bob), 11, Color("172f39"))
	draw_circle(Vector2(1086,626+bob), 11, Color("172f39"))
	draw_rect(Rect2(1096,594+bob,8,9), Color("fff1cf"))
	# Paper edge and small repeated travel ticks.
	draw_line(Vector2(690,44), Vector2(690,676), Color(1,1,1,.12), 1.0)
	for index: int in range(7):
		draw_line(Vector2(1251, 35 + index*12), Vector2(1263,35 + index*12), Color("dca76a"), 2)

func _house(origin: Vector2, dimensions: Vector2, tint: Color) -> void:
	draw_rect(Rect2(origin, dimensions), tint)
	draw_colored_polygon(PackedVector2Array([origin+Vector2(-8,0), origin+Vector2(dimensions.x*.5,-31), origin+Vector2(dimensions.x+8,0)]), Color("a35f4d"))
	for row: int in range(2):
		for column: int in range(3):
			var window_pos: Vector2 = origin+Vector2(12+column*(dimensions.x-26)/3.0,18+row*40)
			draw_rect(Rect2(window_pos, Vector2(16,23)), Color("34545a"))
			draw_line(window_pos+Vector2(8,0),window_pos+Vector2(8,23),Color("efdbb2"),2)
	draw_rect(Rect2(origin+Vector2(dimensions.x*.5-10,dimensions.y-30),Vector2(20,30)),Color("755c4d"))

func _tree(foot: Vector2, factor: float) -> void:
	draw_line(foot, foot-Vector2(0,58)*factor, Color("594d3d"), 6.0*factor)
	draw_circle(foot-Vector2(0,64)*factor, 28*factor, Color("345f54"))
	draw_circle(foot-Vector2(14,73)*factor, 19*factor, Color("487866"))
