class_name BossTaunts
extends RefCounted
## Lo que escupe cada jefe en plena pelea. Regla: es una amenaza, se entiende a la primera y solo la podría decir él: habla de lo que
## hace con los muertos. Lo triste se lo guarda para cuando cae (VoiceLines «fall»).
##   taunt: entre golpes. drink: te ve curarte. low: a quien persigue le queda poca vida.
##   fury: entre golpes, en su última fase: se acabó la burla. broken: le acabas de romper la postura.
##   hit: ha acertado varias veces seguidas. flee: alguien se aleja y se queda lejos. retry: vuelves después de que te matara.

const ALL: Dictionary[StringName, Dictionary] = {
	# El bosque: entierra y espera.
	&"grove": { "taunt": ["Te enterraré vivo y dejaré que coman las raíces.", "De tu calavera saldrán buenas setas.", "Rama que partas, hueso que te parto."],
		"drink": "Riégate, riégate. Luego te arranco de cuajo.", "low": "Ya hueles a tierra removida. A tu tierra.",
		"fury": ["¡Te arrancaré los brazos y plantaré un árbol en cada hueco!", "¡Ni tumba tendrás! ¡Un tocón, y encima tu cabeza!"],
		"broken": "Una grieta. Por ahí saldrán las ramas que te ahoguen.",
		"hit": "Blando por dentro, como la fruta podrida.", "flee": "¡Huye, huye! Todos los caminos del bosque vuelven a mí.", "retry": "¿Otra vez? Aún tengo tu sangre en las raíces." },
	# La fragua: todo es material.
	&"cinder": { "taunt": ["Te voy a fundir. Con lo que quede haré clavos.", "Tu cráneo me sirve de crisol.", "¡Grita más fuerte, que el fuelle no me deja oírte!"],
		"drink": "Al rojo y luego al agua. Así es como se parte el hierro.", "low": "Ya estás blando. Un martillazo más.",
		"fury": ["¡Te clavaré al yunque por las manos!", "¡Te sacaré los dientes uno a uno para hacer remaches!"],
		"broken": "¡Buen golpe! Ese brazo me lo quedo.",
		"hit": "¿Y a eso lo llamas armadura? ¡Hojalata!", "flee": "¿Te vas? La puerta la forjé yo. Por dentro no se abre.", "retry": "Te recojo, te caliento y te vuelvo a partir." },
	# Las dunas: muchos que hablan a la vez, con hambre.
	&"dunes": { "taunt": ["Te morderemos por debajo. No sabrás cuál de nosotros.", "La arena te limpia los huesos en una noche.", "Fuimos un pueblo. Ahora somos una boca."],
		"drink": "Agua... ¡Danos esa agua! ¡Danos tu garganta!", "low": "Ya cojea. ¡Por las piernas, por las piernas!",
		"fury": ["¡Los ojos para mí! ¡No, para mí! ¡Tranquilos, tiene dos!", "¡Masticad despacio, hermanos! ¡Que dure!"],
		"broken": "¡Nos ha hecho daño! ¡A ese lo queremos vivo mientras comemos!",
		"hit": "¡Ja, ja, ja! ¿Lo habéis oído? ¡Ha crujido!", "flee": "Corre... Nosotros también corrimos. No sirvió.", "retry": "Ha vuelto. ¡Ha vuelto! Hoy comemos dos veces." },
	# El mar: ahoga sin prisa.
	&"sunken": { "taunt": ["Te llenaré los pulmones de sal.", "Los cangrejos empiezan siempre por los ojos.", "Patalea. El fondo no tiene prisa."],
		"drink": "Traga de eso ahora. Dentro de un rato tragarás mar.", "low": "Se te acaba el aire. Lo oigo desde aquí.",
		"fury": ["¡Te ataré un ancla al cuello y contaré tus burbujas!", "¡Tan hondo te voy a llevar que reventarás antes de ahogarte!"],
		"broken": "Yo sangro sal. Tú vas a sangrar de lo otro.",
		"hit": "Así, quieto. Los que no patalean se hunden mejor.", "flee": "¿Nadas hacia la orilla? Aquí no hay orilla.", "retry": "El mar te escupió. A mí no me das asco." },
	# El cristal: te cuenta tu muerte antes de que pase.
	&"quartz": { "taunt": ["Ahora esquivas a la izquierda. Ahí es donde te corto.", "Ya he visto tu calavera. Por dentro es preciosa.", "Tres latidos y sangras. Uno. Dos."],
		"drink": "También vi esa botella. Y cómo se te caía de la mano.", "low": "Este es el futuro en el que te arrodillas.",
		"fury": ["¡Deja de moverte! ¡Ya tenías que estar muerto!", "¡Te partiré en mil, y morirás en cada reflejo!"],
		"broken": "Ese golpe no estaba en ningún futuro. No habrá otro.",
		"hit": "Te avisé. Siempre te da justo ahí.", "flee": "También miré por esa puerta. Detrás mueres igual.", "retry": "Ya sé cómo acaba este intento. ¿Te lo cuento?" },
	# Ekkarion, el panadero que se creyó sol: quema, presume y se le escapa el horno.
	&"eclipse": { "taunt": ["Reyes más grandes que tú me sirven hoy de antorcha.", "¿Hueles eso? Es tu carne. Y solo he empezado.", "¡Corre! La presa sabe mejor cuando llega caliente."],
		"drink": "Bebe, gusano. Así hervirás por dentro.", "low": "Ya estás en tu punto. Un soplo más, y ceniza.",
		"fury": ["¡Te clavaré en la torre para que alumbres la plaza!", "¡Sin lengua no podrás decir que anochece!"],
		"broken": "¿Has tocado el sol? Mírate la mano. Ya humea.",
		"hit": "¿Eso era tu guardia? He amasado panes más duros.", "flee": "¿Huyes de la luz? Pobre cucaracha.", "retry": "¡Otra vez la cucaracha! Te creía ceniza." },
	# Naerun, que colecciona muertos: susurra y se los cuelga.
	&"mire": { "taunt": ["Mis ahogados ya te agarran los tobillos. ¿No los notas?", "Dime tu nombre. Lo quiero tallar en tu calavera.", "El agua negra entra por la boca. Grita, que ayuda."],
		"drink": "Bebe deprisa. Lo siguiente que tragues será barro.", "low": "Ya doblan las campanas. Hoy suenan por ti.",
		"fury": ["¡Su mandíbula! ¡Traedme su mandíbula, que me falta una!", "¡Cabéis todos en mi espalda! ¡Os romperé hasta que quepáis!"],
		"broken": "Has roto a tres de los míos. Tú ocuparás los tres sitios.",
		"hit": "Je, je... Crujes como la leña húmeda.", "flee": "Vete, vete. El pantano te traerá flotando.", "retry": "Te dejé a medio ahogar. Qué descuido el mío." },
	# Morvath, carcelero y carnicero: te mira como quien elige piezas.
	&"peaks": { "taunt": ["Quieto. Si te mueves, la costura sale torcida.", "Bonitas manos. Me las quedo.", "De aquí no se escapa nadie. Se escapan trozos."],
		"drink": "Eso, cúrate. La carne sana aguanta mejor la aguja.", "low": "Te cuelga algo. Deja, que yo tiro.",
		"fury": ["¡No me queda hilo! ¡Usaré tus tendones!", "¡Doscientos catorce! ¡Tú eres el doscientos catorce!"],
		"broken": "Se me ha soltado un preso. Ponte tú en el hueco.",
		"hit": "Uy. Eso no vuelve a crecer.", "flee": "Corre, preso. Me gusta contaros dos veces.", "retry": "Vuelves con las costuras flojas. Trae, que aprieto." },
	# Maitehk, diosa: se divierte, y eso es lo peor.
	&"court": { "taunt": ["Baila para mí. Al que se cansa le quito la cabeza.", "He matado a dioses que pegaban más fuerte que tú.", "Un hilo en cada hueso. Ya solo me queda tirar."],
		"drink": "¿Ya sangras? Si todavía no he querido hacerte daño.", "low": "Suplícame que acabe. Anda. Yo nunca digo que no.",
		"fury": ["¡Te coseré los párpados abiertos para que me veas ganar!", "¡Arrástrate! Quiero ver qué dibujo dejas en mi suelo."],
		"broken": "¿Esa sangre es mía? Qué divertido. Te va a costar la piel.",
		"hit": "¿Ya lloras? Qué adorable. Otra vez.", "flee": "¿Te vas sin despedirte? Nadie deja mi corte de una pieza.", "retry": "¿Otra vez tú? Empiezo a pensar que te gusta." },
}


## La frase y, si hay varias, la número `which`.
static func text(place: StringName, part: String, which: int = 0) -> String:
	var said: Variant = ALL.get(place, {}).get(part, "")
	return said if said is String else (said as Array)[posmod(which, (said as Array).size())]
