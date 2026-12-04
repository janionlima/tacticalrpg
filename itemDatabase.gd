extends Node

var items: Dictionary = {}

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
