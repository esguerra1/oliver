class_name TrainingWindow
extends GameWindow
## Jardín de Pruebas de Tork: qué muñeco poner y el marcador de daño.


func refresh() -> void:
	UiKit.clear(content)
	content.add_child(UiKit.paragraph("«Pega sin miedo. La paja no se queja.» El DPS sale bajo el clima, arriba a la derecha.", 300))
	var kinds := HBoxContainer.new()
	for i in TrainingDummy.KINDS.size():
		var kind := TrainingDummy.KINDS[i]
		var card := GoodsCard.create(ItemDB.icon(kind.icon), kind.name, kind.color, Vector2(96, 64))
		card.state = kind.text
		card.selected = TrainingDummy.current == i
		card.picked.connect(func() -> void:
			if not multiplayer.is_server():
				ui.notice("Los muñecos los cambia el líder")
				return
			get_tree().call_group(&"dummies", &"change", i)
			refresh())
		kinds.add_child(card)
	content.add_child(kinds)
	content.add_child(UiKit.row([UiKit.label("Mejor DPS de hoy: %d" % roundi(DamageNumbers.best_dps), UiKit.GOLD), UiKit.space(), UiKit.button("Poner a cero", func() -> void:
		DamageNumbers.reset_dps()
		refresh()
		ui.notice("Marcador a cero"))]))
