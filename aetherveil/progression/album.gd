class_name Album
extends RefCounted
## Álbum del viajero: a quién ha vencido y qué piezas ha tenido. Cada página se completa en tres pasos y cada paso se paga
## solo, sin ir a cobrarlo. En la partida solo hay PlayerProfile.defeated (veces) y .found (mejor rareza + 1).

const STEPS: Array[int] = [10, 50, 200]
const BOSS_STEPS: Array[int] = [1, 5, 15]
const PRIZES: Array[Dictionary] = [{ &"ambar_savia": 60 }, { &"fragmentos_cromaticos": 4 }, { &"fragmentos_cromaticos": 10 }]
const BOSS_PRIZES: Array[Dictionary] = [{ &"lagrimas_eter": 15 }, { &"fragmentos_cromaticos": 8 }, { &"fragmentos_cromaticos": 20 }]
## Retratos de tools/characters/build_album.py, en el orden de EnemyData.DB.
const SHEET: Texture2D = preload("res://assets/ui/album.png")
const CELL: int = 48
const COLUMNS: int = 8

## Cómo se le gana a cada uno.
const NOTES: Dictionary[StringName, String] = {
	&"sporeling": "Salta sobre ti. Da un paso al lado cuando se encoja y pégale al caer.",
	&"sapro_beast": "De lejos embiste en línea recta: esquiva hacia un lado, nunca hacia atrás.",
	&"thorn_shaman": "Huye y lanza esporas. Ve a por él primero: de cerca apenas se defiende.",
	&"frost_golem": "Lento y duro. Pega dos veces, sal del círculo y vuelve.",
	&"ether_moth": "Vuela y cae en picado. Poca vida: un buen golpe basta.",
	&"ember_salamander": "Escupe lava en línea. Muévete en curva a su alrededor.",
	&"bronze_guard": "Por delante no le duele. Rodéalo o espera a que ataque.",
	&"magma_golem": "Estalla al morir. Dale el último golpe y aléjate.",
	&"dune_scorpion": "Si levanta la cola, va a clavarla al frente. Quédate a un costado.",
	&"sand_djinn": "Lanza arena desde lejos. Acorta la distancia con la esquiva.",
	&"sand_worm": "Bajo tierra no recibe daño. Al salir se queda quieto: es tu momento.",
	&"coral_sentinel": "Sus rayos salen en cruz. Colócate en diagonal.",
	&"ether_medusa": "Su descarga aturde. Cuando brille, aléjate un paso.",
	&"quartz_scorpion": "Embiste a ciegas. Ponte delante de un muro y deja que choque.",
	&"prism_golem": "Sus rayos rebotan en las paredes. Pelea en campo abierto.",
	&"glass_wasp": "Muy rápida y muy frágil. Espera su picada y responde.",
	&"sun_beetle": "Rueda, rebota y estalla al morir. Golpea cuando se detenga.",
	&"dusk_hound": "Va en jauría y salta recto. Esquiva hacia un lado y pégale al aterrizar.",
	&"gnomon_guard": "Su disco lo cubre por delante. Rodéalo o espera a que clave la aguja.",
	&"dawnless_lamplighter": "Siembra fuego donde pisas. No te pares y ve a por él primero.",
	&"blind_astronomer": "Sus tres rayos se abren en abanico. De cerca caben entre uno y otro.",
	&"reed_heron": "Da un paso atrás antes de clavar. Muévete de lado y se quedará con el pico en el barro.",
	&"wax_drowned": "Se levanta una vez más. Guarda un golpe para cuando vuelva.",
	&"ferryman": "Su remo barre muy ancho. Entra justo después, cuando lo apoya.",
	&"name_choir": "Canta para curar a los suyos. Hazlo callar antes que a nadie.",
	&"bound_ones": "Al caer se parten en dos, y los dos siguen. Deja sitio detrás de ti.",
	&"bell_warden": "Golpea la campana y luego el suelo. Aléjate al primer tañido.",
	&"seamstress": "Cose a los caídos y los levanta. Ve a por ella primero.",
	&"snow_lure": "Si una luz pide ayuda en la nieve, no te acerques de frente.",
	&"vow_twin": "Las dos tienen que caer casi a la vez; si no, una levanta a la otra.",
	&"fencer": "Marca el golpe y espera a que esquives. Esquiva tarde.",
	&"chandelier": "Está colgado: pégale al hilo cuando baje y caerá entero.",
	&"signing_hand": "Lo que firma en el suelo se cumple. No te quedes encima.",
	&"patchling": "Solo es débil; en grupo te rodean. No dejes que te cierren el paso.",
	&"thread_spindle": "Mientras giran, ella se cose. Cortadlos a la vez.",
	&"ekkarion": "Las columnas dan sombra: guárdalas para cuando el sol lo llene todo.",
	&"naerun": "Mira el agua: el reflejo pega antes que él.",
	&"morvath": "Los brazos se cortan uno a uno. Cada brazo menos es un golpe menos.",
	&"maitehk": "No la golpees mientras baila: se cura con lo que acierta. Espera al tercer compás.",
	&"moss_colossus": "Salta lejos cuando golpee el suelo con los dos brazos.",
	&"vulcanor": "Cruza los anillos de fuego esquivando hacia él, no hacia fuera.",
	&"dune_devourer": "Mira el suelo: la arena tiembla donde va a salir.",
	&"crystal_oracle": "No se mueve. Aprende el ritmo de sus rayos y pega entre uno y otro.",
	&"salt_leviathan": "Tras embestir queda cansado: guarda ahí tu Ultimate.",
}


static func is_boss(id: StringName) -> bool:
	return EnemyData.DB[id].tier >= 3


static func steps(id: StringName) -> Array[int]:
	return BOSS_STEPS if is_boss(id) else STEPS


static func prizes(id: StringName) -> Array[Dictionary]:
	return BOSS_PRIZES if is_boss(id) else PRIZES


## Pasos ya completados (0 a 3).
static func stars(profile: PlayerProfile, id: StringName) -> int:
	var times: int = profile.defeated.get(id, 0)
	return steps(id).filter(func(need: int) -> bool: return times >= need).size()


## Apunta una victoria y, si con ella se completa un paso, entrega su premio y lo anuncia (PlayerProfile.album_step).
static func note(profile: PlayerProfile, id: StringName) -> void:
	var times: int = profile.defeated.get(id, 0) + 1
	profile.defeated[id] = times
	var step := steps(id).find(times)
	if step < 0:
		return
	var prize := prizes(id)[step]
	for coin: StringName in prize:
		EconomyManager.add(coin, prize[coin])
	profile.album_step.emit(id, prize)


static func note_item(profile: PlayerProfile, item: ItemInstance) -> void:
	profile.found[item.base_id] = maxi(profile.found.get(item.base_id, 0), int(item.rarity) + 1)


## Los enemigos primero y los jefes al final.
static func creatures() -> Array[StringName]:
	var ids: Array[StringName] = []
	for boss: bool in [false, true]:
		for id in EnemyData.DB:
			if is_boss(id) == boss:
				ids.append(id)
	return ids


static func portrait(id: StringName) -> Texture2D:
	var at := EnemyData.DB.keys().find(id)
	var cut := AtlasTexture.new()
	cut.atlas = SHEET
	@warning_ignore("integer_division")
	cut.region = Rect2(at % COLUMNS * CELL, at / COLUMNS * CELL, CELL, CELL)
	return cut
