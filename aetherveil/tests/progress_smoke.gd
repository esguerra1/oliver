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
	for id in Guides.ALL:
		profile.seen_guides[id] = true
	await _forge()
	await _bag()
	await _tavern()
	await _bazaar()
	await _pets()
	await _island()
	await _story()
	_lore()
	await _return()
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
		profile.currencies[id] = 20000


func _forge() -> void:
	rich()
	var window: ForgeWindow = await open(&"forge")
	var arm := profile.gear[&"weapon_1"]
	var before := arm.strength()
	window._pick(arm)
	for i in 5:
		await press("Templar")
	check(arm.upgrade == 5 and not await press("Templar"), "templar llega a +5 y ahí para")
	check(arm.strength() > before * 1.7 and profile.currencies[EconomyManager.TEARS] == 20000 and profile.currencies[EconomyManager.AMBER] < 20000, "con más fuerza y pagando solo ámbar")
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
	var bag := profile.bag.size()
	check(Salvage.commons(profile).size() == 4, "cuenta solo las comunes")
	profile.sort_bag(false)
	Salvage.recycle(profile, Salvage.commons(profile))
	check(profile.bag.size() == bag - 4 and profile.currencies[EconomyManager.AMBER] > amber, "reciclar da ámbar")
	main.ui.close()


## Mochila: soltar con pregunta, volver a cogerlo, ampliarla y sacar runas pagando.
func _bag() -> void:
	rich()
	for entry: Variant in profile.bag.duplicate():
		profile.remove_item(entry)
	var plain := ItemInstance.create(&"axe", ItemDB.Rarity.COMMON, 2)
	var fine := ItemInstance.create(&"nexus_ash", ItemDB.Rarity.EPIC, 3)
	fine.runes[0] = &"ember2"
	profile.add_item(plain)
	profile.add_item(fine)
	InventoryWindow.page = InventoryWindow.Page.WEAPONS
	await open(&"inventory")
	var window := main.ui._window as InventoryWindow
	window._select(plain)
	await press("Soltar")
	check(plain not in profile.bag and window._shown == null, "lo común se suelta con un toque")
	window._select(fine)
	await press("Soltar")
	check(fine in profile.bag and await press("No") and fine in profile.bag, "lo Épico pregunta antes, y «No» lo deja")
	window._select(fine)
	await press("Soltar")
	profile.changed.emit()
	await wait(0.1)
	check(await press("Sí, soltar") and fine not in profile.bag, "la pregunta aguanta aunque entre algo en la bolsa, y «Sí» lo suelta")
	await wait(1.6)
	check(fine not in profile.bag and LootDrop.stuck(me) != null, "se queda en el suelo, sin volver solo")
	main.ui.close()
	Input.action_press(&"interact")
	await wait(0.1)
	Input.action_release(&"interact")
	await wait(1.2)
	check(profile.bag.any(func(item: ItemInstance) -> bool: return item == fine or item == plain), "y se recoge pidiéndolo")
	profile.remove_item(fine)
	profile.add_item(fine)
	profile.runes[&"ember2"] = 0
	await open(&"inventory")
	window = main.ui._window as InventoryWindow
	window._select(fine)
	var fee: int = EconomyManager.RUNE_REMOVAL[2]
	profile.currencies[EconomyManager.AMBER] = fee - 1
	await press("Quitar runa")
	check(fine.runes[0] == &"ember2" and profile.currencies[EconomyManager.AMBER] == fee - 1, "sin ámbar no se quita la runa ni se cobra")
	profile.currencies[EconomyManager.AMBER] = fee + 1
	await press("Quitar runa")
	check(fine.runes[0] == &"" and profile.runes[&"ember2"] == 1 and fine in profile.bag and profile.currencies[EconomyManager.AMBER] == 1, "con ámbar, la runa vuelve y la pieza sigue")
	profile.runes[&"echo"] = 1
	check(RuneWork.fit(profile, fine, 0, &"echo") and not RuneWork.fit(profile, fine, 0, &"ember2") and fine.runes[0] == &"echo", "engarzar es gratis; cambiar cuesta lo mismo que quitar")
	await open(&"shop")
	check(not await _widened(), "ampliar sin ámbar no se puede")
	var prices := ShopWindow.flasks().map(func(id: StringName) -> int: return ItemDB.CONSUMABLES[id].buyPrice)
	var sorted := prices.duplicate()
	sorted.sort()
	var shelf: Array = (main.ui._window as ShopWindow)._stock().map(func(entry: Dictionary) -> int: return entry.cost[EconomyManager.AMBER])
	var climbing := shelf.duplicate()
	climbing.sort()
	check(prices == sorted and shelf == climbing, "la tienda va de lo más barato a lo más caro")
	var potions: int = profile.consumables.get(&"potion", 0)
	await press("Comprar")
	check(profile.consumables.get(&"potion", 0) == potions and EconomyManager.missing({ EconomyManager.AMBER: prices[0] }) == "Faltan %d: se gana peleando" % (prices[0] - 1), "sin ámbar no compra y dice cuánto falta")
	EconomyManager.add(EconomyManager.AMBER, prices[0] - 1)
	main.ui._window.refresh()
	await press("Comprar")
	check(profile.consumables[&"potion"] == potions + 1 and profile.currencies[EconomyManager.AMBER] == 0, "con lo justo, compra la poción elegida")
	rich()
	check(await _widened() and await _widened() and profile.bag_size() == PlayerProfile.BAG_SIZES[-1] and profile.bag_cost().is_empty(), "la mochila crece dos veces")
	while not profile.bag_full():
		profile.bag.append(ItemInstance.create(&"axe", ItemDB.Rarity.RARE, 2))
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(copy.bag.size() == PlayerProfile.BAG_SIZES[-1] and copy.bag_size() == copy.bag.size(), "y se guarda con todo dentro")
	var worked := ItemInstance.create(&"axe", ItemDB.Rarity.RARE, 2)
	var before := worked.sell_price()
	worked.upgrade = 3
	check(worked.sell_price() > before + 80, "reciclar devuelve parte de lo templado")
	for rarity in ItemDB.RARITY_NAMES.size():
		for level: int in [1, 12, 29]:
			for upgrade: int in [0, ItemDB.MAX_UPGRADE]:
				var old := ItemInstance.create(&"axe", rarity, level)
				old.upgrade = upgrade
				var risen := ItemInstance.from_dict(old.to_dict())
				risen.item_level += 1
				# 0.8: la mayor rebaja, la del taller de la isla.
				if risen.sell_price() - old.sell_price() >= old.catch_up_cost(level + 1) * 0.8:
					check(false, "subir de nivel y reciclar da dinero (%d, nivel %d, +%d)" % [rarity, level, upgrade])
	check(worked.catch_up_cost(2) == 0 and worked.catch_up_cost(7) > worked.catch_up_cost(5), "poner al día: gratis si ya lo está, más cuanto más atrás")
	for entry: Variant in profile.bag.duplicate():
		profile.remove_item(entry)
	profile.bag_more = 0
	main.ui.close()


func _widened() -> bool:
	var size := profile.bag_size()
	await press("Ampliar")
	await wait(0.1)
	return profile.bag_size() > size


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
	check(seen.size() == Cosmetics.ALL.values().filter(func(one: Dictionary) -> bool: return one.price > 0).size() + PetDB.EGGS.size(), "en 60 días sale todo lo que se vende")
	main.arena.travel(&"hub")
	await until(func() -> bool: return main.arena.in_hub(), "de vuelta")
	await wait(0.3)
	check(profile.food == &"", "y al volver se acaba la comida")
	rich()
	for node: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if node.service == &"bazaar":
			main.ui.open_service(&"bazaar", node)
			check(main.ui._window is ShopWindow, "hablar con Vespera abre primero lo útil")
	var fresh := PlayerProfile.new()
	check(RunCoach.needed(fresh) and Ahead.list(fresh, 3).size() == 3, "quien empieza tiene guía y siempre algo por delante")
	fresh.cleared[&"grove"] = 1
	check(not RunCoach.needed(fresh), "con una mazmorra vencida, la guía se calla")
	var window: BazaarWindow = await open(&"bazaar")
	var id: StringName = window._picked.id
	check(id not in profile.cosmetics and profile.currencies[EconomyManager.FRAGMENTS] == 20000, "mirar no compra")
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
	InventoryWindow.page = InventoryWindow.Page.PETS
	await open(&"inventory")
	await press("Abrir")
	await wait(0.2)
	check(profile.pet == &"pet_spore" and is_instance_valid(me._pet), "el huevo se abre y la mascota sale")
	profile.treats = 20
	main.ui._window.refresh()
	for i in 20:
		await press("Dar golosina")
	check(profile.pet_level(&"pet_spore") == 5 and profile.treats == 0, "nivel 5 con 20 golosinas (%s, quedan %d)" % [profile.pets, profile.treats])
	await wait(0.2)
	check(me._pet.level == 5 and me._pet._form == 2, "y evoluciona a su forma plena")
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


func _island() -> void:
	var home := profile.home
	main.arena.sail(1)
	await until(func() -> bool: return main.arena.map.map_id == &"island" and main.arena.home.is_mine(), "zarpar a la isla propia")
	await wait(0.4)
	rich()
	for id in EconomyManager.MATERIALS:
		profile.materials[id] = 0
	await open(&"build_cabin")
	await press("Construir")
	check(home.levels[&"cabin"] == 0, "sin materiales no se construye")
	profile.materials[&"wood"] = 200; profile.materials[&"ore"] = 200; profile.materials[&"fiber"] = 200
	await open(&"build_cabin")
	check(await press("Construir") and home.levels[&"cabin"] == 1 and profile.materials[&"wood"] == 192, "la cabaña cuesta sus materiales")
	await wait(1.0)
	for service: StringName in [&"build_farm", &"build_craft", &"build_pen"]:
		await open(service)
		await press("Construir")
	check(home.levels.values().all(func(level: int) -> bool: return level == 1), "las cuatro parcelas en pie")
	await wait(1.0)
	await open(&"home_farm")
	check(await press("Todos") and home.beds.filter(func(bed: Dictionary) -> bool: return not bed.is_empty()).size() == 4, "planta los 4 bancales")
	check(home.harvest(0).is_empty(), "lo verde no se cosecha")
	home.beds[0].planted -= 301
	check(home.harvest(0) == { "crop": &"wheat", "amount": 3, "golden": false }, "pasados 5 minutos da 3 de trigo")
	home.beds[1].planted += 999999
	check(home.left(1) == 300, "un reloj adelantado no bloquea el bancal")
	var piece := ItemInstance.create(&"nexus_prism", ItemDB.Rarity.RARE, 3)
	profile.add_item(piece)
	var window := await open(&"home_chest") as ChestWindow
	(window._bag.get_child(profile.bag.find(piece)) as ItemSlot).clicked.emit(1)
	check(home.chest == [piece] and piece not in profile.bag, "el cofre guarda la pieza")
	var price: int = piece.upgrade_cost()
	var forge := await open(&"forge") as ForgeWindow
	check(forge._priced({ EconomyManager.AMBER: price })[EconomyManager.AMBER] == ceili(price * 0.9), "la mini-forja descuenta un 10%")
	home.pen_since -= 7200 * 40
	check(home.gifts(3) == HomeState.GIFT_CAP and home.gifts(0) == 0, "los regalos del corral tienen tope")
	main.ui.close()
	# La casa por dentro.
	var ground: HomeGround = main.arena.props.find_children("*", "HomeGround", true, false)[0]
	ground._walk(me, true)
	await wait(0.6)
	check(me.global_position.distance_to(HomeGround.ROOM_AT) < 120.0 and WeatherManager.indoors, "la puerta lleva al interior")
	ground._walk(me, false)
	await wait(0.6)
	check(me.global_position.distance_to(HomeState.PLOTS[&"cabin"].at) < 60.0 and not WeatherManager.indoors, "y se vuelve a salir")
	main.arena.travel(&"hub")
	await until(func() -> bool: return main.arena.in_hub() and main.arena.home.owner_peer == 0, "de vuelta a la plaza")


## Nada entra en el juego sin su sitio en la historia, y la historia crece sin perder a nadie por el camino.
func _lore() -> void:
	var mute: Array[String] = []
	for id in EnemyData.DB:
		if Lore.before(id) == "":
			mute.append(id)
	for id in ItemDB.ITEMS:
		if Lore.item(id) == "":
			mute.append(id)
	for id in Biomes.ALL:
		if not Lore.PLACES.has(id) or not Memories.ALL.has(id) or not Lore.GUARDIANS.has(Biomes.ALL[id].boss) or Scenes.ALL.values().all(func(info: Dictionary) -> bool: return info.get("cleared", &"") != id):
			mute.append(id)
	check(mute.is_empty(), "todo enemigo, pieza y lugar tiene su historia %s" % ", ".join(mute))
	var long: Array[String] = []
	for id in Scenes.ALL:
		for line: Array in Scenes.ALL[id].lines:
			if String(line[1]).length() > (160 if line.size() > 2 else 120) or not Speakers.ALL.has(line[0]):
				long.append(line[1])
	check(long.is_empty() and Story.STEPS.all(func(step: Dictionary) -> bool: return Speakers.ALL.has(step.who) and (not step.has("scene") or Scenes.ALL.has(step.scene))), "las frases caben y todos los que hablan existen %s" % str(long))
	var old := PlayerProfile.new()
	old.load_dict({ "version": 2, "chapter": 7, "cleared": { "grove": 1, "cinder": 1 } })
	check(Story.current(old).id == &"cinder" and Scenes.waiting(old) == &"prologue" and old.scenes.has(&"after_grove"), "una partida de antes sigue por su capítulo y solo ve el prólogo")
	old.load_dict({ "version": 2, "chapter": 15 })
	check(Story.current(old).id == &"pages", "quien había terminado tiene capítulos nuevos")
	old.load_dict({ "version": 2, "chapter": 2, "story_last": "roof", "scenes": {} })
	check(Story.current(old).id == &"cinder", "manda el id del capítulo, no su número")
	var keep := Memories.waiting(profile, &"grove")
	var coins: int = profile.currencies[EconomyManager.FRAGMENTS]
	check(keep.size() == Memories.PER_RUN and not Memories.keep(profile, &"grove", keep[0]).is_empty() and Memories.keep(profile, &"grove", keep[0]).is_empty(), "un recuerdo se cobra una vez")
	check(profile.currencies[EconomyManager.FRAGMENTS] == coins + 2 and Memories.waiting(profile, &"grove")[0].id == keep[1].id, "y la próxima vez sale el siguiente")
	RunTally.beaten = true
	check(HubTalk.next(profile, &"forge").after == &"lost", "los vecinos comentan que perdiste")
	RunTally.beaten = false
	main.ui.play_scene(&"prologue")
	check(main.ui.busy() and main.ui.story.playing(), "la conversación para el juego")
	main.ui.story.finish()
	check(not main.ui.busy() and profile.scenes.has(&"prologue"), "y al acabar lo devuelve")
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(copy.memories == profile.memories and copy.scenes == profile.scenes and copy.said == profile.said, "recuerdos y escenas se guardan")


func _story() -> void:
	profile.chapter = 0
	profile.chapter_count = 0
	profile.track(&"kill", 9)
	check(not Story.is_done(profile), "un encargo a medias no se cobra")
	profile.track(&"kill")
	var amber: int = profile.currencies[EconomyManager.AMBER]
	Story.claim(profile)
	check(profile.chapter == 1 and profile.currencies[EconomyManager.AMBER] == amber + 80, "cobrar da el premio y pasa de capítulo")
	profile.rift_best.clear()
	check(profile.record_rift(1, 300.0) and not profile.record_rift(1, 320.0) and profile.record_rift(1, 280.0) and profile.rift_best[1] == 280.0, "solo cuenta la mejor marca de Grieta")


## Razones para volver: álbum, jefe de la semana y carta.
func _return() -> void:
	profile.defeated.clear()
	var steps: Array = []
	profile.album_step.connect(func(enemy: StringName, _prize: Dictionary) -> void: steps.append(enemy))
	for i in 12:
		Album.note(profile, &"sporeling")
	Album.note(profile, &"vulcanor")
	check(steps == [&"sporeling", &"vulcanor"] and Album.stars(profile, &"sporeling") == 1, "el álbum paga cada paso una sola vez")
	check(EnemyData.DB.keys().all(func(id: StringName) -> bool: return Album.NOTES.has(id) and Album.portrait(id).get_image().get_used_rect().has_area()), "todos los enemigos tienen consejo y retrato")
	check(EnemyData.DB.keys().all(func(id: StringName) -> bool: return load("res://assets/enemies/shatter/%s.png" % id) is Image), "todos los enemigos se pueden romper al morir")
	profile.cleared = { &"grove": 1 }
	profile.defeated[&"moss_colossus"] = 1
	profile.weekly = WeeklyBoss.blank()
	var place := WeeklyBoss.biome(profile)
	var tears: int = profile.currencies[EconomyManager.TEARS]
	check(Biomes.unlocked(place, profile) and not WeeklyBoss.win(profile, &"sunken") and WeeklyBoss.win(profile, place) and not WeeklyBoss.win(profile, place), "el jefe de la semana paga una vez, y solo el que toca")
	check(profile.currencies[EconomyManager.TEARS] == tears + WeeklyBoss.PRIZE[EconomyManager.TEARS], "y paga lo que dice")
	var again := PlayerProfile.new()
	again.load_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(again.defeated == profile.defeated and again.found == profile.found and not again.found.is_empty() and not WeeklyBoss.waiting(again), "álbum y semana se guardan")
	again.load_dict({ "cleared": { "cinder": 1 }, "weekly": { "week": "x", "biome": "nada" }, "defeated": { "nadie": 9, "sporeling": -4 } })
	check(again.defeated.get(&"vulcanor", 0) == 1 and not again.defeated.has(&"nadie") and again.defeated.get(&"sporeling", 0) >= 0, "una partida antigua llega con sus jefes apuntados, y una rota se corrige")
	profile.daily = { "day": 0, "last": Contracts.today() - 1 }
	var usual := DailyRewards.letter(profile)
	profile.daily.last = Contracts.today() - 6
	var potions: int = profile.consumables[&"potion"]
	check(usual == "" and DailyRewards.letter(profile) != "" and DailyRewards.claim(profile).has(&"potion") and profile.consumables[&"potion"] > potions and DailyRewards.letter(profile) == "", "quien vuelve tras unos días encuentra carta y un detalle")
	await open(&"album")
	check(await press("Piezas"), "el álbum se abre y cambia de página")


func _save() -> void:
	Seals.grant(profile) # como al abrir la partida
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(copy.pets == profile.pets and copy.pet == profile.pet and copy.look == profile.look and copy.treats == profile.treats, "mascotas y apariencia se guardan")
	check(copy.gear[&"weapon_1"].upgrade == 5 and copy.runes == profile.runes and copy.cosmetics == profile.cosmetics, "mejoras, runas y armario también")
	check(copy.home.levels == profile.home.levels and copy.home.beds == profile.home.beds and copy.home.chest.size() == 1 and copy.materials == profile.materials, "la isla entera se guarda")
	check(copy.chapter == profile.chapter and copy.rift_best == profile.rift_best, "historia y marcas también")
	copy.load_dict({ "version": 2, "home": { "levels": { "cabin": 99, "x": 3 }, "beds": [{ "crop": "oro" }, 7], "chest": ["malo"] }, "materials": { "wood": -5, "raro": 4 }, "chapter": 900, "rift_best": "no" })
	check(copy.home.levels[&"cabin"] == 3 and copy.home.beds[0].is_empty() and copy.home.chest.is_empty() and copy.materials[&"wood"] == 0 and not copy.materials.has(&"raro") and copy.chapter <= Story.STEPS.size() and copy.rift_best.is_empty(), "una partida estropeada no rompe nada")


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
