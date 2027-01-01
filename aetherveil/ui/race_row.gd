class_name RaceRow
extends HBoxContainer
## Las cuatro razas en fila, con su nombre; la elegida, en dorado. La usan el menú y el creador.

signal picked(id: StringName)

const HIGH: float = 36.0


static func create(chosen: StringName, pick: Callable) -> RaceRow:
	var line := RaceRow.new()
	line.add_theme_constant_override(&"separation", 2)
	line.picked.connect(pick)
	for id in Appearance.RACE_ORDER:
		line.add_child(line._button(id))
	line.mark(chosen)
	return line


func mark(chosen: StringName) -> void:
	for button: Button in get_children():
		var on := button.name == chosen
		button.size_flags_stretch_ratio = 1.5 if on else 1.0
		for state: StringName in [&"normal", &"hover"]:
			if on:
				button.add_theme_stylebox_override(state, UiKit.bright_box())
			else:
				button.remove_theme_stylebox_override(state)
		for state: StringName in [&"font_color", &"font_hover_color"]:
			button.add_theme_color_override(state, UiKit.INK if on else UiKit.DIM)


func _button(id: StringName) -> Button:
	var node := UiKit.button(RaceDB.RACES[id].display_name, func() -> void: picked.emit(id), StringName("race_%s" % id))
	node.name = id
	node.custom_minimum_size = Vector2(0, HIGH)
	node.size_flags_horizontal = SIZE_EXPAND_FILL
	node.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	node.clip_text = true
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	node.add_theme_constant_override(&"h_separation", 0)
	return node
