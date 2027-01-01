class_name ItemActions
extends VBoxContainer
## Botones de una pieza elegida: usarla, soltarla (con pregunta si es valiosa) y quitarle runas.

var window: GameWindow
var _asking: ItemInstance


static func create(p_window: GameWindow) -> ItemActions:
	var node := ItemActions.new()
	node.window = p_window
	return node


## `primary`: texto del botón principal; vacío si no lo hay. Solo lo que va en la bolsa se puede soltar.
func offer(item: ItemInstance, primary: String, action: Callable) -> void:
	UiKit.clear(self)
	var loose := item in window.profile.bag
	if _asking == item and loose:
		_ask(item)
		return
	_asking = null
	var line := HBoxContainer.new()
	if primary != "":
		line.add_child(UiKit.big_button(primary, action))
	if loose:
		line.add_child(UiKit.big_button("Soltar", func() -> void:
			if item.precious():
				_asking = item
				offer(item, primary, action)
			else:
				_drop(item)))
	add_child(line)
	add_rune_rows(self, window, item)


## Una fila por runa puesta: cuál es, el botón y lo que cuesta. La usan el inventario y la forja.
static func add_rune_rows(box: Container, in_window: GameWindow, item: ItemInstance) -> void:
	for i in item.runes.size():
		if item.runes[i] == &"":
			continue
		var rune := ItemDB.RUNES[item.runes[i]]
		var cost := RuneWork.fee(item, i)
		box.add_child(UiKit.row([UiKit.icon(rune.icon), UiKit.big_button("Quitar runa", func() -> void:
			if not in_window.can_pay(cost):
				return
			if RuneWork.take_out(in_window.profile, item, i):
				Sfx.play(&"rune")
				in_window.ui.sparkle(in_window.get_global_mouse_position(), rune.color, 24)
				in_window.ui.notice("%s vuelve a tu bolsa" % rune.display_name, rune.color)), UiKit.price(cost)]))


## El «No» queda donde estaba «Soltar»: dos toques seguidos sin querer no tiran nada.
func _ask(item: ItemInstance) -> void:
	var what := "%s" % ItemDB.RARITY_NAMES[item.rarity]
	if item.upgrade > 0:
		what += " +%d" % item.upgrade
	if item.runes.any(func(rune: StringName) -> bool: return rune != &""):
		what += " con runa"
	add_child(UiKit.label("¿Soltar? Es %s" % what, item.color()))
	add_child(UiKit.row([UiKit.big_button("Sí, soltar", _drop.bind(item)), UiKit.big_button("No", func() -> void:
		_asking = null
		window.refresh())]))


func _drop(item: ItemInstance) -> void:
	_asking = null
	if LootDrop.toss(window.ui.player, item):
		Sfx.play(&"pick", -4.0, Vector2.INF, 0.8)
		window.ui.notice("Soltaste %s. Sigue en el suelo hasta que te vayas." % item.title(), item.color(), item.data().icon)
