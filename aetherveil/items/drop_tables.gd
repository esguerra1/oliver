class_name DropTables
extends RefCounted
## De qué color sale cada pieza de equipo según de dónde venga. Todas las probabilidades de rareza del juego están aquí.
## Lo blanco y lo azul es lo de cada día; lo dorado y lo rojo es de jefes y eventos. La tabla con la suerte ya sumada y
## lo que da una partida entera salen con tools/test/balance.gd.

## Por cada 100 piezas de Normal, sin suerte ni Eco: [común, raro, épico, corrupto, mítico].
const ODDS: Dictionary[StringName, Array] = {
	&"foe": [74.0, 24.9, 1.0, 0.07, 0.03],
	&"chest": [56.0, 41.0, 2.7, 0.2, 0.1],
	&"elite": [48.0, 47.5, 4.0, 0.35, 0.15],
	&"monolith": [34.0, 58.0, 7.3, 0.5, 0.2],
	&"golden": [0.0, 62.0, 33.0, 3.0, 2.0],
	&"boss": [0.0, 76.0, 19.0, 3.0, 2.0],
	&"rift": [0.0, 62.0, 30.0, 4.5, 3.5],
	&"craft": [60.0, 37.0, 3.0, 0.0, 0.0],
	&"craft_fine": [0.0, 88.0, 12.0, 0.0, 0.0],
	&"shop": [30.0, 58.0, 11.0, 0.7, 0.3],
}
const NAMES: Dictionary[StringName, String] = {
	&"foe": "Enemigo normal", &"chest": "Cofre básico", &"elite": "Élite o enemigo grande", &"monolith": "Monolito", &"golden": "Cofre Dorado (Ritual)",
	&"boss": "Jefe", &"rift": "Jefe de Grieta", &"craft": "Forja normal", &"craft_fine": "Forja fina", &"shop": "Escaparate",
}
## Tabla de cada categoría de enemigo (EnemyData.tier).
const OF_TIER: Array[StringName] = [&"foe", &"elite", &"monolith", &"boss"]

## Cuánto multiplica lo Épico o mejor cada nivel del Eco y cada punto de botín de la dificultad (Cataclismo: 1,5 puntos).
const ECHO: float = 0.12
const DIFFICULTY: float = 0.4
## Lo azul nota la mitad.
const RARE_SHARE: float = 0.5

## Sin mala suerte eterna: tras tantas piezas sin nada Épico, la siguiente lo es; tras tantos jefes sin nada dorado, uno lo da.
const EPIC_AFTER: int = 30
const GOLD_AFTER: int = 8
const DROUGHTS: Dictionary[StringName, int] = { &"epic": EPIC_AFTER, &"gold": GOLD_AFTER, &"echo": PetDB.ECHO_AFTER }


## Lo que multiplican la suerte, el Eco (0 a 4) y el botín de la dificultad (1, 1,5 y 2,5).
static func bonus(luck: float, echo: int, loot: float) -> float:
	return (1.0 + maxf(0.0, luck)) * (1.0 + ECHO * echo) * (1.0 + DIFFICULTY * (loot - 1.0))


## Los pesos finales de una tabla. La suma cambia: lo que sube lo bueno baja lo común.
static func weights(table: StringName, boost: float = 1.0) -> Array[float]:
	var out: Array[float] = []
	out.assign(ODDS[table])
	out[ItemDB.Rarity.RARE] *= 1.0 + (boost - 1.0) * RARE_SHARE
	for rarity in range(ItemDB.Rarity.EPIC, out.size()):
		out[rarity] *= boost
	return out


static func roll(table: StringName, boost: float = 1.0) -> ItemDB.Rarity:
	return LootManager.weighted(weights(table, boost)) as ItemDB.Rarity


## Apunta una pieza en la racha de este jugador y devuelve la rareza que le toca de verdad.
static func after_drought(droughts: Dictionary, rarity: int) -> ItemDB.Rarity:
	droughts[&"epic"] = 0 if rarity >= ItemDB.Rarity.EPIC else int(droughts.get(&"epic", 0)) + 1
	if droughts[&"epic"] < EPIC_AFTER:
		return rarity as ItemDB.Rarity
	droughts[&"epic"] = 0
	return ItemDB.Rarity.EPIC


## Un jefe vencido, con las rarezas que ha soltado. True si ya toca que una sea dorada.
static func gold_due(droughts: Dictionary, rarities: Array) -> bool:
	droughts[&"gold"] = 0 if ItemDB.Rarity.MYTHIC in rarities else int(droughts.get(&"gold", 0)) + 1
	if droughts[&"gold"] < GOLD_AFTER:
		return false
	droughts[&"gold"] = 0
	return true


## Un jefe vencido: ¿deja un Huevo de Eco? Con suerte o porque ya toca.
static func echo_due(droughts: Dictionary) -> bool:
	droughts[&"echo"] = int(droughts.get(&"echo", 0)) + 1
	if randf() >= PetDB.ECHO_CHANCE and droughts[&"echo"] < PetDB.ECHO_AFTER:
		return false
	droughts[&"echo"] = 0
	return true
