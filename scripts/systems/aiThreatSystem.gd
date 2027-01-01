class_name AIThreatSystem
extends RefCounted

class ThreatMovementCache:
	var results: Dictionary[Unit, MovementSearchResult] = {}

static func can_threaten_position(
	attacker: Unit,
	attack_origin: Vector2i,
	target_position: Vector2i,
	battle_grid: BattleGrid
) -> bool:
	if attacker == null or battle_grid == null:
		return false
		
	if not attacker.can_perform_basic_attack():
		return false
		
	if attack_origin == target_position:
		return false
		
	var validation := (
		CombatGeometry.validate_basic_attack_geometry(
			attacker,
			attack_origin,
			target_position,
			battle_grid
		)
	)
	
	return validation == CombatGeometry.AttackValidation.SUCCESS

static func get_immediate_threats(
	defender: Unit,
	position: Vector2i,
	battle_grid: BattleGrid,
	units: Array[Unit],
	threat_team: int
) -> Array[Unit]:
	var threats: Array[Unit] = []
	
	if defender == null or battle_grid == null:
		return threats
		
	if not defender.is_active():
		return threats
		
	if not battle_grid.is_inside(position):
		return threats
		
	for attacker in units:
		if attacker == null or attacker == defender:
			continue
			
		if not attacker.is_active():
			continue
			
		if attacker.team != threat_team:
			continue
			
		if not attacker.is_enemy_of(defender):
			continue
			
		if not can_threaten_position(
			attacker,
			attacker.cell,
			position,
			battle_grid
		):
			continue
			
		if not threats.has(attacker):
			threats.append(attacker)
			
	return threats

static func get_potential_attack_positions(
	attacker: Unit,
	defender: Unit,
	target_position: Vector2i,
	battle_grid: BattleGrid,
	units: Array[Unit],
	position_overrides: Dictionary[Unit, Vector2i] = {},
	movement_cache: ThreatMovementCache = null
) -> Array[Vector2i]:
	var attack_positions: Array[Vector2i] = []
	
	if attacker == null or defender == null:
		return attack_positions
		
	if battle_grid == null:
		return attack_positions
		
	if attacker == defender:
		return attack_positions
		
	if not defender.is_active():
		return attack_positions
		
	if not attacker.can_perform_basic_attack():
		return attack_positions
		
	if not attacker.is_enemy_of(defender):
		return attack_positions
		
	if not MovementSystem.can_end_movement(
		defender,
		target_position,
		battle_grid,
		units,
		position_overrides
	):
		return attack_positions
		
	# Verificação de ataque sem movimento.
	if can_threaten_position(
		attacker,
		attacker.cell,
		target_position,
		battle_grid
	):
		attack_positions.append(attacker.cell)
		
	if not attacker.can_perform_movement():
		return attack_positions
		
	
	var movement_result: MovementSearchResult = null
	
	if movement_cache != null and movement_cache.results.has(attacker):
		movement_result = movement_cache.results[attacker]
	else:
		var simulated_positions: Dictionary[Unit, Vector2i] = {}
		simulated_positions.assign(position_overrides)
		simulated_positions[defender] = target_position
	
		movement_result = MovementSystem.calculate_reachable_cells(
			attacker,
			attacker.get_movement_range(),
			battle_grid,
			units,
			simulated_positions
		)
		
		if movement_cache != null:
			movement_cache.results[attacker] = movement_result
	
	for destination in movement_result.destinations:
		if can_threaten_position(
			attacker,
			destination,
			target_position,
			battle_grid
		):
			attack_positions.append(destination)
			
	return attack_positions
	
static func get_potential_threats(
	defender: Unit,
	position: Vector2i,
	battle_grid: BattleGrid,
	units: Array[Unit],
	threat_team: int
) -> Array[Unit]:
	var threats: Array[Unit] = []
	
	if defender == null or battle_grid == null:
		return threats
		
	if not defender.is_active():
		return threats
		
	if not battle_grid.is_inside(position):
		return threats
		
	for attacker in units:
		if attacker == null or attacker == defender:
			continue
			
		if attacker.team != threat_team:
			continue
			
		var attack_positions := get_potential_attack_positions(
			attacker,
			defender,
			position,
			battle_grid,
			units
		)
		
		if not attack_positions.is_empty():
			if not threats.has(attacker):
				threats.append(attacker)
				
	return threats

static func _get_highest_hit_chance(
	attacker: Unit,
	defender: Unit,
	attack_positions: Array[Vector2i],
	defender_position: Vector2i,
	defender_facing: FacingSystem.Direction,
	battle_grid: BattleGrid,
	forecast: AIExposureForecast
) -> int:
	var highest_chance: int = 0
	
	for attack_position in attack_positions:
		var hit_chance := CombatGeometry.calculate_hit_chance_at(
			attacker,
			defender,
			attack_position,
			defender_position,
			defender_facing,
			attacker.get_weapon_damage_type(),
			battle_grid
		)
		
		if hit_chance > highest_chance:
			highest_chance = hit_chance
			forecast.best_attack_positions[attacker.id] = (
				attack_position
			)
			
	return highest_chance

static func _accumulate_damage_probability(
	distribution: Dictionary[int, float],
	potential_damage: int,
	hit_probability: float,
	hp_limit: int
) -> Dictionary[int, float]:
	var updated_distribution: Dictionary[int, float] = {}
	
	for accumulated_damage in distribution:
		var probability: float = distribution[accumulated_damage]
		
		var miss_probability := (
			probability * (1.0 - hit_probability)
		)
		
		var success_probability := (
			probability * hit_probability
		)
		
		# Possibilidade de erro.
		updated_distribution[accumulated_damage] = (
			updated_distribution.get(accumulated_damage, 0.0)
			+ miss_probability
		)
		
		# Possibilidade de acerto.
		var new_damage := mini(
			accumulated_damage + potential_damage,
			hp_limit
		)
		
		updated_distribution[new_damage] = (
			updated_distribution.get(new_damage, 0.0)
			+ success_probability
		)
		
	return updated_distribution

static func forecast_exposure(
	defender: Unit,
	position: Vector2i,
	facing: FacingSystem.Direction,
	battle_grid: BattleGrid,
	units: Array[Unit],
	threat_team: int,
	distribute_threats: bool = false,
	movement_cache: ThreatMovementCache = null
) -> AIExposureForecast:
	if defender == null or battle_grid == null:
		return null
		
	if not defender.is_active():
		return null
		
	if not MovementSystem.can_end_movement(
		defender,
		position,
		battle_grid,
		units
	):
		return null
		
	var forecast := AIExposureForecast.new()
	
	var distribution: Dictionary[int, float] = {
		0: 1.0
	}
	
	var processed_attackers: Array[Unit] = []
	
	var initial_overrides: Dictionary[Unit, Vector2i] = {}
	
	for attacker in units:
		if attacker == null or attacker == defender:
			continue
			
		if attacker.team != threat_team:
			continue
			
		if processed_attackers.has(attacker):
			continue
			
		var attack_positions := get_potential_attack_positions(
			attacker,
			defender,
			position,
			battle_grid,
			units,
			initial_overrides,
			movement_cache
		)
		
		if attack_positions.is_empty():
			continue
			
		processed_attackers.append(attacker)
		
		var hit_chance := _get_highest_hit_chance(
			attacker,
			defender,
			attack_positions,
			position,
			facing,
			battle_grid,
			forecast
		)
		
		var potential_damage := attacker.calculate_attack_damage(
			defender
		)
		
		forecast.threat_count += 1
		
		forecast.hit_chances[attacker.id] = hit_chance
		forecast.potential_damages[attacker.id] = potential_damage
		
		forecast.maximum_damage = mini(
			forecast.maximum_damage + potential_damage,
			defender.hp
		)
		
		var hit_probability := float(hit_chance) / 100.0

		if distribute_threats:
			var selection_probability := (
				estimate_target_selection_probability(
					attacker,
					defender,
					position,
					battle_grid,
					units,
					movement_cache
				)
			)
			hit_probability *= selection_probability
			
		distribution = _accumulate_damage_probability(
			distribution,
			potential_damage,
			hit_probability,
			defender.hp
		)
		
	for accumulated_damage in distribution:
		var probability: float = distribution[accumulated_damage]
		
		forecast.expected_damage += (
			float(accumulated_damage) * probability
		)
		
	forecast.incapacitation_probability = clampf(
		distribution.get(defender.hp, 0.0),
		0.0,
		1.0
	)
	return forecast

static func estimate_target_selection_probability(
	attacker: Unit,
	defender: Unit,
	defender_position: Vector2i,
	battle_grid: BattleGrid,
	units: Array[Unit],
	movement_cache: ThreatMovementCache = null
) -> float:
	var target_count: int = 1
	
	var position_overrides: Dictionary[Unit, Vector2i] = {}
	position_overrides[defender] = defender_position
	
	for alternative in units:
		if alternative == null or alternative == defender:
			continue
			
		if alternative.team != defender.team:
			continue
			
		if not alternative.is_active():
			continue
			
		if attacker.calculate_attack_damage(alternative) <= 0:
			continue
			
		var attack_positions := get_potential_attack_positions(
			attacker,
			alternative,
			alternative.cell,
			battle_grid,
			units,
			position_overrides,
			movement_cache
		)
		
		if not attack_positions.is_empty():
			target_count += 1
			
	return 1.0 / float(target_count)
