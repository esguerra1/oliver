class_name Main
extends Node
## Une menú, red, arena e interfaz. También admite argumentos para probar sin menú:
##   godot --path . -- --host --race=galid          empieza en la Arboleda
##   godot --path . -- --hub                        empieza en La Raíz Flotante
##   godot --path . -- --join=127.0.0.1 --race=noctalid
##   godot --path . -- --jefe=coloso                 prueba un jefe (BossTrial)

const ARENA: PackedScene = preload("res://world/arena.tscn")

var arena: Arena
var menu: MainMenu
var menu_world: MenuWorld
var ui: GameUi


func _ready() -> void:
	NetworkManager.session_started.connect(_on_session_started)
	NetworkManager.session_ended.connect(_on_session_ended)
	Input.set_custom_mouse_cursor(preload("res://assets/ui/cursor.png"), Input.CURSOR_ARROW, Vector2(22, 22))
	TouchControls.detect()
	_watch_orientation()
	var toasts := SocialToasts.new()
	toasts.service_wanted.connect(func(id: StringName) -> void:
		if is_instance_valid(ui):
			ui.open_service(id, null)
		elif menu != null:
			menu.open_window(id))
	$UI.add_child(toasts)
	Social.room_wanted.connect(_go_to_room)
	NetworkManager.progress.connect(func(text: String) -> void:
		if menu != null:
			menu.show_status(text))
	_show_menu(WebShell.REASONS.get(WebShell.last_closure, ""))
	_read_arguments()
	var trial := BossTrial.wanted()
	if trial != &"":
		add_child(BossTrial.new(trial))
	elif WebShell.should_resume():
		_resume.call_deferred()
	elif OS.get_cmdline_user_args().is_empty() or "--splash" in OS.get_cmdline_user_args():
		var splash := StudioSplash.new()
		splash.tree_exited.connect(func() -> void:
			if menu != null and menu.is_inside_tree():
				menu.welcome())
		$UI.add_child(splash)


## Con el celular en vertical no caben los controles: se pide girarlo.
func _watch_orientation() -> void:
	var cover := ColorRect.new()
	cover.color = UiKit.INK
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.z_index = 100
	var text := UiKit.label("Gira el celular", UiKit.GOLD, true)
	text.add_theme_font_size_override(&"font_size", 40)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover.add_child(text)
	$UI.add_child(cover)
	var update := func() -> void:
		var view := get_viewport().get_visible_rect().size
		cover.visible = TouchControls.active and view.y > view.x
	get_viewport().size_changed.connect(update)
	update.call()


func _show_menu(message: String) -> void:
	if menu == null:
		menu_world = MenuWorld.new()
		add_child(menu_world)
		menu = MainMenu.new()
		menu.host_pressed.connect(func() -> void: _host(Awakening.start(SaveManager.profile)))
		menu.resume_pressed.connect(_resume)
		menu.join_pressed.connect(func(address: String) -> void: _report(NetworkManager.join(address)))
		$UI.add_child(menu)
	menu.show_status(message)
	Sfx.music(&"menu")


func _host(start: StringName, code: String = "") -> void:
	Arena.start_map = start
	_report(NetworkManager.host(NetworkManager.DEFAULT_PORT, code))


## Entrar en la sala de un amigo con un toque: se deja la partida actual y se entra en la suya.
func _go_to_room(code: String) -> void:
	SaveManager.save_game()
	if arena != null:
		await NetworkManager.leave()
	if menu != null:
		if SaveManager.profile.player_name == "":
			SaveManager.profile.player_name = "Viajero"
		menu.show_status("Entrando en la sala %s…" % code)
		_report(NetworkManager.join(code))


## Vuelve a la sala de hace un momento: el anfitrión la reabre con el mismo código; el invitado entra otra vez.
func _resume() -> void:
	var room := WebShell.recent_room()
	if room.is_empty():
		return
	if room.get("host", false):
		_host(Awakening.start(SaveManager.profile), str(room.code))
	else:
		menu.show_status("Volviendo a la sala %s…" % room.code)
		_report(NetworkManager.join(str(room.code)))


func _report(error: Error) -> void:
	if error != OK:
		menu.show_status("Escribe el código de 5 letras de la sala." if error == ERR_INVALID_PARAMETER else "Error de red: %s" % error_string(error))


func _on_session_started() -> void:
	if menu != null:
		menu.queue_free()
		menu = null
		menu_world.queue_free()
		remove_child(menu_world)
		menu_world = null
	if not BossTrial.on:
		WebShell.set_playing(true, NetworkManager.room_code(), multiplayer.is_server())
	arena = ARENA.instantiate()
	add_child(arena)
	ui = GameUi.new()
	$UI.add_child(ui)
	ui.bind_arena(arena)
	arena.spawner.local_player_spawned.connect(ui.bind)
	arena.spawner.request_join(SaveManager.profile.race, SaveManager.profile.loadout())


func _on_session_ended(reason: String) -> void:
	SaveManager.save_game()
	if not NetworkManager.rejoining:
		WebShell.set_playing(false)
	# Fuera del árbol ya: si se vuelve a entrar enseguida, dos partidas a la vez se mezclarían.
	# La interfaz primero, porque consulta a los jugadores.
	for part: Node in [ui, arena]:
		if is_instance_valid(part):
			part.get_parent().remove_child(part)
			part.queue_free()
	ui = null
	arena = null
	_show_menu(reason)
	if NetworkManager.trouble != &"":
		menu.show_trouble(NetworkManager.trouble, reason, NetworkManager.wanted_room())


func _read_arguments() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--race="):
			SaveManager.profile.adopt_race(StringName(arg.trim_prefix("--race=")))
		elif arg.begins_with("--name="):
			SaveManager.profile.player_name = PlayerProfile.clean_name(arg.trim_prefix("--name="))
	for arg in args:
		if arg == "--report":
			# Para tests/rejoin_smoke.sh.
			NetworkManager.session_started.connect(func() -> void: printerr("session_started"))
			NetworkManager.session_ended.connect(func(reason: String) -> void: printerr("session_ended ", reason))
		elif arg == "--host":
			_host(&"grove")
		elif arg == "--hub":
			_host(&"hub")
		elif arg.begins_with("--join="):
			_report(NetworkManager.join(arg.trim_prefix("--join=")))
