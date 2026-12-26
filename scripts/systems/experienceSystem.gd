class_name ExperienceSystem
extends RefCounted

const XP_QUADRATIC_COEFFICIENT: int = 2
const XP_LINEAR_COEFFICIENT: int = 10
const BASE_REQUIRED_XP: int = 100

const SUCCESSFUL_ACTION_XP: int = 20
const FAILED_ACTION_XP: int = 15

const SUCCESSFUL_COUNTERATTACK_XP: int = 10
const FAILED_COUNTERATTACK_XP: int = 7

const INCAPACITATION_BONUS_XP: int = 10

static func get_required_experience(global_level: int) -> int:
	if global_level < 1:
		return 0
	
	var level_offset: int = global_level - 1
	return(
		XP_QUADRATIC_COEFFICIENT * level_offset * level_offset
		+ XP_LINEAR_COEFFICIENT * level_offset
		+ BASE_REQUIRED_XP
	)

static func calculate_attack_experience(
	successful: bool,
	incapacitated_target: bool,
	is_counterattack: bool = false
) -> int:
	var reward: int = 0
	if is_counterattack:
		reward = (
			SUCCESSFUL_COUNTERATTACK_XP if successful
			else FAILED_COUNTERATTACK_XP
		)
	else:
		reward = (
			SUCCESSFUL_ACTION_XP if successful
			else FAILED_ACTION_XP
		)
	
	if incapacitated_target:
		reward += INCAPACITATION_BONUS_XP
	
	return reward

static func calculate_skill_experience(
	result: SkillExecutionResult
) -> int:
	if result == null or not result.was_executed():
		return 0
	
	var context = result.context
	
	var has_attempted_effect: bool = false
	var has_successful_effect: bool = false
	var has_incapacitated_enemy: bool = false
	
	for execution in context.effect_execution_results:
		for effect_result in execution.target_results:
			if effect_result.result_type == SkillEffectResult.ResultType.SKIPPED:
				continue
			
			if not is_rewardable_skill_effect(
				context.caster,
				execution.effect,
				effect_result.target,
				effect_result
			):
				continue
			
			has_attempted_effect = true
			
			if effect_result.is_successful():
				has_successful_effect = true
			
			if execution.effect is DamageEffect:
				if effect_result.incapacitated_target:
					has_incapacitated_enemy = true
					
	
	if not has_attempted_effect:
		return 0
	
	var reward: int = FAILED_ACTION_XP
	
	if has_successful_effect:
		reward = SUCCESSFUL_ACTION_XP
	
	if has_incapacitated_enemy:
		reward += INCAPACITATION_BONUS_XP
	
	return reward

static func calculate_item_experience(
	result: ItemExecutionResult
) -> int:
	
	if result == null or not result.was_executed():
		return 0
		
	var context = result.context
	
	for execution in context.effect_execution_results:
		
		for effect_result in execution.target_results:
			
			if not effect_result.is_successful():
				continue
				
			if not is_rewardable_effect(
				context.caster,
				execution.effect,
				effect_result.target,
				effect_result
			):
				continue
				
			return SUCCESSFUL_ACTION_XP
			
	return 0

static func is_rewardable_effect(
	caster: Unit,
	effect: SkillEffect,
	target: Unit,
	effect_result: SkillEffectResult = null
) -> bool:
	if caster == null or effect == null or target == null:
		return false
	
	if effect is DamageEffect:
		return(
			caster.team != target.team
			and caster.team != 2
			and target.team != 2
		)
	
	if (
		effect is HealEffect
		or effect is ReviveEffect
		or effect is RestoreMPEffect
	):
		return caster.is_ally_of(target)
	
	if effect is ApplyStatusEffect:
		if effect.status == null:
			return false
		
		if effect_result != null:
			if effect_result.result_type == SkillEffectResult.ResultType.FAILED:
				return false
		
		return is_rewardable_status_nature(caster, target, effect.status.nature)
		
	if effect is RemoveStatusEffect:
		if effect_result == null:
			return false
		
		return is_rewardable_status_removal(caster, target, effect, effect_result)
	
	return false

static func is_rewardable_skill_effect(
	caster: Unit,
	effect: SkillEffect,
	target: Unit,
	effect_result: SkillEffectResult = null
) -> bool:

	return is_rewardable_effect(
		caster,
		effect,
		target,
		effect_result
	)

static func is_rewardable_status_nature(
	caster: Unit,
	target: Unit,
	nature: StatusEffect.StatusNature,
	removing: bool = false
) -> bool:
	
	if caster == null or target == null:
		return false
		
	if caster.team == 2 or target.team == 2:
		return false
		
	var allied: bool = caster.is_ally_of(target)
	
	match nature:
		StatusEffect.StatusNature.POSITIVE:
			return not allied if removing else allied
			
		StatusEffect.StatusNature.NEGATIVE:
			return allied if removing else not allied
	
	return false

static func is_rewardable_status_removal(
	caster: Unit,
	target: Unit,
	effect: RemoveStatusEffect,
	result: SkillEffectResult
) -> bool:
	
	if result.result_type == (
		SkillEffectResult.ResultType.FAILED
	):
		return false
	
	# Avalia os status efetivamente removidos
	if not result.removed_statuses.is_empty():
		for status in result.removed_statuses:
			if is_rewardable_status_nature(
				caster,
				target,
				status.nature,
				true
			):
				return true
		return false
	# Avalia uma tentativa sem sucesso
	match effect.removal_mode:
		RemoveStatusEffect.RemovalMode.SPECIFIC_STATUS:
			if effect.status == null:
				return false
			
			return is_rewardable_status_nature(
				caster,
				target,
				effect.status.nature,
				true
			)
		RemoveStatusEffect.RemovalMode.BY_NATURE:
			return is_rewardable_status_nature(
				caster,
				target,
				effect.status_nature,
				true
			)
		RemoveStatusEffect.RemovalMode.ALL:
			return (
				is_rewardable_status_nature(
					caster,
					target,
					StatusEffect.StatusNature.NEGATIVE,
					true
				)
				or is_rewardable_status_nature(
					caster,
					target,
					StatusEffect.StatusNature.POSITIVE,
					true
				)
			)
	
	return false
