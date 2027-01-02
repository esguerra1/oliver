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
const MEADOW: Array[StringName] = [&"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &"", &""]
const ROOM: Array[StringName] = [&"rug", &"wall", &"floor", &"wall", &"floor", &"floor", &"floor", &"wall", &"floor", &"floor", &"rug", &"floor", &"wall", &"floor", &"floor", &"wall", &"floor", &"floor", &"wall", &"floor", &"floor", &"rug", &"wall", &"floor", &"floor", &"floor", &"wall", &"floor", &"floor", &"floor"]
const OPEN: Array[int] = [0, 6, 15, 30]
## Dónde caen los primeros en cada nivel de la cabaña, desde el centro del suelo; los demás buscan sitio solos.
const ROOM_SPOTS: Array[Array] = [
	[Vector2(0, 8), Vector2(78, -76), Vector2(62, 30)],
	[Vector2(0, 0), Vector2(-80, -106), Vector2(-88, 2), Vector2(80, -106), Vector2(72, 2)],
	[Vector2(0, 14), Vector2(-80, -122), Vector2(-88, 20), Vector2(80, -122), Vector2(88, 20), Vector2(-80, -84), Vector2(80, -84)],
]
## Huecos que pueden llegar a sumar los arcones.
const MOST_SLOTS: int = 25
## Cuántos iguales se pueden tener: bancos, flores, faroles... Los arcones, uno de cada.
const COPIES: int = 8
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
	&"flowers_pink": { "name": "Mata rosa", "price": 150, "needs": &"" },
	&"flowers_gold": { "name": "Mata dorada", "price": 150, "needs": &"" },
	&"flowers_blue": { "name": "Mata azul", "price": 150, "needs": &"" },
	&"flowers_white": { "name": "Mata blanca", "price": 150, "needs": &"" },
	&"bush_berry": { "name": "Zarzamora", "price": 350, "needs": &"" },
	&"bush_round": { "name": "Seto redondo", "price": 350, "needs": &"" },
	&"hedge": { "name": "Seto", "price": 500, "needs": &"" },
	&"bench": { "name": "Banco", "price": 900, "needs": &"" },
	&"tree_round": { "name": "Árbol frondoso", "price": 1000, "needs": &"" },
	&"tree_apple": { "name": "Manzano", "price": 1400, "needs": &"" },
	&"tree_plum": { "name": "Ciruelo", "price": 1400, "needs": &"" },
	&"street_lamp": { "name": "Farola", "price": 1200, "needs": &"" },
	&"planter_bed": { "name": "Jardinera", "price": 1000, "needs": &"" },
	&"topiary": { "name": "Arbolito podado", "price": 1500, "needs": &"" },
	&"target": { "name": "Diana", "price": 800, "needs": &"" },
	&"tavern_table": { "name": "Mesa de taberna", "price": 1700, "needs": &"" },
	&"wagon": { "name": "Carro", "price": 2000, "needs": &"" },
	&"beehive": { "name": "Colmena", "price": 1300, "needs": &"" },
	&"scarecrow": { "name": "Espantapájaros", "price": 1100, "needs": &"" },
	&"bird_bath": { "name": "Bebedero de pájaros", "price": 1600, "needs": &"" },
	&"swing": { "name": "Columpio", "price": 2800, "needs": &"" },
	&"dovecote": { "name": "Palomar", "price": 2400, "needs": &"" },
	&"rose_arch": { "name": "Arco de rosas", "price": 3600, "needs": &"" },
	&"fountain_small": { "name": "Fuente de dos tazas", "price": 7800, "needs": &"" },
	&"wisteria": { "name": "Glicinia", "price": 2600, "needs": &"grove" },
	&"totem": { "name": "Tótem de guardianes", "price": 5200, "needs": &"grove" },
	&"stone_lantern": { "name": "Farol de piedra", "price": 2200, "needs": &"dunes" },
	&"koi_pond": { "name": "Estanque de peces", "price": 9000, "needs": &"sunken" },
	&"crystal_cyan": { "name": "Cristal de éter", "price": 3400, "needs": &"quartz" },
	&"banner_post": { "name": "Pendón", "price": 2600, "needs": &"eclipse" },
	&"statue": { "name": "Estatua del Velo", "price": 9500, "needs": &"eclipse" },
	&"willow": { "name": "Sauce", "price": 5000, "needs": &"mire" },
	&"snow_golem": { "name": "Muñeco de nieve", "price": 4800, "needs": &"peaks" },
	&"nightstand": { "name": "Mesilla con vela", "price": 650, "needs": &"", "where": &"floor" },
	&"pet_bed": { "name": "Cesta de mascota", "price": 700, "needs": &"", "where": &"floor" },
	&"tea_table": { "name": "Mesita de té", "price": 2200, "needs": &"", "where": &"floor" },
	&"desk": { "name": "Escritorio", "price": 2400, "needs": &"", "where": &"floor" },
	&"bookshelf": { "name": "Librería", "price": 2600, "needs": &"", "where": &"floor" },
	&"wardrobe": { "name": "Ropero", "price": 2400, "needs": &"", "where": &"floor" },
	&"floor_lamp": { "name": "Lámpara de pie", "price": 1800, "needs": &"", "where": &"floor" },
	&"kegs": { "name": "Toneles", "price": 1700, "needs": &"", "where": &"floor" },
	&"sofa": { "name": "Sofá", "price": 3200, "needs": &"", "where": &"floor" },
	&"plant": { "name": "Maceta", "price": 450, "needs": &"", "where": &"floor" },
	&"easel": { "name": "Caballete", "price": 1500, "needs": &"", "where": &"floor" },
	&"candles_a": { "name": "Velas", "price": 600, "needs": &"", "where": &"floor" },
	&"bonsai": { "name": "Bonsái", "price": 2800, "needs": &"", "where": &"floor" },
	&"potion_shelf": { "name": "Estante de pociones", "price": 3400, "needs": &"grove", "where": &"floor" },
	&"clock_tall": { "name": "Reloj de pie", "price": 5200, "needs": &"dunes", "where": &"floor" },
	&"harp": { "name": "Arpa dorada", "price": 14000, "needs": &"sunken", "where": &"floor" },
	&"mirror": { "name": "Espejo del Velo", "price": 6800, "needs": &"quartz", "where": &"floor" },
	&"piano": { "name": "Piano", "price": 12000, "needs": &"eclipse", "where": &"floor" },
	&"cauldron": { "name": "Caldero", "price": 3800, "needs": &"mire", "where": &"floor" },
	&"vase": { "name": "Jarrón remendado", "price": 6000, "needs": &"court", "where": &"floor" },
	&"bust": { "name": "Busto sin nombre", "price": 9000, "needs": &"court", "where": &"floor" },
	&"screen": { "name": "Biombo del mar", "price": 8200, "needs": &"court", "where": &"floor" },
	&"wall_shelf": { "name": "Balda", "price": 1400, "needs": &"", "where": &"wall" },
	&"wall_clock": { "name": "Cuco", "price": 1900, "needs": &"", "where": &"wall" },
	&"wall_portrait": { "name": "Retrato sin cara", "price": 3000, "needs": &"", "where": &"wall" },
	&"wall_mirror": { "name": "Espejo de sol", "price": 4200, "needs": &"dunes", "where": &"wall" },
	&"wall_tapestry": { "name": "Tapiz del árbol", "price": 5400, "needs": &"grove", "where": &"wall" },
	&"wall_swords": { "name": "Blasón", "price": 4600, "needs": &"cinder", "where": &"wall" },
	&"wall_marine": { "name": "Marina", "price": 3600, "needs": &"sunken", "where": &"wall" },
	&"rug_sun": { "name": "Alfombra del desierto", "price": 1800, "needs": &"dunes", "where": &"rug" },
	&"rug_tide": { "name": "Alfombra de marea", "price": 3200, "needs": &"sunken", "where": &"rug" },
	&"rug_rose": { "name": "Alfombra de rosas", "price": 2400, "needs": &"", "where": &"rug" },
	&"rug_star": { "name": "Alfombra de medianoche", "price": 8800, "needs": &"eclipse", "where": &"rug" },
}


static func kind(id: StringName) -> StringName:
	return ALL[id].get("where", &"")


## Huecos de cofre que suma lo puesto.
static func slots(placed: Array[String]) -> int:
	return placed.reduce(func(sum: int, id: String) -> int: return sum + (int(ALL[StringName(id)].get("slots", 0)) if id != "" else 0), 0)


## Cuántos iguales puede tener alguien.
static func most(id: StringName) -> int:
	return 1 if ALL[id].has("slots") else COPIES


## Quita lo puesto que no se tiene.
static func keep_owned(placed: Array[String], owned: Array[StringName]) -> void:
	for i in placed.size():
		if placed[i] != "" and placed.count(placed[i]) > owned.count(StringName(placed[i])):
			placed[i] = ""


static func open(profile: PlayerProfile, id: StringName) -> bool:
	return ALL[id].needs == &"" or profile.cleared.has(ALL[id].needs)


## Qué falta para poder comprarlo; vacío si nada.
static func lock(profile: PlayerProfile, id: StringName) -> String:
	return "" if open(profile, id) else "Libera antes a %s" % String(Biomes.ALL[ALL[id].needs].boss_name).get_slice(",", 0)


static func picture(id: StringName) -> Texture2D:
	return load(WorldProp.FOLDER % id)


## Lo puesto en cada rincón, venga del disco o de un amigo: solo lo que existe, donde cabe y sin pasarse de copias.
static func read(raw: Variant, spots: Array[StringName] = MEADOW) -> Array[String]:
	var out: Array[String] = []
	out.resize(spots.size())
	out.fill("")
	if raw is Array:
		for i in mini((raw as Array).size(), spots.size()):
			var id := str(raw[i])
			if ALL.has(StringName(id)) and out.count(id) < most(StringName(id)) and kind(StringName(id)) == spots[i]:
				out[i] = id
	return out
