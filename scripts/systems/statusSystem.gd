class_name  StatusSystem
extends RefCounted

enum ApplyResult {
	APPLIED,
	REFRESHED,
	STACKED,
	EXTENDED,
	NO_CHANGE,
	INVALID
}

static func apply_status(
	target: Unit,
	status: StatusEffect,
	source: Unit = null
) -> ApplyResult:
	if target == null or status == null:
		return ApplyResult.INVALID
	
	if status.id.is_empty():
		return ApplyResult.INVALID
	
	if not target.is_active():
		return ApplyResult.INVALID
	
	var instance: StatusEffectInstance = target.get_status_instance(status.id)
	
	if instance == null:
		var new_instance = StatusEffectInstance.new(status, source)
	
		if target.add_status_instance(new_instance):
			return ApplyResult.APPLIED
		
		return ApplyResult.INVALID
	
	var result : ApplyResult = _reapply_status(instance)
	
	if result in [
		ApplyResult.REFRESHED,
		ApplyResult.STACKED,
		ApplyResult.EXTENDED
	]:
		instance.counts_down_this_turn = false
	
	return result

static func _reapply_status(
	instance: StatusEffectInstance
) -> ApplyResult:
	match instance.status.stacking_policy:
		StatusEffect.StackingPolicy.IGNORE:
			return ApplyResult.NO_CHANGE
		StatusEffect.StackingPolicy.REFRESH:
			return _refresh_status(instance)
		StatusEffect.StackingPolicy.STACK:
			return _stack_status(instance)
		StatusEffect.StackingPolicy.EXTEND:
			return _extend_status(instance)
	
	return ApplyResult.INVALID

static func _refresh_status(
	instance: StatusEffectInstance
) -> ApplyResult:
	if not instance.is_timed():
		return ApplyResult.NO_CHANGE
	
	var previous_duration: int = instance.remaining_turns
	
	instance.remaining_turns = instance.status.default_duration
	
	if instance.remaining_turns == previous_duration:
		if not instance.counts_down_this_turn:
			return ApplyResult.NO_CHANGE
	
	return ApplyResult.REFRESHED

static func _stack_status(
	instance: StatusEffectInstance
) -> ApplyResult:
	if instance.stack_count < instance.status.max_stacks:
		instance.stack_count += 1
		
		_refresh_status(instance)
		
		return ApplyResult.STACKED
	
	return _refresh_status(instance)

static func _extend_status(
	instance: StatusEffectInstance
) -> ApplyResult:
	if not instance.is_timed():
		return ApplyResult.NO_CHANGE
	
	instance.remaining_turns += instance.status.default_duration
	
	return ApplyResult.EXTENDED

static func begin_unit_turn(
	unit: Unit
) -> Array[StatusActionResult]:
	var results: Array[StatusActionResult]
	
	if unit == null:
		return results
	
	var instances = unit.get_active_statuses()
	
	#preparação da contagem de duração
	for instance in instances:
		instance.counts_down_this_turn = (
			unit.is_active()
			and instance.is_timed()
			and not instance.is_expired()
		)
	
	#Execução dos efeitos periódicos
	for instance in instances:
		if not unit.is_active():
			break
		
		if instance.is_expired():
			continue
		
		if unit.get_status_instance(instance.status.id) != instance:
			continue
		
		for action in instance.status.turn_start_actions:
			if not unit.is_active():
				break
			
			var result = _execute_status_action(
				unit,
				instance,
				action
			)
			
			if result != null:
				results.append(result)
		
	return results

static func end_unit_turn(
	unit: Unit
) -> Array[StatusExpirationResult]:
	var expirations: Array[StatusExpirationResult] = []
	
	if unit == null:
		return expirations
	
	#primeira etapa: processar a duração
	for instance in unit.get_active_statuses():
		var should_count_down: bool = instance.counts_down_this_turn
		
		instance.counts_down_this_turn = false
		
		if not unit.is_active():
			continue
		
		if not should_count_down:
			continue
		
		if not instance.is_timed():
			continue
		
		instance.remaining_turns = maxi(
			0,
			instance.remaining_turns - 1
		)
		
		if instance.is_expired():
			var expiration = StatusExpirationResult.new()
			
			expiration.instance = instance			
			
			unit.remove_status_instance(instance.status.id)
			
			expirations.append(expiration)
	
	#Segunda etapa: resolver as consequências
	for expiration in expirations:
		if not unit.is_active():
			break
		
		for action in expiration.instance.status.expiration_actions:
			if not unit.is_active():
				break
			
			var result = _execute_status_action(
				unit, expiration.instance, action
			)
			
			if result != null:
				expiration.action_results.append(result)
	
	return expirations

static func _execute_status_action(
	unit: Unit,
	instance: StatusEffectInstance,
	action: StatusEffectAction
) -> StatusActionResult:
	if action == null or not unit.is_active():
		return null
	
	var result = StatusActionResult.new()
	
	result.status_name = instance.status.status_name
	
	var amount : int = action.amount * instance.stack_count
	
	match action.action_type:
		StatusEffectAction.ActionType.HP_DAMAGE:
			result.damage_applied = unit.take_damage(amount)
			result.incapacitated = unit.is_incapacitated
		StatusEffectAction.ActionType.HP_HEAL:
			result.hp_restored = unit.heal(amount)
		StatusEffectAction.ActionType.INCAPACITATE:
			result.damage_applied = unit.take_damage(unit.hp)
			result.incapacitated = unit.is_incapacitated
	
	return result

static func can_remove_status(
	target: Unit,
	status_id: String
) -> bool:

	if target == null or not target.is_active():
		return false

	var instance = target.get_status_instance(status_id)

	if instance == null or instance.is_expired():
		return false

	if not instance.status.removable:
		return false

	return true


static func remove_status(
	target: Unit,
	status_id: String
) -> bool:

	if not can_remove_status(target, status_id):
		return false

	return target.remove_status_instance(status_id)
