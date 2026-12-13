class_name HealEffect
extends SkillEffect

enum HealSource {
	FIXED,
	TARGET_MAX_HP,
	PREVIOUS_DAMAGE
}

@export_category("Healing")

@export var heal_source: HealSource = HealSource.FIXED

@export_range(0, 999) var base_power: int = 0

@export var attribute_scaling: Dictionary[String, float] = {}

@export_range(0.0, 1.0, 0.05) var percentage: float = 0.5
