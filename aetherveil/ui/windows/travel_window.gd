class_name TravelWindow
extends GameWindow
## La barca de Bram: a tu isla, a la de alguien del grupo o a la de un amigo conectado.


func build() -> void:
	Social.changed.connect(refresh)


func on_close() -> void:
	Social.changed.disconnect(refresh)


func refresh() -> void:
	UiKit.clear(content)
	var home := ui.arena.home
	var leader := multiplayer.is_server()
	var me := multiplayer.get_unique_id()
	content.add_child(UiKit.paragraph("«Sube, que el Velo está en calma.» %s" % ("El grupo viaja junto." if leader else "Se lo pediremos al líder del grupo."), 300))
	if home.owner_peer != 0:
		_line(&"portal", "La Raíz Flotante", "Volver a la plaza", func() -> void:
			if leader:
				ui.arena.travel(&"hub")
			else:
				ui.notice("El líder decide cuándo volver"))
	if home.owner_peer != me:
		_line(&"island", "Tu Isla del Nexo", _summary(), func() -> void: _sail(me))
	for player: PlayerController in ui.get_tree().get_nodes_in_group(&"players"):
		if player.peer_id != me and player.peer_id != home.owner_peer:
			_line(&"home", "Isla de %s" % player.display_name, "En tu grupo", func() -> void: _sail(player.peer_id))
	content.add_child(UiKit.label("Amigos conectados", UiKit.GOLD))
	var anyone := false
	var friends: Dictionary = Social.book("friends")
	for tag: String in friends:
		var code := Social.open_room(tag)
		if code != "":
			anyone = true
			_line(&"friends", Social.name_of(tag), "Entra en su sala y zarpad desde allí", func() -> void: Social.room_wanted.emit(code))
	if not anyone:
		content.add_child(UiKit.label("Nadie tiene la sala abierta ahora mismo.", UiKit.DIM))


func _summary() -> String:
	var built := 0
	for id in profile.home.levels:
		built += 1 if profile.home.levels[id] > 0 else 0
	return "Sin construir: te espera" if built == 0 else "%d de 4 parcelas construidas" % built


func _line(icon: StringName, name: String, under: String, action: Callable) -> void:
	var words := UiKit.label("%s\n%s" % [name, under])
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	var go := UiKit.button("Zarpar", func() -> void:
		action.call()
		close_requested.emit())
	go.custom_minimum_size = Vector2(56, 20)
	var picture := UiKit.icon(icon) if ResourceLoader.exists("res://assets/icons/small/%s.png" % icon) else UiKit.icon(&"home")
	content.add_child(UiKit.row([picture, words, go]))


func _sail(owner: int) -> void:
	ui.arena.sail(owner)
	if not multiplayer.is_server():
		ui.notice("Petición enviada al líder")
