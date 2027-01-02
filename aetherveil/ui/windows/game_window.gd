class_name GameWindow
extends PanelContainer
## Base de toda ventana: título, cierre, animación de entrada y zona de detalles a la derecha.

signal close_requested
## Pide abrir otra ventana en su lugar.
signal service_wanted(id: StringName)

## Margen con el borde de la pantalla: los celulares tienen ahí la barra de inicio.
const EDGE: float = 3.0

var ui: GameUi
var profile: PlayerProfile
var content: VBoxContainer
var title: String = ""
## Con qué servicio se abrió (GameUi.SERVICES).
var service: StringName = &""
## La fila del título, por si una ventana quiere decir algo más ahí.
var heading: HBoxContainer
var _details: VBoxContainer
var _width: float = 100.0
## Envuelve el contenido: una ventana más alta que la pantalla se desliza en vez de dejar botones fuera.
var _scroll_all: TouchScroll


func _init(p_title: String = "") -> void:
	title = p_title


func _ready() -> void:
	theme = UiKit.theme()
	var column := VBoxContainer.new()
	add_child(column)
	var close := UiKit.close_button(func() -> void: close_requested.emit())
	heading = UiKit.row([UiKit.label(title, UiKit.GOLD, true), UiKit.space(), close])
	column.add_child(heading)
	content = VBoxContainer.new()
	_scroll_all = TouchScroll.create(content)
	column.add_child(_scroll_all)
	build()
	refresh()
	_center.call_deferred()


func _center() -> void:
	# Lo que ocupan el marco y el título, más un respiro arriba y abajo.
	_scroll_all.limit = get_viewport_rect().size.y - EDGE * 2.0 - (get_combined_minimum_size().y - _scroll_all.get_combined_minimum_size().y)
	reset_size()
	position = ((get_viewport_rect().size - size) * 0.5).floor()
	pivot_offset = size * 0.5
	scale = Vector2(0.95, 0.95)
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, ^"scale", Vector2.ONE, UiKit.FADE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, ^"modulate:a", 1.0, UiKit.FADE)


## Se crea una vez.
func build() -> void:
	pass


## Se repite cada vez que cambia el perfil.
func refresh() -> void:
	pass


## Si tocar fuera la cierra. Las que tienen algo a medias con otra persona dicen que no.
func closes_outside() -> bool:
	return true


func on_open() -> void:
	pass


func on_close() -> void:
	pass


## Da el aviso de error o, si no lo hay, el de éxito. Devuelve si salió bien.
func tell(problem: String, done: String) -> bool:
	if problem != "" or done != "":
		Social.alerted.emit(&"info", "", problem if problem != "" else done, "")
	return problem == ""


## Avisa si no alcanza; no cobra.
func can_pay(cost: Dictionary) -> bool:
	if EconomyManager.can_afford(cost):
		return true
	ui.notice("No te alcanza")
	Sfx.play(&"lock", -4.0)
	return false


## Cobra o avisa de que no alcanza.
func _pay(cost: Dictionary) -> bool:
	if not can_pay(cost) or not EconomyManager.spend(cost):
		return false
	Sfx.play(&"money", -2.0)
	ui.sparkle(get_global_mouse_position(), Color("#ffc84a"))
	return true


## Lo que llevas de cada material, en una fila.
func purse(ids: Array) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_child(UiKit.label("Tienes:", UiKit.DIM))
	for id: StringName in ids:
		line.add_child(UiKit.icon(EconomyManager.info(id).iconKey))
		line.add_child(UiKit.label(str(EconomyManager.amount(id)), EconomyManager.info(id).color))
	return line


# --- Panel de detalles ------------------------------------------------------------------------------

func details_panel(width: float, height: float) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", UiKit.box("box", 4, 5))
	frame.custom_minimum_size = Vector2(width, height)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override(&"separation", 1)
	_width = width - 14.0
	var scroll := TouchScroll.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_details)
	frame.add_child(scroll)
	_details.add_child(UiKit.paragraph("Toca un objeto para ver los detalles; tócalo otra vez para usarlo." if TouchControls.active else "Pasa el ratón por encima para ver los detalles.", _width, Color("#6f668a")))
	return frame


## Enseña qué se gana y qué se pierde al cambiar lo puesto por esta pieza. `slot`: dónde iría, si no es el hueco de siempre.
func compare_item(item: ItemInstance, slot: StringName = &"") -> void:
	if item in profile.gear.values():
		describe_item(item)
		return
	_describe_head(item)
	if slot == &"":
		slot = Outfit.slot_for(profile, item)
	var changes := Outfit.difference(profile, item, slot)
	_details.add_child(UiKit.label("Si te lo pones:" if profile.gear[slot] != null else "Hueco libre:", UiKit.DIM))
	if changes.is_empty():
		_details.add_child(UiKit.label("Igual que lo puesto", UiKit.TEXT))
	for sign: float in [1.0, -1.0]:
		for key: StringName in changes:
			if signf(changes[key]) == sign and Stats.INFO.has(key):
				_details.add_child(UiKit.change(key, changes[key], _width))
	_describe_rest(item)


func _describe_head(item: ItemInstance) -> void:
	UiKit.clear(_details)
	_details.add_child(UiKit.paragraph(item.title(), _width, item.color()))
	_details.add_child(UiKit.label("%s · %s · nivel %d" % [ItemData.SLOT_NAMES[item.data().slot], ItemDB.RARITY_NAMES[item.rarity], item.item_level], UiKit.DIM))
	_details.add_child(UiKit.label("Poder %d · Tier %s" % [item.power(), Outfit.TIER_NAMES[item.tier() - 1]], UiKit.GOLD))


func describe_item(item: ItemInstance, against: ItemInstance = null) -> void:
	UiKit.clear(_details)
	if item == null:
		return
	_describe_head(item)
	var stats := item.stats()
	var other := against.stats() if against != null and against != item else {}
	for key: StringName in stats:
		if not Stats.INFO.has(key) or absf(stats[key]) < 0.0005:
			continue
		var better := float(stats[key]) - float(other.get(key, 0.0))
		var color := Color("#ff8a8a") if float(stats[key]) < 0.0 else UiKit.TEXT
		if against != null and against != item:
			color = Color("#8df0a0") if better > 0.0005 else Color("#ff9a8a") if better < -0.0005 else UiKit.TEXT
		# Lo que hace al llevarlo, en verde y aparte de las cifras.
		var special: bool = Stats.INFO[key][1] == "!"
		_details.add_child(UiKit.paragraph(("Equipar: %s" if special else "%s") % Stats.describe(key, stats[key]), _width, UiKit.BETTER if special else color))
	_describe_rest(item)


func _describe_rest(item: ItemInstance) -> void:
	var width := _width
	for rune in item.runes:
		_details.add_child(UiKit.label("Hueco vacío" if rune == &"" else ItemDB.RUNES[rune].display_name, Color("#6f668a") if rune == &"" else ItemDB.RUNES[rune].color))
	if item.data().slot == ItemData.Slot.WEAPON:
		var weapon := ItemDB.WEAPONS[item.data().weapon_id]
		_details.add_child(UiKit.paragraph("%s. Con Foco: %s" % [weapon.skill_1.display_name, weapon.focus_skill.display_name], width))
	var set_id := item.data().set_id
	if set_id != &"":
		var count: int = profile.set_counts().get(set_id, 0)
		for step: Array in [[2, &"stats"], [4, &"four"]]:
			_details.add_child(UiKit.paragraph("%s (%d/%d): %s" % [ItemDB.SETS[set_id].name, mini(step[0], count), step[0], Stats.describe_all(ItemDB.SETS[set_id][step[1]], ", ")],
					width, UiKit.GOLD if count >= step[0] else Color("#8f86a8")))
	_tell_past(Lore.item(item.base_id))


## Lo que guarda la pieza, en una línea y al final.
func _tell_past(text: String) -> void:
	if text != "":
		_details.add_child(UiKit.paragraph("«%s»" % text, _width, Color("#9fb6c9")))


func describe_text(heading: String, text: String, color: Color = UiKit.GOLD) -> void:
	UiKit.clear(_details)
	_details.add_child(UiKit.paragraph(heading, _width, color))
	_details.add_child(UiKit.paragraph(text, _width))


## Bolsa como rejilla reutilizable (comercio).
func fill_bag(grid: GridContainer, on_click: Callable, chosen: Array = []) -> void:
	UiKit.clear(grid)
	for i in maxi(profile.bag_size(), profile.bag.size()):
		var slot := ItemSlot.create()
		var item: ItemInstance = profile.bag[i] if i < profile.bag.size() else null
		slot.show_item(item)
		slot.selected = item != null and item in chosen
		if item != null:
			slot.hovered.connect(func(inside: bool) -> void:
				if inside:
					compare_item(item))
			slot.clicked.connect(func(button: int) -> void: on_click.call(item, button))
		grid.add_child(slot)
