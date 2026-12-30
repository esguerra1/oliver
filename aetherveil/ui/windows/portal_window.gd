class_name PortalWindow
extends GameWindow
## Selector de Incursiones: una tarjeta por mazmorra y la dificultad. Decide el líder del escuadrón; los demás ven su
## elección en directo.

const CARD := Vector2(100, 92)

var _cards: HBoxContainer
var _info: VBoxContainer
var _bottom: HBoxContainer


func build() -> void:
	_cards = HBoxContainer.new()
	content.add_child(_cards)
	_info = VBoxContainer.new()
	_info.custom_minimum_size = Vector2(414, 46)
	content.add_child(_info)
	_bottom = HBoxContainer.new()
	content.add_child(_bottom)
	ui.arena.choice_changed.connect(refresh)


func on_close() -> void:
	ui.arena.choice_changed.disconnect(refresh)


func refresh() -> void:
	var choice := ui.arena.choice
	var leader := multiplayer.is_server()
	UiKit.clear(_cards)
	for id: StringName in Biomes.ALL:
		_cards.add_child(_card(id, id == choice.map, leader))
	var info: Dictionary = Biomes.ALL[choice.map]
	UiKit.clear(_info)
	_info.add_child(UiKit.row([UiKit.label(info.name, info.color), UiKit.label("· " + info.kind, UiKit.DIM), UiKit.space(), UiKit.label("Jefe: " + info.boss_name, UiKit.GOLD)]))
	_info.add_child(UiKit.paragraph(info.text, 410))
	var best: int = profile.cleared.get(choice.map, 0)
	_info.add_child(UiKit.row([UiKit.label("Conjunto: " + ItemDB.SETS[info.set].name, Color("#8ff5e4")), UiKit.space(),
			UiKit.label("Mejor victoria: " + Biomes.DIFFICULTIES[best - 1].name if best > 0 else "Sin vencer", UiKit.DIM)]))
	UiKit.clear(_bottom)
	for i in Biomes.DIFFICULTIES.size():
		var hard := Biomes.DIFFICULTIES[i]
		var button := UiKit.button("%s x%s" % [hard.name, String.num(hard.loot, 1).trim_suffix(".0")], func() -> void: ui.arena.choose(choice.map, i))
		button.disabled = not leader and i != choice.difficulty
		button.add_theme_color_override(&"font_color", hard.color if i == choice.difficulty else UiKit.DIM)
		if i == choice.difficulty:
			button.add_theme_stylebox_override(&"normal", UiKit.box("button_hover", 4, 4))
		_bottom.add_child(button)
	_bottom.add_child(UiKit.space())
	if leader:
		var go := UiKit.button("Cruzar con todo el escuadrón", func() -> void:
			ui.arena.request_travel.rpc_id(1, choice.map, choice.difficulty)
			close_requested.emit())
		go.disabled = not Biomes.unlocked(choice.map, profile)
		_bottom.add_child(go)
	else:
		_bottom.add_child(UiKit.label("El líder elige y abre el Portal", Color("#ffb35c")))


func _card(id: StringName, chosen: bool, leader: bool) -> Button:
	var info: Dictionary = Biomes.ALL[id]
	var open := Biomes.unlocked(id, profile)
	var card := Button.new()
	card.custom_minimum_size = CARD
	card.disabled = not leader or not open
	card.add_theme_stylebox_override(&"normal", UiKit.box("button_hover" if chosen else "button", 4, 4))
	card.add_theme_stylebox_override(&"disabled", UiKit.box("button_hover" if chosen else "button_disabled", 4, 4))
	var picture := TextureRect.new()
	picture.texture = load("res://assets/ui/run_%s.png" % id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2(4, 4)
	picture.size = Vector2(92, 59)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.modulate = Color.WHITE if open or chosen else Color(0.42, 0.4, 0.52)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(picture)
	var needs: StringName = info.get("needs", &"")
	var state := "Próximamente" if info.get("soon", false) else "Elegida" if chosen else "Disponible" if open else "Vence en %s" % String(Biomes.ALL[needs].name).get_slice(" ", 0)
	for line: Array in [[info.name, 65.0, info.color if open or chosen else UiKit.DIM], [state, 76.0, UiKit.GOLD if chosen else UiKit.DIM]]:
		var label := UiKit.label(line[0], line[2])
		label.clip_text = true
		label.position = Vector2(2, line[1])
		label.size = Vector2(96, 10)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(label)
	card.pressed.connect(func() -> void: ui.arena.choose(id, ui.arena.choice.difficulty))
	return card
