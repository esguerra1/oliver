"""Pinta el hub "La Raíz Flotante": el corte de un tronco colosal que flota en el vacío.

  python3 tools/world/build_hub.py      suelo, colisión, objetos y NPC (reescribe hub_props.tscn)

Requiere: pip install pillow numpy
"""
import math
import os
import random

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
W, H, OX, OY = 1040, 840, 520, 410                  # tamaño y dónde cae el (0, 0): delante del Portal
RX, RY, DROP = 420, 330, 60                        # radios del tronco y alto de la corteza visible
hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in s.split()], np.uint8)
VOID = hx('#0b0a1a #100f26 #171634 #211f47 #2e2b5e')
WOOD = hx('#33243a #46323f #594147 #6b5150 #806459')
BARK = hx('#1a1426 #281d32 #38293b #4b3843 #63504f')
MOSS = hx('#1f4148 #2b5a52 #3b7158 #56905f #7db56c')
SLAB = hx('#30364f #424a63 #535d75 #68748a #8a96a5')
AETHER = hx('#3a2f86 #5a48b8 #7f6be0 #8ff5e4')

Y, X = np.mgrid[0:H, 0:W].astype(float)
X, Y = X - OX, Y - OY


def noise(cell, seed):
    g = np.random.default_rng(seed).uniform(-1, 1, (H // cell + 3, W // cell + 3))
    y, x = np.mgrid[0:H, 0:W] / cell
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u


N6, N14, N34, N80 = noise(6, 1), noise(14, 2), noise(34, 3), noise(80, 4)
ang = np.arctan2(Y / RY, X / RX)
lobes = 1 + .030 * np.sin(ang * 7 + 1) + .022 * np.sin(ang * 13 + 2) + .015 * np.sin(ang * 23)      # borde del tronco
k = np.hypot(X / RX, Y / RY) / lobes
R = k * 368

# --- vacío: bandas de nubes de éter y estrellas
v = N80 * .9 + N34 * .45 + (Y / H) * .7
img = VOID[np.digitize(v, (-.5, .05, .55, 1.0))]
rnd = random.Random(3)
for _ in range(260):
    x, y = rnd.randrange(2, W - 2), rnd.randrange(2, H - 2)
    img[y, x] = AETHER[rnd.choice((1, 2, 2, 3))]
    if rnd.random() < .12:
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            img[y + dy, x + dx] = AETHER[1]

# --- corteza: baja en vertical desde el borde, con raíces que cuelgan
floor = k < 1
column = np.where(floor.any(0), H - 1 - np.argmax(floor[::-1], 0), -1)
rows = np.arange(H)[:, None]
fall = rows - column[None, :]
xs = np.arange(W)
hang = DROP + 16 * np.sin(xs / 17.) + 12 * np.sin(xs / 7.3 + 1) + 26 * np.maximum(0, np.sin(xs / 31. + .7)) ** 3
side = (column[None, :] >= 0) & (fall > 0) & (fall < hang[None, :]) & (np.abs(X) < RX * .97)
ridge = np.sin(X / 5.2 + 1.6 * N14) + .5 * np.sin(X / 2.3 + N6)
tone = np.clip(2 + (ridge > .7).astype(int) - (ridge < -.6) - (fall > DROP * .55) - (X > 150) + (fall < 3) * 2, 0, 4)
img[side] = BARK[tone][side]
drip = side & (fall < 9 + 7 * N14 + 5 * np.sin(X / 6))
img[drip] = MOSS[np.clip(3 - (fall / 5).astype(int), 0, 4)][drip]

# --- anillos de crecimiento
ring = (R + 9 * N34 + 3 * N14) / 9.5
band = ring - np.floor(ring)
idx = np.floor(ring).astype(int)
t = 2 + ((idx * 7919) % 5 == 0).astype(int) - ((idx * 104729) % 4 == 0)
t = np.where(band < .13, 0, np.where(band < .26, t + 1, t))
crack = np.abs(np.sin(ang * 9 + .9 * N34 + .3)) < .016 + .0001 * R                                    # grietas radiales
t = np.where(crack & (R > 60) & (N14 > -.2), 0, t)
img[floor] = WOOD[np.clip(t, 0, 4)][floor]

# --- musgo en el borde y en manchas
moss = floor & ((k > .90 + .05 * N14) | (N34 + .5 * N14 > .82))
mt = 1 + np.digitize(N14 + .5 * N6, (-.4, .5))
img[moss] = MOSS[mt][moss]
edge = moss & ~(np.roll(moss, 1, 0) & np.roll(moss, -1, 0) & np.roll(moss, 1, 1) & np.roll(moss, -1, 1)) & (k < .97)
img[edge] = MOSS[0]
rim = floor & (~np.roll(floor, 2, 0) | ~np.roll(floor, 2, 1))
img[rim] = MOSS[4]
for _ in range(900):
    x, y = rnd.randrange(4, W - 4), rnd.randrange(6, H - 4)
    if moss[y, x] and k[y, x] < .985:
        for dx, dy, q in ((0, 0, 3), (1, -1, 3), (-1, -1, 3), (0, 1, 0)):
            img[y + dy, x + dx] = MOSS[q]


# --- caminos de losas y explanadas
def segment(ax, ay, bx, by):
    u = np.clip(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)
    return np.hypot(X - ax - u * (bx - ax), Y - ay - u * (by - ay))


# Cada puesto: centro de su explanada, radio y el emblema pintado en el suelo, a medio camino desde la plaza.
STATIONS = {'portal': (0, -214, 74, 'portal'), 'forge': (-268, -92, 62, 'hammer'), 'tavern': (-262, 118, 62, 'dish'), 'bazaar': (268, -92, 62, 'stall'),
            'garden': (268, 122, 70, 'dummy'), 'chronicle': (-104, -206, 0, 'quest'), 'dock': (0, 250, 40, 'island')}
SQUARE = (0, 14, 96)
ends = [(0, -150), (-222, -72), (-218, 98), (222, -72), (216, 100), (-104, -176), (0, 296)]
path = np.minimum.reduce([segment(0, 14, *q) for q in ends]) + 2 * N14
i, off = np.floor(Y / 11).astype(int), (np.floor(Y / 11).astype(int) % 2) * 9
j = np.floor((X + off) / 18).astype(int)
u, w = (X + off) - j * 18, Y - i * 11
key = (i * 7919 + j * 104729) % 9973
WIDE = 21
stone = (path < WIDE) & ((key % 97) / 97 > np.clip((path - 14) / 9, 0, 1) * .55) & floor
st = np.where((u < 1.2) | (w < 1.2), 0, np.where(key % 6 == 0, 1, 2) + (w < 2.3) + (path < 7))
img[stone] = SLAB[np.clip(st, 0, 4)][stone]
kerb = floor & (np.abs(path - WIDE - 1) < 1.3)                                                        # bordillo: el camino se lee de lejos
img[kerb] = WOOD[4]
img[floor & (np.abs(path - WIDE - 3) < 1)] = WOOD[0]


def pavement(cx, cy, r, tilt=1.35):
    """Losas en anillos concéntricos."""
    d = np.hypot(X - cx, (Y - cy) * tilt)
    a = np.arctan2((Y - cy) * tilt, X - cx)
    i = np.floor(d / 14).astype(int)
    n = np.maximum(5, np.round(6.283 * (i + .5) * 14 / 22)).astype(int)
    f = (a / 6.2832 + .5) * n + (i % 2) * .5
    key = (i * 7919 + (np.floor(f).astype(int) % n) * 104729) % 9973
    u, w = (f - np.floor(f)) * 6.283 * np.maximum(d, 1) / n, d - i * 14
    on = floor & (d < r + 1.5 * N14)
    st = np.where((u < 1.2) | (w < 1.2), 0, np.where(key % 5 == 0, 1, 2) + (key % 7 == 0))
    img[on] = SLAB[np.clip(st, 0, 4)][on]
    img[floor & (np.abs(d - r) < 1.4)] = SLAB[4]
    img[floor & (np.abs(d - r - 2.4) < 1.1)] = WOOD[0]
    return d, a


for name, (cx, cy, r, _) in STATIONS.items():
    if r:
        pavement(cx, cy, r)
d, a = pavement(*SQUARE)
petal = floor & (d < 92) & (d > 52) & (np.abs(((a * 8 / 6.2832) % 1) - .5) * 6.283 * d / 8 < 5.5 - np.abs(d - 72) * .27)   # rosa de los vientos
img[petal] = AETHER[1]
img[petal & (np.abs(((a * 8 / 6.2832) % 1) - .5) * 6.283 * d / 8 < 1.4)] = AETHER[2]
for (cx, cy, r0, c) in ((0, 14, 48, 2), (0, 14, 94, 2), (0, -214, 52, 3), (0, -214, 66, 2)):
    m = floor & (np.abs(np.hypot(X - cx, (Y - cy) * 1.35) - r0) < 1) & (N6 > -.7)
    img[m] = AETHER[c]
d, a = np.hypot(X, (Y + 214) * 1.35), np.arctan2((Y + 214) * 1.35, X)
img[(np.abs(((a * 12 / 6.2832) % 1) - .5) * 6.283 * d / 12 < 1.3) & (d > 54) & (d < 64)] = AETHER[3]
# arena del Jardín de Pruebas
d = np.hypot(X - 268, (Y - 122) * 1.35)
sand = floor & (d < 52 + 2 * N14)
img[sand] = hx('#5a4048 #7a5a50 #9a7a5e #b8987a')[np.where(np.abs(d - 40) < 1, 3, np.where(N14 + .5 * N6 > .4, 2, 1))][sand]


def emblem(icon, cx, cy, plate=22):
    """Letrero en el suelo: medallón de piedra con el icono del puesto incrustado."""
    d = np.hypot(X - cx, (Y - cy) * 1.25)
    img[d < plate] = SLAB[1]
    img[np.abs(d - plate) < 1.2] = AETHER[3]
    img[np.abs(d - plate + 3) < 1] = SLAB[0]
    art = np.array(Image.open(os.path.join(ROOT, 'assets', 'icons', icon + '.png')).convert('RGBA'))
    h, w = art.shape[:2]
    y0, x0 = int(cy + OY - h / 2), int(cx + OX - w / 2)
    spot = img[y0:y0 + h, x0:x0 + w]
    on = art[..., 3] > 128
    spot[on] = (art[..., :3][on] * .72 + SLAB[1] * .28).astype(np.uint8)


for name, x, y in (('hammer', -148, -40), ('dish', -146, 66), ('stall', 148, -40), ('dummy', 146, 66), ('portal', 0, -104), ('quest', -66, -104), ('island', 0, 146)):
    emblem(name, x, y)
# muelle de tablas al sur
dock = (np.abs(X) < 19) & (Y > 292) & (Y < 372)
pl = hx('#3e2830 #6a4440 #8f6450 #b88a68')
img[dock] = pl[np.where((Y.astype(int) % 7) == 0, 0, np.where((Y.astype(int) // 7) % 3 == 0, 3, 2))][dock]
img[(np.abs(np.abs(X) - 19) < 1.2) & (Y > 292) & (Y < 374)] = pl[0]
img[(np.abs(X) < 19) & (Y >= 372) & (Y < 378)] = pl[1]

os.makedirs(os.path.join(ROOT, 'assets', 'world'), exist_ok=True)
Image.fromarray(img).save(os.path.join(ROOT, 'assets', 'world', 'hub_ground.png'), optimize=True)

# --- colisión: el borde, algo hacia dentro
pts = []
for q in range(96):
    b = q / 96 * 6.28318
    r = .955 * (1 + .030 * math.sin(b * 7 + 1) + .022 * math.sin(b * 13 + 2) + .015 * math.sin(b * 23))
    x, y = RX * r * math.cos(b), RY * r * math.sin(b)
    pts.append((x, 352.0 if abs(x) < 18 and y > 0 else y))                 # el muelle sobresale
segs = [c for p, q in zip(pts, pts[1:] + pts[:1]) for c in (*p, *q)]
with open(os.path.join(ROOT, 'world', 'maps', 'hub_walls.tres'), 'w') as f:
    f.write('[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\nsegments = PackedVector2Array(%s)\n' % ', '.join('%.1f' % c for c in segs))

PROPS = (('nexus_heart', 0, 16), ('portal', 0, -226), ('lantern', -64, -196), ('lantern', 64, -196, True), ('crystal_aether', -84, -250), ('crystal_aether', 84, -250), ('root_arch', 172, -236, True),
         ('board', -110, -216), ('bookshelf', -150, -214), ('lantern', -166, -188), ('bush_violet', 130, -210),
         ('furnace', -300, -136), ('anvil', -262, -98), ('barrel', -326, -96), ('crate', -232, -138), ('crate', -218, -126), ('lantern', -206, -110),
         ('table', -304, 128), ('table', -232, 146), ('barrel', -336, 96), ('barrel', -320, 86), ('campfire', -268, 160), ('log', -270, 188), ('stall', -262, 82), ('lantern', -204, 78),
         ('stall', 244, -122), ('stall', 304, -110), ('crate', 336, -78), ('barrel', 206, -116), ('crystal', 330, -128), ('lantern', 206, -56, True), ('bush_flower', 268, -160),
         ('fence', 214, 84), ('fence', 320, 84), ('fence', 268, 196), ('lantern', 200, 100, True), ('crate', 336, 150), ('log', 210, 178),
         ('boat', 92, 344), ('lantern', -26, 286), ('lantern', 26, 286, True), ('barrel', -44, 268), ('crate', -58, 256), ('crate', 48, 262),
         ('lantern', -96, 40), ('lantern', 96, 40, True), ('lantern', -70, -44), ('lantern', 70, -44, True), ('bush_flower', -112, -6), ('bush_flower', 112, -6), ('fern', -92, 84), ('fern', 92, 84),
         ('tree_coral', -366, -20), ('tree_a', 366, 20), ('tree_a', -196, -206), ('tree_coral', 214, -204), ('mushroom_big', -352, 40), ('mushroom_small', -330, 54), ('mushroom_small', 350, 60),
         ('tree_violet', -150, 220), ('tree_violet', 150, 226), ('bush', -190, 212), ('bush', 196, 220), ('rock_b', 372, -30), ('rock_b', -374, 10), ('fern', -160, 10), ('fern', 164, 16), ('mushroom_big', 118, 262), ('bush_violet', -112, 258))
NPCS = (('kaelen', 'Kaelen', 'Herrero', 'forge', 'hammer', -268, -64), ('mira', 'Mira', 'Tabernera', 'tavern', 'dish', -262, 112),
        ('vespera', 'Vespera', 'Mercader del Velo', 'bazaar', 'stall', 274, -78), ('lyra', 'Lyra', 'Cronista', 'contracts', 'quest', -110, -188),
        ('tork', 'Tork', 'Maestro de Guerra', 'training', 'dummy', 222, 128), ('bram', 'Bram', 'Guardamuelle', 'travel', 'island', -20, 318))
with open(os.path.join(ROOT, 'world', 'maps', 'hub_props.tscn'), 'w') as f:
    f.write('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="res://world/props/world_prop.tscn" id="1"]\n[ext_resource type="PackedScene" path="res://entities/npc/npc.tscn" id="2"]\n'
            '[ext_resource type="Script" path="res://world/interactable.gd" id="3"]\n[ext_resource type="Script" path="res://world/seal_ring.gd" id="4"]\n\n[node name="Props" type="Node2D"]\ny_sort_enabled = true\n')
    for i, (kind, x, y, *flip) in enumerate(PROPS):
        f.write('\n[node name="%s_%d" parent="." instance=ExtResource("1")]\nposition = Vector2(%d, %d)\nkind = &"%s"\n%s' % (kind, i, x, y, kind, 'flip = true\n' if flip else ''))
    for name, label, title, service, icon, x, y in NPCS:
        f.write('\n[node name="%s" parent="." instance=ExtResource("2")]\nposition = Vector2(%d, %d)\ndisplay_name = "%s"\ntitle = "%s"\nicon = &"%s"\nservice = &"%s"\n' % (name, x, y, label, title, icon, service))
    f.write('\n[node name="Seals" type="Node2D" parent="."]\nposition = Vector2(0, 16)\nscript = ExtResource("4")\n'
            '\n[node name="SealsUse" type="Node2D" parent="."]\nposition = Vector2(0, 40)\nscript = ExtResource("3")\nservice = &"path"\nprompt = "Mirar los sellos"\nreach = 30.0\n')
    f.write('\n[node name="PortalUse" type="Node2D" parent="."]\nposition = Vector2(0, -198)\nscript = ExtResource("3")\nservice = &"portal"\nprompt = "Cruzar el Velo"\nreach = 46.0\n')

# medidas en la escena del mapa
import re
path = os.path.join(ROOT, 'world', 'maps', 'hub.tscn')
scene = open(path).read()
scene = re.sub(r'Rect2\(-?\d+, -?\d+, \d+, \d+\)', 'Rect2(%d, %d, %d, %d)' % (-OX, -OY, W, H), scene)
scene = re.sub(r'position = Vector2\(-?\d+, -?\d+\)(\ntexture = ExtResource\("2"\))', 'position = Vector2(%d, %d)\\1' % (-OX, -OY), scene)
scene = re.sub(r'&"camp": Vector2\([^)]*\)', '&"camp": Vector2(0, 96)', scene)
scene = re.sub(r'&"dummy": Vector2\([^)]*\)', '&"dummy": Vector2(268, 108)', scene)
open(path, 'w').write(scene)
print('hub', W, H)
