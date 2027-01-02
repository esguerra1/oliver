class_name Scenes
extends RefCounted
## Conversaciones de la historia. Las pinta StoryScene en la plaza, se saltan con un toque y se releen en la Crónica.
## lines: [quién, frase]. Cada frase, de 120 letras o menos. Su voz: assets/voice/scene_<id>_<número>.ogg, o la tercera casilla si ya
## existe con otro nombre (esas pueden llegar a 160).
## wake: es de la primera sesión (Awakening) y solo se ve en ella. with: la cuenta ese vecino al hablarle, no al llegar.
## cleared / rifts: se abre sola al volver de vencer esa zona o de cerrar tantas Grietas. Sin eso, la abre un capítulo (Story).

const ALL: Dictionary[StringName, Dictionary] = {
	&"prologue": { "title": "Una página en blanco", "first": true, "lines": [
		["Lyra", "Antes, cuando alguien moría, el Velo se lo llevaba. Y poco a poco se llevaba también la pena."],
		["Lyra", "Hasta aquel invierno. En todas las mesas sobraba un plato."],
		["Lyra", "Alguien no pudo soportarlo y rasgó el Velo para traer a los suyos. Y volvieron. Todos."],
		["Lyra", "Nadie les ha dicho que murieron. Los llamamos ecos. Viven su último día, y no les gusta que los molesten."],
		["Lyra", "Tú no. Tú abriste los ojos y preguntaste qué había de cenar. Ven, Caminante. Hay sopa."],
	] },
	&"first_fire": { "title": "Acero que escucha", "wake": Awakening.Stage.FORGE, "with": &"forge", "lines": [
		["Kaelen", "¿Vas a pelear con eso? Trae. El metal se acuerda de cada golpe. Si lo templas bien, pega por ti.", &"story_steel"],
	] },
	&"first_plate": { "title": "Un plato de más", "wake": Awakening.Stage.TABLE, "with": &"tavern", "lines": [
		["Mira", "Siéntate y come. Siempre sirvo un plato de más, por si vuelve alguien. Hoy has vuelto tú. Ya es un buen día.", &"story_table"],
		["Mira", "El Coloso tiene nombre: Thalorn. Era el jardinero de mi aldea. Todavía la cuida, y allí ya no queda nadie. Dile que puede parar.", &"story_grove"],
	] },
	&"after_grove": { "title": "Un plato menos", "cleared": &"grove", "lines": [
		["Mira", "Has vuelto. ¿Y Thalorn? ¿Ha dicho algo?"],
		["Mira", "«Riega las flores.» Se muere y manda regar. Sí. Ese es Thalorn."],
		["Mira", "Arrancó esta raíz con la aldea encima y la lanzó al cielo. Nosotros subimos. Él se quedó sujetando."],
		["Mira", "Hoy serviré un plato menos. No sé si llorar o brindar. Voy a brindar."],
	] },
	&"promise": { "title": "Una isla sin dueño", "wake": Awakening.Stage.LIGHT, "lines": [
		["Bram", "Junto al muelle flota una isla. No sale en ningún mapa y no recuerda a nadie. Tráeme materiales y te llevo.", &"story_drift"],
	] },
	&"after_cinder": { "title": "La puerta cerrada", "cleared": &"cinder", "lines": [
		["Kaelen", "¿Se ha apagado? ¿Ha dicho algo?"],
		["Kaelen", "Que cerré bien la puerta. Treinta inviernos creyendo que me maldijo."],
		["Tork", "Cerrar esa puerta nos salvó a todos, herrero."],
		["Kaelen", "Ya. Por eso pesa."],
	] },
	&"after_dunes": { "title": "Cuatro pueblos", "cleared": &"dunes", "lines": [
		["Vespera", "¿Qué te ha gritado?"],
		["Vespera", "Que eran miles. Miles, Lyra. ¿Cómo se pierde a miles de personas?"],
		["Lyra", "No se perdió nadie. Fueron cuatro pueblos, Vespera. Siempre fueron cuatro."],
		["Vespera", "Qué curioso, cronista. Yo no había dicho lo contrario."],
	] },
	&"after_sunken": { "title": "El que no tiene frío", "cleared": &"sunken", "lines": [
		["Bram", "El Leviatán. ¿Te ha hablado?"],
		["Bram", "A mí me habla todas las noches. Me llama por mi nombre. Desde abajo."],
		["Lyra", "Bram, está refrescando. Entra en casa."],
		["Bram", "No tengo frío, hermana. Nunca tengo frío."],
	] },
	&"first_rift": { "title": "¿A quién se parecía?", "rifts": 1, "lines": [
		["Tork", "¡Vaya cara traes! ¿Qué había ahí dentro?"],
		["Lyra", "Has oído la voz. ¿A quién se parecía?"],
		["Lyra", "No. No me lo digas. Todavía no."],
	] },
	&"after_quartz": { "title": "Lo que no vio", "cleared": &"quartz", "lines": [
		["Vespera", "¿Ha sufrido?"],
		["Vespera", "«Esto no lo vi.» Toda la vida mirando finales, y se fue con una sorpresa. Me alegro por ella."],
		["Vespera", "Pero dijo un nombre antes de caer. Y no fue el mío."],
		["Vespera", "Pregúntale a Lyra por qué."],
	] },
	&"truth": { "title": "La primera página", "lines": [
		["Lyra", "Fui yo. Yo pedí que rasgaran el Velo. El Telar lo levanté yo."],
		["Lyra", "Mi hermano se ahogó aquel invierno. Tenía diecinueve años. Y yo ya empezaba a olvidar su voz."],
		["Lyra", "Los guardianes me ayudaron. Todos echaban de menos a alguien. Y funcionó. Bram abrió los ojos."],
		["Lyra", "Y detrás de él vinieron todos los demás."],
		["Bram", "Lo sé, Lyra. Lo sé desde el primer invierno. La sopa nunca me supo a nada."],
		["Lyra", "¿Y no dijiste nada?"],
		["Bram", "Tú tampoco."],
		["Lyra", "Si el Velo se cierra, él se irá. Y tú también, Caminante. Tú moriste aquel día."],
		["Lyra", "A los demás ecos les escribí su historia, y se quedaron atrapados en ella. A ti te di una hoja en blanco."],
		["Bram", "O sea, que no eres quien fuiste. Eres lo que hagas mañana. A mí me sirve. ¿Y a ti?"],
	] },
	&"arc_one": { "title": "Páginas de sobra", "lines": [
		["Mira", "Hoy no ha temblado la Raíz. Ni una sola vez."],
		["Vespera", "Disfrútalo. Un telar no teje solo: necesita una mano."],
		["Vespera", "Y Lyra lleva treinta inviernos aquí, con nosotros. Entonces, ¿quién está tejiendo?"],
		["Lyra", "Falta una página en mi Crónica. La arranqué yo. Era un pueblo entero."],
		["Bram", "La niebla se abre al otro lado del río. Hay costas que no conozco. Buen viento hoy."],
		["Lyra", "Me sobran páginas, Caminante. Esta vez, escríbelas tú."],
	] },
	&"after_eclipse": { "title": "La tarde que cayó", "cleared": &"eclipse", "lines": [
		["Vespera", "¿Se ha hecho de noche en mi ciudad? ¿De noche de verdad?"],
		["Vespera", "Ekkarion me vendía pan. Siempre decía «hasta mañana». Ahora entiendo por qué lo decía."],
		["Kaelen", "El frenazo de ese reloj no lo forjé yo. Parar el sol no es cosa de martillo."],
		["Vespera", "Alguien le concedió lo que pidió. Y eso, herrero, es mucho peor que robárselo."],
	] },
	&"after_mire": { "title": "Los que nadie reclamó", "cleared": &"mire", "lines": [
		["Bram", "Había una tablilla con mi nombre. ¿A que sí?"],
		["Bram", "Naerun me recogió. Aquel invierno. Me llevó a cuestas y me llamó «el chico de la risa»."],
		["Lyra", "Yo no llegué a saber quién te encontró."],
		["Bram", "No preguntaste. Da igual, hermana. Alguien me sacó del agua. Ya es mucho."],
	] },
	&"after_peaks": { "title": "Doscientos doce", "cleared": &"peaks", "lines": [
		["Lyra", "Nacimos allí. La cuerda roja era para no perdernos. La trenzaba mi madre."],
		["Tork", "He visto muchas órdenes malas. «Que nadie muera solo» parecía de las buenas."],
		["Lyra", "Esa puntada la conozco. Es la misma que hay en mi Telar."],
		["Tork", "Entonces di de quién es, cronista. Con todas las letras."],
		["Lyra", "Maitehk. Se llama Maitehk. Fue ella quien cortó el Velo. Porque yo se lo pedí."],
	] },
	&"after_court": { "title": "No", "cleared": &"court", "lines": [
		["Lyra", "¿Te dijo que no? ¿A ti? ¿En voz alta?"],
		["Mira", "Mi abuela le encargó el vestido de boda. Le dio las gracias y nunca le preguntó si había comido."],
		["Lyra", "Nadie le preguntó nada. Solo le pedíamos."],
		["Vespera", "Hay algo más, Lyra. Dijo que vas todas las noches a pedirle lo mismo."],
		["Lyra", "Yo no he vuelto a verla. Desde aquel día. Ni una sola vez."],
		["Bram", "Entonces hay alguien ahí fuera con tu cara, hermana. Y todavía no ha terminado de pedir."],
	] },
}


static func voice(id: StringName, line: int) -> StringName:
	var words: Array = ALL[id].lines[line]
	return words[2] if words.size() > 2 else StringName("scene_%s_%d" % [id, line + 1])


## Si ya se ha ganado, aunque no la haya visto.
static func earned(profile: PlayerProfile, id: StringName) -> bool:
	var info := ALL[id]
	if profile.scenes.has(id) or info.get("first", false):
		return true
	if info.has("wake"):
		return profile.wake >= int(info.wake)
	if info.has("cleared"):
		return profile.cleared.has(info.cleared)
	if info.has("rifts"):
		return profile.rifts_won >= int(info.rifts)
	return Story.told(profile, id)


## La siguiente que toca ver al llegar a la plaza; vacío si no hay.
static func waiting(profile: PlayerProfile) -> StringName:
	for id in ALL:
		if ALL[id].has("with") or ALL[id].has("wake") and Awakening.whole(profile):
			continue
		if not profile.scenes.has(id) and earned(profile, id):
			return id
	return &""
