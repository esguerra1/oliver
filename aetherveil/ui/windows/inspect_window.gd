class_name InspectWindow
extends GameWindow
## Tarjeta de inspección de otro jugador, de los del hub o de la lista de amigos.

## { tag, card } (véase SocialBook.read_card)
static var subject: Dictionary = {}


func build() -> void:
	if not subject.has("card"):
		close_requested.emit.call_deferred()
		return
	var card: Dictionary = subject.card
	var tag: String = subject.tag
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	var stand := PreviewStand.new()
	body.add_child(stand)
	stand.show_card(card)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 176
	body.add_child(side)
	content.add_child(body)
	var race := RaceDB.get_race(StringName(card.r))
	side.add_child(UiKit.label(card.n if card.n != "" else "Viajero", UiKit.GOLD, true))
	if Titles.label(card.t) != "":
		side.add_child(UiKit.label("«%s»" % Titles.label(card.t), Titles.color(card.t)))
	side.add_child(UiKit.label("%s · nivel %d · %s" % [race.display_name, card.l, race.role]))
	side.add_child(UiKit.label("%s · %d de %d sellos" % [Seals.title(card.s), card.s, Seals.PRIZES.size()], Color("#8ff5e4")))
	var here := _here(tag)
	var now := Social.state_of(tag)
	side.add_child(UiKit.label(("%s · %s" % [tag, "En tu sala" if here else Social.STATES[now]]) if tag != "" else "Sin tag", UiKit.DIM))
	for id: String in card.w:
		var weapon := ItemDB.WEAPONS[StringName(id)]
		side.add_child(UiKit.row([UiKit.icon(weapon.basic_attack.icon), UiKit.label(weapon.display_name, weapon.color)]))
	if card.p != "":
		var pet: Dictionary = PetDB.ALL[StringName(card.p)]
		side.add_child(UiKit.label("Mascota: %s, nivel %d" % [pet.name, card.pl], pet.color))
	else:
		side.add_child(UiKit.label("Sin mascota", UiKit.DIM))
	var line := HBoxContainer.new()
	content.add_child(line)
	var friend := Social.is_friend(tag)
	var asked: bool = Social.book("sent").has(tag)
	_act(line, "Ya sois amigos" if friend else "Solicitud enviada" if asked else "Añadir amigo", tag != "" and not friend and not asked, func() -> void:
		if tell(Social.ask(tag), "Solicitud enviada a %s" % tag):
			close_requested.emit())
	_act(line, "En tu sala" if here else "Invitar", friend and not here and now != &"off", func() -> void: tell(Social.invite(tag), "Invitación enviada"))
	_act(line, "Susurrar", friend, func() -> void:
		ChatWindow.channel = StringName(tag)
		service_wanted.emit(&"chat"))
	if friend:
		_act(line, "Quitar", true, func() -> void:
			Social.forget(tag)
			close_requested.emit())


func _act(line: HBoxContainer, text: String, enabled: bool, action: Callable) -> void:
	var button := UiKit.big_button(text, action, enabled)
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(button)


func _here(tag: String) -> bool:
	return tag != "" and get_tree().get_nodes_in_group(&"players").any(func(player: PlayerController) -> bool: return player.tag == tag)
