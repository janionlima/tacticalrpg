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

#Atributos básicos
var hp: int
var mp: int

var max_hp: int:
	get:
		return 10 + (get_attribute(ATTRIBUTE_VIT) * 2)

var max_mp: int:
	get:
		return get_attribute(ATTRIBUTE_MAG) * 2

#Estado durante a batalha
var has_moved: bool = false
var has_acted: bool = false
var is_alive: bool = true
var is_incapacitated: bool = false
var incapacitation_turns: int = 0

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

func get_attribute(attribute: String) -> int:
	if not base_attributes.has(attribute):
		push_error("Atributo inexistente: " + attribute)
		return 0
	
	return base_attributes[attribute] + progression_bonuses[attribute]
	

func take_damage(amount: int) -> int:
	if amount <= 0:
		return 0
	
	var actual_damage = mini(amount, hp)
	hp -= actual_damage
	
	return actual_damage

func heal(amount: int) -> int:
	if amount <= 0:
		return 0
	
	var missing_hp = max_hp - hp
	var actual_healing = mini(amount, missing_hp)
	
	hp += actual_healing
	
	return actual_healing

func restore_mp(amount: int) -> int:
	if amount <= 0:
		return 0
	
	var missing_mp = max_mp - mp
	var actual_restorarion = mini(amount, missing_mp)
	
	mp += actual_restorarion
	return actual_restorarion

func spend_mp(amount: int) -> bool:
	if amount <= 0:
		return false
	
	if mp < amount:
		return false
	
	mp -= amount
	return true

func get_accuracy() -> int:
	return 80 + (get_attribute(ATTRIBUTE_DEX) *2)

func get_evasion() -> int:
	return 5 + (get_attribute(ATTRIBUTE_SPD) *2)

func get_hit_chance(target: Unit) -> int:
	var chance = get_accuracy() - target.get_evasion()
	return clampi(chance, 5, 95)

func calculate_physical_damage(
	target: Unit,
	weapon_power: int = 0,
	class_power: int = 0
) -> int:
	var raw_damage = (
		get_attribute(ATTRIBUTE_STR)
		+ weapon_power
		+ class_power
		- target.get_attribute(ATTRIBUTE_DEF)
	)
	return maxi(0, raw_damage)

func has_speed_advantage(target: Unit) -> bool:
	var speed_difference = (
		get_attribute(ATTRIBUTE_SPD) 
		- target.get_attribute(ATTRIBUTE_SPD)
	)
	return speed_difference >= FOLLOW_UP_SPD_THRESHOLD
