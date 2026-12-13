extends Window

func set_character(character: Character) -> void:
	title = "Character (%s)" % character.name if character else "Character"
