class_name SocialWindow
extends GameWindow
## Amigos: lista con su estado, solicitudes, y añadir por tag o entre los recientes. También se abre desde el menú.

static var page: int = 0

const STATE_COLORS: Dictionary[StringName, Color] = { &"hub": Color("#8df0a0"), &"run": Color("#ffb35c"), &"menu": Color("#8fc8ff"), &"off": Color("#6f668a") }

var _tabs: HBoxContainer
var _list: VBoxContainer
var _foot: HBoxContainer
var _typed: String = ""


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(390, 146)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_list)
	content.add_child(scroll)
	_foot = HBoxContainer.new()
	content.add_child(_foot)
	Social.changed.connect(_later)


var _stale: bool = false


func _later() -> void:
	_stale = true


func _process(_delta: float) -> void:
	if _stale:
		_stale = false
		refresh()


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_list)
	UiKit.clear(_foot)
	var asking: int = Social.book("requests").size()
	_tabs.add_child(UiKit.tabs(["Lista", "Solicitudes" + (" (%d)" % asking if asking > 0 else ""), "Añadir / Recientes"], page, func(i: int) -> void:
		page = i
		refresh()))
	match page:
		0: _show_friends()
		1: _show_requests()
		2: _show_add()
	var mine := Social.tag()
	_foot.add_child(UiKit.label("Tu tag: " + (mine if mine != "" else "ponte nombre y crea una partida"), UiKit.GOLD))
	if mine != "":
		_foot.add_child(UiKit.button("Copiar", func() -> void:
			WebShell.copy(mine)
			Social.alerted.emit(&"info", "", "Tag copiado: pásaselo a tus amigos", "")))
	_foot.add_child(UiKit.space())
	_foot.add_child(UiKit.label("Conectado" if Social.is_online() else "Conectando…", Color("#8df0a0") if Social.is_online() else UiKit.DIM))


func _row(card: Dictionary, tag: String, under: String, color: Color, buttons: Array[Button]) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", UiKit.box("box", 4, 4))
	frame.mouse_filter = MOUSE_FILTER_PASS
	var line := HBoxContainer.new()
	var face := UiKit.face(Appearance.unpack(card.a, StringName(card.r)))
	face.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			InspectWindow.subject = { "tag": tag, "card": card }
			service_wanted.emit(&"inspect"))
	line.add_child(face)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.add_child(UiKit.label("%s  nv. %d" % [card.n if card.n != "" else tag.get_slice("#", 0), card.l]))
	words.add_child(UiKit.label(under, color))
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(words)
	for each in buttons:
		each.custom_minimum_size.y = 20
		each.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(each)
	frame.add_child(line)
	_list.add_child(frame)


func _show_friends() -> void:
	var friends: Dictionary = Social.book("friends")
	if friends.is_empty():
		_list.add_child(UiKit.paragraph("Aún no tienes amigos aquí. Pásales tu tag o búscalos en «Añadir / Recientes».", 380))
	var order := friends.keys()
	order.sort_custom(func(a: String, b: String) -> bool:
		var on_a := Social.state_of(a) != &"off"
		var on_b := Social.state_of(b) != &"off"
		return on_a if on_a != on_b else a.naturalnocasecmp_to(b) < 0)
	for tag: String in order:
		var now := Social.state_of(tag)
		var asleep := now == &"off"
		var invite := UiKit.button("Invitar", func() -> void: tell(Social.invite(tag), "Invitación enviada a %s" % Social.name_of(tag)))
		invite.disabled = asleep
		var waiting := Social.unread(tag)
		var whisper := UiKit.button("Susurrar" + (" (%d)" % waiting if waiting > 0 else ""), func() -> void: _whisper(tag))
		var buttons: Array[Button] = [invite, whisper]
		var code := Social.open_room(tag)
		if code != "":
			var join := UiKit.button("Unirse", func() -> void: Social.room_wanted.emit(code))
			join.add_theme_color_override(&"font_color", Color("#8df0a0"))
			buttons.append(join)
		_row(friends[tag].card, tag, "%s · %s" % [Social.STATES[now], tag], STATE_COLORS[now], buttons)


func _show_requests() -> void:
	var asked: Dictionary = Social.book("requests")
	for tag: String in asked:
		_row(asked[tag].card, tag, tag, UiKit.DIM, [UiKit.button("Aceptar", Social.accept.bind(tag)), UiKit.button("Rechazar", Social.reject.bind(tag))])
	if asked.is_empty():
		_list.add_child(UiKit.paragraph("No hay solicitudes nuevas.", 380))
	for tag: String in Social.book("sent"):
		_list.add_child(UiKit.label("Enviada a %s: le llegará cuando los dos estéis conectados." % tag, UiKit.DIM))


func _show_add() -> void:
	var line := HBoxContainer.new()
	var field := UiKit.field("Nombre#0000", 20, "Tag de tu amigo")
	field.text = _typed
	field.size_flags_horizontal = SIZE_EXPAND_FILL
	field.text_changed.connect(func(text: String) -> void: _typed = text)
	var send := func() -> void:
		if _ask(field.text):
			_typed = ""
			refresh()
	field.text_submitted.connect(func(_text: String) -> void: send.call())
	line.add_child(field)
	var add := UiKit.button("Añadir", send)
	add.custom_minimum_size = Vector2(60, 20)
	line.add_child(add)
	_list.add_child(line)
	_list.add_child(UiKit.label("Jugaste hace poco con", UiKit.GOLD))
	var recent: Array = Social.book("recent")
	for entry: Dictionary in recent:
		var known := Social.is_friend(entry.tag)
		var ask := UiKit.button("Ya sois amigos" if known else "Enviada" if Social.book("sent").has(entry.tag) else "Añadir amigo", func() -> void: _ask(entry.tag))
		ask.disabled = known or Social.book("sent").has(entry.tag)
		_row(entry.card, entry.tag, entry.tag, UiKit.DIM, [ask])
	if recent.is_empty():
		_list.add_child(UiKit.paragraph("Aquí saldrá la gente con la que compartas sala.", 380))


func _ask(tag: String) -> bool:
	return tell(Social.ask(tag), "Solicitud enviada")


func _whisper(tag: String) -> void:
	ChatWindow.channel = StringName(tag)
	service_wanted.emit(&"chat")
