class_name Story
extends RefCounted
## La historia: una cadena de encargos que presenta cada rincón del juego. El avance vive en PlayerProfile (chapter).
## goal: lo que cuenta PlayerProfile.track. done: si existe, se cumple mirando el perfil (por si ya estaba hecho). scene: la
## conversación (Scenes) que se abre al cobrarlo. En la partida se guarda el id del último cerrado: se pueden añadir capítulos donde haga
## falta y cada cual sigue por donde iba. Cambiar un id dejaría a su gente sin sitio. Voz: story_<id>.

## Cambia si se reordenan capítulos, para saber con qué orden se guardó una partida (resume).
const ORDER: int = 2

const STEPS: Array[Dictionary] = [
	{ "id": &"awake", "who": "Lyra", "title": "Una página en blanco", "goal": &"kill", "count": 10, "task": "Cruza el Portal y vence a 10 ecos", "text": "Has despertado. Bien. No te pregunto quién eras: aquí nadie lo pregunta. Cruza el Portal y dime qué se mueve en la Arboleda. Yo lo escribo.", "reward": { &"ambar_savia": 80, "potion": 2 } },
	{ "id": &"steel", "who": "Kaelen", "title": "Acero que escucha", "goal": &"upgrade", "count": 1, "task": "Templa una pieza con Kaelen, en la Forja", "text": "¿Vas a pelear con eso? Trae. El metal se acuerda de cada golpe. Si lo templas bien, pega por ti.", "reward": { &"ambar_savia": 100, "rune": 1 } },
	{ "id": &"table", "who": "Mira", "title": "Un plato de más", "goal": &"eat", "count": 1, "task": "Come un plato con Mira, en la Taberna", "text": "Siéntate y come. Siempre sirvo un plato de más, por si vuelve alguien. Hoy has vuelto tú. Ya es un buen día.", "reward": { &"ambar_savia": 90, "ether": 1 } },
	{ "id": &"stones", "who": "Lyra", "title": "Piedras que sujetan", "goal": &"purify", "count": 2, "task": "En la Arboleda, purifica 2 monolitos", "text": "Los monolitos son puntadas: cosen lo que queda del Velo. Limpia dos, y la puerta del Santuario cederá.", "reward": { &"ambar_savia": 120, "xp": 80 } },
	{ "id": &"grove", "who": "Mira", "title": "El jardinero", "goal": &"boss", "count": 1, "done": "grove", "task": "Libera al Coloso de Musgo, en la Arboleda", "text": "El Coloso tiene nombre: Thalorn. Era el jardinero de mi aldea. Todavía la cuida, y allí ya no queda nadie. Dile que puede parar.", "reward": { &"ambar_savia": 200, &"lagrimas_eter": 12 } },
	{ "id": &"voices", "who": "Lyra", "title": "Los que no pelean", "goal": &"memory", "count": 1, "done": "memories", "task": "En una incursión, escucha a un eco quieto", "text": "Los ecos pelean porque no saben que su día terminó. Pero si ves uno quieto, baja el arma y escúchalo. Aún recuerda algo bueno.", "reward": { &"ambar_savia": 120, &"fragmentos_cromaticos": 10 } },
	{ "id": &"drift", "who": "Bram", "title": "Una isla sin dueño", "goal": &"gather", "count": 6, "task": "Recoge 6 materiales en las incursiones", "text": "Junto al muelle flota una isla. No sale en ningún mapa y no recuerda a nadie. Tráeme materiales y te llevo.", "reward": { &"wood": 6, &"fiber": 4 } },
	{ "id": &"roof", "who": "Bram", "title": "Un sitio al que volver", "goal": &"build", "count": 1, "done": "cabin", "task": "Ve con Bram a tu isla y levanta la cabaña", "text": "Una casa sirve para volver. Yo tengo la barca y me basta. Tú constrúyete algo. Alguien tiene que quedarse en alguna parte.", "reward": { &"ambar_savia": 150, &"wood": 8 } },
	{ "id": &"cinder", "who": "Kaelen", "title": "La puerta de la fragua", "goal": &"boss", "count": 1, "done": "cinder", "task": "Libera a Vulcanor, en el Páramo de Ceniza", "text": "Vulcanor se llamaba Vaelkor y me lo enseñó todo. Aquel día me mandó cerrar la puerta, con él dentro. Y la cerré. Ve. Apágale el fuego por mí.", "reward": { &"ambar_savia": 300, &"ore": 12, "rune": 1 } },
	{ "id": &"soil", "who": "Mira", "title": "Algo nuevo", "goal": &"harvest", "count": 3, "task": "Cosecha 3 bancales en la huerta de tu isla", "text": "La tierra de tu isla no recuerda nada. ¿Sabes lo que es eso? Que lo que plantes será nuevo del todo. Haz que crezca algo.", "reward": { &"ambar_savia": 160, &"salt": 6 } },
	{ "id": &"dunes", "who": "Vespera", "title": "El mapa con un agujero", "goal": &"boss", "count": 1, "done": "dunes", "task": "Libera a Shar-Khet, en las Dunas del Olvido", "text": "Vendo mapas, y a todos les falta lo mismo: quién vivía en las Dunas. No está borrado. Está arrancado. Averigua por qué.", "reward": { &"ambar_savia": 300, &"fragmentos_cromaticos": 30 } },
	{ "id": &"guard", "who": "Tork", "title": "El que corrió", "goal": &"perfect", "count": 5, "task": "Haz 5 esquivas perfectas", "text": "Los guardias de bronce eran mi compañía. Ellos aguantaron. Yo corrí. Así que aprende a esquivar tarde y de frente. No como yo.", "reward": { &"ambar_savia": 200, "rune": 1 } },
	{ "id": &"sunken", "who": "Lyra", "title": "La marea que recuerda", "goal": &"boss", "count": 1, "done": "sunken", "task": "Libera al Leviatán, en el Santuario Hundido", "text": "Borealis juró guardar cada recuerdo de los cinco pueblos, y se ahogó en ellos. Ve. Y si te habla de mí, no lo escuches.", "reward": { &"ambar_savia": 400, &"lagrimas_eter": 30, &"fragmentos_cromaticos": 30 } },
	{ "id": &"rift", "who": "Lyra", "title": "Donde el Velo se rompe", "goal": &"rift", "count": 1, "task": "En el Portal, cierra una Grieta Fracturada", "text": "Se han abierto grietas. Dentro se mezclan días que nunca ocurrieron juntos. Y hay una voz. Cuéntame qué dice. Palabra por palabra.", "reward": { &"ambar_savia": 500, &"lagrimas_eter": 40 } },
	{ "id": &"legend", "who": "Tork", "title": "Hasta que no tiemble", "goal": &"rift", "count": 3, "task": "Cierra 3 Grietas Fracturadas", "text": "Una grieta la cierra cualquiera con suerte. Ciérrame tres más. Quiero ver si sigues entrando cuando ya sabes lo que duele.", "reward": { &"ambar_savia": 700, &"lagrimas_eter": 40, &"fragmentos_cromaticos": 50 } },
	{ "id": &"quartz", "who": "Vespera", "title": "Mi hermana", "goal": &"boss", "count": 1, "done": "quartz", "task": "Libera al Oráculo, en el Desierto de Cristal", "text": "El Oráculo es Nyxen, mi hermana. Buscaba un futuro sin dolor. Le dije que no existía y me fui dando un portazo. Búscala tú. Yo no me atrevo.", "reward": { &"ambar_savia": 700, &"solar": 8, &"lagrimas_eter": 50 } },
	{ "id": &"pages", "who": "Lyra", "title": "La primera página", "goal": &"memory", "count": 8, "done": "memories", "task": "Reúne 8 recuerdos de los ecos quietos", "text": "Nyxen ha dicho mi nombre, ¿verdad? Reúne ocho recuerdos y vuelve. Prefiero que lo oigas de ellos a tener que decirlo yo.", "reward": { &"ambar_savia": 600, &"lagrimas_eter": 40 }, "scene": &"truth" },
	{ "id": &"names", "who": "Lyra", "title": "Llamarlos por su nombre", "goal": &"boss", "count": 5, "task": "Vence a 5 guardianes", "text": "Mientras el Telar gire, los guardianes se levantarán otra vez. Pero cada vez recuerdan un poco más. Vuelve con ellos. Llámalos por su nombre.", "reward": { &"ambar_savia": 900, &"lagrimas_eter": 60, &"fragmentos_cromaticos": 60 }, "scene": &"arc_one" },
	{ "id": &"eclipse", "who": "Vespera", "title": "Hasta mañana", "goal": &"boss", "count": 1, "done": "eclipse", "task": "Libera a Ekkarion, en las Ruinas del Eclipse", "text": "En mi ciudad siempre es la misma tarde. Creí que era bonito. Ve, y haz que anochezca. Me deben treinta inviernos de sueño.", "reward": { &"ambar_savia": 1100, &"lagrimas_eter": 60, &"fragmentos_cromaticos": 10 } },
	{ "id": &"mire", "who": "Bram", "title": "El chico de la risa", "goal": &"boss", "count": 1, "done": "mire", "task": "Libera a Naerun, en los Pantanos de Éter Negro", "text": "En los pantanos hay uno que recoge a los que nadie reclama. Creo que me conoce. Ve tú delante. Yo remo despacio.", "reward": { &"ambar_savia": 1250, &"lagrimas_eter": 70, &"fragmentos_cromaticos": 12 } },
	{ "id": &"peaks", "who": "Lyra", "title": "La cuerda roja", "goal": &"boss", "count": 1, "done": "peaks", "task": "Libera a Morvath, en las Cumbres Escarchadas", "text": "Bram y yo nacimos en la nieve. Hace treinta inviernos que no subo. Dime si todavía cuelga la cuerda. Y de qué cuelga.", "reward": { &"ambar_savia": 1400, &"lagrimas_eter": 80, &"fragmentos_cromaticos": 14 } },
	{ "id": &"court", "who": "Lyra", "title": "La que nunca dijo que no", "goal": &"boss", "count": 1, "done": "court", "task": "Libera a Maitehk, en la Corte del Caos", "text": "Los tres pidieron algo y los tres lo tuvieron. Yo también pedí. No vayas con la mano vacía ni vayas a solas: nadie le ha ganado nunca.", "reward": { &"ambar_savia": 2200, &"lagrimas_eter": 120, &"fragmentos_cromaticos": 24 } },
]
const EXTRAS: Dictionary[String, Array] = { "potion": [&"potion", "Poción"], "ether": [&"ether", "Frasco"], "rune": [&"rune_echo", "Runa"], "xp": [&"quest", "Exp."] }


static func current(profile: PlayerProfile) -> Dictionary:
	return STEPS[profile.chapter] if profile.chapter < STEPS.size() else {}


## Por cuánto va.
static func progress(profile: PlayerProfile) -> int:
	var step := current(profile)
	return 0 if step.is_empty() else int(step.count) if is_done(profile) else mini(int(step.count), profile.memories.size()) if step.get("done", "") == "memories" else profile.chapter_count


## Si ya cerró el capítulo que abre esa conversación.
static func told(profile: PlayerProfile, scene: StringName) -> bool:
	for i in mini(profile.chapter, STEPS.size()):
		if STEPS[i].get("scene", &"") == scene:
			return true
	return false


## El id del último capítulo cerrado, para guardarlo; vacío si ninguno.
static func last(chapter: int) -> String:
	return "" if chapter <= 0 else String(STEPS[mini(chapter, STEPS.size()) - 1].id)


## Por dónde iba. Antes de la 7.0 se guardaba el número, y entonces no existía «voices». Antes de la 8.1 «stones» iba justo después
## de «awake»: quien la tenía cerrada repite ese encargo, con su premio, en vez de perderse la fragua y la mesa.
static func resume(raw: Dictionary) -> int:
	var before := int(raw.get("story_order", 1)) < ORDER
	if raw.get("story_last") is String:
		if before and raw.story_last == "stones":
			return 1
		for i in STEPS.size():
			if String(STEPS[i].id) == raw.story_last:
				return i + 1
		if raw.story_last == "":
			return 0
		return clampi(int(raw.get("chapter", 0)), 0, STEPS.size())
	var old := clampi(int(raw.get("chapter", 0)), 0, 15)
	return maxi(old - 1, 1) if old in [2, 3, 4] else old if old < 5 else old + 1


static func is_done(profile: PlayerProfile) -> bool:
	var step := current(profile)
	if step.is_empty():
		return false
	match step.get("done", ""):
		"": pass
		"cabin":
			if profile.home.levels[&"cabin"] > 0:
				return true
		"memories":
			return profile.memories.size() >= int(step.count)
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
