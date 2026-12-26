class_name BattleNotificationPanel
extends PanelContainer

const MAX_NOTIFICATIONS: int = 4
const DISPLAY_DURATION: float = 3.0

@onready var notification_text: RichTextLabel = $NotificationText
@onready var notification_timer: Timer = $NotificationTimer

var notifications: Array[String] = []

func _ready() -> void:
	notification_timer.timeout.connect(_on_notification_timer_timeout)
	clear_notifications()

func _on_notification_timer_timeout() -> void:
	clear_notifications()

func add_notification(
	message: String,
	color: Color = Color.WHITE
) -> void:
	var formatted_message = (
		"[color=#%s]%s[/color]" % [
			color.to_html(false),
			message
		]
	)
	
	notifications.append(formatted_message)
	
	if notifications.size() > MAX_NOTIFICATIONS:
		notifications.pop_front()
	
	refresh_notifications()
	show()
	notification_timer.start(DISPLAY_DURATION)

func refresh_notifications() -> void:
	notification_text.text = "\n".join(notifications)

func clear_notifications() -> void:
	notification_timer.stop()
	notifications.clear()
	notification_text.clear()
	hide()
