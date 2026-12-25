class_name SkillSystem
extends RefCounted

enum SkillUseResult {
	SUCCESS,
	INVALID_UNIT,
	SKILL_NOT_FOUND,
	SKILL_NOT_ACCESSIBLE,
	INVALID_CATEGORY,
	UNIT_INACTIVE,
	ALREADY_ACTED,
	INSUFFICIENT_MP, 
	WEAPON_REQUIRED,
	INCOMPATIBLE_WEAPON,
	SHIELD_REQUIRED,
	INVALID_TARGET,
	INVALID_TARGET_TYPE,
	TARGET_INACTIVE,
	OUT_OF_RANGE,
	TARGET_NOT_INCAPACITATED,
	INVALID_TARGET_CELL,
	TARGET_CELL_OCCUPIED,
	STATUS_RESTRICTED
}

static func validate_skill_use(
	unit: Unit,
	skill_id: String
) -> SkillUseResult:
	if unit == null:
		return SkillUseResult.INVALID_UNIT
	
	var skill = SkillDatabase.get_skill(skill_id)
	
	if skill == null:
		return SkillUseResult.SKILL_NOT_FOUND
	
	if not unit.has_access_to_skill(skill_id):
		return SkillUseResult.SKILL_NOT_ACCESSIBLE
	
	if skill.category != Skill.SkillCategory.ACTIVE:
		return SkillUseResult.INVALID_CATEGORY
	
	if not unit.is_active():
		return SkillUseResult.UNIT_INACTIVE
	
	match skill.activation_type:
		Skill.ActivationType.MAGIC:
			if unit.has_action_restriction(
				StatusEffect.ActionRestriction.MAGIC
			):
				return SkillUseResult.STATUS_RESTRICTED

		Skill.ActivationType.TECHNIQUE:
			if unit.has_action_restriction(
				StatusEffect.ActionRestriction.TECHNIQUE
			):
				return SkillUseResult.STATUS_RESTRICTED
	
	var uses_weapon: bool = (skill.requires_weapon or not skill.required_weapon_categories.is_empty())
	
	if uses_weapon and unit.has_action_restriction(StatusEffect.ActionRestriction.WEAPON_SKILL):
		return SkillUseResult.STATUS_RESTRICTED
	
	if unit.has_acted:
		return SkillUseResult.ALREADY_ACTED
	
	if unit.mp < skill.mp_cost:
		return SkillUseResult.INSUFFICIENT_MP
	
	var equipment_result = validate_equipment_requirements(unit, skill)
	
	if equipment_result != SkillUseResult.SUCCESS:
		return equipment_result
	
	return SkillUseResult.SUCCESS

static func validate_equipment_requirements(
	unit: Unit,
	skill: Skill
) -> SkillUseResult:
	if skill.requires_weapon:
		if not unit.has_equipped_weapon():
			return SkillUseResult.WEAPON_REQUIRED
	
	if not skill.required_weapon_categories.is_empty():
		if not unit.has_equipped_weapon():
			return SkillUseResult.WEAPON_REQUIRED
		
		if not skill.required_weapon_categories.has(
			unit.equipped_weapon.category):
			return SkillUseResult.INCOMPATIBLE_WEAPON
	
	if skill.requires_shield:
		if not unit.has_equipped_shield():
			return SkillUseResult.SHIELD_REQUIRED
	
	return SkillUseResult.SUCCESS

static func can_use_skill(
	unit: Unit,
	skill_id: String
) -> bool:
	return (
		validate_skill_use(unit, skill_id) == SkillUseResult.SUCCESS
	)

static func get_min_skill_range(
	unit: Unit,
	skill: Skill
) -> int:
	if skill.range_type == Skill.RangeType.WEAPON:
		return unit.get_min_attack_range()
	return skill.min_range

static func get_max_skill_range(
	unit: Unit,
	skill: Skill
) -> int:
	if skill.range_type == Skill.RangeType.WEAPON:
		return unit.get_max_attack_range()
	
	return skill.max_range

static func is_skill_range_valid(
	unit: Unit,
	skill: Skill,
	distance: int
) -> bool:
	return(
		distance >= get_min_skill_range(unit, skill)
		and distance <= get_max_skill_range(unit, skill)
	)

static func is_unit_target_type_valid(
	caster: Unit,
	target: Unit,
	skill: Skill
) -> bool:
	match skill.target_type:
		Skill.TargetType.SELF:
			return caster == target
		Skill.TargetType.ALLY:
			return caster.team == target.team
		Skill.TargetType.ENEMY:
			return ( 
				caster.team != target.team 
				and caster.team != 2
				and target.team != 2
			)
		Skill.TargetType.ANY_UNIT:
			return true
		_:
			return false

static func is_target_cell_occupied(
	cell: Vector2i,
	battle_units: Array[Unit]
) -> bool:
	for unit in battle_units:
		if unit == null:
			continue
		
		if not unit.is_active():
			continue
		
		if unit.cell == cell:
			return true
	
	return false


static func validate_skill_target(
	caster: Unit,
	target: SkillTarget,
	skill: Skill,
	grid_size: Vector2i,
	battle_units: Array[Unit]
) -> SkillUseResult:
	if caster == null or target == null or skill == null:
		return SkillUseResult.INVALID_TARGET_TYPE
	
	match target.kind:
		SkillTarget.TargetKind.UNIT:
			if not target.is_unit_target():
				return SkillUseResult.INVALID_TARGET_TYPE
			
			return validate_unit_target(
				caster,
				target.unit,
				skill
			)
		SkillTarget.TargetKind.CELL:
			return validate_cell_target(
				caster,
				target.cell,
				skill,
				grid_size,
				battle_units
			)
	
	return SkillUseResult.INVALID_TARGET_TYPE

static func validate_cell_target(
	caster: Unit,
	target_cell: Vector2i,
	skill: Skill,
	grid_size: Vector2i,
	battle_units: Array[Unit]
) -> SkillUseResult:
	if caster == null or skill == null:
		return SkillUseResult.INVALID_TARGET_TYPE
	
	if skill.target_type not in [
		Skill.TargetType.EMPTY_CELL,
		Skill.TargetType.ANY_CELL
	]:
		return SkillUseResult.INVALID_TARGET_TYPE
	
	if not GridGeometry.is_cell_inside_grid(target_cell, grid_size):
		return SkillUseResult.INVALID_TARGET_CELL
	
	var distance = GridGeometry.manhattan_distance(
		caster.cell,
		target_cell
	)
	
	if not is_skill_range_valid(caster, skill, distance):
		return SkillUseResult.OUT_OF_RANGE
	
	if skill.target_type == Skill.TargetType.EMPTY_CELL:
		if is_target_cell_occupied(target_cell, battle_units):
			return SkillUseResult.TARGET_CELL_OCCUPIED
	
	return SkillUseResult.SUCCESS

static func validate_unit_target(
	caster: Unit,
	target: Unit,
	skill: Skill
) -> SkillUseResult:
	if caster == null:
		return SkillUseResult.INVALID_UNIT
	
	if target == null:
		return SkillUseResult.INVALID_TARGET
	
	if skill == null:
		return SkillUseResult.SKILL_NOT_FOUND
	
	if not is_unit_target_type_valid(
		caster, target, skill
	):
		return SkillUseResult.INVALID_TARGET_TYPE
	
	if not target.is_alive:
		return SkillUseResult.TARGET_INACTIVE
	
	if skill.requires_incapacitated_target:
		if not target.is_incapacitated:
			return SkillUseResult.TARGET_NOT_INCAPACITATED
	elif target.is_incapacitated:
		if not skill.can_target_incapacitated:
			return SkillUseResult.TARGET_INACTIVE
	elif not target.is_active():
		return SkillUseResult.TARGET_INACTIVE
	
	var distance: int = GridGeometry.manhattan_distance(caster.cell, target.cell)
	
	if not is_skill_range_valid(caster, skill, distance):
		return SkillUseResult.OUT_OF_RANGE
	
	return SkillUseResult.SUCCESS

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
	effect: DamageEffect
) -> int:
	if not effect.requires_hit_check:
		return 100
	
	var hit_chance: int = (
		caster.get_hit_chance(target)
		+ effect.accuracy_modifier
	)
	
	return clampi(hit_chance, 5, 95)
	
static func roll_damage_effect_hit(
	caster: Unit,
	target: Unit,
	effect: DamageEffect
) -> bool:
	if not effect.requires_hit_check:
		return true
	
	var hit_chance = calculate_damage_effect_hit_chance(
		caster,
		target,
		effect
	)
	
	return randi_range(1, 100) <= hit_chance

static func resolve_damage_effect(
	context: SkillExecutionContext,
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
	
	if not roll_damage_effect_hit(caster, target, effect):
		return SkillEffectResult.new(SkillEffectResult.ResultType.MISSED)
	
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

static func resolve_scoped_effect_execution(
	context: SkillExecutionContext,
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
		else:
			result = SkillEffectResult.new(SkillEffectResult.ResultType.FAILED)
			result.message = "Tipo de efeito não suportado"
		
		result.target = target
		result.source_effect = effect
		
		execution.add_target_result(result)
	
	return execution

static func resolve_heal_effect(
	context: SkillExecutionContext,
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

static func calculate_heal_effect(
	context: SkillExecutionContext,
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

static func should_execute_scoped_effect(
	context: SkillExecutionContext,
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

static func resolve_skill_effects(
	context: SkillExecutionContext
) -> void:
	for effect in context.skill.effects:
		var execution = resolve_scoped_effect_execution(
			context,
			effect
		)
		context.add_effect_execution_result(execution)

static func resolve_revive_effect(
	context: SkillExecutionContext,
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
	
	var heal_amount = ceili(target.max_hp * effect.hp_percentage)
	var restored_hp = target.revive(heal_amount)
	
	if restored_hp <= 0:
		return SkillEffectResult.new(SkillEffectResult.ResultType.NO_EFFECT)
	
	var result = SkillEffectResult.new(SkillEffectResult.ResultType.SUCCESS)
	
	result.hp_restored = restored_hp
	result.revived_target = true
	
	return result

static func execute_validated_skill_context(
	context: SkillExecutionContext
) -> SkillExecutionResult:
	var caster = context.caster
	var skill = context.skill
	
	if not caster.spend_mp(skill.mp_cost):
		return SkillExecutionResult.new(SkillUseResult.INSUFFICIENT_MP)
	
	resolve_skill_effects(context)
	caster.has_acted = true
	
	var execution_result = SkillExecutionResult.new(SkillUseResult.SUCCESS)
	execution_result.context = context
	execution_result.mp_spent = skill.mp_cost
	execution_result.action_consumed = true
	
	return execution_result

static func execute_skill(
	caster: Unit,
	skill_id: String,
	target: Unit
) -> SkillExecutionResult:
	var validation = validate_skill_use(caster, skill_id)
	
	if validation != SkillUseResult.SUCCESS:
		return SkillExecutionResult.new(validation)
	
	var skill = SkillDatabase.get_skill(skill_id)
	
	validation = validate_unit_target(caster, target, skill)
	
	if validation != SkillUseResult.SUCCESS:
		return SkillExecutionResult.new(validation)
	
	var context = SkillExecutionContext.new(caster, skill, target)
		
	return execute_validated_skill_context(context)

static func get_area_origin_cell(
	caster_cell: Vector2i,
	selected_cell: Vector2i,
	area: SkillArea
) -> Vector2i:
	match area.origin:
		SkillArea.AreaOrigin.CASTER:
			return caster_cell
		SkillArea.AreaOrigin.SELECTED_TARGET:
			return selected_cell
		SkillArea.AreaOrigin.DIRECTIONAL:
			return caster_cell
	
	return selected_cell

static func generate_area_cells(
	origin_cell: Vector2i,
	area: SkillArea
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	
	match area.shape:
		SkillArea.AreaShape.SINGLE:
			cells.append(origin_cell)
		SkillArea.AreaShape.DIAMOND:
			cells = GridGeometry.get_diamond_cells(
				origin_cell,
				area.radius
			)
		SkillArea.AreaShape.SQUARE:
			cells = GridGeometry.get_square_cells(
				origin_cell,
				area.radius
			)
		SkillArea.AreaShape.CROSS:
			cells = GridGeometry.get_cross_cells(
				origin_cell,
				area.radius
			)
		_:
			push_warning("Geometria de área ainda não implementada")
	
	return cells

static func get_affected_cells(
	caster_cell: Vector2i,
	selected_cell: Vector2i,
	skill: Skill,
	grid_size: Vector2i
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	
	#Compatibilidade com habilidades existentes
	if skill.area == null:
		cells.append(selected_cell)
		return GridGeometry.filter_cells_inside_grid(cells, grid_size)
	
	var area = skill.area
	var origin_cell = get_area_origin_cell(
		caster_cell,
		selected_cell,
		area
	)
	
	cells = generate_area_cells(origin_cell,area)
	
	if not area.include_origin:
		cells.erase(origin_cell)
	
	return GridGeometry.filter_cells_inside_grid(cells, grid_size)

static func can_affect_unit_state(
	target: Unit,
	area: SkillArea
) -> bool:
	if target == null:
		return false
	
	if not target.is_alive:
		return false
	
	if target.is_incapacitated:
		return area.can_affect_incapacitated
	
	return target.is_active()

static func matches_area_target_filter(
	caster: Unit,
	target: Unit,
	area: SkillArea
) -> bool:
	if caster == null or target == null:
		return false
	
	match area.affected_targets:
		SkillArea.AffectedTargets.ENEMIES:
			return (
				caster.team != target.team
				and caster.team != 2 and target.team != 2
			)
		SkillArea.AffectedTargets.ALLIES:
			return caster.is_ally_of(target)
		SkillArea.AffectedTargets.ALL_UNITS:
			return true
		SkillArea.AffectedTargets.CASTER_ONLY:
			return caster == target
	
	return false

static func can_affect_unit(
	caster: Unit,
	target: Unit,
	area: SkillArea
) -> bool:
	if not can_affect_unit_state(target, area):
		return false
	
	return matches_area_target_filter(
		caster,
		target,
		area
	)

static func get_affected_units(
	caster: Unit, 
	area : SkillArea,
	affected_cells: Array[Vector2i],
	battle_units: Array[Unit]
) -> Array[Unit]:
	var affected_units: Array[Unit] = []
	
	if caster == null or area == null:
		return affected_units
	
	for unit in battle_units:
		if unit == null:
			continue
		
		if not affected_cells.has(unit.cell):
			continue
		
		if not can_affect_unit(caster, unit, area):
			continue
		
		if not affected_units.has(unit):
			affected_units.append(unit)
	
	return affected_units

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
	context: SkillExecutionContext,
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
	context: SkillExecutionContext,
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

static func execute_skill_target(
	caster: Unit,
	skill_id: String,
	target: SkillTarget,
	grid_size: Vector2i,
	battle_units: Array[Unit]
) -> SkillExecutionResult:
	var validation = validate_skill_use(caster, skill_id)
	
	if validation != SkillUseResult.SUCCESS:
		return SkillExecutionResult.new(validation)
	
	var skill = SkillDatabase.get_skill(skill_id)
	
	validation = validate_skill_target(
		caster,
		target,
		skill,
		grid_size,
		battle_units
	)
	
	if validation != SkillUseResult.SUCCESS:
		return SkillExecutionResult.new(validation)
	
	var affected_cells = get_affected_cells(
		caster.cell,
		target.get_target_cell(),
		skill,
		grid_size
	)
	
	var affected_units: Array[Unit] = []
	
	if skill.area != null:
		affected_units = get_affected_units(
			caster,
			skill.area,
			affected_cells,
			battle_units
		)
	elif target.is_unit_target():
		affected_units.append(target.unit)
	
	var context = SkillExecutionContext.from_skill_target(
		caster,
		skill,
		target,
		affected_cells,
		affected_units
	)
	
	return execute_validated_skill_context(context)

static func resolve_apply_status_effect(
	context: SkillExecutionContext,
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
	context: SkillExecutionContext,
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
