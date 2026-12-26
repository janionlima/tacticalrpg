class_name Weapon
extends Item

enum WeaponCategory {
	SWORD,
	AXE,
	SPEAR,
	BOW,
	DAGGER,
	MACE,
	STAFF,
	WAND,
	GAUNTLET
}

enum DamageType {
	PHYSICAL,
	MAGICAL
}

@export var category: WeaponCategory = WeaponCategory.SWORD
@export var damage_type: DamageType = DamageType.PHYSICAL

@export var power: int = 0

@export var min_range: int = 1
@export var max_range: int = 1

@export var damage_scaling: Dictionary = {
	"STR": 1.0
}

@export_range(1,2) var hands_required: int = 1
@export_range(0,1) var accessory_slots_penalty: int = 0
