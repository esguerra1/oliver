class_name ShopWindow
extends GameWindow
## Mercader: consumibles y un escaparate que cambia cada día.

var _area: HBoxContainer


func build() -> void:
	var body := HBoxContainer.new()
	_area = HBoxContainer.new()
	_area.add_theme_constant_override(&"separation", 10)
	body.add_child(_area)
	body.add_child(details_panel(108, 140))
	content.add_child(body)


## Mismo escaparate todo el día para el mismo nivel; lo comprado no vuelve a salir.
func _stock() -> Array[Dictionary]:
	var stock: Array[Dictionary] = []
	seed(Contracts.today() * 31 + profile.level)
	for i in 4:
		var item := LootManager.roll_item(1, profile.level, 0, 0.6)
		var amber := int(item.sell_price() * 3.2)
		stock.append({ "key": "s%d_%d_%d" % [Contracts.today(), profile.level, i], "item": item,
				"cost": { EconomyManager.AMBER: amber, EconomyManager.TEARS: maxi(0, int(item.rarity) - 1) * 6 } })
	randomize()
	return stock


func refresh() -> void:
	UiKit.clear(_area)
	var goods := VBoxContainer.new()
	goods.add_child(UiKit.label("Consumibles", UiKit.GOLD))
	for id: StringName in ItemDB.CONSUMABLES:
		var info: Dictionary = ItemDB.CONSUMABLES[id]
		var cost := { EconomyManager.AMBER: int(info.price) }
		var slot := ItemSlot.create().show_icon(info.icon, profile.consumables.get(id, 0))
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_text(info.name, info.text))
		goods.add_child(UiKit.row([slot, UiKit.price(cost), UiKit.space(), UiKit.button("Comprar", func() -> void:
			if _pay(cost):
				profile.consumables[id] = profile.consumables.get(id, 0) + 1
				profile.changed.emit())]))
	_area.add_child(goods)
	var shelf := VBoxContainer.new()
	shelf.add_child(UiKit.label("Hoy en el escaparate", UiKit.GOLD))
	for entry in _stock():
		var item: ItemInstance = entry.item
		var sold: bool = profile.contracts.get(entry.key, 0) == 1
		var slot := ItemSlot.create().show_item(item)
		slot.dimmed = sold
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_item(item, worn_like(item)))
		var buy := UiKit.button("Vendido" if sold else "Comprar", func() -> void:
			if profile.bag_full():
				ui.notice("Bolsa llena")
			elif _pay(entry.cost):
				profile.contracts[entry.key] = 1
				profile.add_item(item))
		buy.disabled = sold
		shelf.add_child(UiKit.row([slot, UiKit.price(entry.cost), UiKit.space(), buy]))
	_area.add_child(shelf)


func _pay(cost: Dictionary) -> bool:
	if not EconomyManager.spend(cost):
		ui.notice("No te alcanza")
		Sfx.play(&"lock", -4.0)
		return false
	Sfx.play(&"coin", -2.0)
	ui.sparkle(get_global_mouse_position(), Color("#ffc84a"))
	return true
