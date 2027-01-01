extends SceneTree
var main
func _initialize() -> void:
	root.content_scale_size = Vector2i(480, 480); _run()
func _run() -> void:
	main = load("res://main.tscn").instantiate(); root.add_child(main)
	await create_timer(0.3).timeout
	root.get_node("SaveManager").profile.wake = 0
	main._host(&"grove")
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	while not main.ui.opening.playing: await process_frame
	var was := -2
	while main.ui.opening.playing:
		if main.ui.opening._cut != was: was = main.ui.opening._cut; print("MARCA corte", was, " ", Engine.get_process_frames())
		main.ui.opening._rows = PackedStringArray()
		await process_frame
	print("MARCA fin ", Engine.get_process_frames()); quit()
