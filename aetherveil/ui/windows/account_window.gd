class_name AccountWindow
extends GameWindow
## Entrar, crear cuenta o jugar como invitado. Solo pide cosas a CloudSave y enseña lo que contesta.

var _page: int = 0
var _pages: VBoxContainer
var _status: Label
var _busy: bool = false
## Lo escrito no se pierde al cambiar de pestaña.
var _typed: Dictionary[String, String] = {}


func build() -> void:
	_pages = VBoxContainer.new()
	_pages.custom_minimum_size.x = 250
	content.add_child(_pages)
	_status = UiKit.paragraph("", 250, Color("#ff8a8a"))
	content.add_child(_status)
	# Dentro de una partida solo se puede vincular lo que se está jugando.
	_page = 1 if ui != null else 0
	CloudSave.state_changed.connect(_paint)
	_paint()


func _paint() -> void:
	if _busy:
		return
	UiKit.clear(_pages)
	if not CloudSave.available():
		_pages.add_child(UiKit.paragraph("Las cuentas funcionan en la versión web. Aquí tu partida se guarda en este equipo.", 250, UiKit.TEXT))
	elif CloudSave.linked():
		_paint_linked()
	else:
		_paint_guest()
	_center.call_deferred()


func _paint_linked() -> void:
	_pages.add_child(UiKit.label("Estado: Vinculado", Color("#8df0a0")))
	_pages.add_child(UiKit.label(CloudSave.email, UiKit.TEXT))
	_pages.add_child(UiKit.label(str(profile.social.tag), UiKit.DIM))
	_pages.add_child(UiKit.paragraph(["", "Progreso guardado.", "Sincronizando…", "Sin conexión: se guarda en este aparato y se subirá al volver."][CloudSave.state], 250))
	_local_note()
	_pages.add_child(UiKit.big_button("Cerrar sesión", func() -> void:
		if ui != null:
			NetworkManager.leave("")
		CloudSave.logout()
		close_requested.emit()))


func _paint_guest() -> void:
	_pages.add_child(UiKit.paragraph("Invitado — ¡Crea una cuenta para no perder tu progreso!", 250, UiKit.GOLD))
	if ui == null:
		_pages.add_child(UiKit.tabs(["Iniciar sesión", "Crear cuenta"], _page, func(i: int) -> void:
			_page = i
			_status.text = ""
			_paint()))
	if _page == 1:
		_entry("name", "Nombre", PlayerProfile.NAME_LENGTH)
		if _typed.get("name", "") == "" and profile.player_name != "Viajero":
			(_pages.find_child("name", true, false) as LineEdit).text = profile.player_name
			_typed["name"] = profile.player_name
	_entry("email", "Correo", 120)
	_entry("password", "Contraseña", 64, true)
	if _page == 1:
		_entry("again", "Repítela", 64, true)
		_pages.add_child(UiKit.big_button("Crear cuenta", _register))
		_pages.add_child(UiKit.label("Tu progreso de invitado se queda en la cuenta.", UiKit.DIM))
	else:
		_pages.add_child(UiKit.big_button("Entrar", func() -> void: _ask(func(done: Callable) -> void: CloudSave.login(_typed.get("email", ""), _typed.get("password", ""), done))))
		_pages.add_child(UiKit.button("¿Olvidaste tu contraseña?", _forgot))
	if ui == null:
		_pages.add_child(UiKit.row([UiKit.button("Continuar con Google", func() -> void: _ask(CloudSave.google)), UiKit.space(), UiKit.button("Jugar como invitado", func() -> void:
			CloudSave.play_as_guest()
			close_requested.emit())]))
	_local_note()


func _local_note() -> void:
	if CloudSave.only_here():
		_pages.add_child(UiKit.paragraph("Modo local: la cuenta solo existe en este navegador hasta que se conecte la nube.", 250, UiKit.DIM))


func _entry(id: String, caption: String, limit: int, secret: bool = false) -> void:
	var field := UiKit.field("", limit, caption, false, secret)
	field.name = id
	field.text = _typed.get(id, "")
	field.size_flags_horizontal = SIZE_EXPAND_FILL
	field.text_changed.connect(func(text: String) -> void: _typed[id] = text)
	var words := UiKit.label(caption)
	words.custom_minimum_size.x = 52
	_pages.add_child(UiKit.row([words, field]))


func _register() -> void:
	var called := PlayerProfile.clean_name(_typed.get("name", ""))
	if called == "":
		_tell("Escribe tu nombre")
	elif _typed.get("password", "") != _typed.get("again", ""):
		_tell("Las contraseñas no coinciden")
	else:
		profile.player_name = called
		Social.introduce()
		# bind añade los argumentos detrás; aquí van delante de `done`.
		_ask(func(done: Callable) -> void: CloudSave.register(_typed.get("email", ""), _typed.get("password", ""), done))


func _forgot() -> void:
	CloudSave.reset_password(_typed.get("email", ""), func(error: String) -> void:
		if is_inside_tree():
			_tell(error if error != "" else "Te enviamos un correo para cambiarla.", error == ""))


func _ask(action: Callable) -> void:
	if _busy:
		return
	_busy = true
	_tell("Un momento…", true)
	action.call(func(error: String) -> void:
		_busy = false
		if not is_inside_tree():
			return
		_tell(error)
		if error == "":
			_typed.erase("password")
			_typed.erase("again")
			tell("", "Bienvenido, %s" % profile.player_name)
			if ui == null:
				close_requested.emit()
			else:
				_paint())


func _tell(text: String, good: bool = false) -> void:
	_status.text = text
	_status.add_theme_color_override(&"font_color", Color("#8ff5e4") if good else Color("#ff8a8a"))


func closes_outside() -> bool:
	return not CloudSave.must_choose()
