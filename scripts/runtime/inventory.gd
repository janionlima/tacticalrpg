class_name Inventory
extends RefCounted

var _items: Dictionary = {}

var _max_capacity: int = -1
var _consumables_only: bool = false

func _init(
	max_capacity: int = -1,
	consumables_only: bool = false
) -> void:
	_max_capacity = maxi(-1, max_capacity)
	_consumables_only = consumables_only
	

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

func can_add_item(
	item_id: String,
	quantity: int = 1
) -> bool:
	if quantity <= 0:
		return false

	var item = ItemDatabase.get_item(item_id)

	if item == null:
		return false

	if _consumables_only and not (item is Consumable):
		return false

	if has_capacity_limit():
		if quantity > get_remaining_capacity():
			return false

	return true

func add_item(
	item_id: String,
	quantity: int = 1
) -> bool:
	if not can_add_item(item_id, quantity):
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

func get_capacity() -> int:
	return _max_capacity

func has_capacity_limit() -> bool:
	return _max_capacity >= 0

func get_remaining_capacity() -> int:
	if not has_capacity_limit():
		return -1
	
	return maxi(0, _max_capacity - get_total_quantity())

func transfer_item_to(
	destination: Inventory,
	item_id: String,
	quantity: int = 1
) -> bool:
	if destination == null or destination == self:
		return false
		
	if not has_item(item_id, quantity):
		return false
		
	if not destination.can_add_item(item_id, quantity):
		return false
		
	if not destination.add_item(item_id, quantity):
		return false
		
	if not remove_item(item_id, quantity):
		destination.remove_item(item_id, quantity)
		return false
	
	return true

func get_item_ids() -> Array[String]:
	var result: Array[String] = []
	result.assign(_items.keys())
	return result
