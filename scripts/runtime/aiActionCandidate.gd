class_name AIActionCandidate
extends RefCounted

enum ActionType {
	WAIT,
	MOVE,
	BASIC_ATTACK
}

enum RepositionIntent {
	NONE,
	APPROACH,
	REPOSITION,
	RETREAT
}

var actor_id: String
var action_type: ActionType
var origin: Vector2i
var path: Array[Vector2i] = []
var movement_cost: int
var target_id: String
var final_facing: FacingSystem.Direction
var score: float = 0.0
var forecast: CombatForecast = null

var exposure_expected_damage: float = 0.0
var exposure_incapacitation_probability: float = 0.0
var exposure_penalty: float = 0.0

var approach_progress: int = 0
var approach_utility: float = 0.0

var reposition_intent: RepositionIntent = RepositionIntent.NONE
var repositioning_evaluated: bool = false
var exposure_damage_reduction: float = 0.0
var exposure_incapacitation_reduction: float = 0.0

var survival_relief: float = 0.0

func _init(
	unit_id: String,
	type: ActionType,
	initial_cell: Vector2i,
	movement_path: Array[Vector2i],
	cost: int,
	direction: FacingSystem.Direction,
	attack_target_id: String = ""
) -> void:
	actor_id = unit_id
	action_type = type
	origin = initial_cell
	path.assign(movement_path)
	movement_cost = cost
	final_facing = direction
	target_id = attack_target_id

func get_destination() -> Vector2i:
	if path.is_empty():
		return origin

	return path[path.size() - 1]

func requires_movement() -> bool:
	return get_destination() != origin
