class_name TouchScroll
extends ScrollContainer
## Lista que se desliza con el dedo aunque se empiece encima de un botón, y que nunca pide más alto que `limit`.

## Dedo que se mueve más que esto (píxeles del juego): está deslizando, no tocando.
const SLOP: float = 6.0
const _DOWN: StringName = &"tap_from"

## Alto máximo; 0: el que le den.
var limit: float = 0.0:
	set(value):
		limit = value
		_fit()


static func create(inside: Control, p_limit: float = 0.0) -> TouchScroll:
	var node := TouchScroll.new()
	node.horizontal_scroll_mode = SCROLL_MODE_DISABLED
	inside.size_flags_horizontal = SIZE_EXPAND_FILL
	inside.size_flags_vertical = SIZE_EXPAND_FILL
	node.add_child(inside)
	inside.minimum_size_changed.connect(node._fit)
	node.limit = p_limit
	return node


## La envuelve para que su borde de abajo caiga siempre entre dos renglones: una línea a medias se lee mal.
func whole_lines() -> MarginContainer:
	var frame := MarginContainer.new()
	frame.size_flags_vertical = SIZE_EXPAND_FILL
	frame.add_child(self)
	var trim := func() -> void:
		frame.add_theme_constant_override(&"margin_bottom", roundi(frame.size.y - _last_line(frame.size.y)))
	frame.resized.connect(trim, CONNECT_DEFERRED)
	(get_child(0) as Control).resized.connect(trim, CONNECT_DEFERRED)
	return frame


## Hasta dónde llega el último renglón entero en este alto.
func _last_line(room: float) -> float:
	var inside := get_child(0) as Control
	if inside.size.y <= room:
		return room
	var best := 0.0
	for label: Label in inside.find_children("*", "Label", true, false):
		var line := float(label.get_line_height() + label.get_theme_constant(&"line_spacing"))
		var top := label.global_position.y - inside.global_position.y
		for i in label.get_line_count():
			var end := top + line * (i + 1)
			if end <= room:
				best = maxf(best, end)
	return best if best > 0.0 else room


func _fit() -> void:
	if limit > 0.0 and get_child_count() > 0:
		custom_minimum_size.y = minf((get_child(0) as Control).get_combined_minimum_size().y, limit)


## Antes de que el toque llegue a un botón: que también se lo cuente a la lista. El motor suelta el botón si se desliza.
func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or not is_visible_in_tree():
		return
	for node: Control in find_children("*", "Control", true, false):
		if node.mouse_filter == MOUSE_FILTER_STOP and not node is Range and not node is LineEdit:
			node.mouse_filter = MOUSE_FILTER_PASS


## Para casillas dibujadas a mano: true al levantar el dedo donde se puso, sin haber deslizado.
static func tapped(node: Control, event: InputEvent) -> bool:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return false
	if press.pressed:
		node.set_meta(_DOWN, press.global_position)
		return false
	var from: Vector2 = node.get_meta(_DOWN, Vector2.INF)
	node.set_meta(_DOWN, Vector2.INF)
	return from.distance_to(press.global_position) <= SLOP
