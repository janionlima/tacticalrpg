class_name Accessory
extends Item

enum AccessoryCategory {
	COMMON,
	SHIELD,
	QUIVER,
	GRIMORIRE
}

@export var category: AccessoryCategory = AccessoryCategory.COMMON
@export var attribute_bonuses: Dictionary = {}

func get_attribute_bonus(attribute: String) -> int:
	return attribute_bonuses.get(attribute, 0)
