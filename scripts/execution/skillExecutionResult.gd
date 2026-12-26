class_name SkillExecutionResult
extends RefCounted

var validation_result: SkillSystem.SkillUseResult

var context: SkillExecutionContext

var mp_spent: int = 0

var action_consumed: bool = false

func _init(
	initial_validation_result: SkillSystem.SkillUseResult
) -> void:
	validation_result = initial_validation_result

func was_executed() -> bool:
	return(
		validation_result == SkillSystem.SkillUseResult.SUCCESS
		and context != null
		and action_consumed
	)

func has_successful_effect() -> bool:
	if context == null:
		return false
	
	return context.has_successful_execution_result()
