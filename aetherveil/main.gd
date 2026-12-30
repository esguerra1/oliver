class_name Main
extends Node
## Une menú, red, arena e interfaz. También admite argumentos para probar sin menú:
##   godot --path . -- --host --race=galid          empieza en la Arboleda
##   godot --path . -- --hub                        empieza en La Raíz Flotante
##   godot --path . -- --join=127.0.0.1 --race=noctalid

const ARENA: PackedScene = preload("res://world/arena.tscn")

var arena: Arena
var menu: MainMenu
var ui: GameUi


func _ready() -> void:
	NetworkManager.session_started.connect(_on_session_started)
	NetworkManager.session_ended.connect(_on_session_ended)
	Input.set_custom_mouse_cursor(preload("res://assets/ui/cursor.png"), Input.CURSOR_ARROW, Vector2(22, 22))
	_show_menu("")
	_read_arguments()


func _show_menu(message: String) -> void:
	if menu == null:
		menu = MainMenu.new()
		menu.host_pressed.connect(_host.bind(&"hub"))
		menu.join_pressed.connect(func(address: String) -> void: _report(NetworkManager.join(address)))
		$UI.add_child(menu)
	menu.show_status(message)
	Sfx.music(&"hub")


func _host(start: StringName) -> void:
	Arena.start_map = start
	_report(NetworkManager.host())


func _report(error: Error) -> void:
	if error != OK:
		menu.show_status("Error de red: %s" % error_string(error))


func _on_session_started() -> void:
	menu.queue_free()
	menu = null
	arena = ARENA.instantiate()
	add_child(arena)
	ui = GameUi.new()
	$UI.add_child(ui)
	ui.bind_arena(arena)
	arena.spawner.local_player_spawned.connect(ui.bind)
	arena.spawner.request_join(SaveManager.profile.race, SaveManager.profile.loadout())


func _on_session_ended(reason: String) -> void:
	if is_instance_valid(arena):
		arena.queue_free()
	if is_instance_valid(ui):
		ui.queue_free()
	_show_menu(reason)


func _read_arguments() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--race="):
			SaveManager.profile.race = StringName(arg.trim_prefix("--race="))
		elif arg.begins_with("--name="):
			SaveManager.profile.player_name = PlayerProfile.clean_name(arg.trim_prefix("--name="))
	for arg in args:
		if arg == "--host":
			_host(&"grove")
		elif arg == "--hub":
			_host(&"hub")
		elif arg.begins_with("--join="):
			_report(NetworkManager.join(arg.trim_prefix("--join=")))
