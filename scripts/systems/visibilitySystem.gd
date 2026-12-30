class_name VisibilitySystem
extends RefCounted

const EYE_HEIGHT: float = 1.0
const PROJECTILE_HEIGHT: float = 0.5

const EPSILON: float = 0.00001

enum TrajectoryType {
	NONE,
	DIRECT,
	ARC
}


enum PathValidation {
	SUCCESS,
	INVALID_CELL,
	LINE_OF_SIGHT_BLOCKED,
	TRAJECTORY_BLOCKED,
	INVALID_TRAJECTORY
}

static func _get_cell_interval(
	origin: Vector2,
	delta: Vector2,
	cell: Vector2i
) -> Vector2:
	var enter: float = 0.0
	var exit: float = 1.0
	
	for axis in range(2):
		var lower: float = float(cell[axis]) - 0.5
		var upper: float = float(cell[axis]) + 0.5
		
		var start: float = origin[axis]
		var direction: float = delta[axis]
		
		if absf(direction) <= EPSILON:
			if start < lower or start > upper:
				return Vector2(-1.0, -1.0)
			continue
		
		var t1: float = (
			(lower - start) / direction
		)
		
		var t2: float = (
			(upper - start) / direction
		)
		
		var axis_enter: float = minf(t1, t2)
		var axis_exit: float = maxf(t1, t2)
		
		enter = maxf(enter, axis_enter)
		exit = minf(exit, axis_exit)
		
		if enter > exit + EPSILON:
			return Vector2(-1.0, -1.0)
		
	return Vector2(enter, exit)

static func _is_height_path_clear(
	origin: Vector2i,
	destination: Vector2i,
	grid: BattleGrid,
	origin_offset: float,
	destination_offset: float,
	include_endpoints: bool
) -> bool:
	
	if grid == null:
		return false
		
	var origin_cell := grid.get_cell(origin)
	var destination_cell := grid.get_cell(destination)
	
	if origin_cell == null or destination_cell == null:
		return false
	
	if origin == destination:
		return true
	
	var start_height: float = (origin_cell.elevation + origin_offset)
	
	var end_height: float = (destination_cell.elevation + destination_offset)
	
	var start := Vector2(origin)
	var delta := Vector2(destination - origin)
	
	var min_x := mini(origin.x, destination.x)
	var max_x := maxi(origin.x, destination.x)
	
	var min_y := mini(origin.y, destination.y)
	var max_y := maxi(origin.y, destination.y)
	
	for x in range(min_x, max_x + 1):
		for y in range(min_y, max_y + 1):
			var coordinates := Vector2i(x, y)
			
			if not include_endpoints:
				if coordinates == origin:
					continue
				
				if coordinates == destination:
					continue
				
			var interval := _get_cell_interval(
				start,
				delta,
				coordinates
			)
			
			if interval.x < 0.0:
				continue
				
			var battle_cell := grid.get_cell(coordinates)
			
			if battle_cell == null:
				continue
			
			var height_at_entry := lerpf(
				start_height,
				end_height,
				interval.x
			)
			
			var height_at_exit := lerpf(
				start_height,
				end_height,
				interval.y
			)
			
			var lowest_height := minf(
				height_at_entry,
				height_at_exit
			)
			
			if battle_cell.elevation >= (lowest_height - EPSILON):
				return false
			
	return true

static func has_line_of_sight(
	origin: Vector2i,
	destination: Vector2i,
	grid: BattleGrid
) -> bool:
	return _is_height_path_clear(
		origin,
		destination,
		grid,
		EYE_HEIGHT,
		EYE_HEIGHT,
		false
	)

static func has_direct_trajectory(
	origin: Vector2i,
	destination: Vector2i,
	grid: BattleGrid
) -> bool:
	return _is_height_path_clear(
		origin,
		destination,
		grid,
		PROJECTILE_HEIGHT,
		PROJECTILE_HEIGHT,
		true
	)
	

static func validate_attack_path(
	origin: Vector2i,
	destination: Vector2i,
	grid: BattleGrid,
	trajectory_type: TrajectoryType,
	requires_line_of_sight: bool
) -> PathValidation:
	if grid == null:
		return PathValidation.INVALID_CELL
	
	if not grid.is_inside(origin):
		return PathValidation.INVALID_CELL
	
	if not grid.is_inside(destination):
		return PathValidation.INVALID_CELL
	
	# Validação da linha de visão
	if requires_line_of_sight:
		if not has_line_of_sight(
			origin,
			destination,
			grid
		):
			return PathValidation.LINE_OF_SIGHT_BLOCKED
		
	# Validação da trajetória
	match trajectory_type:		
		TrajectoryType.NONE:
			return PathValidation.SUCCESS
		TrajectoryType.ARC:
			return PathValidation.SUCCESS
		TrajectoryType.DIRECT:
			if not has_direct_trajectory(
				origin,
				destination,
				grid
			):
				return PathValidation.TRAJECTORY_BLOCKED
				
			return PathValidation.SUCCESS
	return PathValidation.INVALID_TRAJECTORY
