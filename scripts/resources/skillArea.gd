class_name SkillArea
extends Resource

enum AreaShape{
	SINGLE,
	DIAMOND,
	CROSS,
	SQUARE,
	LINE,
	CONE
}

enum AreaOrigin {
	SELECTED_TARGET,
	CASTER,
	DIRECTIONAL
}

enum AffectedTargets{
	ENEMIES,
	ALLIES,
	ALL_UNITS,
	CASTER_ONLY
}

@export_category("Area Geometry")

@export var shape: AreaShape = AreaShape.SINGLE

@export var origin: AreaOrigin = AreaOrigin.SELECTED_TARGET

@export_range(0,10) var radius: int = 0

@export_range(1,20) var length: int = 1

@export var include_origin: bool = true

@export_category("Affected Targets")

@export var affected_targets: AffectedTargets = AffectedTargets.ENEMIES

@export var can_affect_incapacitated: bool = false
