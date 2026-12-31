class_name CraftWindow
extends GameWindow
## Mesa de la cabaña (cocina, pescado y alquimia) y Taller de la isla, que añade runas y la mini-forja con descuento.

enum Page { FOOD, FISH, ALCHEMY, RUNES }

const NAMES: Array[String] = ["Cocina", "Pescado", "Alquimia", "Runas"]

static var _page: int = Page.FOOD

var _tabs: HBoxContainer
var _list: VBoxContainer


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(410, 150)
	content.add_child(_list)
	_page = Page.ALCHEMY if _workshop() else Page.FOOD


## ¿Es el Taller, o la mesa de casa?
func _workshop() -> bool:
	return service == &"home_craft"


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_list)
	_tabs.add_child(UiKit.tabs(NAMES.slice(0, 4 if _workshop() else 3) as Array[String], _page, func(i: int) -> void:
		_page = i
		refresh()))
	if _workshop():
		_tabs.add_child(UiKit.space())
		_tabs.add_child(UiKit.button("Mini-forja (-%d%%)" % roundi(profile.home.forge_off() * 100.0), func() -> void: service_wanted.emit(&"forge"), &"hammer"))
	var recipes := _recipes()
	var needed: Array = []
	for recipe: Dictionary in recipes:
		for id: StringName in recipe.cost:
			if id not in needed and EconomyManager.MATERIALS.has(id):
				needed.append(id)
	_list.add_child(purse(needed))
	for recipe: Dictionary in recipes:
		var words := UiKit.label(recipe.name, UiKit.TEXT)
		words.custom_minimum_size.x = 92
		var hint := UiKit.label(recipe.text, UiKit.DIM)
		hint.clip_text = true
		hint.size_flags_horizontal = SIZE_EXPAND_FILL
		var eaten: bool = recipe.kind == "food" and profile.food == recipe.id
		var make := UiKit.button("Comido" if eaten else "Hacer", _make.bind(recipe))
		make.custom_minimum_size = Vector2(38, 20)
		make.disabled = eaten or not EconomyManager.can_afford(recipe.cost)
		var line := UiKit.row([UiKit.icon(recipe.icon), words, hint, UiKit.price(recipe.cost), make])
		hint.size_flags_horizontal = SIZE_EXPAND_FILL
		_list.add_child(line)
	if _page in [Page.FOOD, Page.FISH]:
		_list.add_child(UiKit.label("La comida dura toda la próxima incursión. Solo cuenta el último plato.", UiKit.DIM))
	if _workshop() and not profile.home.next_level(&"craft").is_empty():
		_list.add_child(UiKit.button("Mejorar el taller", func() -> void: service_wanted.emit(&"build_craft")))


func _recipes() -> Array:
	if _page == Page.FISH:
		var out: Array = []
		for id in ItemDB.FOODS:
			if ItemDB.FOODS[id].has("cost") and not HomeState.cooks(id):
				out.append({ "id": id, "kind": "food", "name": ItemDB.FOODS[id].name, "icon": ItemDB.FOODS[id].icon, "cost": ItemDB.FOODS[id].cost, "text": Stats.describe_all(ItemDB.FOODS[id].stats, ", ") })
		return out
	var kinds: Array = [["food", "treat"], [], ["consumable"], ["rune", "rune2"]][_page]
	return HomeState.RECIPES.filter(func(recipe: Dictionary) -> bool: return recipe.kind in kinds and int(recipe.get("level", 1)) <= maxi(1, profile.home.levels[&"craft"])) \
			.map(func(recipe: Dictionary) -> Dictionary:
				return recipe if recipe.kind != "food" else recipe.merged({ "text": Stats.describe_all(ItemDB.FOODS[recipe.id].stats, ", ") }, true))


func _make(recipe: Dictionary) -> void:
	if not EconomyManager.spend(recipe.cost):
		return
	match recipe.kind:
		"consumable": profile.add_consumable(recipe.id)
		"food":
			profile.food = recipe.id
			profile.track(&"eat")
			ui.eat_effect()
		"treat": profile.treats += 1
		"rune", "rune2":
			var rune: StringName = ItemDB.base_runes().pick_random()
			if recipe.kind == "rune2":
				rune = ItemDB.next_rune(rune)
			profile.add_rune(rune)
			ui.notice("Obtienes: %s" % ItemDB.RUNES[rune].display_name, ItemDB.RUNES[rune].color)
	profile.changed.emit()
	Sfx.play(&"splash", -4.0)
	ui.sparkle(get_global_mouse_position(), Color("#8ff5e4"), 20)
