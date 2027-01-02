class_name CharacterWindow
extends GameWindow
## La ficha del personaje: en el centro, tú; alrededor, los doce huecos y tu mascota. Tocar uno abre su tarjeta, con cambiar, quitar y
## transfigurar. Las otras tres pestañas las escribe CharacterPages.

enum Page { SHEET, SETS, SKILLS, TITLES }
enum Mode { VIEW, SWAP, GUISE, TOTAL }

const TABS: Array[String] = ["Personaje", "Conjuntos", "Habilidades", "Títulos"]
const LEFT: Array[StringName] = [&"helm", &"shoulders", &"chest", &"gloves", &"boots"]
const RIGHT: Array[StringName] = [&"cape", &"amulet", &"ring_1", &"ring_2", &"nexus"]
const ARMS: Array[StringName] = [&"weapon_1", &"weapon_2"]
const GHOSTS: Dictionary[StringName, StringName] = {
	&"weapon_1": &"germinal_crook", &"weapon_2": &"axe", &"chest": &"chest_plain", &"cape": &"cape_plain", &"nexus": &"nexus_plain", &"helm": &"helm_plain",
	&"shoulders": &"shoulders_plain", &"gloves": &"gloves_plain", &"boots": &"boots_plain", &"amulet": &"amulet_plain", &"ring_1": &"ring_plain", &"ring_2": &"ring_plain",
}
const AREA := Vector2(372, 188)
const SIDE: float = 118.0
const ROW: float = 31.0
const CARD: float = 172.0

static var page: int = Page.SHEET

var _body: Control
var _tabs: HBoxContainer
var _slot: StringName = &""
var _mode: Mode = Mode.VIEW
## Lo que se está probando: una pieza de la bolsa o el id de un aspecto.
var _trying: ItemInstance
var _guise: StringName = &""
var _stage: CharacterStage
## La tarjeta que flota fuera de la ventana, y a qué lado.
var _card: PanelContainer
var _card_left: bool = false
var _power: Label
## Dónde iba la lista de cada pestaña: la ventana se rehace entera al tocar algo.
var _scrolled: int = 0


func _enter_tree() -> void:
	title = "Personaje · %s" % (profile.player_name if profile.player_name != "" else RaceDB.get_race(profile.race).display_name)


func build() -> void:
	_body = Control.new()
	_body.custom_minimum_size = AREA
	content.add_child(_body)
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	_power = UiKit.label("", UiKit.GOLD)
	heading.add_child(_power)
	heading.move_child(_power, heading.get_child_count() - 2)


func _process(_delta: float) -> void:
	if is_instance_valid(_card):
		var at := _body.get_global_rect().get_center().x + (-62.0 - CARD if _card_left else 62.0)
		_card.global_position = Vector2(clampf(at, 2.0, get_viewport_rect().size.x - CARD - 2.0), _body.global_position.y).round()


func refresh() -> void:
	for node in _body.get_children():
		if node is TouchScroll:
			_scrolled = node.scroll_vertical
	UiKit.clear(_body)
	if is_instance_valid(_card):
		_card.queue_free()
		_card = null
	var power := profile.gear_power()
	_power.text = "Poder %d · Tier %s" % [power, Outfit.TIER_NAMES[Outfit.tier_of(power) - 1]]
	UiKit.clear(_tabs)
	_stage = null
	_tabs.add_child(UiKit.tabs(TABS, page, func(i: int) -> void:
		page = i
		_leave_slot()
		_scrolled = 0
		refresh()))
	_tabs.add_child(UiKit.space())
	match page:
		Page.SHEET:
			_show_sheet()
			_tabs.add_child(UiKit.button("Atributos", func() -> void:
				var again := _mode == Mode.TOTAL
				_leave_slot()
				_mode = Mode.VIEW if again else Mode.TOTAL
				refresh()))
			_tabs.add_child(UiKit.button("Mochila", func() -> void: service_wanted.emit(&"inventory")))
			_tabs.add_child(UiKit.button("Lo mejor", _wear_best))
		Page.SETS: _show_list(CharacterPages.sets(profile, AREA.x - 12.0))
		Page.SKILLS:
			_show_list(CharacterPages.skills(profile, AREA.x - 12.0))
			if Awakening.is_open(profile, &"talents"):
				_tabs.add_child(UiKit.button("Talentos", func() -> void: service_wanted.emit(&"talents")))
		Page.TITLES: _show_list(CharacterPages.titles(profile, AREA.x - 12.0, func(id: StringName) -> void:
			profile.title = id
			Sfx.play(&"chain", -4.0)
			profile.changed.emit()))


func _show_list(list: Control) -> void:
	var scroll := TouchScroll.create(list)
	_body.add_child(scroll)
	scroll.size = AREA
	(func() -> void:
		if is_instance_valid(scroll):
			scroll.scroll_vertical = _scrolled).call_deferred()


# --- La ficha ---------------------------------------------------------------------------------------

func _show_sheet() -> void:
	_stage = CharacterStage.new()
	_body.add_child(_stage)
	_stage.position = Vector2(roundf((AREA.x - _stage.custom_minimum_size.x) * 0.5), 0)
	_stage.show_hero(profile, _preview())
	_plaque()
	for i in LEFT.size():
		_place(LEFT[i], Vector2(0, i * ROW), true)
		_place(RIGHT[i], Vector2(AREA.x - SIDE, i * ROW), false)
	var third := AREA.x / 3.0
	for i in ARMS.size():
		_place(ARMS[i], Vector2(i * third, AREA.y - ItemSlot.SIDE), false)
	_place_pet(Vector2(2.0 * third, AREA.y - ItemSlot.SIDE))
	if _slot != &"" or _mode == Mode.TOTAL:
		_show_card()


## Nivel, raza y título, bajo la clave del arco.
func _plaque() -> void:
	var lines: Array[Array] = [["Nivel %d · %s" % [profile.level, RaceDB.get_race(profile.race).display_name], UiKit.TEXT]]
	if profile.title != &"":
		lines.append(["«%s»" % Titles.label(profile.title), Titles.color(profile.title)])
	var y := 14.0
	for line in lines:
		var label := UiKit.label(line[0], line[1])
		label.add_theme_color_override(&"font_outline_color", CrispText.EDGE)
		label.add_theme_constant_override(&"outline_size", 3)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(0, y)
		label.size.x = _stage.custom_minimum_size.x
		_stage.add_child(label)
		y += 11.0


func _place(gear_slot: StringName, at: Vector2, mirrored: bool) -> void:
	var item: ItemInstance = profile.gear[gear_slot]
	var heading := PlayerProfile.SLOT_NAMES[gear_slot].replace("principal", "1").replace("secundaria", "2") + (" · %s" % Outfit.TIER_NAMES[item.tier() - 1] if item != null else "")
	var row := GearRow.create(heading, item.data().display_name if item != null else "Vacío", item.color() if item != null else UiKit.DIM, mirrored, GearRow.TEXT,
			_eye(gear_slot) if gear_slot in Suit.TOGGLES and item != null else null)
	row.slot.ghost = ItemDB.icon(GHOSTS[gear_slot], true)
	row.slot.show_item(item)
	row.slot.selected = gear_slot == _slot
	row.picked.connect(func() -> void:
		var again := _slot == gear_slot
		_leave_slot()
		_slot = &"" if again else gear_slot
		# Un hueco vacío va derecho a elegir qué poner.
		if _slot != &"" and item == null:
			_mode = Mode.SWAP
		refresh())
	# Con ratón, pasar por encima ya enseña la tarjeta.
	if not TouchControls.active and item != null:
		row.slot.tooltip_text = item.title()
	_body.add_child(row)
	row.position = at
	if item == null and _candidates(gear_slot).size() > 0 or item != null and _better(gear_slot):
		var mark := UiKit.arrow(true)
		mark.modulate = UiKit.BETTER
		mark.position = Vector2(19, 1)
		row.slot.add_child(mark)


func _place_pet(at: Vector2) -> void:
	var has := profile.pet != &""
	var row := GearRow.create("Mascota" + (" · nivel %d" % profile.pet_level(profile.pet) if has else ""), PetDB.ALL[profile.pet].name if has else "Ninguna contigo", PetDB.ALL[profile.pet].color if has else UiKit.DIM, false)
	if has:
		var face := Pet.portrait(profile.pet, PetDB.form(profile.pet_level(profile.pet), profile.hearts(profile.pet)))
		face.frame_coords = Vector2i(8, 0)
		face.scale = Vector2.ONE * 0.75
		face.position = Vector2(14, 25)
		face.texture_filter = TEXTURE_FILTER_NEAREST
		row.slot.clip_contents = true
		row.slot.add_child(face)
	else:
		row.slot.ghost = ItemDB.icon(&"paw", true)
	row.picked.connect(func() -> void:
		if not Awakening.is_open(profile, &"pets"):
			ui.notice(Awakening.CLOSED)
			return
		InventoryWindow.page = InventoryWindow.Page.PETS
		service_wanted.emit(&"inventory"))
	_body.add_child(row)
	row.position = at


## Mostrar u ocultar el casco o la capa.
func _eye(gear_slot: StringName) -> Button:
	var hidden: bool = profile.guise.get(gear_slot, &"") == Suit.HIDDEN
	var button := UiKit.button("", func() -> void:
		Sfx.play(&"click", -4.0)
		profile.disguise(gear_slot, &"" if hidden else Suit.HIDDEN))
	button.custom_minimum_size = Vector2(20, 22)
	button.tooltip_text = "Mostrar" if hidden else "Ocultar"
	button.draw.connect(func() -> void:
		var at := (button.size * 0.5).floor()
		var color := UiKit.DIM if hidden else UiKit.GOLD
		for x in range(-5, 6):
			var tall := roundi(3.4 * sqrt(1.0 - pow(x / 5.6, 2.0)))
			for y: int in [-tall, tall]:
				button.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), color)
		if hidden:
			for i in range(-5, 6):
				button.draw_rect(Rect2(at + Vector2(i, -i), Vector2(2, 1)), UiKit.WORSE)
		else:
			button.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), color))
	return button


func _leave_slot() -> void:
	_slot = &""
	_mode = Mode.VIEW
	_trying = null
	_guise = &""


## Lo que enseña el centro: lo puesto, con la pieza o el aspecto que se esté probando.
func _preview() -> Dictionary:
	var out := profile.outfit()
	if Suit.SEEN.has(_slot):
		var shown := _guise if _mode == Mode.GUISE else _trying.base_id if _trying != null else &""
		if shown == Suit.HIDDEN:
			out.erase(Suit.SEEN[_slot])
		elif shown != &"":
			out[Suit.SEEN[_slot]] = shown
	return out


func _candidates(gear_slot: StringName) -> Array[ItemInstance]:
	return profile.bag.filter(func(item: ItemInstance) -> bool: return PlayerProfile.fits(item, gear_slot))


func _better(gear_slot: StringName) -> bool:
	return _candidates(gear_slot).any(func(item: ItemInstance) -> bool: return Outfit.worth(Outfit.difference(profile, item, gear_slot)) > 0.5)


func _wear_best() -> void:
	var changes := Outfit.equip_best(profile)
	if changes > 0:
		Sfx.play(&"chain", -2.0)
		ui.sparkle(_stage.get_global_rect().get_center(), UiKit.GOLD, 24)
	ui.notice("Ya llevas lo mejor" if changes == 0 else "Equipado lo mejor: %d %s" % [changes, "pieza" if changes == 1 else "piezas"], UiKit.BETTER)


# --- La tarjeta de un hueco -------------------------------------------------------------------------

## Flota en el lado contrario al hueco tocado, así nunca lo tapa ni a él ni al personaje.
func _show_card() -> void:
	var item: ItemInstance = profile.gear.get(_slot)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#14122a", 0.97)
	style.border_color = (_trying if _trying != null else item).color() if _trying != null or item != null else Color("#8a80b8")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 3
	card.add_theme_stylebox_override(&"panel", style)
	card.mouse_filter = MOUSE_FILTER_STOP
	# Fuera del orden de la ventana: puede asomar por el borde sin que el deslizador la recorte.
	card.top_level = true
	add_child(card)
	_card = card
	_card_left = _slot not in LEFT and _slot != &"weapon_1"
	card.size = Vector2(CARD, AREA.y)
	_process(0.0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 3)
	card.add_child(column)
	match _mode:
		Mode.VIEW: _card_view(column, item)
		Mode.SWAP: _card_swap(column, item)
		Mode.GUISE: _card_guise(column)
		Mode.TOTAL: _card_total(column)


func _reading(column: VBoxContainer) -> void:
	var panel := details_panel(CARD - 10.0, 40.0)
	panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	_width = CARD - 18.0
	column.add_child(panel)


func _card_view(column: VBoxContainer, item: ItemInstance) -> void:
	_reading(column)
	describe_item(item)
	var line := HBoxContainer.new()
	var options := _candidates(_slot).size()
	line.add_child(UiKit.big_button("Cambiar (%d)" % options, _go_to.bind(Mode.SWAP), options > 0))
	if Suit.SEEN.has(_slot):
		line.add_child(UiKit.big_button("Aspecto", _go_to.bind(Mode.GUISE)))
	if _slot not in ARMS:
		line.add_child(UiKit.big_button("Quitar", func() -> void:
			var gear_slot := _slot
			_leave_slot()
			if not profile.unequip(gear_slot):
				ui.notice("Bolsa llena"), not profile.bag_full()))
	column.add_child(line)


## La suma de todo: equipo, conjuntos, talentos y comida. En dorado, lo que ya está en su tope.
func _card_total(column: VBoxContainer) -> void:
	_reading(column)
	UiKit.clear(_details)
	_details.add_child(UiKit.label("Todo sumado", UiKit.GOLD))
	var total := profile.total_stats()
	for key: StringName in Stats.CAPS:
		var value: float = minf(total.get(key, 0.0), Stats.CAPS[key])
		if absf(value) > 0.0005:
			var special: bool = Stats.INFO[key][1] == "!"
			var full: bool = value >= Stats.CAPS[key] - 0.0005 and not special
			_details.add_child(UiKit.paragraph(Stats.describe(key, value) + (" (tope)" if full else ""), _width, UiKit.BETTER if special else UiKit.GOLD if full else UiKit.TEXT))
	if profile.food != &"":
		_details.add_child(UiKit.paragraph("Comida: %s" % ItemDB.FOODS[profile.food].name, _width, UiKit.BETTER))
	if profile.rested:
		_details.add_child(UiKit.paragraph("Bien Descansado", _width, UiKit.BETTER))


func _go_to(mode: Mode) -> void:
	_mode = mode
	_guise = profile.guise.get(_slot, &"")
	refresh()


## Lo de la bolsa que va en este hueco, lo mejor primero; lo tocado se ve puesto en el centro.
func _card_swap(column: VBoxContainer, worn: ItemInstance) -> void:
	var options := _candidates(_slot)
	options.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.score() > b.score())
	if options.is_empty():
		column.add_child(UiKit.label(PlayerProfile.SLOT_NAMES[_slot], UiKit.GOLD))
		column.add_child(UiKit.paragraph("No llevas ninguna en la mochila. Caen en las incursiones, y Kaelen te forja la que le pidas.", CARD - 12.0))
		var gap := UiKit.space()
		gap.size_flags_vertical = SIZE_EXPAND_FILL
		column.add_child(gap)
		column.add_child(UiKit.big_button("Volver", func() -> void:
			_leave_slot()
			refresh()))
		return
	if _trying not in options:
		_trying = options[0]
		_stage.show_hero(profile, _preview())
	var grid := GridContainer.new()
	grid.columns = 5
	for item in options:
		var slot := ItemSlot.create().show_item(item)
		slot.direct = true
		slot.selected = item == _trying
		slot.clicked.connect(func(_button: int) -> void:
			_trying = item
			refresh())
		grid.add_child(slot)
	column.add_child(TouchScroll.create(grid, 58.0 if options.size() > 5 else 30.0))
	_reading(column)
	compare_item(_trying, _slot)
	column.add_child(UiKit.row([UiKit.primary_button("Equipar", func() -> void:
		var item := _trying
		var gear_slot := _slot
		_leave_slot()
		if profile.equip(item, gear_slot):
			Sfx.play(&"chain", -4.0)
			ui.sparkle(_stage.get_global_rect().get_center(), item.color(), 20)), UiKit.big_button("Volver", func() -> void:
		_trying = null
		_mode = Mode.VIEW
		if worn == null:
			_leave_slot()
		refresh())]))


## Transfiguración: el aspecto de cualquier pieza que se haya tenido. No cambia las estadísticas.
func _card_guise(column: VBoxContainer) -> void:
	column.add_child(UiKit.label("Aspecto: %s" % PlayerProfile.SLOT_NAMES[_slot], UiKit.GOLD))
	column.add_child(UiKit.paragraph("Solo cambia cómo se ve. Vale cualquier pieza que hayas encontrado alguna vez.", CARD - 12.0))
	var grid := GridContainer.new()
	grid.columns = 5
	var kind := PlayerProfile.SLOT_OF[_slot]
	for id: StringName in ItemDB.ITEMS:
		if ItemDB.ITEMS[id].slot != kind or not Suit.suits(_slot, id):
			continue
		var known := profile.found.has(id)
		var slot := ItemSlot.create().show_icon(ItemDB.ITEMS[id].icon, -1, UiKit.GOLD if known else Color("#4b4266"))
		slot.direct = true
		slot.dimmed = not known
		slot.selected = id == _guise
		slot.clicked.connect(func(_button: int) -> void:
			_guise = id
			refresh())
		grid.add_child(slot)
	var scroll := TouchScroll.create(grid)
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(scroll)
	var known := _guise == &"" or _guise == Suit.HIDDEN or profile.found.has(_guise)
	column.add_child(UiKit.label(CrispText.fit("El tuyo, sin cambios" if _guise == &"" else "Oculto" if _guise == Suit.HIDDEN else ItemDB.ITEMS[_guise].display_name + ("" if known else " (sin encontrar)"), CARD - 12.0), UiKit.TEXT if known else UiKit.DIM))
	column.add_child(UiKit.row([UiKit.primary_button("Ponerlo", _apply.bind(_guise), known and _guise != profile.guise.get(_slot, &"")),
			UiKit.big_button("El mío", _apply.bind(&""), profile.guise.has(_slot)), UiKit.big_button("Volver", _go_to.bind(Mode.VIEW))]))


func _apply(id: StringName) -> void:
	_guise = id
	if profile.disguise(_slot, id):
		Sfx.play(&"chain", -4.0)
		ui.sparkle(_stage.get_global_rect().get_center(), Color("#d9ccff"), 20)
