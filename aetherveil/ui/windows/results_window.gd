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
		for id in RunTally.prizes:
			_won(id)
		if RunTally.egg != &"":
			content.add_child(UiKit.row([UiKit.icon(PetDB.ALL[RunTally.egg].egg), UiKit.label("Huevo de Eco: llévalo al nido de tu isla", PetDB.ALL[RunTally.egg].color)]))
		if RunTally.ripe > 0:
			content.add_child(UiKit.row([UiKit.icon(&"crop_wheat"), UiKit.label("En tu huerta ha madurado la cosecha", UiKit.BETTER)]))
		if RunTally.weekly:
			content.add_child(UiKit.row([UiKit.label("¡Jefe de la semana!", UiKit.GOLD), UiKit.space(), UiKit.price(WeeklyBoss.PRIZE, false)]))
		var record := profile.best_time <= 0.0 or RunTally.seconds < profile.best_time
		if record:
			profile.best_time = RunTally.seconds
		content.add_child(UiKit.label("¡Nuevo récord!" if record else "Mejor tiempo: %s" % RunTally.clock(profile.best_time), Color("#8ff5e4")))
		EconomyManager.add(EconomyManager.TEARS, RANKS[rank][1])
		content.add_child(UiKit.label("Premio por rango: %d lágrimas de éter" % RANKS[rank][1], Color("#7fb4ff")))
	else:
		if EnemyData.DB.has(RunTally.foe):
			content.add_child(UiKit.row([UiKit.picture(Album.portrait(RunTally.foe)), UiKit.paragraph("%s: %s" % [EnemyData.DB[RunTally.foe].title, Album.NOTES[RunTally.foe]], WIDE - 56.0, UiKit.TEXT)]))
		content.add_child(UiKit.paragraph("Dejaste %d de ámbar donde caíste. Vuelve a por él: si caes antes, se pierde." % profile.remnant.amount if not profile.remnant.is_empty() and RunTally.spilled > 0 else "Conservas todo lo que ganaste.", WIDE, UiKit.GOLD if RunTally.spilled > 0 else UiKit.DIM))
	_ahead(1)
	RunTally.result = ""
	RunTally.rift = false
	RunTally.weekly = false
	RunTally.prizes = []
	RunTally.egg = &""
	RunTally.ripe = 0
	if win or not multiplayer.is_server():
		content.add_child(UiKit.primary_button("Seguir", func() -> void: close_requested.emit()))
		return
	var choice := ui.arena.choice
	var again := UiKit.primary_button("Intentarlo otra vez", func() -> void:
		ui.arena.request_travel.rpc_id(1, choice.map, choice.difficulty, choice.mods)
		close_requested.emit())
	again.size_flags_horizontal = SIZE_EXPAND_FILL
	content.add_child(UiKit.row([UiKit.big_button("Ahora no", func() -> void: close_requested.emit()), again]))


## Apariencia ganada por el sello: se ofrece, no se pone sola.
func _won(id: StringName) -> void:
	var info := Cosmetics.ALL[id]
	var icon := UiKit.icon(Cosmetics.icon(id))
	icon.modulate = info.color
	var wear := UiKit.button("Ponérmelo", func() -> void:
		profile.wear(id)
		Sfx.play(&"chain", -4.0))
	wear.pressed.connect(func() -> void: wear.disabled = true)
	content.add_child(UiKit.row([icon, UiKit.paragraph("Sello nuevo: %s" % info.name, WIDE - 96.0, ItemDB.RARITY_COLORS[info.rarity]), UiKit.space(), wear]))


## Con qué seguir, ahora o mañana.
func _ahead(most: int) -> void:
	var lines := Ahead.list(profile, most)
	if lines.is_empty():
		return
	if RunTally.result != "lose":
		content.add_child(UiKit.label("Te espera", UiKit.GOLD))
	for line in lines:
		content.add_child(UiKit.row([UiKit.icon(line.icon), UiKit.paragraph(line.text, WIDE - 30.0, UiKit.TEXT)]))


## Grieta cerrada: su marca aparte y un premio que no da ninguna otra incursión.
func _rift_reward() -> void:
	var level := ui.arena.choice.difficulty as int
	var prize := Rifts.REWARD[level]
	for id: StringName in prize:
		EconomyManager.add(id, prize[id])
	content.add_child(UiKit.row([UiKit.icon(&"rift"), UiKit.label("Grieta cerrada" + (": ¡nueva marca!" if RunTally.record else ". Marca: %s" % RunTally.clock(profile.rift_best.get(level, 0.0))), Color("#ff9ad0")), UiKit.space(), UiKit.price(prize, false)]))
