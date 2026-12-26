class_name RemoveStatusEffect
extends SkillEffect

enum RemovalMode {
	SPECIFIC_STATUS,
	BY_NATURE,
	ALL
}

@export_category("Status Removal")

@export var removal_mode: RemovalMode = RemovalMode.BY_NATURE

@export var status: StatusEffect = null

@export var status_nature: StatusEffect.StatusNature = (
	StatusEffect.StatusNature.NEGATIVE
)
