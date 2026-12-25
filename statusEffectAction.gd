class_name StatusEffectAction
extends Resource

enum ActionType {
	HP_DAMAGE,
	HP_HEAL,
	INCAPACITATE
}

@export var action_type: ActionType = ActionType.HP_DAMAGE

@export_range(0, 999) var amount: int = 0
