class_name UnitClass
extends Resource

enum ClassTier {
	BASIC = 1,
	ADVANCED = 2,
	SUPREME = 3
}

@export_category("Identification")

@export var id: String = ""
@export var class_name_display: String = ""
@export_multiline var description: String = ""
@export var tier: ClassTier = ClassTier.BASIC

@export_category("Combat")

@export_range(0,20) var movement_range: int = 3
@export var attack_power: int = 0

@export_category("Equipment")

@export var allowed_weapon_categories: Array[Weapon.WeaponCategory] = []
@export var allowed_acessory_categories: Array[Accessory.AccessoryCategory] = []

func can_equip_weapon_category(category: Weapon.WeaponCategory) -> bool:
	return allowed_weapon_categories.has(category)

func can_equip_accessory_category(category: Accessory.AccessoryCategory) -> bool:
	return allowed_acessory_categories.has(category)
