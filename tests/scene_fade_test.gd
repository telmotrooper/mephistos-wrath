extends SceneTree

var first_frame_brightness: Dictionary[StringName, int] = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("The scene fade test needs a graphical display")
		quit(1)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 450)
	var main = load("res://main.tscn").instantiate()
	var fade = main.get_node("FadeTransition")
	fade.duration = 0.6
	main.get_node("AudioStreamPlayer").autoplay = false
	var world: Node = main.get_node("World")
	world.child_entered_tree.connect(_sample_first_frame)
	root.add_child(main)
	var failed := false
	for scene_name in [&"TitleScreen", &"InitialMap"]:
		var deadline := Time.get_ticks_msec() + 12000
		while not first_frame_brightness.has(scene_name) and Time.get_ticks_msec() < deadline:
			await process_frame
		if not first_frame_brightness.has(scene_name):
			printerr("FAIL: ", scene_name, " did not render")
			quit(1)
			return
		var brightest_channel: int = first_frame_brightness[scene_name]
		if brightest_channel > 20:
			printerr("FAIL: ", scene_name, " appears above the fade in its first frame (brightness ", brightest_channel, ")")
			failed = true
		if scene_name == "TitleScreen":
			await fade.faded_in
			var button := world.get_node("TitleScreen/Control/MarginContainer/VBoxContainer/NewGameButton") as Button
			button.pressed.emit()
	main.queue_free()
	await process_frame
	if not failed:
		print("Scene fade test passed")
	quit(1 if failed else 0)

func _sample_first_frame(scene: Node) -> void:
	var scene_name := scene.name
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var brightest_channel := 0
	for channel in image.get_data():
		brightest_channel = maxi(brightest_channel, channel)
	first_frame_brightness[scene_name] = brightest_channel
