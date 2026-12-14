class_name MenuCatalog
extends RefCounted

const CATALOG_PATH := "res://data/menu_catalog.json"
static var _items: Array[Dictionary] = []
static var _loaded := false

static func all() -> Array[Dictionary]:
	if _loaded:
		return _items
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		push_error("Não foi possível abrir o cardápio: %s" % CATALOG_PATH)
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not parsed.get("items") is Array:
		push_error("O cardápio possui formato inválido.")
		return []
	for entry in parsed["items"]:
		if entry is Dictionary and entry.has("id") and entry.has("name"):
			_items.append(entry)
	_loaded = true
	return _items

static func find(menu_id: String) -> Dictionary:
	for item in all():
		if item["id"] == menu_id:
			return item
	return {}

static func unlocked_for(level: int, unlocked_ids: Array[String]) -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for item in all():
		var unlock_level := int(item.get("unlock_level", 1))
		if unlock_level <= level or str(item["id"]) in unlocked_ids:
			available.append(item)
	return available
