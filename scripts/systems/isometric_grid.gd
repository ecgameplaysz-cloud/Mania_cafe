class_name IsometricGrid
extends RefCounted

const TILE_WIDTH := 80.0
const TILE_HEIGHT := 40.0

static func grid_to_local(cell: Vector2i, room_size: Vector2i) -> Vector2:
	var centered_x := float(cell.x) - (float(room_size.x) - 1.0) * 0.5
	var centered_y := float(cell.y) - (float(room_size.y) - 1.0) * 0.5
	return Vector2((centered_x - centered_y) * TILE_WIDTH * 0.5, (centered_x + centered_y) * TILE_HEIGHT * 0.5)

static func local_to_grid(position: Vector2, room_size: Vector2i) -> Vector2i:
	var centered_x := position.x / TILE_WIDTH + position.y / TILE_HEIGHT
	var centered_y := position.y / TILE_HEIGHT - position.x / TILE_WIDTH
	return Vector2i(
		roundi(centered_x + (float(room_size.x) - 1.0) * 0.5),
		roundi(centered_y + (float(room_size.y) - 1.0) * 0.5)
	)

static func cell_polygon(center: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -TILE_HEIGHT * 0.5),
		center + Vector2(TILE_WIDTH * 0.5, 0),
		center + Vector2(0, TILE_HEIGHT * 0.5),
		center + Vector2(-TILE_WIDTH * 0.5, 0)
	])
