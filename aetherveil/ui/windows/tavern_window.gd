class_name TavernWindow
extends GameWindow
## Taberna del Nexo: comida con mejoras de 15 minutos, estelas y mascotas.

var _area: HBoxContainer


func build() -> void:
	_area = HBoxContainer.new()
	_area.add_theme_constant_override(&"separation", 12)
	content.add_child(_area)


func refresh() -> void:
	UiKit.clear(_area)
	var menu := VBoxContainer.new()
	menu.add_child(UiKit.label("Cocina (15 min)", UiKit.GOLD))
	for id: StringName in ItemDB.FOODS:
		var food: Dictionary = ItemDB.FOODS[id]
		var active := profile.food == id and profile.food_left > 0.0
		var cost := { EconomyManager.AMBER: int(food.price) }
		var text := UiKit.label("%s\n%s" % [food.name, Stats.describe_all(food.stats, ", ")], Color("#8df0a0") if active else UiKit.TEXT)
		text.custom_minimum_size.x = 118
		menu.add_child(UiKit.row([UiKit.icon(food.icon), text, UiKit.price(cost), UiKit.button("Comer", func() -> void:
			if EconomyManager.spend(cost):
				profile.food = id
				profile.food_left = ItemDB.FOOD_SECONDS
				profile.changed.emit()
				Sfx.play(&"slime", -4.0, Vector2.INF, 1.6)
				ui.eat_effect()
			else:
				ui.notice("No te alcanza el ámbar"))]))
	_area.add_child(menu)
	_area.add_child(_cosmetics("Estelas", ItemDB.TRAILS, "trail"))
	_area.add_child(_cosmetics("Mascotas", ItemDB.PETS, "pet"))


func _cosmetics(heading: String, catalog: Dictionary, field: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_child(UiKit.label(heading, UiKit.GOLD))
	for id: StringName in catalog:
		var info: Dictionary = catalog[id]
		var owned: bool = int(info.price) == 0 or id in profile.cosmetics
		var worn: bool = profile.get(field) == id
		column.add_child(UiKit.label(info.name, info.get("color", UiKit.TEXT)))
		var choose := UiKit.button("Puesto" if worn else "Usar" if owned else "Comprar", func() -> void:
			if not owned:
				if not EconomyManager.spend({ EconomyManager.FRAGMENTS: int(info.price) }):
					ui.notice("Faltan fragmentos: consíguelos con contratos")
					return
				profile.cosmetics.append(id)
				Sfx.play(&"gem_2", -2.0)
			profile.set(field, id)
			profile.changed.emit())
		choose.disabled = worn
		column.add_child(UiKit.row([choose] if owned else [choose, UiKit.price({ EconomyManager.FRAGMENTS: int(info.price) })]))
	return column
