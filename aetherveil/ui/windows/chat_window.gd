class_name ChatWindow
extends GameWindow
## Chat: Hub, Escuadrón y Susurros, con cuatro frases rápidas de un toque.

const COLORS: Dictionary[StringName, Color] = { &"local": Color("#ffd98a"), &"party": Color("#b9a4ff"), &"whisper": Color("#ff9fd0") }

## &"local", &"party", &"whisper" (elegir a quién) o el tag de un amigo.
static var channel: StringName = &"local"
static var _open: ChatWindow

var _tabs: HBoxContainer
var _scroll: ScrollContainer
var _log: VBoxContainer
var _quick: HBoxContainer
var _field: LineEdit
var _send: Button
var _stale: bool = false


## ¿Hay a la vista una conversación con ese amigo?
static func reading(tag: String) -> bool:
	return is_instance_valid(_open) and _open.is_inside_tree() and channel == StringName(tag)


func build() -> void:
	_open = self
	if channel == &"local" and Social.state == &"run":
		channel = &"party"
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(340, 104)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_log = VBoxContainer.new()
	_log.size_flags_horizontal = SIZE_EXPAND_FILL
	_log.add_theme_constant_override(&"separation", 1)
	_scroll.add_child(_log)
	content.add_child(_scroll)
	_quick = HBoxContainer.new()
	content.add_child(_quick)
	for phrase in Social.QUICK:
		var button := UiKit.button(phrase, func() -> void: _say(phrase))
		button.custom_minimum_size = Vector2(0, 20)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		_quick.add_child(button)
	var line := HBoxContainer.new()
	_field = UiKit.field("Escribe un mensaje…", SocialBook.TEXT_LIMIT, "Mensaje", true)
	_field.size_flags_horizontal = SIZE_EXPAND_FILL
	_field.text_submitted.connect(func(_text: String) -> void: _say(_field.text))
	line.add_child(_field)
	_send = UiKit.button("Enviar", func() -> void: _say(_field.text))
	_send.custom_minimum_size = Vector2(56, 20)
	line.add_child(_send)
	content.add_child(line)
	Social.chatted.connect(func(_channel: StringName, _author: String, _text: String, _peer: int) -> void: _stale = true)
	Social.changed.connect(func() -> void: _stale = true)
	if not TouchControls.active:
		_field.grab_focus.call_deferred()


func _process(_delta: float) -> void:
	_send.disabled = Social.cooldown > 0.0
	if _stale:
		_stale = false
		refresh()


func _whispering() -> bool:
	return channel not in [&"local", &"party"]


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_log)
	var tab := 0 if channel == &"local" else 1 if channel == &"party" else 2
	var waiting := Social.unread()
	_tabs.add_child(UiKit.tabs(["Hub", "Escuadrón", "Susurros" + (" (%d)" % waiting if waiting > 0 else "")], tab, func(i: int) -> void:
		channel = [&"local", &"party", &"whisper"][i]
		refresh()))
	var picking := _whispering() and not Social.is_friend(String(channel))
	_quick.visible = not picking
	_field.get_parent().visible = not picking
	if picking:
		_pick_friend()
		return
	if _whispering():
		Social.read(String(channel))
		_tabs.add_child(UiKit.label("  con %s (%s)" % [Social.name_of(String(channel)), Social.STATES[Social.state_of(String(channel))].to_lower()], COLORS[&"whisper"]))
	var color: Color = COLORS[&"whisper" if _whispering() else channel]
	var lines := Social.history(channel)
	for line: Dictionary in lines:
		var who: String = "Tú" if line.me else line.get("who", Social.name_of(String(channel)))
		var text := UiKit.paragraph("%s: %s%s" % [who, line.t, "  (pendiente)" if line.me and not line.get("ok", true) else ""], 326, color.lerp(Color.WHITE, 0.55) if line.me else color)
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		text.custom_minimum_size.x = 0
		var entry := HBoxContainer.new()
		entry.add_child(_face(line, who))
		entry.add_child(text)
		_log.add_child(entry)
	if lines.is_empty():
		_log.add_child(UiKit.paragraph({ &"local": "Lo que digas aquí lo lee quien esté en el Hub contigo.", &"party": "Solo tu escuadrón, también en la mazmorra." }.get(channel, "Un susurro le llega cuando los dos estéis conectados."), 326))
	_down.call_deferred()


## Carita de quien habla, tal como se ha diseñado: de la sala, o de la tarjeta de un amigo.
func _face(line: Dictionary, who: String) -> Control:
	var look := {}
	if line.me:
		look = profile.appearance()
	else:
		for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
			if player.display_name == who:
				look = player.appearance
		var friend: Dictionary = Social.book("friends").get(String(channel), {})
		if look.is_empty() and friend.get("card") is Dictionary:
			look = Appearance.unpack(friend.card.a, StringName(friend.card.r))
	var small := AtlasTexture.new()
	small.atlas = Appearance.face(look) if not look.is_empty() else null
	small.region = Rect2(13, 17, 22, 19)
	var node := TextureRect.new()
	node.texture = small
	node.custom_minimum_size = Vector2(22, 19)
	node.size_flags_vertical = SIZE_SHRINK_BEGIN
	return node


func _down() -> void:
	await get_tree().process_frame
	if is_instance_valid(_scroll) and is_inside_tree():
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _pick_friend() -> void:
	var friends: Dictionary = Social.book("friends")
	if friends.is_empty():
		_log.add_child(UiKit.paragraph("Los susurros son entre amigos: añade a alguien primero.", 326))
		_log.add_child(UiKit.big_button("Añadir amigos", func() -> void:
			SocialWindow.page = 2
			service_wanted.emit(&"social")))
	for tag: String in friends:
		var waiting := Social.unread(tag)
		var pick := UiKit.big_button("%s · %s%s" % [Social.name_of(tag), Social.STATES[Social.state_of(tag)], "  (%d sin leer)" % waiting if waiting > 0 else ""], func() -> void:
			channel = StringName(tag)
			refresh())
		if waiting > 0:
			pick.add_theme_color_override(&"font_color", COLORS[&"whisper"])
		_log.add_child(pick)


func _say(text: String) -> void:
	if SocialBook.clean(text) == "":
		return
	if tell(Social.say(channel, text), "") and text == _field.text:
		_field.text = ""
	_stale = true
