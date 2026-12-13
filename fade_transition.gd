extends CanvasLayer

signal faded_in
signal faded_out

var transparent := Color(0,0,0,0)
var black := Color (0,0,0,1)

@export var duration = 1 # seconds

@onready var cover: ColorRect = $Cover

func fade_in() -> void:
	var tween = create_tween()
	tween.tween_property(cover, "modulate", transparent, duration)
	tween.tween_callback(func():
		cover.hide()
		faded_in.emit()
	)

func fade_out() -> void:
	cover.show()
	var tween = create_tween()
	tween.tween_property(cover, "modulate", black, duration)
	tween.tween_callback(func(): faded_out.emit())
