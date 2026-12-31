extends Node
## v6: catálogo maestro, partidas antiguas, avisos, minimapa, menú y botones.
##   godot --path . res://tests/v6_smoke.tscn -- --no-save --touch

const SCHEMA: Array[String] = ["id", "name", "type", "rarity", "maxStack", "stats", "iconKey", "sellPrice", "craftRecipe"]
var main: Node
var fails: int = 0


func _ready() -> void:
	_catalog()
	_sources()
	_old_save()
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	var p := SaveManager.profile
	p.player_name = "Ana"
	p.tutorial_done = true
	p.daily = { "day": 1, "last": Contracts.today() }
	await _first_visit()
	main._host(&"hub")
	await wait(2.0)
	await _hud()
	await _toasts()
	await _press()
	print("salida ", fails)
	get_tree().quit(1 if fails > 0 else 0)


func _catalog() -> void:
	var broken: Array[String] = []
	for key in ItemCatalog.ALL:
		var entry := ItemCatalog.ALL[key]
		for field in SCHEMA:
			if not entry.has(field):
				broken.append("%s sin %s" % [key, field])
		for size in ["", "small/"]:
			if not ResourceLoader.exists("res://assets/icons/%s%s.png" % [size, entry.iconKey]):
				broken.append("%s sin icono %s%s" % [key, size, entry.iconKey])
		if int(entry.rarity) not in range(5) or int(entry.maxStack) < 1 or int(entry.sellPrice) < 0 or String(entry.name) == "":
			broken.append("%s con valores raros" % key)
		for part: StringName in entry.craftRecipe:
			if not EconomyManager.INFO.has(part) and not EconomyManager.MATERIALS.has(part):
				broken.append("%s pide %s, que no existe" % [key, part])
		for stat: StringName in entry.stats:
			if not Stats.INFO.has(stat) and stat not in [&"echo_hit", &"gravity"]: # reglas de runa, no cifras
				broken.append("%s da %s, que no existe" % [key, stat])
	check(broken.is_empty(), "las %d entradas del catálogo tienen el esquema completo %s" % [ItemCatalog.ALL.size(), broken])
	# Fabricar y vender nunca da dinero gratis: lo que se vende no se elabora.
	check(ItemCatalog.ALL.values().all(func(e: Dictionary) -> bool: return e.type in [ItemCatalog.WEAPON, ItemCatalog.ARMOR] or e.sellPrice == 0 or e.craftRecipe.is_empty()), "nada se elabora para revenderlo")


## Quien entra por primera vez: ninguna ventana del menú se sale de la pantalla y «Listo» se puede tocar.
func _first_visit() -> void:
	var menu: MainMenu = main.find_children("*", "MainMenu", true, false)[0]
	for id: StringName in [&"account", &"creator", &"social", &"trouble"]:
		menu.open_window(id)
		await wait(0.4)
		var view := get_viewport().get_visible_rect()
		check(view.encloses(menu._window.get_global_rect()), "la ventana %s cabe en la pantalla %s" % [id, menu._window.get_global_rect()])
		if id == &"creator":
			var done: Button = menu._window.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Listo")[0]
			check(view.grow(-8.0).encloses(done.get_global_rect()), "«Listo» queda entero dentro")
			var rows: TouchScroll = (menu._window as CreatorWindow)._rows.get_parent()
			# Deslizar de verdad solo se puede con pantalla táctil; aquí, que ningún botón se quede el toque para él.
			var touch := InputEventMouseButton.new()
			touch.button_index = MOUSE_BUTTON_LEFT
			touch.pressed = true
			rows._input(touch)
			check(rows.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.mouse_filter == Control.MOUSE_FILTER_PASS), "se puede deslizar empezando sobre un botón")
	menu._close(&"trouble")
	await wait(0.1)


func _sources() -> void:
	check(ItemDB.ITEMS.size() == ItemCatalog.of([ItemCatalog.WEAPON, ItemCatalog.ARMOR]).size() and ItemDB.RUNES.size() == ItemCatalog.of([ItemCatalog.RUNE]).size(), "equipo y runas salen del catálogo")
	seed(11)
	var known := true
	for i in 400:
		for drop in LootManager.roll_drops(i % 4, 20, 12, 1, 0.5, 1.0, &"quartz"):
			if drop.kind == &"item":
				var id: StringName = drop.item.base_id
				known = known and (ItemCatalog.has_item(ItemCatalog.ARMOR, id) or ItemCatalog.has_item(ItemCatalog.WEAPON, id))
			elif drop.kind == &"rune":
				known = known and ItemCatalog.has_item(ItemCatalog.RUNE, drop.rune)
			elif drop.kind not in [&"amber", &"treat"]:
				known = known and ItemCatalog.has_item(ItemCatalog.CONSUMABLE, drop.kind)
	check(known, "todo el botín existe en el catálogo")
	check(HomeState.RECIPES.all(func(r: Dictionary) -> bool: return not r.craftRecipe.is_empty() and r.has("short") and r.has("iconKey")), "la cocina y el alambique leen sus recetas")
	check(FishDB.SELL[&"fish_gold"] == 40 and EconomyManager.MATERIALS[&"cactus"].sellPrice == 40, "los precios de venta no han cambiado")
	check(ItemCatalog.stack(ItemCatalog.CONSUMABLE, 98, 5) == 99 and ItemCatalog.stack(ItemCatalog.CONSUMABLE, 250, 5) == 250, "el tope no quita lo que ya se tenía")


func _old_save() -> void:
	var old := PlayerProfile.new()
	# Una partida de las primeras: pocos campos, uno estropeado y más de lo que hoy cabe.
	old.load_dict({ "name": "Vieja", "level": 9, "currencies": { "ambar_savia": 777 }, "runes": { "echo": 140, "noexiste": 4 }, "consumables": { "potion": 3 }, "materials": { "wood": 12, "ember": "x" },
		"bag": [{ "id": "chest_bark", "rarity": 2, "level": 8, "runes": ["ember"] }, { "id": "raro" }] })
	check(old.level == 9 and old.currencies[&"ambar_savia"] == 777, "una partida antigua conserva nivel y ámbar")
	check(old.runes.get(&"echo", 0) == 140 and not old.runes.has(&"noexiste") and old.materials.get(&"wood", 0) == 12, "y sus runas y materiales, sin lo que no existe")
	check(old.bag.size() == 1 and old.bag[0].base_id == &"chest_bark", "y su bolsa")
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	# La primera carga rellena lo que falta; a partir de ahí, todo se queda igual.
	var again := PlayerProfile.new()
	again.load_dict(JSON.parse_string(JSON.stringify(copy.to_dict())))
	var before := copy.to_dict()
	var after := again.to_dict()
	var lost := before.keys().filter(func(key: String) -> bool: return JSON.stringify(before[key]) != JSON.stringify(after[key]))
	check(lost.is_empty(), "guardar y volver a cargar no cambia nada %s" % [lost.map(func(key: String) -> Array: return [key, before[key], after[key]])])


func _hud() -> void:
	var ui: GameUi = main.ui
	check(ui.minimap._terrain != null and ui.minimap._goal != Vector2.INF, "el minimapa tiene terreno y destino")
	check(ui.top.button_at(ui.minimap.position + Minimap.EXTENT * 0.5) == &"guide_path", "tocar el minimapa guía al objetivo")
	ui.open_service(&"menu", null)
	await wait(0.5)
	var names: Array = ui._window.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	check(["Isla", "Tienda", "Bazar", "Amigos", "Regalo", "Ajustes"].all(func(n: String) -> bool: return n in names), "el menú reúne lo de todos los días")
	ui.close()
	await wait(0.4)
	check(ui._layer.get_child_count() == 0, "la ventana se va del todo tras el fundido")


func _toasts() -> void:
	var ui: GameUi = main.ui
	ui._toasts.wipe()
	for i in 4:
		EconomyManager.add(EconomyManager.AMBER, 30)
	await wait(1.1)
	check(ui._toasts._cards.size() == 1 and ui._toasts._cards[0].text == "+120 Ámbar", "las monedas se juntan en un solo aviso")
	await wait(2.3)
	check(ui._toasts._cards.is_empty(), "el aviso se va solo a los dos segundos")
	var home := SaveManager.profile.home
	home.levels[&"farm"] = 1
	home.beds[0] = { "crop": &"wheat", "planted": 0, "watered": 0, "fertilized": false }
	await wait(3.3)
	check(ui._toasts._cards.any(func(c: Dictionary) -> bool: return c.text == "Cultivo listo en tu Isla"), "avisa cuando madura un cultivo")


func _press() -> void:
	var button := UiKit.button("Prueba", func() -> void: pass)
	add_child(button)
	button.button_down.emit()
	check(is_equal_approx(button.scale.x, UiKit.SQUEEZE), "los botones se encogen al tocarlos")
	await wait(0.3)
	check(button.scale.is_equal_approx(Vector2.ONE), "y vuelven a su sitio")
	button.queue_free()
	# Cada letra que usa el juego existe en la fuente.
	var missing := ""
	for letter in "ABCDEFGHIJKLMNÑOPQRSTUVWXYZÁÉÍÓÚÜabcdefghijklmnñopqrstuvwxyzáéíóúü0123456789 .,;:·…¡!¿?()[]«»+-×%/#&'\"_<>=°—–*|@~":
		if not CrispText.BODY.has_char(letter.unicode_at(0)):
			missing += letter
	check(missing == "", "la letra tiene todos los signos «%s»" % missing)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
