"""Pinta el terreno de las incursiones y calcula su colisión y la colocación de los objetos.

  python3 tools/world/build_grove.py [grove|cinder|dunes|sunken|quartz]    Arboleda Susurrante (por defecto) o cualquiera de las otras incursiones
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
W, H, OX, OY = 1440, 1300, 720, 1040            # tamaño y dónde cae el (0, 0) del juego: el Campamento
LEVEL = 30                                     # alto de un acantilado
BIOME = next((q for q in sys.argv[1:] if q in ('grove', 'cinder', 'dunes', 'sunken', 'quartz')), 'grove')
CINDER, DUNES, SUNKEN, QUARTZ = (BIOME == q for q in ('cinder', 'dunes', 'sunken', 'quartz'))
FILE = dict(grove='whispering_grove', cinder='cinder_moor', dunes='lost_dunes', sunken='sunken_sanctuary', quartz='crystal_desert')[BIOME]
SEED = dict(grove=0, cinder=100, dunes=200, sunken=300, quartz=400)[BIOME]
rng = np.random.default_rng(7)
RND = random.Random(7)

CAMP, CROSS, RUINS, GLADE, SANCT = (0, 0), (0, -260), (-440, -250), (440, -250), (0, -640)
REGIONS = ((*CAMP, 235, 150), (*CROSS, 150, 95), (*RUINS, 200, 155), (*GLADE, 205, 160))      # elipses a ras de suelo
ARENA_R = 200                                  # el Santuario: círculo elevado
PATHS = ((CAMP, (22, -130), CROSS), (CROSS, (-150, -285), (-280, -240), RUINS), (CROSS, (160, -230), (290, -262), GLADE), (CROSS, (0, -470)), (CAMP, (-10, 120), (12, 300)))
POND = (505, -195, 88, 56)
if CINDER:                                     # el camino serpentea; las dos forjas quedan a distinta altura
    CROSS, RUINS, GLADE = (30, -265), (-430, -330), (470, -170)
    REGIONS = ((*CAMP, 215, 140), (*CROSS, 165, 90), (*RUINS, 215, 150), (*GLADE, 190, 165), (-300, -90, 110, 70))
    PATHS = ((CAMP, (-20, -120), CROSS), (CROSS, (-130, -240), (-290, -300), RUINS), (CROSS, (190, -290), (330, -190), GLADE), (CAMP, (-160, -50), (-300, -90), (-400, -190), RUINS), (CROSS, (0, -470)), (CAMP, (-10, 120), (12, 300)))
    POND = (5000, 5000, 88, 56)
elif DUNES:                                    # grandes explanadas abiertas, comunicadas por dos lados
    CROSS, RUINS, GLADE = (-20, -255), (-450, -190), (440, -300)
    REGIONS = ((*CAMP, 260, 150), (*CROSS, 190, 105), (*RUINS, 220, 175), (*GLADE, 225, 160), (290, -70, 140, 80))
    PATHS = ((CAMP, (10, -130), CROSS), (CROSS, (-200, -230), RUINS), (CROSS, (180, -290), GLADE), (CAMP, (170, -40), (290, -70), (380, -190), GLADE), (CROSS, (0, -470)), (CAMP, (-10, 120), (12, 300)))
    POND = (5000, 5000, 88, 56)
elif SUNKEN:                                   # un anillo de terrazas: se puede rodear entero, con dos islotes en medio del canal
    CROSS, RUINS, GLADE = (10, -262), (-455, -285), (455, -225)
    REGIONS = ((*CAMP, 225, 145), (*CROSS, 170, 100), (*RUINS, 205, 165), (*GLADE, 215, 170), (-330, -60, 120, 75), (300, -30, 105, 66))
    PATHS = ((CAMP, (0, -130), CROSS), (CROSS, (-160, -300), (-300, -310), RUINS), (CROSS, (170, -300), (320, -270), GLADE), (CAMP, (-170, -20), (-330, -60), (-440, -150), RUINS),
             (CAMP, (160, -5), (300, -30), (430, -100), GLADE), (CROSS, (0, -470)), (CAMP, (-10, 120), (12, 300)))
    POND = (5000, 5000, 88, 56)
elif QUARTZ:                                   # dos mesetas unidas por un arco por el sur y otro por el norte
    CROSS, RUINS, GLADE = (-10, -248), (-445, -320), (460, -225)
    REGIONS = ((*CAMP, 240, 142), (*CROSS, 178, 100), (*RUINS, 215, 150), (*GLADE, 215, 165), (-255, -92, 122, 76), (232, -352, 108, 60))
    PATHS = ((CAMP, (14, -130), CROSS), (CROSS, (-160, -290), (-300, -330), RUINS), (CROSS, (110, -320), (232, -352), (350, -300), GLADE), (CAMP, (-130, -60), (-255, -92), (-390, -200), RUINS),
             (CAMP, (190, -25), (370, -95), GLADE), (CROSS, (0, -470)), (CAMP, (-10, 120), (12, 300)))
    POND = (5000, 5000, 88, 56)
STAIRS = (-46, 46, -462, -402)                 # x0, x1, y arriba, y abajo


# ---------------------------------------------------------------- ruido y campos
def noise(cell, seed):
    """Ruido de valor suave, entre -1 y 1."""
    g = np.random.default_rng(seed + SEED).uniform(-1, 1, (H // cell + 3, W // cell + 3))
    y, x = np.mgrid[0:H, 0:W] / cell
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u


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
arena = np.hypot(X - SANCT[0], Y - SANCT[1])
low = np.minimum.reduce([ellipse(*r) for r in REGIONS] + [path - 62]) + WARP
high = np.minimum(arena - ARENA_R, np.maximum(np.abs(X) - 74, np.abs(Y + 480) - 40)) + WARP * .35
stairs = (X >= STAIRS[0]) & (X < STAIRS[1]) & (Y >= STAIRS[2]) & (Y < STAIRS[3])

height = np.full((H, W), LEVEL)
height[low < 0] = 0
north = Y < -430 + 10 * N40                                                      # la mitad norte sube un nivel
height[north] = LEVEL * 2
height[high < 0] = LEVEL
DAIS = np.maximum(np.abs(X) - 92, np.abs(Y + 812) - 42) + 5 * np.clip(np.abs(X) / 92, 0, 1) ** 4 * 3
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
    src = np.minimum(rows + k, H - 1)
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
    GRASS, SPORE, FROST = hx('#b5743a #d09247 #e6ae5c #f4c878 #ffe6a8'), hx('#a8674c #c5835a #dba06e #ecbd8a #fbdcb0'), hx('#b08a5c #cca672 #e0c08c #efd6a8 #fff0cc')
    DIRT, SLAB = hx('#94603a #b27c48 #c8935a #daab70 #f0cd96'), hx('#7a5a6c #a07c80 #bc9a92 #d2b4a6 #f0dcc6')
    ROCK, WATER = hx('#4a2c4c #6e4458 #96645c #be8e66 #e6be84'), hx('#5a4a9c #7a6cc8 #7fb4e0 #c4f0f4')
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
zone[(np.hypot((X - RUINS[0]) / 255, (Y - RUINS[1]) / 215) + .13 * N16 + .10 * N40) < 1] = 1
zone[(np.hypot((X - GLADE[0]) / 265, (Y - GLADE[1]) / 225) + .13 * N16 + .10 * N40) < 1] = 2
PAL = np.stack([GRASS, SPORE, FROST])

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
    for field, tones in ((N40 + .30 * N16 + .10 * N8, hx('#5a3bb5 #8d63e8 #d9c2ff')), (N90 + .45 * N40 + .16 * N16, hx('#1f7f9c #3fc4d8 #c9fbff'))):
        wide = .020 + .030 * np.clip(N16, 0, 1)
        ground = np.where((np.abs(field) < wide + .014)[..., None], ROCK[2], ground)
        ground = np.where((np.abs(field) < wide)[..., None], tones[1], ground)
        ground = np.where(((field > 0) & (field < wide * .5))[..., None], tones[2], ground)
        ground = np.where(((field < -wide * .55) & (field > -wide))[..., None], tones[0], ground)
# --- suelo peligroso: grietas de lava o arenas movedizas, siempre lejos de lo que hay que pisar
safe = np.minimum.reduce([np.hypot(X - q[0], (Y - q[1]) * 1.2) - r for q, r in ((CAMP, 130), (RUINS, 62), (GLADE, 62), ((0, -470), 90))])
hazard = np.zeros((H, W), bool)
if CINDER:
    vein = np.abs(N40 + .34 * N16 + .10 * N8)
    inner = np.abs(np.hypot(X - SANCT[0], Y - SANCT[1]) - 104)
    ang0 = np.arctan2(Y - SANCT[1], X - SANCT[0])
    moat = (inner < 5 + 2.5 * N16) & (np.abs(((ang0 * 4 / 6.2832) % 1) - .5) < .30)
    hazard = ((vein < .045 + .03 * np.clip(N90, 0, 1)) & (N90 > -.35) & (safe > 0) & (path > 13) & (arena > ARENA_R)) | (moat & (arena < ARENA_R))
elif DUNES:
    PITS = ((-300, -262, 34), (-560, -130, 38), (150, -205, 30), (300, -60, 40), (560, -280, 36), (-120, 88, 28))
    for px, py, pr in PITS:
        hazard |= np.hypot(X - px, (Y - py) * 1.45) + 3 * N16 < pr

elif SUNKEN:                                                                       # charcos anchos; el Santuario entero, menos sus islas de piedra
    hazard = (N40 + .5 * N90 + .22 * N16 < -.30) & (safe > 0) & (arena > ARENA_R)
    DRY = [(SANCT[0] + 122 * math.cos(math.radians(q)), SANCT[1] + 112 * math.sin(math.radians(q)), 35) for q in (30, 90, 150, 210, 270, 330)] + [(0, SANCT[1], 40)]
    islands = np.minimum.reduce([np.hypot(X - q, (Y - w) * 1.12) - e for q, w, e in DRY]) + 1.5 * N8
    hazard |= (arena < ARENA_R - 15) & (islands > 0)
elif QUARTZ:                                                                       # placas de cristal pulido: resbalan
    hazard = (N40 + .55 * N90 + .20 * N16 < -.36) & (safe > 0) & (path > 16) & (arena > ARENA_R)
# --- camino de tierra, con borde oscuro y piedrecitas
p = path - 25 + 9 * N40 + 5 * N16 + 2.6 * N8
in_path = (p < 0) & (arena > ARENA_R - 24)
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
ground, s1 = slabs(ground, arena, ARENA_R - 16, .02, 19, *SANCT)
ground, s2 = slabs(ground, np.maximum(np.abs(X - RUINS[0] + 6) - 100, np.abs(Y - RUINS[1] + 4) - 70) + 100 + 12 * N16, 100, .24, 0, *RUINS)
ground, s3 = slabs(ground, np.hypot(X - 385, (Y + 275) * 1.15), 66, .12, 17, 385, -275)
sigil = np.zeros((H, W), bool)                                                      # sello del Coloso
ang = np.arctan2(Y - SANCT[1], X - SANCT[0])
for r0, w in ((62, 1.6), (70, 1.0), (132, 1.6)):
    sigil |= np.abs(arena - r0) < w
sigil |= (np.abs(((ang * 8 / 6.2832) % 1) - .5) * 6.28 * arena / 8 < 1.4) & (arena > 70) & (arena < 132)
petal = 34 + 14 * np.cos(ang * 4)
sigil |= np.abs(arena - petal) < 1.8
sigil &= N8 + N16 > -.9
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
    ground = np.where((hazard & glint)[..., None], hx('#f4ffff')[0], ground)
    rim_q = hazard & (~np.roll(hazard, 2, 0) | ~np.roll(hazard, 1, 1) | ~np.roll(hazard, -1, 1))
    ground = np.where(rim_q[..., None], hx('#c4f0f4')[0], ground)
    under = ~hazard & np.roll(hazard, 2, 0)
    ground = np.where(under[..., None], ROCK[1], ground)
    ground = np.where((DAIS < 0)[..., None], SLAB[np.where(DAIS > -4, 4, np.where((np.abs(X) % 23 < 1.5) | ((Y + 812) % 17 < 1.5), 1, 3))], ground)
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
blocked = (face & ~at(stairs)) | wild | (jump & ~at(stairs)) | (top & at(pond < -3))
walk_stairs = (np.abs(X) < 44) & (Y > STAIRS[2] - LEVEL - 4) & (Y < STAIRS[3] + 8)
blocked &= ~walk_stairs
blocked[:6], blocked[-6:], blocked[:, :6], blocked[:, -6:] = True, True, True, True

# quedarse solo con lo que se alcanza desde el Campamento
Q = 4
free = ~blocked[Q // 2::Q, Q // 2::Q]
reach, todo = np.zeros_like(free), [(OY // Q, OX // Q)]
reach[todo[0]] = True
while todo:
    a, b = todo.pop()
    for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
        if 0 <= c < free.shape[0] and 0 <= d < free.shape[1] and free[c, d] and not reach[c, d]:
            reach[c, d] = True
            todo.append((c, d))
for name, (x, y) in dict(cruce=CROSS, ruinas=RUINS, claro=(GLADE[0] - 55, GLADE[1]), santuario=SANCT).items():
    assert reach[(y + OY) // Q, (x + OX) // Q], 'no se llega a: ' + name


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
def free_at(x, y, margin=0):
    a, b = int(y + OY) // Q, int(x + OX) // Q
    m = max(1, margin // Q)
    return reach[max(0, a - m):a + m + 1, max(0, b - m):b + m + 1].all()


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
    for q in ((k['tent'], -96, -52), (k['tent'], 100, -62, True), ('campfire', 0, 38), (k['stone'], -46, 62), (k['stone'], 52, 60, True), (k['box'], -136, -22), (k['box'], -122, -10), (k['box'], 142, -30), (k['light'], -40, -92), (k['light'], 58, -98, True)):
        add(*q)
    x, y = CROSS
    for q in ((k['light'], x - 74, y + 20), (k['light'], x + 78, y - 26, True), (k['pillar'], -64, -392), (k['pillar'], 64, -392), (k['rock'], x + 118, y + 34)):
        add(*q)
    for (x, y), name, gem in ((RUINS, k['left'], k['gem_l']), (GLADE, k['right'], k['gem_r'])):
        add(name, x, y - 52)
        for q in ((k['pillar'], -108, -66), (k['broken'], 108, -62), (k['broken'], -104, 58), (k['pillar'], 104, 62), (k['wall'], -52, -92), (k['wall'], 60, -94, True), (gem, -146, -6), (gem, 140, 8, True), (k['light'], -44, 88), (k['light'], 46, 90, True), (k['box'], 74, -44), (k['box'], -78, -40)):
            if reach[(y + q[2] + OY) // Q, (x + q[1] + OX) // Q]:
                add(q[0], x + q[1], y + q[2], *q[3:])
    add(k['back'], 0, -872 if QUARTZ else -834)
    for i in range(8):
        a = math.radians(22.5 + i * 45)
        px, py = SANCT[0] + math.cos(a) * 168, SANCT[1] - LEVEL + math.sin(a) * 158
        if (abs(px) > 60 or py < SANCT[1]) and not (QUARTZ and abs(px) < 130 and py < -760):
            add(k['pillar'] if i % 3 else k['broken'], px, py)
    fixed = list(out)
    for ix, iy in scatter(44, 60000, 21 + SEED):                                      # fuera del camino: alto y espaciado
        x, y = ix - OX, iy - OY
        if not wild[iy, ix] or face[min(H - 1, iy + 5), ix] or abs(x) > OX - 14 or iy < 40 or (abs(x) < 150 and y < -770):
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


def place():
    out = []
    add = lambda kind, x, y, flip=False: out.append((kind, int(x), int(y), flip))
    # Campamento de Entrada
    for q in (('tent', -96, -52), ('tent', 100, -66, True), ('campfire', 0, 38), ('log', -46, 62), ('log', 48, 60, True), ('crate', -136, -22), ('crate', -122, -10), ('crate', 142, -34),
              ('lantern', -34, -96), ('lantern', 66, -104, True), ('lantern', -52, 118), ('rock_a', 188, 28), ('bush_flower', -190, 30), ('bush', 178, 58)):
        add(*q)
    # Cruce y escalinata
    for q in (('lantern', -62, -236), ('lantern', 60, -300, True), ('pillar', -64, -392), ('pillar', 64, -392), ('bush_flower', 104, -330), ('rock_b', -112, -210)):
        add(*q)
    # Ruinas de Esporas (monolito A)
    x, y = RUINS
    add('monolith_spore', x, y - 52)
    for q in (('pillar', -104, -78), ('pillar_broken', 104, -72), ('pillar_broken', -100, 62), ('pillar', 100, 66), ('wall', -48, -100), ('wall', 62, -104, True), ('mushroom_big', -148, -10),
              ('mushroom_big', 142, 12, True), ('mushroom_big', 40, 108), ('mushroom_small', -60, 30), ('mushroom_small', 66, -28), ('mushroom_small', -128, 46), ('mushroom_small', 14, 74),
              ('crystal_aether', -36, 98), ('bush_violet', 152, -44), ('bush_violet', -146, -56), ('wall', -20, 92)):
        add(q[0], x + q[1], y + q[2], *q[3:])
    # Claro de los Gálidos (monolito B)
    add('monolith_frost', 385, -318)
    for q in (('crystal', 312, -300), ('crystal', 458, -318, True), ('crystal', 300, -190), ('crystal', 592, -262), ('pine_frost', 330, -350), ('pine_frost', 520, -330), ('pine_frost', 560, -345), ('rock_a', 390, -148),
              ('reeds', 412, -212), ('reeds', 430, -168), ('reeds', 520, -266), ('bush_frost', 348, -160), ('bush_frost', 490, -300), ('rock_b', 604, -190)):
        add(*q)
    # Santuario del Coloso
    add('great_tree', 0, -834)
    for i in range(8):
        a = math.radians(22.5 + i * 45)
        px, py = SANCT[0] + math.cos(a) * 168, SANCT[1] - LEVEL + math.sin(a) * 158
        if abs(px) > 60 or py < SANCT[1]:
            add('pillar' if i % 3 else 'pillar_broken', px, py)
    fixed = list(out)
    # Bosque: denso fuera, casi nada dentro
    r = random.Random(5)
    spots = scatter(33, 60000, 21)
    for ix, iy in spots:
        x, y = ix - OX, iy - OY
        k = seen[iy, ix]
        if not wild[iy, ix] or face[min(H - 1, iy + 5), ix] or abs(x) > OX - 14 or iy < 40 or (abs(x) < 150 and y < -770):
            continue
        z = zone[iy, ix]
        crown = reach[max(0, (iy - 104) // Q):(iy - 26) // Q, max(0, (ix - 26) // Q):(ix + 26) // Q]
        if crown.mean() > .12:                                                          # su copa taparía el camino: arbusto en su lugar
            add(r.choice((('bush', 'bush_flower', 'fern'), ('bush_violet', 'mushroom_small', 'bush_violet'), ('bush_frost', 'rock_b', 'bush_frost'))[z]), x, y, r.random() < .5)
            continue
        kinds = (('tree_a', 'tree_b', 'tree_a', 'pine', 'tree_b', 'tree_a', 'pine', 'tree_b', 'tree_coral'), ('tree_violet', 'tree_violet', 'tree_b', 'mushroom_big'), ('pine_frost', 'pine_frost', 'pine'))[z]
        add(r.choice(kinds), x, y, r.random() < .5)
    for ix, iy in scatter(24, 60000, 22):                                              # sotobosque
        x, y = ix - OX, iy - OY
        z = zone[iy, ix]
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
    props = place() if BIOME == 'grove' else place_new()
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
else:
    m = (at(hazard) & top)[Q // 2::Q, Q // 2::Q]                                      # una muestra cada 4 píxeles: basta para saber qué se pisa
    hm = np.zeros((*m.shape, 4), np.uint8)
    hm[m] = 255
    Image.fromarray(hm).save(os.path.join(ROOT, 'assets', 'world', FILE + '_hazard.png'), optimize=True)
write_scenes()
print('suelo %d x %d, agua en (%d, %d), %d segmentos de colisión' % (W, H, box[0] - OX, box[1] - OY, len(segments) // 2))
