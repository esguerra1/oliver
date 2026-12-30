class_name Story
extends RefCounted
## La historia: una cadena de encargos que presenta cada rincón del juego. El avance vive en PlayerProfile (chapter).
## goal: lo que cuenta PlayerProfile.track. done: si existe, se cumple mirando el perfil (por si ya estaba hecho).

const STEPS: Array[Dictionary] = [
	{ "who": "Lyra", "title": "El Velo despierta", "goal": &"kill", "count": 10, "task": "Derrota a 10 enemigos", "text": "La Raíz tiembla, viajero. Cruza el Portal y mira qué se mueve en la Arboleda.", "reward": { &"ambar_savia": 80, "potion": 2 } },
	{ "who": "Lyra", "title": "Piedras que cantan", "goal": &"purify", "count": 2, "task": "Purifica 2 monolitos", "text": "Los monolitos sujetan el Velo. Mientras sigan corruptos, la puerta del Santuario no se abrirá.", "reward": { &"ambar_savia": 120, "xp": 80 } },
	{ "who": "Kaelen", "title": "Acero que escucha", "goal": &"upgrade", "count": 1, "task": "Templa una pieza en la Forja", "text": "¿Vas a pelear con eso? Tráelo a mi yunque y te enseño lo que esconde.", "reward": { &"ambar_savia": 100, "rune": 1 } },
	{ "who": "Mira", "title": "Con el estómago lleno", "goal": &"eat", "count": 1, "task": "Come un plato en la Taberna", "text": "Nadie vence a un coloso en ayunas. Siéntate, que invito a consejo.", "reward": { &"ambar_savia": 90, "ether": 1 } },
	{ "who": "Lyra", "title": "El guardián dormido", "goal": &"boss", "count": 1, "done": "grove", "task": "Vence al Coloso de Musgo", "text": "Fue nuestro guardián. Ahora no reconoce a nadie. Dale descanso.", "reward": { &"ambar_savia": 200, &"lagrimas_eter": 12 } },
	{ "who": "Bram", "title": "Una isla a la deriva", "goal": &"gather", "count": 6, "task": "Recoge 6 materiales en las incursiones", "text": "Hay un islote sin dueño cerca del muelle. Tráeme madera y fibra y te llevo.", "reward": { &"wood": 6, &"fiber": 4 } },
	{ "who": "Bram", "title": "Un techo propio", "goal": &"build", "count": 1, "done": "cabin", "task": "Levanta tu cabaña en la Isla del Nexo", "text": "Sube a la barca. Cuatro paredes y una chimenea cambian a cualquiera.", "reward": { &"ambar_savia": 150, &"wood": 8 } },
	{ "who": "Kaelen", "title": "La fragua que no se apaga", "goal": &"boss", "count": 1, "done": "cinder", "task": "Vence a Vulcanor en el Páramo de Ceniza", "text": "Vulcanor fue mi maestro. Lo que queda de él solo entiende de fuego.", "reward": { &"ambar_savia": 300, &"ore": 12, "rune": 1 } },
	{ "who": "Mira", "title": "De la tierra a la olla", "goal": &"harvest", "count": 3, "task": "Cosecha 3 bancales de tu huerta", "text": "El Trigo de Éter solo crece donde alguien lo cuida. Planta, espera y vuelve.", "reward": { &"ambar_savia": 160, &"salt": 6 } },
	{ "who": "Vespera", "title": "Lo que esconde la arena", "goal": &"boss", "count": 1, "done": "dunes", "task": "Vence a Shar-Khet en las Dunas del Olvido", "text": "Compré un mapa de las Dunas. El vendedor corría. Averigua de qué.", "reward": { &"ambar_savia": 300, &"fragmentos_cromaticos": 30 } },
	{ "who": "Tork", "title": "Ni un rasguño", "goal": &"perfect", "count": 5, "task": "Haz 5 esquivas perfectas", "text": "Esquivar pronto es miedo. Esquivar tarde es arte. Enséñame arte.", "reward": { &"ambar_savia": 200, "rune": 1 } },
	{ "who": "Lyra", "title": "La marea que recuerda", "goal": &"boss", "count": 1, "done": "sunken", "task": "Vence al Leviatán en el Santuario Hundido", "text": "El Santuario guardaba nuestra memoria. El Leviatán la bebe cada noche.", "reward": { &"ambar_savia": 400, &"lagrimas_eter": 30, &"fragmentos_cromaticos": 30 } },
	{ "who": "Lyra", "title": "Donde el Velo se rompe", "goal": &"rift", "count": 1, "task": "Cierra una Grieta Fracturada", "text": "Al caer el Leviatán, el Velo se ha agrietado. Dentro nada obedece las reglas.", "reward": { &"ambar_savia": 500, &"lagrimas_eter": 40 } },
	{ "who": "Tork", "title": "Leyenda del Velo", "goal": &"rift", "count": 5, "task": "Cierra 5 Grietas Fracturadas", "text": "Una vez es suerte. Cinco es que ya no te asusta nada. Vuelve cuando lo sepas.", "reward": { &"ambar_savia": 1000, &"lagrimas_eter": 60, &"fragmentos_cromaticos": 80 } },
	{ "who": "Lyra", "title": "El ojo que ya lo vio", "goal": &"boss", "count": 1, "done": "quartz", "task": "Vence al Oráculo en el Desierto de Cristal", "text": "Más allá del Santuario la arena se volvió vidrio. Algo nos mira desde allí, y nunca parpadea.", "reward": { &"ambar_savia": 700, &"solar": 8, &"lagrimas_eter": 50 } },
]
const EXTRAS: Dictionary[String, Array] = { "potion": [&"potion", "Poción"], "ether": [&"ether", "Frasco"], "rune": [&"rune_echo", "Runa"], "xp": [&"quest", "Exp."] }


static func current(profile: PlayerProfile) -> Dictionary:
	return STEPS[profile.chapter] if profile.chapter < STEPS.size() else {}


static func is_done(profile: PlayerProfile) -> bool:
	var step := current(profile)
	if step.is_empty():
		return false
	match step.get("done", ""):
		"": pass
		"cabin":
			if profile.home.levels[&"cabin"] > 0:
				return true
		var place:
			return profile.cleared.has(StringName(place))
	return profile.chapter_count >= int(step.count)


## Entrega la recompensa y pasa al siguiente. Devuelve el encargo cobrado o vacío.
static func claim(profile: PlayerProfile) -> Dictionary:
	if not is_done(profile):
		return {}
	var step := current(profile)
	for id: Variant in step.reward:
		var amount := int(step.reward[id])
		match str(id):
			"potion", "ether": profile.consumables[StringName(str(id))] = profile.consumables.get(StringName(str(id)), 0) + amount
			"rune": profile.add_rune(ItemDB.base_runes().pick_random())
			"xp": profile.add_xp(amount)
			_:
				if EconomyManager.MATERIALS.has(StringName(str(id))):
					profile.add_material(StringName(str(id)), amount)
				else:
					EconomyManager.add(StringName(str(id)), amount)
	profile.next_chapter()
	return step
