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
				effect_result.target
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

static func is_rewardable_skill_effect(
	caster: Unit,
	effect: SkillEffect,
	target: Unit
) -> bool:
	if caster == null or effect == null or target == null:
		return false
	
	if effect is DamageEffect:
		return(
			caster.team != target.team
			and caster.team != 2
			and target.team != 2
		)
	
	if effect is HealEffect or effect is ReviveEffect:
		return caster.is_ally_of(target)
	
	return false
