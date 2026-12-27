class_name MovementSearchResult
extends RefCounted


var origin: Vector2i

var costs: Dictionary[Vector2i, int] = {}

var predecessors: Dictionary[Vector2i, Vector2i] = {}

var destinations: Array[Vector2i] = []


func is_reachable(coordinates: Vector2i) -> bool:
	return costs.has(coordinates)

func get_cost(coordinates: Vector2i) -> int:
	return costs.get(coordinates, -1)

func can_end_at(coordinates: Vector2i) -> bool:
	return destinations.has(coordinates)

func get_path_to(
	coordinates: Vector2i
) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	
	if not can_end_at(coordinates):
		return path
		
	if not costs.has(coordinates):
		return path
		
	var current: Vector2i = coordinates
	
	path.append(current)
	
	while current != origin:
		if not predecessors.has(current):
			return []
			
		var previous: Vector2i = predecessors[current]
		
		if not costs.has(previous):
			return []
			
		if costs[previous] >= costs[current]:
			return []
		current = previous
		
		path.append(current)
		
	path.reverse()
	
	return path
