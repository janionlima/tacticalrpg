class_name TacticalAI
extends RefCounted

const SAFETY_GOAL_HORIZON: int = 2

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
		
		candidate.survival_relief = 0.0
			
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

static func find_best_wait_candidate(
	candidates: Array[AIActionCandidate]
) -> AIActionCandidate:
	var wait_candidates: Array[AIActionCandidate] = []
	
	for candidate in candidates:
		if candidate == null:
			continue
			
		if candidate.score == -INF:
			continue
			
		if candidate.action_type != AIActionCandidate.ActionType.WAIT:
			continue
			
		wait_candidates.append(candidate)
		
	return choose_best_candidate(wait_candidates)

static func evaluate_repositioning_candidates(
	candidates: Array[AIActionCandidate]
) -> void:
	var best_wait := find_best_wait_candidate(candidates)
	
	for candidate in candidates:
		if candidate == null:
			continue
			
		candidate.reposition_intent = (
			AIActionCandidate.RepositionIntent.NONE
		)
		candidate.repositioning_evaluated = false
		candidate.exposure_damage_reduction = 0.0
		candidate.exposure_incapacitation_reduction = 0.0
		
		if best_wait == null:
			continue
			
		if candidate.score == -INF:
			continue
			
		if candidate.action_type != AIActionCandidate.ActionType.MOVE:
			continue
			
		if not candidate.requires_movement():
			continue
			
		if candidate.approach_progress > 0:
			candidate.reposition_intent = (
				AIActionCandidate.RepositionIntent.APPROACH
			)
		elif candidate.approach_progress < 0:
			candidate.reposition_intent = (
				AIActionCandidate.RepositionIntent.RETREAT
			)
		else:
			candidate.reposition_intent = (
				AIActionCandidate.RepositionIntent.REPOSITION
			)
			
		candidate.exposure_damage_reduction = (
			best_wait.exposure_expected_damage
			- candidate.exposure_expected_damage
		)
		
		candidate.exposure_incapacitation_reduction = (
			best_wait.exposure_incapacitation_probability
			- candidate.exposure_incapacitation_probability
		)
		
		candidate.repositioning_evaluated = true

static func calculate_survival_relief(
	candidate: AIActionCandidate,
	hp_ratio: float,
	profile: AIBehaviorProfile
) -> float:
	if candidate == null or profile == null:
		return 0.0
		
	if not is_finite(candidate.score):
		return 0.0
		
	if not candidate.repositioning_evaluated:
		return 0.0
		
	if candidate.action_type != AIActionCandidate.ActionType.MOVE:
		return 0.0
		
	if candidate.reposition_intent != AIActionCandidate.RepositionIntent.RETREAT:
		return 0.0
		
	if candidate.approach_utility >= 0.0:
		return 0.0
		
	var threshold := clampf(
		profile.retreat_hp_threshold,
		0.0,
		1.0
	)
	
	if threshold <= 0.0 or hp_ratio >= threshold:
		return 0.0
		
	# Não flexibiliza retiradas que aumentem a exposição.
	if (
		candidate.exposure_damage_reduction < 0.0
		or candidate.exposure_incapacitation_reduction < 0.0
	):
		return 0.0
		
	# Exige uma melhoria defensiva significativa.
	if (
		candidate.exposure_damage_reduction < 1.0
		and candidate.exposure_incapacitation_reduction < 0.10
	):
		return 0.0
		
	var urgency := clampf(
		(threshold - hp_ratio) / threshold,
		0.0,
		1.0
	)
	
	var relief_fraction := (
		urgency
		* clampf(profile.max_retreat_relief, 0.0, 1.0)
	)
	
	return -candidate.approach_utility * relief_fraction

static func score_survival_candidates(
	actor: Unit,
	candidates: Array[AIActionCandidate],
	profile: AIBehaviorProfile
) -> void:
	# Remove avaliações anteriores.
	for candidate in candidates:
		if candidate == null:
			continue
			
		if is_finite(candidate.score):
			candidate.score -= candidate.survival_relief
			
		candidate.survival_relief = 0.0
		
	if actor == null or profile == null:
		return
		
	if not actor.is_active() or actor.max_hp <= 0:
		return
		
	var hp_ratio := clampf(
		float(actor.hp) / float(actor.max_hp),
		0.0,
		1.0
	)
	
	for candidate in candidates:
		if candidate == null:
			continue
			
		candidate.survival_relief = calculate_survival_relief(
			candidate,
			hp_ratio,
			profile
		)
		
		if is_finite(candidate.score):
			candidate.score += candidate.survival_relief

static func infer_strategic_intent(
	previous: AIUnitMemory.StrategicIntent,
	candidate: AIActionCandidate,
	has_non_wait_alternative: bool
) -> AIUnitMemory.StrategicIntent:
	if candidate == null or not is_finite(candidate.score):
		return previous
		
	match candidate.action_type:
		AIActionCandidate.ActionType.BASIC_ATTACK:
			return AIUnitMemory.StrategicIntent.ENGAGE
		AIActionCandidate.ActionType.MOVE:
			if candidate.reposition_intent == AIActionCandidate.RepositionIntent.APPROACH:
				return AIUnitMemory.StrategicIntent.ENGAGE
			if candidate.repositioning_evaluated:
				if (
					candidate.exposure_damage_reduction >= 0.0
					and candidate.exposure_incapacitation_reduction >= 0.0
					and (
						candidate.exposure_damage_reduction > 0.0
						or candidate.exposure_incapacitation_reduction > 0.0
					)
				):
					return AIUnitMemory.StrategicIntent.SEEK_SAFETY
		AIActionCandidate.ActionType.WAIT:
			if not has_non_wait_alternative:
				return previous
			if (
				is_zero_approx(candidate.exposure_expected_damage)
				and is_zero_approx(candidate.exposure_incapacitation_probability)
			):
				return AIUnitMemory.StrategicIntent.HOLD_POSITION
	return previous

static func is_meaningfully_safer(
	candidate: AIActionCandidate,
	reference: AIActionCandidate
) -> bool:
	if candidate == null or reference == null:
		return false
		
	var damage_reduction := (
		reference.exposure_expected_damage
		- candidate.exposure_expected_damage
	)
	var risk_reduction := (
		reference.exposure_incapacitation_probability
		- candidate.exposure_incapacitation_probability
	)
	return (
		damage_reduction >= 0.0
		and risk_reduction >= 0.0
		and (
			damage_reduction >= 1.0
			or risk_reduction >= 0.10
		)
	)

static func plan_strategic_decision(
	actor: Unit,
	candidates: Array[AIActionCandidate],
	profile: AIBehaviorProfile,
	memory: AIUnitMemory,
	turn_number: int
) -> StrategicPlan:
	var plan := StrategicPlan.new()
	
	if actor == null or not actor.is_active() or actor.has_acted:
		return plan
		
	var valid: Array[AIActionCandidate] = []
	var has_non_wait: bool = false
	
	for candidate in candidates:
		if candidate == null or not is_finite(candidate.score):
			continue
			
		if candidate.actor_id != actor.id or candidate.origin != actor.cell:
			continue
			
		valid.append(candidate)
		
		if candidate.action_type != AIActionCandidate.ActionType.WAIT:
			has_non_wait = true
			
	# Melhor decisão exclusivamente tática.
	plan.baseline = choose_best_candidate(valid)
	plan.selected = plan.baseline
	
	# Recupera a intenção estratégica recente.
	var previous := AIUnitMemory.StrategicIntent.ENGAGE
	
	if (
		memory != null
		and memory.actor_id == actor.id
		and memory.last_turn == turn_number - 1
		and memory.last_turn > 0
		and memory.strategic_intent_last_turn == memory.last_turn
	):
		previous = memory.strategic_intent
		
	plan.intent = infer_strategic_intent(
		previous,
		plan.baseline,
		has_non_wait
	)
	
	if plan.baseline == null or profile == null or actor.max_hp <= 0:
		return plan
		
	# Avaliação da condição atual da unidade.
	var threshold := clampf(
		profile.retreat_hp_threshold,
		0.0,
		1.0
	)
	
	var hp_ratio := clampf(
		float(actor.hp) / float(actor.max_hp),
		0.0,
		1.0
	)
	
	if threshold <= 0.0 or hp_ratio >= threshold:
		return plan
	
	# Verifica a continuidade estratégica.
	plan.continuing_safety = (
		previous == AIUnitMemory.StrategicIntent.SEEK_SAFETY
		or previous == AIUnitMemory.StrategicIntent.HOLD_POSITION
	)
	
	var urgency := clampf(
		(threshold - hp_ratio) / threshold,
		0.0,
		1.0
	)
	
	var max_tolerance: float = (
		1.0 if plan.continuing_safety else 0.5
	)
	
	plan.tolerance = urgency * max_tolerance
	var best_wait := find_best_wait_candidate(valid)
	var safer_options: Array[AIActionCandidate] = []
	
	# Procura alternativas defensivas aceitáveis.
	for candidate in valid:
		if candidate.score < plan.baseline.score - plan.tolerance:
			continue
			
		if candidate.action_type == AIActionCandidate.ActionType.MOVE:
			if not candidate.repositioning_evaluated or not candidate.requires_movement():
				continue
				
			if candidate.reposition_intent == AIActionCandidate.RepositionIntent.APPROACH:
				continue
				
			if not is_meaningfully_safer(candidate, best_wait):
				continue
		elif candidate.action_type != AIActionCandidate.ActionType.WAIT:
			continue
			
		if not is_meaningfully_safer(candidate, plan.baseline):
			continue
			
		safer_options.append(candidate)
		
	var safer := choose_best_candidate(safer_options)
	
	if safer == null:
		return plan
		
	# A alternativa defensiva passa a ser a decisão selecionada.
	plan.selected = safer
	plan.intent = AIUnitMemory.StrategicIntent.SEEK_SAFETY
	if (
		safer.action_type == AIActionCandidate.ActionType.WAIT
		and is_zero_approx(safer.exposure_expected_damage)
		and is_zero_approx(safer.exposure_incapacitation_probability)
	):
		plan.intent = AIUnitMemory.StrategicIntent.HOLD_POSITION
	return plan

static func choose_goal_step(
	plan: StrategicPlan,
	candidates: Array[AIActionCandidate],
	goal_turns: Dictionary[Vector2i, int]
) -> AIActionCandidate:
	if plan == null:
		return null
		
	var current := plan.selected
	
	if current == null or plan.baseline == null:
		return current
		
	# Refinamento exclusivo da busca por segurança.
	if plan.intent != AIUnitMemory.StrategicIntent.SEEK_SAFETY:
		return current
		
	# Preserva uma oportunidade ofensiva já escolhida.
	if current.action_type == AIActionCandidate.ActionType.BASIC_ATTACK:
		return current
		
	if plan.tolerance <= 0.0:
		return current
		
	# Objetivo desconhecido ou já alcançado.
	if goal_turns.get(current.origin, -1) <= 0:
		return current
		
	var current_progress := (
		AIStrategicRouteSystem.calculate_goal_progress(
			current.origin,
			current.get_destination(),
			goal_turns
		)
	)
	var alternatives: Array[AIActionCandidate] = []
	
	for candidate in candidates:
		if candidate == null or not is_finite(candidate.score):
			continue
			
		if candidate.actor_id != current.actor_id or candidate.origin != current.origin:
			continue
			
		if candidate.action_type != AIActionCandidate.ActionType.MOVE:
			continue
			
		if not candidate.requires_movement():
			continue
			
		var progress := (
			AIStrategicRouteSystem.calculate_goal_progress(
				candidate.origin,
				candidate.get_destination(),
				goal_turns
			)
		)
		
		if progress <= 0 or progress <= current_progress:
			continue
			
		# Preserva a margem da decisão tática original.
		if candidate.score < plan.baseline.score - plan.tolerance:
			continue
			
		# Não aceita aumento de exposição.
		if candidate.exposure_expected_damage > current.exposure_expected_damage:
			continue
			
		if candidate.exposure_incapacitation_probability > current.exposure_incapacitation_probability:
			continue
			
		alternatives.append(candidate)
		
	var best := choose_best_candidate(alternatives)
	
	if best == null:
		return current
		
	return best

static func refine_safety_goal(
	actor: Unit,
	plan: StrategicPlan,
	candidates: Array[AIActionCandidate],
	memory: AIUnitMemory,
	turn_number: int,
	battle_grid: BattleGrid,
	units: Array[Unit],
	threat_team: int
) -> void:
	if plan == null:
		return
		
	var current := plan.selected
	
	if actor == null or battle_grid == null or current == null:
		return
		
	# Apenas unidades em estratégia de sobrevivência.
	if plan.intent != AIUnitMemory.StrategicIntent.SEEK_SAFETY:
		return
		
	if plan.tolerance <= 0.0:
		return
		
	# Preserva decisões ofensivas.
	if current.action_type == AIActionCandidate.ActionType.BASIC_ATTACK:
		return
		
	if actor.has_moved or actor.has_acted or not actor.can_perform_movement():
		plan.goal_status = "MOVEMENT_UNAVAILABLE"
		return
		
	# A decisão atual já proporciona segurança imediata.
	if (
		is_zero_approx(current.exposure_expected_damage)
		and is_zero_approx(current.exposure_incapacitation_probability)
	):
		plan.goal_status = "SAFE_THIS_TURN"
		return
		
	var goal_turns: Dictionary[Vector2i, int] = {}
	
	# 1. Reavaliação do objetivo anterior.
	if (
		memory != null
		and memory.actor_id == actor.id
		and memory.has_safety_goal
		and memory.last_turn == turn_number - 1
		and memory.safety_goal_last_turn == memory.last_turn
		and memory.strategic_intent == AIUnitMemory.StrategicIntent.SEEK_SAFETY
		and memory.safety_goal != actor.cell
	):
		var old_goal := memory.safety_goal
		
		if MovementSystem.can_end_movement(
			actor,
			old_goal,
			battle_grid,
			units
		):
			var threats := AIThreatSystem.get_potential_threats(
				actor,
				old_goal,
				battle_grid,
				units,
				threat_team
			)
			
			if threats.is_empty():
				goal_turns = AIStrategicRouteSystem.calculate_goal_turns(
					actor,
					old_goal,
					battle_grid,
					units,
					SAFETY_GOAL_HORIZON
				)
				
				if goal_turns.get(actor.cell, -1) > 0:
					plan.safety_goal = old_goal
					plan.has_safety_goal = true
					plan.goal_reused = true
	# 2. Procura de um novo objetivo.
	if not plan.has_safety_goal:
		var routes := AIStrategicRouteSystem.calculate_routes(
			actor,
			battle_grid,
			units,
			SAFETY_GOAL_HORIZON
		)
		
		var route := AIStrategicRouteSystem.find_safety_destination(
			actor,
			routes,
			battle_grid,
			units,
			threat_team
		)
		
		if route == null:
			plan.goal_status = "NO_SAFE_GOAL"
			return
			
		if route.destination == actor.cell:
			plan.goal_status = "ALREADY_SAFE"
			return
			
		goal_turns = AIStrategicRouteSystem.calculate_goal_turns(
			actor,
			route.destination,
			battle_grid,
			units,
			SAFETY_GOAL_HORIZON
		)
		
		if goal_turns.get(actor.cell, -1) <= 0:
			plan.goal_status = "UNREACHABLE"
			return
			
		plan.safety_goal = route.destination
		plan.has_safety_goal = true
		
	# 3. Avaliação do progresso estratégico.
	plan.goal_turns_before = goal_turns.get(
		actor.cell,
		-1
	)
	
	plan.selected = choose_goal_step(
		plan,
		candidates,
		goal_turns
	)
	
	plan.goal_step_changed = plan.selected != current
	plan.goal_turns_after = goal_turns.get(
		plan.selected.get_destination(),
		-1
	)
	
	# 4. Situação do objetivo após a decisão planejada.
	if plan.goal_turns_after < 0:
		plan.has_safety_goal = false
		plan.goal_status = "ROUTE_LOST_AFTER_STEP"
	elif plan.goal_turns_after == 0:
		plan.goal_status = "REACHED"
	elif plan.goal_turns_after < plan.goal_turns_before:
		plan.goal_status = "ADVANCING"
	else:
		plan.goal_status = "HOLDING_GOAL"

class StrategicPlan:
	var baseline: AIActionCandidate = null
	var selected: AIActionCandidate = null
	var intent: AIUnitMemory.StrategicIntent = AIUnitMemory.StrategicIntent.ENGAGE
	var tolerance: float = 0.0
	var continuing_safety: bool = false
	var has_safety_goal: bool = false
	var safety_goal: Vector2i = Vector2i(-1, -1)
	var goal_reused: bool = false
	var goal_status: String = "NOT_NEEDED"
	var goal_turns_before: int = -1
	var goal_turns_after: int = -1
	var goal_step_changed: bool = false
