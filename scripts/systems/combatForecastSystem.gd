class_name CombatForecastSystem
extends RefCounted

static func forecast_basic_attack(
	attacker: Unit,
	target: Unit,
	origin: Vector2i,
	attack_facing: FacingSystem.Direction,
	battle_grid: BattleGrid,
	counterattack_chance: int
) -> CombatForecast:
	if attacker == null or target == null or battle_grid == null:
		return null
		
	if not attacker.can_perform_basic_attack():
		return null
		
	if attacker.has_acted or not target.is_active():
		return null
		
	if not attacker.is_enemy_of(target):
		return null
	
	var validation := CombatGeometry.validate_basic_attack_geometry(
		attacker,
		origin,
		target.cell,
		battle_grid
	)
	
	if validation != CombatGeometry.AttackValidation.SUCCESS:
		return null
	
	var forecast := CombatForecast.new()
	
	# Classificação posicional
	forecast.attack_position = CombatGeometry.get_attack_position_at(
		origin,
		target.cell,
		target.facing
	)
	
	# Precisão do ataque inicial
	forecast.hit_chance = CombatGeometry.calculate_hit_chance_at(
		attacker,
		target,
		origin,
		target.cell,
		target.facing,
		attacker.get_weapon_damage_type(),
		battle_grid
	)
	
	var hit_probability := float(forecast.hit_chance) / 100.0
	
	# Dano potencial e esperado
	forecast.potential_damage = attacker.calculate_attack_damage(target)
	
	var applicable_damage := mini(
		forecast.potential_damage,
		target.hp
	)

	forecast.expected_damage = applicable_damage * hit_probability

	# Probabilidade de incapacitação
	if forecast.potential_damage >= target.hp:
		forecast.incapacitation_probability = hit_probability

	# Validação do contra-ataque
	if not CombatGeometry.is_counterattack_allowed_for_position(
		forecast.attack_position
	):
		return forecast

	if not target.can_perform_basic_attack():
		return forecast

	var counter_validation := CombatGeometry.validate_basic_attack_geometry(
		target,
		target.cell,
		origin,
		battle_grid
	)

	if counter_validation != CombatGeometry.AttackValidation.SUCCESS:
		return forecast

	forecast.counterattack_possible = true

	# Probabilidade de sobrevivência do defensor
	var survival_probability := (
		1.0 - forecast.incapacitation_probability
	)

	var base_counter_probability := (
		float(clampi(counterattack_chance, 0, 100)) / 100.0
	)

	forecast.counterattack_probability = (
		survival_probability * base_counter_probability
	)

	# Precisão da reação
	forecast.counterattack_hit_chance = (
		CombatGeometry.calculate_hit_chance_at(
			target,
			attacker,
			target.cell,
			origin,
			attack_facing,
			target.get_weapon_damage_type(),
			battle_grid
		)
	)

	# Dano da reação
	forecast.counterattack_damage = target.calculate_attack_damage(attacker)

	var applicable_counter_damage := mini(
		forecast.counterattack_damage,
		attacker.hp
	)

	var counter_hit_probability := (
		float(forecast.counterattack_hit_chance) / 100.0
	)

	forecast.expected_counterattack_damage = (
		applicable_counter_damage
		* forecast.counterattack_probability
		* counter_hit_probability
	)

	return forecast
