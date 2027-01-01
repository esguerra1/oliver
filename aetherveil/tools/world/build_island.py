"""Pinta la Isla del Nexo: un prado que flota en el vacío, con sitio para la cabaña, la huerta, el taller y el corral.

  python3 tools/world/build_island.py      suelo, colisión y objetos fijos (reescribe island_props.tscn)

Los edificios los pone HomeGround según lo que haya construido el dueño; aquí solo van el terreno y el adorno.
Requiere: pip install pillow numpy
"""
import math
import os
import random

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
W, H, OX, OY = 960, 760, 480, 360
RX, RY, DROP = 385, 285, 62
hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in s.split()], np.uint8)
VOID = hx('#0b0a1a #100f26 #171634 #211f47 #2e2b5e')
ROCK = hx('#1a1426 #2b2138 #40304a #5a4458 #7a6068')
GRASS = hx('#1f4a4a #2b6152 #3c7a56 #569458 #7fb566')
DIRT = hx('#4a3440 #66484a #846052 #a37c60 #c49c74')
WATER = hx('#1c4a72 #26688c #3a8ea6 #62bcc0 #bdf4ea')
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


N6, N14, N34, N80 = noise(6, 21), noise(14, 22), noise(34, 23), noise(80, 24)
wave = lambda a: 1 + .045 * np.sin(a * 3 + .6) + .03 * np.sin(a * 5 + 2) + .018 * np.sin(a * 11)
ang = np.arctan2(Y / RY, X / RX)
k = np.hypot(X / RX, Y / RY) / wave(ang)
rnd = random.Random(8)

# --- vacío con nubes y estrellas
img = VOID[np.digitize(N80 * .9 + N34 * .45 + (Y / H) * .7, (-.5, .05, .55, 1.0))]
for _ in range(300):
    x, y = rnd.randrange(2, W - 2), rnd.randrange(2, H - 2)
    img[y, x] = AETHER[rnd.choice((1, 2, 2, 3))]

# --- acantilado bajo el prado
land = k < 1
column = np.where(land.any(0), H - 1 - np.argmax(land[::-1], 0), -1)
fall = np.arange(H)[:, None] - column[None, :]
xs = np.arange(W)
hang = DROP + 18 * np.sin(xs / 23.) + 14 * np.sin(xs / 8.1 + 1) + 34 * np.maximum(0, np.sin(xs / 41. + .7)) ** 3
side = (column[None, :] >= 0) & (fall > 0) & (fall < hang[None, :] * (1 - (X / RX) ** 4)) & (np.abs(X) < RX * .97)
strata = np.sin((fall + 5 * N14 + X * .05) / 4.5)
tone = np.clip(2 + (strata > .6).astype(int) - (strata < -.5) - (fall > DROP * .6) - (X > 140) + (fall < 4) * 2, 0, 4)
img[side] = ROCK[tone][side]
drip = side & (fall < 8 + 6 * N14 + 4 * np.sin(X / 6))
img[drip] = GRASS[np.clip(3 - (fall / 4).astype(int), 0, 4)][drip]

# --- hierba en manchas, con briznas
g = 2 + (N34 + .5 * N14 > .55).astype(int) - (N34 + .4 * N14 < -.6)
img[land] = GRASS[g][land]
for _ in range(5200):
    x, y = rnd.randrange(4, W - 4), rnd.randrange(6, H - 4)
    if k[y, x] < .97:
        q = int(g[y, x])
        for dx, dy, t in ((0, 0, q + 1), (0, -1, q + 1), (1, 0, q - 1)) if rnd.random() < .7 else ((0, 0, q - 1), (1, 0, q - 1)):
            img[y + dy, x + dx] = GRASS[max(0, min(4, t))]
for _ in range(420):                                                                   # flores
    x, y = rnd.randrange(4, W - 4), rnd.randrange(6, H - 4)
    if k[y, x] < .95:
        img[y, x] = hx(rnd.choice(('#f2b8d8', '#ffe08a', '#c9a8ff', '#bdf4ea')))[0]
rim = land & (~np.roll(land, 2, 0) | ~np.roll(land, 2, 1))
img[rim] = GRASS[4]


# --- senderos de tierra y explanada de cada parcela: el mismo sitio que HomeState.PLOTS
def segment(ax, ay, bx, by):
    u = np.clip(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)
    return np.hypot(X - ax - u * (bx - ax), Y - ay - u * (by - ay))


PATHS = ((0, 20, -190, -70), (0, 20, 190, -40), (0, 20, -190, 120), (0, 20, 190, 130), (0, 20, 0, 262))
path = np.minimum.reduce([segment(*q) for q in PATHS]) + 3.5 * N14 + 1.5 * N6
plots = np.minimum.reduce([np.hypot(X - cx, (Y - cy) * 1.5) - r for cx, cy, r in ((0, 20, 52), (-190, -78, 74), (-190, 118, 56), (190, -62, 30))]) + 4 * N14
earth = land & ((path < 13) | (plots < 0))
edge = np.minimum(13 - path, 99) if False else np.maximum(13 - path, -plots)
dt = 2 + (N14 + .5 * N6 > .5).astype(int) - (N14 + .5 * N6 < -.55)
dt = np.where(edge < 2, 1, dt)
img[earth] = DIRT[dt][earth]
for _ in range(500):
    x, y = rnd.randrange(4, W - 4), rnd.randrange(6, H - 4)
    if earth[y, x] and edge[y, x] > 4:
        img[y, x:x + 3] = DIRT[4]
        img[y + 1, x:x + 3] = DIRT[0]

# --- estanque al este
d = np.hypot(X - 308, (Y - 48) * 1.35) + 5 * N14
pond = d < 57
img[land & (d < 63)] = DIRT[3]
img[land & (d < 59)] = DIRT[1]
img[pond] = WATER[np.clip(3 - ((57 - d + 2.5 * N6) / 8).astype(int), 0, 3)][pond]
shine = pond & (np.sin((Y + 2 * N14) * 1.1) > .93) & (N14 > .1)
img[shine] = WATER[4]

# --- muelle de tablas al sur
dock = (np.abs(X) < 17) & (Y > 236) & (Y < 306)
pl = hx('#3e2830 #6a4440 #8f6450 #b88a68')
img[dock] = pl[np.where((Y.astype(int) % 7) == 0, 0, np.where((Y.astype(int) // 7) % 3 == 0, 3, 2))][dock]
img[(np.abs(np.abs(X) - 17) < 1.2) & (Y > 236) & (Y < 308)] = pl[0]
img[(np.abs(X) < 17) & (Y >= 306) & (Y < 312)] = pl[1]

# --- muelle de pesca: entra en el estanque desde el oeste
pier = (np.abs(Y - 46) < 9) & (X > 236) & (X < 306)
img[pier] = pl[np.where((X.astype(int) % 7) == 0, 0, np.where((X.astype(int) // 7) % 3 == 0, 3, 2))][pier]
img[(np.abs(np.abs(Y - 46) - 9) < 1.2) & (X > 236) & (X < 308)] = pl[0]
img[(np.abs(Y - 46) < 9) & (X >= 306) & (X < 309)] = pl[1]
img[(Y >= 55) & (Y < 59) & (X > 262) & (X < 308)] = pl[0]

# Postes: asoman del agua, con su anillo de espuma.
for px in (274, 290, 304):
    for py, tall in ((37, 7), (56, 9)):
        foam = (np.hypot((X - px) * .8, Y - py - tall + 2) < 5) & (np.hypot((X - px) * .8, Y - py - tall + 2) > 3.4) & pond & ~pier
        img[foam] = WATER[4]
        post = (np.abs(X - px) < 3) & (Y >= py - 3) & (Y < py + tall)
        img[post] = pl[0]
        img[(np.abs(X - px) < 2) & (Y >= py - 2) & (Y < py + 1)] = pl[3]
        img[(np.abs(X - px) < 2) & (Y >= py + 1) & (Y < py + tall - 1)] = pl[1]

Image.fromarray(img).save(os.path.join(ROOT, 'assets', 'world', 'island_ground.png'), optimize=True)
# Máscara del agua: dónde se mueve la luz (water.gdshader).
POND = (244, 0, 372, 96)
wet = pond & ~(np.abs(img.astype(int) - pl[:, None, None, :].astype(int)).sum(-1) < 3).any(0) & ~((np.abs(Y - 46) < 14) & (X > 236) & (X < 310))
mask = np.zeros((H, W, 4), np.uint8)
mask[wet] = 255
Image.fromarray(mask).crop((POND[0] + OX, POND[1] + OY, POND[2] + OX, POND[3] + OY)).save(os.path.join(ROOT, 'assets', 'world', 'island_water.png'), optimize=True)

pts = []
for q in range(96):
    b = q / 96 * 6.28318
    r = .95 * float(wave(np.array(b)))
    x, y = RX * r * math.cos(b), RY * r * math.sin(b)
    pts.append((x, 290.0 if abs(x) < 16 and y > 0 else y))
segs = [c for p, q in zip(pts, pts[1:] + pts[:1]) for c in (*p, *q)]
with open(os.path.join(ROOT, 'world', 'maps', 'island_walls.tres'), 'w') as f:
    f.write('[gd_resource type="ConcavePolygonShape2D" format=3]\n\n[resource]\nsegments = PackedVector2Array(%s)\n' % ', '.join('%.1f' % c for c in segs))

PROPS = [('boat', 74, 318), ('lantern', -24, 238), ('lantern', 24, 238, True), ('crystal_aether', 0, 2), ('table', -30, 44), ('log', 34, 46),
         ('tree_a', -318, -60), ('tree_b', -290, -150), ('tree_coral', 300, -130), ('tree_a', 330, -40, True), ('tree_b', -320, 60, True), ('tree_a', -70, -215), ('tree_coral', 60, -222),
         ('bush', -250, 190), ('bush_flower', 270, 190), ('bush_violet', -110, 210), ('bush_flower', 110, 205), ('bush', 120, -200), ('bush_flower', -130, -205),
         ('rock_a', -340, 0), ('rock_b', 340, 110), ('reeds', 262, 88), ('reeds', 356, 82, True), ('reeds', 326, 8), ('crate', 232, 32), ('lantern', 238, 66), ('fern', -60, -150), ('fern', 50, -140), ('fern', 90, 120), ('fern', -80, 130),
         ('mushroom_small', -270, 140), ('mushroom_big', 0, -230), ('lantern', -110, -20), ('lantern', 110, -10, True), ('lantern', -110, 86), ('lantern', 110, 92, True)]
with open(os.path.join(ROOT, 'world', 'maps', 'island_props.tscn'), 'w') as f:
    f.write('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="res://world/props/world_prop.tscn" id="1"]\n[ext_resource type="Script" path="res://world/home_ground.gd" id="2"]\n'
            '[ext_resource type="Script" path="res://world/interactable.gd" id="3"]\n[ext_resource type="Script" path="res://world/fishing_spot.gd" id="4"]\n\n[node name="Props" type="Node2D"]\ny_sort_enabled = true\n')
    for i, (kind, x, y, *flip) in enumerate(PROPS):
        f.write('\n[node name="%s_%d" parent="." instance=ExtResource("1")]\nposition = Vector2(%d, %d)\nkind = &"%s"\n%s' % (kind, i, x, y, kind, 'flip = true\n' if flip else ''))
    f.write('\n[node name="Home" type="Node2D" parent="."]\ny_sort_enabled = true\nscript = ExtResource("2")\n')
    f.write('\n[node name="Dock" type="Node2D" parent="."]\nposition = Vector2(0, 278)\nscript = ExtResource("3")\nservice = &"travel"\nprompt = "Zarpar"\nreach = 34.0\n')
    f.write('\n[node name="FishingPier" type="Node2D" parent="."]\nposition = Vector2(296, 46)\nscript = ExtResource("4")\nplace = &"island"\nwater = Vector2(36, 2)\nreach = 30.0\n')
hub = open(os.path.join(ROOT, 'world', 'maps', 'hub.tscn')).read()
import re
box = 'Rect2(%d, %d, %d, %d)' % (-OX, -OY, W, H)
hub = re.sub(r' uid="uid://[a-z0-9]+"', '', hub)
hub = hub.replace('hub_ground', 'island_ground').replace('hub_walls', 'island_walls').replace('FloatingRoot', 'NexusIsland').replace('map_id = &"hub"', 'map_id = &"island"')
hub = re.sub(r'Rect2\(-?\d+, -?\d+, \d+, \d+\)', box, hub)
hub = re.sub(r'position = Vector2\(-?\d+, -?\d+\)(\ntexture = ExtResource\("2"\))', 'position = Vector2(%d, %d)\\1' % (-OX, -OY), hub)
hub = re.sub(r'landmarks = .*?\}\)', 'landmarks = Dictionary[StringName, Vector2]({\n&"camp": Vector2(0, 170)\n})', hub, flags=re.S)
hub = hub.replace('music = &"hub"', 'music = &"island"\nsteps = &"step_grass"')
hub = hub.replace('color = Color(0.62, 0.55, 1, 0.85)', 'color = Color(0.75, 1, 0.8, 0.8)')
hub = hub.replace('[sub_resource type="Curve" id="curve"]', '[ext_resource type="Texture2D" path="res://assets/world/island_water.png" id="w1"]\n[ext_resource type="Shader" path="res://world/shaders/water.gdshader" id="w2"]\n[ext_resource type="Texture2D" path="res://assets/weather/sky.png" id="w3"]\n\n'
                  '[sub_resource type="ShaderMaterial" id="water"]\nshader = ExtResource("w2")\nshader_parameter/sky = ExtResource("w3")\n\n[sub_resource type="Curve" id="curve"]', 1)
hub = hub.replace('[node name="Walls"', '[node name="Water" type="Sprite2D" parent="."]\nmaterial = SubResource("water")\nposition = Vector2(%d, %d)\ntexture = ExtResource("w1")\ncentered = false\n\n[node name="Walls"' % POND[:2], 1)
open(os.path.join(ROOT, 'world', 'maps', 'island.tscn'), 'w').write(hub)
print('isla', W, H)
