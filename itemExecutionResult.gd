class_name ItemExecutionResult
extends RefCounted

var validation_result: ItemSystem.ItemUseResult

var context: ItemExecutionContext = null

var items_spent: int = 0

var action_consumed: bool = false


func _init(
	initial_validation_result: ItemSystem.ItemUseResult
) -> void:
	validation_result = initial_validation_result


func was_executed() -> bool:
	return (
		validation_result == ItemSystem.ItemUseResult.SUCCESS
		and context != null
		and items_spent > 0
		and action_consumed
	)


func has_successful_effect() -> bool:
	if context == null:
		return false
	return context.has_successful_execution_result()
