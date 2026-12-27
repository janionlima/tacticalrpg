extends Node

const TERRAINS_DIRECTORY = "res://data/terrains/"

var terrains: Dictionary[String, TerrainType] = {}


func _ready() -> void:
	load_terrains()

func load_terrains() -> void:
	terrains.clear()
	
	load_terrains_from_directory(
		TERRAINS_DIRECTORY
	)
	
	print(
		"TerrainDatabase: ",
		get_terrain_count(),
		" terrenos carregados."
	)


func load_terrains_from_directory(
	directory_path: String
) -> void:
	
	var entries = ResourceLoader.list_directory(directory_path)
	entries.sort()
	
	for entry in entries:
		var full_path = directory_path.path_join(entry)
		
		if entry.ends_with("/"):
			load_terrains_from_directory(full_path)
			continue
			
		if not entry.ends_with(".tres"):
			continue
			
		var resource = ResourceLoader.load(full_path)
		
		if resource is TerrainType:
			register_terrain(resource)
		else:
			push_warning(
				"Recurso não reconhecido como terreno: "
				+ full_path
			)

func register_terrain(terrain: TerrainType) -> bool:
	if terrain == null:
		return false
	
	if terrain.id.strip_edges().is_empty():
		push_error("O terreno precisa possuir um ID.")
		return false
		
	if terrains.has(terrain.id):
		push_error("ID de terreno duplicado: " + terrain.id)
		return false
		
	if terrain.movement_cost <= 0:
		push_error(
			"Custo de movimentação inválido: "
			+ terrain.id
		)
		return false
		
	terrains[terrain.id] = terrain
	
	return true

func has_terrain(terrain_id: String) -> bool:
	return terrains.has(terrain_id)

func get_terrain(terrain_id: String) -> TerrainType:
	return terrains.get(terrain_id, null)

func get_terrain_count() -> int:
	return terrains.size()
