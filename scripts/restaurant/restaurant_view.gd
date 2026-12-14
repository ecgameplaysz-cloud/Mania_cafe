extends Node2D

const GRID := preload("res://scripts/systems/isometric_grid.gd")
const ITEM_SCENE := preload("res://scenes/furniture/furniture_item.tscn")
const CUSTOMER_SCENE := preload("res://scenes/restaurant/customer.tscn")
const STAFF_SCENE := preload("res://scenes/restaurant/staff.tscn")

var manager: FurnitureManager
var edit_mode := false
var selected_uid := -1
var room_center := Vector2i(12, 8)
var _visuals: Dictionary = {}
var service: CustomerService
var _customer_visuals: Dictionary = {}
var staff: StaffService
var _staff_visuals: Dictionary = {}

func _ready() -> void:
	refresh()

func _draw() -> void:
	_draw_room()

func _draw_room() -> void:
	var width := room_center.x
	var height := room_center.y
	var room_corners := PackedVector2Array([
		GRID.grid_to_local(Vector2i(0, 0), room_center) - Vector2(0, GRID.TILE_HEIGHT * 0.5),
		GRID.grid_to_local(Vector2i(width, 0), room_center) - Vector2(0, GRID.TILE_HEIGHT * 0.5),
		GRID.grid_to_local(Vector2i(width, height), room_center) - Vector2(0, GRID.TILE_HEIGHT * 0.5),
		GRID.grid_to_local(Vector2i(0, height), room_center) - Vector2(0, GRID.TILE_HEIGHT * 0.5)
	])
	var wall_height := 112.0
	var back_left := room_corners[0]
	var back_right := room_corners[1]
	draw_colored_polygon(PackedVector2Array([back_left, back_right, back_right - Vector2(0, wall_height), back_left - Vector2(0, wall_height)]), Color("#D9C6A7"))
	draw_colored_polygon(PackedVector2Array([back_left, room_corners[3], room_corners[3] - Vector2(0, wall_height), back_left - Vector2(0, wall_height)]), Color("#BBA98F"))
	draw_line(back_left - Vector2(0, wall_height), back_right - Vector2(0, wall_height), Color("#E7D7BD"), 6)
	draw_line(back_left - Vector2(0, wall_height), room_corners[3] - Vector2(0, wall_height), Color("#D0BDA1"), 6)
	for y in range(height):
		for x in range(width):
			var center := GRID.grid_to_local(Vector2i(x, y), room_center)
			var tile_color := Color("#C7AE8B") if (x + y) % 2 == 0 else Color("#C2A785")
			draw_colored_polygon(GRID.cell_polygon(center), tile_color)
			draw_polyline(GRID.cell_polygon(center), Color(0.48, 0.38, 0.29, 0.16), 1.0, true)
	_draw_wall_details(back_left, back_right)
	draw_polyline(PackedVector2Array([room_corners[0], room_corners[1], room_corners[2], room_corners[3], room_corners[0]]), Color("#77634F"), 5.0, true)

func _draw_wall_details(back_left: Vector2, back_right: Vector2) -> void:
	var window_center := (back_left + back_right) * 0.5 + Vector2(0, -62)
	draw_rect(Rect2(window_center + Vector2(-100, -29), Vector2(200, 58)), Color("#547981"))
	draw_rect(Rect2(window_center + Vector2(-94, -23), Vector2(188, 46)), Color("#B7D7D1"))
	draw_rect(Rect2(window_center + Vector2(-5, -23), Vector2(10, 46)), Color("#F0E4D0"))
	draw_rect(Rect2(window_center + Vector2(-94, -4), Vector2(188, 8)), Color("#F0E4D0"))
	draw_rect(Rect2(window_center + Vector2(-112, 23), Vector2(224, 8)), Color("#9C714C"))
	for side in [-1, 1]:
		var lamp := window_center + Vector2(150 * side, 6)
		draw_line(lamp + Vector2(0, -40), lamp + Vector2(0, -4), Color("#675D50"), 3)
		draw_circle(lamp + Vector2(0, 5), 14, Color("#E1B66F"))
		draw_circle(lamp + Vector2(0, 5), 8, Color("#F6D99A"))
	draw_rect(Rect2(back_left + Vector2(38, -50), Vector2(30, 20)), Color("#8C6047"))
	draw_circle(back_left + Vector2(53, -58), 13, Color("#73936F"))
	draw_circle(back_left + Vector2(43, -66), 9, Color("#8BA67B"))
	draw_circle(back_left + Vector2(63, -67), 10, Color("#5D8265"))

func screen_to_cell(screen_position: Vector2) -> Vector2i:
	var local_position := get_global_transform_with_canvas().affine_inverse() * screen_position
	var candidate := GRID.local_to_grid(local_position, room_center)
	if candidate.x < 0 or candidate.y < 0 or candidate.x >= room_center.x or candidate.y >= room_center.y:
		return Vector2i(-1, -1)
	var center := GRID.grid_to_local(candidate, room_center)
	if center.distance_to(local_position) > 40.0:
		return Vector2i(-1, -1)
	return candidate

func refresh() -> void:
	if manager != null:
		room_center = manager.room_size()
	_refresh_customers()
	_refresh_staff()
	if manager != null:
		room_center = manager.room_size()
		var active: Dictionary = {}
		for placement in manager.placements:
			var uid := int(placement["uid"])
			active[uid] = true
			var visual := _visuals.get(uid) as Node2D
			if not is_instance_valid(visual):
				visual = ITEM_SCENE.instantiate() as Node2D
				if visual == null:
					push_error("A cena visual do móvel não pôde ser instanciada.")
					continue
				add_child(visual)
				_visuals[uid] = visual
			var item := FurnitureCatalog.find(str(placement["id"]))
			var size := Vector2i(int(item.get("width", 1)), int(item.get("height", 1)))
			var first_cell := Vector2i(int(placement["x"]), int(placement["y"]))
			var last_cell := first_cell + size - Vector2i.ONE
			visual.set("item_id", str(placement["id"]))
			visual.set("selected", uid == selected_uid)
			visual.position = (GRID.grid_to_local(first_cell, room_center) + GRID.grid_to_local(last_cell, room_center)) * 0.5
			visual.z_index = first_cell.x + first_cell.y + size.x + size.y
			visual.queue_redraw()
		for uid in _visuals.keys():
			if not active.has(uid):
				var stale_visual := _visuals[uid] as Node2D
				if is_instance_valid(stale_visual):
					stale_visual.queue_free()
				_visuals.erase(uid)
	queue_redraw()

func _refresh_customers() -> void:
	if service == null:
		return
	var active: Dictionary = {}
	for customer in service.customers:
		var uid := int(customer["uid"])
		active[uid] = true
		var visual := _customer_visuals.get(uid) as Node2D
		if not is_instance_valid(visual):
			visual = CUSTOMER_SCENE.instantiate() as Node2D
			if visual == null:
				push_error("A cena visual do cliente não pôde ser instanciada.")
				continue
			add_child(visual)
			_customer_visuals[uid] = visual
		var cell := Vector2i(int(customer["x"]), int(customer["y"]))
		visual.position = GRID.grid_to_local(cell, room_center) + Vector2(0, -18)
		visual.z_index = cell.x + cell.y + 40
		visual.set("customer_name", str(customer["name"]))
		visual.set("state", str(customer["state"]))
		visual.set("patience", float(customer["patience"]))
		visual.set("profile_name", str(customer.get("profile_name", "Cliente")))
		visual.set("shirt_color", str(customer.get("shirt", "#587D92")))
		visual.queue_redraw()
	for uid in _customer_visuals.keys():
		if not active.has(uid):
			var stale_visual := _customer_visuals[uid] as Node2D
			if is_instance_valid(stale_visual):
				stale_visual.queue_free()
			_customer_visuals.erase(uid)

func _refresh_staff() -> void:
	if staff == null:
		return
	for member in staff.staff:
		var uid := int(member["uid"])
		var visual := _staff_visuals.get(uid) as Node2D
		if not is_instance_valid(visual):
			visual = STAFF_SCENE.instantiate() as Node2D
			if visual == null:
				push_error("A cena visual da equipe não pôde ser instanciada.")
				continue
			add_child(visual)
			_staff_visuals[uid] = visual
		var target := Vector2i(int(member["target_x"]), int(member["target_y"]))
		var destination := GRID.grid_to_local(target, room_center)
		visual.position = visual.position.lerp(destination + Vector2(0, -14), 0.14)
		visual.z_index = target.x + target.y + 45
		visual.set("member_name", str(member["name"]))
		visual.set("role", str(member["role"]))
		visual.set("busy", bool(member["busy"]))
		visual.queue_redraw()
