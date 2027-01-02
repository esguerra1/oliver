extends Node
## v6: catálogo maestro, partidas antiguas, avisos, minimapa, menú y botones.
##   godot --path . res://tests/v6_smoke.tscn -- --no-save --touch

const SCHEMA: Array[String] = ["id", "name", "type", "rarity", "maxStack", "stats", "iconKey", "sellPrice", "craftRecipe"]
var main: Node
var fails: int = 0


func _ready() -> void:
	_catalog()
	_ladder()
	_sources()
	_old_save()
	_sounds()
	_sky()
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	var p := SaveManager.profile
	p.player_name = "Ana"
	p.daily = { "day": 1, "last": Contracts.today() }
	await _first_visit()
	main._host(&"hub")
	await wait(2.0)
	await _quiet()
	await _hud()
	await _patch()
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
## Cada jefe, más fuerte y más listo que el anterior, en el orden en que se abren sus zonas.
func _ladder() -> void:
	var order: Array[StringName] = [&"moss_colossus", &"vulcanor", &"dune_devourer", &"salt_leviathan", &"crystal_oracle", &"ekkarion", &"naerun", &"morvath", &"maitehk"]
	var weak := []
	for i in range(1, order.size()):
		var before := BossWits.of(order[i - 1])
		var now := BossWits.of(order[i])
		for key: String in ["hits", "guards", "linked", "holds", "punish", "reads"]:
			if now[key] <= before[key]:
				weak.append([order[i], key])
		for key: String in ["tempo", "press", "rest"]:
			if now[key] >= before[key]:
				weak.append([order[i], key])
		if EnemyData.DB[order[i]].health <= EnemyData.DB[order[i - 1]].health:
			weak.append([order[i], "vida"])
	# Lo que dicen los jefes cabe en una línea, y ninguno se queda sin provocar.
	var loose := []
	for id: StringName in Biomes.ALL:
		for part: String in ["taunt", "drink", "low", "hit", "flee", "retry", "fury", "broken"]:
			for i in 3:
				var said := BossTaunts.text(id, part, i)
				if said == "" or CrispText.width("«%s»" % said) > 470:
					loose.append([id, part, i])
		for part: String in ["intro", "again", "rage", "kill", "fall"]:
			if CrispText.width("«%s»" % VoiceLines.text(StringName("boss_%s_%s" % [id, part]))) > 470:
				loose.append([id, part])
	check(loose.is_empty(), "los jefes amenazan en una línea %s" % [loose])
	check(weak.is_empty(), "cada jefe supera al anterior en todo %s" % [weak])
	check(Speakers.ALL.values().all(func(who: Dictionary) -> bool: return PeopleFrames.AT.has(who.body) and PeopleFrames.AT[who.body].size() == CharacterVisual.COLUMNS * 5 * 6), "cada vecino tiene su propio dibujo")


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
	ui.open_service(&"menu", null)
	await wait(0.5)
	var names: Array = ui._window.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	check(["Isla", "Tienda", "Bazar", "Amigos", "Regalo", "Ajustes"].all(func(n: String) -> bool: return n in names), "el menú reúne lo de todos los días")
	ui.close()
	await wait(0.4)
	check(ui._layer.get_child_count() == 0, "la ventana se va del todo tras el fundido")


func _patch() -> void:
	var ui: GameUi = main.ui
	var profile := SaveManager.profile
	# Zona segura del teléfono: nada se pega al borde.
	var before := ui.top.button_at(ui.top.position + Vector2(ui.top.size.x - 18.0, 16.0))
	SafeArea.put(ui.size, Vector4(0.06, 0.02, 0.06, 0.05))
	SafeArea._wait = 99.0
	await wait(0.1)
	check(before == &"menu" and ui.hud.position.x == SafeArea.left and ui.top.position.y == SafeArea.top and SafeArea.left > 20.0, "la interfaz respeta la muesca")
	check(ui.top.button_at(ui.top.position + Vector2(ui.top.size.x - 18.0, 16.0)) == &"menu", "y los botones siguen donde se ven")
	SafeArea.put(ui.size, Vector4.ZERO)
	await wait(0.1)
	var spots: Array[Rect2] = []
	for id in TopBar.BUTTONS:
		spots.append(ui.top._spot(id))
	spots.append(Rect2(ui.minimap.position - ui.top.position, Minimap.EXTENT))
	for i in spots.size():
		for j in i:
			check(not spots[i].grow(2).intersects(spots[j].grow(2)), "botones de arriba separados")
	# Botín en abanico: diez cosas a la vez, ningún nombre encima de otro.
	var me := ui.player
	var bag := profile.bag.duplicate()
	while not profile.bag_full():
		profile.bag.append(LootManager.roll_item(&"foe", 5))
	var here := me.global_position + Vector2(0, 20)
	for i in 8:
		LootDrop.spawn(me, here, { "kind": &"item", "item": LootManager.roll_item(DropTables.OF_TIER[i % 4], 5) })
	await wait(2.2)
	var drops := get_tree().get_nodes_in_group(LootDrop.LABELS)
	check(drops.size() == 8, "los ocho objetos muestran su nombre (%d)" % drops.size())
	var clash := 0
	for i in drops.size():
		for j in i:
			var a := Rect2(drops[i]._label_box.position + drops[i].global_position, drops[i]._label_box.size)
			clash += int(a.intersects(Rect2(drops[j]._label_box.position + drops[j].global_position, drops[j]._label_box.size)))
	check(clash == 0, "y ninguno se pisa (%d)" % clash)
	check(ScreenZones.covers(Rect2(ui.minimap.global_position + Vector2(10, 10), Vector2(20, 8))) and drops.all(func(drop: LootDrop) -> bool: return drop._label_box.size.x <= LootDrop.LABEL_WIDE + 8.0), "nombres cortos y nunca bajo el minimapa")
	ui.banner("Arboleda Susurrante")
	await wait(0.1)
	check(ui._banner.position.y >= ui.hud.icons_end(), "los títulos salen por debajo de los iconos")
	# Mochila llena: ni un aviso solo; al intentar cogerlo, uno.
	me.server_teleport(drops[0].global_position)
	await wait(0.6)
	check(ui.top._hint_left <= 0.0 and LootDrop.stuck(me) != null, "con la mochila llena no avisa solo")
	Input.action_press(&"interact")
	await wait(0.1)
	Input.action_release(&"interact")
	check(ui.top._hint_left > 0.0, "avisa al intentar cogerlo")
	await wait(2.6)
	Input.action_press(&"interact")
	await wait(0.1)
	Input.action_release(&"interact")
	check(ui.top._hint_left <= 0.0, "y solo una vez")
	profile.bag.assign(bag)
	for drop in drops:
		if is_instance_valid(drop):
			drop.queue_free()
	await wait(0.2)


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
	# La huerta se mira cada 3 s y el aviso dura 2: hay que estar atento todo ese rato.
	var told := false
	for i in 14:
		await wait(0.25)
		told = told or ui._toasts._cards.any(func(c: Dictionary) -> bool: return c.text == "Cultivo listo en tu Isla")
	check(told, "avisa cuando madura un cultivo")


## Todo lo que el juego pide que suene existe: nombres sueltos en el código, habilidades, criaturas, jefes, zonas y frases.
## Páginas Arrancadas todavía no tiene voces grabadas: sus frases se leen. Al grabarlas, borra esto.
const UNVOICED: Array[String] = ["eclipse", "mire", "peaks", "court"]


func _sounds() -> void:
	var lost: Dictionary[String, bool] = {}
	var unvoiced: Array[String] = []
	var need := func(kind: String, id: String) -> void:
		if not ResourceLoader.exists("res://assets/%s/%s.ogg" % [kind, id]) and not (kind == "sfx" and ResourceLoader.exists("res://assets/sfx/%s_1.ogg" % id)):
			if kind == "voice" and UNVOICED.any(func(place: String) -> bool: return place in id):
				unvoiced.append(id)
			else:
				lost["%s/%s" % [kind, id]] = true
	var call := RegEx.create_from_string("Sfx\\.play\\((.*)")
	var word := RegEx.create_from_string("&\"(\\w+)\"")
	for path in _scripts("res://"):
		for line in call.search_all(FileAccess.get_file_as_string(path)):
			# Hasta el volumen: lo que va detrás no son nombres de sonido. Lo que compara (in, ==) tampoco.
			for part in line.get_string(1).get_slice(", ", 0 if " in [" not in line.get_string(1) else 9).split(" if "):
				var found := word.search(part)
				if found != null and "==" not in part.get_slice("&", 0):
					need.call("sfx", found.get_string(1))
	for weapon: WeaponData in ItemDB.WEAPONS.values():
		for skill: SkillData in [weapon.basic_attack, weapon.skill_1, weapon.focus_skill, weapon.skill_2]:
			if skill is AreaSkill:
				need.call("sfx", String((skill as AreaSkill).sound))
	for race: RaceData in RaceDB.RACES.values():
		for skill: SkillData in [race.active_skill, race.skill_2, race.ultimate]:
			if skill is AreaSkill:
				need.call("sfx", String((skill as AreaSkill).sound))
		need.call("sfx", "hurt_%s" % race.id)
		need.call("voice", "ult_%s" % race.id)
	for enemy: EnemyData in EnemyData.DB.values():
		need.call("sfx", String(enemy.cry))
	for sound in Sfx.COMMON:
		need.call("sfx", String(sound))
	for id: StringName in Biomes.ALL:
		for part: String in ["roar", "charge", "cry", "death"]:
			need.call("sfx", "%s_%s" % [Biomes.ALL[id].boss, part])
		for track: String in ["explore", "fight", "boss"]:
			need.call("music", "%s_%s" % [track, id])
	for place: String in ["grove", "cinder", "dunes", "sunken", "quartz", "eclipse", "mire", "peaks", "court", "hub", "island", "home", "rain", "wind"]:
		need.call("ambience", place)
	for track: String in ["menu", "hub", "island", "victory"]:
		need.call("music", track)
	for line in VoiceLines.LINES:
		need.call("voice", String(line))
	for step in Story.STEPS:
		need.call("voice", "story_%s" % step.id)
	for id in Scenes.ALL:
		for i in Scenes.ALL[id].lines.size():
			need.call("voice", String(Scenes.voice(id, i)))
	for place in Memories.ALL:
		for memory: Dictionary in Memories.ALL[place]:
			need.call("voice", String(Memories.voice(memory)))
	for line in HubTalk.LINES:
		need.call("voice", String(line.id))
	for race: StringName in Appearance.RACE_ORDER:
		for i in Lore.VOICE.size():
			need.call("voice", "voice_%s_%d" % [race, i + 1])
	print("  (sin voz todavía: %d frases)" % unvoiced.size())
	check(lost.is_empty(), "todo lo que suena existe %s" % ", ".join(lost.keys()))


## Quieto no suena nada seguido: un efecto en cada fotograma deja sin sitio a todos los demás.
func _quiet() -> void:
	await wait(1.0)
	var before := Sfx._last_played.duplicate()
	await wait(0.5)
	var noisy := Sfx._last_played.keys().filter(func(sound: StringName) -> bool: return Sfx._last_played[sound] != before.get(sound, 0))
	check(noisy.size() <= 1 and not noisy.any(func(sound: StringName) -> bool: return sound.begins_with("step")), "en reposo no se repite ningún sonido %s" % str(noisy))


func _scripts(folder: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		if inner not in ["tests", "tools", "addons", "assets"]:
			out.append_array(_scripts(folder.path_join(inner)))
	return out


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


## Ambiente: el día, el agua que cae y un solo viento para todo.
func _sky() -> void:
	var all := WeatherManager.PROFILES
	var kinds := WeatherManager.WeatherType
	check(all[kinds.DRIZZLE].rain < all[kinds.RAIN].rain and all[kinds.RAIN].rain < all[kinds.STORM].rain, "llovizna, lluvia y tormenta van a más")
	var jump := 0.0
	var dark := 1.0
	var last := Vector2.ZERO
	for i in 721:
		DayCycle.forced = (i % 720) / 720.0
		dark = minf(dark, minf(DayCycle.over(all[kinds.STORM].tint).get_luminance(), DayCycle.over(Color.WHITE).get_luminance()))
		var cast := DayCycle.shadow_cast() * DayCycle.shadow_strength()
		jump = maxf(jump, cast.distance_to(last) if i > 0 else 0.0)
		last = cast
	check(jump < 0.08, "las sombras giran sin saltos en todo el día (%.3f)" % jump)
	check(dark >= DayCycle.DIMMEST * 0.95, "de noche y con tormenta se sigue viendo (%.2f)" % dark)
	DayCycle.forced = -1.0
	var before := WeatherManager.wind
	var found: Array[float] = []
	for wind: float in [0.1, 0.8, -0.35]:
		WeatherManager.wind = wind
		var least := INF
		var most := 0.0
		for i in 400:
			Wind.advance(0.05, [WorldProp.SWAY])
			var air := Wind.at(37.0) * signf(wind)
			least = minf(least, air)
			most = maxf(most, air)
		check(least > 0.0 and most > least * 1.5, "el viento a %.2f sopla a rachas y hacia su lado (%.2f a %.2f)" % [wind, least, most])
		found.append(most)
	check(found[1] > found[2] and found[2] > found[0], "y más fuerte cuanto más viento hace")
	check(is_equal_approx(WorldProp.SWAY.get_shader_parameter(&"wind"), -0.35), "los árboles leen el mismo viento")
	WeatherManager.wind = before
	for map: StringName in [&"whispering_grove", &"hub", &"island", &"sunken_sanctuary", &"lost_dunes"]:
		var field := load("res://world/maps/%s_tufts.tres" % map) as TuftField
		check(field.spots.size() > 100 and field.spots.size() == field.tones.size() and field.spots.size() == field.kinds.size(), "hay hierba en %s (%d)" % [map, field.spots.size()])
