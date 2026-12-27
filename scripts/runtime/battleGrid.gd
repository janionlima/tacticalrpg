class_name BattleGrid
extends RefCounted


var size: Vector2i
var cells: Dictionary[Vector2i, BattleCell] = {}


func _init(
	p_size: Vector2i,
	default_terrain: TerrainType
) -> void:
	if p_size.x <= 0 or p_size.y <= 0:
		push_error("Dimensões inválidas para BattleGrid!")
		return
	
	if default_terrain == null:
		push_error("Terreno padrão inválido!")
		return
	
	size = p_size
	
	for y in range(size.y):
		for x in range(size.x):
			var coordinates := Vector2i(x, y)
			
			cells[coordinates] = BattleCell.new(
				coordinates,
				default_terrain
			)


func is_inside(coordinates: Vector2i) -> bool:
	return (
		coordinates.x >= 0
		and coordinates.y >= 0
		and coordinates.x < size.x
		and coordinates.y < size.y
	)


func get_cell(coordinates: Vector2i) -> BattleCell:
	return cells.get(coordinates)


func get_cell_count() -> int:
	return cells.size()


func set_terrain(
	coordinates: Vector2i,
	terrain: TerrainType
) -> bool:
	var cell := get_cell(coordinates)
	
	if cell == null or terrain == null:
		return false
	
	cell.terrain = terrain
	
	return true


func set_elevation(
	coordinates: Vector2i,
	elevation: int
) -> bool:
	var cell := get_cell(coordinates)
	
	if cell == null:
		return false
	
	cell.elevation = elevation
	
	return true
