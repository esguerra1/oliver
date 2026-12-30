class_name UiKit
extends RefCounted
## Tema y piezas de interfaz. Todo se construye por código sobre 480x270: una sola fuente de estilo.

const FONT: FontFile = preload("res://assets/fonts/tiny5.ttf")
const TITLE_FONT: FontFile = preload("res://assets/fonts/jersey10.ttf")
const INK := Color("#17101f")
const TEXT := Color("#efe6ff")
const DIM := Color("#a99fc4")
const GOLD := Color("#ffd98a")

static var _theme: Theme


static func box(path: String, margin: int, padding: int) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load("res://assets/ui/%s.png" % path)
	style.set_texture_margin_all(margin)
	style.set_content_margin_all(padding)
	return style


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = FONT
	_theme.default_font_size = 8
	_theme.set_stylebox(&"panel", &"PanelContainer", box("panel", 5, 7))
	for state: Array in [["normal", "button"], ["hover", "button_hover"], ["pressed", "button_pressed"], ["disabled", "button_disabled"]]:
		var style := box(state[1], 4, 4)
		style.content_margin_top = 2
		style.content_margin_bottom = 2
		_theme.set_stylebox(state[0], &"Button", style)
		_theme.set_stylebox(state[0], &"OptionButton", style)
	_theme.set_stylebox(&"focus", &"Button", StyleBoxEmpty.new())
	_theme.set_stylebox(&"focus", &"LineEdit", box("button_hover", 4, 4))
	_theme.set_stylebox(&"normal", &"LineEdit", box("slot", 4, 4))
	_theme.set_color(&"font_color", &"Label", TEXT)
	_theme.set_color(&"font_color", &"Button", TEXT)
	_theme.set_color(&"font_hover_color", &"Button", GOLD)
	_theme.set_color(&"font_pressed_color", &"Button", GOLD)
	_theme.set_color(&"font_disabled_color", &"Button", Color("#6f668a"))
	_theme.set_color(&"font_color", &"LineEdit", TEXT)
	_theme.set_constant(&"separation", &"VBoxContainer", 3)
	_theme.set_constant(&"separation", &"HBoxContainer", 4)
	_theme.set_constant(&"h_separation", &"GridContainer", 2)
	_theme.set_constant(&"v_separation", &"GridContainer", 2)
	var track := StyleBoxFlat.new()
	track.bg_color = INK
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	_theme.set_stylebox(&"slider", &"HSlider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#8d7bd8")
	_theme.set_stylebox(&"grabber_area", &"HSlider", fill)
	_theme.set_stylebox(&"grabber_area_highlight", &"HSlider", fill)
	var knob := load("res://assets/ui/fill.png")
	for kind: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		_theme.set_icon(kind, &"HSlider", knob)
	return _theme


static func label(text: String, color: Color = TEXT, title: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_color_override(&"font_color", color)
	if title:
		node.add_theme_font_override(&"font", TITLE_FONT)
		node.add_theme_font_size_override(&"font_size", 20)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func paragraph(text: String, width: float, color: Color = DIM) -> Label:
	var node := label(text, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.custom_minimum_size.x = width
	return node


static func button(text: String, action: Callable, icon: StringName = &"") -> Button:
	var node := Button.new()
	node.text = text
	node.focus_mode = Control.FOCUS_NONE
	if icon != &"":
		node.icon = ItemDB.icon(icon, true)
	node.pressed.connect(func() -> void:
		Sfx.play(&"ui", -8.0)
		action.call())
	# Los botones responden al ratón con un pequeño rebote.
	node.mouse_entered.connect(func() -> void:
		node.pivot_offset = node.size * 0.5
		var tween := node.create_tween()
		tween.tween_property(node, ^"scale", Vector2(1.05, 1.1), 0.05)
		tween.tween_property(node, ^"scale", Vector2.ONE, 0.09))
	return node


## Cabeza del personaje, como en el retrato del HUD.
static func face(race_id: StringName) -> TextureRect:
	var sheet := RaceDB.get_race(race_id).sheet
	var cell := Vector2(sheet.get_size()) / Vector2(CharacterVisual.COLUMNS, CharacterVisual.ROWS)
	var head := AtlasTexture.new()
	head.atlas = sheet
	head.region = Rect2(Vector2(cell.x * 32, 0) + Vector2(cell.x * 0.5 - 14, cell.y * 0.5 - 17), Vector2(28, 24))
	var node := TextureRect.new()
	node.texture = head
	node.custom_minimum_size = Vector2(28, 24)
	return node


## Campo de texto. En el celular se escribe en uno de la página (WebShell.ask): así el teclado no mueve el juego.
## `submit`: aceptar allí equivale a pulsar Intro.
static func field(hint: String, limit: int, title: String, submit: bool = false, secret: bool = false) -> LineEdit:
	var node := LineEdit.new()
	node.placeholder_text = hint
	node.max_length = limit
	node.secret = secret
	node.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press == null or not press.pressed or not TouchControls.active:
			return
		var asked := WebShell.ask(title, node.text, limit, func(answer: Variant) -> void:
			if answer == null or not is_instance_valid(node) or not node.is_inside_tree():
				return
			node.text = str(answer).left(limit)
			node.text_changed.emit(node.text)
			if submit:
				node.text_submitted.emit(node.text), secret)
		if asked:
			node.accept_event()
			node.release_focus.call_deferred())
	node.virtual_keyboard_enabled = not OS.has_feature("web")
	return node


## Botón principal de una ventana: alto, para el dedo.
static func big_button(text: String, action: Callable, enabled: bool = true) -> Button:
	var node := button(text, action)
	node.custom_minimum_size = Vector2(0, 22)
	node.disabled = not enabled
	return node


## Pestañas: la activa queda pulsada.
static func tabs(names: Array[String], current: int, pick: Callable) -> HBoxContainer:
	var bar := HBoxContainer.new()
	for i in names.size():
		var tab := button(names[i], pick.bind(i))
		tab.custom_minimum_size = Vector2(56, 20)
		tab.disabled = i == current
		if i == current:
			tab.add_theme_color_override(&"font_disabled_color", GOLD)
			tab.add_theme_stylebox_override(&"disabled", theme().get_stylebox(&"pressed", &"Button"))
		bar.add_child(tab)
	return bar


static func icon(id: StringName, small: bool = true) -> TextureRect:
	var node := TextureRect.new()
	node.texture = ItemDB.icon(id, small)
	node.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Precio con iconos: { moneda: cantidad }. En rojo lo que no alcanza.
static func price(cost: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	for id: StringName in cost:
		if int(cost[id]) <= 0:
			continue
		row.add_child(icon(EconomyManager.info(id).icon))
		row.add_child(label(str(cost[id]), EconomyManager.info(id).color if EconomyManager.amount(id) >= int(cost[id]) else Color("#ff6b6b")))
	return row


static func row(children: Array) -> HBoxContainer:
	var node := HBoxContainer.new()
	for child: Control in children:
		child.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		node.add_child(child)
	return node


static func space() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
