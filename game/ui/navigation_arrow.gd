extends Control

var angle: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var centre: Vector2 = size * 0.5
	draw_circle(centre, 26.0, Color("193944"))
	draw_arc(centre, 25.0, 0, TAU, 40, Color("91bcab"), 1.5, true)
	draw_set_transform(centre, angle)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-18),Vector2(11,11),Vector2(0,6),Vector2(-11,11)]),Color("f8d680"))
