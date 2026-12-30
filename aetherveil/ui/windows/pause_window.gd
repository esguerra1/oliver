class_name PauseWindow
extends GameWindow
## Pausa (la partida sigue: es cooperativa), ajustes y jugadores con los que comerciar.


func build() -> void:
	var left := VBoxContainer.new()
	left.add_child(UiKit.button("Seguir", func() -> void: close_requested.emit()))
	if multiplayer.is_server() and not ui.arena.in_hub():
		left.add_child(UiKit.button("Volver a La Raíz Flotante", func() -> void:
			ui.arena.travel(&"hub")
			close_requested.emit()))
	left.add_child(UiKit.button("Salir al menú", func() -> void:
		SaveManager.save_game()
		NetworkManager.leave("")))
	left.add_child(UiKit.label("Comerciar con", UiKit.GOLD))
	var anyone := false
	for player: PlayerController in ui.get_tree().get_nodes_in_group(&"players"):
		if not player.is_local():
			anyone = true
			left.add_child(UiKit.button(player.display_name if player.display_name != "" else "Jugador", func() -> void:
				ui.arena.trades.ask(player.peer_id)
				ui.notice("Petición enviada")
				close_requested.emit()))
	if not anyone:
		left.add_child(UiKit.label("Nadie más en la partida", UiKit.DIM))
	if NetworkManager.room_code() != "":
		left.add_child(UiKit.label("Sala: %s" % NetworkManager.room_code(), Color("#8ff5e4")))
		left.add_child(UiKit.button("Invitar amigos", func() -> void:
			WebShell.invite(NetworkManager.room_code())
			ui.notice("Enlace de invitación listo para enviar", Color("#8ff5e4"))))
	if OS.has_feature("web"):
		left.add_child(UiKit.button("Pantalla completa", WebShell.fullscreen))
	var right := VBoxContainer.new()
	right.add_child(UiKit.label("Ajustes", UiKit.GOLD))
	right.add_child(_slider("Música", Settings.music, func(value: float) -> void: Settings.set_music(value)))
	right.add_child(_slider("Efectos", Settings.effects, func(value: float) -> void: Settings.set_effects(value)))
	right.add_child(_slider("Temblor", CameraShake.strength, func(value: float) -> void: Settings.set_shake(value)))
	var flashes: Button
	flashes = UiKit.button("Destellos: %s" % ("sí" if CharacterVisual.flashes else "no"), func() -> void:
		Settings.set_flashes(not CharacterVisual.flashes)
		flashes_text())
	flashes.name = "Flashes"
	right.add_child(flashes)
	var light := UiKit.button("", func() -> void: pass)
	var show_light := func() -> void: light.text = "Modo ligero: %s" % ("sí" if Settings.light else "no")
	light.pressed.connect(func() -> void:
		Settings.set_light(not Settings.light)
		show_light.call())
	show_light.call()
	right.add_child(light)
	right.add_child(UiKit.label("Joystick: mitad izquierda\nToca una habilidad: apunta sola\nArrástrala: apuntas tú\nMantén la cara y arrastra: gestos", UiKit.DIM) if TouchControls.active else UiKit.label("WASD mover · Clic atacar · Shift esquivar\nQ arma · E R C habilidades · Espacio Ultimate\n1 2 consumibles · Tab inventario · K talentos\nCtrl gestos", UiKit.DIM))
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 16)
	body.add_child(left)
	body.add_child(right)
	content.add_child(body)


func flashes_text() -> void:
	var button := find_child("Flashes", true, false) as Button
	button.text = "Destellos: %s" % ("sí" if CharacterVisual.flashes else "no")


func _slider(text: String, value: float, action: Callable) -> Control:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(90, 10)
	slider.value_changed.connect(action)
	var caption := UiKit.label(text)
	caption.custom_minimum_size.x = 40
	return UiKit.row([caption, slider])
