extends Control

signal selection_requested(character: Character)
signal select_all_requested
signal box_selection_requested(box: Rect2)
signal stop_requested
signal ability_activation_requested(ability: Ability)

const SINGLE_SELECTION_ICON = preload("res://icons/font_awesome/user-large-resized.svg")
const PARTY_SELECTION_ICON = preload("res://icons/font_awesome/user-group.svg")
const BOX_DRAG_MIN_DISTANCE := 6.0

var dragging := false
var drag_start := Vector2.ZERO
var drag_end := Vector2.ZERO
var portraits: Array[CharacterPortrait] = []

var action_to_node = {
	"character_window": "%CharacterWindow",
	"abilities_window": "%AbilitiesWindow",
	"inventory_window": "%InventoryWindow",
	"quest_log_window": "%QuestLogWindow",
	"map_window": "%MapWindow"
}

var last_mouse_position: Vector2
var able_to_grab_mouse := false
var rotating_camera := false

func _ready() -> void:
	%AbilitiesWindow.activation_requested.connect(ability_activation_requested.emit)
	%Abilities.activation_requested.connect(ability_activation_requested.emit)
	for child in %Portraits.get_children():
		if child is CharacterPortrait:
			portraits.append(child)
			child.selection_requested.connect(selection_requested.emit)

func set_party(characters: Array[Character]) -> void:
	for index in portraits.size():
		var character := characters[index] if index < characters.size() else null
		portraits[index].set_character(character)

func show_selection(active: Character, selected: Array[Character], all_selected: bool) -> void:
	for portrait in portraits:
		var is_selected := selected.has(portrait.character)
		portrait.set_selected(is_selected)
	%SelectAllButton.icon = PARTY_SELECTION_ICON if all_selected else SINGLE_SELECTION_ICON
	%Abilities.set_character(active)
	%CharacterWindow.set_character(active)
	%AbilitiesWindow.set_character(active)

func show_cooldowns(remaining_by_ability: Dictionary) -> void:
	%Abilities.show_cooldowns(remaining_by_ability)
	%AbilitiesWindow.show_cooldowns(remaining_by_ability)

func _on_top_menu_button_pressed(unique_node_name: String) -> void:
	var node = get_node(unique_node_name)
	if node.visible:
		node.hide()
	else:
		node.show()

func _physics_process(_delta: float) -> void:
	for action in action_to_node:
		if Input.is_action_just_pressed(action):
			_on_top_menu_button_pressed(action_to_node[action])
	if Input.is_action_just_pressed("select_all"):
		_on_select_all_button_pressed()
	if Input.is_action_just_pressed("highlight"):
		get_tree().call_group("highlightable", "highlight")
	if Input.is_action_just_released("highlight"):
		get_tree().call_group("highlightable", "lowlight")
	if Input.is_action_just_pressed("pause"):
		pause()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and able_to_grab_mouse and not rotating_camera:
		var mouse_position: Vector2 = get_global_transform_with_canvas() * event.position
		var mouse_distance := last_mouse_position.distance_squared_to(mouse_position)
		if mouse_distance > 1500:
			rotating_camera = true
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			able_to_grab_mouse = true
			last_mouse_position = get_global_transform_with_canvas() * event.position
		else:
			able_to_grab_mouse = false
			if rotating_camera:
				rotating_camera = false
				Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
				get_viewport().warp_mouse(last_mouse_position)
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				accept_event()
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			drag_start = event.position
			drag_end = event.position
		elif dragging:
			dragging = false
			queue_redraw()
			if not _is_box_drag(event.position):
				return
			var transform := get_global_transform_with_canvas()
			var start := transform * drag_start
			var end: Vector2 = transform * event.position
			var box := Rect2(start, end - start).abs()
			if box.has_area():
				accept_event()
				box_selection_requested.emit(box)
	if event is InputEventMouseMotion and dragging:
		drag_end = event.position
		queue_redraw()

func _draw() -> void:
	if dragging and _is_box_drag(drag_end):
		var box := Rect2(drag_start, drag_end - drag_start).abs()
		draw_rect(box, Color.YELLOW, false, 1.0)

func _is_box_drag(end: Vector2) -> bool:
	return drag_start.distance_to(end) >= BOX_DRAG_MIN_DISTANCE

func _on_select_all_button_pressed() -> void:
	select_all_requested.emit()

func _on_stop_button_pressed() -> void:
	stop_requested.emit()

func pause() -> void:
	get_tree().paused = not get_tree().paused
	if get_tree().paused:
		%PausedDialog.show()
	else:
		%PausedDialog.hide()
