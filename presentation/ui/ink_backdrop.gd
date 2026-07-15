extends Control
class_name InkBackdrop

@export_enum("menu", "preparation") var scene_mode := "menu"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()


func set_scene_mode(value: String) -> void:
	scene_mode = value
	queue_redraw()


func _draw() -> void:
	var canvas := Rect2(Vector2.ZERO, size)
	draw_rect(canvas, Color(0.018, 0.018, 0.017, 1.0), true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 5.0)), Color(0.82, 0.64, 0.28, 0.30), true)
	draw_circle(Vector2(size.x * 0.78, size.y * 0.22), 92.0, Color(0.77, 0.73, 0.64, 0.055))
	draw_circle(Vector2(size.x * 0.78, size.y * 0.22), 56.0, Color(0.90, 0.84, 0.69, 0.035))
	_draw_mountains()
	_draw_brush_strokes()
	if scene_mode == "preparation":
		_draw_preparation_seal()


func _draw_mountains() -> void:
	var base_y := size.y * 0.82
	var rear := PackedVector2Array([
		Vector2(0, base_y), Vector2(size.x * 0.12, base_y - 110), Vector2(size.x * 0.24, base_y - 22),
		Vector2(size.x * 0.39, base_y - 168), Vector2(size.x * 0.54, base_y - 34), Vector2(size.x * 0.69, base_y - 134),
		Vector2(size.x * 0.84, base_y - 28), Vector2(size.x, base_y - 92), Vector2(size.x, size.y), Vector2(0, size.y),
	])
	draw_colored_polygon(rear, Color(0.12, 0.13, 0.12, 0.42))
	var front := PackedVector2Array([
		Vector2(0, size.y), Vector2(0, base_y + 8), Vector2(size.x * 0.18, base_y - 58),
		Vector2(size.x * 0.34, base_y + 12), Vector2(size.x * 0.54, base_y - 78), Vector2(size.x * 0.72, base_y + 4),
		Vector2(size.x * 0.91, base_y - 46), Vector2(size.x, base_y), Vector2(size.x, size.y),
	])
	draw_colored_polygon(front, Color(0.055, 0.058, 0.053, 0.90))


func _draw_brush_strokes() -> void:
	for index in range(7):
		var y := size.y * 0.18 + index * 56.0
		var start := Vector2(size.x * 0.08 + index * 14.0, y)
		var finish := Vector2(size.x * (0.34 + index * 0.035), y - 18.0)
		draw_line(start, finish, Color(0.78, 0.73, 0.63, 0.025 + index * 0.006), 10.0 - index * 0.8)


func _draw_preparation_seal() -> void:
	var center := Vector2(size.x * 0.34, size.y * 0.50)
	draw_circle(center, 156.0, Color(0.82, 0.64, 0.28, 0.035))
	draw_arc(center, 132.0, -2.4, 1.7, 64, Color(0.82, 0.64, 0.28, 0.20), 2.0)
	draw_arc(center, 104.0, -0.6, 2.8, 64, Color(0.91, 0.875, 0.80, 0.08), 1.0)
