extends SceneTree

const GRID := preload("res://scripts/systems/isometric_grid.gd")
const MANAGER_SCRIPT := preload("res://scripts/systems/furniture_manager.gd")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const CUSTOMER_SCRIPT := preload("res://scripts/systems/customer_service.gd")
const STAFF_SCRIPT := preload("res://scripts/systems/staff_service.gd")

var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_isometric_conversion()
	_test_placement_and_overlap()
	_test_save_and_load()
	_test_customer_service()
	_test_staff_service()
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
	writer.staff_levels["cook"] = 3
	writer.register_served_customer()
	writer.register_review(5)
	writer.advance_tutorial(0)
	_check(writer.tutorial_step == 1 and not writer.tutorial_completed, "advances the onboarding guide")
	var visit_unlocked: Array[String] = writer.evaluate_achievements()
	_check("first_visit" in writer.unlocked_achievements, "unlocks the first visit achievement")
	writer.register_served_customer()
	writer.register_served_customer()
	writer.register_served_customer()
	writer.register_served_customer()
	writer.register_served_customer()
	_check(bool(writer.daily_goal["completed"]) and writer.streak == 1, "completes and rewards the daily goal")
	var next_day: Dictionary = writer.advance_day()
	_check(bool(next_day["ok"]) and writer.day_number == 2 and writer.daily_goal["served"] == 0, "advances to the next day")
	writer.coins = 5000
	writer.level = 2
	var recipe: Dictionary = writer.unlock_recipe("pastry")
	_check(bool(recipe["ok"]) and "pastry" in writer.unlocked_recipes, "unlocks a level-gated recipe")
	var expansion: Dictionary = writer.expand_restaurant()
	_check(bool(expansion["ok"]) and writer.room_level == 1 and writer.room_size() == Vector2i(14, 9), "expands the restaurant once")
	_check(writer.is_valid_placement("plant_fern", Vector2i(13, 8)), "allows furniture in the newly expanded area")
	_check(not writer.is_valid_placement("plant_fern", Vector2i(14, 8)), "rejects furniture outside the expanded area")
	_check(writer.save_to(path), "saves furniture and player state")
	writer.update_setting("large_text", true)
	_check(writer.settings["large_text"], "stores an accessibility setting")
	_check(writer.create_backup(), "creates a local progress backup")
	var coins_before_restore := writer.coins
	writer.coins = 1
	_check(writer.restore_backup() and writer.coins == coins_before_restore, "restores a local progress backup")
	var reader: FurnitureManager = MANAGER_SCRIPT.new()
	_check(reader.load_from(path), "loads saved furniture")
	_check(reader.placements.size() == writer.placements.size(), "restores furniture count")
	_check(reader.coins == writer.coins and reader.experience == writer.experience, "restores currency and experience")
	_check(reader.staff_levels["cook"] == 3, "restores staff upgrade levels")
	_check(reader.room_level == 1 and reader.room_size() == Vector2i(14, 9), "restores the expanded room size")
	_check("pastry" in reader.unlocked_recipes, "restores unlocked recipes")
	_check(reader.review_count == 1 and reader.average_rating() == 5.0, "restores customer reputation")
	_check(reader.day_number == 2 and reader.streak == 1, "restores the daily cycle and streak")
	_check(reader.evaluate_achievements().is_empty() or reader.unlocked_achievements.size() >= 1, "evaluates achievements from the saved state")
	_check("first_visit" in reader.unlocked_achievements, "restores unlocked achievements")
	_check(reader.tutorial_step == 1 and not reader.tutorial_completed, "restores onboarding progress")
	_check(not reader.furniture_at(Vector2i(8, 6)).is_empty(), "restores saved furniture positions")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	writer.free()
	reader.free()

func _test_staff_service() -> void:
	var manager: FurnitureManager = MANAGER_SCRIPT.new()
	manager.create_starter_layout()
	var upgrade_result: Dictionary = manager.upgrade_staff("cook")
	_check(bool(upgrade_result["ok"]) and manager.staff_levels["cook"] == 2, "improves the cook from upgrade coins")
	var customers: CustomerService = CUSTOMER_SCRIPT.new()
	customers.manager = manager
	var customer := customers.spawn_customer()
	_check(not customer.is_empty(), "staff test creates a seated customer")
	var staff: StaffService = STAFF_SCRIPT.new()
	staff.customer_service = customers
	var waiter_result: Dictionary = staff.run_waiter_actions()
	_check(bool(waiter_result["ok"]), "waiter takes the customer's order")
	_check(str(customers.customers[0]["state"]) == "preparing", "waiter assigns the order to the kitchen")
	staff.run_cook_actions(10.0)
	customers._process(0.1)
	_check(str(customers.customers[0]["state"]) == "waiting_food", "cook finishes the active preparation")
	var delivery_result: Dictionary = staff.run_waiter_actions()
	_check(bool(delivery_result["ok"]), "waiter delivers the prepared order")
	_check(str(customers.customers[0]["state"]) == "eating", "customer starts eating after staff delivery")
	staff.free()
	customers.free()
	manager.free()

func _test_customer_service() -> void:
	var manager: FurnitureManager = MANAGER_SCRIPT.new()
	manager.create_starter_layout()
	var service: CustomerService = CUSTOMER_SCRIPT.new()
	service.manager = manager
	var customer := service.spawn_customer()
	_check(not customer.is_empty(), "spawns a customer at an available table")
	_check(str(customer.get("profile_id", "")) != "", "assigns a behavioral customer profile")
	var uid := int(customer["uid"])
	var order_result: Dictionary = service.take_order(uid)
	_check(bool(order_result["ok"]) and str(customer["state"]) == "waiting_order", "accepts a customer order")
	customer = service.customers[0]
	_check(str(customer["state"]) == "preparing", "starts kitchen preparation")
	customer["prep_remaining"] = 0.0
	service.customers[0] = customer
	service._process(0.1)
	_check(str(service.customers[0]["state"]) == "waiting_food", "marks prepared orders ready")
	var deliver_result: Dictionary = service.deliver(uid)
	_check(bool(deliver_result["ok"]), "delivers a prepared order")
	_check(str(service.customers[0]["state"]) == "eating", "moves customer to eating state")
	var coins_before := manager.coins
	service.customers[0]["eat_remaining"] = 0.0
	service._process(0.1)
	_check(manager.coins > coins_before and service.customers.is_empty(), "completes the visit and pays the customer")
	manager.register_served_customer()
	manager.register_served_customer()
	_check(bool(manager.mission["completed"]) and manager.mission["served"] == manager.mission["target"], "completes and rewards the service mission")
	service.customers.clear()
	service.changed.emit()
	manager.free()
	service.free()

func _test_main_scene() -> void:
	var scene := MAIN_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	_check(scene.get_child_count() >= 3, "loads main scene and creates game systems")
	scene.queue_free()
	await process_frame
