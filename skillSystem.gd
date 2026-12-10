class_name SkillSystem
extends RefCounted

enum SkillUseResult {
	SUCCESS,
	INVALID_UNIT,
	SKILL_NOT_FOUND,
	SKILL_NOT_ACCESSIBLE,
	INVALID_CATEGORY,
	UNIT_INACTIVE,
	ALREADY_ACTED,
	INSUFFICIENT_MP, 
	WEAPON_REQUIRED,
	INCOMPATIBLE_WEAPON,
	SHIELD_REQUIRED
}

static func validate_skill_use(
	unit: Unit,
	skill_id: String
) -> SkillUseResult:
	if unit == null:
		return SkillUseResult.INVALID_UNIT
	
	var skill = SkillDatabase.get_skill(skill_id)
	
	if skill == null:
		return SkillUseResult.SKILL_NOT_FOUND
	
	if not unit.has_access_to_skill(skill_id):
		return SkillUseResult.SKILL_NOT_ACCESSIBLE
	
	if skill.category != Skill.SkillCategory.ACTIVE:
		return SkillUseResult.INVALID_CATEGORY
	
	if unit.hp <= 0 or unit.is_incapacitated:
		return SkillUseResult.UNIT_INACTIVE
	
	if unit.has_acted:
		return SkillUseResult.ALREADY_ACTED
	
	if unit.mp < skill.mp_cost:
		return SkillUseResult.INSUFFICIENT_MP
	
	var equipment_result = validate_equipment_requirements(unit, skill)
	
	if equipment_result != SkillUseResult.SUCCESS:
		return equipment_result
	
	return SkillUseResult.SUCCESS

static func validate_equipment_requirements(
	unit: Unit,
	skill: Skill
) -> SkillUseResult:
	if skill.requires_weapon:
		if not unit.has_equipped_weapon():
			return SkillUseResult.WEAPON_REQUIRED
	
	if not skill.required_weapon_categories.is_empty():
		if not unit.has_equipped_weapon():
			return SkillUseResult.WEAPON_REQUIRED
		
		if not skill.required_weapon_categories.has(
			unit.equipped_weapon.category):
			return SkillUseResult.INCOMPATIBLE_WEAPON
	
	if skill.requires_shield:
		if not unit.has_equipped_shield():
			return SkillUseResult.SHIELD_REQUIRED
	
	return SkillUseResult.SUCCESS

static func can_use_skill(
	unit: Unit,
	skill_id: String
) -> bool:
	return (
		validate_skill_use(unit, skill_id) == SkillUseResult.SUCCESS
	)

static func get_min_skill_range(
	unit: Unit,
	skill: Skill
) -> int:
	if skill.range_type == Skill.RangeType.WEAPON:
		return unit.get_min_attack_range()
	return skill.min_range

static func get_max_skill_range(
	unit: Unit,
	skill: Skill
) -> int:
	if skill.range_type == Skill.RangeType.WEAPON:
		return unit.get_max_attack_range()
	
	return skill.max_range

static func is_skill_range_valid(
	unit: Unit,
	skill: Skill,
	distance: int
) -> bool:
	return(
		distance >= get_min_skill_range(unit, skill)
		and distance <= get_max_skill_range(unit, skill)
	)
