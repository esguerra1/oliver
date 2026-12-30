class_name ContractsWindow
extends GameWindow
## Tablón: tres contratos diarios y uno semanal.

var _list: VBoxContainer


func build() -> void:
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 290
	content.add_child(_list)
	content.add_child(UiKit.label("Los fragmentos cromáticos pagan estelas y mascotas en la Taberna.", UiKit.DIM))


func refresh() -> void:
	UiKit.clear(_list)
	for contract in Contracts.current():
		var progress: int = profile.contracts.get(contract.key, 0)
		var claimed := progress < 0
		var done: bool = progress >= contract.count
		var text := UiKit.label("%s%s\n%d / %d" % ["[Semanal] " if contract.weekly else "", contract.text % contract.count, contract.count if claimed else progress, contract.count],
				UiKit.DIM if claimed else Color("#8df0a0") if done else UiKit.TEXT)
		text.custom_minimum_size.x = 170
		var claim := UiKit.button("Cobrado" if claimed else "Cobrar", func() -> void:
			profile.contracts[contract.key] = -1
			EconomyManager.add(EconomyManager.AMBER, contract.amber)
			EconomyManager.add(EconomyManager.FRAGMENTS, contract.fragments)
			profile.add_xp(60 if not contract.weekly else 300)
			profile.changed.emit()
			Sfx.play(&"coin", 0.0)
			ui.sparkle(get_global_mouse_position(), Color("#ffe27a")))
		claim.disabled = not done
		var reward := HBoxContainer.new()
		for entry: Array in [[EconomyManager.AMBER, contract.amber], [EconomyManager.FRAGMENTS, contract.fragments]]:
			reward.add_child(UiKit.icon(EconomyManager.INFO[entry[0]].icon))
			reward.add_child(UiKit.label(str(entry[1]), EconomyManager.INFO[entry[0]].color))
		_list.add_child(UiKit.row([UiKit.icon(&"scroll"), text, reward, UiKit.space(), claim]))
