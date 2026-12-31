class_name BuildWindow
extends GameWindow
## Construir o mejorar una parcela de la isla. `service` dice cuál: build_cabin, build_farm...

var _plot: StringName


func build() -> void:
	_plot = StringName(String(service).trim_prefix("build_"))


func refresh() -> void:
	UiKit.clear(content)
	var info := HomeState.PLOTS[_plot]
	var level: int = profile.home.levels[_plot]
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 3)
	for i in info.levels.size():
		var step: Dictionary = info.levels[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override(&"panel", UiKit.box("button_hover" if i == level else "box", 4, 4))
		var column := VBoxContainer.new()
		column.custom_minimum_size = Vector2(134, 118)
		column.add_child(UiKit.label("%s %s" % [info.name, ["I", "II", "III"][i]] if info.levels.size() > 1 else info.name, UiKit.GOLD if i <= level else UiKit.DIM, true))
		var text := UiKit.paragraph(step.text, 132, UiKit.TEXT if i <= level else UiKit.DIM)
		text.size_flags_vertical = SIZE_EXPAND_FILL
		column.add_child(text)
		if i < level:
			column.add_child(UiKit.label("Construida", Color("#8df0a0")))
		else:
			var price := HFlowContainer.new()
			for id: StringName in step.cost:
				price.add_child(UiKit.price({ id: step.cost[id] }))
			column.add_child(price)
			column.add_child(UiKit.big_button("Construir" if i == 0 else "Mejorar", func() -> void:
				if _pay(step.cost):
					close_requested.emit()
					profile.home.build(_plot), i == level))
		card.add_child(column)
		body.add_child(card)
	content.add_child(body)
	content.add_child(purse([&"wood", &"ore", &"fiber", &"solar"]))
	content.add_child(UiKit.label("Los materiales se recogen en las incursiones: busca troncos, vetas y setas que brillan.", UiKit.DIM))
