"""Pinta el terreno de las incursiones y calcula su colisión y la colocación de los objetos.

  python3 tools/world/build_grove.py [grove|cinder|dunes|sunken|quartz|eclipse]    Arboleda Susurrante (por defecto) o cualquiera de las otras incursiones
  python3 tools/world/build_grove.py             suelo, agua y colisión
  python3 tools/world/build_grove.py --scene     además reescribe los objetos (whispering_grove_props.tscn);
                                                 borra lo que hayas movido a mano en el editor

El mapa se describe abajo con formas (REGIONS, PATHS, POND...). Cada píxel de suelo tiene una altura en píxeles y se
proyecta hacia arriba: los acantilados, escalones y taludes salen solos de esa altura.
Los mapas comparten el método y el Santuario; cambian la distribución, la paleta, los objetos y el suelo peligroso
(grietas de lava o arenas movedizas), que se guarda en una máscara pequeña que lee GameMap.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..')
NORTH = 140                                    # lo que se añadió al norte para los Santuarios grandes
SOUTH = 1120 if 'eclipse' in sys.argv else 0   # los mapas largos crecen hacia el sur: el Santuario no se mueve
W, H, OX, OY = 1440, 1300 + NORTH + SOUTH, 720, 1040 + NORTH      # tamaño y dónde cae el (0, 0) del juego: el Campamento
LEVEL = 30                                     # alto de un acantilado
BIOME = next((q for q in sys.argv[1:] if q in ('grove', 'cinder', 'dunes', 'sunken', 'quartz', 'eclipse')), 'grove')
CINDER, DUNES, SUNKEN, QUARTZ, ECLIPSE = (BIOME == q for q in ('cinder', 'dunes', 'sunken', 'quartz', 'eclipse'))
FILE = dict(grove='whispering_grove', cinder='cinder_moor', dunes='lost_dunes', sunken='sunken_sanctuary', quartz='crystal_desert', eclipse='eclipse_ruins')[BIOME]
SEED = dict(grove=0, cinder=100, dunes=200, sunken=300, quartz=400, eclipse=500)[BIOME]
rng = np.random.default_rng(7)
RND = random.Random(7)

SANCT = (0, -680)
# Cada incursión se recorre de otra manera; lo único común es la escalinata. CAMP: la llegada. RUINS y GLADE: los dos monolitos.
# REGIONS: claros (elipses a ras de suelo). PATHS: el camino, que también abre paso. ROCKS: mesetas que se rodean. Los números van a juego con Biomes.
LAYOUT = dict(
    grove=dict(                                 # un sendero en S que sube por el bosque
        camp=(-500, 110), cross=(0, -325), ruins=(-490, -115), glade=(505, -50), rooms=((-500, 110, 165, 105), (0, -325, 125, 66), (-490, -115, 160, 112), (505, -50, 165, 135), (60, 120, 120, 84), (40, -100, 105, 74)),
        paths=(((-720, 90), (-500, 110), (-250, 150), (60, 115), (300, 150), (470, 90), (505, -50)), ((505, -50), (330, -105), (40, -90), (-230, -75), (-490, -115)), ((-490, -115), (-420, -265), (-210, -318), (0, -325), (0, -470)))),
    cinder=dict(                                # un anillo alrededor de un lago de lava, con un puente de piedra que lo corta
        camp=(430, 130), cross=(0, -335), ruins=(-490, -90), glade=(475, -215), rooms=((430, 130, 180, 100), (0, -335, 135, 62), (-490, -90, 165, 135), (475, -215, 165, 115), (0, -105, 430, 200)),
        paths=(((720, 120), (430, 130), (150, 120), (-170, 125), (-400, 50), (-490, -90)), ((-490, -90), (-360, -260), (-170, -315), (0, -335), (0, -470)), ((0, -335), (240, -305), (475, -215)), ((475, -215), (540, -40), (430, 130)))),
    dunes=dict(                                 # un mar de arena sin paredes: se cruza por donde se quiera
        camp=(-540, 70), cross=(0, -335), ruins=(-345, -225), glade=(440, 45), rooms=((-60, -70, 600, 250), (-540, 70, 150, 95), (0, -335, 170, 62), (440, 45, 210, 150), (-345, -225, 200, 125), (440, -190, 180, 110)),
        paths=(((-720, 60), (-540, 70), (-430, -60), (-345, -225)), ((-345, -225), (-170, -275), (0, -335), (0, -470)), ((-540, 70), (-260, 125), (60, 130), (440, 45)), ((440, 45), (330, -130), (170, -270), (0, -335)))),
    sunken=dict(                                # islas de piedra unidas por pasarelas, en una laguna que se puede vadear
        camp=(545, 115), cross=(0, -335), ruins=(-500, -60), glade=(420, -225), rooms=((0, -70, 610, 245), (545, 115, 130, 90), (0, -335, 150, 62), (-500, -60, 170, 135), (420, -225, 190, 120)),
        paths=(((720, 110), (545, 115), (290, 55), (20, -75)), ((20, -75), (-225, 110), (-500, -60)), ((-500, -60), (-330, -255), (-150, -300), (0, -335), (0, -470)), ((20, -75), (200, -165), (420, -225)), ((420, -225), (220, -330), (0, -335)), ((545, 115), (580, -60), (420, -225)))),
    quartz=dict(                                # un cañón en zigzag, como un rayo
        camp=(-560, 130), cross=(0, -340), ruins=(-385, -215), glade=(545, -70), rooms=((-560, 130, 135, 95), (0, -340, 130, 58), (-385, -215, 158, 142), (545, -70, 150, 130), (-120, 130, 112, 72), (115, -125, 105, 72), (325, 140, 105, 70)),
        paths=(((-720, 130), (-560, 130), (-475, -40), (-385, -215)), ((-385, -215), (-250, -40), (-120, 130)), ((-120, 130), (0, 0), (115, -125)), ((115, -125), (220, 20), (325, 140)), ((325, 140), (440, 50), (545, -70)), ((545, -70), (470, -250), (260, -322), (0, -340), (0, -470)))),
    eclipse=dict(                               # una ciudad: calle, plaza, dos barrios en círculo y una avenida que sube al eclipse
        camp=(0, 1270), cross=(0, -335), ruins=(-465, 190), glade=(470, 190),
        rooms=((0, 1270, 150, 90), (0, 640, 215, 138), (-470, 650, 165, 110), (-520, 420, 80, 70), (-465, 190, 180, 128), (470, 650, 165, 120), (470, 190, 180, 130), (0, 305, 125, 62), (0, 150, 104, 110), (0, -55, 205, 122), (0, -335, 172, 78)),
        paths=(((0, 1380), (0, 1270), (-62, 1130), (48, 985), (-30, 850), (0, 640)), ((0, 640), (-235, 660), (-470, 650)), ((-470, 650), (-570, 540), (-520, 420), (-440, 320), (-465, 190)), ((-465, 190), (-250, 270), (0, 305)),
               ((0, 640), (235, 660), (470, 650)), ((470, 650), (480, 440), (470, 190)), ((470, 190), (250, 270), (0, 305)), ((0, 640), (0, 305), (0, -470)))))[BIOME]
ROCKS = dict(dunes=((-215, -95, 92, 42), (120, -95, 84, 40), (-90, 35, 70, 30), (265, -215, 62, 30), (545, -95, 56, 26)), sunken=((-215, -95, 66, 30), (330, -60, 62, 28))).get(BIOME, ())
CAMP, CROSS, RUINS, GLADE, REGIONS, PATHS = (LAYOUT[q] for q in ('camp', 'cross', 'ruins', 'glade', 'rooms', 'paths'))
POND = (GLADE[0] + 62, GLADE[1] + 48, 66, 42) if BIOME == 'grove' else (5000, 5000, 88, 56)
# Dos tramos más por mapa con su propio suelo (x, y, radios, colores) y lo que crece en ellos: (x, y, radio, objetos, cuántos).
TINTS = dict(
    grove=((60, 125, 265, 105, '#3b3444 #544049 #74524c #95694f #c2925c'), (40, -100, 280, 92, '#141c33 #1b2740 #24344d #30455b #4a6a78')),
    cinder=((-170, 130, 250, 105, '#4a454c #5f595e #767072 #918a88 #b8b0a8'), (-320, -275, 215, 105, '#3a2018 #54301f #6e4226 #8d5a30 #c08a48')),
    dunes=((20, 130, 270, 112, '#8a4030 #a8523a #c46a48 #da8a5e #f0b488'), (180, -240, 210, 105, '#a89a88 #c4b6a0 #dccfb6 #eee4cc #fffaea')),
    sunken=((-225, 112, 170, 100, '#5a2f4a #7c4058 #a05a68 #c47e80 #f0b4a4'), (-320, -262, 200, 92, '#14263e #1c3450 #284862 #386078 #5a8a98')),
    quartz=((-120, 95, 190, 140, '#3a3058 #4b3f6e #5f5284 #776a9a #9f94b8'), (325, 100, 180, 140, '#21464f #2d5d65 #40737a #5b8d8f #8fb8b2')),
    eclipse=((-520, 430, 230, 180, '#241634 #2f1d40 #3d284c #503658 #6d4a68'), (0, 1230, 420, 170, '#5a2c40 #70384a #8a4a4e #a86252 #d89458')))[BIOME]
# Cada cosa, por algo: PATCH es lo que crece (x, y, radio, objetos, cuántos, dónde), ROWS lo que alguien construyó a los dos lados del
# camino (puntos, objetos, cada cuánto) y SETS las escenas colocadas a mano.
PATCH = dict(
    grove=((60, 120, 250, ('bush_flower', 'fern', 'mushroom_small', 'log'), 12, 'dry'), (40, -95, 270, ('crystal_aether', 'bush_violet', 'mushroom_small', 'bush_violet'), 14, 'dry')),
    cinder=((-150, 130, 220, ('rock_ash_b', 'rock_ash', 'crystal_ember'), 9, 'dry'), (430, -200, 190, ('crystal_obsidian', 'rock_ash_b', 'crystal_obsidian'), 10, 'dry')),
    dunes=((20, 125, 260, ('bones', 'bones', 'rock_sand_b'), 10, 'dry'), (-500, 30, 180, ('palm', 'dry_bush', 'palm_b'), 8, 'dry'), (20, -50, 260, ('rock_sand', 'dry_bush', 'rock_sand_b'), 9, 'dry')),
    sunken=((-225, 112, 130, ('coral_red', 'coral_gold', 'coral_violet', 'brain_coral'), 12, 'dry'), (-225, 90, 200, ('coral_red', 'coral_violet', 'kelp'), 9, 'wet'), (120, -20, 330, ('kelp', 'kelp_b', 'rock_sea_b', 'kelp'), 22, 'wet')),
    quartz=((-120, 100, 180, ('crystal_violet', 'crystal_violet', 'rock_quartz_b'), 13, 'dry'), (325, 100, 180, ('crystal_cyan', 'crystal_cyan', 'rock_quartz_b'), 13, 'dry')), eclipse=())[BIOME]
ROWS = dict(
    grove=((((-380, -285), (-210, -318), (-90, -323)), ('pillar_broken', 'pillar', 'pillar_broken'), 82),),
    cinder=(),
    dunes=((((350, -105), (170, -270), (70, -318)), ('pillar_sand_broken', 'pillar_sand', 'wall_sand', 'pillar_sand_broken', 'urn'), 58),),
    sunken=((((230, 25), (20, -75), (-120, 32)), ('pillar_sea_broken', 'pillar_sea', 'pillar_sea_broken'), 84), (((-350, -235), (-150, -300)), ('pillar_sea', 'wall_sea', 'pillar_sea_broken', 'urn'), 52)),
    quartz=((((470, -250), (260, -322), (80, -338)), ('mirror', 'pillar_quartz_broken', 'mirror', 'pillar_quartz'), 70),), eclipse=())[BIOME]
SETS = dict(
    grove=(('fallen_tree', 70, 74), ('shrine_spore', 30, -146), ('log', -60, 92)),
    cinder=(('furnace', -352, -300), ('anvil', -306, -306), ('weapon_rack', -232, -232), ('crate', -268, -326), ('crate', -254, -318), ('brazier', -400, -262), ('anvil', -290, -226),
            ('geyser', -60, 70), ('geyser', -190, 74), ('geyser', -20, 176), ('geyser', -232, 172), ('brazier', -76, 24), ('brazier', 24, 24), ('brazier', -26, -214), ('brazier', 74, -214)),
    dunes=(('ribcage', 110, 66), ('faceless', 175, -196), ('faceless', 290, -222)),
    sunken=(('crate', 585, 60), ('crate', 600, 68), ('barrel', 612, 58), ('boat', 470, 168), ('wreck', 92, 48), ('sunken_bell', -250, -216)),
    quartz=(), eclipse=())[BIOME]
# Medio ancho del paso y lo mínimo que queda en el punto más estrecho: una esquiva recorre unos 55 px y un círculo rojo mide unos 40 de radio.
WIDTH, NARROW = dict(quartz=(70, 54), grove=(76, 58), sunken=(56, 30), eclipse=(54, 40)).get(BIOME, (60, 34))
# Claros para pelear: suelo pisado y sin nada sólido, en los cruces y las curvas (x, y, medio ancho, medio alto).
OPEN = dict(
    grove=((-250, 138, 76, 50), (290, 138, 84, 54), (-230, -80, 84, 52), (215, -98, 78, 50), (-400, -250, 66, 48)),
    quartz=((-462, -50, 66, 46), (-120, 118, 92, 58), (0, 0, 66, 46), (115, -112, 92, 58), (325, 126, 92, 58), (455, 40, 66, 46), (455, -250, 72, 46))).get(BIOME, ())
# El Santuario: medio ancho, medio alto y forma (2 elipse, más alto más cuadrado, más bajo más en rombo). Ha de coincidir con «lair_size» en Biomes.
ARENA_X, ARENA_R, ARENA_N = dict(grove=(285, 240, 2.0), cinder=(290, 240, 3.6), dunes=(350, 240, 2.1), sunken=(310, 240, 2.3), quartz=(330, 240, 1.55), eclipse=(340, 240, 2.0))[BIOME]
STAIRS = (-46, 46, -462, -402)                 # x0, x1, y arriba, y abajo


# ---------------------------------------------------------------- ruido y campos
def noise(cell, seed):
    """Ruido de valor suave, entre -1 y 1."""
    h = H - NORTH
    g = np.random.default_rng(seed + SEED).uniform(-1, 1, (h // cell + 3, W // cell + 3))
    y, x = np.mgrid[0:h, 0:W] / cell
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return np.pad((g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u, ((NORTH, 0), (0, 0)), 'reflect')


Y, X = np.mgrid[0:H, 0:W].astype(float)
X, Y = X - OX, Y - OY
N8, N16, N40, N90 = noise(8, 1), noise(17, 2), noise(41, 3), noise(93, 4)
WARP = 15 * N40 + 7 * N16 + 2.5 * N8


def ellipse(x, y, rx, ry):
    """Distancia aproximada en píxeles al borde: negativa dentro."""
    k = np.hypot((X - x) / rx, (Y - y) / ry)
    return (k - 1) * min(rx, ry)


def polyline(points):
    d = np.full((H, W), 1e9)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        t = np.clip(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)
        d = np.minimum(d, np.hypot(X - ax - t * (bx - ax), Y - ay - t * (by - ay)))
    return d


path = np.minimum.reduce([polyline(p) for p in PATHS])
trod = np.minimum.reduce([path] + [ellipse(*q) + 36 for q in OPEN])                 # como «path», pero los claros también cuentan como camino
arena = (np.abs((X - SANCT[0]) / ARENA_X) ** ARENA_N + np.abs((Y - SANCT[1]) / ARENA_R) ** ARENA_N) ** (1 / ARENA_N) * ARENA_R      # 0 en el centro, ARENA_R en el borde
low = np.minimum.reduce([ellipse(*r) for r in REGIONS] + [path - WIDTH]) + WARP
low = np.minimum.reduce([low, path - NARROW] + [ellipse(x, y, rx + 20, ry + 20) for x, y, rx, ry in OPEN])
for q in ROCKS:
    low = np.maximum(low, np.minimum(-ellipse(*q), path - 40) + WARP * .5)
high = np.minimum(arena - ARENA_R, np.maximum(np.abs(X) - 74, np.abs(Y + 480) - 40)) + WARP * .35
stairs = (X >= STAIRS[0]) & (X < STAIRS[1]) & (Y >= STAIRS[2]) & (Y < STAIRS[3])

height = np.full((H, W), LEVEL)
height[low < 0] = 0
north = Y < -430 + 10 * N40                                                      # la mitad norte sube un nivel
height[north] = LEVEL * 2
height[high < 0] = LEVEL
DAIS_Y = SANCT[1] - 212
DAIS = np.maximum(np.abs(X) - 92, np.abs(Y - DAIS_Y) - 42) + 5 * np.clip(np.abs(X) / 92, 0, 1) ** 4 * 3
if QUARTZ:                                     # el estrado del Oráculo: nadie sube, y desde allí domina toda la arena
    height[DAIS < 0] = LEVEL + 22
steps = 10
tread = np.clip(np.floor((Y - STAIRS[2]) / (STAIRS[3] - STAIRS[2]) * steps), 0, steps - 1)
height = np.where(stairs, np.round(LEVEL * (1 - (tread + 1) / (steps + 1))), height).astype(int)
approach = (np.abs(X) < 58) & (Y >= STAIRS[3]) & (Y < STAIRS[3] + 60)
height[approach] = 0

# ---------------------------------------------------------------- proyección: qué trozo de suelo se ve en cada píxel
top, face_k, g_y = np.zeros((H, W), bool), np.zeros((H, W), int), np.zeros((H, W), int)
rows = np.arange(H)[:, None]
for k in range(0, LEVEL * 2 + 1):
    src = np.where(rows + k < H, rows + k, 2 * (H - 1) - rows - k)
    hh = height[src, np.arange(W)[None, :]]
    hit = hh >= k
    top[hit], face_k[hit] = (hh == k)[hit], (hh - k)[hit]
    g_y[hit] = np.broadcast_to(src, (H, W))[hit]
gx = np.broadcast_to(np.arange(W), (H, W))
at = lambda field: field[g_y, gx]                                               # del suelo a la pantalla
seen = at(height) - face_k                                                      # altura visible en cada píxel

# ---------------------------------------------------------------- colores
hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in s.split()], np.uint8)
GRASS = hx('#1f4148 #27504f #2f5e55 #3b6f5c #4d8567')
SPORE = hx('#2a2f4d #373a5a #454566 #575173 #746589')
FROST = hx('#31597a #417090 #5488a3 #74a6b8 #a9d0d6')
DIRT = hx('#3a3546 #4b4351 #5d525b #706368 #8b7b78')
SLAB = hx('#30364f #424a63 #535d75 #68748a #8a96a5')
ROCK = hx('#1d2138 #2a3049 #3a425c #4e5872 #6b7890')
WATER = hx('#16405a #1b5168 #236679 #3a8a92')
if CINDER:
    GRASS, SPORE, FROST = hx('#2b2430 #3a3039 #493d43 #5c4d50 #75635f'), hx('#331f28 #462a30 #5a3638 #734843 #966153'), hx('#241f36 #322b49 #433a5d #594d76 #7c6d99')
    DIRT, SLAB = hx('#1f1a25 #2c252f #3b3239 #4d4247 #675a5a'), hx('#1b1722 #2a232f #393039 #4c4147 #6b5b5b')
    ROCK, WATER = hx('#120e18 #1f1822 #30252d #473639 #67504c'), hx('#8a1f18 #c9391a #f2701f #ffb23c')
elif DUNES:
    GRASS, SPORE, FROST = hx('#a8703f #c18a4e #d5a263 #e5b979 #f5d79a'), hx('#97633f #b17a49 #c8935a #dbab70 #efca90'), hx('#8f7460 #a98c72 #c0a486 #d4bb9b #ecd9b8')
    DIRT, SLAB = hx('#8a5a37 #a57044 #ba8453 #cc9a67 #e3b983'), hx('#7a5038 #a37449 #bb8d5c #cfa673 #ebcb97')
    ROCK, WATER = hx('#59342a #7a4a32 #9b653f #bb8551 #dba86c'), hx('#6b4630 #7d5439 #936844 #b0844f')
elif SUNKEN:
    GRASS, SPORE, FROST = hx('#1c4a58 #27626c #357a7e #4b9690 #8ccdb8'), hx('#3c3358 #51456e #6a5a86 #87749e #c0a8c8'), hx('#24587a #33749a #4a92b0 #72b4c6 #b4e2e2')
    DIRT, SLAB = hx('#2c5058 #3d6a6e #528480 #6fa094 #a4cdb4'), hx('#1f4a58 #347078 #46888a #5ea29c #9cd4c0')
    ROCK, WATER = hx('#0f2c40 #183f54 #24586c #37788a #64a8ac'), hx('#165a7c #1d7894 #2c9aac #62c8c8')
elif QUARTZ:
    GRASS, SPORE, FROST = hx('#85583a #9a6c45 #ab8154 #bc9769 #d4b68c'), hx('#7c5044 #936551 #a67c63 #b8937a #d0b298'), hx('#82694e #98805f #aa9574 #bba98a #d4c6a8')
    DIRT, SLAB = hx('#8a5834 #c69458 #d6a96a #e2bb7e #f4d8a2'), hx('#7a5a6c #a07c80 #bc9a92 #d2b4a6 #f0dcc6')
    ROCK, WATER = hx('#2c1d38 #43304a #5d4655 #7c6263 #a88c7c'), hx('#453c70 #5a5290 #5d83a0 #8db4b8')
elif ECLIPSE:
    GRASS, SPORE, FROST = hx('#3e1e3c #4a2444 #5c2c4a #713a4e #8a4c52'), hx('#4a2030 #5c2a38 #743a40 #8c4c48 #b06a50'), hx('#2c2148 #382b56 #483866 #5c4a78 #7c6a98')
    DIRT, SLAB = hx('#4a3048 #8f7886 #a38c94 #b9a3a2 #d8c8c0'), hx('#4a3048 #8f7886 #a38c94 #b9a3a2 #e6d6ca')
    ROCK, WATER = hx('#1a0f26 #2b1a38 #43294a #5f3c58 #8f6c78'), hx('#120a20 #1e1232 #2c1c46 #6a4a78')
img = np.zeros((H, W, 3), np.uint8)
grid = lambda n: (at(X).astype(int) // n, at(Y).astype(int) // n)


def bands(v, *cuts):
    return np.digitize(v, cuts)


def scatter(dist, tries, seed):
    """Puntos con separación mínima: textura regular sin que los grupos se toquen."""
    r, cell, seen_, out = random.Random(seed), dist / 1.42, {}, []
    for _ in range(tries):
        x, y = r.uniform(4, W - 5), r.uniform(4, H - 5)
        i, j = int(x / cell), int(y / cell)
        if all((x - p[0]) ** 2 + (y - p[1]) ** 2 >= dist * dist for a in range(i - 2, i + 3) for b in range(j - 2, j + 3) for p in seen_.get((a, b), ())):
            seen_.setdefault((i, j), []).append((x, y))
            out.append((int(x), int(y)))
    return out


# --- zonas: el mismo suelo cambia de paleta, con frontera irregular
zone = np.zeros((H, W), int)
zone[(np.hypot((X - RUINS[0]) / 225, (Y - RUINS[1]) / 180) + .13 * N16 + .10 * N40) < 1] = 1
zone[(np.hypot((X - GLADE[0]) / 235, (Y - GLADE[1]) / 190) + .13 * N16 + .10 * N40) < 1] = 2
for i, (x, y, rx, ry, _) in enumerate(TINTS):
    zone[(np.hypot((X - x) / rx, (Y - y) / ry) + .13 * N16 + .10 * N40) < 1] = 3 + i
PAL = np.stack([GRASS, SPORE, FROST] + [hx(q[4]) for q in TINTS])

g_tone = 1 + bands(N40 + .55 * N16 + .2 * N8, -.42, .62)                           # manchas grandes y suaves
ground = PAL[zone, g_tone]

# --- matas de hierba: pequeñas uves de 3 a 5 px
TUFTS = (((0, 0, 3), (1, -1, 3), (-1, -1, 3), (0, 1, 0)), ((0, 0, 3), (0, -1, 3), (2, 0, 3), (2, -1, 4), (1, 1, 0)), ((-2, -1, 3), (-1, 0, 3), (0, 0, 2), (1, -1, 3), (1, -2, 4), (0, 1, 0)), ((0, 0, 0), (1, 0, 0), (2, 0, 0)))
for x, y in scatter(10, 60000, 11):
    if N90[y, x] + N16[y, x] * .5 < -.25:
        continue
    for dx, dy, t in TUFTS[RND.randrange(4)]:
        ground[y + dy, min(W - 1, x + dx)] = PAL[zone[y, x], t]
# --- flores y hongos diminutos, en corros
BLOOM = (hx('#f2c879 #e98f7f #d7e8c8'), hx('#8ff5e4 #f29bc8 #b79ae8'), hx('#ecfeff #a6e4f5 #ffffff'))
if CINDER:
    BLOOM = (hx('#ff8a2e #c9391a #8f7f80'), hx('#ffb23c #ff6a24 #c9391a'), hx('#b08cff #7a5cc0 #ff8a2e'))
elif DUNES:
    BLOOM = (hx('#fff0c4 #8f5f3a #e0685c'), hx('#fff0c4 #6f5c50 #dba86c'), hx('#8ff5e4 #fff0c4 #35c4c0'))
elif SUNKEN:
    BLOOM = (hx('#ff9a92 #f6c8c4 #a6ecd8'), hx('#e08ad8 #ffd0f4 #7fe6f5'), hx('#ffffff #bfe2f2 #ffc863'))
if QUARTZ:
    BLOOM = (hx('#c29cff #fff6d8 #7fe6f5'), hx('#8d63e8 #e8d6ff #c29cff'), hx('#3fd0c9 #eafff7 #8ff5e4'))
BLOOM += (BLOOM[0], BLOOM[1])
for x, y in scatter(15, 30000, 12):
    if N40[y, x] + .6 * N16[y, x] > .60:
        c = BLOOM[zone[y, x]][(x // 37 + y // 41) % 3]
        ground[y, x] = c
        if RND.random() < .6:
            ground[y, x + 1], ground[y + 1, x] = c, PAL[zone[y, x], 0]

if DUNES or QUARTZ:                                                                # rizos del viento en la arena
    rip = np.sin((Y * 1.0 + .35 * X + 16 * N40 + 6 * N16) / 3.4)
    calm = N90 + .4 * N40 > -.35
    ground[(rip > .86) & calm] = PAL[zone, np.minimum(g_tone + 1, 4)][(rip > .86) & calm]
    ground[(rip < -.90) & calm] = PAL[zone, np.maximum(g_tone - 1, 0)][(rip < -.90) & calm]
elif CINDER:                                                                       # costra partida en placas
    plate = np.abs(np.sin((X + 9 * N16) / 17 + .6 * np.sin(Y / 23)) * np.sin((Y + 9 * N16) / 14 + .8 * np.sin(X / 29)))
    ground[plate < .035] = PAL[zone, 0][plate < .035]
if SUNKEN:                                                                         # redes de luz del agua sobre el fondo
    net = np.abs(np.sin((X + 14 * N40 + 5 * N16) / 15) + np.sin((Y * 1.4 + 11 * N16 - 9 * N40) / 13))
    ground[net < .10] = PAL[zone, np.minimum(g_tone + 1, 4)][net < .10]
if QUARTZ:                                                                         # vetas de cristal a ras de arena: violeta y cian, con el filo claro
    for field, tones in ((N40 + .30 * N16 + .10 * N8, hx('#47367c #6a52a4 #a392c0')), (N90 + .45 * N40 + .16 * N16, hx('#28606f #47909c #94bfc2'))):
        wide = .020 + .030 * np.clip(N16, 0, 1)
        ground = np.where((np.abs(field) < wide + .014)[..., None], ROCK[2], ground)
        ground = np.where((np.abs(field) < wide)[..., None], tones[1], ground)
        ground = np.where(((field > 0) & (field < wide * .5))[..., None], tones[2], ground)
        ground = np.where(((field < -wide * .55) & (field > -wide))[..., None], tones[0], ground)
# --- el Vacío: la ciudad partida. VOID se ve negro; donde además se cruza (SPAN), pisa el puente de sombras o el de piedra.
VOID = np.zeros((H, W), bool)
if ECLIPSE:
    edge_v = 7 * np.sin(X * .045) + 6 * N16 + 4 * N8
    VOID = ((Y > -252 + edge_v) & (Y < -182 + .7 * edge_v)) | (np.hypot((X - 480) / 260, (Y - 452) / 46) + .09 * N16 + .05 * N8 < 1)
    SPAN = np.abs(X) < 33 - 2 * (N8 > .3)
    LAID = SPAN & (Y < 0)                                                           # el Puente Partido sí tiene piedra
    VOID &= ~LAID
# --- suelo peligroso: grietas de lava o arenas movedizas, siempre lejos de lo que hay que pisar
safe = np.minimum.reduce([np.hypot(X - q[0], (Y - q[1]) * 1.2) - r for q, r in ((CAMP, 105), (RUINS, 66), (GLADE, 66), (CROSS, 70), ((0, -470), 90))])
hazard = np.zeros((H, W), bool)
if CINDER:
    vein = np.abs(N40 + .34 * N16 + .10 * N8)
    inner = np.abs(arena - 142)
    ang0 = np.arctan2(Y - SANCT[1], X - SANCT[0])
    moat = (inner < 5 + 2.5 * N16) & (np.abs(((ang0 * 4 / 6.2832) % 1) - .5) < .30)
    BRIDGE = np.minimum(np.abs(X + .22 * (Y + 105)) - 33 + 3 * N16, np.minimum.reduce([np.hypot(X - q, (Y - w) * 1.15) - e for q, w, e in ((-150, -95, 30), (160, -120, 34), (-62, -160, 20), (80, -50, 22))]) + 4 * N16)
    lake = (ellipse(0, -105, 272, 92) + 9 * N40 + 5 * N16 < 0) & (BRIDGE > 0)
    hazard = lake | ((vein < .045 + .03 * np.clip(N90, 0, 1)) & (N90 > -.35) & (safe > 0) & (path > 13) & (arena > ARENA_R)) | (moat & (arena < ARENA_R))
elif DUNES:
    PITS = ((-380, 20, 34), (-150, -185, 34), (20, -20, 36), (235, 30, 30), (560, 90, 30), (-590, -60, 34), (500, -210, 36), (-232, -672, 38), (232, -672, 38))      # las dos últimas, en el Santuario
    for px, py, pr in PITS:
        hazard |= np.hypot(X - px, (Y - py) * 1.45) + 3 * N16 < pr

elif SUNKEN:                                                                       # charcos anchos; el Santuario entero, menos sus islas de piedra
    ISLES = ((*CAMP, 118, 84), (*CROSS, 128, 58), (*RUINS, 128, 100), (*GLADE, 140, 92), (20, -75, 92, 62), (-225, 110, 84, 56), (290, 55, 66, 46), (-330, -255, 62, 42))
    hazard = (np.minimum(np.minimum.reduce([ellipse(*q) for q in ISLES]), path - 27) + 7 * N16 + 3 * N8 > 0) & (arena > ARENA_R)
    DRY = [(SANCT[0] + 205 * math.cos(math.radians(q)), SANCT[1] + 150 * math.sin(math.radians(q)), 38) for q in range(0, 360, 45)] + [(0, SANCT[1], 46)]
    islands = np.minimum.reduce([np.hypot(X - q, (Y - w) * 1.12) - e for q, w, e in DRY]) + 1.5 * N8
    hazard |= (arena < ARENA_R - 15) & (islands > 0)
elif QUARTZ:                                                                       # placas de cristal pulido: resbalan
    hazard = (N40 + .55 * N90 + .20 * N16 < -.36) & (safe > 0) & (trod > 40) & (arena > ARENA_R)
    hazard |= ((np.abs(np.abs(X) - 178) / 62 + np.abs(Y - SANCT[1] - 4) / 74) < 1 + .06 * N16)      # dos espejos a los lados del Santuario
def cobbles(step, seed):
    """Adoquines irregulares: distancia a la junta y qué piedra es."""
    r = np.random.default_rng(seed)
    gx_, gy_ = ((X + OX) / step).astype(int), ((Y + OY) / (step * .72)).astype(int)
    px, py = (r.random((int(H / step / .72) + 5, W // step + 5)) * .7 + .15 for _ in range(2))
    d1, d2, who = np.full((H, W), 9e9), np.full((H, W), 9e9), np.zeros((H, W), int)
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            a, b = gy_ + j + 1, gx_ + i + 1
            d = np.hypot(X + OX - (gx_ + i + px[a, b]) * step, (Y + OY - (gy_ + j + py[a, b]) * step * .72) / .72)
            k = d < d1
            d2, who, d1 = np.where(k, d1, np.minimum(d2, d)), np.where(k, a * 97 + b * 31, who), np.where(k, d, d1)
    return d2 - d1, who


if ECLIPSE:                                                                        # la calle se deshace en losas sueltas al llegar a la hierba
    PLAZAS = ((0, 640, 186, 116), (-470, 650, 128, 82), (-465, 190, 142, 96), (470, 650, 112, 76), (470, 190, 142, 98), (0, 305, 92, 44), (0, -55, 176, 108), (0, -335, 142, 60))
    town = np.minimum(path - 33, np.minimum.reduce([ellipse(*q) for q in PLAZAS])) + 9 * N16 + 5 * N8
    JOINT, STONE = cobbles(20, 5)
    pave = ((town < 0) & ((STONE * 13) % 17 > 0) | (town < 9) & ((STONE * 31) % 7 < 3)) & (arena > ARENA_R - 14)
    ground = np.where((town < 2)[..., None], hx('#5a4056')[0], ground)
    ground = np.where(pave[..., None], DIRT[0], ground)
    k_ = (STONE * 7919) % 11
    tone_ = np.where(k_ < 3, 1, np.where(k_ < 8, 2, np.where(k_ < 10, 3, 4)))
    low_side = np.roll(JOINT, 2, 0) > JOINT
    ground = np.where((pave & (JOINT > 2.))[..., None], DIRT[np.where((JOINT < 4.4) & low_side, np.maximum(tone_ - 1, 1), tone_)], ground)
    # el reloj de sol de la plaza: doce horas de mármol a ras de suelo; la aguja es un objeto y la sombra la pinta EclipseWay
    dial, turn_ = np.hypot(X, (Y - 640) / .72), np.arctan2((Y - 640) / .72, X)
    ground = np.where((dial < 92)[..., None], hx('#6b5a72')[0], ground)
    ground = np.where((dial < 89)[..., None], hx('#d2c2c0')[0], ground)
    ground = np.where(((dial < 89) & (N16 + N8 > .5))[..., None], hx('#c0aeb2')[0], ground)
    ground = np.where((np.abs(dial - 62) < 1.3)[..., None], hx('#eab04a')[0], ground)
    hour = np.abs(((turn_ / (2 * np.pi) * 12) % 1) - .5) > .5 - 3.2 / np.maximum(dial, 1) * 1.9
    ground = np.where(((dial > 69) & (dial < 82) & hour)[..., None], hx('#3a1230')[0], ground)
    ground = np.where(((dial > 70.5) & (dial < 80) & hour & (np.abs(((turn_ / (2 * np.pi) * 12) % 1) - .5) > .5 - 3.2 / np.maximum(dial, 1) * 1.1))[..., None], hx('#eab04a')[0], ground)
    # la Escalinata del Ocaso: peldaños anchos, quemados por la luz
    steps_ = (np.abs(X) < 62) & (Y > 62) & (Y < 246)
    row_ = ((Y - 62) % 15).astype(int)
    ground = np.where(steps_[..., None], DIRT[np.where(row_ < 3, 4, np.where(row_ > 11, 1, 3))], ground)
    ground = np.where((steps_ & (np.abs(X) > 56))[..., None], hx('#e6d6ca')[0], ground)
    # el Estanque del Eclipse: agua que no refleja este cielo. Ocupa todo el paso.
    POOL = np.hypot(X / 212, (Y + 52) / 74)
    wet_ = (POOL + .02 * N8 < 1) & (low < 0)
    ground = np.where(((POOL < 1.06) & (low < 0))[..., None], hx('#8f7886')[0], ground)
    ground = np.where(wet_[..., None], WATER[np.where(POOL < .55, 0, np.where(POOL < .85, 1, 2))], ground)
    ground = np.where((wet_ & (np.abs(np.sin(Y * .55 + 2 * N16)) > .985) & (N40 > -.2))[..., None], WATER[3], ground)
    ring_ = np.hypot(X, (Y + 52) / .72)
    for r_, c_ in ((40, '#7d1a1c'), (35, '#c8361c'), (30, '#ff8a2a'), (26, '#ffe08a'), (22, '#080510')):
        ground = np.where((ring_ + 3.4 * N8 * (r_ > 22) + 2.4 * N16 < r_)[..., None], hx(c_)[0], ground)
# --- camino de tierra, con borde oscuro y piedrecitas
p = np.minimum(path - (34 if OPEN else 25), trod - 32) + 9 * N40 + 5 * N16 + 2.6 * N8
in_path = (p < 0) & (arena > ARENA_R - 24) & (not ECLIPSE)
d_tone = 1 + bands(N16 + .5 * N8 - p / 60, .1, .95)
ground = np.where(in_path[..., None], DIRT[d_tone], ground)
ground = np.where(((p >= -2.2) & in_path)[..., None], DIRT[0], ground)
for x, y in scatter(13, 40000, 13):
    if in_path[y, x] and p[y, x] < -5:
        n = RND.choice((1, 2, 3))
        ground[y, x:x + n] = DIRT[4 if n < 3 else 3]
        ground[y + 1, x:x + n] = DIRT[0]
for x, y in scatter(6, 90000, 14):                                                 # la hierba se mete en el borde
    if -5 < p[y, x] < 0 and in_path[y, x]:
        for q in range(RND.randrange(1, 4)):
            ground[y - q, x] = PAL[zone[y, x], 3 if q else 2]


# --- losas: circulares en el Santuario, sillares sueltos en las Ruinas y el Claro
def slabs(ground, dist, edge, worn, ring, cx, cy):
    ang = np.arctan2(Y - cy, X - cx)
    if ring:
        i = np.floor(dist / ring).astype(int)
        n = np.maximum(6, np.round(6.28 * (i + .5) * ring / 26)).astype(int)
        a = (ang / (2 * math.pi) + .5) * n + (i % 2) * .5
        j = np.floor(a).astype(int) % n
        u, v = (a - np.floor(a)) * 6.28 * np.maximum(dist, 1) / n, dist - i * ring
    else:
        i = np.floor((Y - cy) / 16).astype(int)
        a = (X - cx + (i % 2) * 13) / 26
        j = np.floor(a).astype(int)
        u, v = (a - j) * 26, (Y - cy) - i * 16
    key = (i * 7919 + j * 104729) % 9973
    gone = (key % 97) / 97 < worn + .35 * np.clip(N40, 0, 1) + np.clip((dist - edge + 26) / 40, 0, 1) * .6
    inside = (dist < edge) & ~gone
    tone = np.where(key % 5 == 0, 1, np.where(key % 7 == 0, 3, 2)) - (N16 > .75)
    tone = np.where((v < 1.4) | (u < 1.4), 0, tone)
    lit = (v >= 1.4) & (v < 2.5) & (tone > 0) if not ring else (v > (ring - 1.1)) & (Y < cy) & (tone > 0)
    tone = np.where(lit, tone + 1, tone)
    out = np.where(inside[..., None], SLAB[np.clip(tone, 0, 4)], ground)
    return out, inside


ground = np.where((arena < ARENA_R - 12)[..., None] & ~in_path[..., None], GRASS[1 + bands(N16, .3)], ground)
def lair(ground):
    """El suelo de cada Santuario es un lugar distinto: claro con raíces, disco de bronce, mosaico enterrado, fosa o geoda."""
    ang, disc = np.arctan2(Y - SANCT[1], X - SANCT[0]), np.hypot(X - SANCT[0], Y - SANCT[1])
    inside = arena < ARENA_R - 12
    put = lambda mask, color: np.where((mask & inside)[..., None], color, ground)
    if BIOME == 'grove':                                                            # hierba viva; raíces que salen del gran árbol y mueren cerca del centro
        ground = put(inside, GRASS[np.clip(2 + bands(N16 + .6 * N40, -.3, .55), 0, 4)])
        for x, y in scatter(8, 90000, 31):
            if arena[y, x] < ARENA_R - 18 and N16[y, x] > -.5:
                for dx, dy, t in TUFTS[RND.randrange(4)]:
                    ground[y + dy, x + dx] = GRASS[min(4, t + 1)]
                if RND.random() < .12:
                    ground[y, x] = ground[y, x + 1] = BLOOM[0][RND.randrange(3)]
        for k in range(11):
            a = math.radians(-90 + (k - 5) * 31 + 9 * math.sin(k * 2.3))
            bend = a + .30 * np.sin((disc + k * 40) / 46) * (1 - disc / 420)
            off = np.abs((ang - bend + np.pi) % (2 * np.pi) - np.pi) * disc
            thick = np.clip((disc - 96) / 16, 0, 9.5)
            body = (off < thick) & (disc > 96)
            side = ((ang - bend + np.pi) % (2 * np.pi) - np.pi) * np.where(np.cos(a) >= 0, 1, -1)
            ground = put((off < thick + 2) & (disc > 96), GRASS[0])
            ground = put(body, DIRT[2])
            ground = put(body & (side < 0) & (off > thick * .35), DIRT[4])
            ground = put(body & (side > 0) & (off > thick * .45), DIRT[1])
        return slabs(ground, disc, 92, .16, 18, *SANCT)[0]
    if CINDER:                                                                      # gran disco de metal remachado, con aro de bronce
        brass = hx('#3a2018 #7a431d #b9702a #e6a640 #ffdf8a')
        i, sect = np.digitize(arena, (58, 112, 172)), 0
        n = np.array([8, 16, 24, 32])[i]
        turn = (ang / (2 * math.pi) + .5) * n + (i % 2) * .5
        sect = np.floor(turn).astype(int) % n
        ground = put(inside, ROCK[1 + ((sect * 5 + i * 3) % 3 == 0) + ((sect + i) % 2)])
        seam = np.abs((turn % 1) - .5) * 6.28 * np.maximum(disc, 1) / n > 6.28 * np.maximum(disc, 1) / n * .5 - 1.3
        ground = put(seam, ROCK[0])
        for r in (58, 112, 172):
            ground = put(np.abs(arena - r) < 3.2, brass[1])
            ground = put(np.abs(arena - r + 1) < 1.1, brass[3])
        rim = np.abs(arena - 212) < 11
        tooth = ((ang / (2 * math.pi) + .5) * 64) % 1
        ground = put(rim, brass[2])
        ground = put(rim & (tooth < .16), brass[1])
        ground = put(np.abs(arena - 202) < 1.3, brass[4])
        ground = put(np.abs(arena - 222) < 1.8, brass[0])
        ground = put(rim & (np.abs(arena - 212) < 2.4) & (np.abs(tooth - .58) < .10), brass[4])
        return ground
    if DUNES:                                                                       # mosaico de un sol medio tapado por la arena
        ground = slabs(ground, arena, ARENA_R - 16, .02, 19, *SANCT)[0]
        teal, gold, clay = hx('#1f7f86 #2fa7a4 #6fd8c8'), hx('#b9803a #e0a94c #ffdf8a'), hx('#7d3f34 #a3543c #c9764c')
        wedge = (ang / (2 * math.pi) + .5) * 24
        ray = np.abs((wedge % 1) - .5) * 2 < np.clip((206 - arena) / 78, 0, 1)
        tile = ((np.floor(arena / 7) + np.floor(wedge * np.maximum(2, np.round(arena / 26)))) % 3).astype(int)
        band = (arena > 126) & (arena < 206)
        ground = put(band & ray, gold[tile])
        ground = put(band & ~ray, np.where((np.floor(wedge) % 2 == 0)[..., None], teal[tile], clay[tile]))
        ground = put(band & ((arena % 7 < 1) | ((wedge * np.maximum(2, np.round(arena / 26))) % 1 < .10)), SLAB[0])
        drift = N40 + .5 * N16 + .25 * N90 > .34                                     # la arena ha entrado
        ground = put(drift, GRASS[2 + (np.sin((Y + .35 * X + 16 * N40) / 3.4) > .8) - (np.sin((Y + .35 * X + 16 * N40) / 3.4) < -.88)])
        return put(drift & ~np.roll(drift, 2, 0), GRASS[4])
    if QUARTZ:                                                                      # el interior de una geoda: grandes caras talladas
        r = random.Random(77)
        pts = np.array([(r.uniform(-ARENA_X, ARENA_X), SANCT[1] + r.uniform(-ARENA_R, ARENA_R)) for _ in range(74)])
        near, second, who = np.full((H, W), 1e9), np.full((H, W), 1e9), np.zeros((H, W), int)
        for k, (px, py) in enumerate(pts):
            d = np.hypot(X - px, (Y - py) * 1.25)
            second = np.where(d < near, near, np.minimum(second, d))
            who, near = np.where(d < near, k, who), np.minimum(near, d)
        face_c = hx('#8a6f9c #a48ab2 #bda5c6 #d6c3da #f4e9f4')
        slope = pts[who][..., 0] - X + (pts[who][..., 1] - Y) * 1.3
        ground = put(inside, face_c[np.clip(1 + who % 2 + (slope > 9) - (slope < -16), 0, 4)])
        ground = put(second - near < 2.4, hx('#5d4a78')[0])
        ground = put((second - near < 4.6) & (second - near >= 2.4) & (slope > 0), face_c[4])
        vein = np.abs(N40 + .3 * N16) < .028
        return put(vein, hx('#8ff0f4')[0])
    if ECLIPSE:                                                                     # el ruedo del último día: un eclipse de mármol negro con doce rayos de oro
        n_ = np.maximum(8, np.round(arena / 26) * 6)
        i_ = np.floor(arena / 24).astype(int)
        t_ = (ang / (2 * math.pi) + .5) * n_ + (i_ % 2) * .5
        k2 = (i_ * 7 + np.floor(t_).astype(int) * 13) % 11
        night, gold, white = hx('#171022 #241a30 #31243f #43344f #5c4a66'), hx('#6e3a1e #b06f2c #eab04a #fff0ae'), hx('#8f7886 #a38c94 #b9a3a2 #d2c2c0')
        joint = ((arena % 24) < 1.5) | ((t_ % 1) * 6.28 * np.maximum(disc, 1) / n_ < 1.5)
        ground = put(inside, white[np.where(k2 < 3, 0, np.where(k2 > 8, 2, 1))])
        ground = put(joint, hx('#5a4056')[0])
        black = arena < 168 + 3 * N8
        ground = put(black, night[np.where(k2 < 2, 1, np.where(k2 > 8, 3, 2))])
        ground = put(black & joint, night[0])
        ray = np.abs(((ang / (2 * math.pi) * 12) % 1) - .5) * 2 < np.clip((222 - arena) / 54, 0, 1) * .34
        ground = put((arena > 168) & (arena < 222) & ray, gold[1 + (k2 > 4)])
        for r_, w_ in ((168, 3.4), (110, 2.2), (54, 2.2)):
            ground = put((np.abs(arena - r_) < w_) & (N8 + N16 > -.95), gold[1])
            ground = put((np.abs(arena - r_ + .6) < w_ * .4) & (N8 + N16 > -.95), gold[3])
        ground = put(arena < 50, hx('#0c0716')[0])
        ground = put((np.abs(N40 + .3 * N16) < .022) & black, hx('#c8361c')[0])      # grietas que aún arden
        return put((np.abs(N40 + .3 * N16) < .008) & black, hx('#ffd060')[0])
    return slabs(ground, arena, ARENA_R - 16, .02, 19, *SANCT)[0]


ground = lair(ground)
if not ECLIPSE:
    ground, s2 = slabs(ground, np.maximum(np.abs(X - RUINS[0] + 6) - 100, np.abs(Y - RUINS[1] + 4) - 70) + 100 + 12 * N16, 100, .24, 0, *RUINS)
    ground, s3 = slabs(ground, np.hypot(X - GLADE[0], (Y - GLADE[1]) * 1.15), 66, .12, 17, *GLADE)
sigil = np.zeros((H, W), bool)                                                      # sello del Coloso
ang = np.arctan2(Y - SANCT[1], X - SANCT[0])
disc = np.hypot(X - SANCT[0], Y - SANCT[1])
for r0, w in () if CINDER else ((78, 1.8), (88, 1.0), (120, 1.6)):
    sigil |= np.abs(disc - r0) < w
if not CINDER:
    sigil |= (np.abs(((ang * 8 / 6.2832) % 1) - .5) * 6.28 * disc / 8 < 1.4) & (disc > 88) & (disc < 120)
petal = 44 + 18 * np.cos(ang * 4)
sigil |= np.abs(disc - petal) < 1.8
sigil &= (N8 + N16 > -.9) & (not ECLIPSE)
ground = np.where(sigil[..., None], hx('#3fa7a0 #d8481c #2f9ea0 #3fd0c9 #7a55c8')[CINDER + 2 * DUNES + 3 * SUNKEN + 4 * QUARTZ], ground)
ground = np.where((sigil & ~np.roll(sigil, 1, 0))[..., None], hx('#7fe0cf #ffb23c #9ff5e8 #d0fbff #9ff0f4')[CINDER + 2 * DUNES + 3 * SUNKEN + 4 * QUARTZ], ground)

if CINDER:
    core = hazard & np.roll(hazard, 2, 0) & np.roll(hazard, -2, 0) & np.roll(hazard, 2, 1) & np.roll(hazard, -2, 1)
    halo = np.zeros((H, W), bool)
    for dy, dx in ((0, 2), (0, -2), (2, 0), (-2, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
        halo |= np.roll(np.roll(hazard, dy, 0), dx, 1)
    ground = np.where((halo & ~hazard)[..., None], ROCK[0], ground)
    ground = np.where(hazard[..., None], WATER[1 + (N8 > -.1)], ground)
    ground = np.where(core[..., None], WATER[3], ground)
    swirl = np.sin((X + 20 * N40) / 19 + 1.7 * np.sin((Y + 14 * N16) / 15)) + np.sin((Y * 1.3 - 16 * N40) / 11 + 1.3 * np.sin(X / 27))       # el lago respira: placas oscuras flotando sobre corriente clara
    deep = core & lake
    ground = np.where(deep[..., None], WATER[np.clip(bands(swirl, -.9, .25, 1.15), 0, 3)], ground)
    ground = np.where((deep & (np.abs(swirl - .25) < .09))[..., None], hx('#ffe08a')[0], ground)
    crust_ = deep & (swirl < -1.2)
    ground = np.where(crust_[..., None], ROCK[1], ground)
    ground = np.where((crust_ & ~np.roll(crust_, 1, 0))[..., None], ROCK[3], ground)
elif DUNES:
    for px, py, pr in PITS:                                                         # embudo en espiral
        q, w = np.hypot(X - px, (Y - py) * 1.45), np.arctan2((Y - py) * 1.45, X - px)
        turn = np.sin(q / 3.0 - w * 2)
        m = hazard & (q < pr + 6)
        ground[m] = WATER[np.clip(((q / pr) * 3.2 + (turn > .3) * .9).astype(int), 0, 3)][m]
        ground[m & (q < pr * .16)] = ROCK[0]
        lip = ~hazard & (np.hypot(X - px, (Y - py) * 1.45) + 3 * N16 < pr + 3)
        ground[lip] = GRASS[4]

if SUNKEN:                                                                         # las islas secas, en piedra clara y cálida: se reconocen de un vistazo
    dry = (arena < ARENA_R - 15) & (islands <= 0)
    ground = np.where(dry[..., None], (ground * .55 + np.array([226, 200, 150]) * .45).astype(np.uint8), ground)
if SUNKEN:                                                                         # agua poco profunda: se ve el fondo, con espuma en la orilla
    near = np.zeros((H, W))
    for q in range(1, 9):
        near += np.roll(hazard, q, 0) & np.roll(hazard, -q, 0) & np.roll(hazard, q, 1) & np.roll(hazard, -q, 1)
    tint = WATER[np.where(near < 3, 2, np.where(near + 2 * N16 < 7, 1, 0))]
    ground = np.where(hazard[..., None], (ground * .34 + tint * .66).astype(np.uint8), ground)
    bank = hazard & ~np.roll(hazard, 4, 0)                                          # el canto de piedra del lado norte
    ground = np.where(bank[..., None], ROCK[2], ground)
    foam = hazard & (np.roll(bank, 1, 0) & ~bank | ~np.roll(hazard, -1, 0) | ~np.roll(hazard, 1, 1) | ~np.roll(hazard, -1, 1))
    ground = np.where(foam[..., None], hx('#a6ecd8')[0], ground)
    lip = ~hazard & (np.roll(hazard, -1, 0) | np.roll(hazard, 1, 0) | np.roll(hazard, 1, 1) | np.roll(hazard, -1, 1))
    ground = np.where(lip[..., None], SLAB[4], ground)
if QUARTZ:                                                                         # facetas grandes con brillos en diagonal
    a, b = np.floor((X * .9 + Y * .5 + 5 * N16) / 26), np.floor((Y * 1.1 - X * .45 + 5 * N16) / 19)
    tone = ((a * 7 + b * 13) % 3).astype(int)
    seam = (((X * .9 + Y * .5 + 5 * N16) / 26) % 1 < .06) | (((Y * 1.1 - X * .45 + 5 * N16) / 19) % 1 < .08)
    glint = ((X + Y) % 74 < 5) & (tone > 0) & (N8 > -.2)
    ground = np.where(hazard[..., None], WATER[tone], ground)
    ground = np.where((hazard & seam)[..., None], WATER[3], ground)
    ground = np.where((hazard & glint)[..., None], hx('#b4d0d2')[0], ground)
    rim_q = hazard & (~np.roll(hazard, 2, 0) | ~np.roll(hazard, 1, 1) | ~np.roll(hazard, -1, 1))
    ground = np.where(rim_q[..., None], hx('#8db4b8')[0], ground)
    under = ~hazard & np.roll(hazard, 2, 0)
    ground = np.where(under[..., None], ROCK[1], ground)
    ground = np.where((DAIS < 0)[..., None], SLAB[np.where(DAIS > -4, 4, np.where((np.abs(X) % 23 < 1.5) | ((Y - DAIS_Y) % 17 < 1.5), 1, 3))], ground)
if ECLIPSE:                                                                         # el Vacío se come el suelo: canto de mármol y, debajo, estrellas
    ground = np.where(VOID[..., None], hx('#0c0716')[0], ground)
    lip_ = ~VOID & (np.roll(VOID, -3, 0) | np.roll(VOID, 3, 0) | np.roll(VOID, 3, 1) | np.roll(VOID, -3, 1))
    ground = np.where(lip_[..., None], hx('#8f7886')[0], ground)
    for deep, c_ in ((15, '#1e1232'), (9, '#4a3048'), (3, '#6b5a72')):
        ground = np.where((VOID & ~np.roll(VOID, deep, 0))[..., None], hx(c_)[0], ground)
    ground = np.where((VOID & np.roll(VOID, 20, 0) & ((X * 13 + Y * 7).astype(int) % 211 == 0))[..., None], hx('#b8c4ff')[0], ground)
# --- escalones: huella clara, canto oscuro
st = np.where(stairs)
ground[st] = SLAB[np.where((X[st].astype(int) + (tread[st] % 2).astype(int) * 11) % 23 == 0, 1, 3)]

# --- estanque
pond = ellipse(*POND) + 6 * N40 + 4 * N16
ground = np.where((pond < 9)[..., None], FROST[1 + bands(N8 - pond / 14, -.2)], ground)
depth = pond + 5 * N16
water = pond < 0
ground = np.where(water[..., None], WATER[np.where(depth < -26, 0, np.where(depth < -10, 1, 2))], ground)
shore = water & ~np.roll(water, 7, 0)                                               # el talud norte se ve
ground = np.where(shore[..., None], ROCK[1 + (np.roll(water, 3, 0) == 0)], ground)
rim = ~water & (np.roll(water, -1, 0) | np.roll(water, 1, 0) | np.roll(water, 1, 1) | np.roll(water, -1, 1))
ground = np.where(rim[..., None], FROST[4], ground)

# ---------------------------------------------------------------- a la pantalla: suelos y acantilados
img = at(ground)
# la meseta exterior es bosque cerrado: suelo más oscuro
wild = top & at((height > 0) & (high >= 0) & ~stairs & ~approach)
img = np.where(wild[..., None], (img * .74).astype(np.uint8), img)

face = ~top
wx = gx + (6 * N16).astype(int)                                                    # columnas de roca de ancho irregular
kk = face_k + (5 * N8).astype(int)
col = np.floor(wx / 13 + .5 * np.floor(kk / 11) % 1).astype(int)
row = np.floor(kk / 11).astype(int)
key = (col * 7919 + row * 3571) % 9973
u, v = (wx / 13 + .5 * np.floor(kk / 11) % 1) % 1, (kk % 11)
tone = np.where(key % 3 == 0, 1, 2) + ((u < .32) & (v > 1)) - ((u > .80) | (v >= 10))
fade = face_k / LEVEL
tone = np.clip(tone - (fade > .72), 0, 4)
img = np.where(face[..., None], ROCK[tone], img)
z_face = at(zone)
hang = 4 + (4 * (N8 + 1)).astype(int) + (N16 > .3) * 5                               # hierba que cuelga del borde
grassy = face & (face_k <= hang) & ~at(stairs)
img = np.where(grassy[..., None], PAL[z_face, np.where(face_k <= 2, 4, np.where(face_k == hang, 0, 2))], img)
stair_face = face & at(stairs)
img = np.where(stair_face[..., None], SLAB[np.where(face_k <= 1, 4, 1)], img)

# --- sombras: al pie de los acantilados y hacia la derecha (luz arriba a la izquierda)
lift = np.zeros((H, W), bool)
for q in range(1, 15):
    lift |= np.roll(np.roll(seen, q, 1), q // 2, 0) >= seen + 14
foot = np.zeros((H, W), bool)
for q in range(1, 7):
    foot |= np.roll(face, q, 0)
shade = top & (lift | foot) & ~at(stairs)
img = np.where(shade[..., None], (img * np.array([.66, .68, .80])).astype(np.uint8), img)
edge = np.zeros((H, W), bool)
for axis, q in ((1, 1), (1, -1), (0, 1)):                                            # línea clara en el filo de los bordes altos
    edge |= np.roll(seen, q, axis) <= seen - 14
img = np.where((edge & top)[..., None], PAL[z_face, 4], img)

# ---------------------------------------------------------------- colisión
jump = np.zeros((H, W), bool)
for axis in (0, 1):
    for q in (-4, 4):
        jump |= np.abs(np.roll(seen, q, axis) - seen) > 8
blocked = at(VOID & ~((np.abs(X - 480) < 31) & (Y > 380))) if ECLIPSE else np.zeros((H, W), bool)
blocked |= (face & ~at(stairs)) | wild | (jump & ~at(stairs)) | (top & at(pond < -3))
walk_stairs = (np.abs(X) < 44) & (Y > STAIRS[2] - LEVEL - 4) & (Y < STAIRS[3] + 8)
blocked &= ~walk_stairs
blocked[:6], blocked[-6:], blocked[:, :6], blocked[:, -6:] = True, True, True, True

# quedarse solo con lo que se alcanza desde el Campamento
Q = 4
free = ~blocked[Q // 2::Q, Q // 2::Q]
reach, todo = np.zeros_like(free), [((CAMP[1] + OY) // Q, (CAMP[0] + OX) // Q)]
reach[todo[0]] = True
while todo:
    a, b = todo.pop()
    for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
        if 0 <= c < free.shape[0] and 0 <= d < free.shape[1] and free[c, d] and not reach[c, d]:
            reach[c, d] = True
            todo.append((c, d))

def grow(mask, n):
    for _ in range(n):
        mask = mask | np.roll(mask, 1, 0) | np.roll(mask, -1, 0) | np.roll(mask, 1, 1) | np.roll(mask, -1, 1)
    return mask


# Sin rendijas: donde no cabe un cuerpo, es muro.
reach &= grow(~grow(~reach, 3), 3)
for name, (x, y) in dict(cruce=CROSS, ruinas=RUINS, claro=(GLADE[0] - 55, GLADE[1]), santuario=SANCT).items():
    assert reach[(y + OY) // Q, (x + OX) // Q], 'no se llega a: ' + name


# la única entrada al Santuario es su escalinata
shut = free.copy()
shut[(-456 + OY) // Q:(-436 + OY) // Q, (OX - 70) // Q:(OX + 70) // Q] = False
seen_cells, todo = {((CAMP[1] + OY) // Q, (CAMP[0] + OX) // Q)}, [((CAMP[1] + OY) // Q, (CAMP[0] + OX) // Q)]
while todo:
    a, b = todo.pop()
    for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
        if 0 <= c < shut.shape[0] and 0 <= d < shut.shape[1] and shut[c, d] and (c, d) not in seen_cells:
            seen_cells.add((c, d))
            todo.append((c, d))
assert ((SANCT[1] - LEVEL + OY) // Q, OX // Q) not in seen_cells, 'se puede entrar al Santuario sin pasar por la puerta'


def contour(solid):
    """Marching squares sobre el borde suavizado: segmentos lisos, sin escalones donde engancharse."""
    f = solid.astype(float)
    for _ in range(2):
        f = (np.roll(f, 1, 0) + f * 2 + np.roll(f, -1, 0)) / 4
        f = (np.roll(f, 1, 1) + f * 2 + np.roll(f, -1, 1)) / 4
    segs = []
    for y in range(0, f.shape[0] - 1, 2):
        for x in range(0, f.shape[1] - 1, 2):
            q = [(x, y), (x + 2, y), (x + 2, y + 2), (x, y + 2)]
            if y + 2 >= f.shape[0] or x + 2 >= f.shape[1]:
                continue
            v = [f[b, a] - .5 for a, b in q]
            cut = []
            for i in range(4):
                j = (i + 1) % 4
                if (v[i] < 0) != (v[j] < 0):
                    t = v[i] / (v[i] - v[j])
                    cut.append((q[i][0] + t * (q[j][0] - q[i][0]), q[i][1] + t * (q[j][1] - q[i][1])))
            for a, b in zip(cut[::2], cut[1::2]):
                segs += [a, b]
    return [((x + .5) * Q - OX, (y + .5) * Q - OY) for x, y in segs]


segments = contour(~reach)


# ---------------------------------------------------------------- objetos
CITY = '''
s,-60,1300 S,64,1306 s,-76,1235 S,88,1232 s,-130,1160 S,10,1170 s,-10,1085 l,-58,1262 l,58,1262 w,-120,1290 W,126,1275 r,70,1190
A,-118,1055 B,142,1040 C,-160,905 A,215,905 l,-22,1040 l,78,925 W,-150,985 r,20,1020 s,-120,930 f,150,970
v,-112,540 v,112,540 c,-170,576 c,170,576 d,-168,722 d,168,722 l,-96,744 l,96,744 p,-150,640 p,150,640 g,0,640 r,-60,760 s,64,762
B,-470,540 A,-610,640 C,-345,558 t,-520,670 t,-420,690 t,-470,620 l,-560,706 l,-380,720 d,-335,715 S,-560,745 W,-610,735 r,-400,610
A,-630,470 B,-620,350 w,-585,300 e,-560,395 r,-490,470 R,-540,350 d,-400,350
t,-530,160 t,-405,165 t,-530,230 t,-405,235 m,-465,146 c,-600,110 c,-330,110 l,-565,200 l,-345,235 r,-380,110 e,-320,180
S,380,700 s,560,705 l,420,735 l,530,735 e,345,600 d,600,600 r,600,690 w,610,740
d,400,505 d,560,505 f,600,395 r,395,390 e,400,330 e,545,330
T,370,140 T,565,145 m,470,146 p,345,220 p,600,220 l,385,265 l,555,265 d,325,130 d,615,135 R,420,95 W,600,290
c,-90,262 c,90,262 c,-90,200 c,90,200 c,-90,138 c,90,138 c,-90,76 c,90,76 l,-112,330 l,112,330
b,-70,-150 b,70,-150 v,-150,-140 v,150,-140 l,-182,40 l,182,40 d,-170,-120 d,170,-120
c,-150,-760 c,150,-760 c,-150,-620 c,150,-620
c,-130,-285 c,130,-285 c,-130,-385 c,130,-385 l,-84,-300 l,84,-300 C,-215,-345 B,215,-345 s,-160,-330 S,160,-330 e,-60,-400 e,60,-400
'''


def free_at(x, y, margin=0):
    a, b = int(y + OY) // Q, int(x + OX) // Q
    m = max(1, margin // Q)
    return reach[max(0, a - m):a + m + 1, max(0, b - m):b + m + 1].all()


def aside(x, y, room=36):
    """Nada sólido en mitad del camino."""
    return trod[min(H - 1, int(y + OY)), min(W - 1, max(0, int(x + OX)))] > room + (8 if OPEN else 0)


def lamps(add, kind, every=165.0, aside=54.0 if OPEN else 47.0):
    """Faroles a los lados del camino, alternando: la luz dice por dónde se sigue, sin flechas."""
    for points in PATHS:
        side, walked, due = 1, 0.0, every * .55
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            span = math.hypot(bx - ax, by - ay)
            while due < walked + span:
                t = (due - walked) / span
                x, y = ax + (bx - ax) * t - (by - ay) / span * aside * side, ay + (by - ay) * t + (bx - ax) / span * aside * side
                if free_at(x, y, 6) and y > -385 and not hazard[int(y + OY), int(x + OX)] and min(math.hypot(x - q[0], y - q[1]) for q in (RUINS, GLADE, CAMP)) > 95:
                    add(kind, x, y, side < 0)
                side, due = -side, due + every
            walked += span


def dress(add, out):
    """Lo que distingue a cada tramo: escenas, lo construido a los lados del camino y lo que crece. Nada tapa el paso."""
    far = lambda x, y, gap: all(math.hypot(x - q[1], y - q[2]) > gap for q in out)
    wet = lambda x, y, m=9: hazard[int(y + OY) - m:int(y + OY) + m + 1, int(x + OX) - m:int(x + OX) + m + 1]
    for kind, x, y in SETS:
        good = lambda q, w: free_at(q, w, 8) and aside(q, w, 38 - (8 if OPEN else 0)) and far(q, w, 24)
        spots = [(x + k * 4 * math.cos(k * 2.4), y + k * 3 * math.sin(k * 2.4)) for k in range(24)]           # si no cabe, el hueco más cercano
        x, y = next((q for q in spots if good(*q)), (None, None))
        if x is None:
            print('  sin sitio:', kind)
            continue
        add(kind, x, y)
    for points, kinds, every in ROWS:
        n, walked, due, beside = 0, 0.0, every * .5, 58 if OPEN else 45
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            span = math.hypot(bx - ax, by - ay)
            while due < walked + span:
                t = (due - walked) / span
                for side in (-1, 1):
                    x, y = ax + (bx - ax) * t - (by - ay) / span * beside * side, ay + (by - ay) * t + (bx - ax) / span * beside * side
                    if free_at(x, y, 6) and far(x, y, 24) and y > -384:
                        add(kinds[(n + (side > 0)) % len(kinds)], x, y, side < 0)
                n, due = n + 1, due + every
            walked += span
    r = random.Random(61 + SEED)
    for cx, cy, reach_, kinds, amount, where in PATCH:
        put = 0
        for _ in range(1500):
            x, y = cx + r.uniform(-1, 1) * reach_, cy + r.uniform(-1, 1) * reach_ * .62
            if put >= amount or y > 240 or abs(x) > 690 or not free_at(x, y, 8) or trod[int(y + OY), int(x + OX)] < (46 if OPEN else 33) or y < -384 or not far(x, y, 38):
                continue
            if wet(x, y).all() if where == 'wet' else not wet(x, y).any():
                add(r.choice(kinds), x, y, r.random() < .5)
                put += 1


def columns():
    """Doce columnas que siguen el borde del Santuario, sea cual sea su forma."""
    for i in range(12):
        a = math.radians(15 + i * 30)
        k = (abs(math.cos(a)) ** ARENA_N + abs(math.sin(a)) ** ARENA_N) ** (-1 / ARENA_N) * .84
        yield SANCT[0] + math.cos(a) * k * ARENA_X, SANCT[1] - LEVEL + math.sin(a) * k * ARENA_R


def place_new():
    """Páramo de Ceniza y Dunas: mismas reglas de reparto, otra lista de objetos."""
    out = []
    add = lambda kind, x, y, flip=False: out.append((kind, int(x), int(y), flip))
    r = random.Random(5 + SEED)
    k = dict(tent='tent', light='brazier', pillar='pillar_ash', broken='pillar_ash_broken', wall='wall_ash', box='crate', big='rock_ash_big', rock='rock_ash', stone='rock_ash_b', left='monolith_ember', right='monolith_obsidian',
             gem_l='crystal_ember', gem_r='crystal_obsidian', back='great_forge', tall=('tree_burnt', 'tree_burnt_b', 'rock_ash_big', 'tree_burnt_b', 'rock_ash'), low=('rock_ash_b', 'rock_ash_b', 'crystal_ember', 'rock_ash')) if CINDER else \
        dict(tent='tent_sand', light='lantern', pillar='pillar_sand', broken='pillar_sand_broken', wall='wall_sand', box='urn', big='rock_sand_big', rock='rock_sand', stone='rock_sand_b', left='monolith_sun', right='monolith_moon',
             gem_l='bones', gem_r='crystal', back='great_idol', tall=('cactus', 'palm', 'rock_sand_big', 'cactus', 'rock_sand', 'palm_b'), low=('dry_bush', 'rock_sand_b', 'dry_bush', 'cactus'))
    if SUNKEN:
        k = dict(tent='tent_sea', light='pearl_lamp', pillar='pillar_sea', broken='pillar_sea_broken', wall='wall_sea', box='urn', big='rock_sea_big', rock='rock_sea', stone='brain_coral', left='monolith_tide', right='monolith_pearl',
                 gem_l='coral_red', gem_r='coral_violet', back='great_shell', tall=('coral_red', 'kelp', 'rock_sea_big', 'coral_violet', 'kelp_b', 'rock_sea', 'pillar_sea_broken'), low=('coral_gold', 'brain_coral', 'rock_sea_b', 'kelp'))
    if QUARTZ:
        k = dict(tent='tent_sand', light='prism_lamp', pillar='pillar_quartz', broken='pillar_quartz_broken', wall='wall_quartz', box='urn', big='rock_quartz_big', rock='rock_quartz', stone='rock_quartz_b', left='monolith_prism', right='monolith_zenith',
                 gem_l='crystal_violet', gem_r='crystal_cyan', back='great_prism', tall=('spire_violet', 'cactus', 'rock_quartz_big', 'spire_cyan', 'crystal_violet', 'rock_quartz', 'crystal_cyan'), low=('crystal_violet', 'rock_quartz_b', 'crystal_cyan', 'dry_bush'))
    cx, cy = CAMP
    for q in ((k['tent'], -96, -52), (k['tent'], 100, -62, True), ('campfire', 0, 38), (k['stone'], -46, 62), (k['stone'], 52, 60, True), (k['box'], -136, -22), (k['box'], -122, -10), (k['box'], 142, -30), (k['light'], -40, -92), (k['light'], 58, -98, True)):
        if free_at(cx + q[1], cy + q[2], 28 if q[0] == k['light'] else 12) and aside(cx + q[1], cy + q[2], 24):
            add(q[0], cx + q[1], cy + q[2], *q[3:])
    lamps(add, k['light'])
    x, y = CROSS
    for q in ((k['pillar'], -64, -392), (k['pillar'], 64, -392)):
        add(*q)
    for (x, y), name, gem in ((RUINS, k['left'], k['gem_l']), (GLADE, k['right'], k['gem_r'])):
        add(name, x, y - 52)
        for q in ((k['pillar'], -108, -66), (k['broken'], 108, -62), (k['broken'], -104, 58), (k['pillar'], 104, 62), (k['wall'], -52, -92), (k['wall'], 60, -94, True), (gem, -146, -6), (gem, 140, 8, True), (k['light'], -44, 88), (k['light'], 46, 90, True), (k['box'], 74, -44), (k['box'], -78, -40)):
            if free_at(x + q[1], y + q[2], 28 if q[0] in (k['pillar'], k['broken']) else 4) and aside(x + q[1], y + q[2]):
                add(q[0], x + q[1], y + q[2], *q[3:])
    add(k['back'], 0, -952 if QUARTZ else -914)
    for i, (px, py) in enumerate(columns()):
        if (abs(px) > 85 or py < SANCT[1]) and not (QUARTZ and abs(px) < 150 and py < -830):
            add(k['pillar'] if i % 3 else k['broken'], px, py)
    dress(add, out)
    fixed = list(out)
    for ix, iy in scatter(44, 60000, 21 + SEED):                                      # fuera del camino: alto y espaciado
        x, y = ix - OX, iy - OY
        if not wild[iy, ix] or face[min(H - 1, iy + 5), ix] or abs(x) > OX - 14 or iy < 40 or (abs(x) < 150 and y < -850):
            continue
        crown = reach[max(0, (iy - 90) // Q):(iy - 26) // Q, max(0, (ix - 24) // Q):(ix + 24) // Q]
        add(r.choice(k['low'] if crown.mean() > .12 else k['tall']), x, y, r.random() < .5)
    for ix, iy in scatter(26, 60000, 22 + SEED):
        x, y = ix - OX, iy - OY
        if any(math.hypot(x - q[1], y - q[2]) < 30 for q in fixed) or face[iy, ix] or p[g_y[iy, ix], ix] < 12 or arena[g_y[iy, ix], ix] < ARENA_R + 6 or hazard[max(0, iy - 8):iy + 9, max(0, ix - 8):ix + 9].any():
            continue
        if r.random() < (.10 if free_at(x, y) else .20):
            add(r.choice(k['low'][:2] if free_at(x, y) else k['low']), x, y, r.random() < .5)
    return out


def place_city():
    """Ruinas del Eclipse: una ciudad se coloca a mano, calle a calle; solo los árboles de fuera se reparten."""
    out = []
    short = dict(c='marble_column', d='marble_column_broken', e='marble_stump', f='fallen_column', l='sun_lamp', b='sun_brazier', A='ruin_house_a', B='ruin_house_b', C='ruin_house_c', s='sunflowers', S='sunflowers_b', v='veiled_statue',
                 t='feast_table', T='telescope', w='ruin_wall_a', W='ruin_wall_b', r='marble_rubble', R='marble_rubble_b', p='easel', m='monolith_hour', g='sundial', x='tree_dusk_a', y='tree_dusk_b', z='tree_dusk_c')
    for spot in CITY.split():
        kind, x, y = spot.split(',')[:3]
        x, y = int(x), int(y)
        if free_at(x, y) and kind not in 'mgsSlrRtpveb' and not aside(x, y, 30):
            print('  en mitad del paso:', short[kind], x, y)
        out.append((short[kind], x, y, spot.endswith('!')))
    fixed = list(out)
    for i, (px, py) in enumerate(columns()):
        if abs(px) > 85 or py < SANCT[1]:
            out.append((('marble_column', 'marble_column_broken', 'marble_column', 'marble_stump')[i % 4], int(px), int(py), False))
    r = random.Random(17)
    dark = at(VOID)
    for ix, iy in scatter(60, 40000, 21 + SEED):
        x, y = ix - OX, iy - OY
        if not wild[iy, ix] or dark[iy, ix] or face[min(H - 1, iy + 5), ix] or abs(x) > OX - 14 or iy < 40 or any(math.hypot(x - q[1], y - q[2]) < (74 if 'house' in q[0] else 40) for q in fixed):
            continue
        crown = reach[max(0, (iy - 90) // Q):(iy - 26) // Q, max(0, (ix - 30) // Q):(ix + 30) // Q]
        roomy = crown.mean() == 0 and abs(x) < 640 and not dark[max(0, iy - 60):iy + 6, max(0, ix - 60):ix + 60].any()
        if roomy and r.random() < .3 and all(math.hypot(x - q[1], y - q[2]) > 150 for q in out if 'house' in q[0]):
            out.append((r.choice(('ruin_house_a', 'ruin_house_b', 'ruin_house_c')), x, y, r.random() < .5))
            continue
        # Pegado al camino, solo lo que se atraviesa: un muro junto a la pared deja un hueco donde quedarse atrapado.
        if reach[max(0, (iy - 30) // Q):(iy + 26) // Q, max(0, (ix - 58) // Q):(ix + 58) // Q].any():
            out.append((r.choice(('sunflowers', 'sunflowers_b')), x, y, r.random() < .5))
            continue
        out.append((r.choice(('sunflowers', 'marble_rubble', 'ruin_wall_a', 'marble_rubble_b', 'sunflowers_b') if crown.mean() > .10 else ('tree_dusk_a', 'tree_dusk_b', 'tree_dusk_c', 'tree_dusk_a', 'tree_dusk_b', 'ruin_wall_b', 'marble_column_broken')), x, y, r.random() < .5))
    return out


def place():
    out = []
    add = lambda kind, x, y, flip=False: out.append((kind, int(x), int(y), flip))
    # Campamento de Entrada
    for q in (('tent', -96, -34), ('tent', 104, -24, True), ('campfire', 0, 38), ('log', -46, 62), ('log', 48, 60, True), ('crate', -136, -22), ('crate', -122, -10), ('crate', 142, -34),
              ('bush_flower', -150, 30)):
        if free_at(CAMP[0] + q[1], CAMP[1] + q[2], 12) and aside(CAMP[0] + q[1], CAMP[1] + q[2], 24):
            add(q[0], CAMP[0] + q[1], CAMP[1] + q[2], *q[3:])
    lamps(add, 'lantern')
    # Cruce y escalinata
    for q in (('pillar', -64, -392), ('pillar', 64, -392)):
        add(*q)
    # Ruinas de Esporas (monolito A)
    x, y = RUINS
    add('monolith_spore', x, y - 52)
    for q in (('pillar', -104, -78), ('pillar_broken', 104, -72), ('pillar_broken', -100, 62), ('pillar', 100, 66), ('wall', -48, -100), ('wall', 62, -104, True), ('mushroom_big', -148, -10),
              ('mushroom_big', 142, 12, True), ('mushroom_big', 40, 108), ('mushroom_small', -60, 30), ('mushroom_small', 66, -28), ('mushroom_small', -128, 46), ('mushroom_small', 14, 74),
              ('crystal_aether', -36, 98), ('bush_violet', 152, -44), ('bush_violet', -146, -56)):
        if free_at(x + q[1], y + q[2]) and aside(x + q[1], y + q[2]):
            add(q[0], x + q[1], y + q[2], *q[3:])
    # Claro de los Gálidos (monolito B)
    x, y = GLADE
    add('monolith_frost', x, y - 52)
    for q in (('crystal', -112, -62), ('crystal', 96, -70, True), ('crystal', -130, 34), ('pine_frost', -150, -96), ('pine_frost', 128, -98), ('reeds', -6, 62), ('reeds', 20, 96), ('reeds', 112, 14), ('bush_frost', -92, 84), ('bush_frost', 60, -84), ('rock_a', -60, 104)):
        if free_at(x + q[1], y + q[2]) and aside(x + q[1], y + q[2]):
            add(q[0], x + q[1], y + q[2], *q[3:])
    # Santuario del Coloso
    add('great_tree', 0, -914)
    for i, (px, py) in enumerate(columns()):
        if abs(px) > 85 or py < SANCT[1]:
            add('pillar' if i % 3 else 'pillar_broken', px, py)
    dress(add, out)
    fixed = list(out)
    # Bosque: denso fuera, casi nada dentro
    r = random.Random(5)
    spots = scatter(33, 60000, 21)
    for ix, iy in spots:
        x, y = ix - OX, iy - OY
        k = seen[iy, ix]
        if not wild[iy, ix] or face[min(H - 1, iy + 5), ix] or abs(x) > OX - 14 or iy < 40 or (abs(x) < 150 and y < -850):
            continue
        z = (0, 1, 2, 0, 1)[zone[iy, ix]]
        crown = reach[max(0, (iy - 104) // Q):(iy - 26) // Q, max(0, (ix - 26) // Q):(ix + 26) // Q]
        if crown.mean() > .12:                                                          # su copa taparía el camino: arbusto en su lugar
            add(r.choice((('bush', 'bush_flower', 'fern'), ('bush_violet', 'mushroom_small', 'bush_violet'), ('bush_frost', 'rock_b', 'bush_frost'))[z]), x, y, r.random() < .5)
            continue
        kinds = (('tree_coral', 'tree_coral', 'tree_a', 'tree_coral', 'tree_b') if zone[iy, ix] == 3 else ('tree_a', 'tree_b', 'tree_a', 'pine', 'tree_b', 'tree_a', 'pine', 'tree_b', 'tree_coral'), ('tree_violet', 'tree_violet', 'tree_b', 'mushroom_big'), ('pine_frost', 'pine_frost', 'pine'))[z]
        add(r.choice(kinds), x, y, r.random() < .5)
    for ix, iy in scatter(24, 60000, 22):                                              # sotobosque
        x, y = ix - OX, iy - OY
        z = (0, 1, 2, 0, 1)[zone[iy, ix]]
        near = any(math.hypot(x - q[1], y - q[2]) < 26 for q in fixed)
        if near or face[iy, ix] or p[g_y[iy, ix], ix] < 12 or arena[g_y[iy, ix], ix] < ARENA_R + 6 or pond[iy, ix] < 14:
            continue
        inside = free_at(x, y)
        if r.random() < (.10 if inside else .34):
            small = (('fern', 'fern', 'bush', 'bush_flower', 'rock_b'), ('mushroom_small', 'fern', 'bush_violet', 'mushroom_small'), ('bush_frost', 'rock_b', 'crystal', 'bush_frost'))[z]
            kind = r.choice(('fern', 'mushroom_small') if inside and z < 2 else small)
            add(kind, x, y, r.random() < .5)
    return out


def write_scenes():
    v = ', '.join('%g, %g' % (round(x, 1), round(y, 1)) for x, y in segments)
    with open(os.path.join(ROOT, 'world', 'maps', FILE + '_walls.tres'), 'w') as f:
        f.write('[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\nsegments = PackedVector2Array(%s)\n' % v)
    if '--scene' not in sys.argv:
        return
    props = place() if BIOME == 'grove' else place_city() if ECLIPSE else place_new()
    with open(os.path.join(ROOT, 'world', 'maps', FILE + '_props.tscn'), 'w') as f:
        f.write('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="res://world/props/world_prop.tscn" id="1"]\n\n'
                '[node name="Props" type="Node2D"]\ny_sort_enabled = true\n')
        for i, (kind, x, y, flip) in enumerate(props):
            f.write('\n[node name="%s_%d" parent="." instance=ExtResource("1")]\nposition = Vector2(%d, %d)\nkind = &"%s"\n%s' % (kind, i, x, y, kind, 'flip = true\n' if flip else ''))
    print(len(props), 'objetos')


os.makedirs(os.path.join(ROOT, 'world', 'maps'), exist_ok=True)
Image.fromarray(img).save(os.path.join(ROOT, 'assets', 'world', FILE + '_ground.png'), optimize=True)
box = (0, 0, 0, 0)
if BIOME == 'grove':
    show = (top & at(water & ~shore))
    ys, xs = np.nonzero(show)
    box = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    wm = np.zeros((H, W, 4), np.uint8)
    wm[show] = (255, 255, 255, 255)
    Image.fromarray(wm).crop(box).save(os.path.join(ROOT, 'assets', 'world', 'whispering_grove_water.png'), optimize=True)
elif not ECLIPSE:
    burns = at(hazard) & top
    if CINDER:                                                                      # margen de perdón: la lava quema 5 px más adentro de lo que se ve; en las grietas finas, 2
        lake_ = grow(~grow(~burns, 7), 9)
        burns = ~grow(~burns, 5) | (~grow(~burns, 2) & ~lake_)
    m = burns[Q // 2::Q, Q // 2::Q]                                      # una muestra cada 4 píxeles: basta para saber qué se pisa
    hm = np.zeros((*m.shape, 4), np.uint8)
    hm[m] = 255
    Image.fromarray(hm).save(os.path.join(ROOT, 'assets', 'world', FILE + '_hazard.png'), optimize=True)
write_scenes()
print('suelo %d x %d, agua en (%d, %d), %d segmentos de colisión' % (W, H, box[0] - OX, box[1] - OY, len(segments) // 2))
