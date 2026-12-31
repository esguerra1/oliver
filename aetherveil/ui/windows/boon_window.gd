class_name BoonWindow
extends GameWindow
## Elige una de tres bendiciones para el resto de la incursión.

var _chosen: bool = false
var _options: Array[StringName] = []


func build() -> void:
	content.add_child(UiKit.label("Elige una. Dura hasta volver a La Raíz Flotante.", UiKit.DIM))
	_options = Boons.offer(profile.boons)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	for id in _options:
		var boon: Dictionary = Boons.ALL[id]
		var card := UiKit.button("", _choose.bind(id))
		card.custom_minimum_size = Vector2(104, 96)
		var column := VBoxContainer.new()
		column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		column.offset_top = 8
		column.mouse_filter = MOUSE_FILTER_IGNORE
		column.add_child(UiKit.icon(boon.icon, false))
		for line: Array in [[boon.name, UiKit.GOLD], [Stats.describe_all(boon.stats), UiKit.TEXT]]:
			var text := UiKit.label(line[0], line[1])
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(text)
		card.add_child(column)
		row.add_child(card)
	content.add_child(row)


func _choose(id: StringName) -> void:
	if _chosen:
		return
	_chosen = true
	profile.boons.append(id)
	profile.changed.emit()
	ui.notice("Bendición: %s" % Boons.ALL[id].name, Color("#8ff5e4"))
	if is_instance_valid(ui.player):
		ui.player.show_buff.rpc(Color("#8ff5e4"))
	Sfx.play(&"gem_2", 0.0)
	close_requested.emit()


## Cerrar sin elegir no la pierde: toca la primera.
func on_close() -> void:
	if not _chosen and not _options.is_empty():
		_choose(_options[0])


func closes_outside() -> bool:
	return false
