extends Node
class_name TitleScreen

signal new_game_requested

func _ready() -> void:
	$Node3D/mage/AnimationPlayer.play("Combat Idle")

func _on_new_game_button_pressed() -> void:
	new_game_requested.emit()

func _on_exit_button_pressed() -> void:
	get_tree().quit()
