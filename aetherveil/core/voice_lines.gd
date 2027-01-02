class_name VoiceLines
extends RefCounted
## Lo que dicen los personajes en voz alta. El audio de cada frase está en assets/voice/<id>.ogg y lo genera
## tools/audio/build_audio.py, que lee estos textos. La historia (Story) tiene además su voz: story_<capítulo>.

const LINES: Dictionary[StringName, String] = {
	# Jefes: al aparecer, al enfurecerse, al tumbar a alguien y al caer. «again» es el saludo cuando ya lo venciste otra vez.
	# Cada uno te amenaza con lo que mejor sabe hacer, claro y sin acertijos; lo que le duele solo asoma al caer. Más, en BossTaunts.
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
	&"boss_eclipse_intro": "Arrodíllate. Te quemaré despacio, y tus huesos serán leña para mi sol.",
	&"boss_eclipse_again": "¿Vuelves? La última vez olvidé esparcir tus cenizas.",
	&"boss_eclipse_rage": "¡Arde! ¡De estas ruinas no va a salir ni tu sombra!",
	&"boss_eclipse_last": "¡Si mi sol se apaga, te arrancaré el corazón y lo encenderé con él!",
	&"boss_eclipse_kill": "Ceniza. Como todos los que me dijeron que anochecía.",
	&"boss_eclipse_fall": "Qué oscuro... Dejadme verla. Solo un minuto más.",
	&"boss_mire_intro": "Con tus huesos me haré un collar. Tu nombre colgará del último.",
	&"boss_mire_again": "Aquí tienes tu sitio en mi collar. Nunca lo llené.",
	&"boss_mire_rage": "¡Arriba, mis muertos! ¡Cuatrocientas bocas, y todas tienen hambre!",
	&"boss_mire_last": "¡Te abriré las costillas y dormirán ahí dentro!",
	&"boss_mire_kill": "Uno más al collar. Casi no pesas.",
	&"boss_mire_fall": "Bajadlos de mi espalda... Ya no recuerdo ni el mío.",
	&"boss_peaks_intro": "Llevo doscientos trece presos cosidos al cuerpo. Aún me queda sitio para tu piel.",
	&"boss_peaks_again": "Te dejaste aquí un pedazo. Vengo a por el resto.",
	&"boss_peaks_rage": "¡Abrid las celdas! ¡Arrancadle los brazos, que me hacen falta!",
	&"boss_peaks_last": "¡Te coseré la boca y gritarás por dentro, como todos ellos!",
	&"boss_peaks_kill": "Buen material. Traedme hilo.",
	&"boss_peaks_fall": "Doscientos doce... doscientos once... Salid. La puerta está abierta.",
	&"boss_court_intro": "Mil héroes me pidieron piedad. Mi trono está hecho con sus manos. Arrodíllate.",
	&"boss_court_again": "Has vuelto a mí. Qué tierno. Esta vez te mataré mirándote a los ojos.",
	&"boss_court_rage": "¡Se acabó el juego! ¡Mira bien la cara de quien te va a abrir en dos!",
	&"boss_court_last": "¡Yo corté el cielo! ¿Crees que me temblará la mano con tu garganta?",
	&"boss_court_kill": "Qué poco duráis. A mis pies, con los demás.",
	&"boss_court_fall": "No... Se decía así, ¿verdad? No. Qué descanso.",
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
