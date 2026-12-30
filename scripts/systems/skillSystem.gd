class_name SkillSystem
extends EffectSystem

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
	STATUS_RESTRICTED,
	LINE_OF_SIGHT_BLOCKED,
	TRAJECTORY_BLOCKED,
	INVALID_TRAJECTORY,
	ELEVATION_BLOCKED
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
	
	var uses_weapon: bool = uses_equipped_weapon(skill)
	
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
	if uses_equipped_weapon(skill):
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
	return matches_unit_target_type(
		caster,
		target,
		skill.target_type
	)


static func matches_unit_target_type(
	caster: Unit,
	target: Unit,
	target_type: Skill.TargetType
) -> bool:
	if caster == null or target == null:
		return false

	match target_type:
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
	battle_grid: BattleGrid,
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
				skill,
				battle_grid,
				battle_units
			)
		SkillTarget.TargetKind.CELL:
			return validate_cell_target(
				caster,
				target.cell,
				skill,
				battle_grid,
				battle_units
			)
	
	return SkillUseResult.INVALID_TARGET_TYPE

static func validate_cell_target(
	caster: Unit,
	target_cell: Vector2i,
	skill: Skill,
	battle_grid: BattleGrid,
	battle_units: Array[Unit]
) -> SkillUseResult:
	if caster == null or skill == null:
		return SkillUseResult.INVALID_TARGET_TYPE
	
	if skill.target_type not in [
		Skill.TargetType.EMPTY_CELL,
		Skill.TargetType.ANY_CELL
	]:
		return SkillUseResult.INVALID_TARGET_TYPE
	
	var geometry_validation = validate_skill_geometry(
		caster,
		skill,
		caster.cell,
		target_cell,
		battle_grid
	)
	
	if geometry_validation != SkillUseResult.SUCCESS:
		return geometry_validation
	
	if skill.target_type == Skill.TargetType.EMPTY_CELL:
		if is_target_cell_occupied(target_cell, battle_units):
			return SkillUseResult.TARGET_CELL_OCCUPIED
	
	return SkillUseResult.SUCCESS

static func validate_unit_target(
	caster: Unit,
	target: Unit,
	skill: Skill,
	battle_grid: BattleGrid,
	battle_units: Array[Unit] = []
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
	
	var geometry_validation := validate_skill_geometry(
		caster,
		skill,
		caster.cell,
		target.cell,
		battle_grid
	)
	
	if geometry_validation != SkillUseResult.SUCCESS:
		return geometry_validation
	
	if (
		target.is_incapacitated
		and EffectSystem.has_single_target_revive_effect(skill.effects)
	):
		if not EffectSystem.is_revival_cell_available(target, battle_units):
			return SkillUseResult.TARGET_CELL_OCCUPIED
	
	return SkillUseResult.SUCCESS

static func resolve_skill_effects(
	context: SkillExecutionContext
) -> void:
	EffectSystem.resolve_effects(
		context,
		context.skill.effects
	)

static func resolve_effects(
	context: EffectExecutionContext,
	effects: Array[SkillEffect]
) -> void:
	EffectSystem.resolve_effects(context, effects)

static func execute_validated_skill_context(
	context: SkillExecutionContext
) -> SkillExecutionResult:
	var caster = context.caster
	var skill = context.skill
	
	if not caster.spend_mp(skill.mp_cost):
		return SkillExecutionResult.new(SkillUseResult.INSUFFICIENT_MP)
	
	update_caster_facing(context)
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
	target: Unit,
	battle_grid: BattleGrid,
	battle_units: Array[Unit]
) -> SkillExecutionResult:
	return execute_skill_target(
		caster,
		skill_id,
		SkillTarget.from_unit(target),
		battle_grid,
		battle_units
	)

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



static func execute_skill_target(
	caster: Unit,
	skill_id: String,
	target: SkillTarget,
	battle_grid: BattleGrid,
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
		battle_grid,
		battle_units
	)
	
	if validation != SkillUseResult.SUCCESS:
		return SkillExecutionResult.new(validation)
	
	var affected_cells = get_affected_cells(
		caster.cell,
		target.get_target_cell(),
		skill,
		battle_grid.size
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
	context.battle_units.assign(battle_units)
	context.battle_grid = battle_grid
	
	return execute_validated_skill_context(context)

static func uses_equipped_weapon(skill: Skill) -> bool:
	if skill == null:
		return false
	
	return (
		skill.requires_weapon
		or not skill.required_weapon_categories.is_empty()
		or skill.range_type == Skill.RangeType.WEAPON
	)

static func validate_skill_geometry(
	caster: Unit,
	skill: Skill,
	origin: Vector2i,
	destination: Vector2i,
	battle_grid: BattleGrid
) -> SkillUseResult:
	if caster == null:
		return SkillUseResult.INVALID_UNIT
		
	if skill == null:
		return SkillUseResult.SKILL_NOT_FOUND
		
	if battle_grid == null:
		return SkillUseResult.INVALID_TARGET_CELL
		
	if (
		not battle_grid.is_inside(origin)
		or not battle_grid.is_inside(destination)
	):
		return SkillUseResult.INVALID_TARGET_CELL
		
	var distance := GridGeometry.manhattan_distance(
		origin,
		destination
	)
	
	if skill.range_type == Skill.RangeType.FIXED:
		if not is_skill_range_valid(caster, skill, distance):
			return SkillUseResult.OUT_OF_RANGE
	
	var trajectory_type := skill.trajectory_type
	
	var requires_line_of_sight := (
		skill.requires_line_of_sight
	)
	
	if uses_equipped_weapon(skill):
		if not caster.has_equipped_weapon():
			return SkillUseResult.WEAPON_REQUIRED
		
		var reach_validation := CombatGeometry.validate_weapon_reach(
			caster,
			origin,
			destination,
			battle_grid
		)

		match reach_validation:
			CombatGeometry.AttackValidation.OUT_OF_RANGE:
				return SkillUseResult.OUT_OF_RANGE
			CombatGeometry.AttackValidation.ELEVATION_BLOCKED:
				return SkillUseResult.ELEVATION_BLOCKED
			CombatGeometry.AttackValidation.SUCCESS:
				pass
			_:
				return SkillUseResult.INVALID_TARGET_CELL
		
		trajectory_type = (
			caster.equipped_weapon.trajectory_type
		)
		
		requires_line_of_sight = (
			caster.equipped_weapon.requires_line_of_sight
		)
		
	var path_validation := (
		VisibilitySystem.validate_attack_path(
			origin,
			destination,
			battle_grid,
			trajectory_type,
			requires_line_of_sight
		)
	)
	
	match path_validation:
		VisibilitySystem.PathValidation.SUCCESS:
			return SkillUseResult.SUCCESS
		VisibilitySystem.PathValidation.INVALID_CELL:
			return SkillUseResult.INVALID_TARGET_CELL
		VisibilitySystem.PathValidation.LINE_OF_SIGHT_BLOCKED:
			return SkillUseResult.LINE_OF_SIGHT_BLOCKED
		VisibilitySystem.PathValidation.TRAJECTORY_BLOCKED:
			return SkillUseResult.TRAJECTORY_BLOCKED
	
	return SkillUseResult.INVALID_TRAJECTORY

static func update_caster_facing(
	context: SkillExecutionContext
) -> void:
	if context == null:
		return
		
	if context.caster == null or context.skill == null:
		return
		
	if context.skill_target == null:
		return
		
	# Habilidades autocentradas preservarão a orientação
	# até implementarmos a escolha manual.
	if context.skill.area != null:
		if context.skill.area.origin == SkillArea.AreaOrigin.CASTER:
			return
	
	context.caster.face_cell(
		context.skill_target.get_target_cell()
	)
