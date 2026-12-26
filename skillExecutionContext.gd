class_name SkillExecutionContext
extends EffectExecutionContext

var skill: Skill

func _init(
	skill_caster: Unit,
	executed_skill: Skill,
	target: Unit
) -> void:
	super(skill_caster, target)
	skill = executed_skill

static func from_skill_target(
	skill_caster: Unit,
	executed_skill: Skill,
	target: SkillTarget,
	target_cells: Array[Vector2i],
	target_units: Array[Unit]
) -> SkillExecutionContext:
	var unit_target: Unit = null

	if target != null and target.is_unit_target():
		unit_target = target.unit

	var context = SkillExecutionContext.new(
		skill_caster,
		executed_skill,
		unit_target
	)

	context.skill_target = target
	context.affected_cells.assign(target_cells)
	context.affected_units.assign(target_units)

	return context
