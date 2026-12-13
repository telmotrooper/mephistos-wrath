extends Node

@onready var transition_camera := $TransitionCamera
var camera_mode := "CharacterCamera" # "CharacterCamera" or "TacticalCamera"

func _ready() -> void:
	if DisplayServer.screen_get_size()[0] >= 3840: # 4K resolution and above (might also be higher due to display scaling):
		get_tree().root.content_scale_factor = 2.0
