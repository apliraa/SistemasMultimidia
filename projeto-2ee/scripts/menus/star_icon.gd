extends Control

@export var filled: bool = true:
	set(value):
		if filled != value:
			filled = value
			queue_redraw()

@export var filled_color: Color = Color(1.0, 0.82, 0.15, 1.0)
@export var empty_color: Color = Color(0.28, 0.28, 0.28, 0.75)
@export var outline_color: Color = Color(0.15, 0.1, 0.04, 0.9)

func _draw() -> void:
	var center := size * 0.5
	var outer_radius := minf(size.x, size.y) * 0.45
	var inner_radius := outer_radius * 0.42
	if outer_radius <= 0.0:
		return

	var points := PackedVector2Array()
	for i in range(10):
		var angle := -PI * 0.5 + i * (PI / 5.0)
		var r := outer_radius if i % 2 == 0 else inner_radius
		points.append(center + Vector2(cos(angle), sin(angle)) * r)

	draw_colored_polygon(points, filled_color if filled else empty_color)

	var closed_points := PackedVector2Array(points)
	closed_points.append(points[0])
	draw_polyline(closed_points, outline_color, 1.5, true)
