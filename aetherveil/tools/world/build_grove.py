"""Pinta el terreno de la Arboleda Susurrante y calcula su colisión y la colocación de los objetos.

  python3 tools/world/build_grove.py             suelo, agua y colisión
  python3 tools/world/build_grove.py --scene     además reescribe los objetos (whispering_grove_props.tscn);
                                                 borra lo que hayas movido a mano en el editor

El mapa se describe abajo con formas (REGIONS, PATHS, POND...). Cada píxel de suelo tiene una altura en píxeles y se
proyecta hacia arriba: los acantilados, escalones y taludes salen solos de esa altura.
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
rng = np.random.default_rng(7)
RND = random.Random(7)

CAMP, CROSS, RUINS, GLADE, SANCT = (0, 0), (0, -260), (-440, -250), (440, -250), (0, -640)
REGIONS = ((*CAMP, 235, 150), (*CROSS, 150, 95), (*RUINS, 200, 155), (*GLADE, 205, 160))      # elipses a ras de suelo
ARENA_R = 200                                  # el Santuario: círculo elevado
PATHS = ((CAMP, (22, -130), CROSS), (CROSS, (-150, -285), (-280, -240), RUINS), (CROSS, (160, -230), (290, -262), GLADE), (CROSS, (0, -470)), (CAMP, (-10, 120), (12, 300)))
POND = (505, -195, 88, 56)
STAIRS = (-46, 46, -462, -402)                 # x0, x1, y arriba, y abajo


# ---------------------------------------------------------------- ruido y campos
def noise(cell, seed):
    """Ruido de valor suave, entre -1 y 1."""
    g = np.random.default_rng(seed).uniform(-1, 1, (H // cell + 3, W // cell + 3))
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
for x, y in scatter(15, 30000, 12):
    if N40[y, x] + .6 * N16[y, x] > .60:
        c = BLOOM[zone[y, x]][(x // 37 + y // 41) % 3]
        ground[y, x] = c
        if RND.random() < .6:
            ground[y, x + 1], ground[y + 1, x] = c, PAL[zone[y, x], 0]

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
ground = np.where(sigil[..., None], hx('#3fa7a0')[0], ground)
ground = np.where((sigil & ~np.roll(sigil, 1, 0))[..., None], hx('#7fe0cf')[0], ground)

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
    with open(os.path.join(ROOT, 'world', 'maps', 'whispering_grove_walls.tres'), 'w') as f:
        f.write('[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\nsegments = PackedVector2Array(%s)\n' % v)
    if '--scene' not in sys.argv:
        return
    props = place()
    with open(os.path.join(ROOT, 'world', 'maps', 'whispering_grove_props.tscn'), 'w') as f:
        f.write('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="res://world/props/world_prop.tscn" id="1"]\n\n'
                '[node name="Props" type="Node2D"]\ny_sort_enabled = true\n')
        for i, (kind, x, y, flip) in enumerate(props):
            f.write('\n[node name="%s_%d" parent="." instance=ExtResource("1")]\nposition = Vector2(%d, %d)\nkind = &"%s"\n%s' % (kind, i, x, y, kind, 'flip = true\n' if flip else ''))
    print(len(props), 'objetos')


os.makedirs(os.path.join(ROOT, 'world', 'maps'), exist_ok=True)
Image.fromarray(img).save(os.path.join(ROOT, 'assets', 'world', 'whispering_grove_ground.png'), optimize=True)
show = (top & at(water & ~shore))
ys, xs = np.nonzero(show)
box = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
wm = np.zeros((H, W, 4), np.uint8)
wm[show] = (255, 255, 255, 255)
Image.fromarray(wm).crop(box).save(os.path.join(ROOT, 'assets', 'world', 'whispering_grove_water.png'), optimize=True)
write_scenes()
print('suelo %d x %d, agua en (%d, %d), %d segmentos de colisión' % (W, H, box[0] - OX, box[1] - OY, len(segments) // 2))
