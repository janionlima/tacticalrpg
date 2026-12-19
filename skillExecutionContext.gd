class_name SkillExecutionContext
extends RefCounted

var caster: Unit
var skill: Skill
var selected_target: Unit

var skill_target: SkillTarget = null
var affected_cells: Array[Vector2i] = []
var affected_units: Array[Unit] = []
var effect_execution_results: Array[SkillEffectExecutionResult] = []

func _init(
	skill_caster: Unit,
	executed_skill: Skill,
	target: Unit
) -> void: 
	caster = skill_caster
	skill = executed_skill
	selected_target = target
	
	if target != null:
		skill_target = SkillTarget.from_unit(target)
		affected_cells.append(target.cell)
		affected_units.append(target)

static func from_skill_target(
	skill_caster: Unit,
	executed_skill: Skill,
	target: SkillTarget,
	target_cells: Array[Vector2i],
	target_units: Array[Unit]
) -> SkillExecutionContext:
	var unit_target: Unit = null
	
	if target != null and target.is_unit_target():
		unit_target = target.unit
	
	var context = SkillExecutionContext.new(
		skill_caster,
		executed_skill,
		unit_target
	)
	context.skill_target = target
	context.affected_cells.assign(target_cells)
	context.affected_units.assign(target_units)
	
	return context

func get_selected_cell() -> Vector2i:
	if skill_target == null:
		return Vector2i(-1, -1)
	
	return skill_target.get_target_cell()

func get_affected_unit_count() -> int:
	return affected_units.size()

func has_affected_units() -> bool:
	return not affected_units.is_empty()

func is_unit_affected(unit: Unit) -> bool:
	if unit == null:
		return false
	
	return affected_units.has(unit)

func add_effect_execution_result(
	execution_result: SkillEffectExecutionResult
) -> void:
	if execution_result == null:
		return
	
	effect_execution_results.append(execution_result)

func get_previous_effect_execution_result() -> SkillEffectExecutionResult:
	if effect_execution_results.is_empty():
		return null
	
	return effect_execution_results.back()

func get_total_execution_damage() -> int:
	var total: int = 0
	
	for execution_result in effect_execution_results:
		total += execution_result.get_total_damage_applied()
	return total

func get_total_execution_hp_restored() -> int:
	var total: int = 0
	
	for execution_result in effect_execution_results:
		total += execution_result.get_total_hp_restored()
	
	return total

func get_total_execution_mp_restored() -> int:
	var total: int = 0
	
	for execution_result in effect_execution_results:
		total += execution_result.get_total_mp_restored()
	
	return total

func has_successful_execution_result() -> bool:
	for execution_result in effect_execution_results:
		if execution_result.has_successful_result():
			return true
	
	return false

func get_execution_incapacitated_units() -> Array[Unit]:
	var incapacitated_units : Array[Unit] = []
	for execution_result in effect_execution_results:
		for unit in execution_result.get_incapacitated_units():
			if not incapacitated_units.has(unit):
				incapacitated_units.append(unit)
	return incapacitated_units

func get_effect_target(effect: SkillEffect) -> Unit:
	match  effect.effect_target:
		SkillEffect.EffectTarget.CASTER:
			return caster
		SkillEffect.EffectTarget.SELECTED_TARGET:
			return selected_target
		_:
			return null
