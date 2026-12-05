extends Node

const ITEMS_DIRECTORY = "res://data/items/"

var items: Dictionary = {}

func _ready() -> void:
	load_items()

func load_items_from_directory(directory_path: String) -> void:
	var entries = ResourceLoader.list_directory(directory_path)
	entries.sort()
	
	for entry in entries:
		var full_path = directory_path.path_join(entry)
		
		if entry.ends_with("/"):
			load_items_from_directory(full_path)
			continue
		
		if not entry.ends_with(".tres"):
			continue
		
		var resource = ResourceLoader.load(full_path)
		
		if resource is Item:
			register_item(resource)
		else:
			push_warning("Recurso não reconhecido como Item: " + full_path)

func register_item(item: Item) -> bool:
	if item == null:
		push_error("Não é possível registrar um item nulo.")
		return false
		
	if item.id.strip_edges().is_empty():
		push_error("O item precisa possui um ID.")
		return false
	
	if items.has(item.id):
		push_error("ID de item duplicado: " + item.id)
		return false
	
	items[item.id] = item
	return true

func has_item(item_id: String) -> bool:
	return items.has(item_id)
	

func get_item(item_id: String) -> Item:
	return items.get(item_id, null)

func get_item_count() -> int:
	return items.size()

func load_items() -> void:
	items.clear()
	load_items_from_directory(ITEMS_DIRECTORY)
	print("ItemDatabase: ", get_item_count(), " itens carregados.")
