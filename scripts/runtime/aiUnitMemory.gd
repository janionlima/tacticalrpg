class_name AIUnitMemory
extends RefCounted

enum StrategicIntent {
	ENGAGE,
	SEEK_SAFETY,
	HOLD_POSITION,
	RECOVER
}

var actor_id: String
var last_turn: int = 0
var decisions_recorded: int = 0

var last_action: AIActionCandidate.ActionType = (
	AIActionCandidate.ActionType.WAIT
)

var last_reposition_intent: AIActionCandidate.RepositionIntent = (
	AIActionCandidate.RepositionIntent.NONE
)

var last_target_id: String = ""
var last_origin: Vector2i = Vector2i(-1, -1)
var last_position: Vector2i = Vector2i(-1, -1)

var last_hp_before: int = 0
var last_hp_after: int = 0

var last_had_non_wait_alternative: bool = false
var consecutive_waits: int = 0
var consecutive_waits_with_alternatives: int = 0

var strategic_intent: StrategicIntent = StrategicIntent.ENGAGE
var strategic_intent_since_turn: int = 0
var strategic_intent_last_turn: int = 0
var strategic_intent_turns: int = 0

var has_safety_goal: bool = false
var safety_goal: Vector2i = Vector2i(-1, -1)
var safety_goal_since_turn: int = 0
var safety_goal_last_turn: int = 0

func _init(unit_id: String) -> void:
	actor_id = unit_id

func record_executed_decision(
	turn_number: int,
	candidate: AIActionCandidate,
	actual_position: Vector2i,
	hp_before: int,
	hp_after: int,
	has_non_wait_alternative: bool
) -> bool:
	if candidate == null:
		return false
		
	if candidate.actor_id != actor_id:
		return false
		
	if turn_number <= last_turn:
		return false
		
	if not is_finite(candidate.score):
		return false
		
	# Uma interrupção quebra a sequência de esperas.
	if turn_number != last_turn + 1:
		consecutive_waits = 0
		consecutive_waits_with_alternatives = 0
		
	if candidate.action_type == AIActionCandidate.ActionType.WAIT:
		consecutive_waits += 1
		
		if has_non_wait_alternative:
			consecutive_waits_with_alternatives += 1
		else:
			consecutive_waits_with_alternatives = 0
	else:
		consecutive_waits = 0
		consecutive_waits_with_alternatives = 0
		
	last_turn = turn_number
	decisions_recorded += 1
	
	last_action = candidate.action_type
	last_reposition_intent = candidate.reposition_intent
	last_target_id = candidate.target_id
	last_origin = candidate.origin
	last_position = actual_position
	last_hp_before = hp_before
	last_hp_after = hp_after
	last_had_non_wait_alternative = has_non_wait_alternative
	
	return true

func update_strategic_intent(
	intent: StrategicIntent
) -> bool:
	if last_turn <= strategic_intent_last_turn:
		return false
		
	if (
		strategic_intent_since_turn == 0
		or intent != strategic_intent
		or last_turn != strategic_intent_last_turn + 1
	):
		strategic_intent_since_turn = last_turn
		strategic_intent_turns = 1
	else:
		strategic_intent_turns += 1
		
	strategic_intent = intent
	strategic_intent_last_turn = last_turn
	
	return true

func update_safety_goal(
	keep_goal: bool,
	goal: Vector2i
) -> bool:
	if last_turn <= safety_goal_last_turn:
		return false
		
	if (
		not keep_goal
		or goal == Vector2i(-1, -1)
		or strategic_intent != StrategicIntent.SEEK_SAFETY
		or last_hp_after <= 0
		or last_position == goal
	):
		has_safety_goal = false
		safety_goal = Vector2i(-1, -1)
		safety_goal_since_turn = 0
	else:
		if (
			not has_safety_goal
			or safety_goal != goal
			or safety_goal_last_turn != last_turn - 1
		):
			safety_goal_since_turn = last_turn
			
		has_safety_goal = true
		safety_goal = goal
		
	safety_goal_last_turn = last_turn
	return true
