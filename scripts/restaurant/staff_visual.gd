extends Node2D

var member_name := ""
var role := "waiter"
var busy := false

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_oval(Vector2(0, 14), Vector2(16, 6), Color(0.18, 0.16, 0.15, 0.16))
	draw_circle(Vector2(0, -24), 9, Color("#E2B68D"))
	var uniform := Color("#637F86") if role == "waiter" else Color("#ECE1C8")
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -15), Vector2(10, -15),
		Vector2(14, 8), Vector2(-14, 8)
	]), uniform)
	draw_line(Vector2(-10, -8), Vector2(-18, 4), uniform.darkened(0.15), 4)
	draw_line(Vector2(10, -8), Vector2(18, 4), uniform.darkened(0.15), 4)
	if role == "cook":
		draw_oval(Vector2(0, -35), Vector2(12, 6), Color("#F5F0E5"))
		draw_rect(Rect2(Vector2(-8, -42), Vector2(16, 8)), Color("#F5F0E5"))
	if busy:
		draw_circle(Vector2(15, -38), 7, Color("#E3B66C"))
		draw_string(ThemeDB.fallback_font, Vector2(12, -33), "!", HORIZONTAL_ALIGNMENT_CENTER, 10, 14, Color("#4A4035"))

func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 24:
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
