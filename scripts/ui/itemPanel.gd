class_name ItemPanel
extends PanelContainer

signal item_selected(item_id: String)
signal selection_cancelled

@onready var title_label: Label = $ItemVBox/TitleLabel

@onready var item_list: VBoxContainer = (
	$ItemVBox/ItemScroll/ItemList
)

@onready var cancel_button: Button = (
	$ItemVBox/CancelButton
)


func _ready() -> void:
	cancel_button.pressed.connect(
		_on_cancel_button_pressed
	)
	hide()


func show_items(
	unit: Unit,
	supplies: Inventory
) -> void:
	clear_items()	
	title_label.text = "Itens - " + unit.unit_name
	
	for item_id in supplies.get_item_ids():
		var item = ItemDatabase.get_item(
			item_id
		) as Consumable
		
		if item == null:
			continue
			
		var quantity = supplies.get_quantity(item_id)
		
		if quantity <= 0:
			continue
			
		var button = Button.new()
		
		button.text = "%s ×%d" % [
			item.item_name,
			quantity
		]
		
		button.tooltip_text = item.description
		
		button.disabled = not ItemSystem.can_use_item(
			unit, item_id, supplies
		)
		button.pressed.connect(
			_on_item_button_pressed.bind(item_id)
		)
		item_list.add_child(button)
	show()


func clear_items() -> void:

	for child in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()


func _on_item_button_pressed(item_id: String) -> void:

	item_selected.emit(item_id)


func _on_cancel_button_pressed() -> void:

	selection_cancelled.emit()
