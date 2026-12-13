extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var map = load("res://maps/initial_map.tscn").instantiate()
	root.add_child(map)
	await process_frame
	var hud := map.get_node("UI") as Control
	var george: Character = map.get_node("PartyCharacter").character
	var marty: Character = map.get_node("PartyCharacter2").character
	var bar := hud.get_node("%Abilities") as Control
	var game_state := root.get_node("GameState")
	game_state.select_characters(null, [marty])
	_test_drop_edits_displayed_character(bar, george, marty)
	await _test_catalogue(hud, bar, george)
	map.queue_free()
	await process_frame
	if failures == 0:
		print("Party UI tests passed")
	quit(failures)

func _test_drop_edits_displayed_character(bar: Control, displayed: Character, selected: Character) -> void:
	var selected_abilities = selected.ability_bar.duplicate()
	var source = bar.get_child(0)
	var target = bar.get_child(6)
	var ability: Ability = source.ability
	if not _check(target._can_drop_data(Vector2.ZERO, source), "The empty slot accepts the displayed ability"):
		return
	target._drop_data(Vector2.ZERO, source)
	_check(displayed.ability_bar.size() > 6 and displayed.ability_bar[6] == ability, "Dropping an ability edits the displayed character")
	_check(selected.ability_bar == selected_abilities, "Dropping an ability leaves other selected characters unchanged")

func _test_catalogue(hud: Control, bar: Control, character: Character) -> void:
	var window := hud.get_node("%AbilitiesWindow") as Window
	window.show()
	await process_frame
	var source = window.get_node("MarginContainer/GridContainer/AbilityButton6")
	var ability: Ability = source.ability
	var at: Vector2 = source.get_global_rect().get_center()
	_push_click(window, at, at)
	_check(source.progress_bar.value < 100.0, "A click in the Abilities window starts cooldown")
	var target = bar.get_child(8)
	if _check(target._can_drop_data(Vector2.ZERO, source), "An unlocked HUD slot accepts an Abilities window entry"):
		target._drop_data(Vector2.ZERO, source)
		_check(character.ability_bar.size() > 8 and character.ability_bar[8] == ability, "Dropping from the Abilities window equips the active character")
		_check(source.ability == ability, "Equipping an ability leaves the catalogue entry in place")
		_check(target.progress_bar.value < 100.0, "The equipped ability shares the catalogue cooldown")
	window.hide()

func _push_click(viewport: Viewport, start: Vector2, end: Vector2) -> void:
	var press := _left_mouse_event(true)
	press.position = start
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(press, true)
	if start != end:
		var motion := InputEventMouseMotion.new()
		motion.position = end
		motion.relative = end - start
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		viewport.push_input(motion, true)
	var release := _left_mouse_event(false)
	release.position = end
	viewport.push_input(release, true)

func _left_mouse_event(pressed: bool) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	return click

func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)
	return condition
