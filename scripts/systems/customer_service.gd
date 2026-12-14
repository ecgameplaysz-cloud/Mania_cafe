class_name CustomerService
extends Node

signal changed

const MAX_CUSTOMERS := 5
const SPAWN_INTERVAL_MIN := 9.0
const SPAWN_INTERVAL_MAX := 14.0

var manager: FurnitureManager
var customers: Array[Dictionary] = []
var _next_uid := 1
var _spawn_timer := 0.0
var _next_spawn_in := 8.0
var _names := ["Lina", "Theo", "Mia", "Bento", "Nina", "Caio", "Rafa", "Eva"]
var _profiles: Array[Dictionary] = []

func _ready() -> void:
	randomize()
	_next_spawn_in = randf_range(SPAWN_INTERVAL_MIN, SPAWN_INTERVAL_MAX)
	_load_profiles()

func _load_profiles() -> void:
	if not _profiles.is_empty():
		return
	var file := FileAccess.open("res://data/customer_profiles.json", FileAccess.READ)
	if file == null:
		push_error("Não foi possível carregar os perfis de clientes.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.get("profiles") is Array:
		for profile in parsed["profiles"]:
			if profile is Dictionary and profile.has("id"):
				_profiles.append(profile)

func _process(delta: float) -> void:
	_spawn_timer += delta
	if _spawn_timer >= _next_spawn_in:
		_spawn_timer = 0.0
		_next_spawn_in = randf_range(SPAWN_INTERVAL_MIN, SPAWN_INTERVAL_MAX)
		spawn_customer()

	for index in range(customers.size() - 1, -1, -1):
		var customer := customers[index]
		var state := str(customer["state"])
		if state == "waiting_order" or state == "waiting_food":
			customer["patience"] = maxi(0.0, float(customer["patience"]) - delta * float(customer.get("patience_decay", 1.35)))
			if float(customer["patience"]) <= 0.0:
				customers.remove_at(index)
				if manager != null:
					manager.register_review(1)
				changed.emit()
				continue
		elif state == "preparing":
			customer["prep_remaining"] = maxf(0.0, float(customer["prep_remaining"]) - delta)
			if float(customer["prep_remaining"]) <= 0.0:
				customer["state"] = "waiting_food"
				changed.emit()
		elif state == "eating":
			customer["eat_remaining"] = maxf(0.0, float(customer["eat_remaining"]) - delta)
			if float(customer["eat_remaining"]) <= 0.0:
				_complete_visit(index)
				continue
		customers[index] = customer

func spawn_customer() -> Dictionary:
	if customers.size() >= MAX_CUSTOMERS or manager == null:
		return {}
	var table := _find_available_table()
	if table.is_empty():
		return {}
	for existing in customers:
		if int(existing["table_uid"]) == int(table["uid"]):
			return {}
	var menu_items: Array[Dictionary] = []
	if manager != null:
		menu_items = MenuCatalog.unlocked_for(manager.level, manager.unlocked_recipes)
	else:
		menu_items = MenuCatalog.all()
	if menu_items.is_empty():
		return {}
	var order := menu_items[randi() % menu_items.size()]
	var position := Vector2i(int(table["x"]), int(table["y"]))
	if _profiles.is_empty():
		_load_profiles()
	var profile: Dictionary = _profiles[randi() % _profiles.size()] if not _profiles.is_empty() else {
		"id": "regular", "name": "Cliente Fiel", "patience_decay": 1.1,
		"eat_multiplier": 1.0, "tip_chance": 0.28, "tip_bonus": 10, "shirt": "#587D92"
	}
	var customer := {
		"uid": _next_uid,
		"table_uid": int(table["uid"]),
		"x": position.x,
		"y": position.y,
		"name": _names[(_next_uid - 1) % _names.size()],
		"state": "waiting_order",
		"order_id": str(order["id"]),
		"patience": 100.0,
		"profile_id": str(profile["id"]),
		"profile_name": str(profile["name"]),
		"patience_decay": float(profile.get("patience_decay", 1.35)),
		"eat_multiplier": float(profile.get("eat_multiplier", 1.0)),
		"tip_chance": float(profile.get("tip_chance", 0.2)),
		"tip_bonus": int(profile.get("tip_bonus", 6)),
		"shirt": str(profile.get("shirt", "#587D92")),
		"prep_remaining": 0.0,
		"eat_remaining": 0.0
	}
	_next_uid += 1
	customers.append(customer)
	changed.emit()
	return customer.duplicate()

func _find_available_table() -> Dictionary:
	if manager == null:
		return {}
	for placement in manager.placements:
		if str(placement["id"]).begins_with("table"):
			var occupied := false
			for customer in customers:
				if int(customer["table_uid"]) == int(placement["uid"]) and str(customer["state"]) != "leaving":
					occupied = true
					break
			if not occupied:
				return placement.duplicate()
	return {}

func customer_at(cell: Vector2i) -> Dictionary:
	for index in range(customers.size() - 1, -1, -1):
		var customer := customers[index]
		if int(customer["x"]) == cell.x and int(customer["y"]) == cell.y:
			return customer.duplicate()
	return {}

func take_order(uid: int) -> Dictionary:
	var index := _index_for_uid(uid)
	if index < 0:
		return {"ok": false, "message": "Cliente não encontrado."}
	var customer := customers[index]
	if str(customer["state"]) != "waiting_order":
		return {"ok": false, "message": "Este cliente já fez o pedido."}
	var menu_item := MenuCatalog.find(str(customer["order_id"]))
	if menu_item.is_empty():
		return {"ok": false, "message": "Item do cardápio indisponível."}
	customer["state"] = "preparing"
	customer["prep_remaining"] = float(menu_item.get("prep_seconds", 5.0))
	customer["patience"] = 100.0
	customers[index] = customer
	changed.emit()
	return {"ok": true, "message": "Pedido: %s. Cozinha iniciada." % str(menu_item["name"]), "order_id": str(menu_item["id"])}

func deliver(uid: int) -> Dictionary:
	var index := _index_for_uid(uid)
	if index < 0:
		return {"ok": false, "message": "Cliente não encontrado."}
	var customer := customers[index]
	if str(customer["state"]) != "waiting_food":
		return {"ok": false, "message": "O pedido ainda não está pronto."}
	var menu_item := MenuCatalog.find(str(customer["order_id"]))
	customer["state"] = "eating"
	customer["eat_remaining"] = 6.0 * float(customer.get("eat_multiplier", 1.0))
	customers[index] = customer
	changed.emit()
	return {"ok": true, "message": "%s recebeu %s." % [str(customer["name"]), str(menu_item.get("name", "o pedido"))]}

func _complete_visit(index: int) -> void:
	var customer := customers[index]
	var menu_item := MenuCatalog.find(str(customer["order_id"]))
	var payment := int(menu_item.get("price", 30))
	var tip := 0
	if randf() < float(customer.get("tip_chance", 0.2)):
		tip = int(customer.get("tip_bonus", 6))
	payment += tip
	if manager != null:
		manager.coins += payment
		manager.experience += 8
		manager.register_served_customer()
		var patience := float(customer.get("patience", 100.0))
		var rating := 5
		if patience < 20.0:
			rating = 2
		elif patience < 40.0:
			rating = 3
		elif patience < 65.0:
			rating = 4
		if tip > 0 and rating < 5:
			rating += 1
		manager.register_review(rating)
		while manager.experience >= 100:
			manager.experience -= 100
			manager.level += 1
		manager.changed.emit()
	customer["state"] = "leaving"
	customers.remove_at(index)
	changed.emit()

func advance_at(cell: Vector2i) -> Dictionary:
	var customer := customer_at(cell)
	if customer.is_empty():
		return {"ok": false, "message": ""}
	match str(customer["state"]):
		"waiting_order":
			return take_order(int(customer["uid"]))
		"waiting_food":
			return deliver(int(customer["uid"]))
		"eating":
			return {"ok": false, "message": "%s está saboreando o pedido." % str(customer["name"])}
		_:
			return {"ok": false, "message": ""}

func count_state(state: String) -> int:
	var count := 0
	for customer in customers:
		if str(customer["state"]) == state:
			count += 1
	return count

func clear() -> void:
	customers.clear()
	_next_uid = 1
	changed.emit()

func _index_for_uid(uid: int) -> int:
	for index in customers.size():
		if int(customers[index]["uid"]) == uid:
			return index
	return -1
