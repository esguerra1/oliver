class_name PenWindow
extends GameWindow
## Corral: quién pasea por él y los regalos que han juntado.


func refresh() -> void:
	UiKit.clear(content)
	var free := profile.pets.keys().filter(func(id: StringName) -> bool: return id != profile.pet)
	var ready := profile.home.gifts(free.size())
	if free.is_empty():
		content.add_child(UiKit.paragraph("Aquí pasean las mascotas que no llevas contigo. Consigue más huevos en el Bazar de Vespera.", 230))
	else:
		var line := HBoxContainer.new()
		for id: StringName in free:
			var card := GoodsCard.create(ItemDB.icon(PetDB.ALL[id].egg), PetDB.ALL[id].name, PetDB.ALL[id].color, Vector2(74, 62))
			card.state = "Nivel %d" % profile.pet_level(id)
			card.picked.connect(func() -> void: profile.call_pet(id))
			line.add_child(card)
		content.add_child(line)
		content.add_child(UiKit.label("Toca una para llevártela contigo.", UiKit.DIM))
	content.add_child(UiKit.label("Regalos juntados: %d de %d" % [ready, profile.home.gift_cap()], UiKit.GOLD if ready > 0 else UiKit.DIM))
	if not profile.home.next_level(&"pen").is_empty():
		content.add_child(UiKit.button("Mejorar el corral", func() -> void: service_wanted.emit(&"build_pen"), &"hammer"))
	content.add_child(UiKit.big_button("Recoger regalos" if ready > 0 else "Aún no hay nada", _collect.bind(ready), ready > 0))


## Cosas pequeñas: un empujón, nunca un sustituto de las incursiones.
func _collect(amount: int) -> void:
	profile.home.empty_pen()
	var amber := 0
	var found := {}
	for i in amount:
		match randi() % 5:
			0, 1: amber += randi_range(10, 18)
			2: found[&"fiber"] = found.get(&"fiber", 0) + 1
			3: found[&"wood"] = found.get(&"wood", 0) + 1
			4: found[&"treat"] = found.get(&"treat", 0) + (1 if randf() < 0.35 else 0)
	var words: PackedStringArray = []
	if amber > 0:
		EconomyManager.add(EconomyManager.AMBER, amber)
		words.append("%d de ámbar" % amber)
	for id: StringName in found:
		if id == &"treat":
			profile.treats += found[id]
			if found[id] > 0:
				words.append("golosinas: %d" % found[id])
		else:
			profile.add_material(id, found[id])
			words.append("%s: %d" % [EconomyManager.info(id).name, found[id]])
	profile.changed.emit()
	ui.notice("Te han traído " + ", ".join(words) if not words.is_empty() else "Solo han traído una piedra bonita", Color("#8df0a0"))
	Sfx.play(&"gem_2", -2.0)
	ui.sparkle(get_global_mouse_position(), Color("#8df0a0"), 24)
