class_name AIApproachSystem
extends RefCounted

const UNREACHABLE_COST: int = -1


static func get_approach_cost(
	costs: Dictionary[Vector2i, int],
	coordinates: Vector2i
) -> int:
	return costs.get(coordinates, UNREACHABLE_COST)

static func _get_lowest_cost_index(
	frontier: Array[Vector2i],
	costs: Dictionary[Vector2i, int]
) -> int:
	var lowest_index: int = 0
	
	for i in range(1, frontier.size()):
		if costs[frontier[i]] < costs[frontier[lowest_index]]:
			lowest_index = i
			
	return lowest_index


static func _collect_targets(
	actor: Unit,
	units: Array[Unit],
	target_team: int
) -> Array[Unit]:
	var targets: Array[Unit] = []
	
	for target in units:
		if target == null or target == actor:
			continue
			
		if not target.is_active():
			continue
			
		if target.team != target_team:
			continue
			
		if not actor.is_enemy_of(target):
			continue
			
		targets.append(target)
		
	return targets


static func _is_attack_position(
	actor: Unit,
	coordinates: Vector2i,
	targets: Array[Unit],
	battle_grid: BattleGrid
) -> bool:
	for target in targets:
		var validation := (
			CombatGeometry.validate_basic_attack_geometry(
				actor,
				coordinates,
				target.cell,
				battle_grid
			)
		)
		
		if validation == CombatGeometry.AttackValidation.SUCCESS:
			return true
			
	return false
	
static func calculate_approach_costs(
	actor: Unit,
	battle_grid: BattleGrid,
	units: Array[Unit],
	target_team: int
) -> Dictionary[Vector2i, int]:
	var costs: Dictionary[Vector2i, int] = {}
	var frontier: Array[Vector2i] = []
	
	if actor == null or battle_grid == null:
		return costs
		
	if not actor.is_active():
		return costs
		
	if not battle_grid.is_inside(actor.cell):
		return costs
		
	var targets := _collect_targets(
		actor,
		units,
		target_team
	)
	
	if targets.is_empty():
		return costs
		
	# Identificação das posições válidas de ataque.
	for coordinates in battle_grid.cells:
		if not MovementSystem.can_end_movement(
			actor,
			coordinates,
			battle_grid,
			units
		):
			continue
			
		if not _is_attack_position(
			actor,
			coordinates,
			targets,
			battle_grid
		):
			continue
			
		costs[coordinates] = 0
		frontier.append(coordinates)
		
	# Propagação reversa dos custos.
	while not frontier.is_empty():
		var lowest_index := _get_lowest_cost_index(
			frontier,
			costs
		)
		
		var current: Vector2i = frontier[lowest_index]
		frontier.remove_at(lowest_index)
		
		var current_cost: int = costs[current]
		
		for direction in MovementSystem.DIRECTIONS:
			var predecessor: Vector2i = current + direction
			
			if not MovementSystem.can_traverse_cell(
				actor,
				predecessor,
				battle_grid,
				units
			):
				continue
				
			var step_cost := MovementSystem.get_step_cost(
				actor,
				predecessor,
				current,
				battle_grid,
				units
			)
			
			if step_cost == MovementSystem.BLOCKED_COST:
				continue
				
			var new_cost: int = current_cost + step_cost
			
			if costs.has(predecessor):
				if new_cost >= costs[predecessor]:
					continue
					
			costs[predecessor] = new_cost
			
			if not frontier.has(predecessor):
				frontier.append(predecessor)
				
	return costs
