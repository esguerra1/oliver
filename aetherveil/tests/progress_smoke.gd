extends Node
## Tiendas, runas, cosméticos y mascotas: compras, pasivas, guardado y paso de partidas viejas.
##   godot --headless --fixed-fps 60 --path . res://tests/progress_smoke.tscn -- --no-save

var main: Main
var me: PlayerController
var profile: PlayerProfile
var fails: int = 0


func _ready() -> void:
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	_old_save()
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	main._host(&"hub")
	await wait(0.6)
	me = PlayerController.local(self)
	profile = SaveManager.profile
	await _forge()
	await _tavern()
	await _bazaar()
	await _pets()
	await _save()
	get_tree().quit(1 if fails > 0 else 0)


func _old_save() -> void:
	var old := PlayerProfile.new()
	old.load_dict({ "version": 1, "level": 5, "trail": "gold", "pet": "pet_spore", "cosmetics": ["aether", "gold", "pet_spore"], "food": "stew", "food_left": 100.0,
			"bag": [{ "id": "scythe", "r": 2, "u": 10, "l": 5, "s": ["ember"] }, { "id": "axe", "r": 1, "u": 3, "l": 2 }] })
	check(old.bag[0].upgrade == 5 and old.bag[1].upgrade == 2, "las mejoras viejas (+10, +3) pasan a +5 y +2")
	check(old.look[&"trail"] == &"gold" and old.pet == &"pet_spore" and old.pets == { &"pet_spore": 0 } and old.food == &"stew", "conserva estela, mascota y comida")
	check(&"pet_spore" not in old.cosmetics and old.bag[0].runes[0] == &"ember", "la mascota deja de ser cosmético y las runas siguen")


func open(service: StringName) -> GameWindow:
	main.ui.open_service(service, null)
	await wait(0.2)
	return main.ui._window


func press(start: String) -> bool:
	for node: Button in main.ui._window.find_children("*", "Button", true, false):
		if node.text.begins_with(start) and node.is_visible_in_tree() and not node.disabled:
			node.pressed.emit()
			await wait(0.05)
			return true
	return false


func rich() -> void:
	for id in profile.currencies:
		profile.currencies[id] = 5000


func _forge() -> void:
	rich()
	var window: ForgeWindow = await open(&"forge")
	var arm := profile.gear[&"weapon_1"]
	var before := arm.strength()
	window._pick(arm)
	for i in 5:
		await press("Templar")
	check(arm.upgrade == 5 and not await press("Templar"), "templar llega a +5 y ahí para")
	check(arm.strength() > before * 1.7 and profile.currencies[EconomyManager.TEARS] == 5000 - 20, "con más fuerza y pagando ámbar y lágrimas")
	await press("Runas")
	profile.runes[&"ember"] = 9
	for i in 3:
		window._rune = &"ember"
		window.refresh()
		await press("Fundir")
	check(profile.runes[&"ember2"] == 3 and profile.runes[&"ember"] == 0, "3 runas iguales dan una de nivel II")
	window._rune = &"ember2"
	window.refresh()
	await press("Fundir")
	check(profile.runes[&"ember3"] == 1 and not await press("Fundir"), "y 3 de nivel II, una de nivel III (tope)")
	var item := ItemInstance.create(&"nexus_ash", ItemDB.Rarity.EPIC, 3)
	profile.add_item(item)
	window._pick(item)
	await press("Engarzar")
	check(item.runes[0] == &"ember3" and item.stats()[&"crit"] > 0.10, "se engarza y suma")
	await press("Reciclar")
	for i in 4:
		profile.add_item(ItemInstance.create(&"axe", ItemDB.Rarity.COMMON, 2))
	profile.add_item(ItemInstance.create(&"axe", ItemDB.Rarity.MYTHIC, 2))
	await wait(0.1)
	var amber: int = profile.currencies[EconomyManager.AMBER]
	await press("+ Comunes")
	check(window._scrap.size() == 4, "marca solo las comunes")
	await press("Reciclar 4")
	check(profile.bag.size() == 2 and profile.currencies[EconomyManager.AMBER] > amber, "reciclar da ámbar")
	main.ui.close()


func _tavern() -> void:
	rich()
	await open(&"tavern")
	var health := me.max_health()
	(main.ui._window as TavernWindow)._picked = &"pie"
	main.ui._window.refresh()
	await press("Servir")
	await wait(0.2)
	check(profile.food == &"pie" and me.max_health() > health * 1.1, "la empanada sube la vida")
	profile.consumables[&"potion"] = 0
	main.ui._window.refresh()
	await press("Recargar")
	check(profile.consumables[&"potion"] == 5 and profile.consumables[&"ether"] == 2, "recarga los frascos")
	main.arena.travel(&"grove")
	await until(func() -> bool: return not main.arena.in_hub(), "a la incursión")
	main.arena.run.spawning = false
	await wait(0.5)
	check(profile.food == &"pie", "la comida dura la incursión")


func _bazaar() -> void:
	var today := Cosmetics.daily(400)
	check(today == Cosmetics.daily(400) and today.size() == 4 and today != Cosmetics.daily(401) and Cosmetics.daily_eggs(400).size() == 2, "4 cosméticos y 2 huevos fijos cada día")
	var seen := {}
	for day in 60:
		for id in Cosmetics.daily(day) + Cosmetics.daily_eggs(day):
			seen[id] = true
	check(seen.size() == Cosmetics.ALL.size() - 1 + PetDB.EGGS.size(), "en 60 días sale todo")
	main.arena.travel(&"hub")
	await until(func() -> bool: return main.arena.in_hub(), "de vuelta")
	await wait(0.3)
	check(profile.food == &"", "y al volver se acaba la comida")
	rich()
	var window: BazaarWindow = await open(&"bazaar")
	var id: StringName = window._picked.id
	check(id not in profile.cosmetics and profile.currencies[EconomyManager.FRAGMENTS] == 5000, "mirar no compra")
	await press("Comprar")
	await wait(0.2)
	var kind: StringName = Cosmetics.ALL[id].kind
	check(id in profile.cosmetics and me.look[kind] == id, "comprar lo pone en el personaje (%s)" % id)
	for each: StringName in [&"cape_veil", &"aura_rune", &"skin_gilded"]:
		profile.own_cosmetic(each)
	await wait(0.2)
	check(is_instance_valid(me.visual._cape) and is_instance_valid(me.visual._aura), "capa y aura a la vista")
	var egg := Cosmetics.daily_eggs(Contracts.today())[0]
	window._picked = { "type": "egg", "id": egg }
	window.refresh()
	await press("Comprar")
	check(profile.eggs.get(egg, 0) == 1 and not await press("Comprar"), "un huevo de cada")
	main.ui.close()


func _pets() -> void:
	profile.eggs.clear()
	profile.eggs[&"pet_spore"] = 1
	await open(&"inventory")
	await press("Mascotas")
	await press("Abrir")
	await wait(0.2)
	check(profile.pet == &"pet_spore" and is_instance_valid(me._pet), "el huevo se abre y la mascota sale")
	profile.treats = 20
	main.ui._window.refresh()
	for i in 20:
		await press("Dar golosina")
	check(profile.pet_level(&"pet_spore") == 5 and profile.treats == 0, "nivel 5 con 20 golosinas (%s, quedan %d)" % [profile.pets, profile.treats])
	await wait(0.2)
	check(me._pet.level == 5 and me._pet._sprite.scale.x > 1.3, "y crece")
	main.ui.close()
	var gap := 0.0
	for i in 40:
		me.server_teleport(me.global_position + Vector2(2, 0))
		await get_tree().physics_frame
		gap = maxf(gap, me._pet.global_position.distance_to(me.global_position))
	await wait(1.5)
	check(gap < 160.0 and me._pet.global_position.distance_to(me.global_position) < 40.0, "sigue al jugador (máx. %.0f px)" % gap)
	var amber: int = profile.currencies[EconomyManager.AMBER]
	LootDrop.spawn(self, me.global_position + Vector2(200, 0), { "kind": &"amber", "amount": 7 })
	await until(func() -> bool: return profile.currencies[EconomyManager.AMBER] == amber + 7, "el Honguito recoge de lejos", 6.0)
	for id in PetDB.EGGS:
		profile.pets[id] = 0
	var crit: float = profile.total_stats()[&"crit"]
	profile.call_pet(&"pet_ember")
	check(is_equal_approx(profile.total_stats()[&"crit"], crit + 0.05), "Brasita: +5% de crítico")
	profile.call_pet(&"pet_drop")
	await wait(0.2)
	me._bubble_left = 1.0
	me.health = me.max_health() * 0.5
	await wait(2.2)
	check(me.health >= me.max_health() * 0.545 and me._bubble_left > 15.0, "Gotita: burbuja del 5%% (%.0f de %.0f)" % [me.health, me.max_health()])
	profile.call_pet(&"pet_shade")
	await wait(0.3)
	me._pet.warn(0.3)
	var calm := main.ui.hud._alarm
	me._pet.warn(1.0)
	check(calm == 0.0 and main.ui.hud._alarm > 0.0, "Sombra Alada avisa solo de lo fuerte")


func _save() -> void:
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(copy.pets == profile.pets and copy.pet == profile.pet and copy.look == profile.look and copy.treats == profile.treats, "mascotas y apariencia se guardan")
	check(copy.gear[&"weapon_1"].upgrade == 5 and copy.runes == profile.runes and copy.cosmetics == profile.cosmetics, "mejoras, runas y armario también")


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(condition: Callable, what: String, limit: float = 8.0) -> void:
	var left := limit
	while not condition.call():
		left -= get_process_delta_time()
		if left < 0.0:
			check(false, what)
			return
		await get_tree().process_frame
	check(true, what)


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
