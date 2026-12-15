class_name SkillSystem
extends RefCounted

enum SkillUseResult {
	SUCCESS,
	INVALID_UNIT,
	SKILL_NOT_FOUND,
	SKILL_NOT_ACCESSIBLE,
	INVALID_CATEGORY,
	UNIT_INACTIVE,
	ALREADY_ACTED,
	INSUFFICIENT_MP, 
	WEAPON_REQUIRED,
	INCOMPATIBLE_WEAPON,
	SHIELD_REQUIRED,
	INVALID_TARGET,
	INVALID_TARGET_TYPE,
	TARGET_INACTIVE,
	OUT_OF_RANGE,
	TARGET_NOT_INCAPACITATED
}

static func validate_skill_use(
	unit: Unit,
	skill_id: String
) -> SkillUseResult:
	if unit == null:
		return SkillUseResult.INVALID_UNIT
	
	var skill = SkillDatabase.get_skill(skill_id)
	
	if skill == null:
		return SkillUseResult.SKILL_NOT_FOUND
	
	if not unit.has_access_to_skill(skill_id):
		return SkillUseResult.SKILL_NOT_ACCESSIBLE
	
	if skill.category != Skill.SkillCategory.ACTIVE:
		return SkillUseResult.INVALID_CATEGORY
	
	if not unit.is_active():
		return SkillUseResult.UNIT_INACTIVE
	
	if unit.has_acted:
		return SkillUseResult.ALREADY_ACTED
	
	if unit.mp < skill.mp_cost:
		return SkillUseResult.INSUFFICIENT_MP
	
	var equipment_result = validate_equipment_requirements(unit, skill)
	
	if equipment_result != SkillUseResult.SUCCESS:
		return equipment_result
	
	return SkillUseResult.SUCCESS

static func validate_equipment_requirements(
	unit: Unit,
	skill: Skill
) -> SkillUseResult:
	if skill.requires_weapon:
		if not unit.has_equipped_weapon():
			return SkillUseResult.WEAPON_REQUIRED
	
	if not skill.required_weapon_categories.is_empty():
		if not unit.has_equipped_weapon():
			return SkillUseResult.WEAPON_REQUIRED
		
		if not skill.required_weapon_categories.has(
			unit.equipped_weapon.category):
			return SkillUseResult.INCOMPATIBLE_WEAPON
	
	if skill.requires_shield:
		if not unit.has_equipped_shield():
			return SkillUseResult.SHIELD_REQUIRED
	
	return SkillUseResult.SUCCESS

static func can_use_skill(
	unit: Unit,
	skill_id: String
) -> bool:
	return (
		validate_skill_use(unit, skill_id) == SkillUseResult.SUCCESS
	)

static func get_min_skill_range(
	unit: Unit,
	skill: Skill
) -> int:
	if skill.range_type == Skill.RangeType.WEAPON:
		return unit.get_min_attack_range()
	return skill.min_range

static func get_max_skill_range(
	unit: Unit,
	skill: Skill
) -> int:
	if skill.range_type == Skill.RangeType.WEAPON:
		return unit.get_max_attack_range()
	
	return skill.max_range

static func is_skill_range_valid(
	unit: Unit,
	skill: Skill,
	distance: int
) -> bool:
	return(
		distance >= get_min_skill_range(unit, skill)
		and distance <= get_max_skill_range(unit, skill)
	)

static func is_unit_target_type_valid(
	caster: Unit,
	target: Unit,
	skill: Skill
) -> bool:
	match skill.target_type:
		Skill.TargetType.SELF:
			return caster == target
		Skill.TargetType.ALLY:
			return caster.team == target.team
		Skill.TargetType.ENEMY:
			return ( caster.team != target.team and target.team != 2)
		Skill.TargetType.ANY_UNIT:
			return true
		_:
			return false

static func validate_unit_target(
	caster: Unit,
	target: Unit,
	skill: Skill
) -> SkillUseResult:
	if caster == null:
		return SkillUseResult.INVALID_UNIT
	
	if target == null:
		return SkillUseResult.INVALID_TARGET
	
	if skill == null:
		return SkillUseResult.SKILL_NOT_FOUND
	
	if not is_unit_target_type_valid(
		caster, target, skill
	):
		return SkillUseResult.INVALID_TARGET_TYPE
	
	if not target.is_alive:
		return SkillUseResult.TARGET_INACTIVE
	
	if skill.requires_incapacitated_target:
		if not target.is_incapacitated:
			return SkillUseResult.TARGET_NOT_INCAPACITATED
	elif target.is_incapacitated:
		if not skill.can_target_incapacitated:
			return SkillUseResult.TARGET_INACTIVE
	elif not target.is_active():
		return SkillUseResult.TARGET_INACTIVE
	
	var distance: int = (
		absi(caster.cell.x - target.cell.x)
		+ absi(caster.cell.y - target.cell.y)
	)
	
	if not is_skill_range_valid(caster, skill, distance):
		return SkillUseResult.OUT_OF_RANGE
	
	return SkillUseResult.SUCCESS

static func calculate_damage_effect_power(
	caster: Unit,
	effect: DamageEffect
) -> int:
	var offensive_power: float = effect.base_power
	
	match effect.damage_source:
		DamageEffect.DamageSource.WEAPON:
			offensive_power += caster.get_offensive_attribute_power()
			offensive_power += caster.get_weapon_power()
			offensive_power += caster.get_class_attack_power()
		DamageEffect.DamageSource.INDEPENDENT:
			for attribute in effect.attribute_scalling:
				offensive_power += (
					caster.get_attribute(attribute)
					* effect.attribute_scalling[attribute]
				)
	return maxi(0, floori(offensive_power * effect.damage_multiplier))
					
static func get_damage_effect_type(
	caster: Unit,
	effect: DamageEffect
) -> Weapon.DamageType:
	if effect.damage_source == DamageEffect.DamageSource.WEAPON:
		return caster.get_weapon_damage_type()
	return effect.damage_type

static func calculate_damage_effect(
	caster: Unit,
	target: Unit,
	effect: DamageEffect
) -> int:
	var offensive_power = calculate_damage_effect_power(caster, effect)
	var damage_type = get_damage_effect_type(caster, effect)
	
	var defensive_power: int = 0
	match damage_type:
		Weapon.DamageType.PHYSICAL:
			defensive_power = target.get_attribute(Unit.ATTRIBUTE_DEF)
		Weapon.DamageType.MAGICAL:
			defensive_power = target.get_attribute(Unit.ATTRIBUTE_RES)
	return maxi(0, offensive_power - defensive_power)

static func calculate_damage_effect_hit_chance(
	caster: Unit,
	target: Unit,
	effect: DamageEffect
) -> int:
	if not effect.requires_hit_check:
		return 100
	
	var hit_chance: int = (
		caster.get_hit_chance(target)
		+ effect.accuracy_modifier
	)
	
	return clampi(hit_chance, 5, 95)
	
static func roll_damage_effect_hit(
	caster: Unit,
	target: Unit,
	effect: DamageEffect
) -> bool:
	if not effect.requires_hit_check:
		return true
	
	var hit_chance = calculate_damage_effect_hit_chance(
		caster,
		target,
		effect
	)
	
	return randi_range(1, 100) <= hit_chance

static func resolve_damage_effect(
	context: SkillExecutionContext,
	effect: DamageEffect
) -> SkillEffectResult:
	var caster = context.caster
	var target = context.get_effect_target(effect)
	
	if target == null:
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
		
	if not target.is_active():
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	if not roll_damage_effect_hit(caster, target, effect):
		return SkillEffectResult.new(SkillEffectResult.ResultType.MISSED)
	
	var damage = calculate_damage_effect(caster, target, effect)
	
	if damage <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var applied_damage = target.take_damage(damage)
	
	if applied_damage <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var result = SkillEffectResult.new(SkillEffectResult.ResultType.SUCCESS)
	
	result.damage_applied = applied_damage
	result.incapacitated_target = target.is_incapacitated	
	
	return result

static func resolve_heal_effect(
	context: SkillExecutionContext,
	effect: HealEffect
) -> SkillEffectResult:
	var target = context.get_effect_target(effect)
	
	if target == null:
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	if not target.is_active():
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	var heal_amount = calculate_heal_effect(context, effect)
	var previous_hp = target.hp
	
	target.hp = mini(target.max_hp, target.hp + heal_amount)
	
	var restored_hp = target.hp - previous_hp
	
	if restored_hp <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var result = SkillEffectResult.new(SkillEffectResult.ResultType.SUCCESS)
	result.hp_restored = restored_hp
	
	return result

static func calculate_heal_effect(
	context: SkillExecutionContext,
	effect: HealEffect
) -> int:
	var caster = context.caster
	var target = context.get_effect_target(effect)
	
	if target == null:
		return 0
	
	var heal_power: float = 0.0
	
	match effect.heal_source:
		HealEffect.HealSource.FIXED:
			heal_power = effect.base_power
			for attribute in effect.attribute_scaling:
				heal_power += (
					caster.get_attribute(attribute)
					* effect.attribute_scaling[attribute]
				)
		HealEffect.HealSource.TARGET_MAX_HP:
			heal_power = target.max_hp * effect.percentage
		HealEffect.HealSource.PREVIOUS_DAMAGE:
			var previous_result = context.get_previous_effect_result()
			if previous_result != null:
				heal_power = (
					previous_result.damage_applied * effect.percentage
				)
	return maxi(0,  floori(heal_power))

static func should_execute_effect(
	context: SkillExecutionContext,
	effect: SkillEffect
) -> bool:
	if effect.execution_condition == SkillEffect.ExecutionCondition.ALWAYS:
		return true
	
	var previous_result = context.get_previous_effect_result()
	
	if previous_result == null:
		return false
	
	match effect.execution_condition:
		SkillEffect.ExecutionCondition.PREVIOUS_EFFECT_SUCCEEDED:
			return previous_result.is_successful()
		
		SkillEffect.ExecutionCondition.PREVIOS_EFFECT_FAILED:
			return previous_result.result_type in [
				SkillEffectResult.ResultType.MISSED,
				SkillEffectResult.ResultType.NO_EFFECT,
				SkillEffectResult.ResultType.FAILED
			]
	return false

static func resolve_effect(
	context: SkillExecutionContext,
	effect: SkillEffect
) -> SkillEffectResult:
	if effect == null:
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	if not should_execute_effect(context, effect):
		return SkillEffectResult.new(SkillEffectResult.ResultType.SKIPPED)
	
	if effect is DamageEffect:
		return resolve_damage_effect(context,effect)
	elif effect is HealEffect:
		return resolve_heal_effect(context, effect)
	elif effect is ReviveEffect:
		return resolve_revive_effect(context, effect)
	
	var result = SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	result.message = "Tipo de efeito não suportado."
	return result

static func resolve_skill_effects(
	context: SkillExecutionContext
) -> void:
	for effect in context.skill.effects:
		var result = resolve_effect(context, effect)
		context.add_effect_result(result)

static func resolve_revive_effect(
	context: SkillExecutionContext,
	effect: ReviveEffect
) -> SkillEffectResult:
	var target = context.get_effect_target(effect)
	if target == null:
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	if not target.is_alive or not target.is_incapacitated:
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	var heal_amount = ceili(target.max_hp * effect.hp_percentage)
	var restored_hp = target.revive(heal_amount)
	
	if restored_hp <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var result = SkillEffectResult.new(SkillEffectResult.ResultType.SUCCESS)
	
	result.hp_restored = restored_hp
	result.revived_target = true
	
	return result

static func execute_skill(
	caster: Unit,
	skill_id: String,
	target: Unit
) -> SkillExecutionResult:
	var validation = validate_skill_use(caster, skill_id)
	
	if validation != SkillUseResult.SUCCESS:
		return SkillExecutionResult.new(validation)
	
	var skill = SkillDatabase.get_skill(skill_id)
	
	validation = validate_unit_target(caster, target, skill)
	
	if validation != SkillUseResult.SUCCESS:
		return SkillExecutionResult.new(validation)
	
	if not caster.spend_mp(skill.mp_cost):
		return SkillExecutionResult.new(SkillUseResult.INSUFFICIENT_MP)
	
	var context = SkillExecutionContext.new(caster, skill, target)
	
	resolve_skill_effects(context)
	
	caster.has_acted = true
	
	var execution_result = SkillExecutionResult.new(SkillUseResult.SUCCESS)
	
	execution_result.context = context
	execution_result.mp_spent = skill.mp_cost
	execution_result.action_consumed = true
	return execution_result
