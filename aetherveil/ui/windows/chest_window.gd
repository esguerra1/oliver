class_name ChestWindow
extends GameWindow
## Cofre personal de la cabaña y maniquí: tocar una pieza la cambia de sitio.

var _grid: GridContainer
var _bag: GridContainer
var _count: Label
var _side: VBoxContainer


func build() -> void:
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	var left := VBoxContainer.new()
	_count = UiKit.label("", UiKit.GOLD)
	left.add_child(_count)
	_grid = _make_grid()
	left.add_child(_grid)
	body.add_child(left)
	var middle := VBoxContainer.new()
	middle.add_child(UiKit.label("Bolsa", UiKit.GOLD))
	_bag = _make_grid()
	middle.add_child(_bag)
	body.add_child(middle)
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = 112
	_side.add_child(details_panel(112, 120))
	if profile.home.levels[&"cabin"] >= 2:
		_side.add_child(UiKit.button("Vestir el maniquí", func() -> void:
			profile.home.mannequin = HomeState.read_mannequin({ "race": profile.race, "weapon": profile.gear[&"weapon_1"].data().weapon_id, "look": PlayerProfile.plain(profile.look), "a": Appearance.pack(profile.appearance()) })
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
	grid.columns = 5
	return grid


func refresh() -> void:
	var chest := profile.home.chest
	var room := profile.home.chest_size()
	_count.text = "Cofre  %d/%d" % [chest.size(), room]
	UiKit.clear(_grid)
	for i in room:
		_grid.add_child(_slot(chest[i] if i < chest.size() else null, func(item: ItemInstance) -> void:
			if profile.bag_full():
				ui.notice("Bolsa llena")
				return
			chest.erase(item)
			profile.add_item(item)))
	UiKit.clear(_bag)
	for i in PlayerProfile.BAG_SIZE:
		_bag.add_child(_slot(profile.bag[i] if i < profile.bag.size() else null, func(item: ItemInstance) -> void:
			if chest.size() >= room:
				ui.notice("Cofre lleno: mejora la cabaña")
				return
			chest.append(item)
			profile.remove_item(item)))


func _slot(item: ItemInstance, move: Callable) -> ItemSlot:
	var slot := ItemSlot.create(25).show_item(item)
	if item != null:
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_item(item, worn_like(item)))
		slot.clicked.connect(func(_button: int) -> void:
			Sfx.play(&"click", -4.0)
			move.call(item))
	return slot
