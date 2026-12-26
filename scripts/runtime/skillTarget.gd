class_name SkillTarget
extends RefCounted

enum TargetKind {
	UNIT,
	CELL
}

var kind: TargetKind = TargetKind.CELL

var unit: Unit = null

var cell: Vector2i = Vector2i(-1, -1)

static func from_unit(target_unit: Unit) -> SkillTarget:
	var target = SkillTarget.new()
	target.kind = TargetKind.UNIT
	target.unit = target_unit
	
	if target_unit != null:
		target.cell = target_unit.cell
	
	return target

static func from_cell(target_cell: Vector2i) -> SkillTarget:
	var target = SkillTarget.new()
	target.kind = TargetKind.CELL
	target.cell = target_cell
	
	return target

func is_unit_target() -> bool:
	return kind == TargetKind.UNIT and unit != null
	
func is_cell_target() -> bool:
	return kind == TargetKind.CELL

func get_target_cell() -> Vector2i:
	if is_unit_target():
		return unit.cell
	
	return cell
	
