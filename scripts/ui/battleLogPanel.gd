class_name BattleLogPanel
extends PanelContainer

const MAX_MESSAGES: int = 100

@onready var log_text: RichTextLabel = (
	$LogVBox/LogText
)

var messages: Array[String] = []

func _ready() -> void:
	clear_log()

func add_message(
	message: String,
	color: Color = Color.WHITE
) -> void:
	var formatted_message = (
		"[color=#%s]%s[/color]" % [color.to_html(false), message]
	)
	
	messages.append(formatted_message)
	
	if messages.size() > MAX_MESSAGES:
		messages.pop_front()
	
	refresh_log()

func refresh_log() -> void:
	log_text.text = "\n".join(messages)

func clear_log() -> void:
	messages.clear()
	log_text.clear()
