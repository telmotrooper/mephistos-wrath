extends Node3D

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

var nav_indicator: Node3D
var active := false

signal enemy_targeted

func _ready() -> void:
	zoom = %SpringArm3D.spring_length

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		horizontal -= event.relative.x * mouse_sensitivity
		if get_viewport().get_camera_3d().name == "CharacterCamera":
			vertical += event.relative.y * mouse_sensitivity
	
	if active:
		if get_viewport().get_camera_3d() == %TacticalCamera and event.is_action_pressed("zoom_in"):
			grab_camera(%CharacterCamera)
		elif Input.is_action_just_released("right_mouse_button") and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			navigate()
	
	if get_viewport().get_camera_3d().name == "CharacterCamera":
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

func grab_camera(target_camera: Camera3D = null, skip_animation = false) -> void:
	if target_camera:
		GameState.camera_mode = target_camera.name
	
	var existing_camera = get_viewport().get_camera_3d()
	if existing_camera == target_camera:
		return

	if not target_camera:
		target_camera = %CharacterCamera if GameState.camera_mode == "CharacterCamera" else %TacticalCamera
	
	if skip_animation:
		target_camera.make_current()
	else:
		GameState.transition_camera.global_transform.origin = existing_camera.global_transform.origin
		GameState.transition_camera.global_rotation_degrees = existing_camera.global_rotation_degrees
		GameState.transition_camera.make_current()
		
		var tween = create_tween()
		tween.tween_property(GameState.transition_camera, "global_transform", target_camera.global_transform, 0.25)
		tween.tween_callback(func(): target_camera.make_current())

func navigate() -> void:
	var target_camera = %CharacterCamera if zoom < max_zoom else %TacticalCamera
	var mouse_position = get_viewport().get_mouse_position()
	var ray_length = 100
	var from = target_camera.project_ray_origin(mouse_position)
	var to = from + target_camera.project_ray_normal(mouse_position) * ray_length
	var space = get_world_3d().direct_space_state
	var ray_query = PhysicsRayQueryParameters3D.new()
	ray_query.set_collision_mask(0b011) # Only collide with layers 1 (character) and 2 (floor).
	ray_query.from = from
	ray_query.to = to
	var result = space.intersect_ray(ray_query)
	if len(result):
		if is_instance_valid(nav_indicator):
			nav_indicator.queue_free()
		
		if result.collider.is_in_group("enemies"):
			enemy_targeted.emit(result.collider)
		else:
			%NavigationAgent3D.set_target_position(result.position)
			nav_indicator = load("res://navigation_indicator.tscn").instantiate()
			get_parent().add_child(nav_indicator)
			nav_indicator.global_transform.origin = result.position
			$"..".navigating = true
