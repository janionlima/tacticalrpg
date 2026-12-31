class_name FacingSystem
extends RefCounted

enum Direction {
	NORTH,
	EAST,
	SOUTH,
	WEST
}

enum AttackPosition {
	NONE,
	FRONT,
	SIDE,
	REAR
}

static func get_direction_vector(
	direction: Direction
) -> Vector2i:
	match direction:
		Direction.NORTH:
			return Vector2i(0, -1)
		Direction.EAST:
			return Vector2i(1, 0)
		Direction.SOUTH:
			return Vector2i(0, 1)
		Direction.WEST:
			return Vector2i(-1, 0)
	return Vector2i.ZERO

static func get_direction_towards(
	origin: Vector2i,
	destination: Vector2i,
	current_direction: Direction
) -> Direction:
	var displacement := destination - origin
	
	if displacement == Vector2i.ZERO:
		return current_direction
		
	if absi(displacement.x) > absi(displacement.y):
		if displacement.x > 0:
			return Direction.EAST
		return Direction.WEST
		
	if absi(displacement.y) > absi(displacement.x):
		if displacement.y > 0:
			return Direction.SOUTH
			
		return Direction.NORTH
		
	# Deslocamento com componentes de mesma magnitude.
	var current_vector := get_direction_vector(
		current_direction
	)
	
	var horizontal := Vector2i(
		signi(displacement.x),
		0
	)
	
	var vertical := Vector2i(
		0,
		signi(displacement.y)
	)
	
	if current_vector == horizontal or current_vector == vertical:
		return current_direction
		
	if displacement.x > 0:
		return Direction.EAST
		
	return Direction.WEST

static func get_movement_facing(
	path: Array[Vector2i],
	current_direction: Direction
) -> Direction:
	if path.size() < 2:
		return current_direction
		
	var origin := path.front() as Vector2i
	var destination := path.back() as Vector2i
	
	var displacement := destination - origin
	
	if displacement == Vector2i.ZERO:
		return current_direction
		
	if absi(displacement.x) != absi(displacement.y):
		return get_direction_towards(
			origin,
			destination,
			current_direction
		)
		
	# Desempate pelo último passo compatível
	# com o deslocamento global.
	var horizontal := Vector2i(
		signi(displacement.x),
		0
	)
	var vertical := Vector2i(
		0,
		signi(displacement.y)
	)
	for i in range(path.size() - 1, 0, -1):
		var step := path[i] - path[i - 1]
		if step == horizontal or step == vertical:
			return get_direction_towards(
				Vector2i.ZERO,
				step,
				current_direction
			)
			
	return get_direction_towards(
		origin,
		destination,
		current_direction
	)

static func get_attack_position(
	attacker_cell: Vector2i,
	defender_cell: Vector2i,
	defender_direction: Vector2i
) -> AttackPosition:
	var offset := attacker_cell - defender_cell
	
	if offset == Vector2i.ZERO:
		return AttackPosition.NONE
	
	# Validação da direção cardinal
	if absi(defender_direction.x) + absi(defender_direction.y) != 1:
		return AttackPosition.NONE
	
	# Componente frontal
	var forward := (offset.x * defender_direction.x + offset.y * defender_direction.y)
	
	# Componente lateral
	var lateral := absi(
		offset.x * defender_direction.y - offset.y * defender_direction.x)
	
	# Setores laterais, incluindo diagonais exatas
	if absi(forward) <= lateral:
		return AttackPosition.SIDE
	if forward > 0:
		return AttackPosition.FRONT
	
	return AttackPosition.REAR
