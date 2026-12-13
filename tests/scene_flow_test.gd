extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	main.name = "GameUnderTest"
	main.get_node("FadeTransition").duration = 0
	main.get_node("AudioStreamPlayer").autoplay = false
	root.add_child(main)
	var world := main.get_node("World") as Node3D
	var title := await _wait_for_scene(world, "TitleScreen")
	if not title:
		_fail("The title screen did not load")
		return
	var new_game := title.get_node("Control/MarginContainer/VBoxContainer/NewGameButton") as Button
	var fade_outs: Array[bool] = []
	main.get_node("FadeTransition").faded_out.connect(func(): fade_outs.append(true))
	new_game.pressed.emit()
	new_game.pressed.emit()
	var map := await _wait_for_scene(world, "InitialMap")
	if not map:
		_fail("New Game did not load the map under a renamed Main")
		return
	await process_frame
	if fade_outs.size() != 1 or world.get_child_count() != 1:
		_fail("Duplicate New Game requests must run a single transition")
		return
	main.queue_free()
	await process_frame
	print("Scene flow test passed")
	quit()

func _wait_for_scene(world: Node, scene_name: StringName) -> Node:
	var deadline := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < deadline:
		var scene := world.get_node_or_null(NodePath(scene_name))
		if scene:
			return scene
		await process_frame
	return null

func _fail(message: String) -> void:
	printerr("FAIL: ", message)
	quit(1)
