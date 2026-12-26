class_name ItemSystem
extends RefCounted

enum ItemUseResult {
	SUCCESS,
	INVALID_UNIT,
	INVALID_INVENTORY,
	ITEM_NOT_FOUND,
	NOT_CONSUMABLE,
	OUT_OF_STOCK,
	UNIT_INACTIVE,
	ALREADY_ACTED,
	INVALID_TARGET,
	INVALID_TARGET_TYPE,
	TARGET_INACTIVE,
	TARGET_NOT_INCAPACITATED,
	OUT_OF_RANGE,
	NO_EFFECT,
	STATUS_RESTRICTED,
	TARGET_CELL_OCCUPIED
}

static func validate_item_use(
	unit: Unit,
	item_id: String,
	supplies: Inventory
) -> ItemUseResult:
	if unit == null:
		return ItemUseResult.INVALID_UNIT
		
	if supplies == null:
		return ItemUseResult.INVALID_INVENTORY
		
	var item: Item = ItemDatabase.get_item(item_id)
	
	if item == null:
		return ItemUseResult.ITEM_NOT_FOUND
		
	if not item is Consumable:
		return ItemUseResult.NOT_CONSUMABLE
		
	if not unit.is_active():
		return ItemUseResult.UNIT_INACTIVE
		
	if unit.has_action_restriction(StatusEffect.ActionRestriction.ITEM):
		return ItemUseResult.STATUS_RESTRICTED
		
	if unit.has_acted:
		return ItemUseResult.ALREADY_ACTED
		
	if not supplies.has_item(item_id):
		return ItemUseResult.OUT_OF_STOCK
		
	return ItemUseResult.SUCCESS

static func can_use_item(
	unit: Unit,
	item_id: String,
	supplies: Inventory
) -> bool:
	return (
		validate_item_use(unit, item_id, supplies)
		== ItemUseResult.SUCCESS
	)

static func validate_item_target(
	user: Unit,
	target: Unit,
	item: Consumable
) -> ItemUseResult:
	
	if user == null:
		return ItemUseResult.INVALID_UNIT
		
	if target == null:
		return ItemUseResult.INVALID_TARGET
		
	if item == null:
		return ItemUseResult.ITEM_NOT_FOUND
		
	if not SkillSystem.matches_unit_target_type(
		user,
		target,
		item.target_type
	):
		return ItemUseResult.INVALID_TARGET_TYPE
		
	if not target.is_alive:
		return ItemUseResult.TARGET_INACTIVE
		
	if item.requires_incapacitated_target:
		if not target.is_incapacitated:
			return ItemUseResult.TARGET_NOT_INCAPACITATED
			
	elif target.is_incapacitated:
		if not item.can_target_incapacitated:
			return ItemUseResult.TARGET_INACTIVE
			
	elif not target.is_active():
		return ItemUseResult.TARGET_INACTIVE
		
	var distance: int = GridGeometry.manhattan_distance(
		user.cell,
		target.cell
	)
	
	if distance < item.min_range or distance > item.max_range:
		return ItemUseResult.OUT_OF_RANGE
		
	return ItemUseResult.SUCCESS

static func validate_item_execution(
	user: Unit,
	item_id: String,
	target: Unit,
	supplies: Inventory,
	battle_units: Array[Unit] = []
) -> ItemUseResult:
	
	var validation = validate_item_use(
		user, item_id, supplies
	)
	
	if validation != ItemUseResult.SUCCESS:
		return validation
		
	var item = ItemDatabase.get_item(
		item_id
	) as Consumable
	
	validation = validate_item_target(
		user, target, item
	)
	
	if validation != ItemUseResult.SUCCESS:
		return validation
	
	if (
		target.is_incapacitated
		and EffectSystem.has_single_target_revive_effect(
			item.effects
		)
	):
		if not EffectSystem.is_revival_cell_available(
			target, battle_units
		):
			return ItemUseResult.TARGET_CELL_OCCUPIED
	
	
	var context = ItemExecutionContext.new(
	user, item, target
	)
	context.battle_units.assign(battle_units)
	
	if not EffectSystem.has_potential_effect(
		context, item.effects
	):
		return ItemUseResult.NO_EFFECT
		
	return ItemUseResult.SUCCESS

static func execute_item(
	user: Unit,
	item_id: String,
	target: Unit,
	supplies: Inventory,
	battle_units: Array[Unit] = []
) -> ItemExecutionResult:
	
	var validation = validate_item_execution(
		user, item_id, target, supplies, battle_units
	)
	
	if validation != ItemUseResult.SUCCESS:
		return ItemExecutionResult.new(validation)
		
	var item = ItemDatabase.get_item(
		item_id
	) as Consumable
	
	var context = ItemExecutionContext.new(
		user, item, target
	)
	context.battle_units.assign(battle_units)
	
	# Reserva o item nos suprimentos.
	if not supplies.remove_item(item_id, 1):
		return ItemExecutionResult.new(
			ItemUseResult.OUT_OF_STOCK
		)
		
	var result = ItemExecutionResult.new(
		ItemUseResult.SUCCESS
	)
	
	result.context = context
	result.items_spent = 1
	
	# Resolve os efeitos do consumível.
	EffectSystem.resolve_effects(
		context, item.effects
	)
	
	# Devolve o item caso nenhum efeito tenha sucesso.
	if not result.has_successful_effect():
		
		if supplies.add_item(item_id, 1):
			result.items_spent = 0
		else:
			push_error(
				"Falha ao devolver consumível: " + item_id
			)
			
		result.validation_result = ItemUseResult.NO_EFFECT
		
		return result
		
	# Confirma o consumo da ação.
	user.has_acted = true
	result.action_consumed = true
	
	return result
