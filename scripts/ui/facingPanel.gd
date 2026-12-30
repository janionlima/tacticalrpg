class_name FacingPanel
extends Control

signal direction_selected(
	direction: FacingSystem.Direction
)

signal selection_cancelled

const PANEL_SIZE := Vector2(184, 150)
const UNIT_OFFSET := Vector2(92, 46)

func _ready() -> void:
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_create_direction_button(
		FacingSystem.Direction.WEST,
		"↖ O",
		Vector2(0, 0),
		"Oeste"
	)
	
	_create_direction_button(
		FacingSystem.Direction.NORTH,
		"↗ N",
		Vector2(132, 0),
		"Norte"
	)
	
	_create_direction_button(
		FacingSystem.Direction.SOUTH,
		"↙ S",
		Vector2(0, 62),
		"Sul"
	)
	
	_create_direction_button(
		FacingSystem.Direction.EAST,
		"↘ L",
		Vector2(132, 62),
		"Leste"
	)
	
	var title := Label.new()
	
	title.text = "Escolha a direção"
	title.position = Vector2(0, 94)
	title.size = Vector2(184, 24)
	
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	add_child(title)
	
	var cancel_button := Button.new()
	
	cancel_button.text = "Cancelar"
	cancel_button.position = Vector2(48, 120)
	cancel_button.size = Vector2(88, 30)
	
	cancel_button.focus_mode = Control.FOCUS_NONE
	
	cancel_button.pressed.connect(
		_on_cancel_pressed
	)
	
	add_child(cancel_button)
	
	hide()


func _create_direction_button(
	direction: FacingSystem.Direction,
	caption: String,
	button_position: Vector2,
	direction_name: String
) -> void:

	var button := Button.new()

	button.text = caption
	button.tooltip_text = direction_name

	button.position = button_position
	button.size = Vector2(52, 30)

	button.focus_mode = Control.FOCUS_NONE

	button.pressed.connect(
		_on_direction_pressed.bind(direction)
	)

	add_child(button)


func _on_direction_pressed(
	direction: FacingSystem.Direction
) -> void:

	direction_selected.emit(direction)


func _on_cancel_pressed() -> void:

	selection_cancelled.emit()
