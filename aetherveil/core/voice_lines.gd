class_name VoiceLines
extends RefCounted
## Lo que dicen los personajes en voz alta. El audio de cada frase está en assets/voice/<id>.ogg y lo genera
## tools/audio/build_audio.py, que lee estos textos. La historia (Story) tiene además su voz: story_<capítulo>.

const LINES: Dictionary[StringName, String] = {
	# Jefes: al aparecer, al enfurecerse, al tumbar a alguien y al caer. «again» es el saludo cuando ya lo venciste otra vez.
	# Cada uno cree que sigue en su último día y te amenaza con lo que mejor sabe hacer.
	&"boss_grove_intro": "Otro con un hacha. De mi bosque no sale ni una rama.",
	&"boss_grove_again": "Tú me tumbaste. Las raíces vuelven a crecer.",
	&"boss_grove_rage": "¡Treinta inviernos cuidándolo! ¡Tú no lo vas a quemar!",
	&"boss_grove_kill": "Bien. Servirás de abono.",
	&"boss_grove_fall": "Riega las flores... Tienen sed.",
	&"boss_cinder_intro": "Mandé cerrar esa puerta. Ahora te quedas aquí, conmigo.",
	&"boss_cinder_again": "¿Tú otra vez? El hierro golpeado sale más duro.",
	&"boss_cinder_rage": "¡Se acabó! ¡De aquí no sales ni en cenizas!",
	&"boss_cinder_kill": "Hierro malo. Se parte al primer golpe.",
	&"boss_cinder_fall": "Dile al chico... que cerró bien la puerta.",
	&"boss_dunes_intro": "Nos borrasteis del mapa. Hoy te borro yo a ti.",
	&"boss_dunes_again": "Solo tú te acuerdas de mí. Y no te va a salvar.",
	&"boss_dunes_rage": "¡Éramos miles! ¡Di uno solo de nuestros nombres!",
	&"boss_dunes_kill": "Que te tape la arena. Nadie preguntará por ti.",
	&"boss_dunes_fall": "Dijimos que no... Solo eso. Que no.",
	&"boss_sunken_intro": "Juré que nada saldría de este mar. Tú tampoco.",
	&"boss_sunken_again": "Te me escapaste. Yo no pierdo nada dos veces.",
	&"boss_sunken_rage": "¡Tengo a todos los ahogados! ¡Solo faltas tú!",
	&"boss_sunken_kill": "Al fondo. Con los demás.",
	&"boss_sunken_fall": "Suéltalos... Ya no puedo con tantos.",
	&"boss_quartz_intro": "Te he visto morir aquí mil veces. Ninguna fue rápida.",
	&"boss_quartz_again": "Solo me ganabas en un futuro. Ya lo gastaste.",
	&"boss_quartz_rage": "¡Ahora! ¡En este segundo es cuando mueres!",
	&"boss_quartz_kill": "Justo ahí. Justo así. Te lo dije.",
	&"boss_quartz_fall": "Esto no lo vi... Lyra, ¿qué has hecho?",
	&"boss_eclipse_intro": "Baja la voz. Está dormida. Y aquí todavía no es de noche.",
	&"boss_eclipse_again": "Otra vez esta hora. Tú también has vuelto a ella.",
	&"boss_eclipse_rage": "¡Ni un minuto más! ¡El sol se queda donde está!",
	&"boss_eclipse_last": "Se apaga... No. Mírame. Mírame a mí y no al cielo.",
	&"boss_eclipse_kill": "Shh. Ya está. Ya no se te hará tarde.",
	&"boss_eclipse_fall": "Qué puesta de sol... Tenías razón, amor. Solo era eso.",
	&"boss_mire_intro": "Habla bajo. Llevo a cuestas a cuatrocientos y acaban de dormirse.",
	&"boss_mire_again": "A ti también te apunté. Te fuiste antes de que te levantara.",
	&"boss_mire_rage": "¡No los despiertes! ¡Me costó un invierno callarlos!",
	&"boss_mire_last": "¡Cabéis todos! ¡Uno más! ¡Siempre cabe uno más!",
	&"boss_mire_kill": "Sube. Yo te llevo. No pesas nada.",
	&"boss_mire_fall": "Id... Id con los vuestros. Ya sé andar solo.",
	&"boss_peaks_intro": "Doscientos trece. Alguien ha entrado sin que yo lo cuente.",
	&"boss_peaks_again": "Te faltaba volver. Aquí siempre se vuelve al recuento.",
	&"boss_peaks_rage": "¡Abrid la celda! ¡Que salgan todos a ayudarme!",
	&"boss_peaks_last": "¡Dentro! ¡Dentro se está caliente! ¡Entrad!",
	&"boss_peaks_kill": "Uno más. Cósete a ese, que tiene frío.",
	&"boss_peaks_fall": "Doscientos doce... doscientos once... Soltaos. Ya ha salido el sol.",
	&"boss_court_intro": "Todos venís a pedirme algo. Pide. Nunca he dicho que no.",
	&"boss_court_again": "Me enseñaste una palabra. Vamos a ver si te la digo a ti.",
	&"boss_court_rage": "¿Queréis mi ayuda? ¡Pues tomadla! ¡Tomadla toda!",
	&"boss_court_last": "Corté el cielo porque ella lloraba. ¿Qué no haría por ti?",
	&"boss_court_kill": "¿Querías descansar? Claro que sí.",
	&"boss_court_fall": "No... Se dice así, ¿verdad? No. Qué descanso.",
	&"ult_mycelid": "¡Que se los trague la tierra!",
	&"ult_cinderforged": "¡Ahora arden todos!",
	&"ult_galid": "¡Ni un paso más!",
	&"ult_noctalid": "¡Se os ha hecho de noche!",
	&"npc_forge_1": "¿Ese filo? Déjamelo un rato.",
	&"npc_forge_2": "Si se rompe, tráelo. Si te rompes tú, también.",
	&"npc_tavern_1": "¡Pasa, pasa! Hay sopa caliente.",
	&"npc_tavern_2": "Con hambre no se salva el mundo.",
	&"npc_bazaar_1": "Mira sin prisa. Toca sin permiso no.",
	&"npc_bazaar_2": "Para ti, precio de amigo. Casi.",
	&"npc_contracts_1": "Siéntate. ¿Qué has visto ahí fuera?",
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
