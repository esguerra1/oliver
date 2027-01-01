class_name HubTalk
extends RefCounted
## Lo que dicen los vecinos al verte volver. Cada frase se oye una vez, en orden, en cuanto pasa lo que cuenta; después vuelven a
## sus saludos de siempre (VoiceLines). Una frase nueva es otra línea aquí; su voz: assets/voice/<id>.ogg.
## after: zona vencida, escena vista, «lost» (acaba de perder), «rift» (cerró una Grieta) o vacío.

const LINES: Array[Dictionary] = [
	{ "id": &"talk_forge_1", "after": &"", "text": "Duermes poco. Se te nota en el filo." },
	{ "id": &"talk_forge_2", "after": &"lost", "text": "¿Te han tumbado? Al acero también lo tumban. Por eso es acero." },
	{ "id": &"talk_forge_3", "after": &"grove", "text": "Traes savia vieja en la hoja. No la limpies todavía." },
	{ "id": &"talk_forge_4", "after": &"cinder", "text": "Hoy encendí la fragua sin mirar la puerta. Primera vez." },
	{ "id": &"talk_forge_5", "after": &"quartz", "text": "Aquel marco lo encargó alguien con tinta en los dedos." },
	{ "id": &"talk_tavern_1", "after": &"", "text": "Bram nunca se acaba la sopa. Dice que está buenísima." },
	{ "id": &"talk_tavern_2", "after": &"lost", "text": "Vienes sin color. Siéntate, que caerse da mucha hambre." },
	{ "id": &"talk_tavern_3", "after": &"grove", "text": "Planté algo en la ventana, por Thalorn. Ha salido torcido. Le encantaría." },
	{ "id": &"talk_tavern_4", "after": &"dunes", "text": "Vespera pidió mesa para dos. Vino sola." },
	{ "id": &"talk_tavern_5", "after": &"truth", "text": "A Bram le sigo poniendo sopa. No es por él. Es por mí." },
	{ "id": &"talk_bazaar_1", "after": &"", "text": "Todo lo que vendo tuvo dueño. Yo no pregunto. Tú tampoco." },
	{ "id": &"talk_bazaar_2", "after": &"lost", "text": "Caes y la Raíz te devuelve. ¿Nunca te has preguntado por qué a ti?" },
	{ "id": &"talk_bazaar_3", "after": &"dunes", "text": "Cuatro pueblos, dice Lyra. Y mis monedas viejas tienen cinco caras." },
	{ "id": &"talk_bazaar_4", "after": &"rift", "text": "Dicen que ahí dentro te habla una voz. ¿Te cobra?" },
	{ "id": &"talk_bazaar_5", "after": &"quartz", "text": "No tengo ni idea de qué pasará mañana. Qué descanso." },
	{ "id": &"talk_contracts_1", "after": &"", "text": "Escribo lo que haces. Alguien tiene que acordarse." },
	{ "id": &"talk_contracts_2", "after": &"lost", "text": "«Cayó. Y volvió.» Me gusta esa frase. La escribo mucho." },
	{ "id": &"talk_contracts_3", "after": &"grove", "text": "Thalorn. Con hache. Quiero que quede bien escrito." },
	{ "id": &"talk_contracts_4", "after": &"sunken", "text": "¿Qué te ha dicho el Leviatán? No. Da igual. Tengo mucho que escribir." },
	{ "id": &"talk_contracts_5", "after": &"truth", "text": "Ya no me tiembla la mano al escribir. Gracias por no gritarme." },
	{ "id": &"talk_training_1", "after": &"", "text": "¡Los pies! ¡Los pies deciden antes que tú!" },
	{ "id": &"talk_training_2", "after": &"lost", "text": "¿Te ha tirado? ¡Bien! Ahora sabes cómo pega. ¡Otra vez!" },
	{ "id": &"talk_training_3", "after": &"cinder", "text": "Has visto a los de bronce. ¿Seguían en formación? Claro que sí. Claro." },
	{ "id": &"talk_training_4", "after": &"rift", "text": "De una grieta no sale nadie. Tú sales. Y silbando." },
	{ "id": &"talk_training_5", "after": &"truth", "text": "Así que ya estás muerto. ¡Pues entonces no tienes excusa! ¡En guardia!" },
	{ "id": &"talk_travel_1", "after": &"", "text": "El río no hace ruido de noche. Yo tampoco." },
	{ "id": &"talk_travel_2", "after": &"lost", "text": "Lo malo no es caerse al agua. Es que nadie te espere en la orilla." },
	{ "id": &"talk_travel_3", "after": &"grove", "text": "Lyra y yo nacimos en la nieve. Ella tirita. Yo ya no." },
	{ "id": &"talk_travel_4", "after": &"sunken", "text": "No quise acompañarte a la Fosa. Ya conozco el camino." },
	{ "id": &"talk_travel_5", "after": &"truth", "text": "¿Sabes qué echo de menos? Tener frío. Lo demás está muy bien." },
]


## La primera frase de ese oficio que aún no ha dicho y ya puede decir; vacío si no queda. Perder y volver manda sobre lo demás.
static func next(profile: PlayerProfile, service: StringName) -> Dictionary:
	var found := {}
	for line in LINES:
		if profile.said.has(line.id) or String(line.id).get_slice("_", 1) != String(service) or not _holds(profile, line.after):
			continue
		if line.after == &"lost":
			return line
		if found.is_empty():
			found = line
	return found


static func _holds(profile: PlayerProfile, after: StringName) -> bool:
	match after:
		&"": return true
		&"lost": return RunTally.beaten
		&"rift": return profile.rifts_won > 0
	return profile.scenes.has(after) if Scenes.ALL.has(after) else profile.cleared.has(after)
