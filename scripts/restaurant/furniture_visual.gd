extends Node2D

var item_id := ""
var selected := false

func _draw() -> void:
	if item_id.is_empty():
		return
	var item := FurnitureCatalog.find(item_id)
	if item.is_empty():
		return
	var tint := Color.html(str(item.get("color", "#D99A59")))
	match str(item.get("shape", "")):
		"round", "bistro":
			_draw_table(tint, item_id == "table_bistro")
		"chair":
			_draw_chair(tint)
		"counter":
			_draw_counter(tint)
		"stove":
			_draw_stove(tint)
		"plant":
			_draw_plant(tint)
	if selected:
		draw_arc(Vector2(0, 7), 36, 0.0, TAU, 48, Color(1.0, 0.78, 0.35, 0.95), 3.0, true)

func _draw_table(tint: Color, long_table: bool) -> void:
	var width := 44.0 if long_table else 35.0
	draw_oval(Vector2(0, 20), Vector2(width, 12), Color(0.18, 0.16, 0.15, 0.22))
	draw_rect(Rect2(Vector2(-4, -1), Vector2(8, 25)), tint.darkened(0.28))
	draw_oval(Vector2(0, 0), Vector2(width, 13), tint.darkened(0.35))
	draw_oval(Vector2(0, -4), Vector2(width, 13), tint.lightened(0.12))
	draw_arc(Vector2(0, -5), width - 7, PI * 1.08, PI * 1.92, 24, Color(1, 0.91, 0.75, 0.8), 2)

func _draw_chair(tint: Color) -> void:
	draw_oval(Vector2(0, 12), Vector2(23, 8), Color(0.18, 0.16, 0.15, 0.18))
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -9), Vector2(12, -9), Vector2(10, 5), Vector2(-10, 5)]), tint.darkened(0.18))
	draw_rect(Rect2(Vector2(-10, 3), Vector2(20, 7)), tint.lightened(0.08))
	draw_line(Vector2(-8, 8), Vector2(-10, 20), tint.darkened(0.35), 3)
	draw_line(Vector2(8, 8), Vector2(10, 20), tint.darkened(0.35), 3)

func _draw_counter(tint: Color) -> void:
	draw_oval(Vector2(0, 20), Vector2(78, 13), Color(0.18, 0.16, 0.15, 0.22))
	draw_colored_polygon(PackedVector2Array([Vector2(-38, -7), Vector2(0, -25), Vector2(38, -7), Vector2(0, 12)]), tint.lightened(0.13))
	draw_colored_polygon(PackedVector2Array([Vector2(-38, -7), Vector2(0, 12), Vector2(0, 36), Vector2(-38, 17)]), tint.darkened(0.22))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 12), Vector2(38, -7), Vector2(38, 17), Vector2(0, 36)]), tint.darkened(0.38))
	draw_line(Vector2(-28, 1), Vector2(-4, 13), Color(0.98, 0.83, 0.62, 0.85), 2)
	draw_line(Vector2(7, 13), Vector2(30, 2), Color(0.98, 0.83, 0.62, 0.55), 2)

func _draw_stove(tint: Color) -> void:
	draw_oval(Vector2(0, 15), Vector2(35, 10), Color(0.18, 0.16, 0.15, 0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -9), Vector2(0, -20), Vector2(22, -9), Vector2(0, 3)]), tint.lightened(0.16))
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -9), Vector2(0, 3), Vector2(0, 26), Vector2(-22, 14)]), tint.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 3), Vector2(22, -9), Vector2(22, 14), Vector2(0, 26)]), tint.darkened(0.35))
	for burner in [Vector2(-9, -9), Vector2(8, -9)]:
		draw_circle(burner, 5.5, Color(0.28, 0.32, 0.34))
		draw_circle(burner, 2.3, Color(0.89, 0.64, 0.36))

func _draw_plant(tint: Color) -> void:
	draw_oval(Vector2(0, 15), Vector2(25, 9), Color(0.18, 0.16, 0.15, 0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(-11, 1), Vector2(11, 1), Vector2(8, 18), Vector2(-8, 18)]), Color("#B96F56"))
	draw_arc(Vector2(0, 2), 11, 0, PI, 24, Color("#E4A47C"), 3)
	for leaf in [Vector2(-10, -5), Vector2(-4, -15), Vector2(3, -18), Vector2(10, -9), Vector2(0, -10)]:
		draw_line(Vector2(0, 5), leaf, tint.darkened(0.2), 3)
		draw_oval(leaf, Vector2(5, 9), tint.lightened(0.08))

func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 32:
		var angle := TAU * float(index) / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
