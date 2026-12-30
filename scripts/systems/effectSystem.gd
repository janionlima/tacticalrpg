class_name EffectSystem
extends RefCounted


#GRUPO A - COORDENAÇÃO DOS EFEITOS
static func resolve_effects(
	context: EffectExecutionContext,
	effects: Array[SkillEffect]
) -> void:
	for effect in effects:
		var execution = resolve_scoped_effect_execution(
			context,
			effect
		)

		context.add_effect_execution_result(execution)

static func resolve_scoped_effect_execution(
	context: EffectExecutionContext,
	effect: SkillEffect
) -> SkillEffectExecutionResult:
	var execution = SkillEffectExecutionResult.new(effect)
	var targets = get_effect_targets(context, effect)
	
	for target in targets:
		var result: SkillEffectResult
		
		if not should_execute_scoped_effect(context, effect, target):
			result = SkillEffectResult.new(SkillEffectResult.ResultType.SKIPPED)
		elif effect is DamageEffect:
			result =  resolve_damage_effect(context, effect, target)
		elif effect is HealEffect:
			result = resolve_heal_effect(context, effect, target)
		elif effect is ReviveEffect:
			result = resolve_revive_effect(context, effect, target)
		elif effect is ApplyStatusEffect:
			result = resolve_apply_status_effect(context,effect, target)
		elif effect is RemoveStatusEffect:
			result = resolve_remove_status_effect(context,effect, target)
		elif effect is RestoreMPEffect:
			result = resolve_restore_mp_effect(context, effect, target)
		else:
			result = SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
			result.message = "Tipo de efeito não suportado"
		
		result.target = target
		result.source_effect = effect
		
		execution.add_target_result(result)
	
	return execution

static func should_execute_scoped_effect(
	context: EffectExecutionContext,
	effect: SkillEffect,
	target: Unit
) -> bool:
	if context == null or effect == null or target == null:
		return false
	
	if not is_effect_scope_valid(effect):
		return false
	
	if effect.execution_condition == SkillEffect.ExecutionCondition.ALWAYS:
		return true
	
	var previous_execution = context.get_previous_effect_execution_result()
	
	if previous_execution == null:
		return false
	
	var has_success: bool = false
	var has_failure: bool = false
	
	var collective_dependency: bool = effect.execution_scope == SkillEffect.ExecutionScope.ONCE_PER_CAST
	
	for result in previous_execution.target_results:
		if not collective_dependency and result.target != target:
			continue
		
		if result.is_successful():
			has_success = true
		
		elif result.result_type in [
			SkillEffectResult.ResultType.MISSED,
			SkillEffectResult.ResultType.NO_EFFECT,
			SkillEffectResult.ResultType.FAILED
		]:
			has_failure = true
	
	match effect.execution_condition:
		SkillEffect.ExecutionCondition.PREVIOUS_EFFECT_SUCCEEDED:
			return has_success
		SkillEffect.ExecutionCondition.PREVIOS_EFFECT_FAILED:
			return has_failure and not has_success
	
	return false

static func is_effect_scope_valid(
	effect: SkillEffect
) -> bool:
	if effect == null:
		return false
	
	match effect.execution_scope:
		SkillEffect.ExecutionScope.SINGLE_TARGET:
			return true
		SkillEffect.ExecutionScope.PER_AFFECTED_UNIT:
			return effect.effect_target == SkillEffect.EffectTarget.SELECTED_TARGET
		SkillEffect.ExecutionScope.ONCE_PER_CAST:
			return effect.effect_target == SkillEffect.EffectTarget.CASTER
	return false

static func get_effect_targets(
	context: EffectExecutionContext,
	effect: SkillEffect
) -> Array[Unit]:
	var targets: Array[Unit] = []
	
	if context == null or effect == null:
		return targets
	
	if not is_effect_scope_valid(effect):
		return targets
	
	match effect.execution_scope:
		SkillEffect.ExecutionScope.SINGLE_TARGET:
			var target = context.get_effect_target(effect)
			
			if target != null:
				targets.append(target)
				
		SkillEffect.ExecutionScope.PER_AFFECTED_UNIT:
			targets.assign(context.affected_units)
			
		SkillEffect.ExecutionScope.ONCE_PER_CAST:
			if context.caster != null:
				targets.append(context.caster)
	
	return targets

static func get_previous_damage_for_effect(
	context: EffectExecutionContext,
	effect: SkillEffect,
	target: Unit
) -> int:
	var previous_execution = (
		context.get_previous_effect_execution_result()
	)
	
	if previous_execution == null:
		return 0
	
	if effect.execution_scope == SkillEffect.ExecutionScope.ONCE_PER_CAST:
		return previous_execution.get_total_damage_applied()
	
	var total: int = 0
	
	for result in previous_execution.target_results:
		if result.target == target:
			total += result.damage_applied
	
	return total

#GRUPO B - CÁLCULO E RESOLUÇÃO DE DANO
static func calculate_damage_effect_power(
	caster: Unit,
	effect: DamageEffect
) -> int:
	var offensive_power: float = effect.base_power
	
	match effect.damage_source:
		DamageEffect.DamageSource.WEAPON:
			offensive_power += caster.get_offensive_attribute_power()
			offensive_power += caster.get_weapon_power()
			offensive_power += caster.get_class_attack_power()
		DamageEffect.DamageSource.INDEPENDENT:
			for attribute in effect.attribute_scalling:
				offensive_power += (
					caster.get_attribute(attribute)
					* effect.attribute_scalling[attribute]
				)
	return maxi(0, floori(offensive_power * effect.damage_multiplier))
					
static func get_damage_effect_type(
	caster: Unit,
	effect: DamageEffect
) -> Weapon.DamageType:
	if effect.damage_source == DamageEffect.DamageSource.WEAPON:
		return caster.get_weapon_damage_type()
	return effect.damage_type

static func calculate_damage_effect(
	caster: Unit,
	target: Unit,
	effect: DamageEffect
) -> int:
	var offensive_power = calculate_damage_effect_power(caster, effect)
	var damage_type = get_damage_effect_type(caster, effect)
	
	var defensive_power: int = 0
	match damage_type:
		Weapon.DamageType.PHYSICAL:
			defensive_power = target.get_attribute(Unit.ATTRIBUTE_DEF)
		Weapon.DamageType.MAGICAL:
			defensive_power = target.get_attribute(Unit.ATTRIBUTE_RES)
	return maxi(0, offensive_power - defensive_power)

static func calculate_damage_effect_hit_chance(
	caster: Unit,
	target: Unit,
	effect: DamageEffect,
	battle_grid: BattleGrid = null
) -> int:
	if not effect.requires_hit_check:
		return 100
		
	var damage_type := get_damage_effect_type(
		caster,
		effect
	)
	
	return CombatGeometry.calculate_hit_chance(
		caster,
		target,
		damage_type,
		battle_grid,
		effect.accuracy_modifier
	)
	
static func roll_damage_effect_hit(
	caster: Unit,
	target: Unit,
	effect: DamageEffect,
	battle_grid: BattleGrid = null
) -> bool:
	if not effect.requires_hit_check:
		return true
		
	var hit_chance := calculate_damage_effect_hit_chance(
		caster,
		target,
		effect,
		battle_grid
	)
	print(
		"[Precisão de efeito] ", caster.unit_name,
		" -> ", target.unit_name,
		": ", hit_chance,"%"
	)
	return randi_range(1, 100) <= hit_chance

static func resolve_damage_effect(
	context: EffectExecutionContext,
	effect: DamageEffect,
	explicit_target: Unit = null
) -> SkillEffectResult:
	var caster = context.caster
	var target = explicit_target
	
	if target == null:
		target = context.get_effect_target(effect)
	
	if target == null:
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.FAILED
		)
		
	if not target.is_active():
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	if not roll_damage_effect_hit(
		caster,
		target,
		effect,
		context.battle_grid
	):
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.MISSED
		)
	
	var damage = calculate_damage_effect(caster, target, effect)
	
	if damage <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var applied_damage = target.take_damage(damage, get_damage_effect_type(caster, effect))
	
	if applied_damage <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var result = SkillEffectResult.new(SkillEffectResult.ResultType.SUCCESS)
	
	result.damage_applied = applied_damage
	result.incapacitated_target = target.is_incapacitated	
	
	return result

#GRUPO C - RECUPERAÇAÕ E RESSURREIÇÃO
static func resolve_heal_effect(
	context: EffectExecutionContext,
	effect: HealEffect,
	explicit_target: Unit = null
) -> SkillEffectResult:
	var target = explicit_target
	
	if target == null:
		target = context.get_effect_target(effect)
	
	if target == null:
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	if not target.is_active():
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	var heal_amount = calculate_heal_effect(context, effect, target)
	var restored_hp = target.heal(heal_amount)	
	
	if restored_hp <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var result = SkillEffectResult.new(SkillEffectResult.ResultType.SUCCESS)
	result.hp_restored = restored_hp
	
	return result

static func resolve_restore_mp_effect(
	context: EffectExecutionContext,
	effect: RestoreMPEffect,
	explicit_target: Unit = null
) -> SkillEffectResult:
	var target = explicit_target

	if target == null:
		target = context.get_effect_target(effect)

	if target == null or not target.is_active():
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.FAILED
		)

	var restored_mp = target.restore_mp(effect.base_power)

	if restored_mp <= 0:
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.NO_EFFECT
		)

	var result = SkillEffectResult.new(
		SkillEffectResult.ResultType.SUCCESS
	)

	result.mp_restored = restored_mp

	return result

static func calculate_heal_effect(
	context: EffectExecutionContext,
	effect: HealEffect,
	explicit_target: Unit = null
) -> int:
	var caster = context.caster
	var target = explicit_target
	
	if target == null:
		target = context.get_effect_target(effect)
	
	if target == null:
		return 0
	
	var heal_power: float = 0.0
	
	match effect.heal_source:
		HealEffect.HealSource.FIXED:
			heal_power = effect.base_power
			for attribute in effect.attribute_scaling:
				heal_power += (
					caster.get_attribute(attribute)
					* effect.attribute_scaling[attribute]
				)
		HealEffect.HealSource.TARGET_MAX_HP:
			heal_power = target.max_hp * effect.percentage
		HealEffect.HealSource.PREVIOUS_DAMAGE:
			var previous_damage = get_previous_damage_for_effect(context, effect, target)
			heal_power = previous_damage * effect.percentage
			
	return maxi(0,  floori(heal_power))

static func resolve_revive_effect(
	context: EffectExecutionContext,
	effect: ReviveEffect,
	explicit_target: Unit = null
) -> SkillEffectResult:
	var target = explicit_target
	
	if target == null:
		target = context.get_effect_target(effect)
	
	if target == null:
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	if not target.is_alive or not target.is_incapacitated:
		return SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
	
	if not is_revival_cell_available(
		target,
		context.battle_units
	):
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var heal_amount = ceili(target.max_hp * effect.hp_percentage)
	var restored_hp = target.revive(heal_amount)
	
	if restored_hp <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var result = SkillEffectResult.new(SkillEffectResult.ResultType.SUCCESS)
	
	result.hp_restored = restored_hp
	result.revived_target = true
	
	return result

#GRUPO D - EFEITOS DE STATUS
static func resolve_apply_status_effect(
	context: EffectExecutionContext,
	effect: ApplyStatusEffect,
	explicit_target: Unit = null
) -> SkillEffectResult:
	
	var target = explicit_target
	
	if target == null:
		target = context.get_effect_target(effect)
	
	if target == null or effect.status == null:
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.FAILED
		)
	
	if effect.status.id.is_empty():
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.FAILED
		)
	
	if not target.is_active():
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.FAILED
		)
	
	if randi_range(1, 100) > effect.application_chance:
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.MISSED
		)
	
	var application_result = StatusSystem.apply_status(
		target,
		effect.status,
		context.caster
	)
	
	var result = SkillEffectResult.new()
	
	result.status_application_result = application_result
	
	match application_result:
		StatusSystem.ApplyResult.APPLIED, \
		StatusSystem.ApplyResult.REFRESHED, \
		StatusSystem.ApplyResult.STACKED, \
		StatusSystem.ApplyResult.EXTENDED:
			result.result_type = (
				SkillEffectResult.ResultType.SUCCESS
			)
			result.applied_status = effect.status
			
		StatusSystem.ApplyResult.NO_CHANGE:
			result.result_type = (
				SkillEffectResult.ResultType.NO_EFFECT
			)
			
		StatusSystem.ApplyResult.INVALID:
			result.result_type = (
				SkillEffectResult.ResultType.FAILED
			)
	
	return result

static func matches_status_removal_filter(
	status: StatusEffect,
	effect: RemoveStatusEffect
) -> bool:
	
	if status == null or effect == null:
		return false
		
	match effect.removal_mode:
		RemoveStatusEffect.RemovalMode.SPECIFIC_STATUS:
			return (
				effect.status != null
				and status.id == effect.status.id
			)
			
		RemoveStatusEffect.RemovalMode.BY_NATURE:
			return status.nature == effect.status_nature
			
		RemoveStatusEffect.RemovalMode.ALL:
			return true
		
	return false

static func resolve_remove_status_effect(
	context: EffectExecutionContext,
	effect: RemoveStatusEffect,
	explicit_target: Unit = null
) -> SkillEffectResult:
	
	var target = explicit_target
	
	if target == null:
		target = context.get_effect_target(effect)
	
	if target == null or not target.is_active():
		return SkillEffectResult.new(
			SkillEffectResult.ResultType.FAILED
		)
	
	if effect.removal_mode == (
		RemoveStatusEffect.RemovalMode.SPECIFIC_STATUS
	):
		if effect.status == null:
			return SkillEffectResult.new(
				SkillEffectResult.ResultType.FAILED
			)
		
	var result = SkillEffectResult.new(
		SkillEffectResult.ResultType.NO_EFFECT
	)
	
	for instance in target.get_active_statuses():
		if not matches_status_removal_filter(
			instance.status,
			effect
		):
			continue
		
		if StatusSystem.remove_status(
			target,
			instance.status.id
		):
			result.removed_statuses.append(
				instance.status
			)
		
	if not result.removed_statuses.is_empty():
		result.result_type = (
			SkillEffectResult.ResultType.SUCCESS
		)
	
	return result

static func can_effect_produce_result(
	context: EffectExecutionContext,
	effect: SkillEffect,
	target: Unit
) -> bool:
	
	if context == null or effect == null or target == null:
		return false
		
	if effect is HealEffect:
		return (
			target.is_active()
			and target.hp < target.max_hp
			and calculate_heal_effect(
				context, effect, target
			) > 0
		)
		
	if effect is RestoreMPEffect:
		return (
			target.is_active()
			and target.mp < target.max_mp
			and effect.base_power > 0
		)
		
	if effect is ReviveEffect:
		return (
			target.is_alive and target.is_incapacitated
			and is_revival_cell_available(target, context.battle_units)
			and target.hp < target.max_hp
			and ceili(
				target.max_hp * effect.hp_percentage
			) > 0
		)
		
	if effect is RemoveStatusEffect:
		if not target.is_active():
			return false
			
		for instance in target.get_active_statuses():
			
			if not matches_status_removal_filter(
				instance.status, effect
			):
				continue
				
			if StatusSystem.can_remove_status(
				target, instance.status.id
			):
				return true
				
		return false
	
	# Efeitos cuja efetividade ainda não sabemos prever.
	return true

static func has_potential_effect(
	context: EffectExecutionContext,
	effects: Array[SkillEffect]
) -> bool:
	
	if context == null:
		return false
	for i in range(effects.size()):
		var effect: SkillEffect = effects[i]
		
		if effect == null:
			continue
			
		if not is_effect_scope_valid(effect):
			continue
			
		if i == 0 and effect.execution_condition != (
			SkillEffect.ExecutionCondition.ALWAYS
		):
			continue
			
		for target in get_effect_targets(context, effect):
			
			if can_effect_produce_result(
				context, effect, target
			):
				return true
				
	return false

static func is_revival_cell_available(
	target: Unit,
	battle_units: Array[Unit]
) -> bool:
	if target == null:
		return false
		
	for unit in battle_units:
		if unit == null or unit == target:
			continue
			
		if not unit.is_active():
			continue
			
		if unit.cell == target.cell:
			return false
			
	return true

static func has_single_target_revive_effect(
	effects: Array[SkillEffect]
) -> bool:
	for effect in effects:
		if effect is ReviveEffect:
			if (
				effect.effect_target == SkillEffect.EffectTarget.SELECTED_TARGET
				and effect.execution_scope == SkillEffect.ExecutionScope.SINGLE_TARGET
			):
				return true
				
	return false
