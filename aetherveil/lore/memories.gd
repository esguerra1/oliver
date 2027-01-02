class_name Memories
extends RefCounted
## Recuerdos: ecos quietos que cuentan cómo era cada lugar antes del Desgarro. Salen hasta PER_RUN por incursión, siempre el siguiente que
## falta y solo para quien no lo tiene. En la partida: PlayerProfile.memories. Su voz: assets/voice/mem_<id>.ogg.
## Una zona nueva trae aquí su lista; el resto (mapa, Crónica, encargos) lo lee solo.

const PER_RUN: int = 2
const XP: int = 40
## Cada uno paga un poco; completar los de un lugar, bastante más.
const PRIZE: Dictionary[StringName, int] = { &"fragmentos_cromaticos": 2 }
const WHOLE: Dictionary[StringName, int] = { &"fragmentos_cromaticos": 10, &"lagrimas_eter": 10 }

## voice: entrada de VOICES en tools/audio/catalog.py. body: raza de la silueta; «shade» la deja sin cara.
const ALL: Dictionary[StringName, Array] = {
	&"grove": [
		{ "id": &"grove_1", "who": "Una vecina", "voice": "past_woman", "body": &"mycelid", "pose": &"wave", "text": "Thalorn, deja de regar y entra a cenar. Las flores no se van a ir a ninguna parte." },
		{ "id": &"grove_2", "who": "Un niño", "voice": "past_child", "body": &"mycelid", "pose": &"sit", "text": "Mamá tose mucho. Dice Thalorn que si abrazo la raíz y pido un deseo, la raíz se acuerda." },
		{ "id": &"grove_3", "who": "Thalorn", "voice": "past_grove", "body": &"mycelid", "pose": &"idle", "text": "Este mes enterré a once. Planté un árbol por cada uno. Ya no me queda sitio para caminar." },
		{ "id": &"grove_4", "who": "Thalorn", "voice": "past_grove", "body": &"mycelid", "pose": &"sit", "text": "Me piden una raíz para un telar. Dicen que los traerá de vuelta. Que se lleven la mejor. Que se las lleven todas." },
	],
	&"cinder": [
		{ "id": &"cinder_1", "who": "Kaelen, aprendiz", "voice": "past_forge", "body": &"cinderforged", "pose": &"use", "text": "El maestro dice que golpeo como quien pide perdón. Y que el hierro lo nota." },
		{ "id": &"cinder_2", "who": "Guardia de bronce", "voice": "past_guard", "body": &"cinderforged", "pose": &"idle", "text": "Tork jura que no tiene miedo. Le tiembla el escudo. Me puse a su lado para que nadie lo viera." },
		{ "id": &"cinder_3", "who": "Vaelkor", "voice": "past_cinder", "body": &"cinderforged", "pose": &"use", "text": "He forjado espadas, puertas y cunas. Nunca un marco tan grande. No pregunté para qué era. Debí preguntar." },
		{ "id": &"cinder_4", "who": "Vaelkor", "voice": "past_cinder", "body": &"cinderforged", "pose": &"shout", "text": "El chico no quiere cerrar la puerta. Grítale, viejo. Que te odie un rato. Que viva mucho." },
	],
	&"dunes": [
		{ "id": &"dunes_1", "who": "Alguien", "voice": "past_someone", "body": &"noctalid", "shade": true, "pose": &"idle", "text": "Anoche votamos. Cuatro pueblos dijeron que sí al Telar. Nosotros dijimos que no." },
		{ "id": &"dunes_2", "who": "Alguien", "voice": "past_someone", "body": &"galid", "shade": true, "pose": &"idle", "text": "Vino la cronista. Lloraba. Le dijimos que el dolor también es una manera de quererlos. No quiso oírlo." },
		{ "id": &"dunes_3", "who": "Alguien", "voice": "past_someone", "body": &"mycelid", "shade": true, "pose": &"sit", "text": "Mi hija me pregunta cómo se llama nuestra ciudad. Lo tenía en la punta de la lengua. Hace un momento." },
		{ "id": &"dunes_4", "who": "Alguien", "voice": "past_someone", "body": &"noctalid", "shade": true, "pose": &"pickup", "text": "Escribid los nombres en la arena. Todos. Deprisa, antes de que…" },
	],
	&"sunken": [
		{ "id": &"sunken_1", "who": "Una barquera", "voice": "past_woman", "body": &"galid", "pose": &"wave", "text": "¿Ese? Es Bram, el hermano de la cronista. Cruza el estrecho hasta con tormenta. Un día nos dará un susto." },
		{ "id": &"sunken_2", "who": "Borealis", "voice": "past_sunken", "body": &"galid", "pose": &"sit", "text": "Juré guardar todo lo que me contaran. Hoy me han contado cuarenta muertes. Mañana vendrán más." },
		{ "id": &"sunken_3", "who": "Lyra", "voice": "past_lyra", "body": &"lyra", "pose": &"sit", "text": "Ya no recuerdo cómo se reía. Sé que era una risa fuerte. Solo lo sé porque lo dejé escrito." },
		{ "id": &"sunken_4", "who": "Borealis", "voice": "past_sunken", "body": &"galid", "pose": &"shout", "text": "Si sube el agua, que suba. No soltaré ni uno. Ni uno solo." },
	],
	&"quartz": [
		{ "id": &"quartz_1", "who": "Vespera", "voice": "past_vespera", "body": &"vespera", "pose": &"idle", "text": "Mi hermana lleva seis días sin bajar a cenar. Dice que ya nos vio cenar. Que estuvo bien." },
		{ "id": &"quartz_2", "who": "Nyxen", "voice": "past_quartz", "body": &"noctalid", "pose": &"use", "text": "Busqué un mañana en el que nadie llorase. Encontré uno. No había nadie." },
		{ "id": &"quartz_3", "who": "Nyxen", "voice": "past_quartz", "body": &"noctalid", "pose": &"idle", "text": "La cronista quiere saber por dónde cortar el Velo. Se lo diré. En todos los futuros se lo digo." },
		{ "id": &"quartz_4", "who": "Nyxen", "voice": "past_quartz", "body": &"noctalid", "pose": &"wave", "text": "Veo a alguien que se levanta después de morir y no repite nada. No sale en ningún futuro. Qué alegría." },
	],
	&"eclipse": [
		{ "id": &"eclipse_1", "who": "La mujer de Ekkarion", "voice": "past_woman", "body": &"noctalid", "pose": &"sit", "text": "Ven a ver la puesta de sol. No me mires así. Solo es una puesta de sol." },
		{ "id": &"eclipse_2", "who": "Una vecina", "voice": "past_woman", "body": &"noctalid", "pose": &"idle", "text": "Los girasoles llevan tres días mirando al mismo sitio. Y los niños no consiguen dormirse." },
		{ "id": &"eclipse_3", "who": "Ekkarion", "voice": "past_cinder", "body": &"cinderforged", "pose": &"shout", "text": "¡Que nadie encienda los faroles! Si no hay faroles, no es de noche." },
		{ "id": &"eclipse_4", "who": "La mujer de Ekkarion", "voice": "past_woman", "body": &"noctalid", "pose": &"wave", "text": "Estoy cansada, amor. Llevo cansada la misma tarde entera. Déjala caer." },
	],
	&"mire": [
		{ "id": &"mire_1", "who": "Una niña del pantano", "voice": "past_child", "body": &"galid", "pose": &"wave", "text": "Naerun dice que si repites un nombre tres veces antes de dormir, ya no se pierde." },
		{ "id": &"mire_2", "who": "Naerun", "voice": "past_sunken", "body": &"galid", "pose": &"pickup", "text": "A este no lo ha reclamado nadie. Pues lo reclamo yo. Anota: el hombre de las botas rojas." },
		{ "id": &"mire_3", "who": "Una barquera", "voice": "past_woman", "body": &"galid", "pose": &"idle", "text": "Baja alguno, hombre. Los muertos no te lo van a agradecer. Y a los vivos no nos has mirado en un año." },
		{ "id": &"mire_4", "who": "Naerun", "voice": "past_sunken", "body": &"galid", "pose": &"sit", "text": "Ya no sé cuál de todas estas voces era la mía." },
	],
	&"peaks": [
		{ "id": &"peaks_1", "who": "Lyra de pequeña", "voice": "past_lyra", "body": &"lyra", "pose": &"wave", "text": "¡Bram, no sueltes la cuerda! Si la sueltas no te encuentro. Y si no te encuentro, me castigan." },
		{ "id": &"peaks_2", "who": "Morvath", "voice": "past_guard", "body": &"cinderforged", "pose": &"idle", "text": "Doscientos doce. Están todos. Esta noche dormid de dos en dos. Es una orden." },
		{ "id": &"peaks_3", "who": "Una presa", "voice": "past_woman", "body": &"mycelid", "pose": &"sit", "text": "Nos cosió las mangas para que nadie se levantara dormido. Le di las gracias. Le di las gracias." },
		{ "id": &"peaks_4", "who": "Morvath", "voice": "past_guard", "body": &"cinderforged", "pose": &"use", "text": "Doscientos doce. ¿Veis? No falta ninguno. Dejad de gritar, que me descuento." },
	],
	&"court": [
		{ "id": &"court_1", "who": "Maitehk", "voice": "past_vespera", "body": &"vespera", "pose": &"use", "text": "Otro vestido para el sábado. No he dormido, pero es una boda. ¿Cómo se dice que no a una boda?" },
		{ "id": &"court_2", "who": "Lyra", "voice": "past_lyra", "body": &"lyra", "pose": &"sit", "text": "Solo un corte. El más pequeño que sepas hacer. Por favor. Por favor, Maitehk." },
		{ "id": &"court_3", "who": "Maitehk", "voice": "past_vespera", "body": &"vespera", "pose": &"idle", "text": "Me han pedido que pare. Y me han pedido que siga. A los dos les he dicho que sí." },
		{ "id": &"court_4", "who": "Maitehk", "voice": "past_vespera", "body": &"vespera", "pose": &"sit", "text": "La cronista viene todas las noches a pedirme lo mismo. No la vuestra. La otra." },
	],
}


static func total() -> int:
	var sum := 0
	for place in ALL:
		sum += ALL[place].size()
	return sum


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for place in ALL:
		for memory: Dictionary in ALL[place]:
			out.append(memory.id)
	return out


static func had(profile: PlayerProfile, place: StringName) -> int:
	return ALL.get(place, []).filter(func(memory: Dictionary) -> bool: return profile.memories.has(memory.id)).size()


## Los siguientes de este lugar que le faltan, en orden.
static func waiting(profile: PlayerProfile, place: StringName) -> Array:
	return ALL.get(place, []).filter(func(memory: Dictionary) -> bool: return not profile.memories.has(memory.id)).slice(0, PER_RUN)


static func voice(memory: Dictionary) -> StringName:
	return StringName("mem_%s" % memory.id)


## Lo apunta y entrega su premio. Devuelve lo ganado; vacío si ya lo tenía.
static func keep(profile: PlayerProfile, place: StringName, memory: Dictionary) -> Dictionary:
	if profile.memories.has(memory.id):
		return {}
	profile.memories[memory.id] = 1
	var prize: Dictionary = PRIZE.duplicate()
	if had(profile, place) == ALL[place].size():
		for id in WHOLE:
			prize[id] = prize.get(id, 0) + WHOLE[id]
	for id: StringName in prize:
		EconomyManager.add(id, prize[id])
	profile.add_xp(XP)
	profile.track(&"memory")
	profile.changed.emit()
	return prize
