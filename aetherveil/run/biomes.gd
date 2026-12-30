class_name Biomes
extends RefCounted
## Catálogo de incursiones. Una nueva es otra entrada aquí más su mapa (tools/world/build_grove.py): RunDirector, el
## selector del Portal, el botín y el clima leen todo de este diccionario.

## Dificultad: nombre, color, y por cuánto se multiplican vida, daño y botín.
const DIFFICULTIES: Array[Dictionary] = [
	{ "name": "Normal", "color": Color("#8df0a0"), "health": 1.0, "damage": 1.0, "loot": 1.0 },
	{ "name": "Corrupto", "color": Color("#b968ec"), "health": 1.45, "damage": 1.25, "loot": 1.5 },
	{ "name": "Cataclismo", "color": Color("#ff5a6e"), "health": 2.1, "damage": 1.55, "loot": 2.5 },
]

## needs: incursión que hay que haber ganado antes. weather: pesos de cada clima. set: el conjunto que cae más a menudo.
const ALL: Dictionary[StringName, Dictionary] = {
	&"grove": {
		"name": "Arboleda Susurrante", "kind": "Naturaleza y esporas", "color": Color("#8ff5e4"), "needs": &"", "set": &"bark",
		"text": "Bosque de éter tomado por las esporas. El mejor sitio para empezar.",
		"boss": &"moss_colossus", "boss_name": "Coloso de Musgo", "epithet": "Guardián dormido del Santuario", "lair": "Santuario del Coloso", "material": &"moss",
		"weather": { 0: 3.0, 1: 3.0, 2: 1.5, 3: 2.0, 4: 1.5 },
		"monoliths": {
			&"spore": { "at": Vector2(-440, -302), "name": "Monolito de Esporas", "color": Color("#f29bc8"),
				"waves": [[&"sporeling", &"sporeling", &"sporeling"], [&"sporeling", &"sporeling", &"thorn_shaman"], [&"sapro_beast", &"thorn_shaman!"]] },
			&"frost": { "at": Vector2(385, -318), "name": "Monolito Gálido", "color": Color("#8ff5e4"),
				"waves": [[&"ether_moth", &"sporeling", &"sporeling"], [&"sapro_beast", &"ether_moth"], [&"frost_golem", &"ether_moth"]] },
		},
		"camps": [
			[Vector2(10, -210), [&"sporeling", &"sporeling"]], [Vector2(0, -290), [&"sapro_beast"]], [Vector2(-215, -275), [&"sporeling", &"thorn_shaman"]],
			[Vector2(205, -270), [&"ether_moth", &"ether_moth"]], [Vector2(0, -355), [&"sapro_beast!"]],
		],
		"chests": [Vector2(-440, -400), Vector2(440, -400), Vector2(-600, -240)],
	},
	&"cinder": {
		"name": "Páramo de Ceniza", "kind": "Fuego y obsidiana", "color": Color("#ff9a3d"), "needs": &"grove", "set": &"ash",
		"text": "Pisar las grietas de lava quema. Los gólems estallan al morir y los guardias solo caen por la espalda o al atacar.",
		"boss": &"vulcanor", "boss_name": "Vulcanor, Señor de la Fragua", "epithet": "Señor de la Fragua", "lair": "Gran Fragua", "material": &"lava",
		"weather": { 6: 1.0 },
		"monoliths": {
			&"ember": { "at": Vector2(-430, -382), "name": "Monolito de Brasa", "color": Color("#ff9a3d"),
				"waves": [[&"ember_salamander", &"ember_salamander"], [&"bronze_guard", &"ember_salamander"], [&"magma_golem", &"ember_salamander!"]] },
			&"obsidian": { "at": Vector2(470, -222), "name": "Monolito de Obsidiana", "color": Color("#b08cff"),
				"waves": [[&"bronze_guard", &"ember_salamander"], [&"bronze_guard", &"bronze_guard"], [&"magma_golem", &"bronze_guard!"]] },
		},
		"camps": [
			[Vector2(0, -190), [&"ember_salamander", &"ember_salamander"]], [Vector2(-300, -95), [&"bronze_guard", &"ember_salamander"]], [Vector2(-200, -275), [&"magma_golem"]],
			[Vector2(250, -255), [&"bronze_guard", &"bronze_guard"]], [Vector2(0, -355), [&"magma_golem!"]],
		],
		"chests": [Vector2(-318, -84), Vector2(480, -80), Vector2(-590, -310)],
	},
	&"dunes": {
		"name": "Dunas del Olvido", "kind": "Arena y tormenta", "color": Color("#ffd98a"), "needs": &"grove", "set": &"salt",
		"text": "Las arenas movedizas te frenan y te tragan hacia el centro. Los gusanos no reciben daño bajo tierra: espera a que salgan.",
		"boss": &"dune_devourer", "boss_name": "Shar-Khet, Devorador de Dunas", "epithet": "Devorador de Dunas", "lair": "Templo Hundido en la Arena", "material": &"sand",
		"weather": { 0: 2.0, 5: 3.0 },
		"monoliths": {
			&"sun": { "at": Vector2(-450, -242), "name": "Obelisco del Sol", "color": Color("#ffd45e"),
				"waves": [[&"dune_scorpion", &"dune_scorpion"], [&"sand_worm", &"sand_djinn"], [&"sand_worm", &"sand_worm", &"dune_scorpion!"]] },
			&"moon": { "at": Vector2(440, -352), "name": "Obelisco de la Luna", "color": Color("#8ff5e4"),
				"waves": [[&"sand_djinn", &"dune_scorpion"], [&"sand_djinn", &"sand_worm"], [&"sand_worm!", &"sand_djinn", &"dune_scorpion"]] },
		},
		"camps": [
			[Vector2(0, -170), [&"dune_scorpion", &"dune_scorpion"]], [Vector2(-215, -225), [&"sand_worm"]], [Vector2(290, -75), [&"sand_djinn", &"dune_scorpion"]],
			[Vector2(195, -290), [&"sand_worm", &"sand_djinn"]], [Vector2(0, -355), [&"sand_worm!"]],
		],
		"chests": [Vector2(396, -80), Vector2(-600, -230), Vector2(600, -330)],
	},
	&"sunken": {
		"name": "Santuario Hundido", "kind": "Agua y ruinas", "color": Color("#5ab4d6"), "soon": true, "text": "Algo respira bajo el agua. Próximamente.",
	},
}


static func title(map_id: StringName) -> String:
	return ALL[map_id].name if ALL.has(map_id) else "La Raíz Flotante"


## La abre quien lidera, y cuenta su progreso.
static func unlocked(id: StringName, profile: PlayerProfile) -> bool:
	var info := ALL[id]
	return not info.get("soon", false) and (info.needs == &"" or profile.cleared.has(info.needs))
