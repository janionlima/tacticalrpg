class_name ItemExecutionContext
extends EffectExecutionContext

var item: Consumable

func _init(
	item_user: Unit,
	executed_item: Consumable,
	target: Unit
) -> void:

	super(item_user, target)

	item = executed_item
