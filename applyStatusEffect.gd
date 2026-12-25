class_name ApplyStatusEffect
extends SkillEffect

@export_category("Status Application")

@export var status: StatusEffect

@export_range(0, 100) var application_chance: int = 100
