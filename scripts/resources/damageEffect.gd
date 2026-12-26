class_name DamageEffect
extends SkillEffect

enum DamageSource {
	WEAPON,
	INDEPENDENT
}

@export_category("Damage")

@export var damage_source: DamageSource = DamageSource.WEAPON

@export var damage_type: Weapon.DamageType = (Weapon.DamageType.PHYSICAL)

@export var base_power: int  = 0

@export var attribute_scalling: Dictionary[String, float] = {}

@export_range(0.0, 10.0, 0.05) var damage_multiplier: float = 1.0

@export_category("Accuracy")

@export var requires_hit_check: bool = true

@export_range(-100, 100) var accuracy_modifier: int = 0
