class_name StatusEffectInstance
extends RefCounted

var status: StatusEffect

var remaining_turns: int = 0

var stack_count: int = 1

var source_id: String = ""

var _source_ref: WeakRef = null

var counts_down_this_turn: bool = false

func _init(
	status_definition: StatusEffect,
	source_unit: Unit = null
) -> void:
	status = status_definition
	
	if status == null:
		push_error("Definição de status inválida!")
		return
	
	if is_timed():
		remaining_turns = status.default_duration
	
	if source_unit != null:
		source_id = source_unit.id
		_source_ref = weakref(source_unit)
	
func is_timed() -> bool:
	if status == null:
		return false
	
	return status.duration_mode == StatusEffect.DurationMode.TIMED

func is_expired() -> bool:
	if status == null:
		return true
	
	return is_timed() and remaining_turns <= 0

func get_source() -> Unit:
	if _source_ref == null:
		return null
	
	return _source_ref.get_ref() as Unit
