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
W, H, OX, OY = 860, 720, 430, 340                  # tamaño y dónde cae el (0, 0): delante del Portal
RX, RY, DROP = 330, 262, 58                        # radios del tronco y alto de la corteza visible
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
R = k * 290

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
tone = np.clip(2 + (ridge > .7).astype(int) - (ridge < -.6) - (fall > DROP * .55) - (X > 120) + (fall < 3) * 2, 0, 4)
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


PATHS = ((0, 30, -200, 22), (0, 30, 196, 22), (0, 30, 0, -150), (0, 30, 0, 152), (0, 30, 150, -120), (0, 30, -158, -106))
path = np.minimum.reduce([segment(*q) for q in PATHS]) + 3 * N14
i, off = np.floor(Y / 11).astype(int), (np.floor(Y / 11).astype(int) % 2) * 9
j = np.floor((X + off) / 18).astype(int)
u, w = (X + off) - j * 18, Y - i * 11
key = (i * 7919 + j * 104729) % 9973
stone = (path < 15) & ((key % 97) / 97 > .10 + np.clip((path - 8) / 14, 0, 1) * .6) & floor
st = np.where((u < 1.2) | (w < 1.2), 0, np.where(key % 6 == 0, 1, 2) + (w < 2.3))
img[stone] = SLAB[np.clip(st, 0, 4)][stone]
d = np.hypot(X, (Y - 6) * 1.25)                                                                       # estrado del Portal
a = np.arctan2((Y - 6) * 1.25, X)
i = np.floor(d / 14).astype(int)
n = np.maximum(5, np.round(6.283 * (i + .5) * 14 / 22)).astype(int)
f = (a / 6.2832 + .5) * n + (i % 2) * .5
key = (i * 7919 + (np.floor(f).astype(int) % n) * 104729) % 9973
u, w = (f - np.floor(f)) * 6.283 * np.maximum(d, 1) / n, d - i * 14
dais = d < 70 + 2 * N14
st = np.where((u < 1.2) | (w < 1.2), 0, np.where(key % 5 == 0, 1, 2) + (key % 7 == 0))
img[dais] = SLAB[np.clip(st, 0, 4)][dais]
for r0, q in ((46, 1), (49, 0), (64, 1)):
    m = (np.abs(d - r0) < .9) & (N6 > -.7)
    img[m] = AETHER[2 + q]
runes = (np.abs(((a * 12 / 6.2832) % 1) - .5) * 6.283 * d / 12 < 1.2) & (d > 50) & (d < 62)
img[runes] = AETHER[3]
for (cx, cy, r) in ((-214, 14, 62), (214, 14, 64), (0, 168, 60)):                                      # suelos de cada zona
    e = np.abs(np.hypot(X - cx, (Y - cy) * 1.3) - r + 2 * N14)
    img[floor & (e < 1.3) & ~stone] = WOOD[4]
    img[floor & (e >= 1.3) & (e < 2.6) & ~stone] = WOOD[0]

os.makedirs(os.path.join(ROOT, 'assets', 'world'), exist_ok=True)
Image.fromarray(img).save(os.path.join(ROOT, 'assets', 'world', 'hub_ground.png'), optimize=True)

# --- colisión: el borde, algo hacia dentro
pts = []
for q in range(96):
    b = q / 96 * 6.28318
    r = .955 * (1 + .030 * math.sin(b * 7 + 1) + .022 * math.sin(b * 13 + 2) + .015 * math.sin(b * 23))
    pts.append((RX * r * math.cos(b), RY * r * math.sin(b)))
segs = [c for p, q in zip(pts, pts[1:] + pts[:1]) for c in (*p, *q)]
with open(os.path.join(ROOT, 'world', 'maps', 'hub_walls.tres'), 'w') as f:
    f.write('[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\nsegments = PackedVector2Array(%s)\n' % ', '.join('%.1f' % c for c in segs))

PROPS = (('portal', 0, -14), ('furnace', -246, -34), ('anvil', -196, -6), ('crate', -292, 6), ('crate', -276, 18), ('barrel', -160, -44), ('lantern', -150, 48),
         ('board', 0, -186), ('lantern', -50, -170), ('lantern', 46, -170, True), ('crystal_aether', -84, -176), ('bush_violet', 74, -204),
         ('table', -52, 172), ('table', 54, 178), ('barrel', -98, 200), ('barrel', -80, 210), ('barrel', 100, 196), ('campfire', 0, 196), ('log', -20, 226), ('lantern', 34, 128),
         ('stall', 164, -132), ('stall', -172, -132), ('crystal', -214, -122), ('lantern', -136, -96), ('crate', 218, -124), ('barrel', 112, -150), ('lantern', 132, -92),
         ('lantern', 150, 48, True), ('crate', 296, -34), ('rock_b', 292, 52), ('root_arch', -118, -206), ('root_arch', 190, 158, True),
         ('mushroom_big', -190, 130), ('mushroom_small', -216, 112), ('mushroom_small', -160, 150), ('fern', -120, 92), ('fern', 250, 120), ('bush_flower', -250, 84), ('bush', 262, 96),
         ('bush_flower', 116, -206), ('bush', -262, -96), ('fern', -224, -118), ('tree_coral', -286, -70), ('tree_a', 300, 70), ('crystal', 268, -92), ('mushroom_small', 92, 96))
NPCS = (('brasa', 'Brasa, forjadora', 'cinderforged', 'forge', -222, 8), ('hifa', 'Mira, tabernera', 'mycelid', 'tavern', 0, 168), ('ocaso', 'Ocaso, contratista', 'noctalid', 'contracts', 26, -164),
        ('nacar', 'Nácar, mercader', 'galid', 'shop', 164, -112), ('velia', 'Velia, del Bazar', 'noctalid', 'bazaar', -172, -112))
with open(os.path.join(ROOT, 'world', 'maps', 'hub_props.tscn'), 'w') as f:
    f.write('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="res://world/props/world_prop.tscn" id="1"]\n[ext_resource type="PackedScene" path="res://entities/npc/npc.tscn" id="2"]\n'
            '[ext_resource type="Script" path="res://world/interactable.gd" id="3"]\n\n[node name="Props" type="Node2D"]\ny_sort_enabled = true\n')
    for i, (kind, x, y, *flip) in enumerate(PROPS):
        f.write('\n[node name="%s_%d" parent="." instance=ExtResource("1")]\nposition = Vector2(%d, %d)\nkind = &"%s"\n%s' % (kind, i, x, y, kind, 'flip = true\n' if flip else ''))
    for name, label, race, service, x, y in NPCS:
        f.write('\n[node name="%s" parent="." instance=ExtResource("2")]\nposition = Vector2(%d, %d)\ndisplay_name = "%s"\nrace_id = &"%s"\nservice = &"%s"\n' % (name, x, y, label, race, service))
    f.write('\n[node name="PortalUse" type="Node2D" parent="."]\nposition = Vector2(0, 14)\nscript = ExtResource("3")\nservice = &"portal"\nprompt = "Cruzar el Velo"\nreach = 46.0\n')
print('hub', W, H)
