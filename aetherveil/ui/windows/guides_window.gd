class_name GuidesWindow
extends GameWindow
## Guía Rápida: todas las tarjetas, para releerlas cuando se quiera, y repetir los Primeros Pasos.


func build() -> void:
	var scroll := ScrollContainer.new()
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
	content.add_child(UiKit.button("Repetir los Primeros Pasos", func() -> void:
		profile.tutorial_done = false
		SaveManager.mark_dirty()
		close_requested.emit()))
