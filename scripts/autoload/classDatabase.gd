extends Node

const CLASSES_DIRECTORY = "res://data/classes/"
var classes: Dictionary = {}

func register_class(unit_class: UnitClass) -> bool:
	if unit_class == null:
		push_error("Não é possível registrar uma classe nula")
		return false
	
	if unit_class.id.strip_edges().is_empty():
		push_error("A classe precisa possuir um ID.")
		return false
	
	if classes.has(unit_class.id):
		push_error("ID de classe duplicado: "+ unit_class.id)
		return false
	
	classes[unit_class.id] = unit_class
	return  true

func has_class(class_id: String) -> bool:
	return classes.has(class_id)

func get_unit_class(class_id: String) -> UnitClass:
	return classes.get(class_id, null)

func get_class_count() -> int:
	return classes.size()

func load_classes_from_directory(directory_path: String) -> void:
	var entries = ResourceLoader.list_directory(directory_path)
	entries.sort()
	
	for entry in entries:
		var full_path = directory_path.path_join(entry)
		
		if entry.ends_with("/"):
			load_classes_from_directory(full_path)
			continue
		
		if not entry.ends_with(".tres"):
			continue
		
		var resource = ResourceLoader.load(full_path)
		
		if resource is UnitClass:
			register_class(resource)
		else:
			push_warning("Recurso não reconhecido como UnitClass: " + full_path)

func load_classes() -> void:
	classes.clear()
	load_classes_from_directory(CLASSES_DIRECTORY)
	
	print("ClassDatabase: ", get_class_count(), " classes carregadas.")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	load_classes()
