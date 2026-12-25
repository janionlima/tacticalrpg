class_name SkillEffectResult
extends RefCounted

enum ResultType {
	SUCCESS,
	MISSED,
	NO_EFFECT,
	FAILED,
	SKIPPED
}

var result_type: ResultType

var damage_applied: int = 0
var hp_restored: int = 0
var mp_restored: int = 0

var incapacitated_target: bool = false
var message: String = ""
var revived_target: bool = false

var target: Unit = null
var source_effect: SkillEffect = null

var applied_status: StatusEffect = null
var status_application_result: int = -1

var removed_statuses: Array[StatusEffect] = []

func _init(
	initial_result: ResultType = ResultType.NO_EFFECT
) -> void:
	result_type = initial_result

func is_successful() -> bool:
	return result_type == ResultType.SUCCESS
