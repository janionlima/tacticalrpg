class_name GridGeometry
extends RefCounted

static func manhattan_distance(
	a: Vector2i,
	b: Vector2i
) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)

static func chebyshev_distance(
	a: Vector2i,
	b: Vector2i
) -> int:
	return maxi(
		abs(a.x - b.x),
		abs(a.y - b.y)
	)

static func is_cell_inside_grid(
	cell: Vector2i,
	grid_size: Vector2i
) -> bool:
	return (
		cell.x >= 0 and cell.y >= 0
		and cell.x < grid_size.x
		and cell.y < grid_size.y
	)

static func get_diamond_cells(
	center: Vector2i,
	radius: int
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	
	for x in range(-radius, radius +1):
		for y in range(-radius, radius+1):
			var cell = center + Vector2i(x,y)
			
			if manhattan_distance(center, cell) <= radius:
				cells.append(cell)
	
	return cells

static func get_square_cells(
	center: Vector2i,
	radius: int
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	
	for x in range(-radius, radius +1):
		for y in range(-radius, radius +1):
			var cell = center + Vector2i(x,y)
			cells.append(cell)
	return cells

static func get_cross_cells(
	center: Vector2i,
	radius: int
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	
	cells.append(center)
	
	for distance in range(1, radius + 1):
		cells.append(center + Vector2i(distance, 0))
		cells.append(center + Vector2i(-distance, 0))
		cells.append(center + Vector2i(0, distance))
		cells.append(center + Vector2i(0, -distance))
	
	return cells

static func filter_cells_inside_grid(
	cells: Array[Vector2i],
	grid_size: Vector2i
) -> Array[Vector2i]:
	var valid_cells: Array[Vector2i] = []
	for cell in cells:
		if is_cell_inside_grid(cell, grid_size):
			valid_cells.append(cell)
	
	return valid_cells
