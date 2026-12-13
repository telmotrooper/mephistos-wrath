extends Control
class_name CharacterPortrait

var border : CompressedTexture2D = load("res://icons/player-circle-border.svg")
var border_selected : CompressedTexture2D = load("res://icons/player-circle-border-selected.svg")

@export var character: Character
@export var hotkey: StringName

func _ready() -> void:
	if len(GameState.selected_characters) == 0:
		GameState.active_character = character
		GameState.selected_characters = [character]
		_on_portrait_selected()
		get_tree().call_group("party_characters", "_on_character_selected", [null, true])
	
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
	GameState.select_characters(character, [character])

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		select_portrait()

func _on_portrait_selected() -> void:
	if not GameState.selected_characters.has(character):
		$Border.texture = border
	else:
		$Border.texture = border_selected
