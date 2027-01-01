class_name ResultsWindow
extends GameWindow
## Resumen al volver de una incursión: rango, marcas y recompensa.

const WIDE: float = 230.0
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
	lines.add_child(UiKit.label("¡%s derrotado!" % ui.arena.run.biome.boss_name.get_slice(",", 0) if win else "Esta vez te ganaron", UiKit.GOLD if win else Color("#ff9a8a")))
	var marks: Array[Array] = [["Tiempo", RunTally.clock(RunTally.seconds)], ["Enemigos", str(RunTally.kills)], ["Ámbar ganado", "+%d" % RunTally.amber]]
	# Al perder no hace falta hurgar: se cuenta lo que se hizo bien y cómo seguir.
	if win:
		marks.append_array([["Daño hecho y recibido", "%d / %d" % [roundi(RunTally.damage), roundi(RunTally.hurt)]], ["Caídas", str(RunTally.falls)], ["Esquivas perfectas", str(RunTally.dodges)]])
	for entry in marks:
		lines.add_child(UiKit.row([UiKit.label(entry[0], UiKit.DIM), UiKit.space(), UiKit.label(entry[1])]))
	content.add_child(UiKit.row([grade, lines]))
	if win:
		if RunTally.rift:
			_rift_reward()
		var record := profile.best_time <= 0.0 or RunTally.seconds < profile.best_time
		if record:
			profile.best_time = RunTally.seconds
		content.add_child(UiKit.label("¡Nuevo récord!" if record else "Mejor tiempo: %s" % RunTally.clock(profile.best_time), Color("#8ff5e4")))
		EconomyManager.add(EconomyManager.TEARS, RANKS[rank][1])
		content.add_child(UiKit.label("Premio por rango: %d lágrimas de éter" % RANKS[rank][1], Color("#7fb4ff")))
	else:
		content.add_child(UiKit.paragraph("No pierdes nada: nivel, ámbar y objetos siguen contigo. Ponte lo nuevo en la mochila y lleva pociones.", WIDE, UiKit.DIM))
	RunTally.result = ""
	RunTally.rift = false
	_ahead(1 if win else 2)
	content.add_child(UiKit.primary_button("Seguir", func() -> void: close_requested.emit()))


## Con qué seguir, ahora o mañana.
func _ahead(most: int) -> void:
	var lines := Ahead.list(profile, most)
	if lines.is_empty():
		return
	content.add_child(UiKit.label("Te espera", UiKit.GOLD))
	for line in lines:
		content.add_child(UiKit.row([UiKit.icon(line.icon), UiKit.paragraph(line.text, WIDE - 30.0, UiKit.TEXT)]))


## Grieta cerrada: su marca aparte y un premio que no da ninguna otra incursión.
func _rift_reward() -> void:
	var level := ui.arena.choice.difficulty as int
	var prize := Rifts.REWARD[level]
	for id: StringName in prize:
		EconomyManager.add(id, prize[id])
	content.add_child(UiKit.row([UiKit.icon(&"rift"), UiKit.label("Grieta cerrada" + (": ¡nueva marca!" if RunTally.record else ". Marca: %s" % RunTally.clock(profile.rift_best.get(level, 0.0))), Color("#ff9ad0")), UiKit.space(), UiKit.price(prize)]))
