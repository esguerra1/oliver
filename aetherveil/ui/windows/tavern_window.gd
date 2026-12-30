class_name TavernWindow
extends GameWindow
## Taberna de Mira: un plato que dura la próxima incursión y la recarga de frascos.

const FULL: Dictionary[StringName, int] = { &"potion": 5, &"ether": 2 }
const DISCOUNT: float = 0.7

var _menu: GridContainer
var _side: VBoxContainer
var _picked: StringName = &"stew"


func build() -> void:
	content.add_child(UiKit.label("Un plato por persona. El efecto dura toda la próxima incursión.", UiKit.DIM))
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	_menu = GridContainer.new()
	_menu.columns = 2
	body.add_child(_menu)
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = 168
	body.add_child(_side)
	content.add_child(body)
	_picked = profile.food if profile.food != &"" else _picked


func refresh() -> void:
	UiKit.clear(_menu)
	UiKit.clear(_side)
	for id: StringName in ItemDB.FOODS:
		var food: Dictionary = ItemDB.FOODS[id]
		var card := GoodsCard.create(ItemDB.icon(food.icon), food.name, Color("#8df0a0") if profile.food == id else Color("#c79a4b"), Vector2(96, 64))
		card.cost = _cost(id)
		card.state = "En el estómago" if profile.food == id else ""
		card.selected = id == _picked
		card.picked.connect(func() -> void:
			_picked = id
			refresh())
		_menu.add_child(card)
	var dish: Dictionary = ItemDB.FOODS[_picked]
	_side.add_child(UiKit.label(dish.name, UiKit.GOLD, true))
	_side.add_child(UiKit.label(Stats.describe_all(dish.stats, "\n"), Color("#8df0a0")))
	var eaten := profile.food == _picked
	_side.add_child(UiKit.big_button("Ya lo has comido" if eaten else "Cambiar de plato" if profile.food != &"" else "Servir", func() -> void:
		if _pay(_cost(_picked)):
			profile.food = _picked
			profile.track(&"eat")
			profile.changed.emit()
			Sfx.play(&"slime", -4.0, Vector2.INF, 1.6)
			ui.eat_effect(), not eaten))
	_side.add_child(HSeparator.new())
	_side.add_child(UiKit.label("Frascos", UiKit.GOLD))
	var price := 0
	var line := HBoxContainer.new()
	for id: StringName in FULL:
		var owned: int = profile.consumables.get(id, 0)
		price += int(maxi(0, FULL[id] - owned) * ItemDB.CONSUMABLES[id].price * DISCOUNT)
		line.add_child(UiKit.row([UiKit.icon(ItemDB.CONSUMABLES[id].icon), UiKit.label("%d/%d" % [owned, FULL[id]], UiKit.TEXT if owned >= FULL[id] else Color("#ff9a8a"))]))
	var cost := { EconomyManager.AMBER: price }
	line.add_child(UiKit.space())
	line.add_child(UiKit.price(cost))
	_side.add_child(line)
	_side.add_child(UiKit.big_button("Recargar todo" if price > 0 else "Vas lleno", func() -> void:
		if _pay(cost):
			for id: StringName in FULL:
				profile.consumables[id] = maxi(FULL[id], profile.consumables.get(id, 0))
			profile.changed.emit(), price > 0))


func _cost(id: StringName) -> Dictionary:
	return { EconomyManager.AMBER: int(ItemDB.FOODS[id].price) }
