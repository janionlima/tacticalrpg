class_name AIStrategicRouteSystem
extends RefCounted

const MAX_HORIZON_TURNS: int = 3


class StrategicRoute:
	var origin: Vector2i
	var destination: Vector2i
	var full_path: Array[Vector2i] = []
	var turn_stops: Array[Vector2i] = []
	var total_cost: int = 0
	
	func get_turn_count() -> int:
		return turn_stops.size()
	
	func get_first_stop() -> Vector2i:
		if turn_stops.is_empty():
			return origin
		return turn_stops[0]

static func calculate_routes(
	actor: Unit,
	battle_grid: BattleGrid,
	units: Array[Unit],
	horizon_turns: int = 2
) -> Dictionary[Vector2i, StrategicRoute]:
	var routes: Dictionary[Vector2i, StrategicRoute] = {}
	
	if actor == null or battle_grid == null:
		return routes
		
	if not actor.is_active() or not battle_grid.is_inside(actor.cell):
		return routes
		
	# Representação da posição original.
	var initial := StrategicRoute.new()
	
	initial.origin = actor.cell
	initial.destination = actor.cell
	initial.full_path.append(actor.cell)
	routes[actor.cell] = initial
	
	# Não pressupõe recuperação futura de ações ou status.
	if actor.has_moved or actor.has_acted or not actor.can_perform_movement():
		return routes
	
	var budget := actor.get_movement_range()
	
	if budget <= 0:
		return routes
		
	var frontier: Array[StrategicRoute] = [initial]
	var horizon := clampi(
		horizon_turns,
		0,
		MAX_HORIZON_TURNS
	)
	
	# Cada camada representa um turno de movimentação.
	for _turn in range(horizon):
		var next_layer: Dictionary[Vector2i, StrategicRoute] = {}
		
		for previous in frontier:
			var overrides: Dictionary[Unit, Vector2i] = {}
			
			overrides[actor] = previous.destination
			
			var search := MovementSystem.calculate_reachable_cells(
				actor,
				budget,
				battle_grid,
				units,
				overrides
			)
			
			for destination in search.destinations:
				# Já existe uma rota que chega antes.
				if routes.has(destination):
					continue
					
				var total_cost := (
					previous.total_cost
					+ search.get_cost(destination)
				)
				
				# Compara rotas que chegam no mesmo turno.
				if next_layer.has(destination):
					if total_cost >= next_layer[destination].total_cost:
						continue
						
				var segment := search.get_path_to(destination)
				
				if segment.size() < 2:
					continue
					
				var route := StrategicRoute.new()
				route.origin = actor.cell
				route.destination = destination
				route.total_cost = total_cost
				route.full_path.assign(previous.full_path)
				route.turn_stops.assign(previous.turn_stops)
				
				# Evita duplicar a origem de cada segmento.
				for i in range(1, segment.size()):
					route.full_path.append(segment[i])
					
				route.turn_stops.append(destination)
				next_layer[destination] = route
		if next_layer.is_empty():
			break
			
		frontier.clear()
		
		for destination in next_layer:
			var route: StrategicRoute = next_layer[destination]
			routes[destination] = route
			frontier.append(route)
	return routes

static func _is_preferred_route(
	a: StrategicRoute,
	b: StrategicRoute
) -> bool:
	if a.get_turn_count() != b.get_turn_count():
		return a.get_turn_count() < b.get_turn_count()
		
	if a.total_cost != b.total_cost:
		return a.total_cost < b.total_cost
		
	if a.destination.x != b.destination.x:
		return a.destination.x < b.destination.x
		
	return a.destination.y < b.destination.y

static func find_safety_destination(
	actor: Unit,
	routes: Dictionary[Vector2i, StrategicRoute],
	battle_grid: BattleGrid,
	units: Array[Unit],
	threat_team: int
) -> StrategicRoute:
	if actor == null or battle_grid == null or not actor.is_active():
		return null
		
	var ordered: Array[StrategicRoute] = []
	
	for route in routes.values():
		if route == null or route.origin != actor.cell:
			continue
		ordered.append(route)
		
	ordered.sort_custom(_is_preferred_route)
	
	for route in ordered:
		if not MovementSystem.can_end_movement(
			actor,
			route.destination,
			battle_grid,
			units
		):
			continue
		var threats := AIThreatSystem.get_potential_threats(
			actor,
			route.destination,
			battle_grid,
			units,
			threat_team
		)
		
		if threats.is_empty():
			return route
	return null

static func _find_lowest_cost_index(
	frontier: Array[Vector2i],
	costs: Dictionary[Vector2i, int]
) -> int:
	var lowest: int = 0
	for i in range(1, frontier.size()):
		if costs[frontier[i]] < costs[frontier[lowest]]:
			lowest = i
	return lowest

static func _collect_turn_origins(
	actor: Unit,
	destination: Vector2i,
	budget: int,
	battle_grid: BattleGrid,
	units: Array[Unit]
) -> Array[Vector2i]:
	var origins: Array[Vector2i] = []
	var costs: Dictionary[Vector2i, int] = {}
	costs[destination] = 0
	var frontier: Array[Vector2i] = [destination]
	
	while not frontier.is_empty():
		var index := _find_lowest_cost_index(
			frontier,
			costs
		)
		
		var current: Vector2i = frontier[index]
		frontier.remove_at(index)
		# A origem de um turno também precisa ser
		# uma posição legal para uma unidade.
		if current != destination:
			if MovementSystem.can_end_movement(
				actor,
				current,
				battle_grid,
				units
			):
				origins.append(current)
				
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
				
			var new_cost: int = costs[current] + step_cost
			
			if new_cost > budget:
				continue
				
			if costs.has(predecessor):
				if new_cost >= costs[predecessor]:
					continue
					
			costs[predecessor] = new_cost
			
			if not frontier.has(predecessor):
				frontier.append(predecessor)
	return origins

static func calculate_goal_turns(
	actor: Unit,
	goal: Vector2i,
	battle_grid: BattleGrid,
	units: Array[Unit],
	horizon_turns: int = 2
) -> Dictionary[Vector2i, int]:
	var turns: Dictionary[Vector2i, int] = {}
	
	if actor == null or battle_grid == null or not actor.is_active():
		return turns
		
	if not MovementSystem.can_end_movement(
		actor,
		goal,
		battle_grid,
		units
	):
		return turns
		
	turns[goal] = 0
	var budget := actor.get_movement_range()
	
	if budget <= 0 or not actor.can_perform_movement():
		return turns
		
	var horizon := clampi(
		horizon_turns,
		0,
		MAX_HORIZON_TURNS
	)
	var frontier: Array[Vector2i] = [goal]
	
	for turn in range(1, horizon + 1):
		var next_layer: Array[Vector2i] = []
		
		for destination in frontier:
			var origins := _collect_turn_origins(
				actor,
				destination,
				budget,
				battle_grid,
				units
			)
			
			for origin in origins:
				if turns.has(origin):
					continue
					
				turns[origin] = turn
				next_layer.append(origin)
				
		if next_layer.is_empty():
			break
			
		frontier = next_layer
		
	return turns

static func calculate_goal_progress(
	origin: Vector2i,
	destination: Vector2i,
	turns: Dictionary[Vector2i, int]
) -> int:
	if not turns.has(origin) or not turns.has(destination):
		return 0
		
	return turns[origin] - turns[destination]
