class_name BattleCell
extends RefCounted

var coordinates: Vector2i
var terrain: TerrainType
var elevation: int = 0


func _init(
	p_coordinates: Vector2i,
	p_terrain: TerrainType,
	p_elevation: int = 0
) -> void:
	coordinates = p_coordinates
	terrain = p_terrain
	elevation = p_elevation
