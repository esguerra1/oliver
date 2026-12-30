class_name QuickTravel
extends Control
## Atajos de la plaza y la isla: Portal, Isla y, si hay algo que cobrar, las Crónicas. Dos toques y estás jugando.

signal service_wanted(id: StringName)

var ui: GameUi
var _keys: HBoxContainer
var _shown: String = ""


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_keys = HBoxContainer.new()
	_keys.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_keys.grow_horizontal = GROW_DIRECTION_BOTH
	_keys.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(_keys)


func _process(_delta: float) -> void:
	visible = ui.arena != null and ui.arena.in_hub() and not ui.busy() and is_instance_valid(ui.player)
	if not visible:
		return
	_keys.offset_bottom = -44 if not TouchControls.active else -236
	_keys.offset_top = _keys.offset_bottom - 20
	var home := ui.arena.home.owner_peer != 0
	var ready := Story.is_done(SaveManager.profile)
	var now := "%s%s" % [home, ready]
	if now == _shown:
		return
	_shown = now
	UiKit.clear(_keys)
	_add("Portal", &"portal", &"portal")
	_add("Zarpar" if home else "Isla", &"island", &"travel")
	if ready:
		_add("¡Cobrar!", &"quest", &"contracts")


func _add(text: String, icon: StringName, service: StringName) -> void:
	var button := UiKit.button(text, func() -> void:
		if service == &"contracts":
			ContractsWindow.page = 0
		service_wanted.emit(service), icon)
	button.custom_minimum_size = Vector2(62, 20)
	button.expand_icon = true
	_keys.add_child(button)


## ¿Cae este toque sobre un botón? TouchControls lo deja pasar.
func covers(at: Vector2) -> bool:
	return visible and _keys.get_global_rect().grow(3).has_point(at)
