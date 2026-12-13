class_name SkillExecutionContext
extends RefCounted

var caster: Unit
var skill: Skill
var selected_target: Unit

var effect_results: Array[SkillEffectResult] = []

func _init(
	skill_caster: Unit,
	used_skill: Skill,
	target: Unit
) -> void: 
	caster = skill_caster
	skill = used_skill
	selected_target = target

func add_effect_result(result: SkillEffectResult) -> void:
	if result == null:
		return
	
	effect_results.append(result)

func get_previous_effect_result() -> SkillEffectResult:
	if effect_results.is_empty():
		return null
	return effect_results.back()

func get_total_damage_applied() -> int:
	var total: int = 0
	
	for result in effect_results:
		total += result.damage_applied
	return total

func get_total_hp_restored() -> int:
	var total: int = 0
	
	for result in effect_results:
		total += result.hp_restored
	
	return total

func has_successful_effect() -> bool:
	for result in effect_results:
		if result.is_successful():
			return true
	return false

func has_incapacitated_target() -> bool:
	for result in effect_results:
		if result.incapacitated_target:
			return true
	return false

func get_effect_target(effect: SkillEffect) -> Unit:
	match  effect.effect_target:
		SkillEffect.EffectTarget.CASTER:
			return caster
		SkillEffect.EffectTarget.SELECTED_TARGET:
			return selected_target
		_:
			return null
