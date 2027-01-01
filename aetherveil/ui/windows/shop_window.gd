class_name ShopWindow
extends GameWindow
## Mercader: consumibles, un escaparate que cambia cada día y mochilas más grandes.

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
		var item := LootManager.roll_item(&"shop", profile.level)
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
		if int(info.buyPrice) <= 0:
			continue
		var cost := { EconomyManager.AMBER: int(info.buyPrice) }
		var slot := ItemSlot.create().show_entry(info, profile.consumables.get(id, 0))
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_text(info.name, info.text))
		goods.add_child(UiKit.row([slot, UiKit.price(cost), UiKit.space(), UiKit.button("Comprar", func() -> void:
			if _pay(cost):
				profile.add_consumable(id))]))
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
				compare_item(item))
		var buy := UiKit.button("Vendido" if sold else "Comprar", func() -> void:
			if profile.bag_full():
				ui.notice("Bolsa llena")
			elif _pay(entry.cost):
				profile.contracts[entry.key] = 1
				profile.add_item(item))
		buy.disabled = sold
		shelf.add_child(UiKit.row([slot, UiKit.price(entry.cost), UiKit.space(), buy]))
	_show_bag(shelf)
	_area.add_child(shelf)


func _show_bag(shelf: VBoxContainer) -> void:
	var cost := profile.bag_cost()
	shelf.add_child(UiKit.label("Tu mochila: %d huecos" % profile.bag_size(), UiKit.GOLD))
	if cost.is_empty():
		shelf.add_child(UiKit.label("Es la más grande", UiKit.DIM))
		return
	shelf.add_child(UiKit.row([UiKit.big_button("Ampliar a %d" % PlayerProfile.BAG_SIZES[profile.bag_more + 1], func() -> void:
		if _pay(cost):
			profile.widen_bag()
			ui.notice("Mochila ampliada: %d huecos" % profile.bag_size(), UiKit.BETTER)), UiKit.price(cost)]))
