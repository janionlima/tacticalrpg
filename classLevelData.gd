class_name ClassLevelData
extends Resource

@export_range(1, 100) var level: int = 1
@export var attribute_bonuses: Dictionary[String, int] = {}

@export_category("Skills")

@export var unlocked_skill_ids: Array[String] = []

@export var learned_skill_ids: Array[String] = []

func get_attribute_bonus(attribute: String) -> int:
	return attribute_bonuses.get(attribute,  0)

func get_total_attribute_points() -> int:
	var total: int = 0
	
	for bonus in attribute_bonuses.values():
		total += bonus
	
	return total
