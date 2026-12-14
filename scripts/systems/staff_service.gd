class_name StaffService
extends Node

signal changed

var customer_service: CustomerService
var manager: FurnitureManager
var staff: Array[Dictionary] = [
	{"uid": 1, "role": "waiter", "name": "Lia", "level": 1, "cell_x": 2, "cell_y": 3, "target_x": 2, "target_y": 3, "busy": false},
	{"uid": 2, "role": "cook", "name": "Davi", "level": 1, "cell_x": 4, "cell_y": 1, "target_x": 4, "target_y": 1, "busy": false}
]
var waiter_action_timer := 0.0
var cook_action_timer := 0.0

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	waiter_action_timer += delta
	cook_action_timer += delta
	sync_levels()
	var waiter_member := staff_member("waiter")
	var waiter_interval: float = 1.5 / (1.0 + 0.18 * (int(waiter_member.get("level", 1)) - 1))
	if waiter_action_timer >= waiter_interval:
		waiter_action_timer = 0.0
		run_waiter_actions()
	if cook_action_timer >= 0.5:
		cook_action_timer = 0.0
		run_cook_actions(delta)

func run_waiter_actions() -> Dictionary:
	if customer_service == null:
		return {"ok": false, "message": "Serviço indisponível."}
	for customer in customer_service.customers:
		if str(customer["state"]) == "waiting_order":
			var result: Dictionary = customer_service.take_order(int(customer["uid"]))
			if bool(result["ok"]):
				set_staff_target(1, int(customer["x"]), int(customer["y"]), true)
				changed.emit()
				return result
	for customer in customer_service.customers:
		if str(customer["state"]) == "waiting_food":
			var result: Dictionary = customer_service.deliver(int(customer["uid"]))
			if bool(result["ok"]):
				set_staff_target(1, int(customer["x"]), int(customer["y"]), true)
				changed.emit()
				return result
	set_staff_target(1, 2, 3, false)
	return {"ok": false, "message": ""}

func run_cook_actions(delta: float) -> void:
	if customer_service == null:
		return
	for customer_index in customer_service.customers.size():
		var customer := customer_service.customers[customer_index]
		if str(customer["state"]) != "preparing":
			continue
		var cook_level := int(staff_member("cook").get("level", 1))
		customer["prep_remaining"] = maxf(0.0, float(customer["prep_remaining"]) - delta * (0.8 + 0.18 * (cook_level - 1)))
		customer_service.customers[customer_index] = customer
		set_staff_target(2, int(customer["x"]), int(customer["y"]), true)
		customer_service.changed.emit()
		changed.emit()
		return
	set_staff_target(2, 4, 1, false)

func set_staff_target(uid: int, cell_x: int, cell_y: int, busy: bool) -> void:
	for index in staff.size():
		if int(staff[index]["uid"]) == uid:
			staff[index]["target_x"] = cell_x
			staff[index]["target_y"] = cell_y
			staff[index]["busy"] = busy
			return

func staff_member(role: String) -> Dictionary:
	for member in staff:
		if str(member["role"]) == role:
			return member.duplicate()
	return {}

func sync_levels() -> void:
	if manager == null:
		return
	for index in staff.size():
		var role := str(staff[index]["role"])
		staff[index]["level"] = clampi(int(manager.staff_levels.get(role, 1)), 1, 5)

func upgrade(role: String) -> Dictionary:
	if manager == null:
		return {"ok": false, "message": "Gerenciador indisponível."}
	var result: Dictionary = manager.upgrade_staff(role)
	if bool(result["ok"]):
		sync_levels()
		changed.emit()
	return result
