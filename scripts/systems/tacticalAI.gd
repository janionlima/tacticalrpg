class_name TacticalAI
extends RefCounted

static func choose_best_candidate(
	candidates: Array[AIActionCandidate]
) -> AIActionCandidate:
	var best: AIActionCandidate = null
	
	for candidate in candidates:
		if candidate == null or candidate.score == -INF:
			continue
			
		if best == null:
			best = candidate
			continue
			
		if (
			candidate.score > best.score
			or (
				candidate.score == best.score
				and candidate.movement_cost < best.movement_cost
			)
		):
			best = candidate
			
	return best

static func generate_candidates(
	actor: Unit,
	battle_grid: BattleGrid,
	units: Array[Unit],
	target_team: int
) -> Array[AIActionCandidate]:
	var candidates: Array[AIActionCandidate] = []
	
	if actor == null or battle_grid == null:
		return candidates
		
	if not actor.is_active() or actor.has_acted:
		return candidates
		
	if not battle_grid.is_inside(actor.cell):
		return candidates
		
	# Identificação dos alvos válidos.
	var targets: Array[Unit] = []
	
	for unit in units:
		if unit == null or unit == actor:
			continue
	
		if unit.team != target_team or not actor.is_enemy_of(unit):
			continue
		
		if not unit.is_active():
			continue
			
		targets.append(unit)
	
	# Avaliação da posição atual.
	_append_position_candidates(
		actor,
		[actor.cell],
		0,
		targets,
		battle_grid,
		candidates
	)
	
	# Verificação da disponibilidade de movimento.
	if actor.has_moved or not actor.can_perform_movement():
		return candidates
	
	# Busca das posições alcançáveis.
	var movement_result := MovementSystem.calculate_reachable_cells(
		actor,
		actor.get_movement_range(),
		battle_grid,
		units
	)
	
	# Avaliação de cada destino possível.
	for destination in movement_result.destinations:
		var path := movement_result.get_path_to(destination)
		var cost := movement_result.get_cost(destination)
		
		if path.is_empty() or cost <= 0:
			continue
			
		_append_position_candidates(
			actor,
			path,
			cost,
			targets,
			battle_grid,
			candidates
		)
		
	return candidates

static func _append_position_candidates(
	actor: Unit,
	path: Array[Vector2i],
	cost: int,
	targets: Array[Unit],
	battle_grid: BattleGrid,
	candidates: Array[AIActionCandidate]
) -> void:
	var destination := path[path.size() - 1]
	
	var movement_facing := FacingSystem.get_movement_facing(
		path,
		actor.facing
	)
	
	var passive_type := AIActionCandidate.ActionType.WAIT
	
	if destination != actor.cell:
		passive_type = AIActionCandidate.ActionType.MOVE
	
	# Orientações possíveis ao aguardar.
	var directions: Array[FacingSystem.Direction] = [
		movement_facing
	]
	
	for direction in [
		FacingSystem.Direction.NORTH,
		FacingSystem.Direction.EAST,
		FacingSystem.Direction.SOUTH,
		FacingSystem.Direction.WEST
	]:
		if direction != movement_facing:
			directions.append(direction)
		
	# Geração das ações sem ataque.
	for direction in directions:
		candidates.append(AIActionCandidate.new(
			actor.id,
			passive_type,
			actor.cell,
			path,
			cost,
			direction
		))
	
	# Verificação da disponibilidade de ataque.
	if not actor.can_perform_basic_attack():
		return
	
	# Geração das ações ofensivas.
	for target in targets:
		var validation := CombatGeometry.validate_basic_attack_geometry(
			actor,
			destination,
			target.cell,
			battle_grid
		)
		
		if validation != CombatGeometry.AttackValidation.SUCCESS:
			continue
		
		var attack_facing := FacingSystem.get_direction_towards(
			destination,
			target.cell,
			movement_facing
		)
		
		candidates.append(AIActionCandidate.new(
			actor.id,
			AIActionCandidate.ActionType.BASIC_ATTACK,
			actor.cell,
			path,
			cost,
			attack_facing,
			target.id
		))

static func score_candidate(
	actor: Unit,
	candidate: AIActionCandidate,
	units: Array[Unit],
	battle_grid: BattleGrid,
	counterattack_chance: int,
	profile: AIBehaviorProfile = null
) -> float:
	
	if candidate == null:
		return -INF
	
	# Limpeza de avaliações anteriores.
	candidate.forecast = null
	
	if actor == null or battle_grid == null:
		return -INF
		
	if not actor.is_active() or actor.has_acted:
		return -INF
		
	if candidate.actor_id != actor.id:
		return -INF
		
	if candidate.origin != actor.cell:
		return -INF
		
	if candidate.requires_movement():
		if actor.has_moved or not actor.can_perform_movement():
			return -INF
	
	var active_profile = resolve_profile(actor, profile)
	
	# Penalidade pelo custo de movimentação.
	var movement_penalty = (candidate.movement_cost * active_profile.movement_cost_weight)
	
	match candidate.action_type:
		AIActionCandidate.ActionType.WAIT:
			return 0.0
		AIActionCandidate.ActionType.MOVE:
			return -movement_penalty
		AIActionCandidate.ActionType.BASIC_ATTACK:
			var target: Unit = null
			
			for unit in units:
				if unit != null and unit.id == candidate.target_id:
					target = unit
					break
				
			if target == null:
				return -INF
				
			candidate.forecast = CombatForecastSystem.forecast_basic_attack(
				actor,
				target,
				candidate.get_destination(),
				candidate.final_facing,
				battle_grid,
				counterattack_chance
			)
			
			if candidate.forecast == null:
				return -INF
				
			return (
				candidate.forecast.expected_damage
					* active_profile.damage_weight
				+ candidate.forecast.incapacitation_probability
					* active_profile.incapacitation_weight
				- candidate.forecast.expected_counterattack_damage
					* active_profile.counterattack_risk_weight
				- movement_penalty
			)
	return -INF

static func score_candidates(
	actor: Unit,
	candidates: Array[AIActionCandidate],
	units: Array[Unit],
	battle_grid: BattleGrid,
	counterattack_chance: int,
	profile: AIBehaviorProfile = null
) -> void:
	var active_profile = resolve_profile(actor, profile)
	
	for candidate in candidates:
		if candidate == null:
			continue
		candidate.score = score_candidate(
			actor,
			candidate,
			units,
			battle_grid,
			counterattack_chance,
			active_profile
		)

static func resolve_profile(
	actor: Unit,
	profile: AIBehaviorProfile = null
) -> AIBehaviorProfile:
	if profile != null:
		return profile
		
	if actor != null and actor.ai_profile != null:
		return actor.ai_profile
		
	return AIBehaviorProfile.new()

static func _has_offensive_candidate(
	candidates: Array[AIActionCandidate]
) -> bool:
	for candidate in candidates:
		if candidate == null:
			continue
			
		if candidate.action_type != AIActionCandidate.ActionType.BASIC_ATTACK:
			continue
			
		if candidate.score == -INF:
			continue
			
		return true
	return false

static func calculate_approach_progress(
	origin: Vector2i,
	destination: Vector2i,
	costs: Dictionary[Vector2i, int]
) -> int:
	var origin_cost := AIApproachSystem.get_approach_cost(
		costs,
		origin
	)
	var destination_cost := AIApproachSystem.get_approach_cost(
		costs,
		destination
	)
	if origin_cost == AIApproachSystem.UNREACHABLE_COST:
		return 0
		
	if destination_cost == AIApproachSystem.UNREACHABLE_COST:
		return 0
		
	return origin_cost - destination_cost

static func score_approach_candidates(
	actor: Unit,
	candidates: Array[AIActionCandidate],
	units: Array[Unit],
	battle_grid: BattleGrid,
	target_team: int,
	profile: AIBehaviorProfile
) -> void:
	if actor == null or profile == null:
		return
		
	if actor.has_moved:
		return
		
	if not actor.can_perform_movement():
		return
		
	if not actor.can_perform_basic_attack():
		return
		
	var costs := AIApproachSystem.calculate_approach_costs(
		actor,
		battle_grid,
		units,
		target_team
	)
	
	if costs.is_empty():
		return
		
	var hp_ratio := clampf(
		float(actor.hp) / float(actor.max_hp),
		0.0,
		1.0
	)
	
	for candidate in candidates:
		if candidate == null:
			continue
			
		candidate.approach_progress = 0
		candidate.approach_utility = 0.0
		
		if candidate.score == -INF:
			continue
			
		if not candidate.requires_movement():
			continue
			
		var progress := calculate_approach_progress(
			actor.cell,
			candidate.get_destination(),
			costs
		)
		
		candidate.approach_progress = progress
		candidate.approach_utility = (
			float(progress)
			* profile.approach_weight
			* hp_ratio
		)
		candidate.score += candidate.approach_utility

static func _get_cached_exposure(
	actor: Unit,
	candidate: AIActionCandidate,
	units: Array[Unit],
	battle_grid: BattleGrid,
	target_team: int,
	cache: Dictionary[String, AIExposureForecast],
	movement_caches: Dictionary[String, AIThreatSystem.ThreatMovementCache],
	reuse_movement_searches: bool,
	excluded_target_id: String = ""
) -> AIExposureForecast:
	var destination := candidate.get_destination()
	
	# Cache de previsão completa.
	var cache_key := "%d:%d:%d:%s" % [
		destination.x,
		destination.y,
		int(candidate.final_facing),
		excluded_target_id
	]
	
	if cache.has(cache_key):
		return cache[cache_key]
		
	var simulated_units: Array[Unit] = []
	
	for unit in units:
		if unit == null:
			continue
			
		if not excluded_target_id.is_empty():
			if unit.id == excluded_target_id:
				continue
				
		simulated_units.append(unit)
		
	# Cache de movimentação do cenário hipotético.
	var movement_cache: AIThreatSystem.ThreatMovementCache = null
	
	if reuse_movement_searches:
		var movement_cache_key := "%d:%d:%s" % [
			destination.x,
			destination.y,
			excluded_target_id
		]
		
		if not movement_caches.has(movement_cache_key):
			movement_caches[movement_cache_key] = (
				AIThreatSystem.ThreatMovementCache.new()
			)
			
		movement_cache = movement_caches[movement_cache_key]
		
	# Previsão completa de exposição.
	var forecast := AIThreatSystem.forecast_exposure(
		actor,
		destination,
		candidate.final_facing,
		battle_grid,
		simulated_units,
		target_team,
		true,
		movement_cache
	)
	
	cache[cache_key] = forecast
	
	return forecast

static func score_exposure_candidates(
	actor: Unit,
	candidates: Array[AIActionCandidate],
	units: Array[Unit],
	battle_grid: BattleGrid,
	target_team: int,
	profile: AIBehaviorProfile,
	reuse_movement_searches: bool = true
) -> void:
	if actor == null or profile == null:
		return
		
	var cache: Dictionary[String, AIExposureForecast] = {}
	var movement_caches: Dictionary[String, AIThreatSystem.ThreatMovementCache] = {}
	
	var self_preservation_factor := calculate_self_preservation_factor(actor)
	
	for candidate in candidates:
		if candidate == null:
			continue
			
		candidate.exposure_expected_damage = 0.0
		candidate.exposure_incapacitation_probability = 0.0
		candidate.exposure_penalty = 0.0
		
		if candidate.score == -INF:
			continue
			
		var exposure := _get_cached_exposure(
			actor,
			candidate,
			units,
			battle_grid,
			target_team,
			cache,
			movement_caches,
			reuse_movement_searches
		)
		
		if exposure == null:
			candidate.score = -INF
			continue
			
		var expected_damage: float = exposure.expected_damage
		
		var incapacitation_probability: float = (
			exposure.incapacitation_probability
		)
		
		# Avalia a possível eliminação de uma ameaça.
		if candidate.action_type == AIActionCandidate.ActionType.BASIC_ATTACK:
			if candidate.forecast != null:
				var defeat_probability: float = (
					candidate.forecast.incapacitation_probability
				)
				if defeat_probability > 0.0:
					var reduced_exposure := _get_cached_exposure(
						actor,
						candidate,
						units,
						battle_grid,
						target_team,
						cache,
						movement_caches,
						reuse_movement_searches,
						candidate.target_id
					)
					
					if reduced_exposure != null:
						expected_damage = lerpf(
							expected_damage,
							reduced_exposure.expected_damage,
							defeat_probability
						)
						
						incapacitation_probability = lerpf(
							incapacitation_probability,
							reduced_exposure.incapacitation_probability,
							defeat_probability
						)
		
		candidate.exposure_expected_damage = expected_damage
		candidate.exposure_incapacitation_probability = (
			incapacitation_probability
		)
		candidate.exposure_penalty = (
			expected_damage
			* profile.exposure_damage_weight
			* self_preservation_factor
			+ incapacitation_probability
			* profile.exposure_incapacitation_weight
		)
		candidate.score -= candidate.exposure_penalty

static func calculate_self_preservation_factor(
	actor: Unit
) -> float:
	if actor == null or actor.max_hp <= 0 or actor.hp <= 0:
		return 1.0
		
	var hp_ratio := (
		float(actor.hp) / float(actor.max_hp)
	)
	
	return clampf(
		0.25 / hp_ratio,
		0.25,
		1.0
	)

static func calculate_directional_pressure(
	actor: Unit,
	position: Vector2i,
	units: Array[Unit],
	target_team: int
) -> Dictionary[Vector2i, float]:
	var pressures: Dictionary[Vector2i, float] = {}
	
	if actor == null:
		return pressures
		
	for threat in units:
		if threat == null or threat == actor:
			continue
			
		if threat.team != target_team:
			continue
			
		if not actor.is_enemy_of(threat):
			continue
			
		if not threat.can_perform_basic_attack():
			continue
			
		var damage := threat.calculate_attack_damage(actor)
		
		if damage <= 0:
			continue
			
		var offset := threat.cell - position
		
		var distance := (
			absi(offset.x) + absi(offset.y)
		)
		
		if distance <= 0:
			continue
			
		var pressure := (
			float(damage) / float(distance)
		)
		
		pressures[threat.cell] = (
			float(pressures.get(threat.cell, 0.0))
			+ pressure
		)
	return pressures

static func calculate_defensive_facing_score(
	position: Vector2i,
	facing: FacingSystem.Direction,
	pressures: Dictionary[Vector2i, float]
) -> float:
	var score: float = 0.0
	
	var direction := FacingSystem.get_direction_vector(
		facing
	)
	
	for threat_position in pressures:
		var pressure: float = pressures[threat_position]
		
		var attack_position := FacingSystem.get_attack_position(
			threat_position,
			position,
			direction
		)
		
		match attack_position:
			FacingSystem.AttackPosition.FRONT:
				score += pressure
			FacingSystem.AttackPosition.REAR:
				score -= pressure
	return score

static func choose_defensive_facing(
	selected: AIActionCandidate,
	candidates: Array[AIActionCandidate],
	pressures: Dictionary[Vector2i, float]
) -> AIActionCandidate:
	if selected == null:
		return null
		
	if (
		selected.action_type != AIActionCandidate.ActionType.WAIT
		and selected.action_type != AIActionCandidate.ActionType.MOVE
	):
		return selected
		
	if selected.score == -INF:
		return selected
		
	if pressures.is_empty():
		return selected
		
	var best := selected
	var best_facing_score := calculate_defensive_facing_score(
		selected.get_destination(),
		selected.final_facing,
		pressures
	)
	
	for candidate in candidates:
		if candidate == null:
			continue
			
		if candidate.actor_id != selected.actor_id:
			continue
			
		if candidate.action_type != selected.action_type:
			continue
			
		if candidate.origin != selected.origin:
			continue
			
		if candidate.path != selected.path:
			continue
			
		if candidate.target_id != selected.target_id:
			continue
			
		if candidate.movement_cost != selected.movement_cost:
			continue
			
		if candidate.score != selected.score:
			continue
			
		if candidate.exposure_expected_damage != selected.exposure_expected_damage:
			continue
			
		if candidate.exposure_incapacitation_probability != selected.exposure_incapacitation_probability:
			continue
			
		var facing_score := calculate_defensive_facing_score(
			candidate.get_destination(),
			candidate.final_facing,
			pressures
		)
		
		if facing_score > best_facing_score:
			best = candidate
			best_facing_score = facing_score
	return best
