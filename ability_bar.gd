extends HBoxContainer

signal cooldowns_changed(remaining_by_ability: Dictionary)

const EMPTY_ABILITY = preload("res://abilities/empty.tres")
const HOTKEYS = [&"hotkey_1", &"hotkey_2", &"hotkey_3", &"hotkey_4", &"hotkey_5", &"hotkey_6", &"hotkey_7", &"hotkey_8", &"hotkey_9", &"hotkey_0"]

var character: Character
var slots: Array[AbilityButton] = []
var cooldowns: Dictionary[Character, Dictionary] = {}

func _ready() -> void:
	for child in get_children():
		if child is AbilityButton:
			var index := slots.size()
			slots.append(child)
			if index < HOTKEYS.size():
				child.set_hotkey(HOTKEYS[index])
			child.activation_requested.connect(activate)
			child.drop_requested.connect(_place_ability.bind(index))
	$LockButton.toggled.connect(_set_locked)
	_set_locked($LockButton.button_pressed)
	set_process(false)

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
	_update_cooldown_display()

func activate(ability: Ability) -> void:
	if not character:
		return
	if ability.name.is_empty() or ability.cooldown_time <= 0.0:
		return
	var timers: Dictionary = cooldowns.get_or_add(character, {})
	if timers.has(ability):
		return
	timers[ability] = ability.cooldown_time
	_update_cooldown_display()
	set_process(true)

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

func _process(delta: float) -> void:
	for owner_character in cooldowns.keys():
		var timers := cooldowns[owner_character]
		for ability in timers.keys():
			var remaining: float = timers[ability] - delta
			if remaining > 0.0:
				timers[ability] = remaining
			else:
				timers.erase(ability)
		if timers.is_empty():
			cooldowns.erase(owner_character)
	_update_cooldown_display()
	if cooldowns.is_empty():
		set_process(false)

func _update_cooldown_display() -> void:
	var timers: Dictionary = cooldowns.get(character, {})
	for slot in slots:
		var remaining: float = timers.get(slot.ability, 0.0)
		slot.set_cooldown_remaining(remaining)
	cooldowns_changed.emit(timers)
