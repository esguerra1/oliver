class_name Biomes
extends RefCounted
## Catálogo de incursiones. Una nueva es otra entrada aquí más su mapa (tools/world/build_grove.py): RunDirector, el
## selector del Portal, el botín y el clima leen todo de este diccionario.

## Dificultad: nombre, color, y por cuánto se multiplican vida, daño y botín. level: el que se aconseja.
const DIFFICULTIES: Array[Dictionary] = [
	{ "name": "Normal", "color": Color("#8df0a0"), "health": 1.0, "damage": 1.0, "loot": 1.0, "level": 1 },
	{ "name": "Corrupto", "color": Color("#b968ec"), "health": 1.45, "damage": 1.25, "loot": 1.5, "level": 10 },
	{ "name": "Cataclismo", "color": Color("#ff5a6e"), "health": 2.1, "damage": 1.55, "loot": 2.5, "level": 20 },
]

## intro: partículas de la entrada del jefe (BossIntro). event: fenómeno del mapa (MapEvents). gather: el material que más abunda. needs: incursión que hay que haber ganado antes. weather: pesos de cada clima. set: el conjunto que cae más a menudo.
const ALL: Dictionary[StringName, Dictionary] = {
	&"grove": {
		"name": "Arboleda Susurrante", "kind": "Naturaleza y esporas", "color": Color("#8ff5e4"), "needs": &"", "set": &"bark",
		"text": "Bosque de éter tomado por las esporas. El mejor sitio para empezar.",
		"intro": { "omen": "Las raíces respiran", "kind": &"spores", "amount": 46, "colors": ["#7ff0ff", "#b07cf0", "#cbe04a", "#ffd0e6"], "burst": [&"leaf", &"spore", &"ether", &"stone", &"moss"], "rubble": &"bark", "glow": Color("#f6ff9c") },
		"boss": &"moss_colossus", "boss_name": "Coloso de Musgo", "epithet": "Guardián dormido del Santuario", "lair": "Santuario del Coloso", "material": &"moss",
		"weather": { 0: 3.0, 1: 3.0, 2: 1.5, 3: 2.0, 4: 1.5 }, "event": &"bloom", "gather": &"wood",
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
		"intro": { "omen": "El yunque despierta", "kind": &"embers", "amount": 52, "colors": ["#ffd45e", "#ff9a3d", "#ff5a3c"], "burst": [&"ember", &"lava", &"ash", &"stone"], "rubble": &"stone", "glow": Color("#ffb13d") },
		"boss": &"vulcanor", "boss_name": "Vulcanor, Señor de la Fragua", "epithet": "Señor de la Fragua", "lair": "Gran Fragua", "material": &"lava",
		"weather": { 6: 1.0 }, "event": &"eruption", "gather": &"ore",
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
		"name": "Dunas del Olvido", "kind": "Arena y tormenta", "color": Color("#ffd98a"), "needs": &"grove", "set": &"sand",
		"text": "Las arenas movedizas te frenan y te tragan hacia el centro. Los gusanos no reciben daño bajo tierra: espera a que salgan.",
		"intro": { "omen": "La arena se mueve", "kind": &"mist", "amount": 34, "colors": ["#e5b979", "#f5d79a", "#8ff0dc"], "burst": [&"sand", &"dust", &"stone", &"ether"], "rubble": &"sand", "glow": Color("#8ff0dc") },
		"boss": &"dune_devourer", "boss_name": "Shar-Khet, Devorador de Dunas", "epithet": "Devorador de Dunas", "lair": "Templo Hundido en la Arena", "material": &"sand",
		"weather": { 0: 2.0, 5: 3.0 }, "event": &"devils", "gather": &"fiber",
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
		"name": "Santuario Hundido", "kind": "Agua y ruinas", "color": Color("#7fe6f5"), "needs": &"dunes", "set": &"salt",
		"text": "El agua frena a todos menos a los Gálidos. Cuando el Leviatán la electrifica, solo la piedra seca te salva.",
		"intro": { "omen": "El agua se aquieta", "kind": &"mist", "amount": 38, "colors": ["#bff6ff", "#8ff5e4", "#ffffff"], "burst": [&"water", &"salt", &"steam", &"coral"], "rubble": &"water", "glow": Color("#d0fbff") },
		"boss": &"salt_leviathan", "boss_name": "Leviatán de Sal", "epithet": "La marea que recuerda", "lair": "Fosa del Leviatán", "material": &"water",
		"weather": { 0: 2.0, 1: 3.0, 4: 1.5 }, "event": &"tide", "gather": &"fiber",
		"monoliths": {
			&"tide": { "at": Vector2(-455, -337), "name": "Monolito de la Marea", "color": Color("#8ff5e4"),
				"waves": [[&"coral_sentinel", &"ether_medusa"], [&"ether_medusa", &"ether_medusa", &"coral_sentinel"], [&"coral_sentinel!", &"ether_medusa"]] },
			&"pearl": { "at": Vector2(455, -277), "name": "Monolito de la Perla", "color": Color("#d8fbff"),
				"waves": [[&"ether_medusa", &"ether_medusa"], [&"coral_sentinel", &"coral_sentinel"], [&"coral_sentinel", &"ether_medusa!", &"ether_medusa"]] },
		},
		"camps": [
			[Vector2(10, -190), [&"ether_medusa", &"ether_medusa"]], [Vector2(-330, -70), [&"coral_sentinel"]], [Vector2(300, -45), [&"coral_sentinel", &"ether_medusa"]],
			[Vector2(-215, -300), [&"coral_sentinel", &"ether_medusa"]], [Vector2(0, -355), [&"coral_sentinel!"]],
		],
		"chests": [Vector2(-370, -40), Vector2(350, -20), Vector2(600, -240)],
		"fishing": [Vector2(176, -40), Vector2(-356, -304), Vector2(260, -228), Vector2(-40, -324)],
	},
	&"quartz": {
		"name": "Desierto de Cristal", "kind": "Arena dorada y prismas", "color": Color("#c9a0ff"), "needs": &"sunken", "set": &"quartz",
		"text": "El cristal pulido resbala: úsalo para coger velocidad. Los rayos rebotan en los muros y los escorpiones se aturden si chocan.",
		"intro": { "omen": "El cristal te mira", "kind": &"shards", "amount": 40, "colors": ["#b08cf4", "#9ff0f4", "#ffe07a", "#ffffff"], "burst": [&"quartz", &"spark", &"frost"], "rubble": &"quartz", "glow": Color("#ffe07a") },
		"boss": &"crystal_oracle", "boss_name": "Oráculo de Cristal", "epithet": "El ojo que ya vio tu derrota", "lair": "Estrado del Oráculo", "boss_at": Vector2(0, -838), "material": &"quartz",
		"weather": { 0: 1.5, 5: 1.0, 7: 3.0 }, "event": &"prisms", "gather": &"solar",
		"monoliths": {
			&"prism": { "at": Vector2(-445, -372), "name": "Monolito del Prisma", "color": Color("#c29cff"),
				"waves": [[&"quartz_scorpion", &"glass_wasp"], [&"sun_beetle", &"sun_beetle", &"glass_wasp"], [&"prism_golem", &"quartz_scorpion!"]] },
			&"zenith": { "at": Vector2(460, -277), "name": "Monolito del Cénit", "color": Color("#ffe07a"),
				"waves": [[&"glass_wasp", &"glass_wasp", &"sun_beetle"], [&"quartz_scorpion", &"quartz_scorpion"], [&"prism_golem!", &"glass_wasp", &"sun_beetle"]] },
		},
		"camps": [
			[Vector2(-10, -200), [&"quartz_scorpion", &"glass_wasp"]], [Vector2(-265, -100), [&"sun_beetle", &"sun_beetle"]], [Vector2(290, -70), [&"glass_wasp", &"glass_wasp", &"sun_beetle"]],
			[Vector2(232, -345), [&"prism_golem"]], [Vector2(0, -355), [&"quartz_scorpion!"]],
		],
		"chests": [Vector2(-330, -90), Vector2(610, -230), Vector2(-600, -300)],
	},
}


## El bioma que tiene ese conjunto de favorito; vacío si ninguno.
static func with_set(set_id: StringName) -> StringName:
	for id in ALL:
		if ALL[id].set == set_id and set_id != &"":
			return id
	return &""


static func title(map_id: StringName) -> String:
	if map_id == &"island":
		return "Isla del Nexo"
	return ALL[map_id].name if ALL.has(map_id) else "La Raíz Flotante"


## La abre quien lidera, y cuenta su progreso.
static func unlocked(id: StringName, profile: PlayerProfile) -> bool:
	var info := ALL[id]
	return not info.get("soon", false) and (info.needs == &"" or profile.cleared.has(info.needs))
