class_name PortalWindow
extends GameWindow
## Selector de Incursiones: una tarjeta por mazmorra y la dificultad. Decide el líder del escuadrón; los demás ven su
## elección en directo.

const CARD := Vector2(84, 92)

var _tabs: HBoxContainer
var _cards: HBoxContainer
var _info: VBoxContainer
var _bottom: HBoxContainer
## Arco que se está mirando; se puede hojear sin cambiar la elección.
var _arc: int = -1
var _seen: StringName = &""


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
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
	var rift: bool = not choice.mods.is_empty()
	UiKit.clear(_tabs)
	if _seen != choice.map:
		_seen = choice.map
		_arc = Biomes.arc(choice.map)
	var names: Array[String] = []
	for page in Biomes.ARCS:
		names.append(page.name)
	names.append("Grietas")
	var tabs := UiKit.tabs(names, Biomes.ARCS.size() if rift else _arc, func(i: int) -> void:
		if i < Biomes.ARCS.size():
			_arc = i
			if rift and leader:
				ui.arena.choose(choice.map, choice.difficulty)
			else:
				refresh()
		elif not leader:
			ui.notice("El líder elige")
		elif not Rifts.unlocked(profile):
			ui.notice("Vence al menos dos incursiones para abrir las Grietas")
		else:
			_roll())
	_tabs.add_child(tabs)
	UiKit.clear(_cards)
	if rift:
		_show_rift(choice, leader)
		return
	for id: StringName in Biomes.ARCS[_arc].maps:
		_cards.add_child(_card(id, id == choice.map, leader))
	var info: Dictionary = Biomes.ALL[choice.map]
	UiKit.clear(_info)
	var head := UiKit.row([UiKit.label(info.name, info.color), UiKit.space()])
	if WeeklyBoss.biome(profile) == choice.map and WeeklyBoss.waiting(profile):
		head.add_child(UiKit.label("¡Jefe de la semana! Premio extra:", UiKit.GOLD))
		head.add_child(UiKit.price(WeeklyBoss.PRIZE, false))
	else:
		head.add_child(UiKit.label("Jefe: " + info.boss_name, UiKit.GOLD))
	_info.add_child(head)
	_info.add_child(UiKit.paragraph(info.text, 410))
	var best: int = profile.cleared.get(choice.map, 0)
	var hard := Biomes.DIFFICULTIES[choice.difficulty]
	var mine := profile.gear_power()
	var advised := Biomes.power(choice.map, choice.difficulty)
	head.add_child(UiKit.label("Poder %d (tienes %d)" % [advised, mine], UiKit.WORSE if mine < advised else UiKit.BETTER))
	_info.add_child(UiKit.row([UiKit.label("Conjunto: " + ItemDB.SETS[info.set].name, Color("#8ff5e4")), UiKit.space(),
			UiKit.label("Muy duro para ti: mejor con nivel %d" % hard.level, UiKit.WORSE) if profile.level < int(hard.level) else UiKit.label("Equipo bajo: se puede, pero costará", Color("#ffb35c")) if mine < advised else UiKit.label("Mejor victoria: " + Biomes.DIFFICULTIES[best - 1].name if best > 0 else "Sin vencer", UiKit.DIM)]))
	_show_bottom(choice, leader, "Cruzar todos" if get_tree().get_nodes_in_group(&"players").size() > 1 else "¡Cruzar!")


func _show_bottom(choice: Dictionary, leader: bool, action: String) -> void:
	UiKit.clear(_bottom)
	for i in Biomes.DIFFICULTIES.size():
		var hard := Biomes.DIFFICULTIES[i]
		var button := UiKit.button("%s · botín x%s" % [hard.name, String.num(hard.loot, 1).trim_suffix(".0")], func() -> void: ui.arena.choose(choice.map, i, choice.mods))
		button.disabled = not leader and i != choice.difficulty
		button.add_theme_color_override(&"font_color", hard.color if i == choice.difficulty else UiKit.DIM)
		if i == choice.difficulty:
			button.add_theme_stylebox_override(&"normal", UiKit.box("button_hover", 4, 4))
		_bottom.add_child(button)
	_bottom.add_child(UiKit.space())
	if leader:
		var go := UiKit.primary_button(action, func() -> void:
			ui.arena.request_travel.rpc_id(1, choice.map, choice.difficulty, choice.mods)
			close_requested.emit())
		go.disabled = not Biomes.unlocked(choice.map, profile)
		_bottom.add_child(go)
	else:
		_bottom.add_child(UiKit.label("El líder elige y abre el Portal", Color("#ffb35c")))


## Otra Grieta al azar: sitio y dos reglas rotas.
func _roll() -> void:
	var next := Rifts.roll(profile)
	ui.arena.choose(next.map, ui.arena.choice.difficulty, next.mods)


func _show_rift(choice: Dictionary, leader: bool) -> void:
	_cards.add_child(_card(choice.map, true, false))
	for id: StringName in choice.mods:
		var info: Dictionary = Rifts.MODS[id]
		var box := PanelContainer.new()
		box.add_theme_stylebox_override(&"panel", UiKit.box("box", 4, 6))
		var column := VBoxContainer.new()
		column.custom_minimum_size = Vector2(134, 78)
		column.add_child(UiKit.row([UiKit.icon(&"rift"), UiKit.label(info.name, info.color)]))
		column.add_child(UiKit.paragraph(info.text, 132, UiKit.TEXT))
		box.add_child(column)
		_cards.add_child(box)
	UiKit.clear(_info)
	var best: float = profile.rift_best.get(choice.difficulty, 0.0)
	_info.add_child(UiKit.row([UiKit.label("Contra el reloj, con dos reglas rotas", Color("#ff9ad0")), UiKit.space(), UiKit.label("Tu marca: %s" % (RunTally.clock(best) if best > 0.0 else "ninguna"), UiKit.GOLD)]))
	var line := UiKit.row([UiKit.label("Premio extra al cerrarla:", UiKit.DIM), UiKit.price(Rifts.REWARD[choice.difficulty], false), UiKit.space()])
	if leader:
		line.add_child(UiKit.button("Buscar otra", _roll))
	_info.add_child(line)
	_show_bottom(choice, leader, "Entrar en la Grieta")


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
	picture.size = Vector2(76, 59)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.modulate = Color.WHITE if open or chosen else Color(0.42, 0.4, 0.52)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(picture)
	var needs: StringName = info.get("needs", &"")
	var state := "Próximamente" if info.get("soon", false) else "¡Jefe semanal!" if WeeklyBoss.biome(profile) == id and WeeklyBoss.waiting(profile) else "Elegida" if chosen else "Disponible" if open else "Vence en %s" % String(Biomes.ALL[needs].name).get_slice(" ", 0)
	for line: Array in [[String(info.name).get_slice(" ", 0), 65.0, info.color if open or chosen else UiKit.DIM], [state, 77.0, UiKit.GOLD if chosen else UiKit.DIM]]:
		var label := UiKit.label(line[0], line[2])
		label.clip_text = true
		label.position = Vector2(2, line[1])
		label.size = Vector2(80, 10)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(label)
	card.pressed.connect(func() -> void: ui.arena.choose(id, ui.arena.choice.difficulty))
	return card
