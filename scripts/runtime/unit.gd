class_name Unit
extends RefCounted

#identificação
var id: String
var unit_name: String
var team: int

#Chaves padronizadas dos atributos
const ATTRIBUTE_STR = "STR"
const ATTRIBUTE_MAG = "MAG"
const ATTRIBUTE_VIT = "VIT"
const ATTRIBUTE_DEF = "DEF"
const ATTRIBUTE_RES = "RES"
const ATTRIBUTE_DEX = "DEX"
const ATTRIBUTE_SPD = "SPD"

const FOLLOW_UP_SPD_THRESHOLD = 4
const BASE_ACCESSORY_SLOTS = 2
const DEFAULT_MOVEMENT_RANGE: int = 3
const INCAPACITATION_LIMIT = 3
const DAMAGE_TYPE_UNTYPED: int = -1

#Atributos primários
var base_attributes: Dictionary = {
	ATTRIBUTE_STR: 5,
	ATTRIBUTE_MAG: 5,
	ATTRIBUTE_VIT: 5,
	ATTRIBUTE_DEF: 5,
	ATTRIBUTE_RES: 5,
	ATTRIBUTE_DEX: 5,
	ATTRIBUTE_SPD: 5
}

#Bônus acumulados pela progressão
var progression_bonuses: Dictionary = {
	ATTRIBUTE_STR: 0,
	ATTRIBUTE_MAG: 0,
	ATTRIBUTE_VIT: 0,
	ATTRIBUTE_DEF: 0,
	ATTRIBUTE_RES: 0,
	ATTRIBUTE_DEX: 0,
	ATTRIBUTE_SPD: 0
}

#posição no tabuleiro
var cell: Vector2i
var facing: FacingSystem.Direction = FacingSystem.Direction.SOUTH

#Atributos básicos
var hp: int
var mp: int

#Classe
var current_class: UnitClass = null

#Progressão
var experience: int = 0
var class_levels: Dictionary[String, int] = {}

var max_hp: int:
	get:
		return 10 + (get_attribute(ATTRIBUTE_VIT, false) * 2)

var max_mp: int:
	get:
		return get_attribute(ATTRIBUTE_MAG, false) * 2

#Estado durante a batalha
var has_moved: bool = false
var has_acted: bool = false
var is_alive: bool = true
var is_incapacitated: bool = false
var incapacitation_turns: int = 0

var _active_statuses: Dictionary[String, StatusEffectInstance] = {}

#Equipamento
var equipped_weapon: Weapon = null
var equipped_accessories: Array[Accessory] = []

var global_level: int:
	get:
		var total: int = 0
		for level in class_levels.values():
			total += level
		return total

var learned_skills: Array[String] = []

# Perfil comportamental da IA
var ai_profile: AIBehaviorProfile = null

#Construtor
func _init(
	unit_id: String,
	unit_name_value: String,
	unit_team: int,
	initial_cell: Vector2i,	
	initial_attributes: Dictionary = {},
	initial_hp: int = -1,
	initial_mp: int = -1
	) -> void:
		id = unit_id
		unit_name = unit_name_value
		team = unit_team
		cell = initial_cell
		
		for attribute in initial_attributes:
			if base_attributes.has(attribute):
				base_attributes[attribute] = initial_attributes[attribute]
			else:
				push_error("Atributo inicial inexistente: " + str(attribute))
		
		hp = max_hp if initial_hp < 0 else clamp(initial_hp, 0, max_hp)
		mp = max_mp if initial_mp < 0 else clamp(initial_mp, 0, max_mp)

func get_attribute(
	attribute: String,
	include_status_modifiers: bool = true
) -> int:
	if not base_attributes.has(attribute):
		push_error("Atributo inexistente: " + attribute)
		return 0
	
	var total: int = ( 
		base_attributes[attribute] 
		+ progression_bonuses[attribute]
		+ get_equipment_bonus(attribute)
	)
	
	if include_status_modifiers:
		total += get_status_attribute_modifier(attribute)
	
	return maxi(0, total)

func take_damage(
	amount: int,
	damage_type: int = DAMAGE_TYPE_UNTYPED
) -> int:

	if amount <= 0 or not is_active():
		return 0

	var actual_damage = mini(amount, hp)
	hp -= actual_damage

	if actual_damage > 0:
		_process_status_removal_on_damage(damage_type)

	if hp == 0:
		_incapacitated()

	return actual_damage

func heal(amount: int) -> int:
	if amount <= 0:
		return 0
	
	var missing_hp = max_hp - hp
	var actual_healing = mini(amount, missing_hp)
	
	hp += actual_healing
	
	return actual_healing

func revive(amount: int) -> int:
	if not is_alive:
		return 0
	
	if not is_incapacitated:
		return 0
	
	if amount <= 0:
		return 0
	
	var restored_hp = heal(amount)
	
	if restored_hp <= 0:
		return 0
	
	is_incapacitated = false
	incapacitation_turns = 0
	return restored_hp

func synchronize_resources(previous_max_hp: int,previous_max_mp: int) -> void:
	if hp > 0 and hp == previous_max_hp:
		hp = max_hp
	
	if mp == previous_max_mp:
		mp = max_mp
	
	hp = clampi(hp, 0, max_hp)
	mp = clampi(mp, 0, max_mp)

func restore_mp(amount: int) -> int:
	if amount <= 0:
		return 0
	
	var missing_mp = max_mp - mp
	var actual_restorarion = mini(amount, missing_mp)
	
	mp += actual_restorarion
	return actual_restorarion

func spend_mp(amount: int) -> bool:
	if amount < 0:
		return false
	
	if mp < amount:
		return false
	
	mp -= amount
	
	return true

func get_accuracy() -> int:
	return 80 + (get_attribute(ATTRIBUTE_DEX) *2)

func get_evasion() -> int:
	return 5 + (get_attribute(ATTRIBUTE_SPD) *2)

func get_hit_chance(
	target: Unit,
	accuracy_modifier: int = 0
) -> int:
	var chance := get_accuracy() - target.get_evasion() + accuracy_modifier
	
	return clampi(chance, 5, 95)

func calculate_attack_damage(target: Unit) -> int:
	var defensive_attribute = get_target_defensive_attribute()
	
	var raw_damage = (
		get_offensive_attribute_power()
		+ get_weapon_power()
		+ get_class_attack_power()
		- target.get_attribute(defensive_attribute)
	)
	return maxi(0, raw_damage)

func has_speed_advantage(target: Unit) -> bool:
	var speed_difference = (
		get_attribute(ATTRIBUTE_SPD) 
		- target.get_attribute(ATTRIBUTE_SPD)
	)
	return speed_difference >= FOLLOW_UP_SPD_THRESHOLD

func get_max_accessory_slots() -> int:
	if equipped_weapon == null:
		return BASE_ACCESSORY_SLOTS
	
	return maxi(
		0,
		BASE_ACCESSORY_SLOTS - equipped_weapon.accessory_slots_penalty
	)

func get_available_accessory_slots() -> int:
	return maxi(
		0,
		get_max_accessory_slots() - equipped_accessories.size()
	)

func get_free_hands() -> int:
	var occupied_hands: int = 0
	
	if equipped_weapon != null:
		occupied_hands += equipped_weapon.hands_required
	
	if has_equipped_shield():
		occupied_hands += 1
	
	return maxi(0, 2 - occupied_hands)

func has_equipped_shield() -> bool:
	for accessory in equipped_accessories:
		if accessory.category == Accessory.AccessoryCategory.SHIELD:
			return true
	
	return false

func get_accessories_to_remove(weapon: Weapon) -> Array[Accessory]:
	var remaining_acessories: Array[Accessory] = equipped_accessories.duplicate()
	var accessories_to_remove: Array[Accessory] = []
	
	var max_slots: int = BASE_ACCESSORY_SLOTS
	
	if weapon != null:
		max_slots = maxi(
			0,
			BASE_ACCESSORY_SLOTS - weapon.accessory_slots_penalty
		)
		
		if weapon.hands_required == 2:
			for accessory in equipped_accessories:
				if accessory.category == Accessory.AccessoryCategory.SHIELD:
					accessories_to_remove.append(accessory)
					remaining_acessories.erase(accessory)
	
	while remaining_acessories.size() > max_slots:
		accessories_to_remove.append(
			remaining_acessories.pop_back()
		)
	
	return accessories_to_remove

func can_equip_accessory(accessory: Accessory) -> bool:
	if not is_accessory_alowed_by_class(accessory):
		return false
	
	if get_available_accessory_slots() <= 0:
		return false
	
	if accessory.category == Accessory.AccessoryCategory.SHIELD:
		if has_equipped_shield():
			return false
		
		if get_free_hands() <= 0:
			return false
	
	return true

func equip_accessory(item_id: String, inventory: Inventory) -> bool:
	if inventory == null:
		return false
	
	var accessory = ItemDatabase.get_item(item_id) as Accessory
	
	if not can_equip_accessory(accessory):
		return false
	
	if not inventory.remove_item(item_id):
		return false
	
	var previous_max_hp = max_hp
	var previous_max_mp = max_mp
	
	equipped_accessories.append(accessory)
	synchronize_resources(previous_max_hp, previous_max_mp)
	
	return true

func unequip_accessory(index: int, inventory: Inventory, sync_resources: bool = true) -> bool:
	if inventory == null:
		return false
	
	if index < 0 or index >= equipped_accessories.size():
		return false
	
	var accessory = equipped_accessories[index]
	
	if not inventory.add_item(accessory.id):
		return false
	
	var previous_max_hp = max_hp
	var previous_max_mp = max_mp
	
	equipped_accessories.remove_at(index)
	if sync_resources: synchronize_resources(previous_max_hp, previous_max_mp)
	
	return true

func unequip_weapon(inventory: Inventory) -> bool:
	if inventory == null:
		return false
	
	if equipped_weapon == null:
		return false
	
	if not inventory.add_item(equipped_weapon.id):
		return false
	
	equipped_weapon = null
	
	return true

func equip_weapon(item_id: String, inventory: Inventory) -> bool:
	if inventory == null:
		return false
	
	var weapon = ItemDatabase.get_item(item_id) as Weapon
	
	if not is_weapon_allowed_by_class(weapon):
		return false
	
	if equipped_weapon == weapon:
		return true
	
	if not inventory.has_item(item_id):
		return false
	
	var accessories_to_remove = get_accessories_to_remove(weapon)
	
	#validar os itens que retornarão ao inventário
	if equipped_weapon != null:
		if not ItemDatabase.has_item(equipped_weapon.id):
			return false
		
	for accessory in accessories_to_remove:
		if not ItemDatabase.has_item(accessory.id):
			return false
		
	var previous_max_hp = max_hp
	var previous_max_mp = max_mp
	
	#Retirar a nova arma do inventário
	if not inventory.remove_item(item_id):
		return false
		
	#Devolver a arma anterior
	if equipped_weapon != null:
		unequip_weapon(inventory)
	
	#Devolver os acessórios incompatíveis
	for accessory in accessories_to_remove:
		var index = equipped_accessories.rfind(accessory)
		unequip_accessory(index, inventory, false)
	
	equipped_weapon = weapon
	synchronize_resources(previous_max_hp, previous_max_mp)
	
	return true

func has_equipped_weapon() -> bool:
	return equipped_weapon != null

func get_weapon_display_name() -> String:
	if not has_equipped_weapon():
		return "Desarmado"
	
	return equipped_weapon.item_name

func get_weapon_id() -> String:
	if not has_equipped_weapon():
		return ""
	return equipped_weapon.id


func get_equipment_bonus(attribute: String) -> int:
	var total_bonus: int = 0
	
	for accessory in equipped_accessories:
		total_bonus += accessory.get_attribute_bonus(attribute)
	
	return total_bonus

func get_weapon_power() -> int:
	if not has_equipped_weapon():	
		return 0
	return equipped_weapon.power

func get_offensive_attribute_power() -> int:
	if not has_equipped_weapon():
		return get_attribute(ATTRIBUTE_STR)
	
	var total_power: float = 0.0
	for attribute in equipped_weapon.damage_scaling:
		var scaling: float = equipped_weapon.damage_scaling[attribute]
		total_power += get_attribute(attribute) * scaling
	
	return floori(total_power)

func get_weapon_damage_type() -> Weapon.DamageType:
	if not has_equipped_weapon():
		return Weapon.DamageType.PHYSICAL
		
	return equipped_weapon.damage_type

func get_target_defensive_attribute() -> String:
	match get_weapon_damage_type():
		Weapon.DamageType.MAGICAL:
			return ATTRIBUTE_RES
		_:
			return ATTRIBUTE_DEF

func get_min_attack_range()-> int:
	if not has_equipped_weapon():
		return 1
	return equipped_weapon.min_range

func get_max_attack_range() -> int:
	if not has_equipped_weapon():
		return 1
	return equipped_weapon.max_range

func is_Attack_range_valid(distance: int) -> bool:
	return (
		distance >= get_min_attack_range() 
		and distance <= get_max_attack_range()
	)

func set_initial_class(class_id: String) -> bool:
	if current_class != null:
		return false
	
	var unit_class = ClassDatabase.get_unit_class(class_id)
	
	if unit_class == null:
		return false
	
	var previous_max_hp: int = max_hp
	var previous_max_mp: int = max_mp
	
	current_class = unit_class
	class_levels[class_id] = 1
	_apply_class_level_rewards(1)
	
	synchronize_resources(previous_max_hp, previous_max_mp)
	
	return true

func has_class() -> bool:
	return current_class != null

func get_class_id() -> String:
	if not has_class():
		return ""
	
	return current_class.id

func get_class_display_name() -> String:
	if not has_class():
		return "Sem classe"
	
	return current_class.class_name_display

func get_class_attack_power() -> int:
	if not has_class():
		return 0
	return current_class.attack_power

func is_weapon_allowed_by_class(weapon: Weapon) -> bool:
	if weapon == null:
		return false
	
	if not has_class():
		return true
	
	return current_class.can_equip_weapon_category(weapon.category)

func is_accessory_alowed_by_class(accessory: Accessory) -> bool:
	if accessory == null:
		return false
	
	if not has_class():
		return true
	
	return current_class.can_equip_accessory_category(accessory.category)

func get_movement_range() -> int:
	if not has_class():
		return DEFAULT_MOVEMENT_RANGE
	
	return current_class.movement_range

func get_class_level(class_id: String) -> int:
	return class_levels.get(class_id, 0)

func get_current_class_level() -> int:
	if not has_class():
		return 0
	
	return get_class_level(get_class_id())

func get_required_experience() -> int:
	return ExperienceSystem.get_required_experience(global_level)

func get_remaining_experience() -> int:
	return maxi(0, get_required_experience() - experience)

func _level_up() -> void:
	var previous_max_hp: int = max_hp
	var previous_max_mp: int = max_mp
	
	var class_id = get_class_id()
	class_levels[class_id] = get_current_class_level() +1
	_apply_class_level_rewards(get_current_class_level())
	_synchronize_progression_resources(previous_max_hp, previous_max_mp)

func gain_experience(amount: int) -> int:
	if amount <= 0:
		return 0
	
	if not has_class():
		return 0
	
	var required_xp: int = get_required_experience()
	
	if required_xp <= 0:
		return 0
	
	experience += amount
	
	var levels_gained: int = 0
	
	while required_xp > 0 and experience >= required_xp:
		experience -= required_xp
		_level_up()
		levels_gained += 1
		required_xp = get_required_experience()
	
	return levels_gained

func _apply_class_level_bonuses(level: int) -> void:
	if not has_class():
		return
	
	var level_data = current_class.get_level_data(level)
	
	if level_data == null:
		return
	
	for attribute in level_data.attribute_bonuses:
		if not progression_bonuses.has(attribute):
			push_warning("Atributo de progressão inválido: " + attribute)
			continue
		
		progression_bonuses[attribute] += (
			level_data.get_attribute_bonus(attribute)
		)

func _synchronize_progression_resources(
	previous_max_hp: int,
	previous_max_mp: int
)-> void:
	var hp_difference: int = max_hp - previous_max_hp
	var mp_difference: int = max_mp - previous_max_mp
	
	if hp > 0:
		hp += hp_difference
	
	mp += mp_difference
	
	hp = clampi(hp, 0, max_hp)
	mp = clampi(mp, 0, max_mp)

func has_learned_skill(skill_id: String) -> bool:
	return learned_skills.has(skill_id)

func _learn_skill(skill_id: String) -> bool:
	if not SkillDatabase.has_skill(skill_id):
		push_warning("Habilidade inexistente: " + skill_id)
		return false
	
	if has_learned_skill(skill_id):
		return false
	
	learned_skills.append(skill_id)
	
	var skill = SkillDatabase.get_skill(skill_id)
	print(unit_name, " aprendeu permanentemente ", skill.skill_name, "!")
	
	return true

func _apply_class_level_skills(level: int) -> void:
	if not has_class():
		return
	
	var level_data = current_class.get_level_data(level)
	
	if level_data == null:
		return
	
	for skill_id in level_data.learned_skill_ids:
		_learn_skill(skill_id)

func _apply_class_level_rewards(level: int) -> void:
	_apply_class_level_bonuses(level)
	_apply_class_level_skills(level)

func get_unlocked_skill_ids() -> Array[String]:
	if not has_class():
		return []
	
	return current_class.get_unlocked_skills_ids(
		get_current_class_level()
	)

func get_learned_skill_ids() -> Array[String]:
	return learned_skills.duplicate()

func get_accessible_skill_ids() -> Array[String]:
	var skill_ids: Array[String] = get_learned_skill_ids()
	
	for skill_id in get_unlocked_skill_ids():
		if not SkillDatabase.has_skill(skill_id):
			continue
		if not skill_ids.has(skill_id):
			skill_ids.append(skill_id)
	
	return skill_ids

func has_access_to_skill(skill_id: String) -> bool:
	return get_accessible_skill_ids().has(skill_id)

func is_active() -> bool:
	return(is_alive and not is_incapacitated and hp > 0)

func _incapacitated() -> void:
	if not is_alive or is_incapacitated:
		return
	
	hp = 0
	is_incapacitated = true
	incapacitation_turns = INCAPACITATION_LIMIT
	_process_statuses_on_incapacitation()
	
func is_ally_of(other: Unit) -> bool:
	if other == null:
		return false
	
	return team == other.team

func is_enemy_of(other: Unit) -> bool:
	if other == null:
		return false
	
	if team == 2 and other.team == 2:
		return false
	
	return team != other.team

func has_status(status_id: String) -> bool:
	return _active_statuses.has(status_id)

func get_status_instance(status_id: String) -> StatusEffectInstance:
	return _active_statuses.get(status_id, null)
	
func get_active_statuses() -> Array[StatusEffectInstance]:
	var result: Array[StatusEffectInstance] = []
	result.assign(_active_statuses.values())
	return result

func add_status_instance(instance: StatusEffectInstance) -> bool:
	if instance == null:
		return false
	
	if instance.status == null:
		return false
	
	var status_id : String = instance.status.id
	
	if status_id.is_empty():
		return false
	
	if has_status(status_id):
		return false
	
	if instance.is_expired():
		return false
	
	_active_statuses[status_id] = instance
	
	return true

func remove_status_instance(status_id: String) -> bool:
	return _active_statuses.erase(status_id)

func get_status_count() -> int:
	return _active_statuses.size()

func clear_statuses() -> void:
	_active_statuses.clear()

func get_status_attribute_modifier(attribute: String) -> int:
	var total: int = 0
	
	if not is_alive or is_incapacitated:
		return total
	
	for instance in get_active_statuses():
		if instance.is_expired():
			continue
		
		var modifier: int  = instance.status.attribute_modifiers.get(
			attribute,
			0
		)
		
		total += modifier * instance.stack_count
	
	return total

func _process_statuses_on_incapacitation() -> void:
	for instance in get_active_statuses():
		if instance.status.persists_on_incapacitation:
			instance.counts_down_this_turn = false
		else:
			remove_status_instance(instance.status.id)
	
func has_action_restriction(restriction: int) -> bool:
	if not is_active():
		return false

	for instance in get_active_statuses():
		if instance.is_expired():
			continue

		if (instance.status.action_restrictions & restriction) != 0:
			return true

	return false

func can_perform_movement() -> bool:
	return(
		is_active() and not has_action_restriction(StatusEffect.ActionRestriction.MOVEMENT)
	)

func can_perform_basic_attack() -> bool:
	return(
		is_active() and not has_action_restriction(StatusEffect.ActionRestriction.BASIC_ATTACK)
	)
	
func _process_status_removal_on_damage(
	damage_type: int
) -> void:

	var triggers: int = (
		StatusEffect.RemovalTrigger.ON_ANY_DAMAGE
	)

	match damage_type:
		Weapon.DamageType.PHYSICAL:
			triggers |= (
				StatusEffect.RemovalTrigger.ON_PHYSICAL_DAMAGE
			)

		Weapon.DamageType.MAGICAL:
			triggers |= (
				StatusEffect.RemovalTrigger.ON_MAGICAL_DAMAGE
			)

	for instance in get_active_statuses():
		if instance.is_expired():
			continue

		if (instance.status.removal_triggers & triggers) != 0:
			remove_status_instance(instance.status.id)

func face_cell(destination: Vector2i) -> void:
	facing = FacingSystem.get_direction_towards(
		cell,
		destination,
		facing
	)

func face_movement_path(
	path: Array[Vector2i]
) -> void:
	facing = FacingSystem.get_movement_facing(
		path,
		facing
	)
