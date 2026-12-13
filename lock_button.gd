extends Button

const LOCKED_ICON = preload("res://icons/font_awesome/lock.svg")
const UNLOCKED_ICON = preload("res://icons/font_awesome/unlock.svg")

func _ready() -> void:
	_toggled(button_pressed)

func _toggled(locked: bool) -> void:
	icon = LOCKED_ICON if locked else UNLOCKED_ICON
