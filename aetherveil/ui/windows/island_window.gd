class_name IslandWindow
extends GameWindow
## Tu isla de un vistazo: la felicidad y de qué sale, quién puede venir, la luz que tiene y la reliquia del pedestal.

const LEFT: float = 168.0
const RIGHT: float = 226.0


func refresh() -> void:
	UiKit.clear(content)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 10)
	columns.add_child(_show_happiness())
	columns.add_child(_show_choices())
	content.add_child(columns)


func _show_happiness() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = LEFT
	var total := Happiness.of(profile.home, profile)
	column.add_child(UiKit.label("Felicidad %d de 100" % total, UiKit.GOLD))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(LEFT, 10)
	bar.show_percentage = false
	bar.value = total
	column.add_child(bar)
	for part: Array in Happiness.parts(profile.home, profile):
		column.add_child(UiKit.row([UiKit.label(part[0], UiKit.TEXT if part[1] > 0 else UiKit.DIM), UiKit.space(), UiKit.label("+%d" % part[1], UiKit.BETTER if part[1] > 0 else UiKit.DIM)]))
	column.add_child(UiKit.paragraph("Cuanto más a gusto se está aquí, más trae tu ayudante cuando sale con un diario: ahora +%d%%." % roundi(Happiness.YIELD * total), LEFT))
	return column


func _show_choices() -> VBoxContainer:
	var home := profile.home
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = RIGHT
	column.add_child(UiKit.primary_button("Decorar, estilo y colores", func() -> void: service_wanted.emit(&"home_style")))
	column.add_child(UiKit.label("Quién puede venir", UiKit.GOLD))
	var doors := HomeState.ACCESS.keys()
	column.add_child(UiKit.tabs(HomeState.ACCESS.values() as Array[String], doors.find(home.access), func(i: int) -> void:
		home.access = doors[i]
		home.changed.emit()))
	column.add_child(UiKit.label("La luz de tu isla", UiKit.GOLD))
	var lights := GridContainer.new()
	lights.columns = 2
	for id in HomeState.THEMES:
		lights.add_child(_light_button(id))
	column.add_child(lights)
	column.add_child(UiKit.label("Pedestal: reliquia de un jefe", UiKit.GOLD))
	if profile.cleared.is_empty():
		column.add_child(UiKit.paragraph("Vence a un jefe y su reliquia flotará aquí, con sus últimas palabras dentro.", RIGHT))
		return column
	var relics := HFlowContainer.new()
	relics.custom_minimum_size.x = RIGHT
	for zone: StringName in profile.cleared:
		var card := GoodsCard.create(Decor.picture(StringName("trophy_%s" % zone)), "", Biomes.ALL[zone].color, Vector2(42, 50))
		card.whole = true
		card.selected = home.relic == zone
		card.state = "Puesta" if home.relic == zone else "Poner"
		card.dimmed = false
		card.picked.connect(func() -> void:
			home.relic = &"" if home.relic == zone else zone
			home.changed.emit()
			Sfx.play(&"rare", -6.0))
		relics.add_child(card)
	column.add_child(relics)
	return column


func _light_button(id: StringName) -> Button:
	var home := profile.home
	var info := HomeState.THEMES[id]
	var mine := id in home.themes
	var on := home.theme == id
	var button := UiKit.big_button(("%s · puesta" % info.name if on else String(info.name)) if mine else "%s · %d" % [info.name, info.price], func() -> void:
		if not mine:
			if not _pay({ EconomyManager.AMBER: int(info.price) }):
				return
			home.themes.append(id)
		home.theme = id
		home.changed.emit(), not on)
	button.custom_minimum_size.x = (RIGHT - 4.0) * 0.5
	if not mine:
		button.icon = ItemDB.icon(EconomyManager.info(EconomyManager.AMBER).iconKey, true)
	return button
