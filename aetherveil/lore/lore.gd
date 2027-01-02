class_name Lore
extends RefCounted
## Lo que el mundo cuenta de sí mismo sin parar el juego: quién era cada guardián, qué fue cada enemigo antes del Desgarro y qué
## guarda cada pieza. La verdad completa, con sus secretos, está en docs/biblia.md. Una prueba exige que todo lo nuevo tenga lo suyo.

## name: el verdadero. rest: lo que se lee al vencerlo. Quien no tiene nombre también lo dice.
const GUARDIANS: Dictionary[StringName, Dictionary] = {
	&"moss_colossus": { "name": "Thalorn", "rest": "Thalorn, el jardinero, descansa" },
	&"vulcanor": { "name": "Vaelkor", "rest": "Vaelkor, el Primer Yunque, descansa" },
	&"dune_devourer": { "name": "", "rest": "Nadie recuerda su nombre. Ni él" },
	&"salt_leviathan": { "name": "Borealis", "rest": "Borealis, el que juró, descansa" },
	&"crystal_oracle": { "name": "Nyxen", "rest": "Nyxen, la que miraba, descansa" },
	&"ekkarion": { "name": "Ekkarion", "rest": "Ekkarion deja caer la tarde" },
	&"naerun": { "name": "Naerun", "rest": "Naerun suelta a los suyos, uno a uno" },
	&"morvath": { "name": "Morvath", "rest": "Morvath abre la celda y deja de contar" },
	&"maitehk": { "name": "Maitehk", "rest": "Maitehk, por fin, dijo que no" },
}
## Se lee bajo el nombre del lugar al llegar.
const PLACES: Dictionary[StringName, String] = {
	&"grove": "Alguien sigue cuidando de quien ya no está",
	&"cinder": "Alguien prefiere arder a perdonarse",
	&"dunes": "Alguien fue borrado, y busca quién fue",
	&"sunken": "Alguien no suelta ni un solo recuerdo",
	&"quartz": "Alguien mira el final para no vivir el camino",
	&"eclipse": "Alguien paró la tarde para que no acabara",
	&"mire": "Alguien carga con todos para no perder a ninguno",
	&"peaks": "Alguien prometió que nadie moriría solo",
	&"court": "Alguien nunca supo decir que no",
}
## Lo que fue cada enemigo. Se descubre en el Álbum al completar su primer paso.
const BEFORE: Dictionary[StringName, String] = {
	&"sporeling": "Semillas que los niños de la aldea soplaban para pedir deseos.",
	&"sapro_beast": "Los perros de Thalorn. Siguen guardando la linde.",
	&"thorn_shaman": "Curaba la tos con esporas. Todavía lo intenta.",
	&"frost_golem": "Un muñeco de nieve del Invierno Largo. Nadie volvió a deshacerlo.",
	&"ether_moth": "Va hacia la luz de las casas. Ya no hay casas.",
	&"ember_salamander": "Encendía los hornos cada mañana. Nadie le dijo que parase.",
	&"bronze_guard": "La compañía de Tork. Su última orden fue «no retroceder».",
	&"magma_golem": "Empujaba vagonetas. Prometió no parar hasta reventar.",
	&"dune_scorpion": "Vigilaba las puertas de una ciudad. No recuerda cuál.",
	&"sand_djinn": "Un pregonero. Grita un nombre que la arena ya se comió.",
	&"sand_worm": "Cavaba los pozos. Sigue buscando agua.",
	&"coral_sentinel": "Un faro. Avisa a barcos que se hundieron hace treinta inviernos.",
	&"ether_medusa": "Farolillos que se echaban al mar, uno por cada ahogado.",
	&"quartz_scorpion": "Arena que miró demasiado tiempo al cielo.",
	&"prism_golem": "Las lentes de Nyxen. Aún enfocan.",
	&"glass_wasp": "Cada una es un mañana que Nyxen descartó.",
	&"sun_beetle": "Movía el reloj del observatorio. Cree que llega tarde.",
	&"dusk_hound": "Dormía en un portal. La casa ya no está; él sigue guardando la puerta.",
	&"gnomon_guard": "Daba la hora en la plaza. El sol se paró y nadie le dijo que podía irse.",
	&"dawnless_lamplighter": "Encendía la calle al anochecer. Lleva una vida entera esperando a que anochezca.",
	&"blind_astronomer": "Miró el eclipse y no apartó la vista. Dice que todavía lo ve.",
	&"reed_heron": "Las garzas que anunciaban barca. Ahora clavan el pico en todo lo que llega.",
	&"wax_drowned": "Se echó al agua con una vela para buscar a su marido. La vela sigue encendida.",
	&"ferryman": "Cruzaba gratis a quien no tenía monedas. Lleva treinta inviernos buscando la otra orilla.",
	&"name_choir": "Cantaban en los entierros. Se les mezclaron las caras, pero no las voces.",
	&"bound_ones": "Dos vecinos que se daban calor. Alguien los cosió para que no se soltaran.",
	&"bell_warden": "Tocaba la campana para contar a los presos. Dentro todavía hay uno.",
	&"seamstress": "Hacía mantas para todo el pueblo. Una noche se le acabó la lana.",
	&"snow_lure": "Un farol que guiaba a los perdidos. Aprendió que los perdidos siempre se acercan.",
	&"vow_twin": "Dos hermanas pidieron no separarse nunca. Ella dijo que sí.",
	&"fencer": "Pidió no perder ningún duelo. Ya no queda nadie que quiera pelear con él.",
	&"chandelier": "Pidió que su hijo no tuviera miedo a la oscuridad. Ahora es la luz.",
	&"signing_hand": "Pidió que todas las promesas se cumplieran. Las redacta ella.",
	&"patchling": "Un muñeco remendado tantas veces que ya nadie sabe qué niño lo pidió.",
	&"thread_spindle": "Cada vuelta es un sí. Gira muy deprisa.",
	&"ekkarion": "Su mujer se moría al caer la tarde. Le pidió a Maitehk que la tarde no cayera. Y la tarde no cayó.",
	&"naerun": "Enterraba a los que nadie reclamaba. Pidió una espalda más ancha para no dejar a ninguno.",
	&"morvath": "Carcelero de las Cumbres. El frío mataba a los que dormían solos. Pidió aguja e hilo.",
	&"maitehk": "Cosía vestidos de boda y mortajas para los cinco pueblos. Lyra le pidió un corte. Uno solo.",
	&"moss_colossus": "Thalorn sostuvo el bosque con los brazos para que su gente subiera al cielo. No sabe que lo logró.",
	&"vulcanor": "Vaelkor forjó el marco del Telar sin preguntar para qué. Después se encerró con el fuego.",
	&"dune_devourer": "«          » No es un error: su nombre no está escrito en ninguna parte.",
	&"salt_leviathan": "Borealis juró guardar cada recuerdo que le confiaran. Pesaban tanto que se hundió con ellos.",
	&"crystal_oracle": "Nyxen vio mil finales buscando uno sin dolor. Se olvidó de bajar a cenar.",
}
## Una línea por pieza, por su id de ItemDB.ITEMS.
const ITEMS: Dictionary[StringName, String] = {
	&"lineage": "Te reconoció la mano antes que tú a ella.",
	&"scythe": "Servía para segar trigo. Recuerda el verano.",
	&"axe": "Abrió los cimientos de una aldea. Y luego las tumbas.",
	&"staff": "Nyxen leía con él. Tiene marcas de dientes.",
	&"gauntlets": "El relámpago es de alguien que quiso reanimar a su hijo.",
	&"chest_plain": "Lleva un nombre cosido por dentro. No es el tuyo.",
	&"chest_bark": "Si te quedas quieto, echa brotes.",
	&"chest_ash": "Por dentro está fría. Nadie sabe por qué.",
	&"chest_salt": "Cada grano fue una lágrima. Pesa menos de lo que crees.",
	&"chest_sand": "Hay un escudo bordado. La arena se comió el dibujo.",
	&"chest_quartz": "Te reflejas dentro un instante antes de moverte.",
	&"cape_plain": "Abrigó a tres hermanos. Por turnos.",
	&"cape_bark": "Thalorn tapaba con ella los esquejes cuando helaba.",
	&"cape_ash": "Huele a cena quemada y a risas.",
	&"cape_salt": "Nunca termina de secarse.",
	&"cape_sand": "Cubría la cara de quienes cruzaban las Dunas. ¿De quiénes?",
	&"cape_quartz": "Suena como copas en una mesa a la que no bajaron todos.",
	&"nexus_plain": "Era un juguete. Aún da vueltas si nadie mira.",
	&"nexus_bark": "Un deseo de niño, guardado en una semilla.",
	&"nexus_ash": "Late. Más deprisa cerca de una puerta cerrada.",
	&"nexus_salt": "Acércalo al oído. No es el mar.",
	&"nexus_sand": "Cuatro rayos grabados y el hueco de un quinto.",
	&"nexus_quartz": "Marca la hora exacta de un día que no llegó.",
	&"nexus_prism": "Un trozo de Velo. A través de él, todo duele un poco menos.",
	&"chest_dawn": "Nyxen la encargó para el día en que se equivocara.",
	&"cape_dawn": "La luz que lleva es de mañana. De mañana mismo.",
	&"chest_veil": "Kaelen la cose con hilo que no compra a nadie.",
	&"cape_veil": "Una pluma por cada vez que alguien volvió.",
	&"nexus_magnet": "Las cosas perdidas quieren que las encuentren.",
	&"nexus_phoenix": "Dicen que hubo un pájaro. Dicen que eras tú.",
	&"nexus_sage": "El tintero de una cronista. Está casi vacío.",
	&"chest_eclipse": "El girasol del pecho gira solo. Siempre hacia quien se va.",
	&"cape_eclipse": "Del farolero que esperaba la noche. Huele a aceite sin usar.",
	&"nexus_eclipse": "Marca la hora en que alguien cogió una mano. Dos veces al día acierta.",
	&"needle_eclipse": "Fue el reloj de una ciudad. Ahora señala a quien la sostiene.",
	&"chest_mire": "Cada tablilla es un nombre. Te sabes tres sin haberlos leído.",
	&"cape_mire": "Por dentro sigue seca. Alguien la tejió para no mojarse al llorar.",
	&"nexus_mire": "Suena bajo el agua. Arriba solo la oyes tú.",
	&"sickle_mire": "Segaba los juncos que se enredaban en las barcas. Y en la gente.",
	&"chest_peaks": "Las puntadas no son del mismo hilo. Ni de la misma mano.",
	&"cape_peaks": "El otro extremo de la cuerda está atado a algo. Tira de vez en cuando.",
	&"nexus_peaks": "No es tuyo. Él tampoco lo sabe.",
	&"axe_peaks": "Abre cualquier puerta. Nunca la usó para eso.",
	&"chest_court": "Se rompió siete veces. El oro es lo que queda de cada perdón.",
	&"cape_court": "Una pluma por cada favor concedido. Pesan.",
	&"nexus_court": "Te mira como si fueras a pedirle algo.",
	&"thimble_court": "Para coser sin pincharse. Llegaron tarde.",
}
## La voz de las Grietas. Es la tuya: se oye con la voz de tu raza (voice_<raza>_<número>).
const VOICE: Array[String] = [
	"¿Me oyes? No te asustes. Soy yo.",
	"Aquí hay días que no son tuyos. No te los quedes.",
	"Tuviste un nombre antes de este. ¿Lo quieres?",
	"Ella no te lo ha contado todo.",
	"Cuando llegues al Telar, no me escuches.",
]


static func before(id: StringName) -> String:
	return BEFORE.get(id, "")


static func item(id: StringName) -> String:
	return ITEMS.get(id, GearPieces.tale(id))


static func rest(boss: StringName) -> String:
	return GUARDIANS.get(boss, {}).get("rest", "")


## La frase que toca según las Grietas cerradas, y su audio.
static func voice_line(profile: PlayerProfile) -> Array:
	var i := profile.rifts_won % VOICE.size()
	return [VOICE[i], StringName("voice_%s_%d" % [profile.race, i + 1])]
