class_name InventoryWindow
extends GameWindow
## Equipo puesto, bolsa y runas. Clic: equipar o quitar. Runa y luego objeto: engarzar.

const GHOSTS: Dictionary[StringName, StringName] = {
	&"weapon_1": &"germinal_crook", &"weapon_2": &"axe", &"chest": &"chest_plain", &"cape": &"cape_plain", &"nexus": &"nexus_plain",
}

var _gear: VBoxContainer
var _bag: GridContainer
var _runes: HBoxContainer
var _stats: Label
var _rune: StringName = &""


func build() -> void:
	_gear = VBoxContainer.new()
	_bag = GridContainer.new()
	_bag.columns = 6
	_runes = HBoxContainer.new()
	_runes.add_theme_constant_override(&"separation", 2)
	_stats = UiKit.label("")
	var middle := VBoxContainer.new()
	middle.add_child(_bag)
	middle.add_child(_runes)
	var body := HBoxContainer.new()
	body.add_child(_gear)
	body.add_child(_stats)
	body.add_child(middle)
	body.add_child(details_panel(108, 160))
	content.add_child(body)
	_stats.custom_minimum_size.x = 92
	_stats.size_flags_vertical = SIZE_SHRINK_BEGIN


func refresh() -> void:
	UiKit.clear(_gear)
	for gear_slot in PlayerProfile.GEAR:
		var slot := ItemSlot.create(28)
		var item: ItemInstance = profile.gear[gear_slot]
		slot.ghost = ItemDB.icon(GHOSTS[gear_slot], true)
		slot.show_item(item)
		slot.selected = _rune != &"" and item != null and not item.runes.is_empty()
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_item(item))
		slot.clicked.connect(func(_button: int) -> void: _click_item(item, func() -> bool: return profile.unequip(gear_slot)))
		_gear.add_child(slot)
	fill_bag(_bag, func(item: ItemInstance, _button: int) -> void: _click_item(item, func() -> bool: return profile.equip(item)))
	UiKit.clear(_runes)
	for id: StringName in ItemDB.RUNES:
		var slot := ItemSlot.create(25).show_icon(ItemDB.RUNES[id].icon, profile.runes.get(id, 0), ItemDB.RUNES[id].color)
		slot.dimmed = profile.runes.get(id, 0) <= 0
		slot.selected = id == _rune
		slot.hovered.connect(func(inside: bool) -> void:
			if inside:
				describe_text(ItemDB.RUNES[id].display_name, ItemDB.RUNES[id].description + "\n\nElige la runa y luego un objeto con hueco.", ItemDB.RUNES[id].color))
		slot.clicked.connect(func(_button: int) -> void:
			_rune = &"" if _rune == id or profile.runes.get(id, 0) <= 0 else id
			refresh())
		_runes.add_child(slot)
	var total := profile.total_stats()
	var lines: PackedStringArray = ["Nivel %d" % profile.level, ""]
	for key: StringName in Stats.CAPS:
		var value: float = minf(total.get(key, 0.0), Stats.CAPS[key])
		if absf(value) > 0.0005:
			lines.append(Stats.describe(key, value))
	_stats.text = "\n".join(lines)


func _click_item(item: ItemInstance, otherwise: Callable) -> void:
	if item == null:
		return
	if _rune != &"":
		var hole := item.runes.find(&"")
		if hole < 0:
			hole = 0
		if profile.socket_rune(item, hole, _rune):
			Sfx.play(&"gem", 0.0)
			ui.sparkle(get_global_mouse_position(), ItemDB.RUNES[_rune].color)
			_rune = &""
			refresh()
			return
		ui.notice("Ese objeto no tiene huecos de runa")
		_rune = &""
		refresh()
		return
	if otherwise.call():
		Sfx.play(&"chain", -4.0)
	else:
		ui.notice("Las armas se cambian equipando otra")
