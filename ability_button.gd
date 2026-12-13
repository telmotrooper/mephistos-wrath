extends Control
class_name AbilityButton

signal activation_requested(ability: Ability)
signal drop_requested(source: Control)

@export var ability: Ability

var hotkey: StringName
var locked := false
var catalogue_entry := false

@onready var progress_bar: TextureProgressBar = $TextureProgressBar

func _ready() -> void:
	set_ability(ability)

func set_hotkey(value: StringName) -> void:
	hotkey = value
	$TextureProgressBar/Label.text = String(value).trim_prefix("hotkey_")

func set_ability(value: Ability) -> void:
	ability = value
	progress_bar.texture_under = ability.image
	progress_bar.texture_progress = ability.image
	tooltip_text = ""
	if ability.name or ability.description:
		tooltip_text = ability.name + "\n" + ability.description

func set_cooldown_remaining(remaining: float) -> void:
	var percentage := 100.0
	if remaining > 0.0:
		percentage = (1.0 - remaining / ability.cooldown_time) * 100.0
	progress_bar.value = percentage

func _physics_process(_delta: float) -> void:
	if is_visible_in_tree() and hotkey and Input.is_action_just_pressed(hotkey):
		activation_requested.emit(ability)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		activation_requested.emit(ability)

func _get_drag_data(_at_position: Vector2) -> Variant:
	if locked or ability.name.is_empty():
		return null
	var drag_preview := TextureRect.new()
	drag_preview.texture = ability.image
	set_drag_preview(drag_preview)
	return self

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if locked or catalogue_entry or not data is Control or data == self or data.get_script() != get_script():
		return false
	return not data.ability.name.is_empty()

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	drop_requested.emit(data)
