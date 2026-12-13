extends Node3D

signal enemy_targeted(enemy: Node3D)
signal move_requested(position: Vector3)

var mouse_sensitivity := 0.5
var horizontal := 0.0
var vertical := 0.0
var h_acceleration := 10.0
var v_acceleration := 10.0
var cam_acceleration := 10.0

const ZOOM_STEP := 0.5
var min_zoom := 2
var max_zoom := 5
var zoom: float

var active := false
var transition: Tween

func _ready() -> void:
	zoom = %SpringArm3D.spring_length

func _input(event: InputEvent) -> void:
	var current_camera := get_viewport().get_camera_3d()
	if not current_camera:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		horizontal -= event.relative.x * mouse_sensitivity
		if current_camera.name == "CharacterCamera":
			vertical += event.relative.y * mouse_sensitivity
	
	if active:
		if current_camera == %TacticalCamera and event.is_action_pressed("zoom_in"):
			grab_camera(%CharacterCamera)
		elif event is InputEventMouseButton and event.is_action_released("right_mouse_button") and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			_request_target(event.position)
	
	if current_camera.name == "CharacterCamera":
		if event.is_action_pressed("zoom_in") and zoom > min_zoom:
			zoom -= ZOOM_STEP
		
		elif event.is_action_pressed("zoom_out"):
			if zoom < max_zoom:
				zoom += ZOOM_STEP
			elif active:
				grab_camera(%TacticalCamera)

func _physics_process(delta: float) -> void:
	vertical = clamp(vertical, -40, 50)
	%HorizontalPivot.rotation_degrees.y = lerp(%HorizontalPivot.rotation_degrees.y, horizontal, delta * h_acceleration)
	%VerticalPivot.rotation_degrees.x = lerp(%VerticalPivot.rotation_degrees.x, vertical, delta * v_acceleration)
	%TacticalCameraPivot.rotation_degrees.y = lerp(%TacticalCameraPivot.rotation_degrees.y, horizontal, delta * h_acceleration)
	%SpringArm3D.spring_length = lerp(%SpringArm3D.spring_length, zoom, delta * cam_acceleration)

func set_active(value: bool, skip_animation: bool) -> void:
	active = value
	if active:
		grab_camera(null, skip_animation)
	elif transition:
		transition.kill()

func get_horizontal_rotation() -> float:
	return %HorizontalPivot.global_rotation.y

func grab_camera(target_camera: Camera3D = null, skip_animation = false) -> void:
	if target_camera:
		GameState.camera_mode = target_camera.name
	
	if not target_camera:
		target_camera = %CharacterCamera if GameState.camera_mode == "CharacterCamera" else %TacticalCamera
	
	var existing_camera := get_viewport().get_camera_3d()
	if existing_camera == target_camera:
		return
	if transition:
		transition.kill()
	if skip_animation or not existing_camera:
		target_camera.make_current()
	else:
		var transition_camera: Camera3D = GameState.transition_camera
		var start_transform := existing_camera.global_transform
		transition_camera.global_transform = start_transform
		transition_camera.make_current()

		var update_blend := func(weight: float) -> void:
			var target_transform := target_camera.global_transform
			transition_camera.global_transform = start_transform.interpolate_with(target_transform, weight)
			if weight >= 1.0:
				target_camera.make_current()
		transition = create_tween()
		transition.tween_method(update_blend, 0.0, 1.0, 0.25)

func _request_target(mouse_position: Vector2) -> void:
	var target_camera := get_viewport().get_camera_3d()
	if not target_camera:
		return
	var ray_length = 100
	var from = target_camera.project_ray_origin(mouse_position)
	var to = from + target_camera.project_ray_normal(mouse_position) * ray_length
	var space = get_world_3d().direct_space_state
	var ray_query = PhysicsRayQueryParameters3D.new()
	ray_query.set_collision_mask(0b011) # Only collide with layers 1 (character) and 2 (floor).
	ray_query.from = from
	ray_query.to = to
	var result = space.intersect_ray(ray_query)
	if result.is_empty():
		return
	if result.collider.is_in_group("enemies"):
		enemy_targeted.emit(result.collider)
	else:
		move_requested.emit(result.position)
