class_name PauseWindow
extends GameWindow
## Pausa (la partida sigue: es cooperativa), ajustes y jugadores con los que comerciar.


func build() -> void:
	var left := VBoxContainer.new()
	left.add_child(UiKit.button("Seguir", func() -> void: close_requested.emit()))
	if ui.arena.night.on:
		left.add_child(UiKit.button("Ya sé jugar: saltar la introducción", func() -> void:
			close_requested.emit()
			ui.arena.night.skip()))
	elif multiplayer.is_server() and not ui.arena.in_hub():
		left.add_child(UiKit.button("Volver a La Raíz Flotante", func() -> void:
			ui.arena.travel(&"hub")
			close_requested.emit()))
	left.add_child(UiKit.button("Salir al menú", func() -> void:
		SaveManager.save_game()
		NetworkManager.leave("")))
	if CloudSave.available():
		left.add_child(UiKit.label("Cuenta: Vinculado" if CloudSave.linked() else "Cuenta: Invitado", Color("#8df0a0") if CloudSave.linked() else Color("#ffb35c")))
		left.add_child(UiKit.button("Ver cuenta" if CloudSave.linked() else "Crear cuenta (no pierdas tu progreso)", func() -> void: service_wanted.emit(&"account")))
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
		var code := NetworkManager.room_code()
		left.add_child(UiKit.row([UiKit.button("Copiar código", func() -> void:
			WebShell.copy(code)
			ui.notice("Código %s copiado" % code, Color("#8ff5e4"))), UiKit.button("Copiar enlace", func() -> void:
			WebShell.copy(WebShell.room_link(code))
			ui.notice("Enlace copiado: quien lo abra entra directo", Color("#8ff5e4")))]))
		left.add_child(UiKit.row([UiKit.button("WhatsApp", func() -> void: WebShell.whatsapp(code)), UiKit.button("Enviar invitación", func() -> void: WebShell.invite(code))]))
	if OS.has_feature("web"):
		left.add_child(UiKit.button("Pantalla completa", WebShell.fullscreen))
	var right := VBoxContainer.new()
	var switches := GridContainer.new()
	switches.columns = 2
	right.add_child(UiKit.label("Ajustes", UiKit.GOLD))
	right.add_child(_slider("Música", Settings.music, func(value: float) -> void: Settings.set_music(value)))
	right.add_child(_slider("Efectos", Settings.effects, func(value: float) -> void: Settings.set_effects(value)))
	var calm := UiKit.button("", func() -> void: pass)
	var show_calm := func() -> void: calm.text = "Reducir sacudida de cámara: %s" % ("no" if CameraShake.strength > 0.5 else "sí" if CameraShake.strength > 0.0 else "quitarla")
	calm.pressed.connect(func() -> void:
		# Normal -> reducida -> sin sacudida.
		Settings.set_shake(Settings.CALM_SHAKE if CameraShake.strength > 0.5 else 0.0 if CameraShake.strength > 0.0 else 1.0)
		show_calm.call())
	show_calm.call()
	right.add_child(calm)
	if TouchControls.active:
		var opacity := _slider("Botones", Settings.controls, func(value: float) -> void: Settings.set_controls(value))
		(opacity.get_child(1) as HSlider).min_value = 0.2
		right.add_child(opacity)
	var flashes: Button
	flashes = UiKit.button("Destellos: %s" % ("sí" if CharacterVisual.flashes else "no"), func() -> void:
		Settings.set_flashes(not CharacterVisual.flashes)
		flashes_text())
	flashes.name = "Flashes"
	right.add_child(_graphics())
	right.add_child(_ally_fx())
	right.add_child(switches)
	switches.add_child(flashes)
	var net := UiKit.button("", func() -> void: pass)
	var show_net := func() -> void: net.text = "FPS y ping: %s" % ("sí" if Settings.show_net else "no")
	net.pressed.connect(func() -> void:
		Settings.set_show_net(not Settings.show_net)
		show_net.call())
	show_net.call()
	switches.add_child(net)
	if not TouchControls.active:
		var hold := UiKit.button("", func() -> void: pass)
		var show_hold := func() -> void: hold.text = "Mantener para apuntar: %s" % ("sí" if Settings.hold_to_aim else "no")
		hold.pressed.connect(func() -> void:
			Settings.set_hold_to_aim(not Settings.hold_to_aim)
			show_hold.call())
		show_hold.call()
		right.add_child(hold)
	if TouchControls.active:
		var buzz := UiKit.button("", func() -> void: pass)
		var show_buzz := func() -> void: buzz.text = "Vibración: %s" % ("sí" if Settings.haptics else "no")
		buzz.pressed.connect(func() -> void:
			Settings.set_haptics(not Settings.haptics)
			Settings.buzz(40)
			show_buzz.call())
		show_buzz.call()
		switches.add_child(buzz)
	right.add_child(UiKit.label("Joystick: mitad izquierda\nHabilidad: toca, o arrastra para apuntar\nDoble toque: marcar un punto", UiKit.DIM) if TouchControls.active else UiKit.label("WASD mover · Clic atacar · Shift esquivar\nQ arma · E R C habilidades · Espacio Ultimate\n1 2 consumibles · Tab inventario · K talentos\nCtrl gestos · G marcar", UiKit.DIM))
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 16)
	# Con sala, cuenta y compañeros la columna crece: se desliza en vez de salirse de la pantalla.
	var scroll := TouchScroll.new()
	scroll.custom_minimum_size = Vector2(186, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.mouse_filter = MOUSE_FILTER_PASS
	scroll.add_child(left)
	body.add_child(scroll)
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


func _graphics() -> VBoxContainer:
	var names := Settings.QUALITIES.duplicate()
	names[&"auto"] = "Predet."
	return _choices(names, func() -> StringName: return Settings.quality, Settings.set_quality, func() -> String:
		return "Gráficos: %s" % Settings.QUALITIES[Settings.quality] + (" (ahora %s)" % ["Bajo", "Medio", "Alto"][Settings.tier] if Settings.quality == &"auto" else ""))


func _ally_fx() -> VBoxContainer:
	return _choices({ &"low": "Bajo", &"medium": "Medio", &"high": "Alto" }, func() -> StringName: return Settings.ally_fx, Settings.set_ally_fx, func() -> String: return "Efectos de aliados")


## Una fila de botones con el elegido marcado. `caption` da el texto de encima, que puede cambiar al elegir.
func _choices(names: Dictionary[StringName, String], chosen: Callable, choose: Callable, caption: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	var title := UiKit.label("", UiKit.DIM)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 2)
	box.add_child(title)
	box.add_child(line)
	var paint := func() -> void:
		title.text = caption.call()
		for button: Button in line.get_children():
			var on: bool = button.name == String(chosen.call())
			button.add_theme_color_override(&"font_color", UiKit.GOLD if on else UiKit.TEXT)
			button.add_theme_stylebox_override(&"normal", UiKit.box("button_hover" if on else "button", 4, 4))
	for id in names:
		var button := UiKit.button(names[id], func() -> void:
			choose.call(id)
			paint.call())
		button.name = String(id)
		line.add_child(button)
	paint.call()
	return box
