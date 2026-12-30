class_name Rifts
extends RefCounted
## Grietas Fracturadas: el reto del final. Una incursión ya vencida, contra el reloj, con dos reglas rotas al azar y más
## lágrimas y fragmentos. Cada regla es otra entrada de MODS; quien la aplica pregunta a RunDirector.has_mod().

## power: cuánto complica, para que las dos elegidas no sean ambas las más duras.
const MODS: Dictionary[StringName, Dictionary] = {
	&"blast": { "name": "Muerte explosiva", "text": "Los enemigos estallan al morir. Apártate.", "color": Color("#ff7a4a"), "power": 2 },
	&"blood_dash": { "name": "Sangre veloz", "text": "Esquiva sin espera, pero cada una cuesta un 3% de vida.", "color": Color("#ff5a6e"), "power": 1 },
	&"frenzy": { "name": "Frenesí", "text": "Los enemigos corren y atacan un 25% más rápido.", "color": Color("#ffd45e"), "power": 2 },
	&"thick": { "name": "Piel de piedra", "text": "Los enemigos tienen un 35% más de vida y sueltan más ámbar.", "color": Color("#b9b4c8"), "power": 1 },
	&"glass": { "name": "Cristal", "text": "Haces un 40% más de daño y recibes un 40% más.", "color": Color("#8ff5e4"), "power": 2 },
	&"thirst": { "name": "Sed del Velo", "text": "Las curas valen la mitad, pero cada enemigo vencido te cura un 4%.", "color": Color("#b968ec"), "power": 1 },
	&"unrest": { "name": "Tierra inquieta", "text": "El mapa se rebela el doble de a menudo.", "color": Color("#ff9ad0"), "power": 2 },
	&"echo": { "name": "Eco desbocado", "text": "El Eco de Éter empieza alto y sube el doble de rápido: más riesgo y más botín.", "color": Color("#7fb4ff"), "power": 1 },
}
const DASH_COST: float = 0.03
const DASH_WAIT: float = 0.12
const FRENZY: float = 1.25
const THICK: float = 1.35
const GLASS: float = 0.4
const THIRST_HEAL: float = 0.04
const ECHO_START: float = 40.0
## Premio al cerrar una, por dificultad.
const REWARD: Array[Dictionary] = [
	{ &"lagrimas_eter": 18, &"fragmentos_cromaticos": 14 }, { &"lagrimas_eter": 30, &"fragmentos_cromaticos": 22 }, { &"lagrimas_eter": 48, &"fragmentos_cromaticos": 34 },
]
## Hay que conocer al menos dos incursiones.
const NEEDS: int = 2


static func unlocked(profile: PlayerProfile) -> bool:
	return profile.cleared.size() >= NEEDS


## Una Grieta al azar de las incursiones ya vencidas: { map, mods }. Nunca dos reglas de las duras a la vez.
static func roll(profile: PlayerProfile) -> Dictionary:
	var maps := profile.cleared.keys()
	var first: StringName = MODS.keys().pick_random()
	var rest := MODS.keys().filter(func(id: StringName) -> bool: return id != first and MODS[id].power + MODS[first].power < 4)
	return { "map": maps.pick_random() if not maps.is_empty() else &"grove", "mods": [first, rest.pick_random()] }


## Lo que llega por la red: solo reglas que existen, sin repetir y como mucho dos.
static func read_mods(raw: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if raw is Array:
		for entry: Variant in raw:
			var id := StringName(str(entry))
			if MODS.has(id) and id not in out and out.size() < 2:
				out.append(id)
	return out


## Lo que cambian en el propio jugador, sumado a su equipo.
static func stats(mods: Array[StringName]) -> Dictionary:
	var out := {}
	if &"glass" in mods:
		out[&"power"] = GLASS
	if &"thirst" in mods:
		out[&"healing"] = -0.5
	return out
