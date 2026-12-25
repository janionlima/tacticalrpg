extends Node

const STATUS_DIRECTORY: String = "res://data/status_effects"

var _statuses: Dictionary[String, StatusEffect] = {}

func _ready() -> void:
	load_statuses()

func load_statuses() -> void:
	_statuses.clear()
	load_statuses_from_directory(STATUS_DIRECTORY)
	
	print("StatusDatabase: ", get_status_count(), " status carregados.")

func register_status(status: StatusEffect) -> bool:
	if status == null:
		return false
	
	if status.id.is_empty():
		push_warning("Tentativa de registrar status sem ID!")
		return false
	
	if _statuses.has(status.id):
		push_warning("ID de status duplicado: " + status.id)
		return false
	
	_statuses[status.id] = status
	
	return true

func has_status(status_id: String) -> bool:
	return _statuses.has(status_id)

func get_status(status_id: String) -> StatusEffect:
	return _statuses.get(status_id, null)

func get_status_count() -> int:
	return _statuses.size()

func load_statuses_from_directory(directory_path: String) -> void:
	var entries = ResourceLoader.list_directory(directory_path)
	
	entries.sort()
	
	for entry in entries:
		var full_path = directory_path.path_join(entry)
		
		if entry.ends_with("/"):
			load_statuses_from_directory(full_path)
			continue
		
		if not entry.ends_with(".tres"):
			continue
		
		var resource = ResourceLoader.load(full_path)
		
		if resource is StatusEffect:
			register_status(resource)
