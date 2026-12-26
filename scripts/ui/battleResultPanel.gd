class_name BattleResultPanel
extends PanelContainer

signal retry_requested
signal main_menu_requested

@onready var result_title_label: Label = $ResultVBox/ResultTitleLabel
@onready var result_description_label: Label = $ResultVBox/ResultDescriptionLabel
@onready var retry_button: Button = $ResultVBox/RetryButton
@onready var main_menu_button: Button = $ResultVBox/MainMenuButton

func _ready() -> void:
	retry_button.pressed.connect(_on_retry_button_pressed)
	main_menu_button.pressed.connect(_on_main_menu_button_pressed)
	hide()

func _on_retry_button_pressed() -> void:
	retry_requested.emit()

func _on_main_menu_button_pressed() -> void:
	main_menu_requested.emit()

func show_victory() -> void:
	result_title_label.text = 'VITÓRIA!'
	result_title_label.add_theme_color_override("font_color", Color.GOLD)
	result_description_label.text = "Todos os inimigos foram derrotados."
	retry_button.text = "Jogar Novamente"
	show()

func show_defeat() -> void:
	result_title_label.text = "DERROTA!"
	result_title_label.add_theme_color_override("font_color", Color.TOMATO)
	result_description_label.text = "Todas as unidades aliadas caíram."
	retry_button.text = "Tentar Novamente"
	show()
