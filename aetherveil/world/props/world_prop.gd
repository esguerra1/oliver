@tool
class_name WorldProp
extends StaticBody2D
## Un objeto del escenario. Basta elegir `kind` en el inspector: imagen, colisión, sombra, viento y luz salen de KINDS.
## El origen es la base del objeto, así el orden por Y es correcto.

const FOLDER := "res://assets/world/props/%s.png"
## Píxeles vacíos bajo la base en cada imagen (BELOW en tools/world/build_props.py).
const BELOW: float = 26.0
const SWAY: ShaderMaterial = preload("res://world/shaders/wind_sway.tres")
const GLOW: Texture2D = preload("res://assets/world/glow.png")
const GLOW_MATERIAL: CanvasItemMaterial = preload("res://world/shaders/glow.tres")
## Lo que responde a golpes y pisadas: follaje que se dobla y cajas que se rompen.
## Todos los objetos del mapa, para que GameMap oculte los que no se ven.
const GROUP: StringName = &"world_props"
## Sombra blanda en una textura: un cuadrado en vez de dos polígonos de 64 lados.
const SHADOW: Texture2D = preload("res://assets/world/shadow.png")
## Cuánto oscurece la sombra con forma.
const SHADE: float = 0.46
## Alto de dibujo a partir del cual la sombra ya no crece.
const LONGEST: float = 120.0
const REACTIVE_GROUP: StringName = &"reactive_props"
const BREAKABLE: Array[StringName] = [&"crate", &"barrel", &"urn"]

## En el hub no se rompe nada.
static var breaking: bool = true

## box: lo que pisa un mueble, ancho y fondo desde su base. radius: lo mismo para lo redondo (sin ninguno, se atraviesa). shadow: radio de la sombra. glow/at/size: luz.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"tree_a": { "radius": 7.0, "shadow": 24.0, "sway": true, "tall": true },
	&"tree_b": { "radius": 7.0, "shadow": 22.0, "sway": true, "tall": true },
	&"tree_coral": { "radius": 7.0, "shadow": 23.0, "sway": true, "tall": true },
	&"tree_violet": { "radius": 7.0, "shadow": 24.0, "sway": true, "tall": true },
	&"pine": { "radius": 7.0, "shadow": 18.0, "sway": true, "tall": true },
	&"pine_frost": { "radius": 7.0, "shadow": 18.0, "sway": true, "tall": true },
	&"great_tree": { "radius": 58.0, "shadow": 90.0, "glow": Color("#3fd0c9"), "at": Vector2(0, -52), "size": 2.4 },
	&"bush": { "shadow": 13.0, "sway": true },
	&"bush_flower": { "shadow": 13.0, "sway": true },
	&"bush_frost": { "shadow": 13.0, "sway": true },
	&"bush_violet": { "shadow": 13.0, "sway": true },
	&"fern": { "shadow": 9.0, "sway": true },
	&"reeds": { "sway": true },
	&"mushroom_big": { "box": Vector2(26, 14), "shadow": 14.0, "tall": true, "glow": Color("#c25fa8"), "at": Vector2(0, -34), "size": 0.9 },
	&"mushroom_small": { "shadow": 7.0, "glow": Color("#8c3a86"), "at": Vector2(0, -8), "size": 0.45 },
	&"rock_a": { "radius": 13.0, "shadow": 18.0 },
	&"rock_b": { "radius": 7.0, "shadow": 10.0 },
	&"rock_big": { "radius": 22.0, "shadow": 30.0 },
	&"crystal": { "box": Vector2(28, 14), "shadow": 12.0, "glow": Color("#3fd0c9"), "at": Vector2(0, -16), "size": 0.95 },
	&"crystal_aether": { "box": Vector2(28, 14), "shadow": 12.0, "glow": Color("#8d63e8"), "at": Vector2(0, -16), "size": 0.95 },
	&"pillar": { "radius": 12.0, "shadow": 17.0, "tall": true },
	&"pillar_broken": { "radius": 12.0, "shadow": 17.0 },
	&"wall": { "radius": 11.0, "length": 24.0, "shadow": 0.0 },
	&"monolith_spore": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#c25fa8"), "at": Vector2(0, -52), "size": 1.3 },
	&"monolith_frost": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#3fd0c9"), "at": Vector2(0, -52), "size": 1.3 },
	&"lantern": { "radius": 3.0, "shadow": 6.0, "glow": Color("#f0953e"), "at": Vector2(9, -28), "size": 1.3 },
	&"campfire": { "box": Vector2(38, 20), "shadow": 16.0, "glow": Color("#f0953e"), "at": Vector2(0, -10), "size": 2.0, "live": [[&"fire_m", Vector2(0, -9)]] },
	&"tent": { "radius": 19.0, "shadow": 28.0 },
	&"crate": { "box": Vector2(28, 16), "shadow": 12.0 },
	&"furnace": { "radius": 20.0, "length": 20.0, "shadow": 0.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(-6, -18), "size": 1.8, "live": [[&"fire_l", Vector2(-6, -12)]], "smoke": [Vector2(-6, -121)] },
	&"anvil": { "box": Vector2(44, 16), "shadow": 14.0 },
	&"board": { "radius": 7.0, "length": 20.0, "shadow": 0.0, "tall": true },
	&"barrel": { "radius": 9.0, "shadow": 12.0 },
	&"table": { "box": Vector2(80, 24), "shadow": 0.0 },
	&"stall": { "radius": 14.0, "length": 34.0, "shadow": 0.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(0, -50), "size": 1.2 },
	&"root_arch": { "shadow": 0.0, "tall": true },
	&"tree_burnt": { "radius": 7.0, "shadow": 24.0, "tall": true },
	&"tree_burnt_b": { "radius": 7.0, "shadow": 24.0, "tall": true },
	&"palm": { "radius": 6.0, "shadow": 22.0, "sway": true, "tall": true },
	&"palm_b": { "radius": 6.0, "shadow": 22.0, "sway": true, "tall": true },
	&"cactus": { "radius": 7.0, "shadow": 11.0, "tall": true },
	&"dry_bush": { "shadow": 9.0, "sway": true },
	&"bones": { "radius": 9.0, "length": 26.0, "shadow": 0.0 },
	&"urn": { "radius": 8.0, "shadow": 10.0 },
	&"brazier": { "radius": 7.0, "shadow": 10.0, "glow": Color("#ff8a2e"), "at": Vector2(0, -28), "size": 1.5 },
	&"great_forge": { "radius": 40.0, "length": 66.0, "shadow": 0.0, "glow": Color("#ff7a2e"), "at": Vector2(0, -34), "size": 2.6 },
	&"great_idol": { "radius": 34.0, "length": 84.0, "shadow": 0.0, "glow": Color("#3fd0c9"), "at": Vector2(0, -137), "size": 1.3 },
	&"crystal_ember": { "box": Vector2(28, 14), "shadow": 12.0, "glow": Color("#ff7a2e"), "at": Vector2(0, -14), "size": 0.95 },
	&"crystal_obsidian": { "box": Vector2(28, 14), "shadow": 12.0, "glow": Color("#8d63e8"), "at": Vector2(0, -16), "size": 0.95 },
	&"rock_ash": { "radius": 13.0, "shadow": 18.0 },
	&"rock_ash_b": { "radius": 7.0, "shadow": 10.0 },
	&"rock_ash_big": { "radius": 22.0, "shadow": 30.0 },
	&"pillar_ash": { "radius": 12.0, "shadow": 17.0, "tall": true },
	&"pillar_ash_broken": { "radius": 12.0, "shadow": 17.0 },
	&"wall_ash": { "radius": 11.0, "length": 24.0, "shadow": 0.0 },
	&"monolith_ember": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#ff7a2e"), "at": Vector2(0, -52), "size": 1.3 },
	&"monolith_obsidian": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#8d63e8"), "at": Vector2(0, -52), "size": 1.3 },
	&"rock_sand": { "radius": 13.0, "shadow": 18.0 },
	&"rock_sand_b": { "radius": 7.0, "shadow": 10.0 },
	&"rock_sand_big": { "radius": 22.0, "shadow": 30.0 },
	&"pillar_sand": { "radius": 12.0, "shadow": 17.0, "tall": true },
	&"pillar_sand_broken": { "radius": 12.0, "shadow": 17.0 },
	&"wall_sand": { "radius": 11.0, "length": 24.0, "shadow": 0.0 },
	&"monolith_sun": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#ffb84a"), "at": Vector2(0, -52), "size": 1.3 },
	&"monolith_moon": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#3fd0c9"), "at": Vector2(0, -52), "size": 1.3 },
	&"tent_sand": { "radius": 19.0, "shadow": 28.0 },
	&"home_bed": { "box": Vector2(54, 44), "shadow": 0.0 },
	&"fireplace": { "box": Vector2(96, 12), "shadow": 0.0, "glow": Color("#ff9a3d"), "at": Vector2(0, -18), "size": 2.2, "live": [[&"fire_l", Vector2(-1, -3)]] },
	&"bookshelf": { "box": Vector2(56, 14), "shadow": 0.0 },
	&"counter": { "box": Vector2(82, 20), "shadow": 0.0 },
	&"desk": { "box": Vector2(66, 24), "shadow": 0.0 },
	&"coffer": { "box": Vector2(50, 16), "shadow": 0.0 },
	&"plant": { "box": Vector2(22, 12), "shadow": 12.0, "sway": true },
	&"stand": { "box": Vector2(50, 20), "shadow": 0.0 },
	&"trophy_grove": { "box": Vector2(38, 16), "shadow": 0.0, "glow": Color("#3b6443"), "at": Vector2(0, -48), "size": 0.8 },
	&"trophy_cinder": { "box": Vector2(38, 16), "shadow": 0.0, "glow": Color("#6b3313"), "at": Vector2(0, -48), "size": 0.8 },
	&"trophy_dunes": { "box": Vector2(38, 16), "shadow": 0.0, "glow": Color("#6b5b39"), "at": Vector2(0, -48), "size": 0.8 },
	&"trophy_sunken": { "box": Vector2(38, 16), "shadow": 0.0, "glow": Color("#356066"), "at": Vector2(0, -48), "size": 0.8 },
	&"cabin_1": { "box": Vector2(112, 34), "shadow": 0.0, "tall": true, "glow": Color("#ffb04a"), "at": Vector2(0, -24), "size": 2.0 },
	&"cabin_2": { "box": Vector2(164, 34), "shadow": 0.0, "tall": true, "glow": Color("#ffb04a"), "at": Vector2(0, -24), "size": 2.4 },
	&"cabin_3": { "box": Vector2(240, 34), "shadow": 0.0, "tall": true, "glow": Color("#ffb04a"), "at": Vector2(0, -28), "size": 2.9 },
	&"cabin_arcane_1": { "box": Vector2(112, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.0 },
	&"cabin_arcane_2": { "box": Vector2(186, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.4 },
	&"cabin_arcane_3": { "box": Vector2(256, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -36), "size": 2.9 },
	&"cabin_shroom_1": { "box": Vector2(86, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.0 },
	&"cabin_shroom_2": { "box": Vector2(176, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.4 },
	&"cabin_shroom_3": { "box": Vector2(264, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -36), "size": 2.9 },
	&"cabin_north_1": { "box": Vector2(100, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.0 },
	&"cabin_north_2": { "box": Vector2(186, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.4 },
	&"cabin_north_3": { "box": Vector2(256, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -36), "size": 2.9 },
	&"barn_round_1": { "box": Vector2(86, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.1 },
	&"barn_round_2": { "box": Vector2(108, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.4 },
	&"barn_shroom_1": { "box": Vector2(74, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.1 },
	&"barn_shroom_2": { "box": Vector2(140, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.4 },
	&"barn_north_1": { "box": Vector2(94, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.1 },
	&"barn_north_2": { "box": Vector2(118, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.4 },
	&"cabin_dunes_1": { "box": Vector2(100, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.0 },
	&"cabin_dunes_2": { "box": Vector2(176, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.4 },
	&"cabin_dunes_3": { "box": Vector2(262, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -36), "size": 2.9 },
	&"cabin_forge_1": { "box": Vector2(92, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.0 },
	&"cabin_forge_2": { "box": Vector2(180, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.4 },
	&"cabin_forge_3": { "box": Vector2(258, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -36), "size": 2.9 },
	&"cabin_reef_1": { "box": Vector2(100, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.0 },
	&"cabin_reef_2": { "box": Vector2(170, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.4 },
	&"cabin_reef_3": { "box": Vector2(256, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -36), "size": 2.9 },
	&"cabin_jade_1": { "box": Vector2(96, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.0 },
	&"cabin_jade_2": { "box": Vector2(172, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -28), "size": 2.4 },
	&"cabin_jade_3": { "box": Vector2(240, 34), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -36), "size": 2.9 },
	&"barn_dunes_1": { "box": Vector2(80, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.1 },
	&"barn_dunes_2": { "box": Vector2(134, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.4 },
	&"barn_forge_1": { "box": Vector2(88, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.1 },
	&"barn_forge_2": { "box": Vector2(112, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.4 },
	&"barn_reef_1": { "box": Vector2(84, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.1 },
	&"barn_reef_2": { "box": Vector2(132, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.4 },
	&"barn_jade_1": { "box": Vector2(84, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.1 },
	&"barn_jade_2": { "box": Vector2(108, 28), "shadow": 0.0, "tall": true, "glow": Color("#8a5a26"), "at": Vector2(0, -18), "size": 1.4 },
	&"home_bed_leaf": { "box": Vector2(54, 44), "shadow": 0.0 },
	&"home_bed_moon": { "box": Vector2(54, 44), "shadow": 0.0 },
	&"home_bed_forge": { "box": Vector2(54, 44), "shadow": 0.0 },
	&"home_bed_reef": { "box": Vector2(54, 44), "shadow": 0.0 },
	&"home_bed_jade": { "box": Vector2(54, 44), "shadow": 0.0 },
	&"fireplace_forge": { "box": Vector2(96, 12), "shadow": 0.0, "glow": Color("#ff9a3d"), "at": Vector2(0, -18), "size": 2.2, "live": [[&"fire_l", Vector2(-1, -3)]] },
	&"fireplace_dunes": { "box": Vector2(96, 12), "shadow": 0.0, "glow": Color("#ff9a3d"), "at": Vector2(0, -18), "size": 2.2, "live": [[&"fire_l", Vector2(-1, -3)]] },
	&"fireplace_jade": { "box": Vector2(96, 12), "shadow": 0.0, "glow": Color("#ff9a3d"), "at": Vector2(0, -18), "size": 2.2, "live": [[&"fire_l", Vector2(-1, -3)]] },
	&"fireplace_arcane": { "box": Vector2(96, 12), "shadow": 0.0, "glow": Color("#ff9a3d"), "at": Vector2(0, -18), "size": 2.2, "live": [[&"fire_l", Vector2(-1, -3)]] },
	&"nightstand": { "box": Vector2(24, 10), "shadow": 0.0 },
	&"sofa": { "box": Vector2(84, 20), "shadow": 0.0 },
	&"piano": { "box": Vector2(80, 16), "shadow": 0.0 },
	&"harp": { "box": Vector2(26, 12), "shadow": 0.0 },
	&"wardrobe": { "box": Vector2(58, 14), "shadow": 0.0 },
	&"clock_tall": { "box": Vector2(28, 12), "shadow": 0.0 },
	&"potion_shelf": { "box": Vector2(52, 14), "shadow": 0.0 },
	&"tea_table": { "box": Vector2(80, 22), "shadow": 0.0 },
	&"vase": { "box": Vector2(22, 12), "shadow": 0.0 },
	&"bust": { "box": Vector2(30, 14), "shadow": 0.0 },
	&"pet_bed": { "box": Vector2(42, 18), "shadow": 0.0 },
	&"kegs": { "box": Vector2(66, 14), "shadow": 0.0 },
	&"screen": { "box": Vector2(80, 8), "shadow": 0.0 },
	&"bonsai": { "box": Vector2(38, 10), "shadow": 0.0 },
	&"cauldron": { "box": Vector2(40, 16), "shadow": 0.0, "glow": Color("#8de06a"), "at": Vector2(0, -34), "size": 0.8, "live": [[&"fire_s", Vector2(0, 2)]] },
	&"floor_lamp": { "box": Vector2(20, 10), "shadow": 0.0, "glow": Color("#ffb04a"), "at": Vector2(0, -58), "size": 1.4 },
	&"wall_portrait": {},
	&"wall_marine": {},
	&"wall_clock": {},
	&"wall_tapestry": {},
	&"wall_shelf": {},
	&"wall_swords": {},
	&"wall_mirror": {},
	&"rug_sun": {},
	&"rug_tide": {},
	&"rug_rose": {},
	&"rug_star": {},
	&"rose_arch": { "shadow": 0.0, "tall": true },
	&"swing": { "box": Vector2(62, 12), "shadow": 0.0, "tall": true },
	&"scarecrow": { "box": Vector2(10, 8), "shadow": 14.0, "sway": true, "tall": true },
	&"bird_bath": { "box": Vector2(22, 10), "shadow": 14.0 },
	&"stone_lantern": { "box": Vector2(24, 10), "shadow": 14.0, "tall": true, "glow": Color("#ffb04a"), "at": Vector2(0, -34), "size": 1.0 },
	&"dovecote": { "box": Vector2(10, 8), "shadow": 12.0, "tall": true },
	&"totem": { "box": Vector2(28, 12), "shadow": 18.0, "tall": true },
	&"koi_pond": { "box": Vector2(96, 46), "shadow": 0.0 },
	&"snow_golem": { "box": Vector2(28, 12), "shadow": 18.0 },
	&"fountain_small": { "box": Vector2(68, 28), "shadow": 0.0, "glow": Color("#3a8c98"), "at": Vector2(0, -30), "size": 1.0 },
	&"well": { "radius": 18.0, "length": 6.0, "shadow": 22.0, "tall": true },
	&"barn_1": { "box": Vector2(72, 28), "shadow": 0.0, "tall": true, "glow": Color("#ffb04a"), "at": Vector2(0, -12), "size": 1.0 },
	&"barn_2": { "box": Vector2(96, 28), "shadow": 0.0, "tall": true, "glow": Color("#ffb04a"), "at": Vector2(0, -56), "size": 1.3 },
	&"trough": { "box": Vector2(58, 12), "shadow": 16.0 },
	&"trough_full": { "box": Vector2(58, 12), "shadow": 16.0 },
	&"beehive": { "box": Vector2(28, 12), "shadow": 11.0 },
	&"tree_apple": { "radius": 7.0, "shadow": 22.0, "sway": true, "tall": true },
	&"tree_plum": { "radius": 7.0, "shadow": 22.0, "sway": true, "tall": true },
	&"tree_round": { "radius": 8.0, "shadow": 26.0, "sway": true, "tall": true },
	&"bush_round": { "shadow": 15.0, "sway": true },
	&"bush_berry": { "shadow": 16.0, "sway": true },
	&"flowers_pink": { "sway": true },
	&"flowers_gold": { "sway": true },
	&"flowers_blue": { "sway": true },
	&"flowers_white": { "sway": true },
	&"flowers_red": { "sway": true },
	&"sunflower_row": { "shadow": 20.0, "sway": true },
	&"weed_0": { "sway": true },
	&"weed_1": { "sway": true },
	&"tool_rack": { "radius": 5.0, "length": 24.0, "shadow": 0.0 },
	&"seed_boxes": { "radius": 8.0, "length": 24.0, "shadow": 0.0 },
	&"chop_block": { "radius": 9.0, "length": 18.0, "shadow": 0.0 },
	&"hay_stack": { "radius": 12.0, "length": 12.0, "shadow": 24.0 },
	&"mailbox": { "box": Vector2(14, 8), "shadow": 8.0 },
	&"relic_dais": { "box": Vector2(74, 34), "shadow": 32.0 },
	&"oven": { "radius": 16.0, "length": 12.0, "shadow": 0.0, "tall": true, "glow": Color("#ff8a2e"), "at": Vector2(0, -36), "size": 1.3, "live": [[&"fire_m", Vector2(-1, -31)]], "smoke": [Vector2(11, -88)] },
	&"lilies": {},
	&"rowboat": {},
	&"hay": { "box": Vector2(46, 16), "shadow": 18.0 },
	&"pumpkins": { "radius": 9.0, "shadow": 16.0 },
	&"rug_moon": {},
	&"rug_ember": {},
	&"rug_leaf": {},
	&"wall_map": {},
	&"wall_banner": {},
	&"wall_horns": {},
	&"arcon": { "box": Vector2(50, 16), "shadow": 0.0 },
	&"arcon_gold": { "box": Vector2(50, 16), "shadow": 0.0 },
	&"armchair": { "box": Vector2(48, 24), "shadow": 0.0 },
	&"fish_tank": { "box": Vector2(58, 16), "shadow": 0.0, "glow": Color("#4fc8e0"), "at": Vector2(0, -40), "size": 1.0, "live": [[&"fish", Vector2(0, -32)]] },
	&"globe": { "box": Vector2(28, 14), "shadow": 14.0 },
	&"game_table": { "box": Vector2(84, 26), "shadow": 0.0 },
	&"mill": { "radius": 24.0, "length": 12.0, "shadow": 0.0, "tall": true },
	&"alembic": { "radius": 12.0, "length": 28.0, "shadow": 0.0, "tall": true, "glow": Color("#3fd0c9"), "at": Vector2(-9, -44), "size": 1.0, "live": [[&"fire_s", Vector2(-14, -48)]] },
	&"sign": { "radius": 4.0, "shadow": 9.0 },
	&"boat": { "box": Vector2(60, 20), "shadow": 0.0, "tall": true, "glow": Color("#8d63e8"), "at": Vector2(0, -60), "size": 1.6 },
	&"nexus_heart": { "radius": 22.0, "length": 34.0, "shadow": 0.0, "tall": true, "glow": Color("#8d63e8"), "at": Vector2(0, -62), "size": 2.4, "live": [[&"fountain", Vector2(0, 1)]] },
	&"coral_red": { "radius": 7.0, "shadow": 12.0, "tall": true },
	&"coral_gold": { "radius": 7.0, "shadow": 12.0, "glow": Color("#f0953e"), "at": Vector2(0, -18), "size": 0.6 },
	&"coral_violet": { "radius": 7.0, "shadow": 13.0, "tall": true, "glow": Color("#8d63e8"), "at": Vector2(0, -22), "size": 0.8 },
	&"brain_coral": { "box": Vector2(28, 14), "shadow": 15.0 },
	&"kelp": { "shadow": 10.0, "sway": true, "tall": true },
	&"kelp_b": { "shadow": 10.0, "sway": true, "tall": true },
	&"pearl_lamp": { "radius": 6.0, "shadow": 9.0, "glow": Color("#7fe6f5"), "at": Vector2(0, -32), "size": 1.4 },
	&"great_shell": { "radius": 40.0, "length": 90.0, "shadow": 0.0, "glow": Color("#7fe6f5"), "at": Vector2(0, -40), "size": 2.8 },
	&"rock_sea": { "radius": 13.0, "shadow": 18.0 },
	&"rock_sea_b": { "radius": 7.0, "shadow": 10.0 },
	&"rock_sea_big": { "radius": 22.0, "shadow": 30.0 },
	&"pillar_sea": { "radius": 12.0, "shadow": 17.0, "tall": true },
	&"pillar_sea_broken": { "radius": 12.0, "shadow": 17.0 },
	&"wall_sea": { "radius": 11.0, "length": 24.0, "shadow": 0.0 },
	&"monolith_tide": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#3fd0c9"), "at": Vector2(0, -52), "size": 1.3 },
	&"monolith_pearl": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#bfe2f2"), "at": Vector2(0, -52), "size": 1.3 },
	&"tent_sea": { "radius": 19.0, "shadow": 28.0 },
	&"rock_quartz": { "radius": 13.0, "shadow": 18.0 },
	&"rock_quartz_b": { "radius": 7.0, "shadow": 10.0 },
	&"rock_quartz_big": { "radius": 22.0, "shadow": 30.0 },
	&"pillar_quartz": { "radius": 12.0, "shadow": 17.0, "tall": true },
	&"pillar_quartz_broken": { "radius": 12.0, "shadow": 17.0 },
	&"wall_quartz": { "radius": 11.0, "length": 24.0, "shadow": 0.0 },
	&"monolith_prism": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#8d63e8"), "at": Vector2(0, -52), "size": 1.3 },
	&"monolith_zenith": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#ffb84a"), "at": Vector2(0, -52), "size": 1.3 },
	&"crystal_violet": { "box": Vector2(30, 16), "shadow": 14.0, "glow": Color("#8d63e8"), "at": Vector2(0, -20), "size": 0.75 },
	&"crystal_cyan": { "box": Vector2(30, 16), "shadow": 14.0, "glow": Color("#3fd0c9"), "at": Vector2(0, -20), "size": 0.75 },
	&"spire_violet": { "box": Vector2(42, 22), "shadow": 22.0, "tall": true, "glow": Color("#8d63e8"), "at": Vector2(0, -44), "size": 1.15 },
	&"spire_cyan": { "box": Vector2(42, 22), "shadow": 22.0, "tall": true, "glow": Color("#3fd0c9"), "at": Vector2(0, -44), "size": 1.15 },
	&"great_prism": { "radius": 30.0, "length": 96.0, "shadow": 0.0, "glow": Color("#8d63e8"), "at": Vector2(0, -70), "size": 2.3 },
	&"prism_lamp": { "radius": 6.0, "shadow": 9.0, "glow": Color("#ffb84a"), "at": Vector2(0, -34), "size": 1.4 },
	&"trophy_quartz": { "box": Vector2(38, 16), "shadow": 0.0, "glow": Color("#54436b"), "at": Vector2(0, -48), "size": 0.8 },
	# Ruinas del Eclipse
	&"marble_column": { "radius": 12.0, "shadow": 17.0, "tall": true },
	&"marble_column_broken": { "radius": 12.0, "shadow": 17.0, "tall": true },
	&"marble_stump": { "radius": 12.0, "shadow": 17.0 },
	&"marble_rubble": { "radius": 12.0, "length": 10.0, "shadow": 16.0 },
	&"marble_rubble_b": { "radius": 12.0, "length": 10.0, "shadow": 16.0 },
	&"fallen_column": { "box": Vector2(108, 18), "shadow": 0.0 },
	&"ruin_house_a": { "box": Vector2(118, 26), "shadow": 0.0, "tall": true },
	&"ruin_house_b": { "box": Vector2(118, 26), "shadow": 0.0, "tall": true },
	&"ruin_house_c": { "box": Vector2(118, 26), "shadow": 0.0, "tall": true },
	&"ruin_wall_a": { "box": Vector2(104, 18), "shadow": 0.0 },
	&"ruin_wall_b": { "box": Vector2(104, 18), "shadow": 0.0 },
	&"veiled_statue": { "radius": 13.0, "shadow": 18.0, "tall": true },
	&"sun_lamp": { "radius": 6.0, "shadow": 9.0, "tall": true, "glow": Color("#ffb84a"), "at": Vector2(0, -74), "size": 1.4 },
	&"sun_brazier": { "radius": 10.0, "shadow": 14.0, "glow": Color("#ffb84a"), "at": Vector2(0, -38), "size": 1.5 },
	&"sundial": { "box": Vector2(40, 18), "shadow": 20.0 },
	&"feast_table": { "box": Vector2(90, 22), "shadow": 0.0, "glow": Color("#f0953e"), "at": Vector2(0, -30), "size": 0.8 },
	&"easel": { "radius": 7.0, "shadow": 11.0 },
	&"telescope": { "radius": 12.0, "shadow": 18.0, "tall": true },
	&"sunflowers": { "shadow": 15.0, "sway": true },
	&"sunflowers_b": { "shadow": 17.0, "sway": true },
	&"tree_dusk_a": { "radius": 7.0, "shadow": 24.0, "sway": true, "tall": true },
	&"tree_dusk_b": { "radius": 7.0, "shadow": 24.0, "sway": true, "tall": true },
	&"tree_dusk_c": { "radius": 7.0, "shadow": 23.0, "sway": true, "tall": true },
	&"monolith_hour": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#ffb84a"), "at": Vector2(0, -106), "size": 1.5 },
	&"trophy_eclipse": { "box": Vector2(38, 16), "shadow": 0.0, "glow": Color("#6b4d1f"), "at": Vector2(0, -48), "size": 0.8 },
	&"crystal_solar": { "box": Vector2(30, 16), "shadow": 13.0, "glow": Color("#ffb84a"), "at": Vector2(0, -20), "size": 1.4 },
	# Pantanos de Éter Negro
	&"willow_a": { "radius": 8.0, "shadow": 24.0, "sway": true, "tall": true },
	&"willow_b": { "radius": 8.0, "shadow": 24.0, "sway": true, "tall": true },
	&"willow_c": { "radius": 8.0, "shadow": 24.0, "sway": true, "tall": true },
	&"name_tree": { "radius": 20.0, "shadow": 40.0, "sway": true, "tall": true, "glow": Color("#c25fa8"), "at": Vector2(0, -90), "size": 1.5 },
	&"name_boat": { "radius": 9.0, "length": 30.0, "shadow": 0.0 },
	&"ink_reeds": { "shadow": 10.0, "sway": true },
	&"ink_reeds_b": { "shadow": 10.0, "sway": true },
	&"name_post": { "radius": 6.0, "shadow": 9.0, "tall": true },
	&"mire_bell": { "radius": 18.0, "length": 12.0, "shadow": 0.0, "tall": true, "glow": Color("#8a8a5c"), "at": Vector2(0, -56), "size": 1.3 },
	&"ink_lily": { "glow": Color("#a8406c"), "at": Vector2(0, -6), "size": 0.5 },
	&"stilt_hut_a": { "box": Vector2(108, 32), "shadow": 0.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(0, -62), "size": 0.9 },
	&"stilt_hut_b": { "box": Vector2(108, 32), "shadow": 0.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(0, -62), "size": 0.9 },
	&"mirror_mourner": { "radius": 9.0, "shadow": 13.0, "tall": true, "glow": Color("#c25fa8"), "at": Vector2(0, -34), "size": 0.6 },
	&"wax_lamp": { "radius": 5.0, "shadow": 8.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(0, -58), "size": 1.3 },
	&"mire_rock": { "radius": 13.0, "length": 6.0, "shadow": 17.0 },
	&"mire_rock_b": { "radius": 13.0, "length": 6.0, "shadow": 17.0 },
	&"drowned_root": { "radius": 12.0, "length": 22.0, "shadow": 0.0 },
	&"drowned_root_b": { "radius": 12.0, "length": 22.0, "shadow": 0.0 },
	&"monolith_names": { "box": Vector2(54, 30), "shadow": 26.0, "tall": true, "glow": Color("#c25fa8"), "at": Vector2(0, -62), "size": 1.5 },
	&"trophy_mire": { "box": Vector2(38, 16), "shadow": 0.0, "glow": Color("#6b4152"), "at": Vector2(0, -48), "size": 0.8 },
	# Cumbres Escarchadas
	&"frost_cabin_a": { "radius": 16.0, "length": 44.0, "shadow": 0.0, "tall": true },
	&"frost_cabin_b": { "radius": 16.0, "length": 44.0, "shadow": 0.0, "tall": true },
	&"rope_post": { "radius": 5.0, "shadow": 8.0, "tall": true },
	&"snow_pine_a": { "radius": 8.0, "shadow": 22.0, "sway": true, "tall": true },
	&"snow_pine_b": { "radius": 8.0, "shadow": 22.0, "sway": true, "tall": true },
	&"frost_cage": { "radius": 14.0, "shadow": 20.0, "tall": true },
	&"hook_rack": { "radius": 7.0, "length": 26.0, "shadow": 0.0, "tall": true },
	&"frozen_hand": { "radius": 9.0, "shadow": 14.0 },
	&"count_fire": { "box": Vector2(36, 18), "shadow": 14.0, "glow": Color("#ff7a2e"), "at": Vector2(0, -12), "size": 1.8 },
	&"cell_door": { "radius": 9.0, "length": 28.0, "shadow": 0.0, "tall": true },
	&"cell_lamp": { "radius": 5.0, "shadow": 8.0, "tall": true, "glow": Color("#ff7a2e"), "at": Vector2(0, -56), "size": 1.3 },
	&"winch": { "box": Vector2(46, 24), "shadow": 0.0 },
	&"ice_cluster": { "box": Vector2(42, 16), "shadow": 15.0, "glow": Color("#3f8fb8"), "at": Vector2(0, -20), "size": 0.7 },
	&"ice_cluster_b": { "box": Vector2(32, 14), "shadow": 15.0, "glow": Color("#3f8fb8"), "at": Vector2(0, -20), "size": 0.7 },
	&"snow_rock": { "radius": 13.0, "length": 8.0, "shadow": 18.0 },
	&"snow_rock_b": { "radius": 13.0, "length": 8.0, "shadow": 18.0 },
	&"monolith_count": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#3f8fb8"), "at": Vector2(0, -56), "size": 1.5 },
	&"trophy_peaks": { "box": Vector2(38, 16), "shadow": 0.0, "glow": Color("#475c63"), "at": Vector2(0, -48), "size": 0.8 },
	# La Corte del Caos
	&"needle_pillar": { "radius": 9.0, "shadow": 14.0, "tall": true },
	&"needle_pillar_b": { "radius": 9.0, "shadow": 14.0, "tall": true },
	&"great_spindle": { "radius": 14.0, "shadow": 20.0, "tall": true, "glow": Color("#d8402c"), "at": Vector2(0, -56), "size": 1.3 },
	&"porcelain_mourner": { "box": Vector2(32, 18), "shadow": 16.0, "tall": true },
	&"porcelain_mourner_b": { "box": Vector2(32, 18), "shadow": 16.0, "tall": true },
	&"porcelain_headless": { "box": Vector2(32, 18), "shadow": 16.0, "tall": true },
	&"vow_candles": { "radius": 10.0, "shadow": 14.0, "tall": true, "glow": Color("#ffb84a"), "at": Vector2(0, -56), "size": 1.5 },
	&"torn_curtain": { "radius": 6.0, "length": 34.0, "shadow": 0.0, "tall": true, "sway": true },
	&"torn_curtain_b": { "radius": 6.0, "length": 34.0, "shadow": 0.0, "tall": true, "sway": true },
	&"kintsugi_column": { "radius": 11.0, "shadow": 16.0, "tall": true },
	&"kintsugi_column_broken": { "radius": 11.0, "shadow": 16.0, "tall": true },
	&"mask_heap": { "radius": 12.0, "length": 6.0, "shadow": 16.0 },
	&"cut_threads": { "shadow": 0.0 },
	&"cut_threads_b": { "shadow": 0.0 },
	&"great_loom": { "radius": 20.0, "length": 130.0, "shadow": 0.0, "tall": true, "glow": Color("#d8402c"), "at": Vector2(0, -150), "size": 3.4 },
	&"monolith_vow": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#ffb84a"), "at": Vector2(0, -70), "size": 1.6 },
	&"trophy_court": { "box": Vector2(44, 20), "shadow": 0.0, "glow": Color("#64281f"), "at": Vector2(0, -48), "size": 1.1 },
	&"trophy_empty": { "box": Vector2(38, 16), "shadow": 0.0 },
	&"fallen_tree": { "box": Vector2(100, 18), "shadow": 0.0 },
	&"shrine_spore": { "box": Vector2(38, 16), "shadow": 17.0, "glow": Color("#3fd0c9"), "at": Vector2(0, -20), "size": 1.1 },
	&"geyser": { "radius": 20.0, "shadow": 27.0, "glow": Color("#ff7a2e"), "at": Vector2(0, -18), "size": 1.3 },
	&"weapon_rack": { "radius": 7.0, "length": 20.0, "shadow": 0.0 },
	&"ribcage": { "box": Vector2(160, 22), "shadow": 0.0, "tall": true },
	&"faceless": { "box": Vector2(42, 22), "shadow": 18.0, "tall": true },
	&"sunken_bell": { "radius": 17.0, "shadow": 24.0 },
	&"wreck": { "box": Vector2(96, 26), "shadow": 0.0 },
	&"mirror": { "box": Vector2(42, 14), "shadow": 15.0, "tall": true, "glow": Color("#3fd0c9"), "at": Vector2(0, -36), "size": 1.0 },
	&"log": { "radius": 6.0, "length": 16.0, "shadow": 0.0 },
	&"workbench": { "radius": 11.0, "length": 28.0, "shadow": 0.0 },
	&"citadel": { "shadow": 0.0, "glow": Color("#8d63e8"), "at": Vector2(0, -56), "size": 2.7, "live": [[&"veil", Vector2(0, 0)]] },
	&"smithy": { "shadow": 0.0, "glow": Color("#f0702e"), "at": Vector2(-45, -14), "size": 1.8, "live": [[&"fire_s", Vector2(-45, -8)]], "smoke": [Vector2(51, -154)] },
	&"tavern": { "shadow": 0.0, "glow": Color("#f0953e"), "at": Vector2(0, -34), "size": 1.7, "smoke": [Vector2(-1, -201)] },
	&"archive": { "shadow": 0.0, "glow": Color("#e0559a"), "at": Vector2(0, -22), "size": 1.5 },
	&"observatory": { "shadow": 0.0, "glow": Color("#e0559a"), "at": Vector2(0, -22), "size": 1.5 },
	&"pavilion": { "shadow": 0.0, "glow": Color("#f0953e"), "at": Vector2(0, -44), "size": 2.0 },
	&"town_1": { "shadow": 0.0, "glow": Color("#e0559a"), "at": Vector2(0, -22), "size": 1.4 },
	&"town_2": { "shadow": 0.0, "glow": Color("#e0559a"), "at": Vector2(0, -22), "size": 1.3 },
	&"town_3": { "shadow": 0.0, "glow": Color("#e0559a"), "at": Vector2(0, -22), "size": 1.4 },
	&"watchtower": { "radius": 18.0, "length": 8.0, "shadow": 0.0, "tall": true, "glow": Color("#8d63e8"), "at": Vector2(0, -52), "size": 0.9 },
	&"stall_fish": { "radius": 14.0, "length": 34.0, "shadow": 0.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(0, -50), "size": 1.2 },
	&"stall_cloth": { "radius": 14.0, "length": 34.0, "shadow": 0.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(0, -50), "size": 1.2 },
	&"wisteria": { "radius": 8.0, "shadow": 30.0, "sway": true, "tall": true },
	&"wisteria_rose": { "radius": 8.0, "shadow": 30.0, "sway": true, "tall": true },
	&"willow": { "radius": 8.0, "shadow": 30.0, "sway": true, "tall": true },
	&"street_lamp": { "radius": 3.0, "shadow": 7.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(17, -62), "size": 1.3 },
	&"brazier_tall": { "radius": 11.0, "shadow": 16.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(0, -56), "size": 1.7, "live": [[&"fire_m", Vector2(0, -48)]] },
	&"candles_a": { "radius": 8.0, "length": 6.0, "shadow": 0.0, "glow": Color("#f0953e"), "at": Vector2(0, -20), "size": 0.8 },
	&"candles_b": { "radius": 8.0, "length": 6.0, "shadow": 0.0, "glow": Color("#f0953e"), "at": Vector2(0, -20), "size": 0.8 },
	&"glow_lily": { "shadow": 12.0, "sway": true, "glow": Color("#3aa0f0"), "at": Vector2(0, -20), "size": 0.8 },
	&"glow_lily_b": { "shadow": 12.0, "sway": true, "glow": Color("#3aa0f0"), "at": Vector2(0, -20), "size": 0.8 },
	&"topiary": { "radius": 9.0, "shadow": 13.0, "tall": true },
	&"bush_wisteria": { "shadow": 20.0, "sway": true },
	&"bush_lilac": { "shadow": 20.0, "sway": true },
	&"ruin_arch": { "shadow": 0.0, "tall": true },
	&"statue": { "radius": 13.0, "shadow": 18.0, "tall": true, "glow": Color("#3aa0f0"), "at": Vector2(0, -56), "size": 0.9 },
	&"planter_bed": { "radius": 6.0, "length": 38.0, "shadow": 0.0 },
	&"hedge": { "radius": 7.0, "length": 22.0, "shadow": 0.0 },
	&"bench": { "radius": 7.0, "length": 15.0, "shadow": 0.0 },
	&"banner_post": { "radius": 5.0, "shadow": 8.0, "tall": true },
	&"tavern_table": { "radius": 12.0, "length": 14.0, "shadow": 24.0 },
	&"target": { "radius": 7.0, "length": 6.0, "shadow": 12.0 },
	&"wagon": { "radius": 12.0, "length": 26.0, "shadow": 30.0 },
}

@export var kind: StringName = &"tree_a":
	set(value):
		kind = value
		_rebuild()
@export var flip: bool = false:
	set(value):
		flip = value
		_rebuild()

## Dibujo propio en vez del suyo: una casa teñida (HomePaint).
var skin: Texture2D:
	set(value):
		skin = value
		_rebuild()

var _glow: Sprite2D
## Llamas, agua y humo del objeto.
var _live: Array[Node2D] = []
var _flicker: float = 0.0
## Cuánto alumbra, de 0 (apagado) a 1. Lo cambia PlazaWake.
var _lit: float = 1.0
var _broken: bool = false
## Muelle horizontal del follaje: desplazamiento de la copa y su velocidad.
var _bend: float = 0.0
var _bend_speed: float = 0.0


func _validate_property(property: Dictionary) -> void:
	if property.name == "kind":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(KINDS.keys())


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready() or not KINDS.has(kind):
		return
	var data := KINDS[kind]
	var sprite: Sprite2D = $Sprite
	sprite.texture = skin if skin != null else load(FOLDER % kind)
	sprite.offset.y = BELOW - sprite.texture.get_height() / 2.0
	sprite.flip_h = flip
	sprite.material = SWAY if data.get("sway", false) else null
	_setup_collision(data)
	_setup_glow(data)
	_setup_live(data)
	if not Engine.is_editor_hint():
		add_to_group(GROUP)
	if not Engine.is_editor_hint() and kind in BREAKABLE:
		add_to_group(REACTIVE_GROUP)
	queue_redraw()


## Lo que ocupa el dibujo de un objeto, desde su base.
static func art_rect(of: StringName) -> Rect2:
	var size := (load(FOLDER % of) as Texture2D).get_size()
	return Rect2(-size.x * 0.5, BELOW - size.y, size.x, size.y - BELOW)


## Lo que ocupa en pantalla, con su sombra y su halo.
func extent() -> Rect2:
	var sprite: Sprite2D = $Sprite
	var area := sprite.get_rect()
	# La sombra gira con el sol: se cuenta a los dos lados.
	if _casts():
		area = area.merge(Rect2(-area.size.y - area.size.x * 0.5, 0.0, area.size.y * 2.0 + area.size.x, area.size.y * 0.5))
	area.position += global_position
	if _glow != null:
		var half := GLOW.get_size() * _glow.scale * 0.5
		area = area.merge(Rect2(_glow.global_position - half, half * 2.0))
	return area.grow(12.0)


## GameMap lo oculta cuando queda fuera de la vista.
func reveal(on: bool) -> void:
	visible = on
	for node in _live:
		node.set_process(on)
	set_process(on and (_glow != null or _bend != 0.0))
	if on:
		queue_redraw()


func glows() -> bool:
	return KINDS[kind].has("glow")


func is_lit() -> bool:
	return _lit > 0.0


## Apagado, el dibujo también se oscurece: la llama pintada no engaña.
func set_lit(power: float) -> void:
	_lit = power
	($Sprite as Sprite2D).modulate = Color(0.52, 0.54, 0.72).lerp(Color.WHITE, clampf(power, 0.0, 1.0))
	# Sin lumbre no hay llama ni humo.
	for node in _live:
		node.modulate.a = clampf(power, 0.0, 1.0)


func is_tall() -> bool:
	return KINDS[kind].get("tall", false)


func is_soft() -> bool:
	return KINDS[kind].get("sway", false)


# --- Física ligera: solo local, no afecta a la partida ----------------------------------------------

func react_to(attack: TelegraphedAttack) -> void:
	if _broken or not attack.covers(global_position - Vector2(0, 6), 9.0):
		return
	var away := attack.global_position.direction_to(global_position)
	if kind in BREAKABLE:
		if attack.params.source_peer != 0 and breaking:
			_break(away)
	else:
		nudge(away.x * 7.0 if absf(away.x) > 0.2 else 5.0)
		Fx.debris(self, global_position, &"leaf", 4, away, 1.0, 18.0)


## Dobla el follaje hacia un lado; vuelve como un muelle.
func nudge(force: float) -> void:
	_bend_speed += force * 14.0
	set_process(true)


func _break(away: Vector2) -> void:
	_broken = true
	$Sprite.hide()
	$Shape.set_deferred(&"disabled", true)
	queue_redraw()
	Fx.debris(self, global_position, &"bark", 18, away, 1.3, 14.0)
	Fx.debris(self, global_position, &"dust", 6, Vector2.ZERO, 1.6, 2.0)
	Sfx.play(&"break", -4.0, global_position)
	RunRewards.prop_broken(self)


func _tick_bend(delta: float) -> void:
	_bend_speed += -_bend * 190.0 * delta
	_bend_speed *= exp(-5.0 * delta)
	_bend += _bend_speed * delta
	var sprite: Sprite2D = $Sprite
	if absf(_bend) < 0.05 and absf(_bend_speed) < 0.5:
		_bend = 0.0
		_bend_speed = 0.0
		if _glow == null:
			set_process(false)
	# Se inclina desde la base, no desde el centro.
	sprite.skew = clampf(_bend * 0.03, -0.5, 0.5)


func _setup_collision(data: Dictionary) -> void:
	var shape: CollisionShape2D = $Shape
	var radius: float = data.get("radius", 0.0)
	var length: float = data.get("length", 0.0)
	shape.rotation = 0.0
	shape.set_deferred(&"disabled", radius <= 0.0 and not data.has("box"))
	if data.has("box"):
		var box := RectangleShape2D.new()
		box.size = data.box
		shape.shape = box
		shape.position.y = -box.size.y * 0.5
		return
	if radius <= 0.0:
		return
	if length > 0.0:
		var capsule := CapsuleShape2D.new()
		capsule.radius = radius
		capsule.height = (length + radius) * 2.0
		shape.shape = capsule
		shape.rotation = PI / 2.0
	else:
		var circle := CircleShape2D.new()
		circle.radius = radius
		shape.shape = circle
	shape.position.y = -radius * 0.5


## Lo que se mueve (live: [tira, sitio]) y por dónde echa humo (smoke).
func _setup_live(data: Dictionary) -> void:
	for node in _live:
		node.queue_free()
	_live.clear()
	if Engine.is_editor_hint():
		return
	var side := Vector2(-1.0 if flip else 1.0, 1.0)
	for entry: Array in data.get("live", []):
		_live.append(LiveArt.create(entry[0], entry[1] * side))
	for at: Vector2 in data.get("smoke", []):
		_live.append(ChimneySmoke.create(at * side))
	for node in _live:
		add_child(node)


## Halo aditivo y sin CanvasModulate: brilla igual de día que con tormenta, y no hay límite de luces por objeto.
func _setup_glow(data: Dictionary) -> void:
	if is_instance_valid(_glow):
		_glow.free()
	set_process(data.has("glow") and not Engine.is_editor_hint())
	if not data.has("glow"):
		return
	_glow = Sprite2D.new()
	_glow.texture = GLOW
	_glow.material = GLOW_MATERIAL
	_glow.position = data["at"] * Vector2(-1.0 if flip else 1.0, 1.0)
	_glow.scale = Vector2.ONE * float(data["size"])
	_glow.modulate = data["glow"]
	_glow.z_index = 1
	add_child(_glow)
	_flicker = 0.10 if kind.begins_with("fireplace") or kind in [&"cauldron", &"campfire", &"lantern", &"furnace", &"oven", &"brazier", &"great_forge", &"wax_lamp", &"cell_lamp", &"count_fire", &"vow_candles", &"sun_lamp", &"sun_brazier", &"street_lamp", &"brazier_tall", &"candles_a", &"candles_b", &"smithy"] else 0.0


func _process(delta: float) -> void:
	if _bend != 0.0 or _bend_speed != 0.0:
		_tick_bend(delta)
	if not is_instance_valid(_glow):
		return
	var time := Time.get_ticks_msec() / 1000.0 + position.x
	var pulse := sin(time * 1.6) * 0.12
	if _flicker > 0.0:
		pulse = (sin(time * 11.0) + sin(time * 17.3)) * _flicker * 0.5
	# Con el día oscuro la luz pesa más.
	var darkness := 1.0 - (WeatherManager.tint * WeatherManager.ambient_tint).get_luminance()
	_glow.modulate.a = clampf(0.42 + darkness * 0.8 + pulse, 0.0, 1.0) * clampf(_lit, 0.0, 1.0)


## ¿Su sombra lleva su forma? Lo alto y lo grande; arbustos y cosas pequeñas se quedan con la mancha blanda.
func _casts() -> bool:
	var data := KINDS[kind]
	# Las algas son tan finas que su forma solo ensucia el agua.
	if kind in [&"kelp", &"kelp_b"]:
		return false
	return data.get("tall", false) or float(data.get("radius", 0.0)) >= 13.0


func _draw() -> void:
	if not KINDS.has(kind) or _broken:
		return
	var shadow: float = KINDS[kind].get("shadow", 0.0)
	var lean := DayCycle.shadow_lean() if not Engine.is_editor_hint() else 0.2
	var strength := DayCycle.shadow_strength() if not Engine.is_editor_hint() else 1.0
	var shaped := _casts()
	if shaped and strength > 0.02:
		# La propia imagen tumbada en el suelo, hacia donde la empuja el sol.
		var texture: Texture2D = ($Sprite as Sprite2D).texture
		var size := texture.get_size()
		# La de algo enorme se recorta: si no, cubriría medio claro.
		var cast := DayCycle.shadow_cast() * minf(1.0, LONGEST / size.y)
		draw_set_transform_matrix(Transform2D(Vector2(-1.0 if flip else 1.0, 0.0), -cast, Vector2.ZERO))
		draw_texture_rect(texture, Rect2(-size.x * 0.5, BELOW - size.y, size.x, size.y), false, Color(0.0, 0.0, 0.0, SHADE * strength))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if shadow > 0.0:
		# Mancha blanda en la base: lo asienta aunque no haya sol.
		var half := Vector2((1.0 + absf(lean) * 0.35), 0.44) * shadow * (0.8 if shaped else 1.08)
		draw_texture_rect(SHADOW, Rect2(Vector2(shadow * 0.42 * lean, 0.0) - half, half * 2.0), false, Color(0.04, 0.05, 0.14, 0.24 if shaped else 0.18 + 0.16 * strength))
