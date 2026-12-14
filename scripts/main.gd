extends Node2D

const VIEW_SCENE := preload("res://scenes/restaurant/restaurant_view.tscn")
const HUD_SCENE := preload("res://scenes/ui/game_hud.tscn")
const MANAGER_SCRIPT := preload("res://scripts/systems/furniture_manager.gd")
const CUSTOMER_SCRIPT := preload("res://scripts/systems/customer_service.gd")
const STAFF_SCRIPT := preload("res://scripts/systems/staff_service.gd")

var manager: FurnitureManager
var restaurant_view: Node2D
var hud: CanvasLayer
var build_mode := false
var chosen_item_id := ""
var selected_uid := -1
var moving_uid := -1
var customer_service: CustomerService
var staff_service: StaffService

func _ready() -> void:
	manager = MANAGER_SCRIPT.new()
	add_child(manager)
	if not manager.load_from():
		manager.create_starter_layout()
		if FileAccess.file_exists(manager.SAVE_PATH):
			push_error("O save existente não pôde ser carregado; usando o layout inicial.")
	restaurant_view = VIEW_SCENE.instantiate()
	restaurant_view.manager = manager
	add_child(restaurant_view)
	customer_service = CUSTOMER_SCRIPT.new()
	customer_service.manager = manager
	add_child(customer_service)
	restaurant_view.service = customer_service
	staff_service = STAFF_SCRIPT.new()
	staff_service.customer_service = customer_service
	staff_service.manager = manager
	add_child(staff_service)
	restaurant_view.staff = staff_service
	var camera := Camera2D.new()
	camera.position = Vector2(0, 20)
	camera.zoom = Vector2(0.93, 0.93)
	add_child(camera)
	camera.make_current()
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	manager.changed.connect(_on_manager_changed)
	hud.build_toggled.connect(_toggle_build_mode)
	hud.normal_mode_requested.connect(_leave_build_mode)
	hud.item_chosen.connect(_choose_item)
	hud.remove_requested.connect(_remove_selected)
	hud.service_requested.connect(_show_service_status)
	hud.staff_upgrade_requested.connect(_upgrade_staff)
	hud.expansion_requested.connect(_expand_restaurant)
	hud.recipe_unlock_requested.connect(_unlock_recipe)
	hud.advance_day_requested.connect(_advance_day)
	hud.tutorial_skipped.connect(_skip_tutorial)
	hud.backup_requested.connect(_create_backup)
	hud.restore_requested.connect(_restore_backup)
	hud.reset_requested.connect(_reset_progress)
	hud.setting_changed.connect(_change_setting)
	customer_service.changed.connect(_on_service_changed)
	staff_service.changed.connect(_on_staff_changed)
	hud.shop_toggled.connect(func() -> void:
		if not build_mode:
			_toggle_build_mode()
	)
	_on_manager_changed()
	hud.show_message("Um cantinho acolhedor para começar o seu café.")

func _unhandled_input(event: InputEvent) -> void:
	var pressed := false
	var screen_position := Vector2.ZERO
	if event is InputEventScreenTouch:
		pressed = event.pressed
		screen_position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		screen_position = event.position
	if not pressed:
		return
	if not build_mode:
		var normal_cell: Vector2i = restaurant_view.screen_to_cell(screen_position)
		if normal_cell.x >= 0:
			_handle_service_tap(normal_cell)
		return
	var cell: Vector2i = restaurant_view.screen_to_cell(screen_position)
	if cell.x < 0:
		return
	_handle_build_tap(cell)

func _handle_service_tap(cell: Vector2i) -> void:
	var result: Dictionary = customer_service.advance_at(cell)
	if str(result.get("message", "")) != "":
		hud.show_message(str(result["message"]))
	if bool(result["ok"]):
		manager.advance_tutorial(1)
		_save_game()

func _handle_build_tap(cell: Vector2i) -> void:
	if moving_uid > 0:
		var move_result: Dictionary = manager.move(moving_uid, cell)
		hud.show_message(str(move_result["message"]))
		if bool(move_result["ok"]):
			moving_uid = -1
			selected_uid = -1
			restaurant_view.selected_uid = -1
			hud.set_selected(false)
			_save_game()
		return
	var existing := manager.furniture_at(cell)
	if not existing.is_empty():
		selected_uid = int(existing["uid"])
		moving_uid = selected_uid
		restaurant_view.selected_uid = selected_uid
		restaurant_view.refresh()
		hud.set_selected(true)
		hud.show_message("Toque em outro espaço para mover ou remova o móvel.")
		return
	if chosen_item_id.is_empty():
		hud.show_message("Escolha um móvel na loja primeiro.")
		return
	var result: Dictionary = manager.place(chosen_item_id, cell)
	hud.show_message(str(result["message"]))
	if bool(result["ok"]):
		manager.advance_tutorial(0)
		_save_game()

func _toggle_build_mode() -> void:
	build_mode = not build_mode
	chosen_item_id = ""
	moving_uid = -1
	selected_uid = -1
	restaurant_view.selected_uid = -1
	restaurant_view.edit_mode = build_mode
	restaurant_view.refresh()
	hud.set_build_mode(build_mode)
	hud.set_selected(false)
	hud.show_message("Toque em um móvel da loja e depois escolha um espaço." if build_mode else "Modo normal.")

func _leave_build_mode() -> void:
	build_mode = false
	chosen_item_id = ""
	moving_uid = -1
	selected_uid = -1
	restaurant_view.selected_uid = -1
	restaurant_view.edit_mode = false
	restaurant_view.refresh()
	hud.set_build_mode(false)
	hud.set_selected(false)
	hud.show_message("Modo normal.")

func _choose_item(item_id: String) -> void:
	if not build_mode:
		_toggle_build_mode()
	chosen_item_id = item_id
	moving_uid = -1
	selected_uid = -1
	restaurant_view.selected_uid = -1
	restaurant_view.refresh()
	var item := FurnitureCatalog.find(item_id)
	if not item.is_empty():
		hud.show_message("%s selecionado. Toque no salão para posicionar." % str(item["name"]))

func _remove_selected() -> void:
	if selected_uid > 0 and manager.remove(selected_uid):
		_save_game()
		hud.show_message("Móvel removido.")
	selected_uid = -1
	moving_uid = -1
	restaurant_view.selected_uid = -1
	restaurant_view.refresh()
	hud.set_selected(false)

func _on_manager_changed() -> void:
	manager.evaluate_achievements()
	if is_instance_valid(restaurant_view):
		restaurant_view.refresh()
	if is_instance_valid(hud):
		hud.update_player(manager.coins, manager.level, manager.experience)
		hud.update_reputation(manager.reputation, manager.average_rating())
		hud.update_day(
			manager.day_number,
			int(manager.daily_goal["served"]),
			int(manager.daily_goal["target"]),
			manager.streak,
			bool(manager.daily_goal["completed"])
		)
		hud.update_achievements(manager.achievements, manager.unlocked_achievements, manager)
		hud.update_tutorial(manager.tutorial_step, manager.tutorial_completed, manager.TUTORIAL_STEPS)
		_update_service_hud()

func _on_service_changed() -> void:
	if is_instance_valid(restaurant_view):
		restaurant_view.refresh()
	_update_service_hud()

func _on_staff_changed() -> void:
	if is_instance_valid(restaurant_view):
		restaurant_view.refresh()

func _update_service_hud() -> void:
	if is_instance_valid(hud):
		hud.update_service(
			customer_service.count_state("waiting_order"),
			customer_service.count_state("waiting_food"),
			customer_service.customers.size(),
			manager.mission["served"],
			manager.mission["target"],
			bool(manager.mission["completed"])
		)

func _show_service_status() -> void:
	var waiting := customer_service.count_state("waiting_order")
	var preparing := customer_service.count_state("preparing")
	var ready := customer_service.count_state("waiting_food")
	hud.show_message("Clientes: %d  |  Pedidos: %d  |  Preparando: %d  |  Prontos: %d" % [
		customer_service.customers.size(), waiting, preparing, ready
	])

func _upgrade_staff(role: String) -> void:
	var result: Dictionary = staff_service.upgrade(role)
	hud.show_message(str(result["message"]))
	if bool(result["ok"]):
		manager.advance_tutorial(3)
		_save_game()

func _expand_restaurant() -> void:
	var result: Dictionary = manager.expand_restaurant()
	hud.show_message(str(result["message"]))
	if bool(result["ok"]):
		restaurant_view.refresh()
		manager.advance_tutorial(4)
		_save_game()

func _unlock_recipe(menu_id: String) -> void:
	var result: Dictionary = manager.unlock_recipe(menu_id)
	hud.show_message(str(result["message"]))
	if bool(result["ok"]):
		manager.advance_tutorial(2)
		_save_game()

func _skip_tutorial() -> void:
	manager.skip_tutorial()
	_save_game()

func _create_backup() -> void:
	hud.show_message("Backup criado." if manager.create_backup() else "Não foi possível criar o backup.")

func _restore_backup() -> void:
	hud.show_message("Backup restaurado." if manager.restore_backup() else "Nenhum backup encontrado.")
	if is_instance_valid(restaurant_view):
		restaurant_view.refresh()

func _reset_progress() -> void:
	hud.show_message("Progresso reiniciado." if manager.reset_progress() else "Não foi possível reiniciar.")
	if is_instance_valid(restaurant_view):
		restaurant_view.refresh()

func _change_setting(key: String, value: bool) -> void:
	manager.update_setting(key, value)
	_save_game()

func _advance_day() -> void:
	var result: Dictionary = manager.advance_day()
	hud.show_message(str(result["message"]))
	if bool(result["ok"]):
		_save_game()

func _save_game() -> void:
	if not manager.save_to():
		push_error("Falha ao persistir o progresso local.")
