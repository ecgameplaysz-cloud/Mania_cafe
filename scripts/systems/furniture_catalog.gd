class_name FurnitureCatalog
extends RefCounted

const CATALOG_PATH := "res://data/furniture_catalog.json"
static var _items: Array[Dictionary] = []
static var _loaded := false

static func all() -> Array[Dictionary]:
	if _loaded:
		return _items
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		push_error("Não foi possível abrir o catálogo de móveis: %s" % CATALOG_PATH)
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not parsed.get("items") is Array:
		push_error("O catálogo de móveis possui formato inválido.")
		return []
	var items: Array[Dictionary] = []
	for item in parsed["items"]:
		if item is Dictionary and item.has("id") and item.has("name"):
			items.append(item)
		else:
			push_error("Entrada inválida no catálogo de móveis.")
			return []
	_items = items
	_loaded = true
	return _items

static func find(item_id: String) -> Dictionary:
	for item in all():
		if item["id"] == item_id:
			return item
	return {}
