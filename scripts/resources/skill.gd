class_name Skill
extends Resource

enum SkillCategory{
	ACTIVE,
	PASSIVE,
	REACTION
}

enum TargetType {
	SELF,
	ALLY,
	ENEMY,
	ANY_UNIT,
	EMPTY_CELL,
	ANY_CELL
}

enum RangeType {
	FIXED,
	WEAPON
}

enum ActivationType {
	TECHNIQUE,
	MAGIC
}

@export_category("Identification")

@export var id: String = ""

@export var skill_name: String = ""

@export_multiline var description: String = ""

@export var category: SkillCategory = SkillCategory.ACTIVE

@export var activation_type: ActivationType = ActivationType.TECHNIQUE

@export_category("Cost")

@export_range(0, 999) var mp_cost: int = 0

@export_category("Targeting")

@export var target_type: TargetType = TargetType.ENEMY

@export var can_target_incapacitated: bool = false

@export var requires_incapacitated_target: bool = false

@export var range_type: RangeType = RangeType.FIXED

@export_range(0,20) var min_range: int = 1
@export_range(0,20) var max_range: int  = 1

@export_category("Equipment Requirements")

@export var requires_weapon: bool = false

@export var required_weapon_categories: Array[Weapon.WeaponCategory] = []

@export var requires_shield: bool = false

@export_category("Effects")

@export var effects: Array[SkillEffect] = []

@export_category("Area of Effect")

@export var area: SkillArea

func has_area_effect() -> bool:
	if area == null:
		return false
	
	return area.shape != SkillArea.AreaShape.SINGLE

@export_category("Trajectory")

@export var trajectory_type: VisibilitySystem.TrajectoryType = (
	VisibilitySystem.TrajectoryType.NONE
)

@export var requires_line_of_sight: bool = true
