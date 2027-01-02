class_name AIBehaviorProfile
extends Resource

@export var display_name: String = "Balanced"

@export_category("Offensive Utility")

@export_range(0.0, 20.0, 0.05)
var damage_weight: float = 1.0

@export_range(0.0, 20.0, 0.05)
var incapacitation_weight: float = 8.0

@export_category("Risk and Movement")

@export_range(0.0, 20.0, 0.05)
var counterattack_risk_weight: float = 1.0

@export_range(0.0, 20.0, 0.05)
var movement_cost_weight: float = 0.25

@export var approach_weight: float = 1.0

@export var exposure_damage_weight: float = 0.40

@export var exposure_incapacitation_weight: float = 4.0

@export_category("Survival")

@export_range(0.0, 1.0, 0.05)
var retreat_hp_threshold: float = 0.50

@export_range(0.0, 1.0, 0.05)
var max_retreat_relief: float = 0.75
