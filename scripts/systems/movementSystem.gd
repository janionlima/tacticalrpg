class_name MovementSystem
extends RefCounted


const BLOCKED_COST: int = -1
const MAX_ELEVATION_DIFFERENCE: int = 1
const ASCENT_EXTRA_COST: int = 1

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1)
]

static func can_traverse_cell(
	unit: Unit,
	coordinates: Vector2i,
	grid: BattleGrid,
	units: Array[Unit]
) -> bool:
	if unit == null or not unit.is_active():
		return false
	
	if grid == null:
		return false
	
	var battle_cell := grid.get_cell(coordinates)
	
	if battle_cell == null:
		return false
	
	if battle_cell.terrain == null:
		return false
	
	if not battle_cell.terrain.is_passable:
		return false
	
	for other_unit in units:
		if other_unit == null or other_unit == unit:
			continue
		
		if not other_unit.is_active():
			continue
		
		if other_unit.cell != coordinates:
			continue
		
		if other_unit.team != unit.team:
			return false
	
	return true

static func can_end_movement(
	unit: Unit,
	coordinates: Vector2i,
	grid: BattleGrid,
	units: Array[Unit]
) -> bool:
	if not can_traverse_cell(
		unit,
		coordinates,
		grid,
		units
	):
		return false
	
	for other_unit in units:
		if other_unit == null or other_unit == unit:
			continue
		
		if not other_unit.is_active():
			continue
		
		if other_unit.cell == coordinates:
			return false
	
	return true

static func get_step_cost(
	unit: Unit,
	from: Vector2i,
	to: Vector2i,
	grid: BattleGrid,
	units: Array[Unit]
) -> int:
	if grid == null:
		return BLOCKED_COST
	
	var direction := to - from
	
	if not DIRECTIONS.has(direction):
		return BLOCKED_COST
	
	var origin_cell := grid.get_cell(from)
	
	if origin_cell == null:
		return BLOCKED_COST
	
	if not can_traverse_cell(
		unit,
		to,
		grid,
		units
	):
		return BLOCKED_COST
	
	var destination_cell := grid.get_cell(to)
	
	var elevation_difference: int = (
		destination_cell.elevation
		- origin_cell.elevation
	)
	
	if absi(elevation_difference) > MAX_ELEVATION_DIFFERENCE:
		return BLOCKED_COST
		
	var cost: int = destination_cell.terrain.movement_cost
	
	if cost <= 0:
		return BLOCKED_COST
		
	if elevation_difference > 0:
		cost += ASCENT_EXTRA_COST
		
	return cost

static func _get_lowest_cost_index(
	frontier: Array[Vector2i],
	costs: Dictionary[Vector2i, int]
) -> int:
	var lowest_index: int = 0
	
	for i in range(1, frontier.size()):
		if costs[frontier[i]] < costs[frontier[lowest_index]]:
			lowest_index = i
	
	return lowest_index

static func calculate_reachable_cells(
	unit: Unit,
	movement_budget: int,
	grid: BattleGrid,
	units: Array[Unit]
) -> MovementSearchResult:
	var result := MovementSearchResult.new()
	
	if unit == null or grid == null:
		return result
		
	result.origin = unit.cell
	
	if not unit.is_active():
		return result
	
	if movement_budget < 0:
		return result
	
	if not grid.is_inside(unit.cell):
		return result
		
	result.costs[unit.cell] = 0
	
	var frontier: Array[Vector2i] = [unit.cell]
	
	while not frontier.is_empty():
		var lowest_index := _get_lowest_cost_index(
			frontier,
			result.costs
		)
		
		var current: Vector2i = frontier[lowest_index]
		
		frontier.remove_at(lowest_index)
		
		var current_cost: int = result.costs[current]
		
		if current != result.origin:
			if can_end_movement(
				unit,
				current,
				grid,
				units
			):
				result.destinations.append(current)
			
		for direction in DIRECTIONS:
			var neighbor: Vector2i = current + direction
			var step_cost := get_step_cost(
				unit,
				current,
				neighbor,
				grid,
				units
			)
			
			if step_cost == BLOCKED_COST:
				continue
				
			var new_cost: int = current_cost + step_cost
			
			if new_cost > movement_budget:
				continue
				
			if result.costs.has(neighbor):
				if new_cost >= result.costs[neighbor]:
					continue
					
			result.costs[neighbor] = new_cost
			result.predecessors[neighbor] = current
			
			if not frontier.has(neighbor):
				frontier.append(neighbor)
				
	return result
