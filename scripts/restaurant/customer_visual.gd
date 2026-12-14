extends Node2D

var customer_name := ""
var state := "waiting_order"
var patience := 100.0
var profile_name := "Cliente"
var shirt_color := "#587D92"

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	_draw_oval(Vector2(0, 12), Vector2(18, 7), Color(0.18, 0.16, 0.15, 0.18))
	draw_circle(Vector2(0, -27), 10, Color("#E6B892"))
	draw_circle(Vector2(-3, -30), 3, Color("#5A493E"))
	draw_circle(Vector2(3, -30), 3, Color("#5A493E"))
	var shirt := Color(shirt_color) if state != "eating" else Color("#D79762")
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12, -17), Vector2(12, -17),
		Vector2(17, 10), Vector2(-17, 10)
	]), shirt)
	draw_line(Vector2(-12, -11), Vector2(-21, 2), shirt.darkened(0.15), 4)
	draw_line(Vector2(12, -11), Vector2(21, 2), shirt.darkened(0.15), 4)
	var bubble_color := Color("#FFF3D9")
	var bubble_text := "?"
	if state == "waiting_order":
		bubble_text = "..."
		bubble_color = Color("#F5C96F")
	elif state == "preparing":
		bubble_text = "!"
		bubble_color = Color("#E6A75B")
	elif state == "waiting_food":
		bubble_text = "✓"
		bubble_color = Color("#A8C98A")
	elif state == "eating":
		bubble_text = "♨"
		bubble_color = Color("#D79B7A")
	draw_circle(Vector2(20, -43), 14, bubble_color)
	draw_circle(Vector2(9, -31), 4, bubble_color)
	draw_string(ThemeDB.fallback_font, Vector2(13, -37), bubble_text, HORIZONTAL_ALIGNMENT_CENTER, 14, 16, Color("#4B4238"))
	if state == "waiting_order" or state == "waiting_food":
		draw_rect(Rect2(Vector2(-22, -58), Vector2(44, 5)), Color("#5A5147"))
		draw_rect(Rect2(Vector2(-22, -58), Vector2(44 * clamp(patience / 100.0, 0.0, 1.0), 5)), Color("#C96F62"))

func _draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 24:
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
