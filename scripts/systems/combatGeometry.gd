class_name CombatGeometry
extends RefCounted

enum AttackValidation {
	SUCCESS,
	INVALID_UNIT,
	INVALID_CELL,
	OUT_OF_RANGE,
	LINE_OF_SIGHT_BLOCKED,
	TRAJECTORY_BLOCKED,
	INVALID_TRAJECTORY,
	ELEVATION_BLOCKED
}

const ELEVATED_RANGED_BONUS: int = 1
const DEFAULT_MELEE_ELEVATION_LIMIT: int = 1
const ELEVATION_ACCURACY_MODIFIER: int = 5

const SIDE_ACCURACY_MODIFIER: int = 10
const REAR_ACCURACY_MODIFIER: int = 20

static func validate_basic_attack_geometry(
	attacker: Unit,
	origin: Vector2i,
	destination: Vector2i,
	battle_grid: BattleGrid
) -> AttackValidation:
	if attacker == null:
		return AttackValidation.INVALID_UNIT
		
	if battle_grid == null:
		return AttackValidation.INVALID_CELL
		
	if (
		not battle_grid.is_inside(origin)
		or not battle_grid.is_inside(destination)
	):
		return AttackValidation.INVALID_CELL
		
	var reach_validation := validate_weapon_reach(
		attacker,
		origin,
		destination,
		battle_grid
	)
	
	if reach_validation != AttackValidation.SUCCESS:
		return reach_validation
		
	var trajectory_type := (
		VisibilitySystem.TrajectoryType.NONE
	)
	
	var requires_line_of_sight: bool = true
	
	if attacker.has_equipped_weapon():
		trajectory_type = attacker.equipped_weapon.trajectory_type
		
		requires_line_of_sight = attacker.equipped_weapon.requires_line_of_sight
		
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
			return AttackValidation.SUCCESS
		VisibilitySystem.PathValidation.INVALID_CELL:
			return AttackValidation.INVALID_CELL
		VisibilitySystem.PathValidation.LINE_OF_SIGHT_BLOCKED:
			return AttackValidation.LINE_OF_SIGHT_BLOCKED
		VisibilitySystem.PathValidation.TRAJECTORY_BLOCKED:
			return AttackValidation.TRAJECTORY_BLOCKED
		
	return AttackValidation.INVALID_TRAJECTORY

static func validate_weapon_reach(
	attacker: Unit,
	origin: Vector2i,
	destination: Vector2i,
	battle_grid: BattleGrid
) -> AttackValidation:
	if attacker == null:
		return AttackValidation.INVALID_UNIT
		
	if battle_grid == null:
		return AttackValidation.INVALID_CELL
		
	if (
		not battle_grid.is_inside(origin)
		or not battle_grid.is_inside(destination)
	):
		return AttackValidation.INVALID_CELL
	
	var distance := GridGeometry.manhattan_distance(
		origin,
		destination
	)
	
	var min_range := attacker.get_min_attack_range()
	
	var max_range := get_effective_max_attack_range(
		attacker,
		origin,
		destination,
		battle_grid
	)
	
	if distance < min_range or distance > max_range:
		return AttackValidation.OUT_OF_RANGE
		
	var attack_mode := Weapon.AttackMode.MELEE
	
	var elevation_limit: int = (
		DEFAULT_MELEE_ELEVATION_LIMIT
	)
	
	if attacker.has_equipped_weapon():
		attack_mode = attacker.equipped_weapon.attack_mode
		
		elevation_limit = (
			attacker.equipped_weapon
			.max_melee_elevation_difference
		)
		
	if attack_mode == Weapon.AttackMode.MELEE:
		var origin_cell := battle_grid.get_cell(origin)
		var target_cell := battle_grid.get_cell(destination)
		
		var elevation_difference := absi(
			origin_cell.elevation - target_cell.elevation
		)
		
		if elevation_difference > elevation_limit:
			return AttackValidation.ELEVATION_BLOCKED
			
	return AttackValidation.SUCCESS

static func get_effective_max_attack_range(
	attacker: Unit,
	origin: Vector2i,
	destination: Vector2i,
	battle_grid: BattleGrid
) -> int:
	if attacker == null:
		return 0
		
	var max_range := attacker.get_max_attack_range()
	
	if battle_grid == null:
		return max_range
		
	if (
		not battle_grid.is_inside(origin)
		or not battle_grid.is_inside(destination)
	):
		return max_range
		
	if not attacker.has_equipped_weapon():
		return max_range
		
	var weapon := attacker.equipped_weapon
	
	if weapon.attack_mode != Weapon.AttackMode.RANGED:
		return max_range
		
	if weapon.damage_type != Weapon.DamageType.PHYSICAL:
		return max_range
		
	var origin_cell := battle_grid.get_cell(origin)
	var target_cell := battle_grid.get_cell(destination)
	
	if origin_cell.elevation > target_cell.elevation:
		max_range += ELEVATED_RANGED_BONUS
		
	return max_range

static func get_elevation_accuracy_modifier(
	origin: Vector2i,
	destination: Vector2i,
	battle_grid: BattleGrid,
	damage_type: Weapon.DamageType
) -> int:
	if damage_type != Weapon.DamageType.PHYSICAL:
		return 0
		
	if battle_grid == null:
		return 0
		
	if (
		not battle_grid.is_inside(origin)
		or not battle_grid.is_inside(destination)
	):
		return 0
		
	var origin_cell := battle_grid.get_cell(origin)
	var target_cell := battle_grid.get_cell(destination)
	
	if origin_cell.elevation > target_cell.elevation:
		return ELEVATION_ACCURACY_MODIFIER
		
	if origin_cell.elevation < target_cell.elevation:
		return -ELEVATION_ACCURACY_MODIFIER
		
	return 0

static func get_position_accuracy_modifier(
	attacker: Unit,
	target: Unit,
	damage_type: Weapon.DamageType
) -> int:
	return get_accuracy_modifier_for_position(
		get_attack_position(attacker, target),
		damage_type
	)

static func calculate_hit_chance(
	attacker: Unit,
	target: Unit,
	damage_type: Weapon.DamageType,
	battle_grid: BattleGrid,
	additional_modifier: int = 0
) -> int:
	return calculate_hit_chance_at(
		attacker,
		target,
		attacker.cell,
		target.cell,
		target.facing,
		damage_type,
		battle_grid,
		additional_modifier
	)

static func calculate_hit_chance_at(
	attacker: Unit,
	target: Unit,
	origin: Vector2i,
	destination: Vector2i,
	target_facing: FacingSystem.Direction,
	damage_type: Weapon.DamageType,
	battle_grid: BattleGrid,
	additional_modifier: int = 0
) -> int:
	var elevation_modifier := (
		get_elevation_accuracy_modifier(
			origin,
			destination,
			battle_grid,
			damage_type
		)
	)
	var attack_position := get_attack_position_at(
		origin,
		destination,
		target_facing
	)
	var position_modifier := (
		get_accuracy_modifier_for_position(
			attack_position,
			damage_type
		)
	)
	var total_modifier := (
		additional_modifier
		+ elevation_modifier
		+ position_modifier
	)
	return attacker.get_hit_chance(
		target,
		total_modifier
	)

static func get_attack_position(
	attacker: Unit,
	target: Unit
) -> FacingSystem.AttackPosition:
	if attacker == null or target == null:
		return FacingSystem.AttackPosition.NONE
	
	return get_attack_position_at(
		attacker.cell,
		target.cell,
		target.facing
	)

static func get_attack_position_at(
	origin: Vector2i,
	destination: Vector2i,
	target_facing: FacingSystem.Direction
) -> FacingSystem.AttackPosition:
	var target_direction := (
		FacingSystem.get_direction_vector(
			target_facing
		)
	)
	
	return FacingSystem.get_attack_position(
		origin,
		destination,
		target_direction
	)

static func is_counterattack_position_allowed(
	attacker: Unit,
	defender: Unit
) -> bool:
	return is_counterattack_allowed_for_position(
		get_attack_position(attacker, defender)
	)

static func is_counterattack_allowed_for_position(
	attack_position: FacingSystem.AttackPosition
) -> bool:
	return attack_position in [
		FacingSystem.AttackPosition.FRONT,
		FacingSystem.AttackPosition.SIDE
	]

static func get_accuracy_modifier_for_position(
	attack_position: FacingSystem.AttackPosition,
	damage_type: Weapon.DamageType
) -> int:
	if damage_type != Weapon.DamageType.PHYSICAL:
		return 0
		
	match attack_position:
		FacingSystem.AttackPosition.SIDE:
			return SIDE_ACCURACY_MODIFIER
		FacingSystem.AttackPosition.REAR:
			return REAR_ACCURACY_MODIFIER
	return 0
