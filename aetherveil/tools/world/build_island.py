"""Pinta la Isla del Nexo: una granja que flota en el vacío, repartida en zonas valladas, con césped de matas, caminos de tablones y
un acantilado de roca con raíces y lianas.

  python3 tools/world/build_island.py      suelo, colisión y objetos fijos (reescribe island_props.tscn)

Los edificios y lo plantado los pone HomeGround según lo que haya construido el dueño; aquí van el terreno, las vallas y el adorno.
El pincel y la regla de apoyo están en terrain.py; las piezas, en garden.py, houses.py y yard.py. Requiere: pip install pillow numpy
"""
import math
import os
import re

import numpy as np
from PIL import Image

from garden import ROOT
from terrain import DIRT, GR, STONE, WD, Ground, hx, scene, walls

W, H, OX, OY = 1560, 960, 780, 420
SOIL = hx('#2b1c20 #412a26 #5a3a2c #74503a')
WATER = hx('#1d4a72 #276a90 #3590aa #5cbcc4 #b8f2ea')
G = Ground(W, H, OX, OY)
G.shape(706, 352, 96)
X, Y, N5, N14, k, land, ang, img, rnd = G.X, G.Y, G.N5, G.N14, G.k, G.land, G.ang, G.img, G.rnd
shade, blob, slab, plank = G.shade, G.blob, G.slab, G.plank

# --- zonas, en coordenadas del juego: las mismas que HomeState y HomeGround
FARM = (140, -262, 518, 20)
PEN = (-612, -100, -292, 104)
SHOP = (-292, 128, -34, 318)
POND = (396, 212)
PATHS = (((-10, -84), (10, -20), (24, 60)), ((24, 60), (70, 130), (30, 200)), ((30, 200), (0, 260), (12, 330)), ((30, 200), (110, 222), (196, 206)), ((30, 200), (-20, 222), (-110, 232)),
         ((24, 30), (90, -20), (140, -112)), ((-110, -112), (-230, -130), (-360, -140)), ((-360, -140), (-380, -110), (-378, -60)), ((-60, -84), (-90, -110), (-120, -112)), ((-360, -140), (-430, -160), (-470, -170)), ((518, -112), (560, -60), (606, -20)))


yard = np.minimum.reduce([blob(-20, -66, 108, 34), blob(-440, 6, 118, 64), blob(-160, 234, 112, 62), blob(600, -36, 56, 40), blob(-470, -176, 54, 22)])
G.dirt(np.minimum.reduce([G.route(PATHS, 19), yard, blob(330, -121, 196, 146)]))
for spot in ((-230, -124, 130, 26, 420), (-380, -128, 40, 40, 80), (120, 214, 76, 18, 120), (600, -30, 46, 30, 60), (-16, -50, 70, 22, 50), (-440, 20, 100, 50, 26, 3, 6)):
    G.scatter(*spot)
# taller: suelo de losas a escuadra, no piedras sueltas
G.cobbles(blob(-164, 236, 92, 44) + 1.5 * N14, (19, 13))
CENTER = (-176, 22)
ring = G.rings(*CENTER, 54)
G.trail((20, 44), (70, 130), (32, 198))
G.trail((28, 204), (0, 262), (12, 326))

# --- huerta: seis bancales labrados, con calles de tablones
BEDS = [(x, y) for y in (-184, -56) for x in (208, 330, 452)]
for cx, cy in BEDS:
    d = np.maximum(np.abs(X - cx) - 51, np.abs(Y - cy) - 47) + .9 * N5
    shade(d < 2, DIRT, 1)
    shade(d < 0, SOIL, 1 + ((Y - cy + 47).astype(int) % 24 < 15) + ((Y - cy + 47).astype(int) % 24 < 5) * (N5 > -.3) - ((X * 3 + Y * 7).astype(int) % 23 == 0))
for cx in (269, 391):
    for y in range(-226, -10, 10):
        if abs(y + 120) > 12:
            plank(cx, y, rnd.uniform(-.1, .1), 15, 6)
for x in range(162, 500, 10):
    if all(abs(x - c) > 9 for c in (269, 391)):
        plank(x, -120, math.pi / 2 + rnd.uniform(-.1, .1), 15, 6)
for cx in (269, 391):
    for q in ((-5, -124), (5, -119), (-2, -114)):
        slab(cx + q[0], q[1], 5)

# --- estanque: orilla de tierra con escalón, agua honda en el centro
PX, PY = POND
water = blob(PX, PY, 178, 92) + 6 * N14 + 3 * N5 + 5 * np.sin(ang * 23)
shade(land & (water < 15 + 2 * N5), DIRT, 3 + (N14 > .3))
shade(land & (water < 4), DIRT, 1 + (water > 1.5) + 2 * (np.sin(X / 4.) > .6) * (Y < PY))
pond = land & (water < 0)
shade(pond, WATER, 3 - (-water + 3 * N5 + 5 * N14) / 15)
img[pond & (water > -2)] = WATER[0]
img[pond & (water > -4.5) & (water < -2.6) & (N14 > -.3)] = WATER[4]
img[pond & (np.sin((Y + 2 * N14) * .9) > .95) & (N14 > .2)] = WATER[4]

G.water = water

# --- muelle de pesca y embarcadero
PIER = (194, 184, 300, 220)
wood = G.deck(*PIER, 'x')
img[(X >= PIER[0]) & (X < PIER[2]) & (Y >= PIER[3]) & (Y < PIER[3] + 5)] = WD[1]
img[(X >= PIER[0]) & (X < PIER[2]) & ((np.abs(Y - PIER[1]) < 1) | (np.abs(Y - PIER[3] - 5) < 1))] = WD[0]
img[(np.abs(X - PIER[2]) < 1.5) & (Y >= PIER[1]) & (Y < PIER[3] + 5)] = WD[0]
posts = np.zeros((H, W), bool)
for px in (222, 262, 297):
    for py, tall in ((PIER[1] - 5, 9), (PIER[3] + 2, 15)):
        posts |= (np.abs(X - px) < 5) & (Y >= py - 3) & (Y < py + tall + 2)
        img[(np.abs(X - px) < 4) & (Y >= py - 2) & (Y < py + tall)] = WD[2]
        img[(X > px - 4) & (X < px - 1) & (Y >= py - 2) & (Y < py + tall)] = WD[3]
        img[np.hypot(X - px, (Y - py) * 1.5) < 4.6] = WD[0]
        img[np.hypot(X - px, (Y - py) * 1.5) < 3.6] = WD[5]
G.jetty(-9, 33, 324, 424)

# --- girasoles: su parcela
plot = blob(104, 290, 62, 32) + 2 * N5
shade(plot < 0, SOIL, 1 + ((Y.astype(int)) % 12 < 7))

G.meadow(G.earth | (ring < 57) | (water < 15) | (plot < 1) | (Y > 318) & (np.abs(X - 12) < 24))
G.fringe((12, 26))
for x in range(-640, 650, 46):
    if abs(x - 12) > 40:
        G.vine(x + rnd.randint(-14, 14), rnd.randint(26, 84), rnd.random() * 6)
for x, long, lean, wide in ((-588, 130, -.5, 6), (-560, 96, .3, 4), (-420, 120, -.3, 5), (-250, 116, .4, 5), (-96, 128, -.3, 6), (150, 122, .3, 6), (300, 104, -.4, 4), (466, 126, .4, 6), (600, 112, .5, 5)):
    G.root(x, long, lean, wide)


# Máscara del agua: dónde se mueve la luz (water.gdshader).
BOX = (PX - 200, PY - 112, PX + 200, PY + 112)
mask = np.zeros((H, W, 4), np.uint8)
mask[pond & (water < -4) & ~wood & ~posts & ~((X < PIER[2] + 2) & (Y > PIER[1] - 2) & (Y < PIER[3] + 7))] = 255
Image.fromarray(mask).crop((BOX[0] + OX, BOX[1] + OY, BOX[2] + OX, BOX[3] + OY)).save(os.path.join(ROOT, 'assets', 'world', 'island_water.png'), optimize=True)


# --- por dónde se anda: el borde, algo metido, y el agua
shore = []
for q in range(40):
    b = q / 40 * math.tau
    r = next((r for r in np.arange(1.25, .3, -.01) if water[int(PY + 92 * r * math.sin(b) + OY), int(PX + 178 * r * math.cos(b) + OX)] < 3), .3)
    x, y = PX + 178 * r * math.cos(b), PY + 92 * r * math.sin(b)
    shore.append((PIER[2] - 3, y) if PIER[1] + 2 < y < PIER[3] + 2 and x < PX else (x, y))
for i, (x, y) in enumerate(shore):                                                          # los costados del muelle
    if x == PIER[2] - 3:
        shore[i] = (x, PIER[1] + 3 if y < (PIER[1] + PIER[3]) / 2 else PIER[3])
lip = [(PIER[0] + 14, PIER[1] + 3), (PIER[0] + 14, PIER[3])]
low = next(i for i, p in enumerate(shore) if p[0] == PIER[2] - 3)
high = len(shore) - 1 - next(i for i, p in enumerate(shore[::-1]) if p[0] == PIER[2] - 3)
water_line = shore[:low] + [lip[1], (PIER[2] - 3, PIER[3]), (PIER[2] - 3, PIER[1] + 3), lip[0]] + shore[high + 1:]
walls('island_walls', G.edge((12, 19, 408.0)), water_line)

# Vallas: x, y, largo en postes y si se aleja. FenceRun las repite y pone el choque.
FENCES = [(-292, -270, 40, 0), (-292, -256, 5, 1), (668, -250, 11, 1),                      # norte y este
          (140, 30, 22, 0), (-612, -104, 8, 0), (-356, -104, 2, 0), (-612, -90, 8, 1), (-300, -90, 8, 1), (-612, 110, 13, 0),
          (-292, 128, 10, 0), (-292, 142, 7, 1), (-292, 318, 10, 0)]
PROPS = [('boat', 88, 420), ('lantern', -20, 316), ('lantern', 44, 316, True), ('mailbox', 62, -66), ('chop_block', -128, -40),
         # norte
         ('tree_round', -214, -176), ('tree_round', 96, -196), ('tree_apple', -250, -214), ('bush_round', 62, -236), ('flowers_pink', -150, -222), ('flowers_white', 118, -150), ('flowers_gold', 58, -126), ('bush_berry', -196, -226),
         # frutal y colmenas
         ('tree_plum', -590, -176), ('tree_plum', -522, -232), ('tree_apple', -436, -214), ('tree_apple', -356, -232), ('beehive', -500, -142), ('beehive', -462, -150), ('beehive', -424, -142), ('beehive', -520, -112), ('lantern', -396, -112),
         ('flowers_gold', -566, -128), ('flowers_pink', -586, -142), ('flowers_blue', -548, -142), ('flowers_gold', -612, -118), ('mushroom_small', -400, -170), ('crystal_aether', -310, -196), ('flowers_white', -330, -160),
         # corral
         ('hay', -588, 46), ('hay', -588, 88), ('hay_stack', -336, 88), ('hay_stack', -372, 94), ('flowers_gold', -540, 62), ('rock_b', -330, 20),
         # frutal del sur
         ('tree_apple', -572, 200), ('tree_apple', -446, 196), ('tree_plum', -508, 250), ('tree_apple', -380, 262), ('crystal_aether', -336, 300), ('flowers_pink', -622, 160), ('flowers_blue', -400, 170), ('flowers_white', -540, 280), ('flowers_pink', -350, 190), ('rock_a', -346, 222), ('bush_berry', -450, 292), ('flowers_gold', -612, 232),
         ('bush_round', -640, 40), ('bush_berry', -644, -40), ('flowers_blue', -636, 104),
         # jardín central
         ('flowers_white', -236, -52), ('flowers_red', -216, -40), ('flowers_gold', -252, -34), ('flowers_pink', -112, 62), ('flowers_blue', -240, 66), ('flowers_white', -96, 76), ('bush_berry', -64, 104), ('bush_round', -104, 108), ('bush_round', -256, 104), ('lantern', -42, 20), ('flowers_red', 84, 36), ('flowers_white', 104, 50),
         ('flowers_gold', 118, 18), ('bush_round', 108, 96), ('flowers_pink', 150, 100), ('lantern', 74, 128, True), ('fern', 96, -66), ('fern', -272, 20), ('flowers_blue', 96, -30),
         # taller
         ('barrel', -268, 244), ('barrel', -240, 250), ('crate', -62, 296), ('crate', -94, 298), ('coffer', -134, 298), ('coffer', -186, 298), ('hay', -246, 298),
         # huerta: aperos
         ('tool_rack', 560, -234), ('seed_boxes', 558, -196), ('barrel', 646, -206), ('urn', 640, -132), ('urn', 566, -132), ('hay', 556, 8), ('pumpkins', 620, 14), ('bush_round', 690, -60), ('bush_berry', 688, 20), ('flowers_gold', 690, -130), ('flowers_pink', 684, 70), ('tree_round', 690, -190),
         # girasoles
         ('sunflower_row', 76, 276), ('sunflower_row', 132, 276), ('sunflower_row', 76, 294), ('sunflower_row', 132, 294), ('sunflower_row', 76, 312), ('sunflower_row', 132, 312),
         # estanque
         ('reeds', 232, 148), ('reeds', 250, 140, True), ('reeds', 520, 122), ('reeds', 540, 130, True), ('reeds', 566, 258), ('reeds', 228, 274), ('lilies', 500, 176), ('lilies', 532, 200, True), ('lilies', 470, 262), ('lilies', 340, 160), ('rowboat', 372, 262), ('lantern', 188, 176), ('rock_a', 594, 280), ('rock_b', 612, 262), ('rock_b', 440, 112),
         ('bush_round', 640, 130), ('crystal_aether', 660, 210), ('flowers_white', 618, 96), ('flowers_gold', 604, 110), ('flowers_pink', 640, 250), ('flowers_blue', 210, 318), ('flowers_white', 400, 322), ('bush_berry', 560, 312), ('flowers_gold', 300, 318), ('bush_round', -10, 262),
         # matas de flores por donde solo habría césped
         *[('flowers_' + tint, x, y) for tint, x, y in (('pink', -480, -290), ('white', -300, -296), ('gold', -560, -270), ('blue', -380, -288), ('red', -610, -226), ('white', 30, -286), ('pink', 420, -288), ('gold', -120, -290), ('blue', 250, -290), ('gold', 180, 76), ('red', 240, 66), ('white', 330, 62), ('pink', 420, 70), ('blue', 500, 62), ('gold', 580, 72),
                                                   ('white', -60, -14), ('gold', -106, -8), ('pink', 60, 4), ('white', -450, 142), ('red', -560, 146), ('gold', -500, 160), ('blue', -620, 290), ('pink', -470, 320), ('white', -330, 250), ('red', -210, 340), ('gold', -110, 338), ('pink', -250, -130), ('blue', 110, -226), ('red', 660, 292), ('white', 500, 328))],
         ('bush_round', -560, -292), ('bush_berry', -420, -300), ('bush_round', -210, -298), ('bush_berry', 160, -300), ('bush_round', 360, -300), ('bush_berry', 540, -298), ('bush_round', 300, 82), ('bush_berry', 460, 88), ('rock_b', 200, 110), ('tree_round', -640, 320), ('bush_round', -260, 348), ('bush_berry', 230, 96), ('mushroom_small', -230, -120), ('mushroom_small', 86, 82), ('rock_b', -30, 120)]

# --- edificios a su tamaño mayor, para que nada les estorbe cuando crezcan
SOLID = [(-20, -76, 'cabin_3'), (-500, -18, 'barn_2'), (606, -128, 'mill'), (600, -30, 'well'), (-176, 26, 'relic_dais'), (-452, 6, 'trough'),
         (-262, 200, 'furnace'), (-192, 190, 'oven'), (-112, 190, 'alembic'), (-172, 244, 'anvil'), (-92, 250, 'workbench')]
taken = [(x - 6, x + 6, y - 6, y + n * 24 + 4) if away else (x - 6, x + n * 24 + 6, y - 5, y + 3) for x, y, n, away in FENCES]
taken += [(x - 53, x + 53, y - 49, y + 49) for x, y in BEDS] + [(-12, 36, 300, 430)]
spots_gd = open(os.path.join(ROOT, 'progression', 'decor.gd')).read().split('SPOTS', 1)[1].split(']\n', 1)[0]
CORNERS = [(int(a), int(b)) for a, b in re.findall(r'Vector2\((-?\d+), (-?\d+)\)', spots_gd)]
WET = ('reeds', 'lilies', 'rowboat', 'boat')
PROPS = G.settle(PROPS, SOLID, taken, (), WET, ('lantern', 'mailbox', 'hay', 'sunflower_row', 'coffer', 'barrel', 'crate') + WET, CORNERS)
G.save('island_ground')

scene('island', PROPS, FENCES, ['type="Script" path="res://world/home_ground.gd"', 'type="Script" path="res://world/interactable.gd"', 'type="Script" path="res://world/fishing_spot.gd"'],
      '''
[node name="Home" type="Node2D" parent="."]
y_sort_enabled = true
script = ExtResource("3")

[node name="Dock" type="Node2D" parent="."]
position = Vector2(12, 392)
script = ExtResource("4")
service = &"travel"
prompt = "Zarpar"
reach = 34.0

[node name="FishingPier" type="Node2D" parent="."]
position = Vector2(282, 202)
script = ExtResource("5")
place = &"island"
water = Vector2(52, 4)
reach = 32.0
''')
hub = open(os.path.join(ROOT, 'world', 'maps', 'hub.tscn')).read()
box = 'Rect2(%d, %d, %d, %d)' % (-OX, -OY, W, H)
hub = re.sub(r' uid="uid://[a-z0-9]+"', '', hub)
hub = hub.replace('hub_ground', 'island_ground').replace('hub_walls', 'island_walls').replace('FloatingRoot', 'NexusIsland').replace('map_id = &"hub"', 'map_id = &"island"')
hub = re.sub(r'Rect2\(-?\d+, -?\d+, \d+, \d+\)', box, hub)
hub = re.sub(r'position = Vector2\(-?\d+, -?\d+\)(\ntexture = ExtResource\("2"\))', 'position = Vector2(%d, %d)\\1' % (-OX, -OY), hub)
hub = re.sub(r'landmarks = .*?\}\)', 'landmarks = Dictionary[StringName, Vector2]({\n&"camp": Vector2(24, 250)\n})', hub, flags=re.S)
hub = hub.replace('music = &"hub"', 'music = &"island"\nsteps = &"step_grass"')
hub = hub.replace('Vector3(400, 320, 1)', 'Vector3(680, 340, 1)').replace('color = Color(0.62, 0.55, 1, 0.85)', 'color = Color(0.75, 1, 0.8, 0.8)')
hub = hub.replace('[sub_resource type="Curve" id="curve"]', '[ext_resource type="Texture2D" path="res://assets/world/island_water.png" id="w1"]\n[ext_resource type="Shader" path="res://world/shaders/water.gdshader" id="w2"]\n[ext_resource type="Texture2D" path="res://assets/weather/sky.png" id="w3"]\n\n'
                  '[sub_resource type="ShaderMaterial" id="water"]\nshader = ExtResource("w2")\nshader_parameter/sky = ExtResource("w3")\n\n[sub_resource type="Curve" id="curve"]', 1)
hub = hub.replace('[node name="Walls"', '[node name="Water" type="Sprite2D" parent="."]\nmaterial = SubResource("water")\nposition = Vector2(%d, %d)\ntexture = ExtResource("w1")\ncentered = false\n\n[node name="Walls"' % BOX[:2], 1)
open(os.path.join(ROOT, 'world', 'maps', 'island.tscn'), 'w').write(hub)
print('isla', W, H)
