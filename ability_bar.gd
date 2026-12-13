extends HBoxContainer

signal activation_requested(ability: Ability)

const EMPTY_ABILITY = preload("res://abilities/empty.tres")
const HOTKEYS = [&"hotkey_1", &"hotkey_2", &"hotkey_3", &"hotkey_4", &"hotkey_5", &"hotkey_6", &"hotkey_7", &"hotkey_8", &"hotkey_9", &"hotkey_0"]

var character: Character
var slots: Array[AbilityButton] = []
var _displayed_cooldowns: Dictionary = {}

func _ready() -> void:
	for child in get_children():
		if child is AbilityButton:
			var index := slots.size()
			slots.append(child)
			if index < HOTKEYS.size():
				child.set_hotkey(HOTKEYS[index])
			child.activation_requested.connect(activation_requested.emit)
			child.drop_requested.connect(_place_ability.bind(index))
	$LockButton.toggled.connect(_set_locked)
	_set_locked($LockButton.button_pressed)

func set_character(value: Character) -> void:
	if character == value:
		return
	var viewport := get_viewport()
	if viewport.gui_get_drag_data() in slots:
		viewport.gui_cancel_drag()
	character = value
	for index in slots.size():
		var ability: Ability
		if character and index < character.ability_bar.size():
			ability = character.ability_bar[index]
		if not ability:
			ability = EMPTY_ABILITY
		slots[index].set_ability(ability)

func show_cooldowns(remaining_by_ability: Dictionary) -> void:
	_displayed_cooldowns = remaining_by_ability
	_update_cooldown_display()

func _place_ability(source: AbilityButton, target_index: int) -> void:
	var source_index := slots.find(source)
	if not character or $LockButton.button_pressed or source_index == target_index:
		return
	if source_index == -1 and not source.catalogue_entry:
		return
	var ability := source.ability
	if ability.name.is_empty():
		return
	var abilities := character.ability_bar
	while abilities.size() <= target_index:
		abilities.append(EMPTY_ABILITY)
	if source_index != -1:
		abilities[source_index] = EMPTY_ABILITY
		source.set_ability(EMPTY_ABILITY)
	abilities[target_index] = ability
	slots[target_index].set_ability(ability)
	_update_cooldown_display()

func _set_locked(locked: bool) -> void:
	for slot in slots:
		slot.locked = locked

func _update_cooldown_display() -> void:
	for slot in slots:
		var remaining: float = _displayed_cooldowns.get(slot.ability, 0.0)
		slot.set_cooldown_remaining(remaining)
