class_name FurnitureManager
extends Node

signal changed

const SAVE_PATH := "user://restaurant.json"
const ROOM_SIZES := [
	Vector2i(12, 8),
	Vector2i(14, 9),
	Vector2i(16, 10),
	Vector2i(18, 11),
	Vector2i(20, 12)
]

var coins := 1800
var level := 1
var experience := 35
var placements: Array[Dictionary] = []
var _next_uid := 1
var staff_levels := {"waiter": 1, "cook": 1}
var mission := {"served": 0, "target": 3, "reward": 300, "completed": false}
var room_level := 0
var unlocked_recipes: Array[String] = ["coffee_milk", "espresso"]
var reputation := 50.0
var review_count := 0
var reputation_total := 0.0
var day_number := 1
var daily_goal := {"target": 5, "served": 0, "reward": 400, "completed": false}
var best_streak := 0
var streak := 0
var tutorial_step := 0
var tutorial_completed := false
const TUTORIAL_STEPS := [
	{"title": "Bem-vindo ao Café Aurora", "text": "Abra Decorar e coloque um móvel no salão."},
	{"title": "Atenda um cliente", "text": "No modo normal, toque no cliente para fazer o pedido."},
	{"title": "Conheça o cardápio", "text": "Abra Receitas e escolha uma receita disponível."},
	{"title": "Treine a equipe", "text": "Abra Equipe e melhore Lia ou Davi."},
	{"title": "Amplie o salão", "text": "Use Ampliar para desbloquear mais espaço."},
	{"title": "Você está pronta!", "text": "Gerencie clientes, equipe e metas para fazer o café crescer."}
]
var total_served := 0
var unlocked_achievements: Array[String] = []
var achievements: Array[Dictionary] = []
var settings := {"reduced_motion": false, "large_text": false, "auto_save": true}
const ACHIEVEMENTS_PATH := "res://data/achievements.json"
const BACKUP_PATH := "user://restaurant_backup.json"

func room_size() -> Vector2i:
	return ROOM_SIZES[clampi(room_level, 0, ROOM_SIZES.size() - 1)]

func expansion_cost() -> int:
	if room_level >= ROOM_SIZES.size() - 1:
		return 0
	return 600 * (room_level + 1)

func unlock_recipe(menu_id: String) -> Dictionary:
	var item := MenuCatalog.find(menu_id)
	if item.is_empty():
		return {"ok": false, "message": "Receita não encontrada."}
	if str(menu_id) in unlocked_recipes:
		return {"ok": false, "message": "Esta receita já está disponível."}
	if level < int(item.get("unlock_level", 1)):
		return {"ok": false, "message": "Alcance o nível %d para liberar esta receita." % int(item["unlock_level"])}
	var cost := int(item.get("unlock_cost", 0))
	if coins < cost:
		return {"ok": false, "message": "Moedas insuficientes para liberar a receita."}
	coins -= cost
	unlocked_recipes.append(menu_id)
	experience += 10
	while experience >= 100:
		experience -= 100
		level += 1
	changed.emit()
	evaluate_achievements()
	return {"ok": true, "message": "%s foi adicionada ao cardápio." % str(item["name"])}

func expand_restaurant() -> Dictionary:
	if room_level >= ROOM_SIZES.size() - 1:
		return {"ok": false, "message": "O estabelecimento já atingiu a área máxima."}
	var cost := expansion_cost()
	if coins < cost:
		return {"ok": false, "message": "Moedas insuficientes para expandir o salão."}
	coins -= cost
	room_level += 1
	experience += 15
	while experience >= 100:
		experience -= 100
		level += 1
	changed.emit()
	evaluate_achievements()
	return {"ok": true, "message": "Salão ampliado para %dx%d." % [room_size().x, room_size().y]}

func create_starter_layout() -> void:
	placements = [
		_make_placement("service_counter", Vector2i(1, 1)),
		_make_placement("stove", Vector2i(4, 1)),
		_make_placement("table_round", Vector2i(5, 4)),
		_make_placement("chair_oak", Vector2i(4, 4)),
		_make_placement("chair_oak", Vector2i(7, 4)),
		_make_placement("plant_fern", Vector2i(10, 0))
	]
	_next_uid = placements.size() + 1
	changed.emit()

func _make_placement(item_id: String, cell: Vector2i) -> Dictionary:
	var placement := {"uid": _next_uid, "id": item_id, "x": cell.x, "y": cell.y}
	_next_uid += 1
	return placement

func is_valid_placement(item_id: String, cell: Vector2i, ignored_uid: int = -1) -> bool:
	var item := FurnitureCatalog.find(item_id)
	if item.is_empty():
		return false
	var size := Vector2i(int(item.get("width", 1)), int(item.get("height", 1)))
	var room := room_size()
	if cell.x < 0 or cell.y < 0 or cell.x + size.x > room.x or cell.y + size.y > room.y:
		return false
	for placement in placements:
		if int(placement["uid"]) == ignored_uid:
			continue
		var other := FurnitureCatalog.find(str(placement["id"]))
		var other_position := Vector2i(int(placement["x"]), int(placement["y"]))
		var other_size := Vector2i(int(other.get("width", 1)), int(other.get("height", 1)))
		if _rectangles_overlap(cell, size, other_position, other_size):
			return false
	return true

func _rectangles_overlap(a: Vector2i, a_size: Vector2i, b: Vector2i, b_size: Vector2i) -> bool:
	return a.x < b.x + b_size.x and a.x + a_size.x > b.x \
		and a.y < b.y + b_size.y and a.y + a_size.y > b.y

func place(item_id: String, cell: Vector2i) -> Dictionary:
	var item := FurnitureCatalog.find(item_id)
	if item.is_empty():
		return {"ok": false, "message": "Móvel não encontrado."}
	if not is_valid_placement(item_id, cell):
		return {"ok": false, "message": "Esse espaço está ocupado ou fica fora do salão."}
	var price := int(item.get("price", 0))
	if coins < price:
		return {"ok": false, "message": "Moedas insuficientes para esse móvel."}
	coins -= price
	placements.append(_make_placement(item_id, cell))
	experience += 5
	while experience >= 100:
		experience -= 100
		level += 1
	changed.emit()
	return {"ok": true, "message": "%s colocado." % str(item["name"])}

func furniture_at(cell: Vector2i) -> Dictionary:
	for index in range(placements.size() - 1, -1, -1):
		var placement := placements[index]
		var item := FurnitureCatalog.find(str(placement["id"]))
		var position := Vector2i(int(placement["x"]), int(placement["y"]))
		var size := Vector2i(int(item.get("width", 1)), int(item.get("height", 1)))
		if cell.x >= position.x and cell.x < position.x + size.x \
			and cell.y >= position.y and cell.y < position.y + size.y:
			return placement.duplicate()
	return {}

func move(uid: int, cell: Vector2i) -> Dictionary:
	var index := _index_for_uid(uid)
	if index < 0:
		return {"ok": false, "message": "O móvel selecionado não está mais disponível."}
	var item_id := str(placements[index]["id"])
	if not is_valid_placement(item_id, cell, uid):
		return {"ok": false, "message": "Esse espaço está ocupado ou fica fora do salão."}
	placements[index]["x"] = cell.x
	placements[index]["y"] = cell.y
	changed.emit()
	return {"ok": true, "message": "Móvel reposicionado."}

func remove(uid: int) -> bool:
	var index := _index_for_uid(uid)
	if index < 0:
		return false
	placements.remove_at(index)
	changed.emit()
	return true

func staff_upgrade_cost(role: String) -> int:
	var level := clampi(int(staff_levels.get(role, 1)), 1, 5)
	return 250 * level

func upgrade_staff(role: String) -> Dictionary:
	if not staff_levels.has(role):
		return {"ok": false, "message": "Função da equipe inválida."}
	var level := int(staff_levels[role])
	if level >= 5:
		return {"ok": false, "message": "Esta melhoria já está no nível máximo."}
	var cost := staff_upgrade_cost(role)
	if coins < cost:
		return {"ok": false, "message": "Moedas insuficientes para melhorar a equipe."}
	coins -= cost
	staff_levels[role] = level + 1
	changed.emit()
	evaluate_achievements()
	return {"ok": true, "message": "Equipe melhorada para o nível %d." % (level + 1)}

func register_served_customer() -> void:
	total_served += 1
	daily_goal["served"] = mini(int(daily_goal["served"]) + 1, int(daily_goal["target"]))
	if int(daily_goal["served"]) >= int(daily_goal["target"]) and not bool(daily_goal["completed"]):
		daily_goal["completed"] = true
		streak += 1
		best_streak = maxi(best_streak, streak)
		coins += int(daily_goal["reward"]) + mini(streak * 25, 250)
		experience += 25
		while experience >= 100:
			experience -= 100
			level += 1
	evaluate_achievements()
	if bool(mission.get("completed", false)):
		return
	mission["served"] = mini(int(mission["served"]) + 1, int(mission["target"]))
	if int(mission["served"]) >= int(mission["target"]):
		mission["completed"] = true
		coins += int(mission["reward"])
		experience += 20
		while experience >= 100:
			experience -= 100
			level += 1
	changed.emit()

func register_review(rating: int) -> void:
	var clamped_rating := clampi(rating, 1, 5)
	review_count += 1
	reputation_total += float(clamped_rating)
	reputation = clampf(reputation * 0.82 + float(clamped_rating) * 12.0, 0.0, 100.0)
	changed.emit()
	evaluate_achievements()

func average_rating() -> float:
	if review_count <= 0:
		return 5.0
	return reputation_total / float(review_count)

func advance_day() -> Dictionary:
	if not bool(daily_goal["completed"]):
		streak = 0
	day_number += 1
	daily_goal = {
		"target": 5 + mini(day_number / 3, 5),
		"served": 0,
		"reward": 400 + mini(day_number * 30, 300),
		"completed": false
	}
	changed.emit()
	evaluate_achievements()
	return {"ok": true, "message": "Dia %d iniciado." % day_number}

func update_setting(key: String, value: bool) -> void:
	if settings.has(key):
		settings[key] = value
	changed.emit()

func create_backup() -> bool:
	if not save_to(BACKUP_PATH):
		return false
	return true

func restore_backup() -> bool:
	if not FileAccess.file_exists(BACKUP_PATH):
		return false
	var restored := load_from(BACKUP_PATH)
	if restored:
		changed.emit()
	return restored

func reset_progress() -> bool:
	coins = 1800
	level = 1
	experience = 35
	room_level = 0
	staff_levels = {"waiter": 1, "cook": 1}
	unlocked_recipes = ["coffee_milk", "espresso"]
	reputation = 50.0
	review_count = 0
	reputation_total = 0.0
	day_number = 1
	daily_goal = {"target": 5, "served": 0, "reward": 400, "completed": false}
	streak = 0
	best_streak = 0
	total_served = 0
	unlocked_achievements.clear()
	tutorial_step = 0
	tutorial_completed = false
	mission = {"served": 0, "target": 3, "reward": 300, "completed": false}
	create_starter_layout()
	changed.emit()
	return save_to()

func advance_tutorial(expected_step: int = -1) -> bool:
	if tutorial_completed:
		return false
	if expected_step >= 0 and tutorial_step != expected_step:
		return false
	tutorial_step = mini(tutorial_step + 1, TUTORIAL_STEPS.size() - 1)
	if tutorial_step >= TUTORIAL_STEPS.size() - 1:
		tutorial_completed = true
	changed.emit()
	return true

func skip_tutorial() -> void:
	tutorial_completed = true
	tutorial_step = TUTORIAL_STEPS.size() - 1
	changed.emit()

func _load_achievements() -> void:
	if not achievements.is_empty():
		return
	var file := FileAccess.open(ACHIEVEMENTS_PATH, FileAccess.READ)
	if file == null:
		push_error("Não foi possível abrir conquistas.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.get("items") is Array:
		for item in parsed["items"]:
			if item is Dictionary and item.has("id"):
				achievements.append(item)

func achievement_progress(item: Dictionary) -> int:
	match str(item["type"]):
		"total_served":
			return total_served
		"reputation":
			return mini(roundi(reputation), int(item["target"]))
		"room_level":
			return mini(room_level + 1, int(item["target"]))
		"recipe_count":
			return mini(unlocked_recipes.size(), int(item["target"]))
		"best_streak":
			return mini(best_streak, int(item["target"]))
	return 0

func evaluate_achievements() -> Array[String]:
	_load_achievements()
	var unlocked: Array[String] = []
	for item in achievements:
		var achievement_id := str(item["id"])
		if achievement_id in unlocked_achievements:
			continue
		if achievement_progress(item) >= int(item["target"]):
			unlocked_achievements.append(achievement_id)
			coins += int(item.get("coins", 0))
			experience += int(item.get("experience", 0))
			while experience >= 100:
				experience -= 100
				level += 1
			unlocked.append(achievement_id)
	if not unlocked.is_empty():
		changed.emit()
	return unlocked

func _index_for_uid(uid: int) -> int:
	for index in placements.size():
		if int(placements[index]["uid"]) == uid:
			return index
	return -1

func save_to(path: String = SAVE_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Não foi possível salvar o restaurante: %s" % error_string(FileAccess.get_open_error()))
		return false
	var payload := {
		"version": 1,
		"coins": coins,
		"level": level,
		"experience": experience,
		"placements": placements,
		"staff_levels": staff_levels,
		"mission": mission,
		"room_level": room_level,
		"unlocked_recipes": unlocked_recipes,
		"reputation": reputation,
		"review_count": review_count,
		"reputation_total": reputation_total,
		"day_number": day_number,
		"daily_goal": daily_goal,
		"streak": streak,
		"best_streak": best_streak,
		"total_served": total_served,
		"unlocked_achievements": unlocked_achievements,
		"tutorial_step": tutorial_step,
		"tutorial_completed": tutorial_completed,
		"settings": settings
	}
	file.store_string(JSON.stringify(payload))
	return file.get_error() == OK

func load_from(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Não foi possível ler o restaurante salvo: %s" % error_string(FileAccess.get_open_error()))
		return false
	var payload: Variant = JSON.parse_string(file.get_as_text())
	if not payload is Dictionary or int(payload.get("version", -1)) != 1 \
		or not payload.get("placements") is Array:
		push_error("O arquivo salvo do restaurante possui formato inválido.")
		return false
	var loaded: Array[Dictionary] = []
	var candidate_manager := FurnitureManager.new()
	candidate_manager.room_level = clampi(int(payload.get("room_level", 0)), 0, ROOM_SIZES.size() - 1)
	var seen_uids: Dictionary = {}
	for entry in payload["placements"]:
		if not entry is Dictionary or not entry.has("id") or not entry.has("x") or not entry.has("y"):
			push_error("O arquivo salvo contém um móvel inválido.")
			candidate_manager.free()
			return false
		var item_id := str(entry["id"])
		var cell := Vector2i(int(entry["x"]), int(entry["y"]))
		if not candidate_manager.is_valid_placement(item_id, cell):
			push_error("O arquivo salvo contém móveis sobrepostos ou fora do salão.")
			candidate_manager.free()
			return false
		var uid := int(entry.get("uid", loaded.size() + 1))
		if uid <= 0 or seen_uids.has(uid):
			push_error("O arquivo salvo contém um identificador de móvel inválido.")
			candidate_manager.free()
			return false
		seen_uids[uid] = true
		var placement := {"uid": uid, "id": item_id, "x": cell.x, "y": cell.y}
		loaded.append(placement)
		candidate_manager.placements.append(placement)
	candidate_manager.free()
	placements = loaded
	room_level = clampi(int(payload.get("room_level", 0)), 0, ROOM_SIZES.size() - 1)
	reputation = clampf(float(payload.get("reputation", 50.0)), 0.0, 100.0)
	review_count = maxi(0, int(payload.get("review_count", 0)))
	reputation_total = maxf(0.0, float(payload.get("reputation_total", 0.0)))
	day_number = maxi(1, int(payload.get("day_number", 1)))
	streak = maxi(0, int(payload.get("streak", 0)))
	best_streak = maxi(streak, int(payload.get("best_streak", 0)))
	total_served = maxi(0, int(payload.get("total_served", 0)))
	unlocked_achievements.clear()
	if payload.get("unlocked_achievements") is Array:
		for achievement_id in payload["unlocked_achievements"]:
			unlocked_achievements.append(str(achievement_id))
	tutorial_step = clampi(int(payload.get("tutorial_step", 0)), 0, TUTORIAL_STEPS.size() - 1)
	tutorial_completed = bool(payload.get("tutorial_completed", false))
	if payload.get("settings") is Dictionary:
		for key in ["reduced_motion", "large_text", "auto_save"]:
			settings[key] = bool(payload["settings"].get(key, settings[key]))
	if payload.get("daily_goal") is Dictionary:
		var saved_goal: Dictionary = payload["daily_goal"]
		daily_goal = {
			"target": maxi(1, int(saved_goal.get("target", 5))),
			"served": clampi(int(saved_goal.get("served", 0)), 0, maxi(1, int(saved_goal.get("target", 5)))),
			"reward": maxi(0, int(saved_goal.get("reward", 400))),
			"completed": bool(saved_goal.get("completed", false))
		}
	unlocked_recipes.clear()
	if payload.get("unlocked_recipes") is Array:
		for menu_id in payload["unlocked_recipes"]:
			if str(menu_id) not in unlocked_recipes:
				unlocked_recipes.append(str(menu_id))
	if unlocked_recipes.is_empty():
		unlocked_recipes = ["coffee_milk", "espresso"]
	coins = maxi(0, int(payload.get("coins", 0)))
	level = maxi(1, int(payload.get("level", 1)))
	experience = maxi(0, int(payload.get("experience", 0)))
	for role in ["waiter", "cook"]:
		if payload.get("staff_levels") is Dictionary:
			staff_levels[role] = clampi(int(payload["staff_levels"].get(role, 1)), 1, 5)
	if payload.get("mission") is Dictionary:
		var saved_mission: Dictionary = payload["mission"]
		mission = {
			"served": clampi(int(saved_mission.get("served", 0)), 0, int(saved_mission.get("target", 3))),
			"target": maxi(1, int(saved_mission.get("target", 3))),
			"reward": maxi(0, int(saved_mission.get("reward", 300))),
			"completed": bool(saved_mission.get("completed", false))
		}
	_next_uid = 1
	for placement in placements:
		_next_uid = maxi(_next_uid, int(placement["uid"]) + 1)
	evaluate_achievements()
	changed.emit()
	return true
