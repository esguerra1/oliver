class_name Decor
extends RefCounted
## Adornos de la isla: en qué gastar el ámbar para siempre. No dan fuerza; cuentan de dónde vienes. Los de una zona los vende Bram
## cuando ya has liberado a su guardián. Cada uno se compra una vez; ponerlo, moverlo y guardarlo es gratis (HomeEditor).
## where: dónde va; sin él, al prado. slots: huecos que suma al cofre.

## Rincones libres del prado (tools/world/build_island.py).
const SPOTS: Array[Vector2] = [
	Vector2(-232, -160), Vector2(20, -230), Vector2(-250, 40), Vector2(-100, 30), Vector2(80, 66), Vector2(160, 110), Vector2(560, 80), Vector2(630, 150),
	Vector2(-330, -290), Vector2(-620, -60), Vector2(-500, 180), Vector2(200, 300),
]
## Lo que cabe en cada rincón: fuera, todo es prado; dentro, alfombra, pared y suelo. Una casa mayor abre más rincones (OPEN).
const MEADOW: Array[StringName] = [&"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &""]
const ROOM: Array[StringName] = [&"rug", &"wall", &"floor", &"wall", &"floor", &"floor", &"floor", &"wall", &"floor", &"floor", &"rug", &"floor", &"wall", &"floor", &"floor", &"floor", &"wall", &"floor", &"floor", &"floor"]
const OPEN: Array[int] = [0, 5, 11, 20]
## Dónde caen los primeros en cada nivel de la cabaña, desde el centro del suelo; los demás buscan sitio solos.
const ROOM_SPOTS: Array[Array] = [
	[Vector2(0, 8), Vector2(78, -76), Vector2(62, 30)],
	[Vector2(0, 0), Vector2(-80, -106), Vector2(-88, 2), Vector2(80, -106), Vector2(72, 2)],
	[Vector2(0, 14), Vector2(-80, -122), Vector2(-88, 20), Vector2(80, -122), Vector2(88, 20), Vector2(-80, -84), Vector2(80, -84)],
]
## Huecos que pueden llegar a sumar los arcones.
const MOST_SLOTS: int = 25
## needs: el sello que hay que tener.
const ALL: Dictionary[StringName, Dictionary] = {
	&"mushroom_big": { "name": "Corro de setas", "price": 500, "needs": &"" },
	&"campfire": { "name": "Hoguera", "price": 900, "needs": &"" },
	&"tree_violet": { "name": "Árbol violeta", "price": 1400, "needs": &"" },
	&"tree_coral": { "name": "Árbol de coral", "price": 1800, "needs": &"grove" },
	&"shrine_spore": { "name": "Altar de esporas", "price": 2600, "needs": &"grove" },
	&"brazier": { "name": "Brasero de la Fragua", "price": 2400, "needs": &"cinder" },
	&"weapon_rack": { "name": "Armero", "price": 3600, "needs": &"cinder" },
	&"palm": { "name": "Palmera", "price": 3000, "needs": &"dunes" },
	&"pearl_lamp": { "name": "Farol de perla", "price": 3800, "needs": &"sunken" },
	&"coral_gold": { "name": "Coral dorado", "price": 5200, "needs": &"sunken" },
	&"spire_violet": { "name": "Aguja de amatista", "price": 5500, "needs": &"quartz" },
	&"telescope": { "name": "Telescopio de Nyxen", "price": 7500, "needs": &"quartz" },
	&"sunflowers": { "name": "Girasoles", "price": 4200, "needs": &"eclipse" },
	&"sundial": { "name": "Reloj sin hora", "price": 9500, "needs": &"eclipse" },
	&"name_post": { "name": "Poste de los nombres", "price": 7000, "needs": &"mire" },
	&"mire_bell": { "name": "Campana del pantano", "price": 12000, "needs": &"mire" },
	&"snow_pine_a": { "name": "Pino nevado", "price": 8500, "needs": &"peaks" },
	&"ice_cluster": { "name": "Hielo eterno", "price": 11000, "needs": &"peaks" },
	&"kintsugi_column": { "name": "Columna remendada", "price": 16000, "needs": &"court" },
	&"veiled_statue": { "name": "La que nunca dijo que no", "price": 24000, "needs": &"court" },
	&"hay": { "name": "Balas de heno", "price": 700, "needs": &"" },
	&"pumpkins": { "name": "Calabazas", "price": 1100, "needs": &"" },
	&"rug_leaf": { "name": "Alfombra de hojas", "price": 900, "needs": &"", "where": &"rug" },
	&"rug_ember": { "name": "Alfombra de la Fragua", "price": 2800, "needs": &"cinder", "where": &"rug" },
	&"rug_moon": { "name": "Alfombra de luna", "price": 6500, "needs": &"quartz", "where": &"rug" },
	&"wall_horns": { "name": "Cornamenta", "price": 1300, "needs": &"", "where": &"wall" },
	&"wall_map": { "name": "Mapa del Velo", "price": 2400, "needs": &"dunes", "where": &"wall" },
	&"wall_banner": { "name": "Estandarte del Velo", "price": 4800, "needs": &"eclipse", "where": &"wall" },
	&"arcon": { "name": "Arcón de roble", "price": 1600, "needs": &"", "where": &"floor", "slots": 10 },
	&"arcon_gold": { "name": "Arcón dorado", "price": 9000, "needs": &"sunken", "where": &"floor", "slots": 15 },
	&"armchair": { "name": "Butaca junto al fuego", "price": 1500, "needs": &"", "where": &"floor" },
	&"globe": { "name": "Globo del mundo", "price": 3400, "needs": &"dunes", "where": &"floor" },
	&"fish_tank": { "name": "Pecera", "price": 4400, "needs": &"sunken", "where": &"floor" },
	&"game_table": { "name": "Mesa de juego", "price": 2600, "needs": &"grove", "where": &"floor" },
}


static func kind(id: StringName) -> StringName:
	return ALL[id].get("where", &"")


## Huecos de cofre que suma lo puesto.
static func slots(placed: Array[String]) -> int:
	return placed.reduce(func(sum: int, id: String) -> int: return sum + (int(ALL[StringName(id)].get("slots", 0)) if id != "" else 0), 0)


static func open(profile: PlayerProfile, id: StringName) -> bool:
	return ALL[id].needs == &"" or profile.cleared.has(ALL[id].needs)


## Qué falta para poder comprarlo; vacío si nada.
static func lock(profile: PlayerProfile, id: StringName) -> String:
	return "" if open(profile, id) else "Libera antes a %s" % String(Biomes.ALL[ALL[id].needs].boss_name).get_slice(",", 0)


static func picture(id: StringName) -> Texture2D:
	return load(WorldProp.FOLDER % id)


## Lo puesto en cada rincón, venga del disco o de un amigo: solo lo que existe, donde cabe y una vez cada cosa.
static func read(raw: Variant, spots: Array[StringName] = MEADOW) -> Array[String]:
	var out: Array[String] = []
	out.resize(spots.size())
	out.fill("")
	if raw is Array:
		for i in mini((raw as Array).size(), spots.size()):
			var id := str(raw[i])
			if ALL.has(StringName(id)) and id not in out and kind(StringName(id)) == spots[i]:
				out[i] = id
	return out
