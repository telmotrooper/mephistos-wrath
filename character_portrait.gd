extends Control
class_name CharacterPortrait

signal selection_requested(character: Character)

var border : CompressedTexture2D = load("res://icons/player-circle-border.svg")
var border_selected : CompressedTexture2D = load("res://icons/player-circle-border-selected.svg")

@export var hotkey: StringName

var character: Character

func set_character(value: Character) -> void:
	character = value
	visible = character != null
	if not character:
		return
	tooltip_text = "%s (%s)\nHP: %d/%d\nMP: %d/%d" % [
		character.name, character.character_class.name, character.hp, character.max_hp, character.mp, character.max_mp
	]
	$Mask/Portrait.texture = character.picture
	$HP.value = float(character.hp) / character.max_hp * 50
	$MP.value = float(character.mp) / character.max_mp * 50

func _physics_process(_delta: float) -> void:
	var pressed = Input.is_action_just_pressed(hotkey) if hotkey else false
	if pressed:
		select_portrait()

func select_portrait() -> void:
	if character:
		selection_requested.emit(character)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		select_portrait()

func set_selected(value: bool) -> void:
	$Border.texture = border_selected if value else border
