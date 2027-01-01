class_name GuidesWindow
extends GameWindow
## Guía Rápida: todas las tarjetas, para releerlas cuando se quiera, y repasar los controles o volver a ver la entrada.


func build() -> void:
	var scroll := TouchScroll.new()
	scroll.custom_minimum_size = Vector2(330, 172)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)
	for id in Guides.ALL:
		var info: Dictionary = Guides.ALL[id]
		var words := VBoxContainer.new()
		words.add_theme_constant_override(&"separation", 0)
		words.add_child(UiKit.label(info.title, UiKit.GOLD))
		words.add_child(UiKit.paragraph(info.text, 280, UiKit.TEXT))
		list.add_child(UiKit.row([UiKit.icon(info.icon, false), words]))
	content.add_child(scroll)
	var steps := UiKit.button("Repasar los controles", func() -> void:
		close_requested.emit()
		ui.steps.practise())
	steps.disabled = not ui.arena.in_hub()
	content.add_child(UiKit.row([steps, UiKit.button("Ver la entrada", func() -> void:
		close_requested.emit()
		ui.opening.play(true, false))]))
