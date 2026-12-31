class_name CombatForecast
extends RefCounted

# Ataque inicial
var attack_position: FacingSystem.AttackPosition
var hit_chance: int = 0
var potential_damage: int = 0
var expected_damage: float = 0.0
var incapacitation_probability: float = 0.0

# Contra-ataque
var counterattack_possible: bool = false
var counterattack_probability: float = 0.0
var counterattack_hit_chance: int = 0
var counterattack_damage: int = 0
var expected_counterattack_damage: float = 0.0
