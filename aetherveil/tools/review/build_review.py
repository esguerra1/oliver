#!/usr/bin/env python3
"""Prepara la página de revisar dibujos (../revisar): la lista, las cabezas y las muestras de suelo.
Las imágenes no se copian: la página lee las de aetherveil/assets, así siempre enseña las últimas.
    python3 tools/review/build_review.py --godot "$GODOT"
Se queja si aparece un dibujo sin nombre: se le pone en NAMES."""
import argparse, json, pathlib, subprocess, tempfile
from PIL import Image, ImageStat

ROOT = pathlib.Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets"
OUT = ROOT.parent / "revisar"
# No son dibujos: sombras, brillos, recortes y mapas de peligro.
SKIP = {"world/glow", "world/shadow", "world/mote", "ui/portrait_mask", "ui/fill", "weather/snow", "world/whispering_grove_water", "world/island_water", "world/tufts", "weather/drift", "weather/sky"}

BODY = {"run": "Correr", "idle": "Quieto", "attack": "Golpe 1", "attack_b": "Golpe 2", "attack_c": "Remate", "thrust": "Estocada", "cast": "Conjurar",
    "spin": "Giro", "leap": "Salto", "shout": "Grito", "dash": "Esquivar", "hurt": "Recibir daño", "downed": "Derribado", "revive": "Reanimar",
    "dead": "Caído", "get_up": "Levantarse", "swap": "Cambiar arma", "drink": "Beber", "fall": "Caer", "cheer": "Celebrar", "wave": "Saludar",
    "use": "Usar", "pickup": "Recoger", "sit": "Sentado"}
FOLK = {"idle": "Quieto", "work": "Su oficio", "wave": "Saludar", "shout": "Grito", "drink": "Beber", "use": "Usar", "pickup": "Recoger", "sit": "Sentado"}
FOE = {"walk": "Andar", "idle": "Quieto", "windup": "Aviso", "strike": "Golpe", "hurt": "Recibir daño", "death": "Morir", "roar": "Rugir", "cast": "Conjurar"}
BOSS = {"idle": "Quieto", "walk": "Andar", "wake": "Despertar", "roar": "Rugir", "stun": "Aturdido", "phase": "Cambio de fase", "death": "Morir"}
FX = {"hit": "Impacto", "magic": "Magia", "fire": "Fuego", "frost": "Escarcha", "spore": "Esporas", "casting": "Conjuro", "nebula": "Nebulosa",
    "phantom": "Fantasma", "circle": "Círculo", "flame": "Llama", "vortex": "Vórtice", "midnight": "Medianoche"}
LANDS = {"whispering_grove": "Arboleda", "cinder_moor": "Páramo de ceniza", "lost_dunes": "Dunas", "sunken_sanctuary": "Santuario hundido",
    "crystal_desert": "Desierto de cristal", "eclipse_ruins": "Ruinas", "black_mire": "Pantanos", "frost_peaks": "Cumbres", "chaos_court": "Corte",
    "hub": "Plaza", "island": "Isla"}
TAILS = {"_ash": " de ceniza", "_quartz": " de cuarzo", "_sand": " de arena", "_sea": " del mar", "_ash_big": " grande de ceniza",
    "_quartz_big": " grande de cuarzo", "_sand_big": " grande de arena", "_sea_big": " grande del mar", "_ash_b": " pequeña de ceniza",
    "_quartz_b": " pequeña de cuarzo", "_sand_b": " pequeña de arena", "_sea_b": " pequeña del mar", "_ash_broken": " roto de ceniza",
    "_quartz_broken": " roto de cuarzo", "_sand_broken": " roto de arena", "_sea_broken": " roto del mar", "_broken": " roto",
    "_ember": " de brasa", "_frost": " helado", "_moon": " lunar", "_obsidian": " de obsidiana", "_pearl": " de perla", "_prism": " de prisma",
    "_spore": " de esporas", "_sun": " solar", "_tide": " de marea", "_zenith": " del cénit", "_aether": " de éter", "_cyan": " celeste",
    "_solar": " solar", "_violet": " violeta", "_gold": " dorado", "_red": " rojo", "_0": ", recién plantado", "_1": ", creciendo", "_2": ", maduro",
    "_cinder": " de la fragua", "_dunes": " de las dunas", "_grove": " de la arboleda", "_sunken": " del santuario",
    "_eclipse": " del eclipse", "_mire": " del pantano", "_peaks": " de las cumbres", "_court": " de la corte"}
STEMS = {"node_fiber": "Recurso: fibra", "node_ore": "Recurso: mineral", "node_wood": "Recurso: madera", "rock": "Roca", "pillar": "Pilar", "wall": "Muro", "monolith": "Monolito", "crystal": "Cristal", "spire": "Aguja", "coral": "Coral", "tent": "Tienda",
    "trophy": "Trofeo", "crop_cactus": "Cactus solar", "crop_ember": "Pimiento de brasa", "crop_glow": "Hongo luminoso", "crop_salt": "Coral de sal",
    "crop_wheat": "Trigo de éter", "crop_moonroot": "Raíz Lunar", "crop_stormbloom": "Flor de tormenta", "crop_sunheart": "Corazón de sol", "egg_echo": "Huevo de Eco", "run": "Viñeta: mazmorra", "tree": "Árbol"}
NAMES = {
    # Escenario
    "alembic": "Alambique", "anvil": "Yunque", "barrel": "Barril", "board": "Tablón", "boat": "Barco", "bones": "Costillas",
    "bookshelf": "Estantería", "brain_coral": "Coral cerebro", "brazier": "Brasero", "bush": "Arbusto", "bush_flower": "Arbusto con flores",
    "bush_frost": "Arbusto helado", "bush_violet": "Arbusto violeta", "cabin_1": "Cabaña 1", "cabin_2": "Cabaña 2", "cabin_3": "Cabaña 3", "cactus": "Cactus",
    "campfire": "Hoguera", "coffer": "Cofre", "crate": "Caja", "dry_bush": "Matojo seco", "fern": "Helecho", "fireplace": "Chimenea",
    "furnace": "Horno", "great_forge": "Gran Fragua", "great_idol": "Gran ídolo", "great_prism": "Gran prisma", "great_shell": "Gran concha",
    "great_tree": "Gran árbol", "home_bed": "Cama", "kelp": "Alga 1", "kelp_b": "Alga 2", "lantern": "Farol", "log": "Tronco", "mill": "Molino",
    "mushroom_big": "Seta grande", "mushroom_small": "Seta pequeña", "nexus_heart": "Corazón del Nexo", "node_fiber": "Recurso: fibra", "node_ore": "Recurso: mineral",
    "faceless": "Estatua sin cara", "fallen_tree": "Árbol caído", "geyser": "Géiser", "mirror": "Espejo",
    "ribcage": "Costillar", "shrine_spore": "Altar del bosque", "sunken_bell": "Campana hundida", "weapon_rack": "Armero",
    "seal_stone": "Piedra de los sellos", "icon": "Icono del juego", "wreck": "Barco hundido", "album": "Álbum de enemigos", "node_fiber_cinder": "Recurso: fibra (Páramo)", "node_fiber_dunes": "Recurso: fibra (Dunas)",
    "node_fiber_quartz": "Recurso: fibra (Cristal)", "node_fiber_sunken": "Recurso: fibra (Mar)", "node_ore_dunes": "Recurso: mineral (Dunas)", "node_ore_grove": "Recurso: mineral (Arboleda)",
    "node_ore_quartz": "Recurso: mineral (Cristal)", "node_ore_sunken": "Recurso: mineral (Mar)", "node_wood_cinder": "Recurso: madera (Páramo)", "node_wood_dunes": "Recurso: madera (Dunas)",
    "node_wood_quartz": "Recurso: madera (Cristal)", "node_wood_sunken": "Recurso: madera (Mar)",
    "node_solar": "Recurso: cristal solar", "node_wood": "Recurso: madera", "palm": "Palmera 1", "palm_b": "Palmera 2", "pearl_lamp": "Lámpara de perla",
    "pine": "Pino", "portal": "Portal", "pine_frost": "Pino helado", "plant": "Maceta", "prism_lamp": "Lámpara de prisma", "reeds": "Juncos",
    "rock_a": "Roca mediana", "rock_b": "Roca pequeña", "rock_big": "Roca grande", "root_arch": "Arco de raíz", "sign": "Cartel", "stall": "Puesto",
    "stand": "Pedestal", "table": "Mesa", "tent": "Tienda de campaña", "tree_a": "Árbol 1", "tree_b": "Árbol 2", "tree_burnt": "Árbol quemado 1",
    "tree_burnt_b": "Árbol quemado 2", "tree_coral": "Árbol coral", "urn": "Urna",
    # Iconos que no son un objeto de la bolsa
    "alchemy": "Alquimia", "amber": "Ámbar", "axe_1": "Hacha: habilidad 1", "axe_2": "Hacha: habilidad 2", "axe_ult": "Hacha: definitiva",
    "basic_axe": "Hacha: golpe", "basic_scythe": "Guadaña: golpe", "basic_staff": "Báculo: golpe", "book": "Libro", "boreal_trident": "Tridente Boreal",
    "germinal_crook": "Cayado Germinal",
    "chest": "Cofre", "chest_gold": "Cofre dorado", "coin": "Moneda", "compass": "Brújula", "dash": "Esquivar", "dish": "Plato", "dummy": "Muñeco de práctica",
    "egg_drop": "Huevo de Gotita", "egg_ember": "Huevo de Brasita", "egg_shade": "Huevo de Sombra", "egg_spore": "Huevo de Honguito", "food_fish": "Pescado",
    "forge_maul": "Martillo de Fragua", "fragments": "Fragmentos", "gauntlets_1": "Guanteletes: habilidad 1", "gauntlets_2": "Guanteletes: habilidad 2",
    "gauntlets_3": "Guanteletes: habilidad 3", "gift": "Regalo", "hammer": "Martillo", "home": "Casa", "island": "Isla", "key": "Llave", "kitchen": "Cocina",
    "look_aura": "Aura", "look_cape": "Capa", "look_skin": "Tinte", "look_trail": "Estela", "mannequin": "Maniquí", "map": "Mapa", "orb": "Orbe", "paw": "Huella",
    "quest": "Misión", "race_cinderforged": "Raza Cinderforged", "race_galid": "Raza Gálido", "race_mycelid": "Raza Micélido", "race_noctalid": "Raza Noctálido",
    "record": "Récord", "relic": "Reliquia", "relic_aegis": "Reliquia: escudo", "relic_breath": "Reliquia: aliento", "relic_flame": "Reliquia: llama",
    "relic_ghost": "Reliquia: fantasma", "relic_giant": "Reliquia: gigante", "relic_glass": "Reliquia: cristal", "relic_storm": "Reliquia: tormenta",
    "relic_thorns": "Reliquia: espinas", "relic_vital": "Reliquia: vida", "rest": "Descanso", "rift": "Grieta", "rod": "Caña", "rune": "Runa", "scroll": "Pergamino",
    "scythe_1": "Guadaña: habilidad 1", "scythe_2": "Guadaña: habilidad 2", "scythe_ult": "Guadaña: definitiva", "shield": "Escudo", "staff_1": "Báculo: habilidad 1",
    "staff_2": "Báculo: habilidad 2", "staff_ult": "Báculo: definitiva", "stun": "Aturdir", "tab_armor": "Pestaña: armadura",
    "tab_material": "Pestaña: materiales", "tab_use": "Pestaña: consumibles", "tab_weapon": "Pestaña: armas", "tears": "Lágrimas", "twin_fangs": "Colmillos Gemelos",
    "volt": "Rayo", "water": "Agua", "wave": "Ola", "worker": "Trabajador",
    # Interfaz y clima
    "bar": "Barra", "box": "Caja", "button": "Botón", "button_disabled": "Botón apagado", "button_hover": "Botón resaltado", "button_pressed": "Botón pulsado",
    "cursor": "Puntero", "emote_chat": "Gesto: hablar", "emote_friends": "Gesto: amigos", "emote_go": "Gesto: vamos", "emote_heart": "Gesto: corazón",
    "emote_help": "Gesto: ayuda", "emote_laugh": "Gesto: risa", "emote_skull": "Gesto: calavera", "emote_star": "Gesto: estrella", "emote_wait": "Gesto: espera",
    "emote_wave": "Gesto: saludo", "panel": "Panel", "portrait": "Marco del retrato", "ring": "Anillo", "slot": "Hueco de la bolsa", "drop": "Gota",
    "glint": "Destello", "shard": "Esquirla", "splash": "Salpicadura", "spore": "Espora",
    # Los cuatro mapas del segundo arco
    "cell_door": "Puerta de celda", "cell_lamp": "Lámpara de celda", "count_fire": "Hoguera del recuento", "cut_threads": "Hilos cortados 1",
    "cut_threads_b": "Hilos cortados 2", "drowned_root": "Raíz ahogada 1", "drowned_root_b": "Raíz ahogada 2", "easel": "Caballete",
    "fallen_column": "Columna caída", "feast_table": "Mesa de la última cena", "frost_cabin_a": "Cabaña helada 1", "frost_cabin_b": "Cabaña helada 2",
    "frost_cage": "Jaula helada", "frozen_hand": "Mano helada", "great_loom": "Gran telar", "great_spindle": "Gran huso",
    "hook_rack": "Perchero de ganchos", "ice_cluster": "Hielo 1", "ice_cluster_b": "Hielo 2", "ink_lily": "Nenúfar negro",
    "ink_reeds": "Juncos negros 1", "ink_reeds_b": "Juncos negros 2", "kintsugi_column": "Columna remendada en oro",
    "kintsugi_column_broken": "Columna remendada rota", "marble_column": "Columna de mármol", "marble_column_broken": "Columna de mármol rota",
    "marble_rubble": "Escombros de mármol 1", "marble_rubble_b": "Escombros de mármol 2", "marble_stump": "Base de mármol",
    "mask_heap": "Montón de máscaras", "mire_bell": "Campana del pantano", "mire_rock": "Roca del pantano 1", "mire_rock_b": "Roca del pantano 2",
    "mirror_mourner": "Plañidera del espejo", "name_boat": "Barca de los nombres", "name_post": "Poste de los nombres",
    "name_tree": "Árbol de los nombres", "needle_pillar": "Aguja clavada 1", "needle_pillar_b": "Aguja clavada 2",
    "porcelain_headless": "Porcelana sin cabeza", "porcelain_mourner": "Porcelana de luto 1", "porcelain_mourner_b": "Porcelana de luto 2",
    "rope_post": "Poste con cuerda", "ruin_house_a": "Casa en ruinas 1", "ruin_house_b": "Casa en ruinas 2", "ruin_house_c": "Casa en ruinas 3",
    "ruin_wall_a": "Muro en ruinas 1", "ruin_wall_b": "Muro en ruinas 2", "snow_pine_a": "Pino nevado 1", "snow_pine_b": "Pino nevado 2",
    "snow_rock": "Roca nevada 1", "snow_rock_b": "Roca nevada 2", "stilt_hut_a": "Palafito 1", "stilt_hut_b": "Palafito 2",
    "sun_brazier": "Brasero solar", "sun_lamp": "Farol solar", "sundial": "Reloj de sol", "sunflowers": "Girasoles ciegos 1",
    "sunflowers_b": "Girasoles ciegos 2", "telescope": "Telescopio", "torn_curtain": "Telón roto 1", "torn_curtain_b": "Telón roto 2",
    "tree_dusk_a": "Árbol del ocaso 1", "tree_dusk_b": "Árbol del ocaso 2", "tree_dusk_c": "Árbol del ocaso 3", "veiled_statue": "Estatua con velo",
    "vow_candles": "Velas de promesa", "wax_lamp": "Lámpara de cera", "willow_a": "Sauce 1", "willow_b": "Sauce 2", "willow_c": "Sauce 3",
    "winch": "Torno", "monolith_count": "Monolito del recuento", "monolith_hour": "Monolito de la hora", "monolith_names": "Monolito de los nombres",
    "monolith_vow": "Monolito de la promesa", "thread_spindle": "Huso del Sí",
    "house_1": "Interior de la casa 1", "house_2": "Interior de la casa 2", "house_3": "Interior de la casa 3",
    # La ciudad, la isla y los muebles (10.3)
    "archive": "Archivo", "arcon": "Arcón", "arcon_gold": "Arcón dorado", "armchair": "Sillón", "banner_post": "Poste con estandarte", "barn_1": "Establo 1",
    "barn_2": "Establo 2", "beehive": "Colmena", "bench": "Banco", "brazier_tall": "Brasero alto", "bush_berry": "Arbusto con bayas",
    "bush_lilac": "Arbusto lila", "bush_round": "Arbusto redondo", "bush_wisteria": "Arbusto de glicina", "candles_a": "Velas 1", "candles_b": "Velas 2",
    "chop_block": "Tocón con hacha", "citadel": "Ciudadela", "fish_tank": "Pecera", "flowers_blue": "Flores azules", "flowers_gold": "Flores doradas",
    "flowers_pink": "Flores rosas", "flowers_red": "Flores rojas", "flowers_white": "Flores blancas", "game_table": "Mesa de juego", "globe": "Globo del mundo",
    "glow_lily": "Lirio de luz 1", "glow_lily_b": "Lirio de luz 2", "hay": "Paca de heno", "hay_stack": "Montón de heno", "hedge": "Seto", "lilies": "Nenúfares",
    "mailbox": "Buzón", "observatory": "Observatorio", "oven": "Horno de pan", "pavilion": "Carpa del mercado", "planter_bed": "Jardinera", "pumpkins": "Calabazas",
    "rail_fence": "Valla", "rail_post": "Poste de la valla", "rail_side": "Valla de lado", "relic_dais": "Pedestal de la reliquia", "rowboat": "Bote",
    "rug_ember": "Alfombra de brasa", "rug_leaf": "Alfombra de hojas", "rug_moon": "Alfombra de luna", "ruin_arch": "Arco en ruinas",
    "seed_boxes": "Cajas de semillas", "smithy": "Herrería", "stall_cloth": "Puesto de telas", "stall_fish": "Puesto de pescado", "statue": "Estatua",
    "street_lamp": "Farol de la ciudad", "sunflower_row": "Hilera de girasoles", "target": "Diana", "tavern": "Taberna", "tavern_table": "Mesa de la taberna",
    "tool_rack": "Herramientas", "topiary": "Arbusto podado", "town_1": "Casa de la ciudad 1", "town_2": "Casa de la ciudad 2", "town_3": "Casa de la ciudad 3",
    "tree_apple": "Manzano", "tree_plum": "Ciruelo", "tree_round": "Árbol redondo", "trough": "Comedero vacío", "trough_full": "Comedero lleno", "wagon": "Carreta",
    "wall_banner": "Estandarte de pared", "wall_horns": "Cuernos de pared", "wall_map": "Mapa de pared", "watchtower": "Torre del muelle", "weed_0": "Hierbajo 1",
    "weed_1": "Hierbajo 2", "well": "Pozo", "willow": "Sauce azul", "wisteria": "Glicina morada", "wisteria_rose": "Glicina rosa", "workbench": "Banco de trabajo",
    "arcane_ring": "Círculo de la plaza", "house_rug_1": "Alfombra de la casa 1", "house_rug_2": "Alfombra de la casa 2", "house_rug_3": "Alfombra de la casa 3",
    "stage": "Tarima del personaje", "egg_beast": "Huevo de raíz", "egg_moth": "Huevo de éter",
    # Casas, establos y muebles a elegir (10.3)
    "nightstand": "Mesilla con vela",
    "barn_dunes_1": "Establo de las dunas 1", "barn_dunes_2": "Establo de las dunas 2", "barn_forge_1": "Establo de la Fragua 1",
    "barn_forge_2": "Establo de la Fragua 2", "barn_jade_1": "Establo de porcelana 1", "barn_jade_2": "Establo de porcelana 2",
    "barn_north_1": "Establo del norte 1", "barn_north_2": "Establo del norte 2", "barn_reef_1": "Establo de caracola 1",
    "barn_reef_2": "Establo de caracola 2", "barn_round_1": "Establo redondo 1", "barn_round_2": "Establo redondo 2",
    "barn_shroom_1": "Establo seta 1", "barn_shroom_2": "Establo seta 2", "bird_bath": "Bebedero de pájaros", "bonsai": "Bonsái",
    "bust": "Busto sin nombre", "cabin_arcane_1": "Casa de éter 1", "cabin_arcane_2": "Casa de éter 2", "cabin_arcane_3": "Casa de éter 3",
    "cabin_dunes_1": "Casa de las dunas 1", "cabin_dunes_2": "Casa de las dunas 2", "cabin_dunes_3": "Casa de las dunas 3",
    "cabin_forge_1": "Casa de la Fragua 1", "cabin_forge_2": "Casa de la Fragua 2", "cabin_forge_3": "Casa de la Fragua 3",
    "cabin_jade_1": "Casa de porcelana 1", "cabin_jade_2": "Casa de porcelana 2", "cabin_jade_3": "Casa de porcelana 3",
    "cabin_north_1": "Casa del norte 1", "cabin_north_2": "Casa del norte 2", "cabin_north_3": "Casa del norte 3",
    "cabin_reef_1": "Casa de caracola 1", "cabin_reef_2": "Casa de caracola 2", "cabin_reef_3": "Casa de caracola 3", "cabin_shroom_1": "Casa seta 1",
    "cabin_shroom_2": "Casa seta 2", "cabin_shroom_3": "Casa seta 3", "cauldron": "Caldero", "clock_tall": "Reloj de pie",
    "coral_gold": "Coral dorado", "counter": "Encimera de cocina", "crystal_cyan": "Cristal de éter", "desk": "Escritorio", "dovecote": "Palomar",
    "fireplace_arcane": "Chimenea de éter", "fireplace_dunes": "Chimenea de las dunas", "fireplace_forge": "Chimenea de la Fragua",
    "fireplace_jade": "Chimenea de porcelana", "floor_lamp": "Lámpara de pie", "fountain_small": "Fuente de dos tazas", "harp": "Arpa dorada",
    "home_bed_forge": "Cama de la Fragua", "home_bed_jade": "Cama de porcelana", "home_bed_leaf": "Cama del bosque",
    "home_bed_moon": "Cama con dosel", "home_bed_reef": "Cama de caracola", "house_1_adobe": "Casa 1 por dentro: barro",
    "house_1_basalt": "Casa 1 por dentro: basalto", "house_1_books": "Casa 1 por dentro: biblioteca", "house_1_china": "Casa 1 por dentro: porcelana",
    "house_1_forest": "Casa 1 por dentro: bosque", "house_1_logs": "Casa 1 por dentro: troncos", "house_1_paper": "Casa 1 por dentro: papel pintado",
    "house_1_plaster": "Casa 1 por dentro: cal", "house_1_stars": "Casa 1 por dentro: estrellas", "house_1_stone": "Casa 1 por dentro: piedra",
    "house_1_waves": "Casa 1 por dentro: olas", "house_2_adobe": "Casa 2 por dentro: barro", "house_2_basalt": "Casa 2 por dentro: basalto",
    "house_2_books": "Casa 2 por dentro: biblioteca", "house_2_china": "Casa 2 por dentro: porcelana", "house_2_forest": "Casa 2 por dentro: bosque",
    "house_2_logs": "Casa 2 por dentro: troncos", "house_2_paper": "Casa 2 por dentro: papel pintado", "house_2_plaster": "Casa 2 por dentro: cal",
    "house_2_stars": "Casa 2 por dentro: estrellas", "house_2_stone": "Casa 2 por dentro: piedra", "house_2_waves": "Casa 2 por dentro: olas",
    "house_3_adobe": "Casa 3 por dentro: barro", "house_3_basalt": "Casa 3 por dentro: basalto", "house_3_books": "Casa 3 por dentro: biblioteca",
    "house_3_china": "Casa 3 por dentro: porcelana", "house_3_forest": "Casa 3 por dentro: bosque", "house_3_logs": "Casa 3 por dentro: troncos",
    "house_3_paper": "Casa 3 por dentro: papel pintado", "house_3_plaster": "Casa 3 por dentro: cal", "house_3_stars": "Casa 3 por dentro: estrellas",
    "house_3_stone": "Casa 3 por dentro: piedra", "house_3_waves": "Casa 3 por dentro: olas", "house_floor_1_carpet": "Suelo de la casa 1: moqueta",
    "house_floor_1_checker": "Suelo de la casa 1: damero", "house_floor_1_flags": "Suelo de la casa 1: losas",
    "house_floor_1_lava": "Suelo de la casa 1: rescoldo", "house_floor_1_mosaic": "Suelo de la casa 1: mosaico",
    "house_floor_1_moss": "Suelo de la casa 1: musgo", "house_floor_1_parquet": "Suelo de la casa 1: espiga",
    "house_floor_1_planks": "Suelo de la casa 1: tablas", "house_floor_1_sky": "Suelo de la casa 1: cielo",
    "house_floor_2_carpet": "Suelo de la casa 2: moqueta", "house_floor_2_checker": "Suelo de la casa 2: damero",
    "house_floor_2_flags": "Suelo de la casa 2: losas", "house_floor_2_lava": "Suelo de la casa 2: rescoldo",
    "house_floor_2_mosaic": "Suelo de la casa 2: mosaico", "house_floor_2_moss": "Suelo de la casa 2: musgo",
    "house_floor_2_parquet": "Suelo de la casa 2: espiga", "house_floor_2_planks": "Suelo de la casa 2: tablas",
    "house_floor_2_sky": "Suelo de la casa 2: cielo", "house_floor_3_carpet": "Suelo de la casa 3: moqueta",
    "house_floor_3_checker": "Suelo de la casa 3: damero", "house_floor_3_flags": "Suelo de la casa 3: losas",
    "house_floor_3_lava": "Suelo de la casa 3: rescoldo", "house_floor_3_mosaic": "Suelo de la casa 3: mosaico",
    "house_floor_3_moss": "Suelo de la casa 3: musgo", "house_floor_3_parquet": "Suelo de la casa 3: espiga",
    "house_floor_3_planks": "Suelo de la casa 3: tablas", "house_floor_3_sky": "Suelo de la casa 3: cielo", "kegs": "Toneles",
    "koi_pond": "Estanque de peces", "pet_bed": "Cesta de mascota", "piano": "Piano", "potion_shelf": "Estante de pociones",
    "rail_fence_hedge": "Valla de seto", "rail_fence_iron": "Valla de hierro", "rail_fence_picket": "Valla de estacas",
    "rail_fence_stone": "Valla de piedra", "rail_post_hedge": "Poste de seto", "rail_post_iron": "Poste de hierro",
    "rail_post_picket": "Poste de estacas", "rail_post_stone": "Poste de piedra", "rail_side_hedge": "Valla de lado de seto",
    "rail_side_iron": "Valla de lado de hierro", "rail_side_picket": "Valla de lado de estacas", "rail_side_stone": "Valla de lado de piedra",
    "rose_arch": "Arco de rosas", "rug_rose": "Alfombra de rosas", "rug_star": "Alfombra de medianoche", "rug_sun": "Alfombra del desierto",
    "rug_tide": "Alfombra de marea", "scarecrow": "Espantapájaros", "screen": "Biombo del mar", "snow_golem": "Muñeco de nieve", "sofa": "Sofá",
    "spire_violet": "Aguja de amatista", "stone_lantern": "Farol de piedra", "swing": "Columpio", "tea_table": "Mesita de té",
    "totem": "Tótem de guardianes", "tree_violet": "Árbol violeta", "trophy_empty": "Pedestal vacío", "vase": "Jarrón remendado",
    "wall_clock": "Cuco", "wall_marine": "Marina", "wall_mirror": "Espejo de sol", "wall_portrait": "Retrato sin cara", "wall_shelf": "Balda",
    "wall_swords": "Blasón", "wall_tapestry": "Tapiz del árbol", "wardrobe": "Ropero",
}


def spanish(key: str) -> str:
    if key in NAMES:
        return NAMES[key]
    for stem in sorted(STEMS, key=len, reverse=True):
        if key.startswith(stem) and key[len(stem):] in TAILS:
            return STEMS[stem] + TAILS[key[len(stem):]]
    return STEMS.get(key, "")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    godot = parser.parse_args().godot
    (OUT / "cabezas").mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        listing = pathlib.Path(folder) / "juego.json"
        subprocess.run([godot, "--headless", "--path", str(ROOT), "--script", "res://tools/review/export.gd", "--", str(listing), str(OUT / "cabezas")],
            check=True, timeout=120, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        game = json.loads(listing.read_text())
    groups: dict[str, list] = {}
    nameless: list[str] = []

    def add(group: str, file: str, name: str, **more) -> None:
        if not name:
            nameless.append(file)
        groups.setdefault(group, []).append({"id": file, "name": name, **more})

    def clips(names: dict, source: dict) -> list:
        return [[label, *source[key]] for key, label in names.items()]

    def still(group: str, folder: str, names: dict | None = None) -> None:
        for path in sorted((ASSETS / folder).glob("*.png")):
            file = f"{folder}/{path.stem}"
            if file not in SKIP and not path.stem.endswith("_hazard"):
                add(group, file, NAMES.get(path.stem) or (names or {}).get(path.stem) or spanish(path.stem))

    cells = game["boss_frames"]

    def boss(key: str) -> dict:
        """Animaciones de un jefe: las comunes y sus cinco ataques, cada uno por su nombre."""
        acts = [[f"Ataque: {name}", cells["first"] + i * cells["act"], cells["act"], 7, True] for i, name in enumerate(cells["acts"][key])]
        common = clips(BOSS, game["boss_clips"])
        return {"kind": "boss", "clips": common[:2] + acts + common[2:]}

    foe = clips(FOE, game["enemy_clips"])
    # El sexto número es la fila: las tres últimas no miran a ningún lado.
    pet = [["Andar", 0, 8, 13, True], ["Quieto", 8, 4, 5, True], ["Comer", 0, 4, 7, True, 5], ["Dormir", 4, 4, 2.4, True, 5], ["Alegrarse", 8, 4, 7, True, 5]]
    # Todo dibujo de criatura entra por su archivo, también uno que aún no esté en el bestiario.
    for path in sorted((ASSETS / "enemies").glob("*.png")):
        key = path.stem
        group = "Jefes" if key in game["bosses"] else "Enemigos"
        add(group, f"enemies/{key}", game["bosses"].get(key) or game["enemies"].get(key, ""), **(boss(key) if key in game["bosses"] else {"kind": "foe"}))
    for key, name in game["pets"].items():
        for form in range(3):
            add("Mascotas", f"enemies/pets/{key}_{form}", f"{name}: {game['pet_forms'][form].lower()}", kind="pet", clips=pet)
    for key, name in game["races"].items():
        add("Personajes", f"characters/{key}", name, kind="body", race=key)
    for key, name in game["people"].items():
        add("Vecinos", f"characters/people/{key}", name, kind="body", clips=clips(FOLK, game["body_clips"]))
    for key, name in game["weapons"].items():
        add("Armas", f"weapons/{key}", name, kind="body", race="galid", weapon=True)
    for key, (columns, rows, frames) in game["sheets"].items():
        add("Efectos", f"vfx/fx_{key}", FX.get(key, ""), kind="fx", grid=[columns, rows, frames, 30])
    add("Efectos", "vfx/lightning_strike", "Rayo", kind="fx", grid=[8, 6, 46, 18])
    still("Escenario", "world/props")
    still("Mapas", "world", {f"{key}_ground": f"Suelo: {name}" for key, name in LANDS.items()})
    still("Iconos", "icons", game["icons"])
    still("Interfaz", "ui")
    still("Interfaz", "weather")
    if nameless:
        raise SystemExit("Sin nombre: " + ", ".join(nameless))

    # Un trozo de suelo de cada zona, para ver cada dibujo donde de verdad va a estar.
    size = 160
    strip = Image.new("RGB", (size * len(LANDS), size))
    for i, land in enumerate(LANDS):
        ground = Image.open(ASSETS / f"world/{land}_ground.png").convert("RGB")
        # El trozo más liso: sin muros ni caminos cortados.
        spots = [ground.crop((x, y, x + size, y + size)) for x in range(200, ground.width - 200 - size, 40) for y in range(200, ground.height - 200 - size, 40)]
        strip.paste(min(spots, key=lambda spot: ImageStat.Stat(spot.convert("L")).stddev[0]), (size * i, 0))
    strip.save(OUT / "suelos.png", optimize=True)

    data = {"version": game["version"], "groups": [[name, groups[name]] for name in ("Enemigos", "Jefes", "Personajes", "Vecinos", "Armas", "Mascotas", "Efectos", "Escenario",
        "Mapas", "Iconos", "Interfaz")], "foe": foe, "body": clips(BODY, game["body_clips"]), "at": game["at"], "bodies": game["body_frames"], "foes": game["enemy_frames"], "cells": {key: cells[key] for key in ("count", "cell", "foot", "at", "sizes")}, "inks": game["inks"], "eyes": game["eyes"], "grounds": list(LANDS.values())}
    (OUT / "dibujos.json").write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")))
    print("revisar:", sum(map(len, groups.values())), "dibujos")


main()
