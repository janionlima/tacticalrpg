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
	if result == null:
		return 0
	
	if not result.was_executed():
		return 0
	
	return calculate_attack_experience(
		result.has_successful_effect(),
		result.context.has_incapacitated_target(),
		false
	)
