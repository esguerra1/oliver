class_name GearRow
extends HBoxContainer
## Un hueco de la ficha de personaje: la casilla y, al lado, cómo se llama el hueco y qué hay en él.

signal picked

const TEXT: float = 84.0

var slot: ItemSlot


## `mirrored`: el texto a la izquierda de la casilla. `action`: un botón pequeño al final del texto, si lo lleva.
static func create(heading: String, text: String, color: Color, mirrored: bool, width: float = TEXT, action: Control = null) -> GearRow:
	var node := GearRow.new()
	node.add_theme_constant_override(&"separation", 4)
	node.custom_minimum_size.y = ItemSlot.SIDE
	node.slot = ItemSlot.create()
	node.slot.direct = true
	node.slot.clicked.connect(func(_button: int) -> void: node.picked.emit())
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", -3)
	words.alignment = ALIGNMENT_CENTER
	words.custom_minimum_size.x = width if action == null else width - action.custom_minimum_size.x - 2.0
	for line: Array in [[heading, UiKit.GOLD], [text, color]]:
		var label := UiKit.label(CrispText.fit(line[0], words.custom_minimum_size.x), line[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(label)
	# Tocar el nombre vale igual que tocar la casilla.
	words.mouse_filter = MOUSE_FILTER_STOP
	words.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
			UiKit.squeeze(node.slot)
			node.picked.emit())
	var order: Array = [node.slot, words, action]
	if mirrored:
		order.reverse()
	for part: Control in order:
		if part != null:
			part.size_flags_vertical = SIZE_SHRINK_CENTER
			node.add_child(part)
	return node
