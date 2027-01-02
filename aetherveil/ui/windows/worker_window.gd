class_name WorkerWindow
extends GameWindow
## Ayudante de la isla: contratarlo, ver cuánto le falta y recoger lo que trae.

var _who: StringName = &"mycelid"
var _clock: Label
var _tick: float = 0.0


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	if is_instance_valid(_clock):
		if Workers.left(profile.home) == 0:
			refresh()
		else:
			_clock.text = FarmWindow.clock(Workers.left(profile.home))


func refresh() -> void:
	UiKit.clear(content)
	_clock = null
	if Workers.left(profile.home) >= 0:
		_show_contract()
		return
	var people := HBoxContainer.new()
	for id in Workers.WHO:
		var info := Workers.WHO[id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override(&"panel", UiKit.box("button_hover" if id == _who else "box", 4, 6))
		var words := VBoxContainer.new()
		words.add_child(UiKit.label("%s · %s" % [info.name, info.race], UiKit.GOLD if id == _who else UiKit.TEXT))
		words.add_child(UiKit.paragraph(info.text, 116))
		var pick := UiKit.button("Elegido" if id == _who else "Elegir", func() -> void:
			_who = id
			refresh())
		pick.disabled = id == _who
		words.add_child(pick)
		card.add_child(UiKit.row([UiKit.face(Appearance.default_for(id)), words]))
		people.add_child(card)
	content.add_child(people)
	_show_diaries()
	content.add_child(UiKit.label("Contrato de Exploración", UiKit.GOLD))
	for i in Workers.JOBS.size():
		var job := Workers.JOBS[i]
		var cost := { EconomyManager.AMBER: int(job.amber) }
		var title := UiKit.label("%s · %d h" % [job.name, int(job.time) / 3600])
		title.custom_minimum_size.x = 92
		content.add_child(UiKit.row([title, _haul(Workers.pay(_who, i)), UiKit.space(), UiKit.price(cost), UiKit.big_button("Enviar", func() -> void:
			if _pay(cost) and Workers.hire(profile.home, _who, i):
				ui.notice("%s sale de viaje. Vuelve en %d h" % [Workers.WHO[_who].name, int(job.time) / 3600], UiKit.BETTER)
				close_requested.emit())]))


## Los diarios de caza: el que se escribe al pelear y los llenos, que pagan el viaje.
func _show_diaries() -> void:
	var home := profile.home
	content.add_child(UiKit.label("Diario de caza", UiKit.GOLD))
	if home.diaries.is_empty():
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(150, 10)
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.max_value = Diary.FULL
		bar.value = home.diary.ink
		content.add_child(UiKit.row([bar, UiKit.paragraph("Se escribe solo al vencer enemigos y jefes. Lleno, paga un viaje más largo y mejor.", 190)]))
		return
	var rank: int = home.diaries.max()
	var happy := Happiness.of(home, profile)
	var title := UiKit.label("%s · %d h" % [Diary.NAMES[rank], int(Diary.HOURS[rank])])
	title.custom_minimum_size.x = 92
	content.add_child(UiKit.row([title, _haul(Diary.pay(_who, rank, happy)), UiKit.space(), UiKit.primary_button("Dárselo (%d)" % home.diaries.size(), func() -> void:
		if Workers.send_diary(home, _who, happy):
			ui.notice("%s se lleva el diario. Vuelve en %d h" % [Workers.WHO[_who].name, int(Diary.HOURS[rank])], UiKit.BETTER)
			close_requested.emit())]))
	if happy > 0:
		content.add_child(UiKit.label("La felicidad de tu isla ya suma un %d%%" % roundi(Happiness.YIELD * happy), UiKit.BETTER))


func _show_contract() -> void:
	var entry := profile.home.worker
	var info := Workers.WHO[entry.who]
	var left := Workers.left(profile.home)
	content.add_child(UiKit.row([UiKit.face(Appearance.default_for(entry.who)), UiKit.label("%s está de %s" % [info.name, String(Workers.JOBS[entry.job].name).to_lower() if entry.diary < 0 else "viaje con tu diario"] if left > 0 else "¡%s ha vuelto!" % info.name, UiKit.GOLD)]))
	content.add_child(UiKit.row([UiKit.label("Trae:" if left == 0 else "Traerá:", UiKit.DIM), _haul(Workers.haul(entry))]))
	if left > 0:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(230, 10)
		bar.show_percentage = false
		bar.max_value = Workers.time(entry)
		bar.value = bar.max_value - left
		content.add_child(bar)
		_clock = UiKit.label(FarmWindow.clock(left), UiKit.TEXT)
		content.add_child(UiKit.row([UiKit.label("Vuelve en", UiKit.DIM), _clock]))
		return
	content.add_child(UiKit.big_button("Recoger", func() -> void:
		var haul := Workers.collect(profile.home)
		profile.receive(haul)
		Sfx.play(&"money")
		ui.sparkle(get_global_mouse_position(), UiKit.GOLD, 26)
		ui.notice("Te trae %s" % Salvage.describe(haul), UiKit.BETTER)))


func _haul(haul: Dictionary) -> HBoxContainer:
	var line := HBoxContainer.new()
	for id: StringName in haul:
		line.add_child(UiKit.icon(EconomyManager.info(id).iconKey))
		line.add_child(UiKit.label("x%d" % haul[id], EconomyManager.info(id).color))
	return line
