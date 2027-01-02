class_name Biomes
extends RefCounted
## Catálogo de incursiones. Una nueva es otra entrada aquí más su mapa (tools/world/build_grove.py): RunDirector, el
## selector del Portal, el botín y el clima leen todo de este diccionario.

## Dificultad: nombre, color, y por cuánto se multiplican vida, daño y botín. level: el que se aconseja. power: el que se suma al de la zona.
const DIFFICULTIES: Array[Dictionary] = [
	{ "name": "Normal", "color": Color("#8df0a0"), "health": 1.0, "damage": 1.0, "loot": 1.0, "level": 1, "power": 0 },
	{ "name": "Corrupto", "color": Color("#b968ec"), "health": 1.45, "damage": 1.25, "loot": 1.5, "level": 10, "power": 60 },
	{ "name": "Cataclismo", "color": Color("#ff5a6e"), "health": 2.1, "damage": 1.55, "loot": 2.5, "level": 20, "power": 130 },
]

## power: Poder de Equipo que se aconseja en Normal (PlayerProfile.gear_power). route: los tramos hasta el jefe, cada uno con su nombre y su reto (RunRoute). lair_width: medio ancho del Santuario, el mismo que ARENA_X en tools/world/build_grove.py. intro: partículas de la entrada del jefe (BossIntro). event: fenómeno del mapa (MapEvents). gather: el material que más abunda. hour: hora fija, si allí no pasa el tiempo. needs: incursión que hay que haber ganado antes. weather: pesos de cada clima. set: el conjunto que cae más a menudo.
const ALL: Dictionary[StringName, Dictionary] = {
	&"grove": {
		"name": "Arboleda Susurrante", "kind": "Naturaleza y esporas", "color": Color("#8ff5e4"), "needs": &"", "set": &"bark",
		"text": "Bosque de éter tomado por las esporas. El mejor sitio para empezar.",
		"intro": { "omen": "Las raíces respiran", "kind": &"spores", "amount": 46, "colors": ["#7ff0ff", "#b07cf0", "#cbe04a", "#ffd0e6"], "burst": [&"leaf", &"spore", &"ether", &"stone", &"moss"], "rubble": &"bark", "glow": Color("#f6ff9c") },
		"boss": &"moss_colossus", "boss_name": "Coloso de Musgo", "epithet": "Guardián dormido del Santuario", "lair_width": 285.0, "lair": "Santuario del Coloso", "material": &"moss",
		"weather": { 0: 3.0, 8: 2.0, 1: 2.0, 2: 1.5, 3: 2.0, 4: 1.5 }, "power": 10, "event": &"bloom", "gather": &"wood",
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
		"weather": { 6: 1.0 }, "power": 20, "event": &"eruption", "gather": &"ore",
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
		"weather": { 0: 2.0, 5: 3.0 }, "power": 30, "event": &"devils", "gather": &"fiber",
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
		"weather": { 0: 2.0, 8: 1.5, 1: 2.0, 4: 1.5 }, "power": 40, "event": &"tide", "gather": &"fiber",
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
		"weather": { 0: 1.5, 5: 1.0, 7: 3.0 }, "power": 50, "event": &"prisms", "gather": &"solar",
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
	&"eclipse": {
		"name": "Ruinas del Eclipse", "kind": "Mármol y última luz", "color": Color("#ffb84a"), "needs": &"quartz", "set": &"eclipse", "hour": 0.765,
		"text": "Una ciudad donde siempre es la misma hora. Gira la aguja de la plaza para abrir sus barrios. En el ruedo, las columnas dan sombra.",
		"intro": { "omen": "El sol no se pone", "kind": &"embers", "amount": 60, "colors": ["#ffd76a", "#ff9a3d", "#c8503c", "#fff0b0"], "burst": [&"gold", &"ember", &"marble", &"stone"], "rubble": &"marble", "glow": Color("#ffd76a") },
		"boss": &"ekkarion", "boss_name": "Ekkarion, el Sol Detenido", "epithet": "El que no dejó caer la tarde", "lair_width": 340.0, "lair": "Ruedo del Último Día", "material": &"gold",
		"weather": { 0: 4.0, 6: 1.0 }, "power": 65, "event": &"noon", "gather": &"solar",
		"route": [
			{ "name": "Camino de Girasoles", "at": Vector2(-20, 1170), "kind": &"calm" },
			{ "name": "Calle de la Última Hora", "at": Vector2(20, 950), "kind": &"ambush", "foes": [&"dusk_hound", &"dusk_hound"] },
			{ "name": "Plaza del Gnomon", "at": Vector2(0, 690), "kind": &"calm" },
			{ "name": "Mercado sin Voces", "at": Vector2(-470, 640), "kind": &"calm" },
			{ "name": "Callejón Apagado", "at": Vector2(-530, 420), "kind": &"dark", "reach": 120.0 },
			{ "name": "La Última Cena", "at": Vector2(-465, 215), "kind": &"calm" },
			{ "name": "Jardín de Sombras", "at": Vector2(480, 650), "kind": &"calm" },
			{ "name": "El Vacío", "at": Vector2(480, 460), "kind": &"rain", "reach": 110.0 },
			{ "name": "Observatorio", "at": Vector2(470, 215), "kind": &"calm" },
			{ "name": "Escalinata del Ocaso", "at": Vector2(0, 190), "kind": &"calm", "reach": 80.0 },
			{ "name": "Estanque del Eclipse", "at": Vector2(0, -60), "kind": &"calm" },
			{ "name": "Puente Partido", "at": Vector2(0, -205), "kind": &"calm", "reach": 60.0 },
			{ "name": "Antesala del Sol", "at": Vector2(0, -335), "kind": &"calm", "reach": 80.0 },
		],
		"monoliths": {
			&"feast": { "at": Vector2(-465, 146), "name": "Hora de la Cena", "color": Color("#ff9a5c"),
				"waves": [[&"dawnless_lamplighter", &"dusk_hound"], [&"dusk_hound", &"dusk_hound", &"dawnless_lamplighter"], [&"gnomon_guard!", &"dawnless_lamplighter"]] },
			&"lens": { "at": Vector2(470, 146), "name": "Hora del Observatorio", "color": Color("#b8c4ff"),
				"waves": [[&"blind_astronomer", &"dusk_hound"], [&"gnomon_guard", &"blind_astronomer"], [&"blind_astronomer!", &"dusk_hound", &"dusk_hound"]] },
		},
		"camps": [
			[Vector2(10, 1030), [&"dusk_hound", &"dusk_hound"]],
			[Vector2(-470, 640), [&"dawnless_lamplighter", &"dusk_hound"]],
			[Vector2(480, 650), [&"gnomon_guard", &"dusk_hound"]],
			[Vector2(-400, 270), [&"blind_astronomer"]],
			[Vector2(400, 260), [&"dawnless_lamplighter", &"gnomon_guard"]],
			[Vector2(0, -355), [&"gnomon_guard!", &"blind_astronomer"]],
		],
		"chests": [Vector2(-470, 585), Vector2(590, 230), Vector2(-120, 10)],
	},
	&"mire": {
		"name": "Pantanos de Éter Negro", "kind": "Agua negra y nombres", "color": Color("#ff9cc4"), "needs": &"eclipse", "set": &"mire", "hour": 0.845,
		"text": "La campana aparta el agua. Cada nombre tiene su árbol y cada doliente, su reflejo. El agua negra frena y cansa.",
		"intro": { "omen": "El agua dice nombres", "kind": &"mist", "amount": 56, "colors": ["#8fb8b4", "#3c6078", "#ff9cc4"], "burst": [&"water", &"reed", &"wax", &"bark"], "rubble": &"water", "glow": Color("#ff9cc4") },
		"boss": &"naerun", "boss_name": "Naerun, el que Carga con Todos", "epithet": "Nadie pesa tanto como un nombre", "lair_width": 330.0, "lair": "Altar de los Nombres", "material": &"reed",
		"weather": { 0: 1.0, 8: 3.0, 1: 2.0 }, "power": 75, "event": &"names", "gather": &"fiber",
		"route": [
			{ "name": "Embarcadero Mudo", "at": Vector2(0, 1230), "kind": &"calm" },
			{ "name": "Juncal de la Espera", "at": Vector2(0, 1040), "kind": &"calm" },
			{ "name": "Campana Hundida", "at": Vector2(-430, 880), "kind": &"calm" },
			{ "name": "Aldea de los Zancos", "at": Vector2(430, 890), "kind": &"dark", "reach": 130.0 },
			{ "name": "Plaza de las Tablillas", "at": Vector2(0, 610), "kind": &"calm" },
			{ "name": "Pasarela Podrida", "at": Vector2(-440, 430), "kind": &"collapse", "reach": 80.0, "along": [Vector2(-370, 490), Vector2(-490, 380), Vector2(-475, 260)] },
			{ "name": "Árbol de los Ahogados", "at": Vector2(-470, 200), "kind": &"calm" },
			{ "name": "Ribera de Ceras", "at": Vector2(440, 430), "kind": &"rain", "reach": 110.0 },
			{ "name": "Última Barca", "at": Vector2(470, 200), "kind": &"calm" },
			{ "name": "Calzada de los Ausentes", "at": Vector2(0, 250), "kind": &"ambush", "foes": [&"wax_drowned", &"wax_drowned"] },
			{ "name": "El Espejo", "at": Vector2(0, -40), "kind": &"calm" },
			{ "name": "Umbral del Altar", "at": Vector2(0, -335), "kind": &"calm", "reach": 80.0 },
		],
		"monoliths": {
			&"drowned": { "at": Vector2(-470, 146), "name": "Monolito de los Ahogados", "color": Color("#8fb8b4"),
				"waves": [[&"wax_drowned", &"wax_drowned"], [&"name_choir", &"wax_drowned"], [&"ferryman!", &"reed_heron"]] },
			&"ferry": { "at": Vector2(470, 146), "name": "Monolito de la Barca", "color": Color("#ff9cc4"),
				"waves": [[&"reed_heron", &"reed_heron"], [&"ferryman", &"reed_heron"], [&"name_choir!", &"ferryman"]] },
		},
		"camps": [
			[Vector2(60, 1010), [&"reed_heron", &"reed_heron"]],
			[Vector2(-500, 930), [&"wax_drowned", &"wax_drowned"]],
			[Vector2(470, 920), [&"ferryman", &"reed_heron"]],
			[Vector2(-400, 250), [&"name_choir"]],
			[Vector2(400, 250), [&"wax_drowned", &"ferryman"]],
			[Vector2(0, -355), [&"ferryman!", &"name_choir"]],
		],
		"chests": [Vector2(-540, 870), Vector2(540, 850), Vector2(-570, 230)],
	},
	&"peaks": {
		"name": "Cumbres Escarchadas", "kind": "Hielo, hierro y cuerda roja", "color": Color("#aadcee"), "needs": &"mire", "set": &"peaks", "hour": 0.875,
		"text": "Cuando sopla la ventisca, agárrate a un poste de la cuerda roja. Alguien cuenta a los vecinos cada noche, y nunca falta ninguno.",
		"intro": { "omen": "Alguien está contando", "kind": &"mist", "amount": 70, "colors": ["#ffffff", "#aadcee", "#d83a38"], "burst": [&"ice", &"stone", &"bone", &"thread"], "rubble": &"ice", "glow": Color("#ff6a52") },
		"boss": &"morvath", "boss_name": "Morvath, el Carcelero", "epithet": "Nadie muere solo", "lair_width": 330.0, "lair": "La Última Celda", "material": &"ice",
		"weather": { 2: 4.0, 0: 1.0 }, "power": 85, "event": &"avalanche", "gather": &"ore",
		"route": [
			{ "name": "Última Cuerda", "at": Vector2(0, 1230), "kind": &"calm" },
			{ "name": "Pueblo Atado", "at": Vector2(0, 1000), "kind": &"calm" },
			{ "name": "Casa de la Costurera", "at": Vector2(-450, 820), "kind": &"calm" },
			{ "name": "El Risco", "at": Vector2(20, 745), "kind": &"calm", "reach": 150.0 },
			{ "name": "Mirador de las Jaulas", "at": Vector2(440, 600), "kind": &"calm" },
			{ "name": "Cornisa del Aliento", "at": Vector2(-30, 510), "kind": &"calm", "reach": 120.0 },
			{ "name": "Mina del Recuento", "at": Vector2(-450, 330), "kind": &"calm" },
			{ "name": "Patio de los Presos", "at": Vector2(-10, 90), "kind": &"calm" },
			{ "name": "Pabellón sin Puerta", "at": Vector2(470, 120), "kind": &"dark", "reach": 140.0 },
			{ "name": "Los Tornos", "at": Vector2(0, -150), "kind": &"calm" },
			{ "name": "Antecelda", "at": Vector2(0, -335), "kind": &"calm", "reach": 80.0 },
		],
		"monoliths": {
			&"tally": { "at": Vector2(-450, 276), "name": "Piedra del Recuento", "color": Color("#aadcee"),
				"waves": [[&"bound_ones", &"snow_lure"], [&"bell_warden", &"bound_ones"], [&"seamstress!", &"bound_ones"]] },
			&"rope": { "at": Vector2(470, 66), "name": "Piedra de la Cuerda", "color": Color("#ff6a52"),
				"waves": [[&"snow_lure", &"snow_lure"], [&"seamstress", &"bound_ones"], [&"bell_warden!", &"snow_lure"]] },
		},
		"camps": [
			[Vector2(90, 1000), [&"bound_ones", &"snow_lure"]],
			[Vector2(-480, 830), [&"seamstress", &"bound_ones"]],
			[Vector2(470, 620), [&"bell_warden"]],
			[Vector2(-380, 380), [&"bound_ones", &"bound_ones"]],
			[Vector2(520, 170), [&"snow_lure", &"bell_warden"]],
			[Vector2(0, -355), [&"bell_warden!", &"seamstress"]],
		],
		"chests": [Vector2(-180, 1040), Vector2(-540, 800), Vector2(590, 130)],
	},
	&"court": {
		"name": "La Corte del Caos", "kind": "Loza, oro y un hilo rojo", "color": Color("#f0604c"), "needs": &"peaks", "set": &"court", "hour": 0.735,
		"text": "Trozos de otros mundos cosidos entre sí. Cada puente se teje cuando ya nadie pide. Ve con amigos: Maitehk nunca ha perdido un duelo.",
		"intro": { "omen": "Alguien ha dicho que sí", "kind": &"shards", "amount": 90, "colors": ["#fffaf2", "#eab04a", "#f0604c", "#ffb090"], "burst": [&"porcelain", &"gold", &"thread", &"marble"], "rubble": &"porcelain", "glow": Color("#fff0ae") },
		"boss": &"maitehk", "boss_name": "Maitehk, Diosa del Caos", "epithet": "La mano que cortó el Velo", "lair_width": 360.0, "lair": "El Telar que Dijo Sí", "material": &"porcelain",
		"weather": { 0: 1.0 }, "power": 100, "event": &"stitch", "gather": &"solar",
		"route": [
			{ "name": "Antesala de los Ruegos", "at": Vector2(0, 1230), "kind": &"calm" },
			{ "name": "Retal de la Arboleda", "at": Vector2(-340, 1080), "kind": &"calm" },
			{ "name": "Retal de la Fragua", "at": Vector2(340, 930), "kind": &"calm" },
			{ "name": "Retal de las Dunas", "at": Vector2(-370, 770), "kind": &"calm" },
			{ "name": "Sala de los Husos", "at": Vector2(0, 560), "kind": &"calm" },
			{ "name": "Retal de Cristal", "at": Vector2(455, 590), "kind": &"calm" },
			{ "name": "Puente de los Cautivos", "at": Vector2(-390, 410), "kind": &"rain", "reach": 90.0 },
			{ "name": "Retal del Eclipse", "at": Vector2(-465, 230), "kind": &"calm" },
			{ "name": "Puente de las Novias", "at": Vector2(390, 410), "kind": &"rain", "reach": 90.0 },
			{ "name": "Retal del Pantano", "at": Vector2(465, 230), "kind": &"calm" },
			{ "name": "El Pespunte", "at": Vector2(0, 240), "kind": &"calm", "reach": 90.0 },
			{ "name": "Mesa de las Ofrendas", "at": Vector2(0, -150), "kind": &"calm" },
			{ "name": "Escalera del Telar", "at": Vector2(0, -335), "kind": &"calm", "reach": 80.0 },
		],
		"monoliths": {
			&"plea": { "at": Vector2(-465, 176), "name": "Voto del Ruego", "color": Color("#eab04a"),
				"waves": [[&"vow_twin", &"vow_twin"], [&"patchling", &"signing_hand", &"patchling"], [&"fencer!", &"chandelier"]] },
			&"vow": { "at": Vector2(465, 176), "name": "Voto del Hilo", "color": Color("#f0604c"),
				"waves": [[&"patchling", &"patchling", &"fencer"], [&"chandelier", &"signing_hand"], [&"vow_twin!", &"vow_twin", &"patchling"]] },
		},
		"camps": [
			[Vector2(-340, 1080), [&"vow_twin", &"vow_twin"]],
			[Vector2(340, 930), [&"fencer", &"patchling"]],
			[Vector2(-370, 770), [&"signing_hand", &"patchling", &"patchling"]],
			[Vector2(470, 600), [&"chandelier", &"patchling"]],
			[Vector2(0, -355), [&"fencer!", &"chandelier"]],
		],
		"chests": [Vector2(-430, 1110), Vector2(540, 600), Vector2(-450, 790)],
	},
}


## Las incursiones van por arcos de la historia: cada uno es una página del portal.
const ARCS: Array[Dictionary] = [
	{ "name": "El Velo Roto", "maps": [&"grove", &"cinder", &"dunes", &"sunken", &"quartz"] },
	{ "name": "Páginas Arrancadas", "maps": [&"eclipse", &"mire", &"peaks", &"court"] },
]


static func arc(id: StringName) -> int:
	for i in ARCS.size():
		if id in ARCS[i].maps:
			return i
	return 0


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


## Poder de Equipo que se aconseja para una zona; 0 si no hay zona o aún no la tiene puesta.
static func power(id: StringName, difficulty: int) -> int:
	return int(ALL[id].get("power", 0)) + int(DIFFICULTIES[difficulty].power) if ALL.has(id) else 0


## La abre quien lidera, y cuenta su progreso.
static func unlocked(id: StringName, profile: PlayerProfile) -> bool:
	var info := ALL[id]
	return not info.get("soon", false) and (info.needs == &"" or profile.cleared.has(info.needs))
