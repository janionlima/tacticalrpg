class_name SkillEffectExecutionResult
extends RefCounted

var effect: SkillEffect

var target_results: Array[SkillEffectResult] = []

func _init(
	executed_effect: SkillEffect
) -> void:
	effect = executed_effect

func add_target_result(
	result: SkillEffectResult
) -> void:
	if result == null:
		return
	
	target_results.append(result)

func get_total_damage_applied() -> int:
	var total: int = 0
	
	for result in target_results:
		total += result.damage_applied
	
	return total

func get_total_hp_restored() -> int:
	var total:int = 0
	for result in target_results:
		total += result.hp_restored
	
	return total

func get_total_mp_restored() -> int:
	var total: int = 0
	for result in target_results:
		total += result.mp_restored
	
	return total

func has_successful_result() -> bool:
	for result in target_results:
		if result.is_successful():
			return true
	
	return false

func get_sucessful_result_count() -> int:
	var count: int = 0
	
	for result in target_results:
		if result.is_successful():
			count += 1
	
	return count

func get_incapacitated_units() -> Array[Unit]:
	var incapacitated_units: Array[Unit] = []
	
	for result in target_results:
		if not result.incapacitated_target:
			continue
		
		if result.target == null:
			continue
		
		if not incapacitated_units.has(result.target):
			incapacitated_units.append(result.target)
	
	return incapacitated_units
