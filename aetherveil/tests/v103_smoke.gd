extends Node
## v10.3: la ciudad nueva, la huerta por escalones, los diarios de caza, la cabaña por dentro, el establo y las mascotas que evolucionan.
##   godot --path . res://tests/v103_smoke.tscn -- --no-save --touch

var main: Node
var fails: int = 0


func _ready() -> void:
	_garden()
	_diary()
	_house()
	_style()
	_pets()
	_nest()
	_saves()
	StoryScene.auto = false
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.3)
	await _city()
	await _island()
	print("salida ", fails)
	get_tree().quit(1 if fails > 0 else 0)


func check(good: bool, what: String) -> void:
	print("  OK  " if good else "  FALLA  ", what)
	fails += 0 if good else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _home(level: int = 3) -> HomeState:
	var home := HomeState.new()
	for id in home.levels:
		home.levels[id] = mini(level, HomeState.PLOTS[id].levels.size())
	return home


func _garden() -> void:
	var home := _home(1)
	home.plant(0, &"wheat")
	home.plant(1, &"ember")
	check(home.run_done() == 1 and home.left(0) == 0 and home.left(1) > 0, "ganar una incursión madura lo de diario y nada más")
	var before := home.left(1)
	check(home.friend_waters("ana") and absi(home.left(1) - roundi(before * (1.0 - HomeState.FRIEND_WATER))) <= 2, "el riego de un amigo adelanta un 15%% (de %d a %d)" % [before, home.left(1)])
	check(not home.friend_waters("ana") and home.friend_waters("beto"), "una vez al día cada amigo")
	var thanks := range(8).map(func(_i: int) -> int: return home.thanked()).filter(func(gift: int) -> bool: return gift > 0).size()
	check(thanks == HomeState.THANKS_A_DAY, "y lo que se agradece tiene tope diario")
	var seed := &""
	var tries := 0
	while seed == &"" and tries < 30:
		tries += 1
		home.beds[2] = { "crop": &"salt", "planted": 0, "watered": 0, "fertilized": false }
		seed = home.harvest(2, &"rain").get("seed", &"")
	check(seed == &"seed_stormbloom" and tries <= HomeState.MUTATION_SURE, "con lluvia muta en Flor de Tormenta, como tarde a la décima (%d)" % tries)
	home.beds[2] = { "crop": &"wheat", "planted": 0, "watered": 0, "fertilized": true }
	check(not home.harvest(2, &"rain").has("seed"), "lo de diario no muta")
	var profile := PlayerProfile.new()
	check(HomeState.seed_cost(&"moonroot", profile).is_empty(), "lo raro no se compra")
	for i in 9:
		profile.add_consumable(&"moon")
	check(profile.consumables[&"moon"] == 3, "los elixires raros tienen tope")
	for tier in [1, 2, 3]:
		var times := HomeState.CROPS.values().filter(func(crop: Dictionary) -> bool: return crop.tier == tier).map(func(crop: Dictionary) -> int: return crop.time)
		check(times.min() >= [300, 2700, 21600][tier - 1] and times.max() <= [900, 7200, 43200][tier - 1], "escalón %d: tiempos en su sitio %s" % [tier, times])


func _diary() -> void:
	var home := _home(1)
	var strokes := 0
	while home.diaries.is_empty():
		strokes += 1
		Diary.write(home, &"kill", Biomes.power(&"mire", 1))
	check(strokes == int(Diary.FULL) and home.diary.ink == 0.0, "un diario se llena peleando")
	var rank := home.diaries[0]
	check(rank > Diary.grade(Biomes.power(&"grove", 0)), "y cuanto más dura la zona, mejor (%s)" % Diary.NAMES[rank])
	for i in 900:
		Diary.write(home, &"boss", 300)
	check(home.diaries.size() == Diary.MOST, "no se guardan más de %d" % Diary.MOST)
	check(Workers.send_diary(home, &"galid", 100) and Workers.left(home) >= 8 * 3600 and Workers.left(home) <= 22 * 3600, "el ayudante se lo lleva entre 8 y 22 h")
	check(not Workers.hire(home, &"mycelid", 0), "y no se le puede mandar dos veces")
	home.worker.started = 0
	var poor := Diary.pay(&"galid", 4, 0)
	var haul := Workers.collect(home)
	check(haul[&"ore"] > poor[&"ore"] and haul[&"ore"] <= ceili(poor[&"ore"] * (1.0 + Happiness.YIELD)) and home.worker.is_empty(), "una isla feliz trae más, con tope")


## Estilos, tintes y sitio de las cosas: que todo exista, que quepa y que una partida trucada no cuele nada.
func _style() -> void:
	for level in [1, 2, 3]:
		for house in HomeStyle.HOUSES:
			var kind := HomeStyle.house_kind({ "house": String(house) }, level)
			check(WorldProp.KINDS.has(kind) and ResourceLoader.exists(WorldProp.FOLDER % kind) and ResourceLoader.exists(HomePaint.MASK % kind), "casa %s" % kind)
		for room in HomeStyle.WALLS:
			check(ResourceLoader.exists("res://assets/world/house_%d_%s.png" % [level, room]), "pared %s %d" % [room, level])
		for ground in HomeStyle.FLOORS:
			check(ResourceLoader.exists("res://assets/world/house_floor_%d_%s.png" % [level, ground]), "suelo %s %d" % [ground, level])
	for level in [1, 2]:
		for barn in HomeStyle.BARNS:
			check(WorldProp.KINDS.has(HomeStyle.barn_kind({ "barn": String(barn) }, level)) and ResourceLoader.exists(WorldProp.FOLDER % HomeStyle.barn_kind({ "barn": String(barn) }, level)), "establo %s" % barn)
	for look in HomeStyle.FENCES:
		check(look == &"plain" or ["fence", "post", "side"].all(func(part: String) -> bool: return ResourceLoader.exists(FenceRun.FOLDER % [part, "_" + look])), "valla %s" % look)
	for choice: StringName in HomeStyle.CHOICES:
		for id: StringName in HomeStyle.CHOICES[choice]:
			check(HomeStyle.cost(choice, id).keys().all(func(coin: StringName) -> bool: return not EconomyManager.info(coin).is_empty()), "%s %s se paga con cosas que existen" % [choice, id])
	var home := _home()
	home.style = HomeStyle.read({ "house": "jade", "roof": "violet", "walls": "nada", "x": "y" })
	check(home.style == { "house": "jade", "roof": "violet" }, "solo se guarda lo que existe")
	var cheat := HomeState.new()
	cheat.load_dict(JSON.parse_string(JSON.stringify(home.to_dict())))
	check(cheat.style.is_empty(), "no se viste lo que no se ha comprado")
	home.learn_style(&"house_jade")
	home.learn_style(&"dye_violet")
	home.move(&"y", "dais", Vector2(40, 60))
	cheat.load_dict(JSON.parse_string(JSON.stringify(home.to_dict())))
	check(cheat.style == home.style and cheat.layout[&"y"] == { "dais": [40, 60, 0] }, "el estilo y el sitio de las cosas se guardan")
	check(HomeLayout.read({ "a": [INF, 0], "b": "x", "c": [1e9, -1e9, 99] }) == { "c": [900, -700, 3] }, "un sitio trucado no cuela")
	check(HomePaint.prop(&"cabin_jade_1", HomeStyle.dyes(home.style, &"house")) != load(WorldProp.FOLDER % &"cabin_jade_1"), "el tinte pinta el tejado")
	# Cada casa, con todos los trofeos y todos los muebles que caben: nada se pisa, se sale ni tapa el paso.
	for id in Decor.ALL:
		for i in Decor.most(id):
			home.owned_decor.append(id)
	var fill: Array[StringName] = [&"rug_leaf", &"wall_horns", &"arcon", &"wall_map", &"armchair", &"globe", &"game_table", &"wall_banner", &"vase", &"sofa", &"floor_lamp", &"wall_clock", &"bonsai", &"pet_bed", &"cauldron"]
	for level in [1, 2, 3]:
		home.levels[&"cabin"] = level
		home.room.fill("")
		for id in fill:
			home.place_decor(home.decor_slot(id, true), String(id), true)
		var pieces := HomeLayout.room(level, home.style, HomeLayout.TROPHY_ORDER, home.room, {})
		for piece in pieces:
			check(HomeLayout.problem(pieces, piece, piece.at, level) == "", "casa %d: %s en su sitio (%s)" % [level, piece.kind, HomeLayout.problem(pieces, piece, piece.at, level)])
		check(pieces.size() >= HomeLayout.FURNITURE[level - 1].size() + 4, "casa %d: caben adornos" % level)
		check(HomeLayout.problem(pieces, pieces[0], HomeLayout.ROOMS[level - 1], level) != "", "nada fuera de la casa")


func _house() -> void:
	var home := _home()
	var size := home.chest_size()
	for id: StringName in [&"arcon", &"rug_moon", &"palm"]:
		home.owned_decor.append(id)
	home.place_decor(1, "arcon", true)
	check(home.room[1] == "", "un arcón no se cuelga en la pared")
	home.place_decor(2, "arcon", true)
	check(home.chest_size() == size + 10, "un arcón suma huecos al cofre")
	home.place_decor(0, "rug_moon")
	check(home.decor[0] == "", "la alfombra es de dentro")
	check(range(3).all(func(i: int) -> bool: return Decor.ROOM_SPOTS[i].size() <= Decor.OPEN[i + 1]) and Decor.OPEN[3] <= Decor.ROOM.size(), "cada casa tiene sitio para lo suyo")
	check(Decor.ALL.keys().all(func(id: StringName) -> bool: return ResourceLoader.exists(WorldProp.FOLDER % id)), "todos los adornos tienen dibujo")
	check(home.bed_potion() and not home.bed_potion(), "la cama de una buena casa da una poción al día")


func _pets() -> void:
	var bad: Array = []
	for id in PetDB.ALL:
		for form in PetDB.FORMS.size():
			var art := load(Pet.sheet(id, form)) as Texture2D
			if art == null or art.get_size() != Vector2(12, 6) * PetDB.CELL:
				bad.append([id, form])
		if not ResourceLoader.exists("res://assets/icons/%s.png" % PetDB.ALL[id].egg):
			bad.append(PetDB.ALL[id].egg)
	check(bad.is_empty(), "%d mascotas con sus tres formas y su huevo %s" % [PetDB.ALL.size(), bad])
	check(Biomes.ALL.keys().all(func(zone: StringName) -> bool: return Biomes.ALL[zone].get("soon", false) or PetDB.ALL.has(PetDB.echo_of(zone))), "cada jefe tiene su Eco")
	var profile := PlayerProfile.new()
	profile.born(&"pet_moth")
	profile.materials[&"moonroot"] = 40
	var seen := [0]
	while profile.feed_crop(&"pet_moth", &"moonroot"):
		if profile.pet_form(&"pet_moth") not in seen:
			seen.append(profile.pet_form(&"pet_moth"))
	check(seen == [0, 1, 2] and profile.materials[&"moonroot"] > 0, "comiendo cosecha pasa por sus tres formas, y deja de comer al acabar")
	profile.born(&"pet_ember")
	profile.pet = &"pet_ember"
	for i in 40:
		profile.pet_triumph()
	check(profile.hearts(&"pet_ember") == PetDB.HEARTS, "vencer jefes con ella la une más a ti")


func _nest() -> void:
	var profile := PlayerProfile.new()
	profile.home.build(&"pen")
	profile.add_egg(&"echo_grove")
	check(not profile.hatch(&"echo_grove") and profile.eggs[&"echo_grove"] == 1, "un Huevo de Eco no se abre en la mano")
	check(profile.warm_egg(&"echo_grove") and not profile.warm_egg(&"echo_grove") and profile.eggs[&"echo_grove"] == 0, "va al nido, de uno en uno")
	var left := profile.home.nest_left()
	profile.home.run_done()
	check(left - profile.home.nest_left() >= PetDB.NEST_RUN - 1 and profile.home.open_nest() == &"", "ganar lo adelanta, y aún no nace")
	profile.home.nest.since = 0
	check(profile.born(profile.home.open_nest()) and profile.pets.has(&"echo_grove") and profile.home.nest.is_empty(), "y a su hora nace el Eco")
	var most := 0
	var streak := 0
	var droughts := {}
	for i in 2000:
		streak += 1
		if DropTables.echo_due(droughts):
			most = maxi(most, streak)
			streak = 0
	check(most <= PetDB.ECHO_AFTER and most > 5, "el huevo es raro, pero nunca tarda más de %d jefes (%d)" % [PetDB.ECHO_AFTER, most])


func _saves() -> void:
	var old := PlayerProfile.new()
	old.load_dict({ "version": 2, "race": "galid", "level": 9, "pets": { "pet_beast": 20 }, "bonds": { "pet_beast": 20 }, "home": { "levels": { "cabin": 2, "pen": 1, "farm": 1 }, "beds": [{ "crop": "wheat", "planted": 5, "watered": 0, "fertilized": true }], "decor": ["palm"], "owned_decor": ["palm"] } })
	check(old.home.levels[&"cabin"] == 2 and old.home.left(0) == 0 and old.home.decor[0] == "palm" and old.home.access == &"all" and old.home.theme == &"clock", "una isla de antes se abre tal cual")
	check(old.pet_form(&"pet_beast") == 2, "y su mascota criada ya sale en su forma plena")
	var home := old.home
	home.owned_decor.append(&"arcon")
	home.place_decor(2, "arcon", true)
	home.themes.append(&"dusk")
	home.theme = &"dusk"
	home.access = &"none"
	home.diaries.append(3)
	home.favor(&"pet_beast")
	home.incubate(&"echo_court")
	home.fill_trough()
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	var was := old.to_dict()
	var now := copy.to_dict()
	var lost := was.keys().filter(func(key: String) -> bool: return key != "appearances" and JSON.stringify(was[key]) != JSON.stringify(now[key]))
	check(lost.is_empty(), "todo lo nuevo se guarda y vuelve igual %s" % [lost.map(func(key: String) -> Array: return [was[key], now[key]])])
	var wrong := HomeState.read_view({ "relic": "nadie", "theme": "x", "nest": "pet_moth", "happy": 900, "room": ["palm", "rug_moon"], "pets": [["pet_moth", 99, 7], ["x", 1, 1], 4], "trough": "sí" })
	check(wrong.relic == "" and wrong.theme == "clock" and wrong.nest == "" and wrong.happy == 100 and wrong.room[0] == "" and wrong.pets == [["pet_moth", PetDB.MAX_LEVEL, 2]] and not wrong.trough, "lo que manda otro se valida")


func _city() -> void:
	var profile := SaveManager.profile
	profile.wake = Awakening.Stage.ALL
	for id in Guides.ALL:
		profile.seen_guides[id] = true
	main._host(&"hub")
	await wait(1.6)
	main.ui.close()
	var props: Node = main.arena.props
	var nav := NavGrid.of(main.arena)
	var far: Array = []
	for node in props.get_children():
		if node is Npc:
			var way := nav.find_path(Vector2(0, 92), node.position)
			if way.is_empty() or way[-1].distance_to(node.position) > 46.0:
				far.append(node.name)
	check(far.is_empty(), "se llega andando a cada vecino %s" % [far])
	var folk := props.get_node(^"Townsfolk")
	var people := folk.get_children()
	check(people.size() >= 6, "hay gente por la calle (%d)" % people.size())
	var at: Array = people.map(func(one: Node2D) -> Vector2: return one.position)
	var flames: Array = main.arena.find_children("*", "LiveArt", true, false)
	var frames: Array = flames.map(func(art: LiveArt) -> int: return art.frame)
	check(flames.size() >= 8, "fuegos, fuente y Velo con vida (%d)" % flames.size())
	await wait(2.5)
	check(range(people.size()).any(func(i: int) -> bool: return people[i].position.distance_to(at[i]) > 10.0), "que pasea")
	# Tres minutos de paseo de golpe: nadie se queda plantado ni se hace un corro en un cruce.
	var still: Array[float] = []
	still.resize(people.size())
	still.fill(0.0)
	var longest := 0.0
	var crowd := 0
	for step in 1800:
		at = people.map(func(one: Node2D) -> Vector2: return one.position)
		folk._process(0.1)
		for i in people.size():
			still[i] = still[i] + 0.1 if people[i].position == at[i] else 0.0
			longest = maxf(longest, still[i])
			if still[i] > 0.0:
				crowd = maxi(crowd, range(people.size()).filter(func(j: int) -> bool: return still[j] > 0.0 and people[j].position.distance_to(people[i].position) < Townsfolk.CHAT).size())
	check(longest < 15.0 and crowd <= 2, "nadie se queda pegado (parada más larga %.0f s, corro de %d)" % [longest, crowd])
	check(range(flames.size()).any(func(i: int) -> bool: return flames[i].frame != frames[i]), "y las llamas se mueven")


func _press(text: String) -> bool:
	for button: Button in main.ui._window.find_children("*", "Button", true, false):
		if button.text.begins_with(text) and not button.disabled and button.is_visible_in_tree():
			button.pressed.emit()
			await wait(0.1)
			return true
	return false


func _open(service: StringName) -> void:
	main.ui.open_service(service, null)
	main.ui._drop_guide()
	await wait(0.2)


func _island() -> void:
	var profile := SaveManager.profile
	var home := profile.home
	for id in home.levels:
		home.levels[id] = HomeState.PLOTS[id].levels.size()
	for zone: StringName in [&"grove", &"mire"]:
		profile.cleared[zone] = 1
	profile.currencies[EconomyManager.AMBER] = 50000
	for id in HomeState.CROPS:
		profile.materials[id] = 30
	for id: StringName in [&"pet_moth", &"pet_beast", &"echo_mire"]:
		profile.born(id)
	profile.add_egg(&"echo_grove")
	main.arena.sail(1)
	await wait(2.4)
	main.ui.close()
	check(main.arena.home.is_mine() and not main.arena.find_children("*", "HomePet", true, false).is_empty(), "en la isla pasean las mascotas")
	check(main.ui.top.button_at(main.ui.top.position + Vector2(28, 28)) == &"character", "tocar tu retrato abre la ficha")
	main.ui.touch._press(0, main.ui.top.position + Vector2(28, 28))
	await wait(0.3)
	check(main.ui._window is CharacterWindow, "con el dedo también")
	main.ui.close()
	await wait(0.3)
	await _open(&"home_island")
	check(await _press("Atardecer"), "se compra otra luz")
	await wait(0.9)
	check(home.theme == &"dusk" and is_equal_approx(DayCycle.hour(), HomeState.THEMES[&"dusk"].hour), "la luz comprada se ve en la isla")
	check(await _press("Solo amigos") and home.access == &"friends", "se elige quién entra")
	home.relic = &"mire"
	home.changed.emit()
	await wait(0.9)
	check(main.arena.home.view.relic == "mire", "la reliquia llega a las visitas")
	await _open(&"home_pen")
	check(await _press("Poner en el nido") and home.nest.id == &"echo_grove", "el huevo se pone en el nido")
	check(await _press("Llenar el comedero") and home.trough_full(), "el comedero se llena")
	check(await _press("x4") and profile.pets[&"pet_moth"] > 0, "se da de comer la cosecha")
	home.diaries.append(2)
	await _open(&"home_worker")
	check(await _press("Dárselo") and home.worker.diary == 2, "el diario se entrega")
	home.style = HomeStyle.read({ "house": "jade", "barn": "reef", "rails": "iron", "roof": "violet", "fence": "crimson" })
	home.changed.emit()
	await wait(0.9)
	var ground := main.get_tree().get_first_node_in_group(&"home_ground") as HomeGround
	var shown := ground.find_children("*", "WorldProp", true, false).map(func(prop: WorldProp) -> StringName: return prop.kind)
	check(&"barn_reef_%d" % home.levels[&"pen"] in shown and &"cabin_jade_%d" % home.levels[&"cabin"] in shown, "la casa y el establo cambian de arquitectura")
	# Mover lo de la isla: a un claro sí, encima de la casa no; y se queda donde se deja.
	var bench := home.decor_slot(&"bench", false)
	home.owned_decor.append(&"bench")
	home.place_decor(bench, "bench")
	home.move(&"y", "d%d" % bench, Vector2(-100, 60))
	ground.sync()
	check(ground.spot_of("d%d" % bench) == Vector2(-100, 60), "lo que se pone queda donde se dice")
	check(ground.problem("d%d" % bench, HomeState.PLOTS[&"cabin"].at - Vector2(0, 8)) != "" and ground.problem("d%d" % bench, Vector2(5000, 0)) != "", "nada sobre la casa ni fuera de la isla")
	check(ground.yard_spot(&"bench", Vector2(-60, 60)) != Vector2.INF, "siempre hay un claro cerca")
	var tree: String = ground.movable().keys().filter(func(key: String) -> bool: return key.begins_with("tree_"))[0]
	home.move(&"y", tree, ground.spot_of(tree), HomeLayout.STORED)
	ground.sync()
	check(not ground.movable().has(tree), "un árbol se puede guardar")
	home.put_back(&"y")
	ground.sync()
	check(ground.movable().has(tree), "y vuelve a su sitio")
	DecorWindow.shelf = 0
	await _open(&"home_room")
	check(await _press("Comprar y poner") and home.room.any(func(id: String) -> bool: return id != "" and Decor.kind(StringName(id)) == &"floor"), "se compra y coloca un mueble")
	check(main.ui.editor.active(), "y se pasa a colocarlo")
	main.ui.editor.stop()
	await _open(&"home_style")
	for page in StyleWindow.PAGES.size():
		StyleWindow.page = page as StyleWindow.Page
		(main.ui._window as StyleWindow).refresh()
		await wait(0.05)
		check(main.ui._window.content.get_child_count() > 0, "tu casa, página %d" % page)
	for service: StringName in [&"home_farm", &"home_kitchen", &"home_craft", &"home_chest"]:
		await _open(service)
		check(main.ui._window != null and main.ui._window.content.get_child_count() > 0, "abre %s" % service)
	main.ui.close()
