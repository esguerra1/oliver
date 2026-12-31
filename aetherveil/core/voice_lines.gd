class_name VoiceLines
extends RefCounted
## Lo que dicen los personajes en voz alta. El audio de cada frase está en assets/voice/<id>.ogg y lo genera
## tools/audio/build_audio.py, que lee estos textos. La historia (Story) tiene además su voz: story_<capítulo>.

const LINES: Dictionary[StringName, String] = {
	&"boss_grove_intro": "¿Quién despierta al bosque?",
	&"boss_grove_rage": "¡Las raíces tienen hambre!",
	&"boss_grove_fall": "Por fin... descanso.",
	&"boss_cinder_intro": "¡Mi fragua nunca se apaga!",
	&"boss_cinder_rage": "¡Arderás conmigo!",
	&"boss_cinder_fall": "El yunque... calla.",
	&"boss_dunes_intro": "La arena ya conoce tu nombre.",
	&"boss_dunes_rage": "¡Te tragaré entero!",
	&"boss_dunes_fall": "Las dunas... me olvidan.",
	&"boss_sunken_intro": "La marea te recuerda.",
	&"boss_sunken_rage": "¡Que suba el mar!",
	&"boss_sunken_fall": "El mar... me reclama.",
	&"boss_quartz_intro": "Ya he visto cómo caes.",
	&"boss_quartz_rage": "¡Mira tu final!",
	&"boss_quartz_fall": "Esto... no lo vi.",
	&"ult_mycelid": "¡Bosque, despierta!",
	&"ult_cinderforged": "¡Arde, corazón!",
	&"ult_galid": "¡Que todo se congele!",
	&"ult_noctalid": "¡El Velo te reclama!",
	&"npc_forge_1": "¿Ese filo? Déjamelo un rato.",
	&"npc_forge_2": "El metal habla. Yo solo escucho.",
	&"npc_tavern_1": "¡Pasa, pasa! Hay sopa caliente.",
	&"npc_tavern_2": "Con hambre no se salva el mundo.",
	&"npc_bazaar_1": "Mira sin prisa. Toca sin permiso no.",
	&"npc_bazaar_2": "Para ti, precio de amigo. Casi.",
	&"npc_contracts_1": "El Velo tiembla, viajero.",
	&"npc_contracts_2": "Tengo una página en blanco para ti.",
	&"npc_training_1": "¡Más rápido! El muñeco no se cansa.",
	&"npc_training_2": "¿Eso era un golpe o un saludo?",
	&"npc_travel_1": "La barca está lista. ¿Y tú?",
	&"npc_travel_2": "Buen viento hoy para la isla.",
}


static func text(id: StringName) -> String:
	return LINES.get(id, "")


## Una de las frases de ese oficio; vacío si no habla.
static func greeting(service: StringName) -> StringName:
	var id := StringName("npc_%s_%d" % [service, randi_range(1, 2)])
	return id if LINES.has(id) else &""
