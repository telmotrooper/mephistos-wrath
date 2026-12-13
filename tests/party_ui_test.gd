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
	var hud = map.get_node("UI")
	var george = map.get_node("PartyCharacter")
	var marty = map.get_node("PartyCharacter2")
	var bar := hud.get_node("%Abilities") as Control
	var camera := root.get_camera_3d()
	_check(camera == george.get_node("%CharacterCamera"), "The map can initialize its active camera directly")
	camera = george.get_node("%TacticalCamera")
	camera.make_current()
	var point := camera.unproject_position(marty.global_position)
	var canvas_to_hud: Transform2D = hud.get_global_transform_with_canvas().affine_inverse()
	var box_corner := Vector2(8, 8)
	var press := _left_mouse_event(true)
	press.position = canvas_to_hud * (point + box_corner)
	var release := _left_mouse_event(false)
	release.position = canvas_to_hud * (point - box_corner)
	hud._gui_input(press)
	hud._gui_input(release)
	_check(marty.get_node("Decal").visible and not george.get_node("Decal").visible, "Box selection selects the character inside the box")
	_test_drop_edits_displayed_character(bar, george.character, marty.character)
	hud.get_node("%SelectAllButton").pressed.emit()
	_check(map.get_node("PartyCharacter3/Decal").visible, "The Select All button selects the rest of the party")
	await _test_move_request(hud, george)
	_test_stop(hud, george, marty)
	await _test_cooldown_and_lock(hud, bar, george, marty)
	await _test_catalogue(hud, bar, george.character)
	await _test_world_click_with_pointer_motion(george, marty)
	_test_camera_handoff_while_moving(marty)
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

func _test_move_request(hud: Control, member: Node3D) -> void:
	for frame in 3:
		await physics_frame
	var camera := root.get_camera_3d()
	var target := Vector3(4, 0.5, -5)
	var at := camera.unproject_position(target)
	_push_right_click(at)
	var agent := member.get_node("NavigationAgent3D") as NavigationAgent3D
	_check(agent.target_position.distance_to(target) < 0.01 and member.navigating, "A right click on the floor sets the active character's navigation target")
	_check(is_instance_valid(member.navigation_indicator), "The character shows its navigation target")
	var other_target := Vector3(5, 0.5, -5)
	var other_at := camera.unproject_position(other_target)
	var overlay := Button.new()
	hud.add_child(overlay)
	overlay.position = other_at - Vector2(12, 12)
	overlay.size = Vector2(24, 24)
	_push_right_click(other_at)
	_check(agent.target_position.distance_to(target) < 0.01, "A mouse-blocking control prevents a world movement order")
	_push_right_button(other_at, true)
	overlay.free()
	_push_right_button(other_at, false)
	_check(agent.target_position.distance_to(target) < 0.01, "A GUI press cannot become a movement order when the control is removed")
	_push_right_click(at)
	hud.pause()
	_push_right_click(other_at)
	_check(agent.target_position.distance_to(target) < 0.01, "A right click while paused does not change the movement order")
	_push_right_button(other_at, true)
	hud.pause()
	_push_right_button(other_at, false)
	_check(agent.target_position.distance_to(target) < 0.01, "A press while paused cannot become a movement order after unpausing")
	_push_right_button(other_at, true)
	hud.pause()
	hud.pause()
	_push_right_button(other_at, false)
	_check(agent.target_position.distance_to(target) < 0.01, "Pausing cancels an in-progress movement click")
	_push_right_click(at)
	_push_right_button(other_at, true)
	_push_right_button(other_at, false, true)
	_check(agent.target_position.distance_to(target) < 0.01, "A canceled right click does not issue a movement order")
	_push_right_click(at)
	_push_right_click(other_at + Vector2(45, 0), other_at)
	_check(agent.target_position.distance_to(target) < 0.01, "Releasing a camera drag does not issue a movement order")

func _push_right_click(at: Vector2, drag_to := Vector2.INF) -> void:
	_push_right_button(at, true)
	var end := at
	if drag_to != Vector2.INF:
		end = drag_to
		var motion := InputEventMouseMotion.new()
		motion.position = end
		motion.relative = end - at
		motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
		root.push_input(motion, true)
	_push_right_button(end, false)

func _push_right_button(at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT if pressed else 0
	event.pressed = pressed
	event.canceled = canceled
	event.position = at
	root.push_input(event, true)

func _test_stop(hud: Control, george: PartyCharacter, marty: PartyCharacter) -> void:
	var target := Vector3(4, 0.5, -5)
	marty.move_to(target)
	hud.get_node("%StopButton").pressed.emit()
	_check(not george.navigating and not george.navigation_indicator, "Stop cancels the active character's movement order")
	_check(not marty.navigating and not marty.navigation_indicator, "Stop cancels another selected member's movement order")
	var click := _left_mouse_event(false)
	hud.get_node("%Portraits/CharacterPortrait")._gui_input(click)
	george.move_to(target)
	marty.move_to(target)
	hud.get_node("%StopButton").pressed.emit()
	_check(not george.navigating and marty.navigating, "Stop leaves unselected members' movement orders alone")

func _test_cooldown_and_lock(hud: Control, bar: Control, george: Node3D, marty: Node3D) -> void:
	var source = bar.get_child(1)
	var target = bar.get_child(7)
	var ability: Ability = source.ability
	var lock_button := bar.get_node("LockButton") as Button
	lock_button.button_pressed = true
	_check(not target._can_drop_data(Vector2.ZERO, source), "The lock blocks drops")
	lock_button.button_pressed = false
	_check(not target._can_drop_data(Vector2.ZERO, 1), "An unrelated drag payload is rejected")
	var click := _left_mouse_event(false)
	source._gui_input(click)
	_check(source.progress_bar.value < 100.0, "Clicking a slot starts cooldown")
	if _check(george.has_method("get_ability_cooldowns"), "The party member owns ability cooldowns"):
		_check(george.get_ability_cooldowns().has(ability), "Slot activation reaches the active party member")
	var paused_value: float = source.progress_bar.value
	var other_slot = bar.get_child(2)
	hud.pause()
	other_slot._gui_input(click)
	await create_timer(0.1).timeout
	_check(is_equal_approx(source.progress_bar.value, paused_value), "Pausing freezes ability cooldowns")
	_check(other_slot.progress_bar.value == 100.0, "Clicking an ability while paused does not start a cooldown")
	hud.pause()
	target._drop_data(Vector2.ZERO, source)
	_check(target.ability == ability and target.progress_bar.value < 100.0, "Cooldown follows an ability moved to another slot")
	hud.get_node("%Portraits/CharacterPortrait2")._gui_input(click)
	var marty_slot = bar.get_child(0)
	_check(marty_slot.ability == ability and marty_slot.progress_bar.value == 100.0, "A portrait switches characters without sharing their cooldowns")
	_check(marty.get_node("Decal").visible and not george.get_node("Decal").visible, "Portrait selection updates world selection")
	george.input_event.emit(root.get_camera_3d(), click, Vector3.ZERO, Vector3.UP, 0)
	_check(target.ability == ability and target.progress_bar.value < 100.0, "Returning via a world click restores the character's cooldown")
	Input.action_press("select_all")
	await physics_frame
	await process_frame
	Input.action_release("select_all")
	_check(marty.get_node("Decal").visible, "The Select All hotkey selects other party members")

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

func _test_world_click_with_pointer_motion(george: Node3D, marty: Node3D) -> void:
	root.physics_object_picking = true
	var camera := george.get_node("%TacticalCamera") as Camera3D
	camera.make_current()
	var collider := marty.get_node("CollisionShape3D") as CollisionShape3D
	var at := camera.unproject_position(collider.global_position)
	var end := at + Vector2.ONE * 2.0
	_push_click(root, at, end)
	for frame in 3:
		await physics_frame
	_check(marty.active and marty.get_node("Decal").visible and not george.get_node("Decal").visible, "A world click with a little pointer motion still selects the character")

func _test_camera_handoff_while_moving(member: PartyCharacter) -> void:
	var tactical := member.get_node("%TacticalCamera") as Camera3D
	var character_camera := member.get_node("%CharacterCamera") as Camera3D
	var pivot := member.get_node("CameraPivot")
	tactical.make_current()
	var zoom_in := InputEventAction.new()
	zoom_in.action = &"zoom_in"
	zoom_in.pressed = true
	pivot._input(zoom_in)
	var tween: Tween = pivot.transition
	var blending_camera := root.get_camera_3d()
	if not _check(tween and blending_camera != tactical and blending_camera != character_camera, "Switching from tactical to character view starts a camera blend"):
		return
	tween.custom_step(0.125)
	member.global_position += Vector3(2, 0, 0)
	tween.custom_step(0.125)
	_check(root.get_camera_3d() == character_camera, "The blend hands off on the same tick as its final update")
	_check(blending_camera.global_transform.is_equal_approx(character_camera.global_transform), "The camera blend ends at the moving camera's live transform")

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
