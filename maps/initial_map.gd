extends Node3D

var party: Array[PartyCharacter] = []
var active_character: Character
var selected_characters: Array[Character] = []

@onready var hud := $UI

func _ready() -> void:
	var characters: Array[Character] = []
	for child in get_children():
		if child is PartyCharacter:
			party.append(child)
			characters.append(child.character)
			child.selection_requested.connect(_select_character)
	hud.set_party(characters)
	hud.selection_requested.connect(_select_character)
	hud.select_all_requested.connect(_select_all)
	hud.box_selection_requested.connect(_select_box)
	if not characters.is_empty():
		_select_character(characters[0])

func _select_character(character: Character) -> void:
	_apply_selection([character], character)

func _select_all() -> void:
	var characters: Array[Character] = []
	for member in party:
		characters.append(member.character)
	_apply_selection(characters)

func _select_box(box: Rect2) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var characters: Array[Character] = []
	for member in party:
		var position := member.global_position
		if not camera.is_position_behind(position) and box.has_point(camera.unproject_position(position)):
			characters.append(member.character)
	if not characters.is_empty():
		_apply_selection(characters)

func _apply_selection(characters: Array[Character], new_active: Character = null) -> void:
	var first_selection := active_character == null
	if new_active:
		active_character = new_active
	selected_characters = characters
	for member in party:
		var is_selected := selected_characters.has(member.character)
		var is_active := member.character == active_character
		member.set_selected(is_selected)
		member.set_active(is_active, first_selection)
	var all_selected := selected_characters.size() == party.size()
	hud.show_selection(active_character, selected_characters, all_selected)
