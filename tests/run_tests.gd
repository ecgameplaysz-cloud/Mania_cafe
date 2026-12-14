extends SceneTree

const GRID := preload("res://scripts/systems/isometric_grid.gd")
const MANAGER_SCRIPT := preload("res://scripts/systems/furniture_manager.gd")
const MAIN_SCENE := preload("res://scenes/main.tscn")

var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_isometric_conversion()
	_test_placement_and_overlap()
	_test_save_and_load()
	await _test_main_scene()
	if _failures == 0:
		print("PASS: all café foundation tests passed.")
		quit(0)
	else:
		push_error("%d café foundation test(s) failed." % _failures)
		quit(1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: %s" % description)
	else:
		push_error("FAIL: %s" % description)
		_failures += 1

func _test_isometric_conversion() -> void:
	var room := Vector2i(12, 8)
	var all_round_trips_valid := true
	for y in range(room.y):
		for x in range(room.x):
			var cell := Vector2i(x, y)
			if GRID.local_to_grid(GRID.grid_to_local(cell, room), room) != cell:
				all_round_trips_valid = false
				break
	_check(all_round_trips_valid, "isometric conversion round-trips every room cell")

func _test_placement_and_overlap() -> void:
	var manager: FurnitureManager = MANAGER_SCRIPT.new()
	manager.create_starter_layout()
	_check(not manager.is_valid_placement("table_round", Vector2i(1, 1)), "rejects occupied kitchen cell")
	_check(not manager.is_valid_placement("table_bistro", Vector2i(11, 7)), "rejects furniture outside room bounds")
	_check(not manager.is_valid_placement("chair_oak", Vector2i(5, 4)), "rejects overlap with a table footprint")
	var placement := manager.place("chair_sage", Vector2i(8, 5))
	_check(bool(placement["ok"]), "places furniture on an available cell")
	manager.experience = 95
	var level_up := manager.place("chair_rose", Vector2i(9, 5))
	_check(bool(level_up["ok"]) and manager.level == 2 and manager.experience == 0, "levels up when experience reaches its threshold")
	var chair := manager.furniture_at(Vector2i(8, 5))
	_check(not chair.is_empty(), "finds placed furniture by grid cell")
	_check(not bool(manager.move(int(chair["uid"]), Vector2i(5, 4))["ok"]), "rejects a move onto another furniture footprint")
	_check(bool(manager.move(int(chair["uid"]), Vector2i(8, 6))["ok"]), "moves selected furniture")
	_check(manager.remove(int(chair["uid"])), "removes selected furniture")
	manager.free()

func _test_save_and_load() -> void:
	var path := "user://cafe_aurora_test_save.json"
	var writer: FurnitureManager = MANAGER_SCRIPT.new()
	writer.create_starter_layout()
	writer.coins = 1234
	writer.experience = 67
	writer.place("chair_rose", Vector2i(8, 6))
	_check(writer.save_to(path), "saves furniture and player state")
	var reader: FurnitureManager = MANAGER_SCRIPT.new()
	_check(reader.load_from(path), "loads saved furniture")
	_check(reader.placements.size() == writer.placements.size(), "restores furniture count")
	_check(reader.coins == writer.coins and reader.experience == writer.experience, "restores currency and experience")
	_check(not reader.furniture_at(Vector2i(8, 6)).is_empty(), "restores saved furniture positions")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	writer.free()
	reader.free()

func _test_main_scene() -> void:
	var scene := MAIN_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	_check(scene.get_child_count() >= 3, "loads main scene and creates game systems")
	scene.queue_free()
	await process_frame
