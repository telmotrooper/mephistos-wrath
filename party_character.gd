extends CharacterBody3D
class_name PartyCharacter

signal selection_requested(character: Character)
signal ability_cooldowns_changed

const NAVIGATION_INDICATOR = preload("res://navigation_indicator.tscn")

@export var character: Character

# Character
var character_speed := 8.0
var fall_acceleration := 75.0

# State
var navigating := false
var active := false
var navigation_indicator: Node3D

var model: Node3D
var skeleton_3d: Skeleton3D
var attacking := false
var _ability_cooldowns: Dictionary[Ability, float] = {}

@onready var animation_tree := $AnimationTree
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

func _ready() -> void:
	$Label3D.text = character.name
	
	$Model.queue_free()
	model = character.model.instantiate()
	add_child(model)
	
	var animation_player = model.find_child("AnimationPlayer")
	
	animation_tree.anim_player = animation_player.get_path()
	animation_tree.set_active(true)
	
	skeleton_3d = model.find_child("Skeleton3D")
	var mesh_instances = skeleton_3d.get_children() as Array[MeshInstance3D]
	
	# Copy materials to make them unique between instances.
	for mesh_instance in mesh_instances:
		var material = mesh_instance.get_active_material(0).duplicate()
		mesh_instance.set_surface_override_material(0, material)

func _physics_process(_delta: float) -> void:
	var direction_from_wasd = Vector3.ZERO
	if active:
		if not Input.is_action_pressed("ctrl"): # Ctrl is used for hotkeys, ignore WASD when it's pressed.
			direction_from_wasd = Vector3(
				Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
				0,
				Input.get_action_strength("move_back") - Input.get_action_strength("move_forward"))

	if navigating and (navigation_agent.is_navigation_finished() or direction_from_wasd != Vector3.ZERO):
		stop_moving()
	if navigating:
		var target_position := navigation_agent.get_next_path_position()
		var direction := global_position.direction_to(target_position)
		if direction != Vector3.ZERO:
			model.look_at(position - direction, Vector3.UP)
		velocity = direction * character_speed
	
	elif direction_from_wasd != Vector3.ZERO:
		var direction = direction_from_wasd

		var horizontal_rotation: float = $CameraPivot.get_horizontal_rotation()
		direction = direction.rotated(Vector3.UP, horizontal_rotation).normalized()

		if direction != Vector3.ZERO:
			model.look_at(position + direction, Vector3.UP)
			velocity.x = -direction.x * character_speed
			velocity.z = -direction.z * character_speed
			
	else:
		velocity = Vector3.ZERO

#	velocity.y -= fall_acceleration * delta # Gravity
	move_and_slide()

func _process(delta: float) -> void:
	update_animation_parameters()
	if _ability_cooldowns.is_empty():
		return
	for ability in _ability_cooldowns.keys():
		var remaining: float = _ability_cooldowns[ability] - delta
		if remaining > 0.0:
			_ability_cooldowns[ability] = remaining
		else:
			_ability_cooldowns.erase(ability)
	ability_cooldowns_changed.emit()

func use_ability(ability: Ability) -> void:
	if not can_process() or not ability or ability.name.is_empty() or ability.cooldown_time <= 0.0:
		return
	if _ability_cooldowns.has(ability):
		return
	_ability_cooldowns[ability] = ability.cooldown_time
	ability_cooldowns_changed.emit()

func get_ability_cooldowns() -> Dictionary:
	return _ability_cooldowns.duplicate()

func update_animation_parameters() -> void:
	animation_tree["parameters/conditions/attack"] = true if attacking else false
	
	if velocity == Vector3.ZERO:
		animation_tree["parameters/conditions/idle"] = true
		animation_tree["parameters/conditions/run"] = false
	else:
		animation_tree["parameters/conditions/idle"] = false
		animation_tree["parameters/conditions/run"] = true
		attacking = false

func set_selected(value: bool) -> void:
	$Decal.visible = value

func set_active(value: bool, skip_camera_animation: bool) -> void:
	if active == value:
		return
	active = value
	$CameraPivot.set_active(active, skip_camera_animation)

func _on_input_event(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		selection_requested.emit(character)

func highlight() -> void:
	$Label3D.show()
	var mesh_instances = skeleton_3d.get_children() as Array[MeshInstance3D]
	for mesh_instance in mesh_instances:
		mesh_instance.get_active_material(0).next_pass = load("res://shaders/highlight.material")

func lowlight() -> void:
	$Label3D.hide()
	var mesh_instances = skeleton_3d.get_children() as Array[MeshInstance3D]
	for mesh_instance in mesh_instances:
		mesh_instance.get_active_material(0).next_pass = null

func move_to(target: Vector3) -> void:
	navigation_agent.set_target_position(target)
	if not navigation_indicator:
		navigation_indicator = NAVIGATION_INDICATOR.instantiate()
		add_child(navigation_indicator)
	navigation_indicator.global_position = target
	navigating = true

func stop_moving() -> void:
	navigating = false
	velocity = Vector3.ZERO
	_clear_navigation_indicator()

func _clear_navigation_indicator() -> void:
	if navigation_indicator:
		navigation_indicator.queue_free()
		navigation_indicator = null

func attack(enemy: Node3D) -> void:
	_clear_navigation_indicator()
	model.look_at(enemy.global_transform.origin, Vector3.UP, true)
	attacking = true
