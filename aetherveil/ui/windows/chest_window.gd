class_name ChestWindow
extends GameWindow
## Cofre personal de la cabaña (equipo y runas) y maniquí: tocar algo lo cambia de sitio.

## Alto de cada rejilla: con más huecos, se desliza.
const TALL: float = 158.0

var _grid: GridContainer
var _bag: GridContainer
var _count: Label
var _side: VBoxContainer
var _tabs: HBoxContainer
var _more: VBoxContainer
## 0 equipo, 1 runas.
var _page: int = 0


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	var left := VBoxContainer.new()
	_count = UiKit.label("", UiKit.GOLD)
	left.add_child(_count)
	_grid = _make_grid()
	left.add_child(TouchScroll.create(_grid, TALL))
	body.add_child(left)
	var middle := VBoxContainer.new()
	middle.add_child(UiKit.label("Bolsa", UiKit.GOLD))
	_bag = _make_grid()
	middle.add_child(TouchScroll.create(_bag, TALL))
	body.add_child(middle)
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = 98
	_side.add_child(details_panel(98, 108))
	_more = VBoxContainer.new()
	_side.add_child(_more)
	if profile.home.levels[&"cabin"] >= 2:
		_side.add_child(UiKit.button("Vestir el maniquí", func() -> void:
			profile.home.mannequin = HomeState.read_mannequin({ "race": profile.race, "weapon": profile.gear[&"weapon_1"].data().weapon_id, "look": PlayerProfile.plain(profile.outfit()), "a": Appearance.pack(profile.appearance()) })
			profile.home.changed.emit()
			Sfx.play(&"chain", -4.0)
			ui.notice("El maniquí luce lo que llevas puesto", Color("#8df0a0"))))
		_side.add_child(UiKit.button("Guardar maniquí", func() -> void:
			profile.home.mannequin = {}
			profile.home.changed.emit()))
	body.add_child(_side)
	content.add_child(body)


func _make_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 6
	return grid


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_grid)
	UiKit.clear(_bag)
	UiKit.clear(_more)
	_tabs.add_child(UiKit.icon_tabs([[&"tab_armor", "Equipo"], [&"rune", "Runas"]] as Array[Array], _page, func(i: int) -> void:
		_page = i
		describe_text("", "")
		refresh()
		_center.call_deferred()))
	var cost := profile.home.chest_cost()
	if not cost.is_empty() and _page == 0:
		_more.add_child(UiKit.big_button("Ampliar: +%d huecos" % HomeState.CHEST_STEP, func() -> void:
			if _pay(cost):
				profile.home.widen_chest()
				_center.call_deferred()))
		_more.add_child(UiKit.price(cost))
	if _page == 1:
		_show_runes()
	else:
		_show_gear()


func _show_gear() -> void:
	var chest := profile.home.chest
	var room := profile.home.chest_size()
	_count.text = "Cofre  %d/%d" % [chest.size(), room]
	_grid.columns = 5
	for i in maxi(room, chest.size()):
		_grid.add_child(_slot(chest[i] if i < chest.size() else null, func(item: ItemInstance) -> void:
			if profile.bag_full():
				ui.notice("Bolsa llena")
				return
			chest.erase(item)
			profile.add_item(item)))
	for i in maxi(profile.bag_size(), profile.bag.size()):
		_bag.add_child(_slot(profile.bag[i] if i < profile.bag.size() else null, func(item: ItemInstance) -> void:
			if chest.size() >= room:
				ui.notice("Cofre lleno: amplíalo o mejora la cabaña")
				return
			chest.append(item)
			profile.remove_item(item)))


func _show_runes() -> void:
	_count.text = "Cofre"
	_grid.columns = 5
	_move_runes(_grid, profile.home.chest_runes, profile.runes)
	_move_runes(_bag, profile.runes, profile.home.chest_runes)


func _move_runes(grid: GridContainer, from: Dictionary, to: Dictionary) -> void:
	for id: StringName in ItemDB.RUNES:
		if from.get(id, 0) <= 0:
			continue
		var rune := ItemDB.RUNES[id]
		var slot := ItemSlot.create().show_entry(ItemCatalog.get_item(ItemCatalog.RUNE, id), from[id])
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_text(rune.display_name, rune.description, rune.color))
		slot.clicked.connect(func(_button: int) -> void:
			if to.get(id, 0) >= HomeState.RUNE_STACK:
				return
			from[id] -= 1
			to[id] = to.get(id, 0) + 1
			Sfx.play(&"gem", -6.0)
			profile.changed.emit())
		slot.direct = true
		grid.add_child(slot)
	if grid.get_child_count() == 0:
		grid.add_child(UiKit.label("Vacío", UiKit.DIM))


func _slot(item: ItemInstance, move: Callable) -> ItemSlot:
	var slot := ItemSlot.create().show_item(item)
	if item != null:
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				compare_item(item))
		slot.clicked.connect(func(_button: int) -> void:
			Sfx.play(&"click", -4.0)
			move.call(item))
	return slot
