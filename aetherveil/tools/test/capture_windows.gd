extends SceneTree
## Captura el menú, el hub y cada ventana. Uso: tools/test/capture.sh tools/test/capture_windows.gd [--touch]
var main: Node
var kind := "pc"

func _initialize() -> void:
	if "--touch" in OS.get_cmdline_user_args():
		kind = "tel"
		load("res://ui/touch_controls.gd").set_active(true)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	create_timer(80.0).timeout.connect(quit)
	_run()

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func snap(title: String) -> void:
	await wait(0.35)
	var path := "%s/shots/%s_%s.png" % [OS.get_environment("VELO_TMP"), kind, title]
	root.get_texture().get_image().save_png(path)
	print("captura ", path)

func _run() -> void:
	await wait(0.4)
	root.get_node("SaveManager").profile.player_name = "Luna"
	await snap("menu")
	main._host(&"hub")
	await wait(1.8)
	await snap("hub")
	for id: StringName in [&"inventory", &"forge", &"shop", &"tavern", &"bazaar", &"talents", &"contracts", &"portal", &"pause", &"social", &"chat", &"menu", &"guides", &"account"]:
		if main.ui.SERVICES.has(id):
			main.ui.open_service(id, null)
			await snap(String(id))
	quit()
