class_name AIExposureForecast
extends RefCounted


var threat_count: int = 0

var expected_damage: float = 0.0

var incapacitation_probability: float = 0.0

var maximum_damage: int = 0

var hit_chances: Dictionary[String, int] = {}

var potential_damages: Dictionary[String, int] = {}

var best_attack_positions: Dictionary[String, Vector2i] = {}
