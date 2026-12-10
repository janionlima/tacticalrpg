extends Node

const SKILLS_DIRECTORY: String = "res://data/skills"

var _skills: Dictionary[String, Skill] = {}

func _ready() -> void:
	load_skills()

func load_skills() -> void:
	_skills.clear()
	load_skills_from_directory(SKILLS_DIRECTORY)
	print("Habilidades carregadas: ", get_skill_count())

func register_skill(skill: Skill) -> bool:
	if skill == null:
		return false
	
	if skill.id.is_empty():
		push_warning("Tentativa de registrar habilidade sem ID!")
		return false
		
	if _skills.has(skill.id):
		push_warning("ID de habilidade duplicado: " + skill.id)
		return false
	
	_skills[skill.id] = skill
	
	return true

func has_skill(skill_id: String) -> bool:
	return _skills.has(skill_id)

func get_skill(skill_id: String) -> Skill:
	return _skills.get(skill_id, null)

func get_skill_count() -> int:
	return _skills.size()

func load_skills_from_directory(directory_path: String) -> void:
	var entries = ResourceLoader.list_directory(directory_path)
	
	entries.sort()
	
	for entry in entries:
		var full_path = directory_path.path_join(entry)
		
		if entry.ends_with("/"):
			load_skills_from_directory(full_path)
			continue
		
		if not entry.ends_with(".tres"):
			continue
		
		var resource = ResourceLoader.load(full_path)
		
		if resource is Skill:
			register_skill(resource)
