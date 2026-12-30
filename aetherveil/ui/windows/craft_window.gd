class_name CraftWindow
extends GameWindow
## Taller de la isla: alambique para las cosechas y puerta a la mini-forja con descuento.

var _list: VBoxContainer


func build() -> void:
	content.add_child(UiKit.row([UiKit.label("Alambique", UiKit.GOLD), UiKit.space(), UiKit.button("Mini-forja (-%d%%)" % roundi(HomeState.FORGE_OFF * 100.0), func() -> void: service_wanted.emit(&"forge"), &"hammer")]))
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 380
	content.add_child(_list)


func refresh() -> void:
	UiKit.clear(_list)
	_list.add_child(purse([&"wheat", &"salt", &"glow", &"ore", &"fiber"]))
	for recipe in HomeState.RECIPES:
		var words := UiKit.label(recipe.name, UiKit.TEXT)
		words.custom_minimum_size.x = 92
		var hint := UiKit.label(recipe.text, UiKit.DIM)
		hint.clip_text = true
		hint.custom_minimum_size.x = 148
		var make := UiKit.button("Hacer", _make.bind(recipe))
		make.disabled = not EconomyManager.can_afford(recipe.cost) or (recipe.kind == "food" and profile.food == recipe.id)
		_list.add_child(UiKit.row([UiKit.icon(recipe.icon), words, hint, UiKit.space(), UiKit.price(recipe.cost), make]))


func _make(recipe: Dictionary) -> void:
	if not EconomyManager.spend(recipe.cost):
		return
	match recipe.kind:
		"consumable": profile.consumables[recipe.id] = profile.consumables.get(recipe.id, 0) + 1
		"food":
			profile.food = recipe.id
			profile.track(&"eat")
			ui.eat_effect()
		"treat": profile.treats += 1
		"rune":
			var rune: StringName = ItemDB.base_runes().pick_random()
			profile.add_rune(rune)
			ui.notice("Obtienes: %s" % ItemDB.RUNES[rune].display_name, ItemDB.RUNES[rune].color)
	profile.changed.emit()
	Sfx.play(&"splash", -4.0)
	ui.sparkle(get_global_mouse_position(), Color("#8ff5e4"), 20)
