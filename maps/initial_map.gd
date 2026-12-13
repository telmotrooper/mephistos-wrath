extends Node3D

var party: Array[PartyCharacter] = []
var active_member: PartyCharacter
var selected_characters: Array[Character] = []
var _world_click_started := false

@onready var hud := $UI

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_world_click_started = false

func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.is_action("right_mouse_button"):
		return
	if event.pressed or event.canceled:
		_world_click_started = false

func _ready() -> void:
	var characters: Array[Character] = []
	for child in get_children():
		if child is PartyCharacter:
			party.append(child)
			characters.append(child.character)
			child.selection_requested.connect(_select_character)
			child.ability_cooldowns_changed.connect(_on_ability_cooldowns_changed.bind(child))
	hud.set_party(characters)
	hud.selection_requested.connect(_select_character)
	hud.select_all_requested.connect(_select_all)
	hud.box_selection_requested.connect(_select_box)
	hud.stop_requested.connect(_stop_selected)
	hud.ability_activation_requested.connect(_use_ability)
	if not characters.is_empty():
		_select_character(characters[0])

func _select_character(character: Character) -> void:
	for member in party:
		if member.character == character:
			_apply_selection([character], member)
			return

func _select_all() -> void:
	var characters: Array[Character] = []
	for member in party:
		characters.append(member.character)
	_apply_selection(characters)

func _stop_selected() -> void:
	for member in party:
		if selected_characters.has(member.character):
			member.stop_moving()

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

func _apply_selection(characters: Array[Character], new_active: PartyCharacter = null) -> void:
	var first_selection := active_member == null
	if new_active:
		active_member = new_active
	selected_characters = characters
	for member in party:
		var is_selected := selected_characters.has(member.character)
		var is_active := member == active_member
		member.set_selected(is_selected)
		member.set_active(is_active, first_selection)
	var all_selected := selected_characters.size() == party.size()
	var active_character := active_member.character if active_member else null
	hud.show_selection(active_character, selected_characters, all_selected)
	var cooldowns := active_member.get_ability_cooldowns() if active_member else {}
	hud.show_cooldowns(cooldowns)

func _use_ability(ability: Ability) -> void:
	if active_member:
		active_member.use_ability(ability)

func _on_ability_cooldowns_changed(member: PartyCharacter) -> void:
	if member == active_member:
		var cooldowns := member.get_ability_cooldowns()
		hud.show_cooldowns(cooldowns)

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.is_action("right_mouse_button"):
		return
	if event.canceled:
		return
	if event.pressed:
		_world_click_started = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
		return
	var started_in_world := _world_click_started
	_world_click_started = false
	if not active_member or not started_in_world or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var from := camera.project_ray_origin(event.position)
	var to := from + camera.project_ray_normal(event.position) * 100.0
	var ray := PhysicsRayQueryParameters3D.create(from, to, 0b011)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return
	get_viewport().set_input_as_handled()
	if hit.collider.is_in_group("enemies"):
		active_member.attack(hit.collider)
	else:
		active_member.move_to(hit.position)
