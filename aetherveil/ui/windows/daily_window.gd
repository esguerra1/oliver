class_name DailyWindow
extends GameWindow
## Calendario de regalos: siete casillas y un botón. Las reglas están en DailyRewards.

const CARD := Vector2(61, 104)


func refresh() -> void:
	UiKit.clear(content)
	var ready := DailyRewards.can_claim(profile)
	var today := DailyRewards.next_day(profile)
	var letter := DailyRewards.letter(profile)
	content.add_child(UiKit.label(letter if letter != "" else "Un regalo cada día que entras. Si faltas, sigues por donde ibas.", UiKit.BETTER if letter != "" else UiKit.DIM))
	if letter != "":
		content.add_child(UiKit.label("Además del regalo: %s." % _words(DailyRewards.CARE), UiKit.DIM))
	var line := HBoxContainer.new()
	for day in DailyRewards.DAYS:
		var last := day == DailyRewards.DAYS - 1
		var prize := DailyRewards.reward(profile, day)
		var first: StringName = prize.keys()[0]
		var card := GoodsCard.create(ItemDB.icon(DailyRewards.info(first).iconKey), "Día %d\n%s" % [day + 1, _words(prize)], UiKit.GOLD if last else Color("#8d7bd8"), CARD)
		var taken := day < today or (not ready and today == 0)
		card.dimmed = taken
		card.selected = day == today and ready
		card.state = "Cobrado" if taken else "¡Hoy!" if day == today and ready else "Mañana" if day == today else " "
		line.add_child(card)
	content.add_child(line)
	content.add_child(UiKit.big_button("Recoger el regalo de hoy" if ready else "Vuelve mañana por el siguiente", _claim, ready))


func _words(prize: Dictionary) -> String:
	var sums: Dictionary[String, int] = {}
	for id: StringName in prize:
		sums[_short(id)] = sums.get(_short(id), 0) + int(prize[id])
	var parts: PackedStringArray = []
	for word in sums:
		parts.append("%d %s" % [sums[word], word] if word != "huevo" else "Huevo de mascota")
	return ", ".join(parts)


## Nombre corto: en la casilla no cabe más.
static func _short(id: StringName) -> String:
	if String(id).begins_with("seed_"):
		return "semillas"
	return { &"egg": "huevo", EconomyManager.AMBER: "ámbar", EconomyManager.TEARS: "lágrimas", EconomyManager.FRAGMENTS: "fragmentos", &"potion": "pociones", &"ether": "frascos", &"bomb": "bombas" }.get(id, String(DailyRewards.info(id).name).to_lower())


func _claim() -> void:
	var prize := DailyRewards.claim(profile)
	if prize.is_empty():
		return
	Sfx.play(&"fanfare", -4.0)
	ui.sparkle(get_viewport_rect().size * 0.5, UiKit.GOLD, 40)
	if prize.has("egg"):
		ui.notice("¡Un huevo! Ábrelo en Equipo, pestaña Mascotas", UiKit.GOLD)
	else:
		ui.notice("Recibes: %s" % _words(prize), UiKit.GOLD)
