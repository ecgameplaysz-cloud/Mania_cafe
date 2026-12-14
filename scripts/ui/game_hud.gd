extends CanvasLayer

signal shop_toggled
signal build_toggled
signal normal_mode_requested
signal item_chosen(item_id: String)
signal remove_requested
signal info_requested
signal service_requested
signal staff_upgrade_requested(role: String)
signal expansion_requested
signal recipe_unlock_requested(menu_id: String)
signal advance_day_requested
signal achievements_requested
signal tutorial_skipped
signal settings_requested
signal backup_requested
signal restore_requested
signal reset_requested
signal setting_changed(key: String, value: bool)

var _shop_open := false
var _coins_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _message_label: Label
var _remove_button: Button
var _shop_panel: PanelContainer
var _shop_list: VBoxContainer
var _shop_button: Button
var _build_button: Button
var _info_dialog: AcceptDialog
var _service_label: Label
var _staff_panel: PanelContainer
var _recipe_panel: PanelContainer
var _reputation_label: Label
var _day_label: Label
var _achievements_panel: PanelContainer
var _achievement_list: VBoxContainer
var _settings_panel: PanelContainer
var _tutorial_panel: PanelContainer
var _tutorial_title: Label
var _tutorial_text: Label

func _ready() -> void:
	_build_interface()
	update_player(1800, 1, 35)
	set_build_mode(false)

func _build_interface() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var header := _panel(root, 0.025, 0.025, 0.57, 0.19)
	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 4)
	header.add_child(header_box)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 20)
	header_box.add_child(title_row)
	var brand := Label.new()
	brand.text = "CAFÉ  AURORA"
	brand.add_theme_font_size_override("font_size", 23)
	brand.add_theme_color_override("font_color", Color("#F5DFC0"))
	title_row.add_child(brand)
	_coins_label = Label.new()
	_coins_label.add_theme_font_size_override("font_size", 20)
	_coins_label.add_theme_color_override("font_color", Color("#F2C878"))
	title_row.add_child(_coins_label)
	_level_label = Label.new()
	_level_label.add_theme_font_size_override("font_size", 18)
	_level_label.add_theme_color_override("font_color", Color("#E8E2D6"))
	title_row.add_child(_level_label)
	_reputation_label = Label.new()
	_reputation_label.add_theme_font_size_override("font_size", 16)
	_reputation_label.add_theme_color_override("font_color", Color("#E7C873"))
	title_row.add_child(_reputation_label)
	_day_label = Label.new()
	_day_label.add_theme_font_size_override("font_size", 16)
	_day_label.add_theme_color_override("font_color", Color("#C9D6CD"))
	title_row.add_child(_day_label)
	_service_label = Label.new()
	_service_label.add_theme_font_size_override("font_size", 16)
	_service_label.add_theme_color_override("font_color", Color("#BFD1C5"))
	title_row.add_child(_service_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(320, 13)
	_xp_bar.max_value = 100
	_xp_bar.show_percentage = false
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color("#D9A85F")
	xp_fill.corner_radius_top_left = 7
	xp_fill.corner_radius_top_right = 7
	xp_fill.corner_radius_bottom_left = 7
	xp_fill.corner_radius_bottom_right = 7
	_xp_bar.add_theme_stylebox_override("fill", xp_fill)
	_xp_bar.add_theme_stylebox_override("background", _flat_style(Color("#43514F"), 7))
	header_box.add_child(_xp_bar)

	var info_button := _button(root, "i", 0.925, 0.035, 0.975, 0.125)
	info_button.tooltip_text = "Informações do jogo"
	info_button.pressed.connect(info_requested.emit)

	var toolbar := _panel(root, 0.19, 0.835, 0.81, 0.975)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	toolbar.add_child(buttons)
	_shop_button = _toolbar_button(buttons, "Loja")
	_shop_button.pressed.connect(_toggle_shop)
	_build_button = _toolbar_button(buttons, "Decorar")
	_build_button.pressed.connect(func() -> void: build_toggled.emit())
	var back_button := _toolbar_button(buttons, "Voltar")
	back_button.pressed.connect(normal_mode_requested.emit)
	var service_button := _toolbar_button(buttons, "Atender")
	service_button.pressed.connect(service_requested.emit)
	var staff_button := _toolbar_button(buttons, "Equipe")
	staff_button.pressed.connect(_toggle_staff_panel)
	var toolbar_recipe_button := _toolbar_button(buttons, "Receitas")
	toolbar_recipe_button.pressed.connect(_toggle_recipe_panel)
	var expansion_button := _toolbar_button(buttons, "Ampliar")
	expansion_button.pressed.connect(expansion_requested.emit)
	var day_button := _toolbar_button(buttons, "Próximo dia")
	day_button.pressed.connect(advance_day_requested.emit)
	var achievements_button := _toolbar_button(buttons, "Conquistas")
	achievements_button.pressed.connect(_toggle_achievements)
	var settings_button := _toolbar_button(buttons, "Ajustes")
	settings_button.pressed.connect(_toggle_settings)
	_remove_button = _toolbar_button(buttons, "Remover")
	_remove_button.pressed.connect(remove_requested.emit)
	_remove_button.hide()

	_message_label = Label.new()
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_message_label.position = Vector2(-210, -98)
	_message_label.size = Vector2(420, 42)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_label.add_theme_font_size_override("font_size", 17)
	_message_label.add_theme_color_override("font_color", Color("#FFF4DF"))
	_message_label.add_theme_color_override("font_shadow_color", Color(0.12, 0.12, 0.12, 0.8))
	_message_label.add_theme_constant_override("shadow_offset_x", 1)
	_message_label.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(_message_label)

	_shop_panel = _panel(root, 0.705, 0.20, 0.975, 0.80)
	_shop_panel.hide()
	_tutorial_panel = _panel(root, 0.025, 0.22, 0.19, 0.56)
	_tutorial_panel.hide()
	var tutorial_box := VBoxContainer.new()
	tutorial_box.add_theme_constant_override("separation", 7)
	_tutorial_panel.add_child(tutorial_box)
	_tutorial_title = Label.new()
	_tutorial_title.add_theme_font_size_override("font_size", 16)
	_tutorial_title.add_theme_color_override("font_color", Color("#F5DFC0"))
	tutorial_box.add_child(_tutorial_title)
	_tutorial_text = Label.new()
	_tutorial_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_text.add_theme_font_size_override("font_size", 14)
	tutorial_box.add_child(_tutorial_text)
	var skip_button := Button.new()
	skip_button.text = "Pular guia"
	skip_button.custom_minimum_size = Vector2(0, 38)
	skip_button.pressed.connect(tutorial_skipped.emit)
	skip_button.add_theme_stylebox_override("normal", _flat_style(Color("#596D62"), 9))
	tutorial_box.add_child(skip_button)
	_staff_panel = _panel(root, 0.405, 0.22, 0.685, 0.69)
	_staff_panel.hide()
	var staff_box := VBoxContainer.new()
	staff_box.add_theme_constant_override("separation", 8)
	_staff_panel.add_child(staff_box)
	var staff_title := Label.new()
	staff_title.text = "TREINAR EQUIPE"
	staff_title.add_theme_font_size_override("font_size", 17)
	staff_title.add_theme_color_override("font_color", Color("#F5DFC0"))
	staff_box.add_child(staff_title)
	var waiter_button := Button.new()
	waiter_button.text = "Lia · Garçonete  ·  Melhorar"
	waiter_button.custom_minimum_size = Vector2(0, 48)
	waiter_button.pressed.connect(func() -> void: staff_upgrade_requested.emit("waiter"))
	waiter_button.add_theme_stylebox_override("normal", _flat_style(Color("#596D62"), 9))
	staff_box.add_child(waiter_button)
	var cook_button := Button.new()
	cook_button.text = "Davi · Cozinheiro  ·  Melhorar"
	cook_button.custom_minimum_size = Vector2(0, 48)
	cook_button.pressed.connect(func() -> void: staff_upgrade_requested.emit("cook"))
	cook_button.add_theme_stylebox_override("normal", _flat_style(Color("#596D62"), 9))
	staff_box.add_child(cook_button)
	_recipe_panel = _panel(root, 0.20, 0.22, 0.395, 0.69)
	_recipe_panel.hide()
	var recipe_box := VBoxContainer.new()
	recipe_box.add_theme_constant_override("separation", 8)
	_recipe_panel.add_child(recipe_box)
	var recipe_title := Label.new()
	recipe_title.text = "CARDÁPIO"
	recipe_title.add_theme_font_size_override("font_size", 17)
	recipe_title.add_theme_color_override("font_color", Color("#F5DFC0"))
	recipe_box.add_child(recipe_title)
	var recipe_scroll := ScrollContainer.new()
	recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recipe_box.add_child(recipe_scroll)
	var recipe_list := VBoxContainer.new()
	recipe_list.add_theme_constant_override("separation", 6)
	recipe_scroll.add_child(recipe_list)
	for item in MenuCatalog.all():
		var recipe_button := Button.new()
		recipe_button.text = "%s  ·  %d" % [str(item["name"]), int(item.get("unlock_cost", 0))]
		recipe_button.custom_minimum_size = Vector2(0, 44)
		recipe_button.pressed.connect(func() -> void: recipe_unlock_requested.emit(str(item["id"])))
		recipe_button.add_theme_stylebox_override("normal", _flat_style(Color("#596D62"), 9))
		recipe_list.add_child(recipe_button)
	_achievements_panel = _panel(root, 0.685, 0.22, 0.975, 0.69)
	_achievements_panel.hide()
	var achievement_box := VBoxContainer.new()
	achievement_box.add_theme_constant_override("separation", 8)
	_achievements_panel.add_child(achievement_box)
	var achievement_title := Label.new()
	achievement_title.text = "CONQUISTAS"
	achievement_title.add_theme_font_size_override("font_size", 17)
	achievement_title.add_theme_color_override("font_color", Color("#F5DFC0"))
	achievement_box.add_child(achievement_title)
	var achievement_scroll := ScrollContainer.new()
	achievement_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	achievement_box.add_child(achievement_scroll)
	_achievement_list = VBoxContainer.new()
	_achievement_list.add_theme_constant_override("separation", 6)
	achievement_scroll.add_child(_achievement_list)
	_settings_panel = _panel(root, 0.405, 0.22, 0.685, 0.69)
	_settings_panel.hide()
	var settings_box := VBoxContainer.new()
	settings_box.add_theme_constant_override("separation", 8)
	_settings_panel.add_child(settings_box)
	var settings_title := Label.new()
	settings_title.text = "AJUSTES"
	settings_title.add_theme_font_size_override("font_size", 17)
	settings_title.add_theme_color_override("font_color", Color("#F5DFC0"))
	settings_box.add_child(settings_title)
	_add_setting_toggle(settings_box, "Movimento reduzido", "reduced_motion")
	_add_setting_toggle(settings_box, "Texto maior", "large_text")
	_add_setting_toggle(settings_box, "Salvamento automático", "auto_save")
	var backup_button := Button.new()
	backup_button.text = "Criar backup local"
	backup_button.custom_minimum_size = Vector2(0, 44)
	backup_button.pressed.connect(backup_requested.emit)
	settings_box.add_child(backup_button)
	var restore_button := Button.new()
	restore_button.text = "Restaurar backup"
	restore_button.custom_minimum_size = Vector2(0, 44)
	restore_button.pressed.connect(restore_requested.emit)
	settings_box.add_child(restore_button)
	var reset_button := Button.new()
	reset_button.text = "Reiniciar progresso"
	reset_button.custom_minimum_size = Vector2(0, 44)
	reset_button.pressed.connect(reset_requested.emit)
	settings_box.add_child(reset_button)
	var shop_box := VBoxContainer.new()
	shop_box.add_theme_constant_override("separation", 8)
	_shop_panel.add_child(shop_box)
	var shop_title := Label.new()
	shop_title.text = "MÓVEIS & DETALHES"
	shop_title.add_theme_font_size_override("font_size", 17)
	shop_title.add_theme_color_override("font_color", Color("#F5DFC0"))
	shop_box.add_child(shop_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_box.add_child(scroll)
	_shop_list = VBoxContainer.new()
	_shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_shop_list)
	_rebuild_catalog()

	_info_dialog = AcceptDialog.new()
	_info_dialog.title = "Sobre o Café Aurora"
	_info_dialog.dialog_text = "Uma cafeteria original para criar, decorar e expandir. Seu progresso fica salvo localmente neste dispositivo."
	_info_dialog.ok_button_text = "Entendi"
	root.add_child(_info_dialog)
	info_requested.connect(_info_dialog.popup_centered)

func _panel(parent: Control, left: float, top: float, right: float, bottom: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = left
	panel.anchor_top = top
	panel.anchor_right = right
	panel.anchor_bottom = bottom
	panel.add_theme_stylebox_override("panel", _flat_style(Color(0.12, 0.16, 0.17, 0.94), 16))
	panel.add_theme_constant_override("margin_left", 16)
	panel.add_theme_constant_override("margin_right", 16)
	panel.add_theme_constant_override("margin_top", 11)
	panel.add_theme_constant_override("margin_bottom", 11)
	parent.add_child(panel)
	return panel

func _button(parent: Control, text: String, left: float, top: float, right: float, bottom: float) -> Button:
	var button := Button.new()
	button.text = text
	button.anchor_left = left
	button.anchor_top = top
	button.anchor_right = right
	button.anchor_bottom = bottom
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_stylebox_override("normal", _flat_style(Color("#52645D"), 12))
	button.add_theme_stylebox_override("hover", _flat_style(Color("#687C6D"), 12))
	button.add_theme_stylebox_override("pressed", _flat_style(Color("#344841"), 12))
	parent.add_child(button)
	return button

func _toolbar_button(parent: Control, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(122, 54)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", _flat_style(Color("#596D62"), 12))
	button.add_theme_stylebox_override("hover", _flat_style(Color("#71846E"), 12))
	button.add_theme_stylebox_override("pressed", _flat_style(Color("#3F524A"), 12))
	parent.add_child(button)
	return button

func _flat_style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_color = Color(0.89, 0.79, 0.63, 0.35)
	style.set_border_width_all(1)
	return style

func _toggle_shop() -> void:
	_shop_open = not _shop_open
	_shop_panel.visible = _shop_open
	shop_toggled.emit()

func _toggle_staff_panel() -> void:
	_staff_panel.visible = not _staff_panel.visible

func _toggle_recipe_panel() -> void:
	_recipe_panel.visible = not _recipe_panel.visible

func _toggle_achievements() -> void:
	if not is_instance_valid(_achievements_panel):
		return
	_achievements_panel.visible = not _achievements_panel.visible

func _toggle_settings() -> void:
	_settings_panel.visible = not _settings_panel.visible

func _add_setting_toggle(parent: Control, text: String, key: String) -> void:
	var toggle := CheckButton.new()
	toggle.text = text
	toggle.button_pressed = false
	toggle.toggled.connect(func(value: bool) -> void: setting_changed.emit(key, value))
	parent.add_child(toggle)

func _rebuild_catalog() -> void:
	for child in _shop_list.get_children():
		child.queue_free()
	var current_category := ""
	for item in FurnitureCatalog.all():
		var category := str(item["category"])
		if category != current_category:
			current_category = category
			var heading := Label.new()
			heading.text = category.to_upper()
			heading.add_theme_color_override("font_color", Color("#DAB987"))
			_shop_list.add_child(heading)
		var button := Button.new()
		button.text = "%s   ·   %d" % [str(item["name"]), int(item["price"])]
		button.custom_minimum_size = Vector2(0, 42)
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_stylebox_override("normal", _flat_style(Color("#3A4B46"), 9))
		button.add_theme_stylebox_override("hover", _flat_style(Color("#596B5F"), 9))
		button.pressed.connect(func() -> void: item_chosen.emit(str(item["id"])))
		_shop_list.add_child(button)

func update_player(coins: int, level: int, experience: int) -> void:
	if not is_instance_valid(_coins_label):
		return
	_coins_label.text = "◈ %d" % coins
	_level_label.text = "NÍVEL %d" % level
	_xp_bar.value = experience % 100

func update_service(waiting: int, ready: int, total: int, mission_served: int = 0, mission_target: int = 3, mission_completed: bool = false) -> void:
	if is_instance_valid(_service_label):
		var mission_text := "MISSÃO %d/%d" % [mission_served, mission_target]
		if mission_completed:
			mission_text = "MISSÃO CONCLUÍDA"
		_service_label.text = "CLIENTES %d  ·  PEDIDOS %d  ·  PRONTOS %d  ·  %s" % [total, waiting, ready, mission_text]

func update_reputation(reputation: float, average_rating: float) -> void:
	if is_instance_valid(_reputation_label):
		_reputation_label.text = "★ %.1f  ·  %d%%" % [average_rating, roundi(reputation)]

func update_day(day_number: int, served: int, target: int, streak: int, completed: bool) -> void:
	if is_instance_valid(_day_label):
		var status := "META %d/%d" % [served, target]
		if completed:
			status = "META COMPLETA"
		_day_label.text = "DIA %d  ·  %s  ·  SEQUÊNCIA %d" % [day_number, status, streak]

func update_achievements(items: Array, unlocked: Array[String], manager: FurnitureManager) -> void:
	if not is_instance_valid(_achievement_list):
		return
	for child in _achievement_list.get_children():
		child.queue_free()
	for item in items:
		var achievement_id := str(item["id"])
		var is_unlocked := achievement_id in unlocked
		var progress := manager.achievement_progress(item)
		var label := Label.new()
		var status := "✓" if is_unlocked else "%d/%d" % [progress, int(item["target"])]
		label.text = "%s  %s\n%s" % [status, str(item["name"]), str(item["description"])]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", Color("#E7C873") if is_unlocked else Color("#C9D6CD"))
		_achievement_list.add_child(label)

func update_tutorial(step: int, completed: bool, steps: Array) -> void:
	if not is_instance_valid(_tutorial_panel):
		return
	_tutorial_panel.visible = not completed
	if completed:
		return
	if step < 0 or step >= steps.size():
		return
	_tutorial_title.text = str(steps[step]["title"])
	_tutorial_text.text = str(steps[step]["text"])

func set_build_mode(active: bool) -> void:
	_build_button.text = "Construindo" if active else "Decorar"
	if not active:
		_shop_open = false
		_shop_panel.hide()

func set_selected(has_selection: bool) -> void:
	_remove_button.visible = has_selection

func show_message(message: String) -> void:
	_message_label.text = message
	_message_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(2.4)
	tween.tween_property(_message_label, "modulate:a", 0.0, 0.45)
