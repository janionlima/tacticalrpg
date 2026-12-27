class_name TerrainType
extends Resource

@export_category("Identification")

@export var id: String = ""
@export var terrain_name: String = ""
@export_multiline var description: String = ""


@export_category("Movement")

@export var is_passable: bool = true

@export_range(1, 99)
var movement_cost: int = 1

@export_category("Visual")

@export var map_color: Color = Color("#729c59")
