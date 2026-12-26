class_name Consumable
extends Item

@export_category("Targeting")

@export var target_type: Skill.TargetType = Skill.TargetType.ALLY

@export_range(0, 20) var min_range: int = 0
@export_range(0, 20) var max_range: int = 1

@export var can_target_incapacitated: bool = false
@export var requires_incapacitated_target: bool = false

@export_category("Effects")

@export var effects: Array[SkillEffect] = []
