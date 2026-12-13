extends Window

signal activation_requested(ability: Ability)

var entries: Array[AbilityButton] = []

func _ready() -> void:
	for child in $MarginContainer/GridContainer.get_children():
		if child is AbilityButton:
			entries.append(child)
			child.catalogue_entry = true
			child.activation_requested.connect(activation_requested.emit)

func set_character(character: Character) -> void:
	title = "Abilities (%s)" % character.name if character else "Abilities"

func show_cooldowns(remaining_by_ability: Dictionary) -> void:
	for entry in entries:
		var remaining: float = remaining_by_ability.get(entry.ability, 0.0)
		entry.set_cooldown_remaining(remaining)
