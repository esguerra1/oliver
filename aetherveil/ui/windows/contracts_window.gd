class_name ContractsWindow
extends GameWindow
## Lyra, la Cronista: la historia, los contratos del día y de la semana, y las marcas de las Grietas Fracturadas.

static var page: int = 0

var _tabs: HBoxContainer
var _list: VBoxContainer


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(330, 150)
	content.add_child(_list)


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_list)
	var names: Array[String] = ["Historia" + (" (!)" if Story.is_done(profile) else ""), "Crónica"]
	if Awakening.is_open(profile, &"jobs"):
		names.append_array(["Contratos" + (" (!)" if _waiting() else ""), "Grietas"])
	page = mini(page, names.size() - 1)
	_tabs.add_child(UiKit.tabs(names, page, func(i: int) -> void:
		page = i
		refresh()))
	match page:
		0: _show_story()
		1: _show_chronicle()
		2: _show_contracts()
		3: _show_marks()


## Cada capítulo se lee en voz alta una vez.
static var _read_aloud: int = -1


func _waiting() -> bool:
	return Contracts.current().any(func(contract: Dictionary) -> bool: return profile.contracts.get(contract.key, 0) >= contract.count)


# --- Historia -----------------------------------------------------------------------------------------

func _show_story() -> void:
	var step := Story.current(profile)
	_list.add_child(UiKit.label("Capítulo %d de %d" % [mini(profile.chapter + 1, Story.STEPS.size()), Story.STEPS.size()], UiKit.DIM))
	if step.is_empty():
		_list.add_child(UiKit.label("Fin del primer arco", UiKit.GOLD, true))
		_list.add_child(UiKit.paragraph("Lyra: «Por ahora no sé cómo sigue. Nadie lo sabe, y eso es lo bueno.» Pronto habrá capítulos nuevos.", 320))
		return
	_list.add_child(UiKit.label(step.title, UiKit.GOLD, true))
	if _read_aloud != profile.chapter:
		_read_aloud = profile.chapter
		Sfx.hush_voice()
		Sfx.voice(StringName("story_%s" % step.id))
	_list.add_child(UiKit.paragraph("%s: «%s»" % [step.who, step.text], 320, UiKit.TEXT))
	_list.add_child(HSeparator.new())
	var done := Story.is_done(profile)
	var count := Story.progress(profile)
	_list.add_child(UiKit.label("%s%s" % [step.task, "  (%d/%d)" % [count, step.count] if int(step.count) > 1 else ""], Color("#8df0a0") if done else Color("#8ff5e4")))
	_list.add_child(UiKit.row([UiKit.label("Recompensa:", UiKit.DIM), _reward(step.reward)]))
	_list.add_child(UiKit.big_button("Cobrar y seguir" if done else "Aún no está hecho", func() -> void:
		var closed := Story.claim(profile)
		Sfx.play(&"fanfare", -2.0)
		ui.sparkle(get_global_mouse_position(), Color("#ffe27a"), 30)
		if closed.has("scene"):
			ui.play_scene(closed.scene)
			return
		refresh(), done))


func _reward(reward: Dictionary) -> HBoxContainer:
	var line := HBoxContainer.new()
	for id: Variant in reward:
		var extra: Variant = Story.EXTRAS.get(str(id))
		var info: Dictionary = { "iconKey": extra[0], "color": UiKit.TEXT, "name": extra[1] } if extra != null else EconomyManager.info(StringName(str(id)))
		line.add_child(UiKit.icon(info.iconKey))
		line.add_child(UiKit.label("%d%s" % [reward[id], " " + info.name if extra != null else ""], info.color))
	return line


# --- Crónica ----------------------------------------------------------------------------------------

## Lo vivido hasta ahora, para leerlo y oírlo otra vez: conversaciones y recuerdos de cada lugar.
func _show_chronicle() -> void:
	_list.add_child(UiKit.label("Conversaciones", UiKit.GOLD))
	var talks := GridContainer.new()
	talks.columns = 2
	for id in Scenes.ALL:
		var open := Scenes.earned(profile, id)
		var entry := UiKit.button(Scenes.ALL[id].title if open else "?", func() -> void: ui.play_scene(id))
		entry.custom_minimum_size = Vector2(163, 24)
		entry.disabled = not open
		talks.add_child(entry)
	_list.add_child(talks)
	for place in Memories.ALL:
		_list.add_child(UiKit.row([UiKit.label(Biomes.title(place), Biomes.ALL[place].color), UiKit.space(), UiKit.label("Recuerdos %d de %d" % [Memories.had(profile, place), Memories.ALL[place].size()], UiKit.DIM)]))
		for memory: Dictionary in Memories.ALL[place]:
			if not profile.memories.has(memory.id):
				continue
			var words := UiKit.paragraph("%s: «%s»" % [memory.who, memory.text], 272, UiKit.TEXT)
			_list.add_child(UiKit.row([words, UiKit.space(), UiKit.button("Oír", func() -> void:
				Sfx.hush_voice()
				Sfx.voice(Memories.voice(memory)))]))


# --- Contratos ----------------------------------------------------------------------------------------

func _show_contracts() -> void:
	for contract in Contracts.current():
		var progress: int = profile.contracts.get(contract.key, 0)
		var claimed := progress < 0
		var done: bool = progress >= contract.count
		var text := UiKit.label("%s%s\n%d / %d" % ["[Semanal] " if contract.weekly else "", contract.text % contract.count, contract.count if claimed else progress, contract.count],
				UiKit.DIM if claimed else Color("#8df0a0") if done else UiKit.TEXT)
		text.custom_minimum_size.x = 190
		var claim := UiKit.button("Cobrado" if claimed else "Cobrar", func() -> void:
			profile.contracts[contract.key] = -1
			EconomyManager.add(EconomyManager.AMBER, contract.amber)
			EconomyManager.add(EconomyManager.FRAGMENTS, contract.fragments)
			profile.add_xp(60 if not contract.weekly else 300)
			profile.changed.emit()
			Sfx.play(&"coin", 0.0)
			ui.sparkle(get_global_mouse_position(), Color("#ffe27a")))
		claim.disabled = not done
		var reward := HBoxContainer.new()
		for entry: Array in [[EconomyManager.AMBER, contract.amber], [EconomyManager.FRAGMENTS, contract.fragments]]:
			reward.add_child(UiKit.icon(EconomyManager.INFO[entry[0]].iconKey))
			reward.add_child(UiKit.label(str(entry[1]), EconomyManager.INFO[entry[0]].color))
		_list.add_child(UiKit.row([UiKit.icon(&"scroll"), text, reward, UiKit.space(), claim]))
	_list.add_child(UiKit.label("Los fragmentos cromáticos pagan los cosméticos del Bazar.", UiKit.DIM))


# --- Marcas -------------------------------------------------------------------------------------------

## Las tuyas y las de tus amigos (llegan con su tarjeta).
func _show_marks() -> void:
	_list.add_child(UiKit.label("Grietas cerradas: %d" % profile.rifts_won, UiKit.GOLD))
	var line := HBoxContainer.new()
	for i in Biomes.DIFFICULTIES.size():
		var hard := Biomes.DIFFICULTIES[i]
		var box := PanelContainer.new()
		box.add_theme_stylebox_override(&"panel", UiKit.box("box", 4, 5))
		var words := UiKit.label("%s\n%s" % [hard.name, RunTally.clock(profile.rift_best[i]) if profile.rift_best.has(i) else "Sin marca"], hard.color)
		words.custom_minimum_size.x = 92
		box.add_child(words)
		line.add_child(box)
	_list.add_child(line)
	_list.add_child(UiKit.label("Tabla de amigos (Normal)", UiKit.GOLD))
	var board: Array[Array] = []
	if profile.rift_best.has(0):
		board.append([profile.rift_best[0], profile.player_name + " (tú)"])
	var friends: Dictionary = Social.book("friends")
	for tag: String in friends:
		var mark := float(friends[tag].card.get("g", 0))
		if mark > 0.0:
			board.append([mark, Social.name_of(tag)])
	board.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(5, board.size()):
		_list.add_child(UiKit.row([UiKit.label("%d." % (i + 1), UiKit.GOLD if i == 0 else UiKit.DIM), UiKit.label(board[i][1]), UiKit.space(), UiKit.label(RunTally.clock(board[i][0]), Color("#8ff5e4"))]))
	if board.is_empty():
		_list.add_child(UiKit.paragraph("Nadie ha cerrado una Grieta todavía. Se abren en el Portal del Velo.", 320))
