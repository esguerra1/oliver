class_name ResultsWindow
extends GameWindow
## Resumen al volver de una incursión: rango, marcas y recompensa.

const RANKS: Dictionary[String, Array] = { "S": [Color("#ffe27a"), 15], "A": [Color("#8df0a0"), 9], "B": [Color("#8fd6ff"), 5], "C": [Color("#a99fc4"), 0] }


func build() -> void:
	var win := RunTally.result == "win"
	var rank := RunTally.rank()
	var grade := UiKit.label(rank, RANKS[rank][0], true)
	grade.add_theme_font_size_override(&"font_size", 60)
	grade.custom_minimum_size.x = 56
	grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lines := VBoxContainer.new()
	lines.custom_minimum_size.x = 150
	lines.add_child(UiKit.label("¡%s derrotado!" % ui.arena.run.biome.boss_name.get_slice(",", 0) if win else "El Velo os reclamó", UiKit.GOLD if win else Color("#ff9a8a")))
	for entry: Array in [["Tiempo", RunTally.clock(RunTally.seconds)], ["Enemigos", str(RunTally.kills)], ["Daño causado", str(roundi(RunTally.damage))],
			["Daño recibido", str(roundi(RunTally.hurt))], ["Caídas", str(RunTally.falls)], ["Esquivas perfectas", str(RunTally.dodges)]]:
		lines.add_child(UiKit.row([UiKit.label(entry[0], UiKit.DIM), UiKit.space(), UiKit.label(entry[1])]))
	content.add_child(UiKit.row([grade, lines]))
	if win:
		var record := profile.best_time <= 0.0 or RunTally.seconds < profile.best_time
		if record:
			profile.best_time = RunTally.seconds
		content.add_child(UiKit.label("¡Nuevo récord!" if record else "Mejor tiempo: %s" % RunTally.clock(profile.best_time), Color("#8ff5e4")))
		EconomyManager.add(EconomyManager.TEARS, RANKS[rank][1])
		content.add_child(UiKit.label("Premio por rango: %d lágrimas de éter" % RANKS[rank][1], Color("#7fb4ff")))
	else:
		content.add_child(UiKit.paragraph("Lo que recogiste es tuyo. Prueba a mejorar tu equipo en la Forja o a comer algo en la Taberna.", 210, UiKit.DIM))
	RunTally.result = ""
	content.add_child(UiKit.button("Seguir", func() -> void: close_requested.emit()))
