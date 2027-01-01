class_name ShopWindow
extends GameWindow
## Mercado de Vespera: frascos, un escaparate que cambia cada día y mochilas más grandes. Cada tarjeta dice qué es y cuánto
## cuesta, de menos a más; al tocarla se lee para qué sirve. Solo «Comprar» gasta.

const CARD := Vector2(78, 70)
const SIDE := Vector2(118, 180)
const BAG: StringName = &"bag"

var _tabs: HBoxContainer
var _goods: VBoxContainer
var _deal: VBoxContainer
## Id del frasco, clave del escaparate o BAG.
var _picked: StringName = &""


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 6)
	_goods = VBoxContainer.new()
	_goods.add_theme_constant_override(&"separation", 2)
	body.add_child(_goods)
	var side := VBoxContainer.new()
	side.add_child(details_panel(SIDE.x, SIDE.y - 40.0))
	_deal = VBoxContainer.new()
	_deal.custom_minimum_size = Vector2(SIDE.x, 38)
	_deal.add_theme_constant_override(&"separation", 1)
	side.add_child(_deal)
	body.add_child(side)
	content.add_child(body)


## Frascos que se venden, del más barato al más caro.
static func flasks() -> Array:
	var ids := ItemDB.CONSUMABLES.keys().filter(func(id: StringName) -> bool: return int(ItemDB.CONSUMABLES[id].buyPrice) > 0)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return ItemDB.CONSUMABLES[a].buyPrice < ItemDB.CONSUMABLES[b].buyPrice)
	return ids


## Mismo escaparate todo el día para el mismo nivel; lo comprado no vuelve a salir.
func _stock() -> Array[Dictionary]:
	var stock: Array[Dictionary] = []
	seed(Contracts.today() * 31 + profile.level)
	for i in 4:
		var item := LootManager.roll_item(&"shop", profile.level)
		var amber := int(item.sell_price() * EconomyManager.SHOP_MARKUP)
		stock.append({ "key": StringName("s%d_%d_%d" % [Contracts.today(), profile.level, i]), "item": item,
				"cost": { EconomyManager.AMBER: amber, EconomyManager.TEARS: maxi(0, int(item.rarity) - 1) * 6 } })
	randomize()
	stock.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.cost[EconomyManager.AMBER] < b.cost[EconomyManager.AMBER])
	return stock


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_goods)
	UiKit.clear(_deal)
	_tabs.add_child(MarketTabs.create(MarketTabs.GEAR, func(id: StringName) -> void: service_wanted.emit(id)))
	if _picked == &"":
		_picked = flasks()[0]
	_goods.add_child(UiKit.label("Frascos: se usan en plena mazmorra", UiKit.GOLD))
	var line := HBoxContainer.new()
	for id: StringName in flasks():
		line.add_child(_flask(id))
	_goods.add_child(line)
	_goods.add_child(UiKit.label("Equipo de hoy: te lo pones y te hace más fuerte", UiKit.GOLD))
	var shelf := HBoxContainer.new()
	for entry in _stock():
		shelf.add_child(_piece(entry))
	_goods.add_child(shelf)
	_goods.add_child(_bag())


func _flask(id: StringName) -> GoodsCard:
	var info: Dictionary = ItemDB.CONSUMABLES[id]
	var cost := { EconomyManager.AMBER: int(info.buyPrice) }
	var card := GoodsCard.create(ItemDB.icon(info.iconKey), info.name, ItemCatalog.rarity_color(info.rarity), CARD)
	card.cost = cost
	_wire(card, id)
	if _picked == id:
		describe_text(info.name, "%s\n\nLlevas %d." % [info.text, profile.consumables.get(id, 0)])
		_offer(cost, "Comprar", func() -> void:
			profile.add_consumable(id)
			ui.notice("%s: ya llevas %d" % [info.name, profile.consumables[id]], UiKit.BETTER, info.iconKey))
	return card


func _piece(entry: Dictionary) -> GoodsCard:
	var item: ItemInstance = entry.item
	var sold: bool = profile.contracts.get(entry.key, 0) == 1
	var card := GoodsCard.create(ItemDB.icon(item.data().icon), item.data().display_name, item.color(), CARD)
	card.cost = entry.cost
	card.state = "Vendido" if sold else ""
	card.dimmed = sold
	_wire(card, entry.key)
	if _picked == entry.key:
		compare_item(item)
		if sold:
			_deal.add_child(UiKit.paragraph("Ya es tuyo. Mañana habrá otras cuatro piezas.", SIDE.x, UiKit.DIM))
		else:
			_offer(entry.cost, "Comprar", func() -> void:
				profile.contracts[entry.key] = 1
				profile.add_item(item)
				ui.notice("%s: póntelo en la mochila" % item.data().display_name, item.color()), not profile.bag_full())
	return card


func _bag() -> Control:
	var cost := profile.bag_cost()
	var line := UiKit.row([UiKit.icon(&"chest"), UiKit.label("Mochila: %d huecos" % profile.bag_size(), UiKit.TEXT), UiKit.space()])
	if cost.is_empty():
		line.add_child(UiKit.label("Es la más grande", UiKit.DIM))
		return line
	line.add_child(UiKit.price(cost))
	line.add_child(UiKit.big_button("Ampliar a %d" % PlayerProfile.BAG_SIZES[profile.bag_more + 1], func() -> void:
		if _pay(cost):
			profile.widen_bag()
			ui.notice("Mochila ampliada: %d huecos" % profile.bag_size(), UiKit.BETTER)))
	return line


func _wire(card: GoodsCard, key: StringName) -> void:
	card.selected = _picked == key
	card.picked.connect(func() -> void:
		_picked = key
		refresh())


## Precio, botón y, si no alcanza, cuánto falta y de dónde sale.
func _offer(cost: Dictionary, action: String, deliver: Callable, room: bool = true) -> void:
	var rich := EconomyManager.can_afford(cost)
	var buy := UiKit.primary_button(action if room else "Mochila llena", func() -> void:
		if _pay(cost):
			deliver.call(), rich and room)
	buy.size_flags_horizontal = SIZE_EXPAND_FILL
	_deal.add_child(UiKit.row([UiKit.price(cost), buy]))
	if not rich:
		_deal.add_child(UiKit.label(EconomyManager.missing(cost), UiKit.WORSE))
