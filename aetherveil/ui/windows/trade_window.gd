class_name TradeWindow
extends GameWindow
## Mesa de intercambio entre dos jugadores.

var _bag: GridContainer
var _mine: GridContainer
var _theirs: GridContainer
var _state: Label
var _amber: Label
var _their_amber: Label
var _items: Array[ItemInstance] = []
var _coins: int = 0


func build() -> void:
	_bag = GridContainer.new()
	_bag.columns = 6
	_mine = GridContainer.new()
	_mine.columns = 4
	_theirs = GridContainer.new()
	_theirs.columns = 4
	_state = UiKit.label("", UiKit.GOLD)
	_amber = UiKit.label("0", Color("#ffc84a"))
	_their_amber = UiKit.label("0", Color("#ffc84a"))
	var partner := PlayerController.find(ui, ui.arena.trades.partner)
	var table := VBoxContainer.new()
	table.add_child(UiKit.label("Tú das"))
	table.add_child(_mine)
	table.add_child(UiKit.row([UiKit.icon(&"coin"), _amber, UiKit.button("-10", _coin.bind(-10)), UiKit.button("+10", _coin.bind(10)), UiKit.button("+100", _coin.bind(100))]))
	table.add_child(UiKit.label("%s da" % (partner.display_name if partner != null else "El otro")))
	table.add_child(_theirs)
	table.add_child(UiKit.row([UiKit.icon(&"coin"), _their_amber]))
	table.add_child(_state)
	table.add_child(UiKit.row([UiKit.button("Confirmar", func() -> void: ui.arena.trades.confirm()), UiKit.button("Cancelar", func() -> void: close_requested.emit())]))
	var body := HBoxContainer.new()
	body.add_child(TouchScroll.create(_bag, 190.0))
	body.add_child(table)
	body.add_child(details_panel(100, 160))
	content.add_child(body)
	ui.arena.trades.updated.connect(_on_updated)
	_show({ "items": [], "amber": 0 }, _theirs)


func refresh() -> void:
	fill_bag(_bag, func(item: ItemInstance, _button: int) -> void:
		if item in _items:
			_items.erase(item)
		elif _items.size() < TradeManager.MAX_ITEMS:
			_items.append(item)
		_send(), _items)
	UiKit.clear(_mine)
	for i in TradeManager.MAX_ITEMS:
		_mine.add_child(ItemSlot.create().show_item(_items[i] if i < _items.size() else null))
	_amber.text = str(_coins)


func _coin(amount: int) -> void:
	_coins = clampi(_coins + amount, 0, EconomyManager.amount(EconomyManager.AMBER))
	_send()


func _send() -> void:
	ui.arena.trades.offer(_items, _coins)
	refresh()


func _show(offer: Dictionary, grid: GridContainer) -> void:
	UiKit.clear(grid)
	for i in TradeManager.MAX_ITEMS:
		var item := ItemInstance.from_dict(offer.items[i]) if i < offer.items.size() else null
		var slot := ItemSlot.create().show_item(item)
		slot.hovered.connect(func(inside: bool) -> void:
			if inside and item != null:
				compare_item(item))
		grid.add_child(slot)


func _on_updated(offer: Dictionary, theirs: Dictionary, my_ok: bool, their_ok: bool) -> void:
	_show(theirs, _theirs)
	_their_amber.text = str(int(theirs.amber))
	# Lo que no cabe en el trato vuelve a la bolsa, diciendo por qué.
	var too_much: bool = int(offer.amber) < _coins
	var too_high: bool = offer.items.size() < _items.size()
	if too_much or too_high:
		_coins = int(offer.amber)
		_items = ui.arena.trades.offered.duplicate()
		refresh()
		_state.text = "A su nivel no puede recibir más ámbar en esta sala" if too_much else "Esa pieza es de demasiado nivel para la otra persona"
		return
	_state.text = "Has confirmado; falta el otro" if my_ok else "El otro ya confirmó" if their_ok else "Cambiar algo anula las confirmaciones"


func on_close() -> void:
	if ui.arena.trades.partner != 0:
		ui.arena.trades.cancel()


func closes_outside() -> bool:
	return false
