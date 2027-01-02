class_name InventoryWindow
extends GameWindow
## Inventario por pestañas. A la izquierda, siempre, lo que llevas puesto; a la derecha, la comparación del objeto tocado.

enum Page { WEAPONS, ARMOR, RUNES, USE, MATERIALS, PETS }

const TABS: Array[Array] = [[&"tab_weapon", "Armas"], [&"tab_armor", "Armaduras"], [&"rune", "Runas"], [&"tab_use", "Consumibles"], [&"tab_material", "Materiales"], [&"paw", "Mascotas"]]
const GHOSTS: Dictionary[StringName, StringName] = {
	&"weapon_1": &"germinal_crook", &"weapon_2": &"axe", &"chest": &"chest_plain", &"cape": &"cape_plain", &"nexus": &"nexus_plain",
}
const COLUMNS: int = 6
const GRID := Vector2(166, 138)
## Alto de los detalles, y lo que ceden si la pieza lleva una segunda runa que quitar.
const DETAILS: float = 104.0
const RUNE_ROW: float = 28.0

static var page: int = Page.WEAPONS
static var _by_level: bool = false

var _tabs: HBoxContainer
var _outfit: HBoxContainer
var _gear: VBoxContainer
var _stats: VBoxContainer
var _middle: VBoxContainer
var _action: ItemActions
var _panel: Control
var _footer: HBoxContainer
var _pets: PetsPage
var _rune: StringName = &""
## La pieza de la que se ven los detalles, y si se quedó fija con el clic derecho (con ratón, pasar por otra la cambiaría).
var _shown: ItemInstance
var _fixed: bool = false


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	_outfit = HBoxContainer.new()
	_gear = VBoxContainer.new()
	_outfit.add_child(_gear)
	var frame := TouchScroll.new()
	frame.custom_minimum_size = Vector2(98, GRID.y)
	frame.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override(&"separation", 0)
	frame.add_child(_stats)
	_outfit.add_child(frame)
	_middle = VBoxContainer.new()
	_middle.custom_minimum_size = GRID
	_outfit.add_child(_middle)
	var side := VBoxContainer.new()
	_panel = details_panel(124, DETAILS)
	side.add_child(_panel)
	_action = ItemActions.create(self)
	_action.custom_minimum_size.y = 46
	side.add_child(_action)
	_outfit.add_child(side)
	content.add_child(_outfit)
	_footer = HBoxContainer.new()
	content.add_child(_footer)
	_pets = PetsPage.new()
	_pets.window = self
	content.add_child(_pets)


func refresh() -> void:
	UiKit.clear(_tabs)
	var waiting := profile.eggs.values().any(func(amount: int) -> bool: return amount > 0)
	var entries: Array[Array] = []
	# Mascotas es la última: hasta que se abre, no está.
	var count := TABS.size() if Awakening.is_open(profile, &"pets") else TABS.size() - 1
	if page >= count:
		page = Page.WEAPONS
	for i in count:
		entries.append(TABS[i] + [i == Page.PETS and waiting])
	_tabs.add_child(UiKit.icon_tabs(entries, page, func(i: int) -> void:
		page = i
		_rune = &""
		_shown = null
		_fixed = false
		describe_text("", "")
		refresh()
		_center.call_deferred()))
	_tabs.add_child(UiKit.space())
	_tabs.add_child(UiKit.label("Bolsa %d/%d" % [profile.bag.size(), profile.bag_size()], UiKit.WORSE if profile.bag_full() else UiKit.DIM))
	_outfit.visible = page != Page.PETS
	_footer.visible = page in [Page.WEAPONS, Page.ARMOR]
	_pets.visible = page == Page.PETS
	if page == Page.PETS:
		_pets.refresh()
		return
	UiKit.clear(_middle)
	UiKit.clear(_action)
	_show_worn()
	_show_stats()
	match page:
		Page.WEAPONS: _show_bag(func(item: ItemInstance) -> bool: return item.data().slot == ItemData.Slot.WEAPON, "Las armas que encuentres aparecerán aquí.")
		Page.ARMOR: _show_bag(func(item: ItemInstance) -> bool: return item.data().slot != ItemData.Slot.WEAPON, "Corazas, capas y Nexus aparecerán aquí.")
		Page.RUNES: _show_runes()
		Page.USE: _show_consumables()
		Page.MATERIALS: _show_materials()
	_show_footer()
	if _shown == null and _rune == &"":
		_shown = _first()
	# Lo elegido sigue elegido aunque la ventana se rehaga (al recoger algo, al quitar una runa…).
	if _shown != null and _rune == &"" and profile.owns(_shown):
		_select(_shown)
	elif _shown != null:
		_shown = null
		_fixed = false
		if _rune == &"":
			describe_text("", "")


## Armas y armaduras se abren con una pieza ya a la vista: la primera de la bolsa o, sin ninguna, lo puesto.
func _first() -> ItemInstance:
	if page not in [Page.WEAPONS, Page.ARMOR]:
		return null
	var fits := func(item: ItemInstance) -> bool: return item != null and (item.data().slot == ItemData.Slot.WEAPON) == (page == Page.WEAPONS)
	var options := profile.bag.filter(fits) + profile.gear.values().filter(fits)
	return options[0] if not options.is_empty() else null


# --- Lo puesto y la suma ----------------------------------------------------------------------------

func _show_worn() -> void:
	UiKit.clear(_gear)
	for gear_slot in PlayerProfile.GEAR:
		var slot := ItemSlot.create()
		var item: ItemInstance = profile.gear[gear_slot]
		slot.ghost = ItemDB.icon(GHOSTS[gear_slot], true)
		slot.show_item(item)
		slot.selected = _rune != &"" and item != null and not item.runes.is_empty()
		_wire(slot, item)
		_gear.add_child(slot)


func _show_stats() -> void:
	UiKit.clear(_stats)
	_stats.add_child(UiKit.label("Nivel %d" % profile.level, UiKit.GOLD))
	var total := profile.total_stats()
	for key: StringName in Stats.CAPS:
		var value: float = minf(total.get(key, 0.0), Stats.CAPS[key])
		if absf(value) > 0.0005 and Stats.INFO[key][1] != "!":
			var full: bool = value >= Stats.CAPS[key] - 0.0005
			_stats.add_child(UiKit.paragraph(Stats.describe(key, value) + (" (tope)" if full else ""), 92, UiKit.GOLD if full else UiKit.TEXT))
	if profile.food != &"":
		_stats.add_child(UiKit.paragraph("Comida: %s" % ItemDB.FOODS[profile.food].name, 92, UiKit.BETTER))
	if profile.rested:
		_stats.add_child(UiKit.paragraph("Bien Descansado", 92, UiKit.BETTER))


# --- Armas y armaduras ------------------------------------------------------------------------------

func _show_bag(filter: Callable, empty: String) -> void:
	var found := profile.bag.filter(filter)
	if found.is_empty():
		_middle.add_child(UiKit.paragraph(empty, GRID.x, UiKit.DIM))
		return
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	for item: ItemInstance in found:
		var slot := ItemSlot.create().show_item(item)
		slot.dimmed = _rune != &"" and item.runes.is_empty()
		_wire(slot, item)
		grid.add_child(slot)
	_middle.add_child(TouchScroll.create(grid, GRID.y if _rune == &"" else GRID.y - 44.0))


## Señalar una casilla enseña su pieza; pulsarla la usa; con el clic derecho queda fija para llegar a sus botones.
func _wire(slot: ItemSlot, item: ItemInstance) -> void:
	slot.hovered.connect(func(inside: bool) -> void:
		if inside and item != null and not _fixed:
			_select(item))
	slot.clicked.connect(func(button: int) -> void:
		_fixed = button == MOUSE_BUTTON_RIGHT and item != null and _rune == &""
		if _fixed:
			_select(item)
		else:
			_use(item))


## Detalles y botones de una pieza, puesta o en la bolsa.
func _select(item: ItemInstance) -> void:
	compare_item(item)
	if _rune != &"":
		return
	_shown = item
	_panel.custom_minimum_size.y = DETAILS - RUNE_ROW * maxi(0, item.runes.size() - item.runes.count(&"") - 1)
	var loose := item in profile.bag
	_action.offer(item, "Equipar" if loose else "Quitar" if item.data().slot != ItemData.Slot.WEAPON else "", _use.bind(item))


func _use(item: ItemInstance) -> void:
	_fixed = false
	_click_item(item, func() -> bool: return _wear(item) if item in profile.bag else profile.unequip(profile.gear.find_key(item)))


func _wear(item: ItemInstance) -> bool:
	if not profile.equip(item):
		return false
	ui.notice("Equipaste %s" % item.title(), item.color(), item.data().icon)
	return true


func _show_footer() -> void:
	UiKit.clear(_footer)
	_footer.add_child(UiKit.big_button("Equipar lo mejor", func() -> void:
		var changes := Outfit.equip_best(profile)
		if changes > 0:
			Sfx.play(&"chain", -2.0)
			ui.sparkle(_gear.get_global_rect().get_center(), UiKit.GOLD, 24)
		ui.notice("Ya llevas lo mejor" if changes == 0 else "Equipado lo mejor: %d %s" % [changes, "pieza" if changes == 1 else "piezas"], UiKit.BETTER)))
	_footer.add_child(UiKit.big_button("Ordenar: %s" % ("Nivel" if _by_level else "Rareza"), func() -> void:
		var by_level := _by_level
		_by_level = not _by_level
		profile.sort_bag(by_level)
		Sfx.play(&"click", -4.0)))
	var spare := Salvage.commons(profile)
	var recycle := UiKit.big_button("Reciclar comunes (%d)" % spare.size(), func() -> void:
		var haul := Salvage.recycle(profile, spare)
		Sfx.play(&"money", 0.0)
		ui.sparkle(get_global_mouse_position(), Color("#ffc84a"), 24)
		ui.notice("Reciclado: %s" % Salvage.describe(haul), Color("#ffc84a")), not spare.is_empty())
	recycle.add_theme_color_override(&"font_color", ItemDB.RARITY_COLORS[ItemDB.Rarity.COMMON])
	_footer.add_child(recycle)


# --- Runas ------------------------------------------------------------------------------------------

## Dos pasos: elegir la runa y elegir la pieza.
func _show_runes() -> void:
	if _rune != &"":
		describe_text(ItemDB.RUNES[_rune].display_name, ItemDB.RUNES[_rune].description, ItemDB.RUNES[_rune].color)
		_middle.add_child(UiKit.label("Toca una pieza con hueco", UiKit.GOLD))
		_show_bag(func(item: ItemInstance) -> bool: return not item.runes.is_empty(), "En la bolsa no hay ninguna. Prueba con las que llevas puestas, a la izquierda.")
		_middle.add_child(UiKit.big_button("Elegir otra runa", func() -> void:
			_rune = &""
			refresh()))
		return
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	for id: StringName in ItemDB.RUNES:
		# De nivel II y III, solo las que se tienen.
		var owned: int = profile.runes.get(id, 0)
		if ItemDB.rune_rank(id) > 1 and owned <= 0:
			continue
		var slot := ItemSlot.create().show_entry(ItemCatalog.get_item(ItemCatalog.RUNE, id), owned)
		slot.direct = true
		slot.dimmed = owned <= 0
		var describe := func() -> void: describe_text(ItemDB.RUNES[id].display_name, ItemDB.RUNES[id].description, ItemDB.RUNES[id].color)
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe.call())
		slot.clicked.connect(func(_button: int) -> void:
			if owned > 0:
				_rune = id
				refresh()
			else:
				describe.call())
		grid.add_child(slot)
	_middle.add_child(grid)
	_middle.add_child(UiKit.paragraph("Elige una runa y luego la pieza.", GRID.x, UiKit.DIM))


func _click_item(item: ItemInstance, otherwise: Callable) -> void:
	if item == null:
		return
	if _rune != &"":
		if RuneWork.fit(profile, item, item.runes.find(&""), _rune):
			Sfx.play(&"rune")
			ui.sparkle(get_global_mouse_position(), ItemDB.RUNES[_rune].color)
		else:
			ui.notice("Ese objeto no tiene huecos de runa" if item.runes.is_empty() else "Sin hueco libre: quítale antes una runa")
		_rune = &""
		_shown = item
		refresh()
		return
	if otherwise.call():
		Sfx.play(&"chain", -4.0)
	else:
		ui.notice("Las armas se cambian equipando otra")


# --- Consumibles ------------------------------------------------------------------------------------

func _show_consumables() -> void:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	for id in ItemDB.CONSUMABLES:
		var info := ItemDB.CONSUMABLES[id]
		var owned: int = profile.consumables.get(id, 0)
		var slot := ItemSlot.create().show_entry(info, owned)
		slot.direct = true
		slot.dimmed = owned <= 0
		var show_it := func() -> void:
			describe_text(info.name, info.text)
			_offer_shortcuts(id)
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				show_it.call())
		slot.clicked.connect(func(_button: int) -> void: show_it.call())
		grid.add_child(slot)
	_middle.add_child(grid)
	_middle.add_child(UiKit.label("Atajos en combate", UiKit.GOLD))
	var bar := HBoxContainer.new()
	for i in profile.quick.size():
		var slot := ItemSlot.create().show_icon(ItemDB.CONSUMABLES[profile.quick[i]].iconKey, profile.consumables.get(profile.quick[i], 0), UiKit.GOLD)
		slot.direct = true
		slot.clicked.connect(func(_button: int) -> void:
			describe_text("Atajo %d: %s" % [i + 1, ItemDB.CONSUMABLES[profile.quick[i]].name], ItemDB.CONSUMABLES[profile.quick[i]].text))
		bar.add_child(slot)
	_middle.add_child(bar)
	_middle.add_child(UiKit.paragraph("Toca uno de arriba y elige en qué atajo lo quieres.", GRID.x, UiKit.DIM))


func _offer_shortcuts(id: StringName) -> void:
	UiKit.clear(_action)
	var line := HBoxContainer.new()
	line.add_child(UiKit.label("Atajo", UiKit.DIM))
	for i in profile.quick.size():
		var spot := UiKit.big_button(str(i + 1), func() -> void:
			profile.set_quick(i, id)
			Sfx.play(&"click", -4.0), profile.quick[i] != id)
		spot.custom_minimum_size.x = 20
		line.add_child(spot)
	_action.add_child(line)


# --- Materiales -------------------------------------------------------------------------------------

func _show_materials() -> void:
	var scroll := TouchScroll.new()
	scroll.custom_minimum_size = GRID
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.mouse_filter = MOUSE_FILTER_PASS
	for id: StringName in EconomyManager.MATERIALS:
		var info := EconomyManager.info(id)
		var owned := EconomyManager.amount(id)
		var slot := ItemSlot.create().show_entry(info, owned)
		slot.direct = true
		slot.dimmed = owned <= 0
		slot.mouse_filter = MOUSE_FILTER_PASS
		var show_it := func() -> void: describe_text(info.name, _use_of(id), info.color)
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				show_it.call())
		slot.clicked.connect(func(_button: int) -> void: show_it.call())
		grid.add_child(slot)
	scroll.add_child(grid)
	_middle.add_child(scroll)


## Para qué sirve, en una frase.
static func _use_of(id: StringName) -> String:
	if id in HomeState.FERTILIZERS:
		return "Abono para tu huerta: una pieza más o Cosecha Dorada."
	if String(id).begins_with("seed_"):
		return "Plántala en la huerta de tu isla."
	if HomeState.CROPS.has(id):
		return HomeState.CROPS[id].use
	if String(id).begins_with("fish_"):
		return "Pescado: cocínalo en casa o con Mira."
	return "Para construir en tu isla, forjar y elaborar."
