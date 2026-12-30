class_name ForgeWindow
extends GameWindow
## Forja de Ceniza: mejorar, forjar armadura, fundir runas y vender.

enum Mode { UPGRADE, CRAFT, RUNES, SELL }

const CRAFT_COST: Array[int] = [70, 190]

var _mode: Mode = Mode.UPGRADE
var _tabs: HBoxContainer
var _area: HBoxContainer
var _picked: ItemInstance


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	for entry: Array in [["Mejorar", Mode.UPGRADE], ["Forjar", Mode.CRAFT], ["Fundir runas", Mode.RUNES], ["Vender", Mode.SELL]]:
		_tabs.add_child(UiKit.button(entry[0], func() -> void:
			_mode = entry[1]
			_picked = null
			refresh()))
	var body := HBoxContainer.new()
	_area = HBoxContainer.new()
	_area.custom_minimum_size = Vector2(230, 150)
	body.add_child(_area)
	body.add_child(details_panel(112, 150))
	content.add_child(body)


func refresh() -> void:
	UiKit.clear(_area)
	for i in _tabs.get_child_count():
		(_tabs.get_child(i) as Button).disabled = i == _mode
	match _mode:
		Mode.UPGRADE: _show_upgrade()
		Mode.CRAFT: _show_craft()
		Mode.RUNES: _show_runes()
		Mode.SELL: _show_sell()


func _show_upgrade() -> void:
	var list := GridContainer.new()
	list.columns = 5
	var options: Array[ItemInstance] = []
	for gear_slot in PlayerProfile.GEAR:
		if profile.gear[gear_slot] != null:
			options.append(profile.gear[gear_slot])
	options.append_array(profile.bag)
	for item in options.slice(0, 25):
		var slot := ItemSlot.create().show_item(item)
		slot.selected = item == _picked
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_item(item))
		slot.clicked.connect(func(_button: int) -> void:
			_picked = item
			refresh())
		list.add_child(slot)
	_area.add_child(list)
	var side := VBoxContainer.new()
	_area.add_child(side)
	if _picked == null:
		side.add_child(UiKit.paragraph("Elige un objeto para templarlo.", 84))
		return
	describe_item(_picked)
	side.add_child(UiKit.paragraph(_picked.title(), 84, _picked.color()))
	if _picked.upgrade >= ItemDB.MAX_UPGRADE:
		side.add_child(UiKit.label("Mejora máxima", UiKit.GOLD))
		return
	var cost := { EconomyManager.AMBER: _picked.upgrade_cost(), EconomyManager.TEARS: _picked.upgrade_tears() }
	side.add_child(UiKit.label("Pasa a +%d: +8%%" % (_picked.upgrade + 1), Color("#8df0a0")))
	side.add_child(UiKit.price(cost))
	side.add_child(UiKit.button("Templar", func() -> void:
		if not EconomyManager.spend(cost):
			ui.notice("No te alcanza")
			return
		_picked.upgrade += 1
		_forged(_picked.color())
		profile.track(&"upgrade")
		profile.changed.emit()))


func _show_craft() -> void:
	var column := VBoxContainer.new()
	_area.add_child(column)
	column.add_child(UiKit.paragraph("Encarga una pieza de tu nivel. Con lágrimas sale siempre Rara o mejor.", 220))
	for entry: Array in [["Arma", ItemData.Slot.WEAPON, &"scythe"], ["Coraza", ItemData.Slot.CHEST, &"chest_bark"], ["Capa", ItemData.Slot.CAPE, &"cape_ash"], ["Nexo", ItemData.Slot.NEXUS, &"nexus_prism"]]:
		var name_label := UiKit.label(entry[0])
		name_label.custom_minimum_size.x = 38
		var cheap := { EconomyManager.AMBER: _craft_price(0) }
		var fine := { EconomyManager.AMBER: _craft_price(1), EconomyManager.TEARS: 4 }
		column.add_child(UiKit.row([UiKit.icon(entry[2]), name_label, UiKit.button("Normal", _craft.bind(entry[1], cheap, false)), UiKit.price(cheap),
				UiKit.button("Fina", _craft.bind(entry[1], fine, true)), UiKit.price(fine)]))


func _craft_price(tier: int) -> int:
	return int(CRAFT_COST[tier] * (1.0 + 0.12 * (profile.level - 1)))


func _craft(slot: ItemData.Slot, cost: Dictionary, fine: bool) -> void:
	if profile.bag_full():
		ui.notice("Bolsa llena")
		return
	if not EconomyManager.spend(cost):
		ui.notice("No te alcanza")
		return
	var pool := ItemDB.ITEMS.keys().filter(func(id: StringName) -> bool: return ItemDB.ITEMS[id].slot == slot and not String(id).ends_with("_plain"))
	var rarity := LootManager.roll_rarity(1 if fine else 0, 0, 0.0)
	if fine:
		rarity = maxi(rarity, ItemDB.Rarity.RARE) as ItemDB.Rarity
	var item := ItemInstance.create(pool.pick_random(), rarity, profile.level)
	profile.add_item(item)
	describe_item(item)
	_forged(item.color())
	ui.notice("Forjado: %s (%s)" % [item.title(), ItemDB.RARITY_NAMES[item.rarity]])


func _show_runes() -> void:
	var column := VBoxContainer.new()
	_area.add_child(column)
	column.add_child(UiKit.paragraph("Funde 3 runas iguales en otra distinta al azar.", 220))
	var grid := GridContainer.new()
	grid.columns = 3
	column.add_child(grid)
	for id: StringName in ItemDB.RUNES:
		var amount: int = profile.runes.get(id, 0)
		var slot := ItemSlot.create(28).show_icon(ItemDB.RUNES[id].icon, amount, ItemDB.RUNES[id].color)
		slot.dimmed = amount < 3
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_text(ItemDB.RUNES[id].display_name, ItemDB.RUNES[id].description, ItemDB.RUNES[id].color))
		var fuse := UiKit.button("Fundir", func() -> void:
			var others := ItemDB.RUNES.keys().filter(func(other: StringName) -> bool: return other != id)
			var made: StringName = others.pick_random()
			profile.runes[id] -= 3
			profile.add_rune(made)
			_forged(ItemDB.RUNES[made].color)
			ui.notice("Obtienes: %s" % ItemDB.RUNES[made].display_name))
		fuse.disabled = amount < 3
		grid.add_child(UiKit.row([slot, fuse]))


func _show_sell() -> void:
	var grid := GridContainer.new()
	grid.columns = 6
	_area.add_child(grid)
	fill_bag(grid, func(item: ItemInstance, _button: int) -> void: _sell(item))
	var side := VBoxContainer.new()
	_area.add_child(side)
	side.add_child(UiKit.paragraph("Clic en un objeto para venderlo.", 56))
	side.add_child(UiKit.button("Comunes", func() -> void:
		for item: ItemInstance in profile.bag.duplicate():
			if item.rarity == ItemDB.Rarity.COMMON:
				_sell(item)))


func _sell(item: ItemInstance) -> void:
	for rune in item.runes:
		if rune != &"":
			profile.runes[rune] = profile.runes.get(rune, 0) + 1
	EconomyManager.add(EconomyManager.AMBER, item.sell_price())
	Sfx.play(&"coin", -4.0)
	profile.remove_item(item)


func _forged(color: Color) -> void:
	Sfx.play(&"forge", 0.0)
	ui.sparkle(get_global_mouse_position(), color)
	ui.sparkle(get_global_mouse_position(), Color("#ff9a3d"))
	ui.shake_window(self)
