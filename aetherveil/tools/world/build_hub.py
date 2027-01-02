"""La Raíz Flotante: la ciudad que flota en el vacío. Suelo, paso, objetos y vecinos.

  python3 tools/world/build_hub.py      (antes: town.py, dusk.py, yard.py y garden.py, que dibujan lo que aquí se coloca)

Trazado: la Ciudadela al norte, con el Portal por puerta, se ve al fondo de la avenida desde el Corazón; un barrio por oficio a cada lado
(herrería y mercado arriba, taberna y patio de armas abajo), el Archivo y el observatorio flanqueando la Ciudadela, y el embarcadero al sur
entre dos torres. Casi todo es simétrico, así nadie se pierde. terrain.py impide que algo flote, se pise o quede tapado.
"""
import os
import re

import numpy as np
from PIL import Image, ImageFilter

from garden import ROOT
from terrain import GILT, PAVE, Ground, hx, scene, walls

W, H, OX, OY = 1680, 1250, 840, 630
GRASS = hx('#1f2048 #2c3c6a #355872 #437a7c #66a28e #a8dcb0')                    # césped de anochecer
CUPS = [hx(q) for q in ('#b98cf4 #ffffff', '#9468dc #e0c2ff', '#f2a4d4 #fff0c0', '#8fd8ff #ffffff')]
ROCK = hx('#150f26 #2a2044 #403260 #5a487c #7a669a #a08cba')
BARK = hx('#150f26 #2e1f3c #4a3252 #6a4a6c #8c6a88 #b090a8')
LILAC = hx('#4c3a78 #7a58b4 #a47ee0 #d0b0ff')
ETHER = hx('#2a6c9c #48b4d8 #a4f4ff')
SAND = hx('#5a4664 #7e6478 #a48688 #c4a69a')
G = Ground(W, H, OX, OY, 5, GRASS, CUPS, ROCK, BARK)
G.shape(770, 466, 92)
X, Y, N5, N14, N34, land, img, rnd = G.X, G.Y, G.N5, G.N14, G.N34, G.land, G.img, G.rnd
box = lambda x0, y0, x1, y1: np.maximum(np.abs(X - (x0 + x1) / 2) - (x1 - x0) / 2, np.abs(Y - (y0 + y1) / 2) - (y1 - y0) / 2)

# --- calles: avenida norte-sur, tres calles de lado a lado y dos travesías
TAU = np.pi * 2
HEART = (0, 16)
STREETS = [box(-40, -178, 40, 0), box(-30, 40, 30, 470), box(-664, -176, 664, -134), box(-250, 84, 250, 120), box(-664, 72, -236, 118), box(236, 72, 664, 118),
           box(-664, 348, 664, 392), box(-254, -150, -212, 370), box(212, -150, 254, 370), box(-700, -150, -664, 370), box(664, -150, 700, 370), box(-196, -192, 196, -130)]
YARD = box(296, 148, 502, 330)
G.field = np.minimum.reduce(STREETS)
G.earth = land & (G.field < 0)
G.cobbles(G.field, (19, 12), .5, PAVE)
# la gran plaza y la glorieta del embarcadero
G.rings(0, 404, 62, 12, .6, PAVE, 15)
ring = G.rings(*HEART, 158, 13, .8, PAVE, 17)
ang = np.arctan2((Y - HEART[1]) * 1.4, X)


def inlay(where, ramp, tone):
    G.shade(land & where, ramp, tone)


# El círculo del éter: aros, nueve rayos hacia los sellos y la luna en el norte. La luz que late encima es arcane_ring.png.
rays = np.abs(((ang + np.pi / 2) * 9 / TAU + .5) % 1 - .5) * TAU * ring / 9
star = np.abs(((ang + np.pi / 2) * 9 / TAU) % 1 - .5)
mark = (np.abs(ring - 150) < 2) | (np.abs(ring - 112) < 1.5) | (np.abs(ring - 66) < 1.5) | (rays < 1.6) & (ring > 112) & (ring < 150) | (np.abs(ring - (74 + 62 * star)) < 2.1) & (ring > 72)
for r, c in ((158, 2), (143, 1)):
    inlay(np.abs(ring - r) < 1.6, GILT, c)
inlay((ring > 114) & (ring < 142) & (star < .2) & (N5 > -.8), LILAC, 1 + (N14 > .2))
inlay(np.abs(ring - 52) < 5, LILAC, 1)
near = np.array(Image.fromarray((mark * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0
inlay(near & ~mark & (ring < 160), PAVE, 0)
inlay(mark, ETHER, 1 + (N5 > 0))
glow = Image.fromarray((mark * 255).astype(np.uint8))
halo = np.maximum(np.array(glow.filter(ImageFilter.GaussianBlur(1))) * .9, np.array(glow.filter(ImageFilter.GaussianBlur(6))) * 2.2).clip(0, 255)
cut = np.s_[OY + 16 - 128:OY + 16 + 128, OX - 176:OX + 176]
light = np.zeros((256, 352, 4), np.uint8)
light[..., :3], light[..., 3] = (110, 214, 255), (halo[cut] * .62).astype(np.uint8)
Image.fromarray(light).save(os.path.join(ROOT, 'assets', 'world', 'arcane_ring.png'), optimize=True)
# cenefa en la avenida y umbrales de cada barrio
inlay((np.abs(np.abs(X) - 33) < 1.4) & (Y > -130) & (Y < -94), GILT, 1)
inlay((np.abs(np.abs(X) - 23) < 1.4) & (Y > 132) & (Y < 340), GILT, 1)
for x0 in (-233, 233):
    for y0 in (-155, 102, 370):
        d = np.abs(X - x0) + np.abs(Y - y0) * 1.3
        inlay(d < 20, LILAC, 1 + (d < 12)), inlay(np.abs(d - 20) < 1.5, GILT, 2), inlay(d < 5, GILT, 2)
# patio de armas: arena pisada con su ruedo
G.shade(land & (YARD < 0), SAND, 2 + (N14 + .5 * N5 > .45).astype(int) - (N14 - .5 * N5 < -.6) - (YARD > -4))
d = np.hypot(X - 399, (Y - 246) * 1.35)
G.shade(np.abs(d - 62) < 1.6, SAND, 3), G.shade(np.abs(d - 65) < 1.2, SAND, 0)
# estanques gemelos de la avenida
POOLS = [(-128, -84), (128, -84)]
for cx, cy in POOLS:
    G.basin(np.hypot(np.maximum(np.abs(X - cx) - 42, 0), np.maximum(np.abs(Y - cy) - 10, 0) * 1.2) - 18)
G.jetty(-20, 20, 434, 548)
paved = (G.field < 6) | (ring < 160) | (YARD < 2) | (G.water < 9) | (np.hypot(X, (Y - 404) * 1.4) < 66)
G.meadow(paved | (np.abs(X) < 30) & (Y > 400), 6500)
# pétalos caídos: alfombra espesa bajo los árboles y suelta por las calles
TREES = [('wisteria', 190, 262), ('wisteria_rose', 104, 272), ('willow', 190, -106), ('wisteria', 520, -24), ('wisteria', 226, 432), ('willow', 706, -30),
         # arboleda tras los edificios: no se pisa, cierra el fondo
         ('wisteria', 246, -250), ('wisteria_rose', 420, -268), ('wisteria', 566, -270), ('willow', 700, -230), ('willow', 300, -350), ('wisteria', 480, -345), ('wisteria_rose', 640, -330), ('wisteria', 210, -385), ('willow', 400, -400), ('wisteria', 560, -395)]
PETAL = {'wisteria': hx('#6f48bc #9468dc #c8a4ff'), 'wisteria_rose': hx('#ac50a8 #d676c0 #ffc4e8'), 'willow': hx('#2a7090 #3f9aa8 #8fe0d4')}


def petals(x, y, ramp, n, rx, ry):
    for _ in range(n):
        a, m = rnd.random() * 6.283, rnd.random() ** .7
        i, j = int(y + OY + ry * m * np.sin(a)), int(x + OX + rx * m * np.cos(a))
        if 2 < i < H - 2 and 2 < j < W - 2 and G.k[i, j] < .97:
            c = ramp[rnd.choice((0, 1, 1, 2))] if G.water[i, j] > 0 else ramp[2]
            img[i, j:j + 2] = c
            if rnd.random() < .5:
                img[i + 1, j] = ramp[0]


for kind, x, y in TREES:
    for way in (-1, 1):
        petals(x * way, y + 6, PETAL[kind], 420, 82, 46)
for _ in range(60):
    petals(rnd.uniform(-640, 640), rnd.uniform(-160, 380), PETAL[rnd.choice(('wisteria', 'wisteria', 'wisteria_rose'))], 26, 40, 16)
G.fringe((0, 32))
for x in range(-720, 730, 58):
    if abs(x) > 50:
        G.vine(x + rnd.uniform(-9, 9), rnd.randint(28, 74), rnd.random() * 6)
for x in range(-690, 700, 88):
    if abs(x) > 40:
        G.root(x + rnd.uniform(-16, 16), rnd.randint(54, 96), rnd.choice((-1, 1)) * rnd.uniform(.5, 1.2), 5)

# --- edificios
SOLID = [(0, -200, 'citadel'), (-330, -180, 'archive'), (330, -180, 'observatory'), (-502, -180, 'town_2'), (502, -180, 'town_2'), (-628, -180, 'town_1'), (628, -180, 'town_1'),
         (-392, 62, 'smithy'), (388, 62, 'pavilion'), (-596, 62, 'town_3'), (-394, 340, 'tavern'), (-594, 338, 'town_1'), (594, 338, 'town_1'),
         (540, 62, 'stall'), (648, 62, 'stall_cloth'), (-84, 418, 'watchtower'), (84, 418, 'watchtower'), (0, 36, 'nexus_heart')]
FENCES = [(296, 146, 9, False), (296, 146, 8, True), (512, 146, 8, True), (296, 338, 3, False), (440, 338, 3, False)]
M = lambda kind, x, y: [(kind, -x, y), (kind, x, y, True)]                       # por parejas, en espejo
PROPS = [q for kind, x, y in TREES for q in M(kind, x, y)]
PROPS += [('street_lamp', -48, y, True) for y in (148, 300)] + [('street_lamp', 48, y) for y in (148, 300)]         # las de la avenida miran hacia fuera
for kind, x, y in (('brazier_tall', 62, -170), ('banner_post', 62, -104), ('street_lamp', 206, -168), ('street_lamp', 270, -124),
                   ('street_lamp', 268, 128), ('street_lamp', 200, 330), ('street_lamp', 424, -168), ('street_lamp', 566, -168), ('street_lamp', 600, 130), ('street_lamp', 380, 404), ('street_lamp', 590, 404), ('brazier_tall', 172, 52), ('brazier_tall', 172, -18),
                   ('planter_bed', 130, 146), ('planter_bed', 124, 330), ('bench', 90, 262), ('bench', 162, 262), ('hedge', 76, 300), ('hedge', 170, 300), ('glow_lily', 130, 236), ('glow_lily_b', 104, 180), ('glow_lily_b', 196, 262), ('bush_wisteria', 60, 190), ('bush_lilac', 198, 176),
                   ('statue', 124, 292), ('candles_a', 148, 300), ('candles_b', 100, 300), ('glow_lily_b', 188, -60), ('bush_wisteria', 196, -84), ('candles_a', 44, -178), ('candles_b', 78, -170),
                   ('topiary', 270, 52), ('topiary', 268, 328), ('glow_lily', 284, -60), ('bush_wisteria', 290, -84), ('bush_lilac', 470, -120), ('bush_wisteria', 560, -118), ('planter_bed', 330, -118), ('hedge', 410, -116), ('hedge', 660, -120),
                   ('ruin_arch', 168, -262), ('ruin_arch', 340, -300), ('ruin_arch', 676, -262), ('glow_lily', 430, 420), ('glow_lily_b', 520, 424), ('bush_wisteria', 340, 424), ('bush_lilac', 620, 428), ('bush_wisteria', 200, 420),  ('statue', 166, 422),
                   ('bush_wisteria', 722, -90), ('glow_lily', 728, -30), ('bush_lilac', 724, 110), ('glow_lily_b', 722, 170), ('topiary', 722, 250), ('bush_wisteria', 720, 320), ('street_lamp', 712, 60), ('street_lamp', 712, 290),
                   ('hedge', 640, 140), ('planter_bed', 560, 138), ('bush_lilac', 680, 190), ('lantern', 34, 470), ('lantern', 34, 528)):
    PROPS += M(kind, x, y)
# lo propio de cada oficio
PROPS += [('weapon_rack', -300, 66), ('anvil', -446, 82), ('barrel', -508, 74), ('barrel', -490, 84), ('crate', -284, 78), ('coffer', -322, 86), ('wagon', -500, 148), ('hay', -450, 142), ('candles_b', -352, 98),
          ('tavern_table', -478, 372), ('tavern_table', -300, 402), ('tavern_table', -338, 428), ('tavern_table', -462, 424), ('campfire', -400, 432), ('barrel', -504, 352), ('crate', -280, 350), ('urn', -290, 362),
          ('crate', 286, 76), ('barrel', 494, 84), ('urn', 290, 92), ('urn', 482, 96), ('wagon', 476, 140), ('crate', 594, 80), ('coffer', 704, 84), ('pumpkins', 560, 98), ('candles_a', 336, 88),
          ('target', 330, 176), ('target', 470, 176), ('weapon_rack', 400, 170), ('barrel', 318, 318), ('crate', 486, 314), ('hay', 482, 210), ('boat', 86, 506),
          ('board', -254, -170), ('candles_a', -392, -168), ('crate', -56, 430), ('barrel', 56, 428), ('coffer', -54, 442)]
NPCS = (('kaelen', 'Kaelen', 'Herrero', 'forge', 'hammer', -410, 90), ('mira', 'Mira', 'Tabernera', 'tavern', 'dish', -372, 354),
        ('vespera', 'Vespera', 'Mercader del Velo', 'bazaar', 'stall', 388, 90), ('lyra', 'Lyra', 'Cronista', 'contracts', 'quest', -300, -152),
        ('tork', 'Tork', 'Maestro de Guerra', 'training', 'dummy', 350, 236), ('bram', 'Bram', 'Guardamuelle', 'travel', 'island', -12, 500))

taken = [(x - 6, x + 6, y - 6, y + n * 24 + 4) if away else (x - 6, x + n * 24 + 6, y - 5, y + 3) for x, y, n, away in FENCES]
taken += [(x - 15, x + 15, y - 14, y + 8) for *_, x, y in NPCS] + [(-36, 36, -176, -60), (-26, 26, 120, 560), (366, 434, 196, 290), (-150, 150, 0, 110), (-50, -10, 380, 400)]
# por el centro de cada calle no hay nada: por ahí pasea la gente (world/townsfolk.gd)
taken += [(-660, 660, -166, -136), (-660, -236, 86, 116), (236, 660, 86, 116), (-250, 250, 92, 114), (-660, 660, 352, 390), (-248, -218, -150, 370), (218, 248, -150, 370)]
FREE = ('lantern', 'petals')
PROPS = G.settle(PROPS, SOLID, taken, FREE, ('boat',), ('brazier_tall', 'street_lamp', 'tavern_table', 'target', 'weapon_rack', 'boat', 'board', 'campfire', 'statue', 'anvil'))
G.save('hub_ground')

# --- paso: la línea norte corre por delante de la Ciudadela; cada edificio cierra también lo que taparía detrás
rim = [(x, max(y, -184.0)) for x, y in G.edge((0, 21, 540.0))]
blocks = []
for x, y, kind in SOLID:
    if y > -170 and kind not in ('nexus_heart', 'watchtower'):
        x0, x1, *_ = G.foot(kind, x, y, 16)
        tall = G.alpha(kind).shape[0] - 26
        y0 = y - max(18, tall - 74)
        blocks.append([(x0, y0), (x1, y0), (x1, y), (x0, y)])
ponds = []
for cx, cy in POOLS:
    a = np.linspace(0, TAU, 28, False)
    ponds.append([(cx + np.sign(np.cos(t)) * 42 + 20 * np.cos(t), cy + np.sign(np.sin(t)) * 10 + 15 * np.sin(t)) for t in a])
walls('hub_walls', rim, *blocks, *ponds)

npcs = ''.join('\n[node name="%s" parent="." instance=ExtResource("3")]\nposition = Vector2(%d, %d)\ndisplay_name = "%s"\ntitle = "%s"\nicon = &"%s"\nservice = &"%s"\n' % (n, x, y, label, title, icon, service)
               for n, label, title, service, icon, x, y in NPCS)
scene('hub', PROPS + [(kind, x, y) for x, y, kind in SOLID], FENCES,
      ['type="PackedScene" path="res://entities/npc/npc.tscn"', 'type="Script" path="res://world/interactable.gd"', 'type="Script" path="res://world/seal_ring.gd"', 'type="Script" path="res://world/arcane_ring.gd"',
       'type="Script" path="res://world/townsfolk.gd"'], npcs + '''
[node name="Circle" type="Sprite2D" parent="."]
z_index = -1
position = Vector2(0, 16)
script = ExtResource("6")

[node name="Seals" type="Node2D" parent="."]
position = Vector2(0, 16)
script = ExtResource("5")

[node name="SealsUse" type="Node2D" parent="."]
position = Vector2(0, 64)
script = ExtResource("4")
service = &"path"
prompt = "Mirar los sellos"
reach = 32.0

[node name="PortalUse" type="Node2D" parent="."]
position = Vector2(0, -172)
script = ExtResource("4")
service = &"portal"
prompt = "Cruzar el Velo"
reach = 46.0

[node name="Townsfolk" type="Node2D" parent="."]
y_sort_enabled = true
script = ExtResource("7")
''')

path = os.path.join(ROOT, 'world', 'maps', 'hub.tscn')
text = open(path).read()
text = re.sub(r'Rect2\(-?\d+, -?\d+, \d+, \d+\)', 'Rect2(%d, %d, %d, %d)' % (-OX, -OY, W, H), text)
text = re.sub(r'position = Vector2\(-?\d+, -?\d+\)(\ntexture = ExtResource\("2"\))', 'position = Vector2(%d, %d)\\1' % (-OX, -OY), text)
text = re.sub(r'emission_box_extents = Vector3\([^)]*\)', 'emission_box_extents = Vector3(700, 480, 1)', text)
text = re.sub(r'&"camp": Vector2\([^)]*\)', '&"camp": Vector2(0, 92)', text)
text = re.sub(r'&"dummy": Vector2\([^)]*\)', '&"dummy": Vector2(400, 226)', text)
open(path, 'w').write(text)
print('hub', W, H)
