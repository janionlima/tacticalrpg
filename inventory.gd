class_name Inventory
extends RefCounted

var _items: Dictionary = {}

func get_quantity(item_id: String) -> int:
	return _items.get(item_id, 0)

func has_item(item_id: String, quantity: int = 1) -> bool:
	if quantity <= 0:
		return false
	return get_quantity(item_id) >= quantity

func get_distinct_item_count() -> int:
	return _items.size()

func get_total_quantity() -> int:
	var total: int = 0
	for quantity in _items.values():
		total += quantity
	return  total

func add_item(item_id: String, quantity: int = 1) -> bool:
	if quantity <= 0:
		return false
	
	if not ItemDatabase.has_item(item_id):
		push_warning("Item inexistente no catálogo: " + item_id)
		return false
	
	_items[item_id] = get_quantity(item_id) + quantity
	return true

func remove_item(item_id: String, quantity: int = 1) -> bool:
	if not has_item(item_id, quantity):
		return false
	
	var remaining_quantity = get_quantity(item_id) - quantity
	
	if remaining_quantity == 0:
		_items.erase(item_id)
	else:
		_items[item_id] = remaining_quantity
	
	return true
