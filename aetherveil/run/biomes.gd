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

## route: los tramos hasta el jefe, cada uno con su nombre y su reto (RunRoute). lair_width: medio ancho del Santuario, el mismo que ARENA_X en tools/world/build_grove.py. intro: partículas de la entrada del jefe (BossIntro). event: fenómeno del mapa (MapEvents). gather: el material que más abunda. needs: incursión que hay que haber ganado antes. weather: pesos de cada clima. set: el conjunto que cae más a menudo.
const ALL: Dictionary[StringName, Dictionary] = {
	&"grove": {
		"name": "Arboleda Susurrante", "kind": "Naturaleza y esporas", "color": Color("#8ff5e4"), "needs": &"", "set": &"bark",
		"text": "Bosque de éter tomado por las esporas. El mejor sitio para empezar.",
		"intro": { "omen": "Las raíces respiran", "kind": &"spores", "amount": 46, "colors": ["#7ff0ff", "#b07cf0", "#cbe04a", "#ffd0e6"], "burst": [&"leaf", &"spore", &"ether", &"stone", &"moss"], "rubble": &"bark", "glow": Color("#f6ff9c") },
		"boss": &"moss_colossus", "boss_name": "Coloso de Musgo", "epithet": "Guardián dormido del Santuario", "lair_width": 285.0, "lair": "Santuario del Coloso", "material": &"moss",
		"weather": { 0: 3.0, 8: 2.0, 1: 2.0, 2: 1.5, 3: 2.0, 4: 1.5 }, "event": &"bloom", "gather": &"wood",
		"route": [
			{ "name": "Puerta del Bosque", "at": Vector2(-500, 110), "kind": &"calm" },
			{ "name": "Alfombra de Hojas", "at": Vector2(60, 120), "kind": &"ambush", "foes": [&"sporeling", &"sporeling", &"thorn_shaman"] },
			{ "name": "Laguna Gélida", "at": Vector2(505, -50), "kind": &"calm" },
			{ "name": "Bosque Callado", "at": Vector2(40, -95), "kind": &"dark", "reach": 210.0 },
			{ "name": "Ruinas de Esporas", "at": Vector2(-490, -115), "kind": &"calm" },
			{ "name": "Senda Rota", "at": Vector2(-330, -290), "kind": &"collapse", "reach": 90.0, "along": [Vector2(-410, -260), Vector2(-210, -318), Vector2(-20, -325)] },
		],
		"monoliths": {
			&"spore": { "at": Vector2(-490, -167), "name": "Monolito de Esporas", "color": Color("#f29bc8"),
				"waves": [[&"sporeling", &"sporeling", &"sporeling"], [&"sporeling", &"sporeling", &"thorn_shaman"], [&"sapro_beast", &"thorn_shaman!"]] },
			&"frost": { "at": Vector2(505, -102), "name": "Monolito Gálido", "color": Color("#8ff5e4"),
				"waves": [[&"ether_moth", &"sporeling", &"sporeling"], [&"sapro_beast", &"ether_moth"], [&"frost_golem", &"ether_moth"]] },
		},
		"camps": [
			[Vector2(-230, 145), [&"sporeling", &"sporeling"]],
			[Vector2(300, 135), [&"ether_moth", &"ether_moth"]],
			[Vector2(-130, -85), [&"sapro_beast"]],
			[Vector2(0, -355), [&"sapro_beast!"]],
		],
		"chests": [Vector2(590, -110), Vector2(-570, -170), Vector2(80, -335)],
	},
	&"cinder": {
		"name": "Páramo de Ceniza", "kind": "Fuego y obsidiana", "color": Color("#ff9a3d"), "needs": &"grove", "set": &"ash",
		"text": "Pisar las grietas de lava quema. Los gólems estallan al morir y los guardias solo caen por la espalda o al atacar.",
		"intro": { "omen": "El yunque despierta", "kind": &"embers", "amount": 52, "colors": ["#ffd45e", "#ff9a3d", "#ff5a3c"], "burst": [&"ember", &"lava", &"ash", &"stone"], "rubble": &"stone", "glow": Color("#ffb13d") },
		"boss": &"vulcanor", "boss_name": "Vulcanor, Señor de la Fragua", "epithet": "Señor de la Fragua", "lair_width": 290.0, "lair": "Gran Fragua", "material": &"lava",
		"weather": { 6: 1.0 }, "event": &"eruption", "gather": &"ore",
		"route": [
			{ "name": "Puerta de Escoria", "at": Vector2(430, 130), "kind": &"calm" },
			{ "name": "Campo de Géiseres", "at": Vector2(-130, 125), "kind": &"rain", "reach": 190.0 },
			{ "name": "Forja de Brasa", "at": Vector2(-490, -90), "kind": &"calm" },
			{ "name": "Taller Abandonado", "at": Vector2(-310, -275), "kind": &"ambush", "foes": [&"bronze_guard", &"bronze_guard"] },
			{ "name": "Puente del Yunque", "at": Vector2(0, -105), "kind": &"calm", "reach": 90.0 },
			{ "name": "Cornisa de Obsidiana", "at": Vector2(475, -215), "kind": &"calm" },
			{ "name": "Cornisa Rota", "at": Vector2(290, -290), "kind": &"collapse", "reach": 80.0, "along": [Vector2(380, -262), Vector2(240, -305), Vector2(20, -335)] },
		],
		"monoliths": {
			&"ember": { "at": Vector2(-490, -142), "name": "Monolito de Brasa", "color": Color("#ff9a3d"),
				"waves": [[&"ember_salamander", &"ember_salamander"], [&"bronze_guard", &"ember_salamander"], [&"magma_golem", &"ember_salamander!"]] },
			&"obsidian": { "at": Vector2(475, -267), "name": "Monolito de Obsidiana", "color": Color("#b08cff"),
				"waves": [[&"bronze_guard", &"ember_salamander"], [&"bronze_guard", &"bronze_guard"], [&"magma_golem", &"bronze_guard!"]] },
		},
		"camps": [
			[Vector2(150, 120), [&"ember_salamander", &"ember_salamander"]],
			[Vector2(-400, 45), [&"bronze_guard", &"ember_salamander"]],
			[Vector2(530, -40), [&"magma_golem"]],
			[Vector2(0, -355), [&"magma_golem!"]],
		],
		"chests": [Vector2(0, -60), Vector2(600, -240), Vector2(-600, -60)],
	},
	&"dunes": {
		"name": "Dunas del Olvido", "kind": "Arena y tormenta", "color": Color("#ffd98a"), "needs": &"grove", "set": &"sand",
		"text": "Las arenas movedizas te frenan y te tragan hacia el centro. Los gusanos no reciben daño bajo tierra: espera a que salgan.",
		"intro": { "omen": "La arena se mueve", "kind": &"mist", "amount": 34, "colors": ["#e5b979", "#f5d79a", "#8ff0dc"], "burst": [&"sand", &"dust", &"stone", &"ether"], "rubble": &"sand", "glow": Color("#8ff0dc") },
		"boss": &"dune_devourer", "boss_name": "Shar-Khet, Devorador de Dunas", "epithet": "Devorador de Dunas", "lair_width": 350.0, "lair": "Templo Hundido en la Arena", "material": &"sand",
		"weather": { 0: 2.0, 5: 3.0 }, "event": &"devils", "gather": &"fiber",
		"route": [
			{ "name": "Bocana del Desierto", "at": Vector2(-540, 70), "kind": &"calm" },
			{ "name": "Arenas Rojas", "at": Vector2(20, 125), "kind": &"ambush", "foes": [&"sand_worm", &"sand_djinn"] },
			{ "name": "Obelisco de la Luna", "at": Vector2(440, 45), "kind": &"calm" },
			{ "name": "Ciudad sin Nombre", "at": Vector2(190, -230), "kind": &"dark", "reach": 170.0 },
			{ "name": "Mar de Dunas", "at": Vector2(-60, -50), "kind": &"rain", "reach": 120.0 },
			{ "name": "Obelisco del Sol", "at": Vector2(-345, -225), "kind": &"calm" },
		],
		"monoliths": {
			&"sun": { "at": Vector2(-345, -277), "name": "Obelisco del Sol", "color": Color("#ffd45e"),
				"waves": [[&"dune_scorpion", &"dune_scorpion"], [&"sand_worm", &"sand_djinn"], [&"sand_worm", &"sand_worm", &"dune_scorpion!"]] },
			&"moon": { "at": Vector2(440, -7), "name": "Obelisco de la Luna", "color": Color("#8ff5e4"),
				"waves": [[&"sand_djinn", &"dune_scorpion"], [&"sand_djinn", &"sand_worm"], [&"sand_worm!", &"sand_djinn", &"dune_scorpion"]] },
		},
		"camps": [
			[Vector2(-430, -50), [&"dune_scorpion", &"dune_scorpion"]],
			[Vector2(240, 110), [&"sand_worm"]],
			[Vector2(330, -130), [&"sand_djinn", &"dune_scorpion"]],
			[Vector2(0, -355), [&"sand_worm!"]],
		],
		"chests": [Vector2(580, -180), Vector2(-520, -200), Vector2(10, 40)],
	},
	&"sunken": {
		"name": "Santuario Hundido", "kind": "Agua y ruinas", "color": Color("#7fe6f5"), "needs": &"dunes", "set": &"salt",
		"text": "El agua frena a todos menos a los Gálidos. Cuando el Leviatán la electrifica, solo la piedra seca te salva.",
		"intro": { "omen": "El agua se aquieta", "kind": &"mist", "amount": 38, "colors": ["#bff6ff", "#8ff5e4", "#ffffff"], "burst": [&"water", &"salt", &"steam", &"coral"], "rubble": &"water", "glow": Color("#d0fbff") },
		"boss": &"salt_leviathan", "boss_name": "Leviatán de Sal", "epithet": "La marea que recuerda", "lair_width": 310.0, "lair": "Fosa del Leviatán", "material": &"water",
		"weather": { 0: 2.0, 8: 1.5, 1: 2.0, 4: 1.5 }, "event": &"tide", "gather": &"fiber",
		"route": [
			{ "name": "Embarcadero", "at": Vector2(545, 115), "kind": &"calm" },
			{ "name": "Pasarela Rota", "at": Vector2(20, -75), "kind": &"rain", "reach": 150.0 },
			{ "name": "Jardín de Coral", "at": Vector2(-225, 110), "kind": &"ambush", "foes": [&"coral_sentinel", &"ether_medusa"] },
			{ "name": "Bóveda de la Marea", "at": Vector2(-500, -60), "kind": &"calm" },
			{ "name": "Campanario Hundido", "at": Vector2(-310, -262), "kind": &"dark", "reach": 170.0 },
			{ "name": "Patio de la Perla", "at": Vector2(420, -225), "kind": &"calm" },
		],
		"monoliths": {
			&"tide": { "at": Vector2(-500, -112), "name": "Monolito de la Marea", "color": Color("#8ff5e4"),
				"waves": [[&"coral_sentinel", &"ether_medusa"], [&"ether_medusa", &"ether_medusa", &"coral_sentinel"], [&"coral_sentinel!", &"ether_medusa"]] },
			&"pearl": { "at": Vector2(420, -277), "name": "Monolito de la Perla", "color": Color("#d8fbff"),
				"waves": [[&"ether_medusa", &"ether_medusa"], [&"coral_sentinel", &"coral_sentinel"], [&"coral_sentinel", &"ether_medusa!", &"ether_medusa"]] },
		},
		"camps": [
			[Vector2(290, 55), [&"ether_medusa", &"ether_medusa"]],
			[Vector2(-380, 40), [&"coral_sentinel"]],
			[Vector2(210, -320), [&"coral_sentinel", &"ether_medusa"]],
			[Vector2(0, -355), [&"coral_sentinel!"]],
		],
		"chests": [Vector2(-285, 90), Vector2(560, -240), Vector2(40, -130)],
		"fishing": [Vector2(150, 60), Vector2(-380, -130), Vector2(300, -120), Vector2(-60, -220)],
	},
	&"quartz": {
		"name": "Desierto de Cristal", "kind": "Arena dorada y prismas", "color": Color("#c9a0ff"), "needs": &"sunken", "set": &"quartz",
		"text": "El cristal pulido resbala: úsalo para coger velocidad. Los rayos rebotan en los muros y los escorpiones se aturden si chocan.",
		"intro": { "omen": "El cristal te mira", "kind": &"shards", "amount": 40, "colors": ["#b08cf4", "#9ff0f4", "#ffe07a", "#ffffff"], "burst": [&"quartz", &"spark", &"frost"], "rubble": &"quartz", "glow": Color("#ffe07a") },
		"boss": &"crystal_oracle", "boss_name": "Oráculo de Cristal", "epithet": "El ojo que ya vio tu derrota", "lair_width": 330.0, "lair": "Estrado del Oráculo", "boss_at": Vector2(0, -918), "material": &"quartz",
		"weather": { 0: 1.5, 5: 1.0, 7: 3.0 }, "event": &"prisms", "gather": &"solar",
		"route": [
			{ "name": "Boca del Cañón", "at": Vector2(-560, 130), "kind": &"calm" },
			{ "name": "Mirador del Prisma", "at": Vector2(-385, -215), "kind": &"calm" },
			{ "name": "Garganta Violeta", "at": Vector2(-120, 110), "kind": &"ambush", "foes": [&"sun_beetle", &"sun_beetle"] },
			{ "name": "Puente de Rayos", "at": Vector2(115, -115), "kind": &"rain", "reach": 120.0 },
			{ "name": "Garganta Turquesa", "at": Vector2(325, 120), "kind": &"collapse", "reach": 80.0, "along": [Vector2(300, 110), Vector2(440, 50), Vector2(530, -40)] },
			{ "name": "Atrio del Cénit", "at": Vector2(545, -70), "kind": &"calm" },
			{ "name": "Corredor de Espejos", "at": Vector2(260, -318), "kind": &"dark", "reach": 190.0 },
		],
		"monoliths": {
			&"prism": { "at": Vector2(-385, -267), "name": "Monolito del Prisma", "color": Color("#c29cff"),
				"waves": [[&"quartz_scorpion", &"glass_wasp"], [&"sun_beetle", &"sun_beetle", &"glass_wasp"], [&"prism_golem", &"quartz_scorpion!"]] },
			&"zenith": { "at": Vector2(545, -122), "name": "Monolito del Cénit", "color": Color("#ffe07a"),
				"waves": [[&"glass_wasp", &"glass_wasp", &"sun_beetle"], [&"quartz_scorpion", &"quartz_scorpion"], [&"prism_golem!", &"glass_wasp", &"sun_beetle"]] },
		},
		"camps": [
			[Vector2(-470, -50), [&"quartz_scorpion", &"glass_wasp"]],
			[Vector2(-10, 10), [&"glass_wasp", &"glass_wasp", &"sun_beetle"]],
			[Vector2(225, 30), [&"prism_golem"]],
			[Vector2(0, -355), [&"quartz_scorpion!"]],
		],
		"chests": [Vector2(-480, -250), Vector2(630, -40), Vector2(-60, -345)],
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
