extends Control

@export var battle_scene: PackedScene

@onready var start_button: Button = (
	$CenterContainer/MenuVBox/StartButton
)

func _ready() -> void:
	start_button.pressed.connect(_on_start_button_pressed)

func _on_start_button_pressed() -> void:
	if battle_scene == null:
		push_error("Cena de batalha não configurada.")
		return
	
	get_tree().change_scene_to_packed(battle_scene)
