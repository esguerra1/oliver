class_name PenWindow
extends GameWindow
## Corral: cuidar a las mascotas (caricias y golosinas suben su afinidad) y los regalos que han juntado.

var _picked: StringName = &""


func refresh() -> void:
	UiKit.clear(content)
	if profile.pets.is_empty():
		content.add_child(UiKit.paragraph("Aquí pasean las mascotas que no llevas contigo. Consigue huevos en el Bazar de Vespera.", 230))
		return
	if _picked == &"":
		_picked = profile.pets.keys()[0]
	var line := HBoxContainer.new()
	for id: StringName in profile.pets:
		var card := GoodsCard.create(null, PetDB.ALL[id].name, PetDB.ALL[id].color, Vector2(80, 78))
		var face := Pet.portrait(id, PetDB.form(profile.pet_level(id), profile.hearts(id)))
		face.frame_coords = Vector2i(8, 0)
		face.position = Vector2(34, 32)
		card.add_child(face)
		card.selected = id == _picked
		card.state = "Contigo" if profile.pet == id else "Nivel %d" % profile.pet_level(id)
		card.picked.connect(func() -> void:
			_picked = id
			refresh())
		line.add_child(card)
	content.add_child(line)
	_show_care()
	var free: int = profile.pets.size() - (1 if profile.pet != &"" else 0)
	var ready := profile.home.gifts(free)
	content.add_child(HSeparator.new())
	var bottom := UiKit.row([UiKit.label("Regalos: %d de %d" % [ready, profile.home.gift_cap()], UiKit.GOLD if ready > 0 else UiKit.DIM), UiKit.space(),
			UiKit.big_button("Recoger regalos" if ready > 0 else "Aún no hay nada", _collect.bind(ready), ready > 0)])
	if not profile.home.next_level(&"pen").is_empty():
		bottom.add_child(UiKit.button("Mejorar el corral", func() -> void: service_wanted.emit(&"build_pen"), &"hammer"))
	content.add_child(bottom)


func _show_care() -> void:
	var info: Dictionary = PetDB.ALL[_picked]
	var hearts := profile.hearts(_picked)
	content.add_child(UiKit.row([UiKit.label(info.name, info.color), UiKit.hearts(hearts, PetDB.HEARTS), UiKit.label("Pasiva +%d%%" % roundi(hearts * PetDB.HEART_BONUS * 100.0), UiKit.BETTER if hearts > 0 else UiKit.DIM)]))
	content.add_child(UiKit.paragraph(PetDB.describe(_picked, profile.pet_level(_picked), hearts), 330))
	var done: bool = profile.caressed.get(_picked, 0) == Contracts.today()
	var full := hearts >= PetDB.HEARTS and profile.pet_level(_picked) >= PetDB.MAX_LEVEL
	content.add_child(UiKit.row([
		UiKit.big_button("Mimada por hoy" if done else "Acariciar", func() -> void:
			if profile.caress(_picked):
				_cheer(info.color, 1.5), not done),
		UiKit.big_button("Dar golosina (%d)" % profile.treats, func() -> void:
			if profile.feed_pet(_picked):
				_cheer(info.color, 1.7), not full and profile.treats > 0),
		UiKit.big_button("Dejar aquí" if profile.pet == _picked else "Llevar conmigo", func() -> void:
			profile.call_pet(_picked)
			Sfx.play(&"pet"))]))


func _cheer(color: Color, pitch: float) -> void:
	Sfx.play(&"pet_eat", 0.0, Vector2.INF, pitch)
	ui.sparkle(get_global_mouse_position(), color, 14)
	ui.sparkle(get_global_mouse_position(), Color("#ff6b8f"), 14)


## Cosas pequeñas: un empujón, nunca un sustituto de las incursiones.
func _collect(amount: int) -> void:
	profile.home.empty_pen()
	var haul: Dictionary[StringName, int] = {}
	var treats := 0
	for i in amount:
		match randi() % 5:
			0, 1: haul[EconomyManager.AMBER] = haul.get(EconomyManager.AMBER, 0) + randi_range(10, 18)
			2: haul[&"fiber"] = haul.get(&"fiber", 0) + 1
			3: haul[&"wood"] = haul.get(&"wood", 0) + 1
			4: treats += 1 if randf() < 0.35 else 0
	for id in haul:
		if EconomyManager.MATERIALS.has(id):
			profile.add_material(id, haul[id])
		else:
			EconomyManager.add(id, haul[id])
	profile.treats += treats
	profile.changed.emit()
	var words := Salvage.describe(haul) + (", +%d golosinas" % treats if treats > 0 else "")
	ui.notice("Te han traído %s" % words.trim_prefix(", ") if words != "" else "Solo han traído una piedra bonita", Color("#8df0a0"))
	Sfx.play(&"money")
	ui.sparkle(get_global_mouse_position(), Color("#8df0a0"), 24)
