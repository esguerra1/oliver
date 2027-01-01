class_name UiKit
extends RefCounted
## Tema y piezas de interfaz. Todo se construye por código sobre 480x270: una sola fuente de estilo.

const FONT: FontFile = CrispText.BODY
const TITLE_FONT: FontFile = CrispText.TITLE
const INK := Color("#17101f")
const TEXT := Color("#f4f0ff")
const DIM := Color("#b8b2d6")
const GOLD := Color("#ffd98a")

## Cuánto se encoge lo que se toca, y lo que tarda una ventana en aparecer o irse.
const SQUEEZE: float = 0.95
const FADE: float = 0.18

static var _theme: Theme
static var _bright: StyleBoxFlat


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
	_theme.default_font_size = CrispText.BODY_SIZE
	_theme.set_stylebox(&"panel", &"PanelContainer", box("panel", 6, 9))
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
	_theme.set_constant(&"separation", &"VBoxContainer", 4)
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
		node.add_theme_font_size_override(&"font_size", CrispText.TITLE_SIZE)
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
	node.custom_minimum_size.y = 20
	if icon != &"":
		node.icon = ItemDB.icon(icon, true)
	node.pressed.connect(func() -> void:
		Sfx.play(&"ui", -8.0)
		action.call())
	node.button_down.connect(func() -> void: squeeze(node))
	return node


## Micro-rebote al tocar: se encoge a 0.95 y vuelve. Lo usan botones, casillas y tarjetas.
static func squeeze(node: Control) -> void:
	if not node.is_inside_tree():
		return
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * SQUEEZE
	node.create_tween().tween_property(node, ^"scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Cabeza del personaje, como en el retrato del HUD.
static func face(look: Dictionary) -> TextureRect:
	var head := AtlasTexture.new()
	head.atlas = Appearance.face(look)
	head.region = Rect2(10, 14, 28, 24)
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


## Fondo dorado: lo elegido y el botón que de verdad importa en una pantalla.
static func bright_box() -> StyleBoxFlat:
	if _bright == null:
		_bright = StyleBoxFlat.new()
		_bright.bg_color = Color("#f0c06a")
		_bright.border_color = Color("#fff0c0")
		_bright.border_width_top = 1
		_bright.border_width_left = 1
		_bright.border_width_right = 1
		_bright.border_width_bottom = 3
		_bright.shadow_color = INK
		_bright.shadow_size = 1
		_bright.anti_aliasing = false
		_bright.content_margin_left = 4
		_bright.content_margin_right = 4
		_bright.content_margin_top = 2
		_bright.content_margin_bottom = 3
	return _bright


## El único botón dorado de la pantalla: por aquí se sigue.
static func primary_button(text: String, action: Callable, enabled: bool = true) -> Button:
	var node := big_button(text, action, enabled)
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		node.add_theme_stylebox_override(state, bright_box())
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		node.add_theme_color_override(state, INK)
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


## Pestañas con dibujo: solo la abierta lleva nombre, así caben muchas. Cada entrada es [icono, nombre] y puede llevar
## un tercer valor: true si hay algo que mirar dentro.
static func icon_tabs(entries: Array[Array], current: int, pick: Callable) -> HBoxContainer:
	var names: Array[String] = []
	for i in entries.size():
		names.append(entries[i][1] if i == current else "")
	var bar := tabs(names, current, pick)
	for i in entries.size():
		var tab: Button = bar.get_child(i)
		tab.icon = ItemDB.icon(entries[i][0], true)
		tab.custom_minimum_size = Vector2(34, 24)
		tab.tooltip_text = entries[i][1]
		tab.add_theme_color_override(&"icon_disabled_color", Color.WHITE)
		if entries[i].size() > 2 and entries[i][2]:
			var mark := label("!", Color("#ff8a5e"), true)
			mark.position = Vector2(26, -4)
			tab.add_child(mark)
	return bar


static var _arrows: Dictionary[bool, Texture2D] = {}


## Flecha hacia arriba o abajo. La letra del juego no la trae, así que se dibuja.
static func arrow(up: bool) -> TextureRect:
	if not _arrows.has(up):
		var image := Image.create(7, 7, false, Image.FORMAT_RGBA8)
		for y in 4:
			for x in range(3 - y, 4 + y):
				image.set_pixel(x, y + 1 if up else 5 - y, Color.WHITE)
		_arrows[up] = ImageTexture.create_from_image(image)
	var node := TextureRect.new()
	node.texture = _arrows[up]
	node.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


const BETTER := Color("#8df0a0")
const WORSE := Color("#ff8a7a")


## Una línea de comparación: flecha verde y lo que se gana, o roja y lo que se pierde.
static func change(key: StringName, value: float, width: float) -> HBoxContainer:
	var color := BETTER if value > 0.0 else WORSE
	var mark := arrow(value > 0.0)
	mark.modulate = color
	var flag: bool = Stats.INFO.get(key, ["", "+"])[1] == "!"
	var line := row([mark, paragraph(("Pierdes: " if flag and value < 0.0 else "") + Stats.describe(key, value), width - 11, color)])
	line.add_theme_constant_override(&"separation", 3)
	return line


static var _hearts: Dictionary[bool, Texture2D] = {}
const HEART: Array[String] = [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]


## Corazones de afinidad: llenos y vacíos.
static func hearts(full: int, total: int) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 1)
	for i in total:
		var node := TextureRect.new()
		node.texture = heart(i < full)
		node.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(node)
	return line


static func heart(full: bool) -> Texture2D:
	if not _hearts.has(full):
		var image := Image.create(9, 8, false, Image.FORMAT_RGBA8)
		for y in HEART.size():
			for x in 7:
				if HEART[y][x] == "#":
					for around: Vector2i in [Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 0), Vector2i(1, 2)]:
						if image.get_pixelv(Vector2i(x, y) + around).a == 0.0:
							image.set_pixelv(Vector2i(x, y) + around, INK)
		for y in HEART.size():
			for x in 7:
				if HEART[y][x] == "#":
					image.set_pixel(x + 1, y + 1, Color("#ff6b8f") if full else Color("#4b4266"))
		if full:
			image.set_pixel(3, 2, Color("#ffd0dc"))
		_hearts[full] = ImageTexture.create_from_image(image)
	return _hearts[full]


## La X de cerrar: grande, para el dedo.
static func close_button(action: Callable) -> Button:
	var node := button("X", action)
	node.custom_minimum_size = Vector2(32, 26)
	node.add_theme_font_override(&"font", TITLE_FONT)
	node.add_theme_font_size_override(&"font_size", CrispText.TITLE_SIZE)
	return node


static func icon(id: StringName, small: bool = true) -> TextureRect:
	var node := TextureRect.new()
	node.texture = ItemDB.icon(id, small)
	node.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Un dibujo a su tamaño real.
static func picture(texture: Texture2D) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Precio con iconos: { moneda: cantidad }. En rojo lo que no alcanza, si es para pagar y no un premio.
static func price(cost: Dictionary, paying: bool = true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	for id: StringName in cost:
		if int(cost[id]) <= 0:
			continue
		row.add_child(icon(EconomyManager.info(id).iconKey))
		row.add_child(label(str(cost[id]), EconomyManager.info(id).color if not paying or EconomyManager.amount(id) >= int(cost[id]) else Color("#ff6b6b")))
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
