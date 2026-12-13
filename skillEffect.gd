class_name SkillEffect
extends Resource

enum EffectTarget {
	SELECTED_TARGET,
	CASTER
}

enum ExecutionCondition {
	ALWAYS,
	PREVIOUS_EFFECT_SUCCEEDED,
	PREVIOS_EFFECT_FAILED
}

@export_category("Execution")

@export var effect_target: EffectTarget = (
	EffectTarget.SELECTED_TARGET
)
	
@export var execution_condition: ExecutionCondition = (
	ExecutionCondition.ALWAYS
)
