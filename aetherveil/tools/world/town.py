"""La ciudad de La Raíz Flotante: ciudadela, comercios, casas y mobiliario de la plaza.

  python3 tools/world/town.py [nombre ...]      assets/world/props/{citadel, smithy, tavern...}.png

Un solo lenguaje para que se lea como una ciudad: piedra clara abajo, pizarra violeta arriba, oro solo en los remates y éter en las
ventanas que importan. Cada oficio rompe la norma en una cosa: la herrería es de piedra oscura y humea, la taberna es de madera y da luz
cálida, el mercado es de tela. Las piezas de obra vienen de houses.py y yard.py.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

from garden import GRASS, INK, LEAF, ROOT, WOOD, Pix, hx
from houses import (CLAY, DARK, DUSK, GLASS, GOLD, LIME, SAND, SLATE, STONE, STRAW, barge, beam, bloom, boards, body, box, chimney, chip, cone, dim, door, finial, front_roof, gable_roof,
                    grass, ivy, lamp, lime, nook, planter, porch, posts, put, rail, round_wall, slant, stones, tile, window)
from yard import BRICK, COPPER, FIRE, IRON, PLUM, ROSE, TEAL, disc, flask, hoop, logs, staves

MARBLE = hx('#3a2c52 #6e5a8a #9a84aa #c0a8bc #dcc8ca #f8ecdc')
VIOLET = hx('#2a1850 #4a2c86 #7048b8 #9c74e0 #cba8ff #f2e4ff')
HEDGE = hx('#16304a #1f4c62 #2c6c74 #3f8f86 #6ab89c #aee4bc')
PLUMROOF = hx('#2e1434 #54245a #7c3a78 #a25690 #c67aa8 #eaa8c4')
NIGHT = hx('#171130 #2a2052 #40327a #5a4a9e')


def done(p, base, glow=0):
    """La fila `base` es la que pisa el suelo; escalones y hierba asoman por debajo."""
    a = np.array(p.image(below=1))[:base + 25]
    if glow:                                                                              # abajo la tiñe la luz de la calle; arriba, el cielo
        k = np.clip(1 - (base - np.arange(len(a))) / glow, 0, 1)[:, None, None] ** 1.4
        pale = (a[..., :3].min(-1) > 110)[..., None]
        warm = a[..., :3] * (np.array([.90, .88, 1.0]) * (1 - k) + np.array([1.06, .93, .86]) * k)
        a[..., :3] = np.where(pale, np.clip(warm, 0, 255), a[..., :3]).astype(np.uint8)
    out = np.zeros((base + 26, p.w, 4), np.uint8)
    out[:a.shape[0]] = a
    return Image.fromarray(out)


# ---------------------------------------------------------------- piezas nobles
def ashlar(p, x0, y0, x1, y1, ramp=MARBLE, tall=9, long=16, seed=0, inside=None):
    """Sillería fina: hiladas iguales, junta clara, algún sillar vencido. Más noble que `stones`."""
    for y in range(int(y0), int(y1)):
        row = int(y1 - 1 - y) // tall
        v = tall - 1 - int(y1 - 1 - y) % tall
        for x in range(int(x0), int(x1)):
            if inside and not inside(x, y):
                continue
            u = (x - int(x0) + (row % 2) * long // 2)
            k = chip(row, u // long, seed)
            t = 3 + (k > .74) - (k < .14)
            if v == 0 or u % long == 0:
                t = 2
            elif v == 1:
                t += 1
            elif v == tall - 1:
                t -= 1
            put(p, x, y, ramp, t - (chip(x // 3, y // 2, seed + 3) > .96))


def band(p, x0, y, x1, ramp=MARBLE, tall=6, gold=True):
    """Cornisa volada, con filete de oro."""
    beam(p, x0, y, x1, y + tall, ramp, 1)
    if gold:
        for x in range(int(x0) + 2, int(x1) - 2):
            put(p, x, y + tall, GOLD, 2 - (x % 7 == 0))


def lancet(p, cx, y0, w, h, ramp=VIOLET, frame=MARBLE):
    """Ventana ojival con plomos: el éter brilla dentro."""
    r = w / 2
    for y in range(int(y0) - 3, int(y0 + h) + 3):
        for x in range(int(cx - r) - 4, int(cx + r) + 5):
            def into(m):
                a = abs(x - cx)
                return a <= r + m and y < y0 + h + m and (y >= y0 + w * .9 or math.hypot(a + r * .55, y - y0 - w * .9) <= r * 1.55 + m)
            if into(0):
                lead = abs(x - cx) < .6 and w > 6 or (y - int(y0)) % 9 == 8
                put(p, x, y, ramp, 1 if lead else 4 - (y - y0) * 2.2 / h + ((x + y) % 7 < 2) * .8)
            elif into(1):
                p.dot(x, y, INK)
            elif into(3):
                put(p, x, y, frame, 5 - 2 * (x > cx))
    band(p, cx - r - 4, y0 + h + 1, cx + r + 5, frame, 4, False)


def rose(p, cx, cy, r):
    """Rosetón: ocho pétalos de éter con corazón de oro."""
    for y in range(int(cy - r) - 4, int(cy + r) + 5):
        for x in range(int(cx - r) - 4, int(cx + r) + 5):
            d, a = math.hypot(x - cx, y - cy), math.atan2(y - cy, x - cx)
            if d < r:
                petal = abs(((a / math.tau * 8 + .5) % 1) - .5)
                put(p, x, y, GOLD if d < r * .2 else VIOLET, 2 + (x < cx) if d < r * .2 else 0 if petal > .44 or abs(d - r * .62) < .8 else 4 - 2 * d / r + (petal < .12))
            elif d < r + 1.2:
                p.dot(x, y, INK)
            elif d < r + 4:
                put(p, x, y, GOLD if d > r + 2.6 and int(a * 5) % 2 else MARBLE, 2 if d > r + 2.6 and int(a * 5) % 2 else 4 - (x > cx))


def turret(p, cx, base, top, r, spire, roof=DUSK, wall=MARBLE, seed=0, windows=(), waist=True, slim=2):
    """Torre redonda: zócalo, fuste que apenas se estrecha, matacán con su arquería y chapitel con remate."""
    round_wall(p, cx, base, top, r, r - slim, wall, seed)
    for y0, over in ((base - 5, 3),) + (((top + (base - top) * .52, 1.5),) if waist else ()):
        for x in range(int(cx - r - over), int(cx + r + over) + 1):
            sag = math.sqrt(max(0, 1 - ((x - cx) / (r + over + .5)) ** 2)) * 3.4
            for j, t in enumerate((0, 5, 4, 3, 0)):
                put(p, x, y0 + j + sag, wall, t - (x > cx + r * .35) * (t > 1))
    head = r + 4
    for x in range(int(cx - head), int(cx + head) + 1):                                   # matacán
        u = (x - cx) / (head + .5)
        sag = math.sqrt(max(0, 1 - u * u)) * 4
        a = (math.asin(u) / math.pi + .5) * max(5, int(head * .5))
        for j in range(15):
            arch = 7 <= j < 13 and abs(a % 1 - .5) < .3 - .1 * (j < 9)
            put(p, x, top - 8 + j + sag, wall, 0 if arch else max(1, 4.4 - 2.2 * max(0, u + .1) - 3 * (j in (0, 6, 14)) + (j == 1)))
        put(p, x, top - 2 + sag, GOLD, 2 - (u > .3))
    for x, y, w, h in windows:
        lancet(p, cx + x, y, w, h)
    dim(p, cx - head, top - 14, cx + head + 1, top - 4, .66)
    cone(p, cx, top - 10 - spire, top - 10, r + 8, roof)
    for k in (.33,):                                                                      # aro de oro del chapitel
        y = top - 10 - spire * (1 - k)
        half = (r + 8) * k
        for x in range(int(cx - half), int(cx + half) + 1):
            put(p, x, y + 5 * math.sqrt(max(0, 1 - ((x - cx) / (half + .5)) ** 2)), GOLD, 2 - (x > cx + half * .3))
    finial(p, cx, top - 10 - spire + 2)


def pennon(p, x, y, w=13, h=44, ramp=VIOLET):
    """Estandarte colgado, con nuestra media luna sobre la raíz."""
    beam(p, x - w // 2 - 3, y - 4, x + w // 2 + 4, y, GOLD)
    for j in range(h):
        tail = max(0, j - (h - 7))
        for i in range(-(w // 2), w // 2 + 1):
            if j >= h - 7 and abs(i) < tail:
                continue
            fold = (i + w) % 5
            edge = abs(i) == w // 2 or j >= h - 9 and abs(abs(i) - tail) < 1
            put(p, x + i, y + j, GOLD if edge else ramp, 2 if edge else 2 - (fold == 0) + (fold == 2) - (j < 3))
    c = y + h * .38
    for j in range(-5, 6):
        for i in range(-5, 6):
            if math.hypot(i, j) < 4.6 and math.hypot(i - 2, j + 1) > 3.8:
                put(p, x + i, c + j, GOLD, 3)
    for j in range(8):
        for s in (-1, 1):
            put(p, x + s * (j // 3), c + 6 + j, GOLD, 2)


def steps(p, cx, y, half, n=4, rise=5, ramp=MARBLE):
    """Escalinata que se abre hacia abajo."""
    for i in range(n):
        beam(p, cx - half - i * 4, y + i * rise, cx + half + 1 + i * 4, y + (i + 1) * rise + 1, ramp, 1 if i % 2 == 0 else 0)
        for x in range(int(cx - half - i * 4) + 1, int(cx + half + i * 4)):
            put(p, x, y + i * rise + 1, ramp, 5), put(p, x, y + i * rise + rise - 1, ramp, 2)


def plaque(p, x, y, art, arm=1, ramp=WOOD):
    """Muestra colgada de un brazo de hierro: se sabe qué venden sin leer nada."""
    beam(p, min(x, x - arm * 15), y - 6, max(x, x - arm * 15) + 2, y - 3, IRON)
    for s in (-6, 6):
        p.line((x + s, y - 3), (x + s, y + 1), IRON[3])
    for j in range(18):
        for i in range(-10, 11):
            if math.hypot(max(0, abs(i) - 5), max(0, abs(j - 8.5) - 4)) <= 5:
                rim = math.hypot(max(0, abs(i) - 5), max(0, abs(j - 8.5) - 4)) > 3.4
                put(p, x + i, y + j + 1, GOLD if rim else ramp, 2 - (i > 4) if rim else 1)
    for j, row in enumerate(art):
        for i, c in enumerate(row):
            if c != '.':
                p.dot(x - len(row) // 2 + i, y + 10 - len(art) // 2 + j, {'a': IRON[5], 'b': IRON[3], 'w': WOOD[4], 'g': GOLD[2], 'f': FIRE[2], 'c': LIME[4], 'v': VIOLET[4], 't': TEAL[3]}[c])


HAMMER = ('.aaaaaaa.', 'abbbbbbba', 'abbbbbbba', '.aaawaaa.', '....w....', '....w....', '....w....')
MUG = ('.ccccc...', 'ccccccc..', 'gggggg.g.', 'ggwggw.g.', 'ggwggwg..', 'ggwggw...', '.ggggg...')


ROSEGLASS = hx('#5a1248 #a8246c #e84a92 #ff8cb8 #ffd4e4')


def glass_door(p, cx, base, w=24, h=44):
    """Puerta de vidriera: dos hojas de cristal rosa con plomos que dibujan un capullo."""
    r = w // 2
    for y in range(base - h - 4, base):
        for x in range(cx - r - 5, cx + r + 6):
            if into_gate(x, y, r, cx, base, h - w):
                d = abs(x - cx)
                v = (y - base + h) / h
                bud = r * .8 * math.sin(min(1, max(0, v * 1.08)) * math.pi) ** .8
                lead = abs(d - bud) < .8 or d < .7 or abs(d - bud * .45) < .6
                put(p, x, y, GOLD if lead else ROSEGLASS, 1 if lead else 4.3 - 2.6 * d / r - abs(v - .55) * 1.6 if d < bud else 1.4 - v * .6)
            elif into_gate(x, y, r + 1, cx, base, h - w):
                p.dot(x, y, INK)
            elif into_gate(x, y, r + 4, cx, base, h - w):
                put(p, x, y, MARBLE, 5 - 2 * (x > cx))
            elif into_gate(x, y, r + 5, cx, base, h - w):
                put(p, x, y, GOLD, 1)


# ---------------------------------------------------------------- la ciudadela
def into_gate(x, y, r, cx, base, rise=54):
    """Dentro de un arco apuntado de medio ancho r."""
    a, foot = abs(x - cx), base - rise
    return a <= r and y < base and (y >= foot or math.hypot(a + r * .45, y - foot) <= r * 1.45)


def gate(p, cx, base):
    """La puerta del Velo: arco de dovelas, filo de oro y los nueve sellos engastados. Lo de dentro lo mueve LiveArt (`veil`)."""
    for y in range(base - 112, base):
        for x in range(cx - 46, cx + 47):
            if into_gate(x, y, 29, cx, base):
                put(p, x, y, NIGHT, 1)
            elif into_gate(x, y, 31, cx, base):
                put(p, x, y, GOLD, 3 if x < cx else 2)
            elif into_gate(x, y, 42, cx, base):
                k = math.atan2(min(0, y - base + 54), (x - cx)) * 7.6 if y < base - 54 else (y - base) / 11
                rim = not into_gate(x, y, 41, cx, base)
                put(p, x, y, MARBLE, 0 if rim or into_gate(x, y, 32, cx, base) else 1 if k % 1 < .1 else 4 + (k % 1 < .24) - (x > cx + 12) - (chip(int(k), x > cx) > .7))
    for i in range(9):
        a = -math.pi / 2 + (i - 4) * .47
        if abs(i - 4) < 3:
            d = next(d for d in range(90, 10, -1) if into_gate(cx + d * math.cos(a), base - 54 + d * math.sin(a), 36.5, cx, base))
            x, y = cx + d * math.cos(a), base - 54 + d * math.sin(a)
        else:
            x, y = cx + (36.5 if i > 4 else -36.5), base - (40 if abs(i - 4) == 3 else 17)
        for j in range(-6, 7):
            for k in range(-4, 5):
                far = abs(j) / 6 + abs(k) / 4.4
                if far < 1:
                    put(p, x + k, y + j, GOLD if far > .66 else VIOLET, 2 if far > .66 else 5 - (k > 0) - (j > 1))


def citadel():
    """Domina la ciudad: aguja central, cuatro torres que bajan en escalera hacia los lados y la nave con su pórtico y el rosetón.
    Todo simétrico, para que se lea de lejos como un solo dibujo."""
    p = Pix(384, 420, 21)
    cx, base = 192, 396
    for s in (-1, 1):                                                                     # de atrás hacia delante
        turret(p, cx + s * 62, 330, 190, 25, 84, windows=((0, 222, 9, 26), (0, 268, 9, 24)), seed=3 + s, waist=False)
    turret(p, cx, 330, 138, 38, 118, windows=((-17, 164, 9, 30), (17, 164, 9, 30), (0, 160, 11, 38)), seed=5, waist=False)
    for s in (-1, 1):                                                                     # balconcillos de la aguja
        turret(p, cx + s * 33, 214, 176, 9, 32, windows=((0, 184, 4, 12),), seed=8 + s, waist=False, slim=5)
    # alas bajas con arquería
    for s in (-1, 1):
        x0, x1 = sorted((cx + s * 48, cx + s * 158))
        ashlar(p, x0, 300, x1, base - 6, seed=11 + s)
        for i in range(3):
            amber(p, cx + s * (74 + i * 27), 322, 11, 36)
        band(p, x0 - 2, 296, x1 + 2)
        front_roof(p, x0 - 2, x1 + 2, 256, 297, DUSK, flare=2)
        beam(p, x0 - 4, 251, x1 + 4, 258, GOLD)
        for i in range(4):                                                                # contrafuertes
            x = cx + s * (60 + i * 27.5)
            ashlar(p, x - 4, 306, x + 5, base - 2, long=9, seed=i), band(p, x - 6, 302, x + 7, tall=5, gold=False)
        band(p, x0 - 3, base - 12, x1 + 3, tall=8, gold=False)
    # torres de las esquinas
    for s in (-1, 1):
        turret(p, cx + s * 160, base, 244, 24, 78, windows=((0, 274, 9, 26), (0, 332, 9, 26)), seed=15 + s)
    # la nave: fachada en piñón, y por puerta el Portal del Velo
    f = lambda d: 196 + d * 1.02
    gable_roof(p, cx, 74, f, lambda d: 26, DUSK)
    ashlar(p, cx - 66, 196, cx + 67, base, seed=22, inside=lambda x, y: y > f(abs(x - cx)) + 3)
    barge(p, cx, 74, f, 6, MARBLE)
    for d in range(0, 72, 2):
        for s in (-1, 1):
            put(p, cx + s * d, f(d) + 6, GOLD, 2)
    finial(p, cx, 192)
    rose(p, cx, 246, 16)
    for s in (-1, 1):                                                                     # contrafuertes de la fachada
        ashlar(p, cx + s * 62 - 8, 270, cx + s * 62 + 9, base, long=14, seed=30 + s), band(p, cx + s * 62 - 11, 265, cx + s * 62 + 12)
        for j in range(16):
            for i in range(-(j // 2), j // 2 + 1):
                put(p, cx + s * 62 + i, 249 + j, MARBLE, 4 - (i > 0) * 2 if abs(i) < j // 2 else 0)
        band(p, cx + s * 62 - 11, base - 10, cx + s * 62 + 12, tall=8, gold=False)
    gate(p, cx, base)
    for s in (-1, 1):
        pennon(p, cx + s * 98, 318, 13, 50), pennon(p, cx + s * 126, 318, 13, 50)
    steps(p, cx, base - 2, 44, 4, 5)
    for s in (-1, 1):                                                                     # jardineras a los pies
        for i in range(3):
            x = cx + s * (82 + i * 22)
            bloom(p, x - 9, base + 3, 19, 1.5)
        vines(p, cx + s * 140, base - 8, 54, 3 + s), vines(p, cx + s * 54, base - 8, 30, 6 + s)
    return done(p, base, 110)


# ---------------------------------------------------------------- oficios
def smithy():
    """Herrería: piedra oscura, tejado de pizarra, chimenea maciza y el taller abierto por un arco donde arde la fragua."""
    p = Pix(214, 196, 22)
    base = 182
    for x0, x1, top, seed in ((18, 196, base - 54, 2),):
        stones(p, x0, top, x1, base, tall=8, seed=seed)
        dim(p, x0, top, x1, top + 9, .6)
    for x in (18, 104, 189):
        beam(p, x, base - 56, x + 8, base, lit=0)
    beam(p, 14, base - 58, 200, base - 51, lit=1)
    ax, r = 62, 32                                                                        # el arco del taller
    for y in range(base - 52, base):
        for x in range(ax - r - 6, ax + r + 7):
            d = math.hypot(x - ax, min(0, y - base + 22) * 1.1)
            if d < r:
                put(p, x, y, DARK, 1 if y > base - 9 else 0)
            elif d < r + 6:
                k = math.atan2(min(0, y - base + 22), x - ax) * 7 if y < base - 22 else y / 7
                put(p, x, y, BRICK, 0 if k % 1 < .14 or d < r + .9 or d > r + 5.2 else 3 + (x < ax) - (chip(int(k), 6) > .6))
    stones(p, ax - 19, base - 34, ax + 20, base - 2, tall=7, seed=9)                       # fragua al fondo
    for y in range(base - 27, base - 8):
        for x in range(ax - 12, ax + 13):
            if math.hypot(x - ax, min(0, y - base + 15)) < 12:
                p.dot(x, y, DARK[0])
    for x in range(ax - 11, ax + 12):
        for j in range(int(3 + 3 * chip(x // 3, 2))):
            put(p, x, base - 9 - j, FIRE, 4 * chip(x // 2, j // 2, 7))
    for i, x in enumerate((ax - 26, ax - 22, ax + 23, ax + 27)):                          # herramientas colgadas
        beam(p, x, base - 30, x + 3, base - 12, IRON), box(p, x - 1, base - 32, x + 4, base - 28, IRON[3])
    window(p, 150, base - 38, 18, 13, box_=False)
    beam(p, 112, base - 9, 186, base - 4), logs(p, 126, base - 1, 2)
    for i, x in enumerate((140, 152, 164, 176)):                                          # espadas a la venta
        p.line((x, base - 9), (x + 3, base - 22), IRON[4], 2), box(p, x - 2, base - 11, x + 4, base - 9, GOLD[1])
    front_roof(p, 10, 204, base - 122, base - 54, SLATE, flare=3)
    beam(p, 4, base - 128, 211, base - 120, lit=1), beam(p, 8, base - 121, 206, base - 116, lit=-1)
    for x in (5, 203):
        beam(p, x, base - 122, x + 6, base - 48)
    f = lambda d: base - 94 + d * .8                                                      # piñón sobre el arco
    gable_roof(p, ax, 44, f, lambda d: max(5, 24 * (1 - d / 44) + 6), SLATE)
    boards(p, ax - 36, 0, ax + 37, base - 58, WOOD, 6, 8, lambda x: f(abs(x - ax)) + 3)
    window(p, ax, base - 78, 11, 9, box_=False)
    barge(p, ax, 44, f, 6)
    beam(p, ax - 2, base - 124, ax + 4, base - 92, lit=1)
    chimney(p, 158, base - 86, 14, 28, 4)
    for x in range(146, 171):
        if x % 6 < 3:
            put(p, x, 30, IRON, 3), put(p, x, 31, IRON, 2)
    plaque(p, 112, base - 46, HAMMER)
    grass(p, 100, 190, base + 2)
    return done(p, base)


def tavern():
    """Taberna de dos plantas: la de arriba vuela sobre la calle en ménsulas, entramado a la vista, balcón con flores y luz cálida."""
    p = Pix(222, 236, 23)
    base = 222
    stones(p, 24, base - 50, 196, base, tall=8, seed=4)
    lime(p, 24, base - 50, 196, base - 14)
    beam(p, 20, base - 17, 200, base - 11)
    for x in (24, 62, 134, 189):
        beam(p, x, base - 50, x + 7, base - 14)
    for x in (44, 162):
        window(p, x, base - 42, 22 if x > 100 else 20, 16)
    # planta alta
    top = base - 98
    lime(p, 14, top, 206, base - 54)
    for x in (14, 50, 86, 127, 163, 199):
        beam(p, x, top, x + 7, base - 52)
    for a, b in ((21, 50), (170, 199), (57, 86), (134, 163)):
        slant(p, (a + 1, base - 56), (b - 1, top + 26), 4) if a in (21, 57) else slant(p, (b - 1, base - 56), (a + 1, top + 26), 4)
    beam(p, 12, top + 20, 208, top + 26)
    for x in (36, 72, 150, 185):
        window(p, x, top + 7, 13, 11, box_=False)
    window(p, 110, top + 8, 20, 30, box_=False)
    beam(p, 10, base - 56, 210, base - 48, lit=1)
    dim(p, 24, base - 48, 196, base - 41, .55)
    for x in range(22, 200, 22):                                                          # ménsulas del vuelo
        beam(p, x, base - 50, x + 6, base - 43)
    # balcón
    for x in range(84, 138):
        put(p, x, base - 60, WOOD, 4)
    rail(p, 84, 138, base - 58, 15), planter(p, 86, base - 62, 50, 5, 1.6)
    # puerta
    door(p, 98, base - 1, 26, 37), box(p, 72, base - 30, 74, base - 24, GOLD[1])
    lamp(p, 76, base - 38), lamp(p, 120, base - 38)
    # tejado con dos buhardillas
    front_roof(p, 8, 212, top - 62, top + 4, PLUMROOF, flare=3)
    beam(p, 2, top - 69, 218, top - 61, lit=1), beam(p, 6, top - 62, 214, top - 57, lit=-1)
    for x in (2, 211):
        beam(p, x, top - 62, x + 7, top + 10)
    for x in (56, 164):
        f = lambda d: top - 38 + d * .95
        gable_roof(p, x, 21, f, lambda d: max(4, 20 * (1 - d / 21) + 5), PLUMROOF)
        box(p, x - 14, top - 20, x + 15, top + 1, INK), lime(p, x - 13, top - 24, x + 14, top, 3)
        window(p, x + .5, top - 18, 13, 12, box_=False), barge(p, x, 21, f, 4)
    chimney(p, 110, top - 34, 14, 20, 6)
    plaque(p, 148, base - 41, MUG, 1)
    staves(p, 180, base + 4, base - 16, 9, 2), hoop(p, 180, base - 11, 10), hoop(p, 180, base - 1, 10), disc(p, 180, base - 16, 9, 3.2, WOOD, 4)
    staves(p, 202, base + 4, base - 16, 9, 2), hoop(p, 202, base - 11, 10), hoop(p, 202, base - 1, 10), disc(p, 202, base - 16, 9, 3.2, WOOD, 4)
    vines(p, 20, base - 6, 62, 4), grass(p, 24, 74, base + 2), grass(p, 122, 168, base + 2)
    return done(p, base, 150)


def archive():
    """El Archivo de Lyra: torre gorda con cúpula de tejas, balcón de libros y una puerta pequeña."""
    p = Pix(180, 272, 24)
    cx, base = 90, 256
    for s in (-1, 1):                                                                     # alas bajas
        x0, x1 = sorted((cx + s * 30, cx + s * 78))
        ashlar(p, x0, base - 46, x1, base, seed=3 + s), band(p, x0 - 2, base - 50, x1 + 2), band(p, x0 - 2, base - 7, x1 + 2, gold=False)
        amber(p, cx + s * 58, base - 38, 12, 24)
        front_roof(p, x0 - 4, x1 + 4, base - 78, base - 49, DUSK, flare=2), beam(p, x0 - 6, base - 83, x1 + 6, base - 76, GOLD)
    round_wall(p, cx, base, 94, 44, 42, MARBLE, 7)
    dome(p, cx, 92, 46, 62)
    amber(p, cx, 112, 15, 40), amber(p, cx - 25, 116, 9, 30), amber(p, cx + 25, 116, 9, 30)
    for x in range(cx - 48, cx + 49):                                                     # balcón corrido
        u = (x - cx) / 48.5
        sag = math.sqrt(1 - u * u) * 5
        for j, t in enumerate((0, 5, 4, 3, 2, 0)):
            put(p, x, 172 + j + sag, MARBLE, t - (x > cx + 18))
        if (x - cx) % 8 in (0, 1):
            for j in range(13):
                put(p, x, 159 + j + sag, MARBLE, 4 - ((x - cx) % 8))
        put(p, x, 158 + sag, GOLD, 2 - (u > .3)), put(p, x, 159 + sag, MARBLE, 4)
    glass_door(p, cx, base + 3)
    for s in (-1, 1):
        amber(p, cx + s * 28, 198, 9, 28)
        bloom(p, cx + s * 60 - 14, base + 3, 30, 1.4)
    for j, row in enumerate(('..ggg.ggg..', '.gcccgcccg.', 'gccccgccccg', 'gcaacgcaacg', 'gccccgccccg', 'gcaacgcaacg', 'gccccgccccg', '.ggggvgggg.')):    # libro abierto sobre la puerta
        for i, c in enumerate(row):
            if c != '.':
                p.dot(cx - 5 + i, 205 + j, {'g': GOLD[1], 'c': LIME[4], 'a': VIOLET[2], 'v': VIOLET[4]}[c])
    steps(p, cx, base + 2, 16, 2, 5)
    vines(p, cx - 74, base - 6, 40, 5), vines(p, cx + 42, base - 8, 70, 8)
    return done(p, base, 110)


def observatory():
    """Observatorio: gemelo del Archivo al otro lado, con cúpula de cobre abierta y el catalejo asomando."""
    p = Pix(180, 238, 25)
    cx, base = 90, 222
    for s in (-1, 1):
        x0, x1 = sorted((cx + s * 30, cx + s * 78))
        ashlar(p, x0, base - 46, x1, base, seed=5 + s), band(p, x0 - 2, base - 50, x1 + 2), band(p, x0 - 2, base - 7, x1 + 2, gold=False)
        amber(p, cx + s * 58, base - 38, 12, 24)
        front_roof(p, x0 - 4, x1 + 4, base - 78, base - 49, DUSK, flare=2), beam(p, x0 - 6, base - 83, x1 + 6, base - 76, GOLD)
    round_wall(p, cx, base, 88, 44, 42, MARBLE, 9)
    for y in range(34, 92):                                                               # cúpula
        for x in range(cx - 48, cx + 49):
            u, v = (x - cx) / 48.5, (y - 88) / 54
            if u * u + v * v < 1:
                a = math.asin(max(-1, min(1, u / math.sqrt(max(.02, 1 - v * v))))) / math.pi + .5
                put(p, x, y, TEAL if a % .125 > .012 else GOLD, max(0, 2.6 - 1.7 * u + .8 * (-v) - (chip(int(a * 8), y // 5) > .8)) if a % .125 > .012 else 1.6 - u)
    for y in range(36, 84):                                                               # la ranura, con las estrellas dentro
        for x in range(cx - 9, cx + 16):
            put(p, x, y, NIGHT, 0 if x in (cx - 9, cx + 15) else 1 + (chip(x, y, 3) > .5))
            if chip(x, y, 8) > .965:
                put(p, x, y, VIOLET, 5)
    slant(p, (cx + 2, 74), (cx + 36, 24), 13, COPPER), slant(p, (cx + 24, 42), (cx + 30, 33), 15, GOLD), slant(p, (cx + 36, 24), (cx + 44, 12), 9, COPPER, 1)
    for x in range(cx - 50, cx + 51):
        u = (x - cx) / 50.5
        sag = math.sqrt(1 - u * u) * 5
        for j, t in enumerate((0, 5, 4, 4, 3, 2, 0)):
            put(p, x, 86 + j + sag, MARBLE, t - (x > cx + 18))
        put(p, x, 93 + sag, GOLD, 2 - (u > .3))
    for x in (-25, 0, 25):
        amber(p, cx + x, 112, 11, 34)
    for x in range(cx - 46, cx + 47):
        sag = math.sqrt(1 - ((x - cx) / 46.5) ** 2) * 4
        for j, t in enumerate((0, 5, 3, 0)):
            put(p, x, 158 + j + sag, MARBLE, t - (x > cx + 18) * (t > 1))
    glass_door(p, cx, base + 3)
    for s in (-1, 1):
        amber(p, cx + s * 28, 172, 9, 26), bloom(p, cx + s * 60 - 14, base + 3, 30, 1.4)
    steps(p, cx, base + 2, 16, 2, 5)
    vines(p, cx + 74, base - 6, 40, 5), vines(p, cx - 42, base - 8, 60, 8)
    return done(p, base, 110)


def awning(p, x0, x1, y0, y1, a, b, wide=11, scallop=True):
    """Toldo a rayas: cae con panza y acaba en ondas."""
    for x in range(int(x0), int(x1)):
        k = int(x - x0) // wide
        ramp = a if k % 2 == 0 else b
        i = int(x - x0) % wide
        drop_ = 4 * math.sin(i / (wide - 1) * math.pi) if scallop else 0
        for y in range(int(y0), int(y1 + drop_)):
            t = (y - y0) / (y1 - y0)
            put(p, x, y, ramp, 4 - t * 1.6 - (i in (0, wide - 1)) - (y > y1 - 2) + (t < .12))
        put(p, x, y1 + drop_, GOLD, 2)


def pavilion():
    """La tienda de Vespera: pabellón de dos cuerpos con cortinas recogidas, farolillos y su mercancía dentro."""
    p = Pix(208, 190, 26)
    cx, base = 104, 176
    for y in range(base - 74, base):                                                      # interior
        for x in range(cx - 62, cx + 63):
            put(p, x, y, NIGHT, 1 + (x // 7 % 2) - (y > base - 20))
    for y in range(base - 52, base - 20, 15):                                             # baldas con tarros y cristales
        beam(p, cx - 42, y, cx + 43, y + 4)
        for i in range(8):
            flask(p, cx - 36 + i * 10 + (i > 3) * 2, y, 3.4, (TEAL, PLUM, GOLD, ROSE)[(i + y) % 4], 2)
    beam(p, cx - 48, base - 20, cx + 49, base - 13, lit=1)                                # mostrador con paño
    for x in range(cx - 46, cx + 47):
        for y in range(base - 14, base - 1 + (abs(x) % 8 < 4)):
            put(p, x, y, VIOLET, 2 - (x % 9 == 0) + (x % 9 == 4) if y < base - 4 else 3)
        put(p, x, base - 5, GOLD, 2)
    for i, (c, x) in enumerate(((TEAL, -34), (GOLD, -14), (PLUM, 10), (ROSE, 32))):
        for j in range(9):
            for w in range(-3 + abs(j - 4) // 2, 4 - abs(j - 4) // 2):
                put(p, cx + x + w, base - 29 + j, c, 4 - j // 3 - (w > 0))
    for s in (-1, 1):                                                                     # cortinas
        for y in range(base - 76, base + 2):
            t = (y - base + 76) / 78
            half = 30 - 17 * math.sin(min(1, t * 1.5) * math.pi / 2) + 9 * max(0, t - .62) * 2
            for i in range(int(half)):
                put(p, cx + s * (72 - i), y, VIOLET, 2 + (i % 6 == 2) - (i % 6 == 5) * 2 - (s > 0) * .5)
        beam(p, cx + s * 62 - 9, base - 36, cx + s * 62 + 10, base - 32, GOLD)
        beam(p, cx + s * 74 - 3, base - 92, cx + s * 74 + 4, base + 1, lit=1)
    def tent(y0, y1, w0, w1, stripes):
        for y in range(y0, y1):
            t = (y - y0) / (y1 - y0)
            half = w0 + (w1 - w0) * t ** 1.5
            for x in range(int(cx - half), int(cx + half) + 1):
                u = (x - cx) / (half + .5)
                a = (math.asin(max(-1, min(1, u))) / math.pi + .5) * stripes
                put(p, x, y, LIME if int(a) % 2 else VIOLET, 3.6 - 1.5 * u - 1.6 * (a % 1 < .1) - t * .5)
        for x in range(int(cx - w1), int(cx + w1) + 1):
            u = (x - cx) / (w1 + .5)
            a = (math.asin(max(-1, min(1, u))) / math.pi + .5) * stripes * 1.
            d = 7 * math.sin((a % 1) * math.pi)
            for j in range(int(d) + 3):
                put(p, x, y1 + j, LIME if int(a) % 2 else VIOLET, 3 - 1.5 * max(0, u))
            put(p, x, y1 + int(d) + 3, GOLD, 2)
    tent(base - 124, base - 80, 30, 88, 13)
    dim(p, cx - 60, base - 70, cx + 61, base - 62, .6)
    for x in range(cx - 27, cx + 28):
        put(p, x, base - 126, VIOLET, 1)
        for y in range(base - 134, base - 125):
            put(p, x, y, NIGHT if (x - cx) % 9 in (3, 4, 5) else LIME, 1 if (x - cx) % 9 in (3, 4, 5) else 3 - (x > cx))
    tent(base - 166, base - 138, 1, 38, 9)
    finial(p, cx, base - 166)
    for s in (-1, 1):                                                                     # farolillos
        for i in range(3):
            lamp(p, cx + s * (34 + i * 17), base - 62 + i * 3)
    grass(p, 18, 34, base + 2), grass(p, 176, 192, base + 2)
    return done(p, base)


def stall(goods):
    """Puesto: mostrador de tablas con cajones inclinados, postes y toldo."""
    cloth = dict(fruit=(ROSE, LIME), fish=(TEAL, LIME), cloth=(GOLD, LIME))[goods]
    p = Pix(104, 104, {'fruit': 27, 'fish': 28, 'cloth': 29}[goods])
    base = 96
    for x in (10, 88):
        beam(p, x, 18, x + 6, base)
    box(p, 16, 40, 88, base - 30, NIGHT[1]), dim(p, 16, 40, 88, 50, .7)
    if goods == 'cloth':
        for i, c in enumerate((ROSE, VIOLET, TEAL, GOLD, ROSE, LIME)):
            for y in range(42, 64):
                for x in range(10):
                    put(p, 20 + i * 11 + x, y, c, 2 + (x % 5 == 1) - (x % 5 == 4) - (y > 60))
    for x in range(8, 97):                                                                # cajones
        k = (x - 8) // 30
        for y in range(base - 34, base - 18):
            edge = (x - 8) % 30 in (0, 29) or y in (base - 34, base - 19)
            put(p, x, y, WOOD, 1 if edge else 2)
    for i in range(3):
        for j in range(3):
            for n in range(5):
                x, y = 12 + i * 30 + n * 5 + (j % 2) * 2, base - 31 + j * 5
                if goods == 'fruit':
                    p.ball(x + 1.5, y, 3, 2.8, (hx('#8a1f2c #d23a34 #ff7a58 #ffe0c0'), hx('#3c5a1c #6a9430 #a8cc50 #e4f09a'), hx('#a85a14 #ea9428 #ffc85a #fff0b0'))[i])
                elif goods == 'fish':
                    for q in range(6):
                        put(p, x + q - 1, y + (q in (0, 5)) - 1, IRON, 4 - (q > 3)), put(p, x + q - 1, y, TEAL if i % 2 else IRON, 3)
                    p.dot(x, y - 1, INK)
                elif n < 4:
                    beam(p, x, y - 2, x + 6, y + 3, (ROSE, TEAL, VIOLET)[(i + j + n) % 3], 0)
    beam(p, 6, base - 19, 98, base - 13, lit=1)
    boards(p, 9, base - 13, 95, base, WOOD, 8, 2), beam(p, 7, base - 5, 97, base)
    awning(p, 3, 102, 12, 38, *cloth)
    beam(p, 1, 7, 103, 14, lit=1)
    lamp(p, 52, 46)
    grass(p, 2, 16, base + 2), grass(p, 88, 102, base + 2)
    return done(p, base)


# ---------------------------------------------------------------- monumentos
def nexus_heart():
    """El Corazón: fuente de tres tazas con la aguja de éter en pie, abrazada por la raíz."""
    p = Pix(132, 150, 31)
    cx, base = 66, 130
    def basin(y, r, ry, tall):
        for yy in range(int(y), int(y + tall + ry) + 1):
            for x in range(cx - r, cx + r + 1):
                u = (x - cx) / (r + .5)
                sag = math.sqrt(1 - u * u) * ry
                if yy <= y + tall + sag:
                    a = (math.asin(u) / math.pi + .5) * r / 4
                    low = yy - y - sag
                    put(p, x, yy, MARBLE, 0 if low > tall - 1 or a % 1 < .07 and low < tall - 3 else max(1, 4.2 - 2.1 * max(0, u + .1) - (low > tall - 4)))
        disc(p, cx, y, r, ry, MARBLE, 4), disc(p, cx, y, r - 4, ry - 1.6, TEAL, 1, False)
        for i in range(r * 3):
            a = chip(i, r) * math.tau
            m = chip(i, r, 2) ** .5
            put(p, cx + (r - 7) * m * math.cos(a), y + (ry - 2.6) * m * math.sin(a), TEAL, 2 + 2 * chip(i, 4)), put(p, cx + (r - 7) * m * math.cos(a) + 1, y + (ry - 2.6) * m * math.sin(a), TEAL, 2)
        for x in range(cx - r + 3, cx + r - 2, 9):
            u = (x - cx) / (r + .5)
            for j, t in enumerate((2, 3, 2)):
                put(p, x + 1, y + 4 + math.sqrt(1 - u * u) * ry + j, GOLD, t), put(p, x + 2, y + 4 + math.sqrt(1 - u * u) * ry + j, GOLD, t - 1)
    basin(106, 58, 16, 9)
    basin(84, 33, 9, 7)
    for s in (-1, 1):                                                                     # raíces
        for i in range(64):
            t = i / 63
            x, y = cx + s * (26 - 20 * t + 7 * math.sin(t * 7)), 98 - 66 * t
            w = 5 * (1 - t) + 1.4
            for j in range(-int(w) - 1, int(w) + 2):
                put(p, x + j, y, WOOD, 0 if abs(j) > w else 3 - (j > 0) + (j < -w * .4))
    for (x, top, w, low, lean) in ((-13, 42, 6, 88, -5), (14, 36, 6.5, 88, 5), (0, 4, 11, 92, 0)):                                                                      # aguja facetada
        for y in range(top, low):
            t = (y - top) / (low - top)
            half = w * min(1, t * 3.2) * (1 - .25 * max(0, t - .5) * 2)
            px = cx + x + lean * (1 - t)
            for i in range(int(px - half), int(px + half) + 1):
                u = (i - px) / (half + .6)
                put(p, i, y, VIOLET, 5 if -.5 < u < -.2 else 4 if u < -.2 else 3 if u < .35 else 2)
            p.dot(px - half - 1, y, INK), p.dot(px + half + 1, y, INK)
    for i in range(26):
        a = chip(i, 9) * math.pi * 2
        put(p, cx + 54 * math.cos(a), 112 + 13 * math.sin(a) + 6, LEAF, 2 + 3 * chip(i, 5)) if math.sin(a) > .2 else None
    return done(p, 131)


# ---------------------------------------------------------------- mobiliario
def arc_lamp():
    """Farola de éter: pie de bronce, tallo y cristal en su jaula."""
    p = Pix(28, 66, 32)
    for j, w in enumerate((7, 7, 6, 4, 3)):
        for x in range(-w, w + 1):
            put(p, 14 + x, 62 - j, MARBLE, 4 - (x > 1) - (j == 0) * 2)
    for y in range(26, 58):
        for x in (-1, 0, 1):
            put(p, 14 + x, y, GOLD, (2, 2, 1)[x + 1] - (y % 9 == 0) + (y % 9 == 1))
    for j in range(20):
        half = 6 * math.sin(min(1, (j + 2) / 14) * math.pi * .62)
        for x in range(int(-half), int(half) + 1):
            put(p, 14 + x, 5 + j, VIOLET, 5 if x < -half * .2 else 4 - (x > half * .5))
    for s in (-1, 1):
        for j in range(16):
            put(p, 14 + s * (7.4 * math.sin((j + 2) / 19 * math.pi)), 8 + j, GOLD, 2 - (s > 0))
    for x in range(-5, 6):
        put(p, 14 + x, 25, GOLD, 2 - (x > 1)), put(p, 14 + x, 26, GOLD, 1)
    put(p, 14, 3, GOLD, 3), put(p, 14, 4, GOLD, 3)
    return p.image()


def bench():
    p = Pix(50, 30, 33)
    for x in (4, 40):
        beam(p, x, 4, x + 6, 27, MARBLE)
    for y in (5, 11):
        beam(p, 3, y, 47, y + 5, lit=1)
    beam(p, 2, 17, 48, 22, lit=1), dim(p, 8, 22, 42, 25)
    return p.image()


def hedge():
    """Seto recortado en su jardinera de mármol."""
    p = Pix(64, 40, 34)
    beam(p, 2, 27, 62, 36, MARBLE), [put(p, x, 31, GOLD, 2) for x in range(6, 58, 2)]
    for y in range(4, 28):
        for x in range(4, 60):
            if y < 8 and (x < 6 or x > 57):
                continue
            k = chip(x // 3, y // 2, 3)
            put(p, x, y, HEDGE, (4 if y < 10 else 2.6) + (k > .6) - (k < .3) - (x > 48))
    for i in range(7):
        x, y = 9 + i * 7.4, 9 + chip(i, 4) * 13
        for a, b in ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 0), (0, -1)):
            put(p, x + a, y + b, VIOLET, 4 - (a + b > 0)), put(p, x, y, GOLD, 3)
    return p.image()


def banner_post():
    """Mástil con estandarte: marca las avenidas."""
    p = Pix(34, 92, 35)
    beam(p, 14, 6, 19, 86, GOLD), beam(p, 8, 82, 25, 90, MARBLE)
    pennon(p, 16, 14, 21, 50), finial(p, 16, 9)
    return p.image()


def tavern_table():
    """Mesa de la terraza, con jarras, pan y dos taburetes."""
    p = Pix(66, 46, 36)
    for x in (7, 53):
        staves(p, x + 3, 42, 31, 5, .6, WOOD, 4), disc(p, x + 3, 30, 6, 2.6, WOOD, 4)
    beam(p, 29, 22, 37, 43), beam(p, 22, 39, 44, 44)
    disc(p, 33, 20, 23, 9, WOOD, 3), disc(p, 33, 18, 23, 9, WOOD, 4)
    for x in range(12, 54, 7):
        for y in range(11, 27):
            if ((x - 33) / 21) ** 2 + ((y - 18) / 7.6) ** 2 < 1:
                put(p, x, y, WOOD, 2)
    for x, y in ((22, 18), (42, 20)):
        box(p, x - 3, y - 8, x + 3, y, WOOD[3]), box(p, x - 3, y - 9, x + 3, y - 6, LIME[4]), box(p, x + 3, y - 6, x + 5, y - 2, WOOD[2]), box(p, x - 3, y - 4, x + 3, y - 3, IRON[4])
    p.ball(33, 15, 5, 3, STRAW), disc(p, 32, 22, 4, 1.6, LIME, 4)
    lampy = 9
    box(p, 32, lampy - 6, 34, lampy + 3, LIME[4]), box(p, 32, lampy - 8, 34, lampy - 6, FIRE[3])
    return p.image()


def weapon_rack():
    p = Pix(62, 52, 37)
    for x in (4, 52):
        beam(p, x, 10, x + 6, 48), beam(p, x - 2, 45, x + 8, 50)
    beam(p, 3, 18, 59, 23, lit=1), beam(p, 3, 36, 59, 41)
    for i, x in enumerate((15, 24, 33, 42)):
        if i == 3:
            beam(p, x, 2, x + 3, 44), slant(p, (x + 2, 6), (x + 9, 9), 8, IRON, 1)
        elif i == 2:
            beam(p, x, 6, x + 3, 44, lit=1)
            for j in range(9):
                for w in range(-(j // 2), j // 2 + 1):
                    put(p, x + 1 + w, j - 1 + 1, IRON, 4 - (w > 0))
        else:
            for y in range(4, 30):
                put(p, x, y, IRON, 5), put(p, x + 1, y, IRON, 4), put(p, x + 2, y, IRON, 3)
            put(p, x + 1, 3, IRON, 5), beam(p, x - 3, 30, x + 6, 33, GOLD), beam(p, x, 33, x + 3, 40, ROSE)
    return p.image()


def target():
    p = Pix(44, 54, 38)
    slant(p, (10, 50), (20, 14), 4), slant(p, (34, 50), (24, 14), 4), beam(p, 12, 38, 33, 42)
    for r, c, t in ((17, STRAW, 2), (14, LIME, 4), (10, ROSE, 2), (6, LIME, 4), (3, ROSE, 3)):
        for y in range(3, 40):
            for x in range(4, 41):
                if math.hypot(x - 22, y - 20) < r:
                    put(p, x, y, c, t - (x + y > 52))
    slant(p, (24, 18), (36, 8), 2, WOOD, 1), slant(p, (34, 10), (38, 6), 4, LIME)
    slant(p, (17, 23), (8, 12), 2, WOOD, 1), slant(p, (10, 14), (6, 9), 4, ROSE)
    return p.image()


def wagon():
    """Carro de mercancías: ruedas de radios, lona a medio echar y sacos."""
    p = Pix(92, 66, 39)
    for x, c, r in ((24, STRAW, 9), (42, LIME, 10), (60, STRAW, 9)):
        p.ball(x, 26, r, r * .9, c), box(p, x - 2, 26 - r, x + 3, 30 - r, WOOD[2])
    for y in range(14, 34):
        for x in range(52, 82):
            if math.hypot((x - 67) / 15.5, (y - 32) / 18) < 1:
                put(p, x, y, LIME, 4 - (x > 70) - (x % 8 == 0) * 2)
    boards(p, 10, 30, 82, 46, WOOD, 9, 0), beam(p, 7, 27, 85, 32, lit=1), beam(p, 7, 44, 85, 49)
    for s in (0, 1):
        cx, cy = 26 + s * 42, 48
        for y in range(cy - 15, cy + 16):
            for x in range(cx - 15, cx + 16):
                d, a = math.hypot(x - cx, y - cy), math.atan2(y - cy, x - cx)
                if 11 < d < 14.6:
                    put(p, x, y, WOOD, 3 - (x > cx) + (y < cy))
                elif d <= 11 and (abs(((a / math.tau * 8) % 1) - .5) > .5 - 1.3 / max(3, d) * .9):
                    put(p, x, y, WOOD, 3)
                if 14.6 <= d < 15.6:
                    put(p, x, y, IRON, 3)
        disc(p, cx, cy, 3.4, 3.4, IRON, 3)
    slant(p, (84, 46), (91, 58), 4)
    return p.image()


def board():
    """Tablón de encargos con tejadillo: papeles clavados, uno con sello."""
    p = Pix(68, 72, 40)
    for x in (8, 54):
        beam(p, x, 14, x + 6, 68)
    boards(p, 11, 18, 57, 50, WOOD, 9, 4), beam(p, 9, 48, 59, 53)
    for i, (x, y, w, h, t) in enumerate(((14, 23, 12, 14, 4), (28, 21, 13, 11, 3), (43, 24, 11, 15, 4), (18, 39, 11, 8, 3), (31, 34, 11, 13, 4))):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                put(p, xx, yy, LIME, t - (xx == x + w - 1) - (yy == y + h - 1) - 2 * ((yy - y) % 3 == 2 and xx - x in range(2, w - 3 - (yy % 2) * 2) and yy < y + h - 2))
        box(p, x + w // 2, y - 1, x + w // 2 + 2, y + 1, (ROSE if i % 2 else GOLD)[2])
    disc(p, 48, 35, 2.6, 2.6, ROSE, 2)
    front_roof(p, 4, 64, 3, 17, DUSK, (7, 6), 2), beam(p, 2, 0, 66, 5, GOLD)
    grass(p, 4, 20, 69), grass(p, 48, 64, 69)
    return p.image()


def campfire():
    """Corro de piedras con leña cruzada; la llama la pone Hearth."""
    p = Pix(46, 30, 41)
    for s in (-1, 1):
        slant(p, (23 - s * 13, 22), (23 + s * 9, 10), 6), disc(p, 23 - s * 13, 22, 3.4, 3.4, WOOD, 5)
    for i in range(16):
        put(p, 14 + chip(i, 1) * 18, 20 - chip(i, 2) * 5, FIRE, 3 * chip(i, 3))
    for i in range(11):
        a = i / 11 * math.tau
        x, y = 23 + 18 * math.cos(a), 19 + 7.5 * math.sin(a)
        if math.sin(a) > -.55:
            p.ball(x, y, 4.2, 3.4, STONE)
    return p.image()


CRYSTAL = hx('#3a4a78 #5a7ea4 #86b4c0 #b4dcd6 #e0f6ea #ffffff')


def stucco(p, x0, y0, x1, y1, curve=0):
    """Muro liso de estuco: luz por la izquierda, sombra al doblar la esquina."""
    for y in range(int(y0), int(y1)):
        for x in range(int(x0), int(x1)):
            u = (x - x0) / (x1 - x0)
            t = 3.5 - 1.5 * max(0, u - .55) * 2 * curve - .8 * (u < .05) * curve + .35 * math.sin(x * .21 + y * .13) * math.sin(y * .17)
            put(p, x, y, MARBLE, t - (y - y0 < 4) - (chip(x // 4, y // 2, 2) > .97))


def dome(p, cx, y, r, h, glass=CRYSTAL, ribs=7, lantern=True):
    """Cúpula de cristal en su costillar: nervios que suben juntos y un aro tallado en la base."""
    for yy in range(int(y - h), int(y) + 1):
        v = (y - yy) / h
        half = r * math.sqrt(max(0, 1 - v ** 2.1))
        for x in range(int(cx - half), int(cx + half) + 1):
            u = (x - cx) / (half + .5)
            a = (math.asin(max(-1, min(1, u))) / math.pi + .5) * ribs
            rib = abs(a % 1 - .5) > .5 - 1.3 / max(6, half) * ribs / 3.2
            arch = abs(v - .3 - .26 * math.sin((a % 1) * math.pi)) < .025 or abs(v - .1) < .02
            edge = abs(u) > .97
            put(p, x, yy, MARBLE if rib or arch or edge else glass, 0 if edge else 4.2 - 1.7 * max(0, u) if rib or arch else 3.4 - 1.7 * u - 1.2 * v + (-.55 < u < -.3) * 1.1)
    for x in range(int(cx - r - 4), int(cx + r + 5)):
        u = (x - cx) / (r + 4.5)
        sag = math.sqrt(max(0, 1 - u * u)) * 4
        for j, t in enumerate((0, 5, 4, 3, 3, 1, 0)):
            put(p, x, y - 2 + j + sag, MARBLE, t - (u > .3) * (t > 1))
        if x % 5 < 2:
            put(p, x, y + 1 + sag, GOLD, 2 - (u > .2))
    if lantern:
        top = y - h
        for j, w in enumerate((3, 4, 4, 3, 3, 4, 5)):
            for x in range(-w, w + 1):
                put(p, cx + x, top - 6 + j, MARBLE if j in (0, 1, 5, 6) else VIOLET, 4 - (x > 1) if j in (0, 1, 5, 6) else 4)
        for j in range(12):
            w = max(0, 2.6 * (j / 12) ** 1.6)
            for x in range(-int(w), int(w) + 1):
                put(p, cx + x, top - 18 + j, GOLD, 2 - (x > 0))
        finial(p, cx, top - 17)


def carved(p, cx, y0, r, h, deep=3):
    """Arco apuntado en relieve, con su clave de éter."""
    for y in range(int(y0) - 4, int(y0 + h)):
        for x in range(int(cx - r) - 6, int(cx + r) + 7):
            inner, outer = into_gate(x, y, r, cx, y0 + h, h - r * 1.28), into_gate(x, y, r + deep, cx, y0 + h, h - r * 1.28)
            if outer and not inner:
                put(p, x, y, MARBLE, 5 if x < cx else 3)
            elif into_gate(x, y, r + deep + 1, cx, y0 + h, h - r * 1.28) and not outer:
                put(p, x, y, MARBLE, 1)
    for j in range(-5, 6):
        for i in range(-3, 4):
            if abs(j) / 5.5 + abs(i) / 3.5 < 1:
                put(p, cx + i, y0 - 2 + j, TEAL, 4 - (i > 0) - (j > 1))


def amber(p, cx, y0, w, h):
    """Ventana ojival de luz cálida, con celosía."""
    for y in range(int(y0), int(y0 + h)):
        for x in range(int(cx - w / 2) - 3, int(cx + w / 2) + 4):
            r = w / 2
            if into_gate(x, y, r, cx, y0 + h, h - w * .64):
                cross = (x - cx + y) % 7 < 1 or (x - cx - y) % 7 < 1
                put(p, x, y, GLASS, 0 if cross else 3.6 - abs(x - cx) / r * 1.4 + (y > y0 + h * .55) * .7)
            elif into_gate(x, y, r + 1, cx, y0 + h, h - w * .64):
                p.dot(x, y, INK)
            elif into_gate(x, y, r + 3, cx, y0 + h, h - w * .64):
                put(p, x, y, GOLD, 2 - (x > cx))
    beam(p, cx - w / 2 - 4, y0 + h, cx + w / 2 + 5, y0 + h + 4, MARBLE, 1)


def town_house(kind):
    """Casas de la ciudad, todas del mismo arte: estuco malva, cúpula de cristal, puerta de vidriera y luz ámbar en las ventanas."""
    w, h = {1: (152, 168), 2: (120, 214), 3: (190, 172)}[kind]
    p = Pix(w, h, 50 + kind)
    cx, base = w // 2, h - 6
    def wing(x0, x1, top, seed=0):
        stucco(p, x0, top, x1, base, 1)
        band(p, x0 - 3, top - 5, x1 + 3, tall=7), band(p, x0 - 2, base - 9, x1 + 2, tall=10, gold=False)
        for x in range(int(x0) + 3, int(x1) - 3, 9):                                       # crestería
            for j in range(7):
                for i in range(-3 + j // 2, 4 - j // 2):
                    put(p, x + 3 + i, top - 6 - j, MARBLE, 4 - (i > 0) * 2)
    def rotunda(x, top, r, rise, glass=CRYSTAL):
        for xx in range(int(x - r), int(x + r) + 1):
            u = (xx - x) / (r + .5)
            for y in range(int(top), base + int(3 * math.sqrt(1 - u * u))):
                put(p, xx, y, MARBLE, 0 if abs(u) > .985 else 4.1 - 2.5 * max(0, u + .1) - 1.1 * (u < -.9) - 1.6 * (y < top + 9) + .3 * math.sin(y * .2 + xx * .3))
        dome(p, x, top, r + 2, rise, glass)
    if kind == 1:
        for s in (-1, 1):
            x0, x1 = sorted((cx + s * 30, cx + s * 66))
            wing(x0, x1, base - 46), amber(p, cx + s * 50, base - 37, 12, 22)
        rotunda(cx, base - 76, 38, 50)
        carved(p, cx, base - 62, 19, 62), glass_door(p, cx, base + 2, 24, 42)
        for s in (-1, 1):
            amber(p, cx + s * 28, base - 44, 7, 22), pennon(p, cx + s * 69, base - 40, 9, 26) if kind == 4 else None
    elif kind == 2:
        wing(cx - 50, cx + 51, base - 52)
        for s in (-1, 1):
            amber(p, cx + s * 37, base - 42, 11, 24)
        rotunda(cx, base - 128, 30, 42)
        for x in range(cx - 33, cx + 34):                                                 # balcón
            sag = math.sqrt(max(0, 1 - ((x - cx) / 33.5) ** 2)) * 4
            for j, t in enumerate((5, 4, 2, 0)):
                put(p, x, base - 70 + j + sag, MARBLE, t - (x > cx + 12))
            if x % 6 < 2:
                for j in range(10):
                    put(p, x, base - 80 + j + sag, MARBLE, 4 - x % 6)
            put(p, x, base - 81 + sag, GOLD, 2)
        amber(p, cx, base - 116, 13, 30)
        for s in (-1, 1):
            amber(p, cx + s * 19, base - 112, 6, 24)
        carved(p, cx, base - 58, 17, 58), glass_door(p, cx, base + 2, 22, 38)
    else:
        wing(cx - 60, cx + 61, base - 54)
        for s in (-1, 1):
            rotunda(cx + s * 66, base - 82, 24, 34), amber(p, cx + s * 66, base - 62, 12, 32)
            amber(p, cx + s * 30, base - 42, 11, 24), pennon(p, cx + s * 44, base - 46, 9, 26)
        f = lambda d: base - 96 + d * 1.5                                                 # frontón apuntado
        for y in range(base - 96, base - 50):
            for x in range(cx - 30, cx + 31):
                if y > f(abs(x - cx)):
                    put(p, x, y, MARBLE, 0 if y < f(abs(x - cx)) + 1.6 else 5 if y < f(abs(x - cx)) + 5 and x < cx else 3)
        rose(p, cx, base - 66, 8), finial(p, cx, base - 97)
        carved(p, cx, base - 48, 17, 48), glass_door(p, cx, base + 2, 22, 36)
    steps(p, cx, base + 1, 15, 2, 5)
    for s in (-1, 1):
        lamp(p, cx + s * 24, base - 32)
    vines(p, cx - w // 2 + 12, base - 8, 46, kind), vines(p, cx + w // 2 - 14, base - 8, 30, kind + 4)
    return done(p, base, 110)


def vines(p, x, y, long, seed):
    """Hiedra de hoja violeta."""
    for i in range(long * 2):
        t = chip(i, seed)
        px, py = x + 5 * math.sin(t * 8 + seed) + chip(i, seed, 2) * 7 - 3, y - t * long
        for a in range(-1, 2):
            put(p, px + a, py + abs(a), VIOLET if i % 3 else TEAL, 1 + 2.6 * chip(i, a) - (a > 0))


def watchtower():
    """Torre de la muralla: remata las esquinas de la ciudad."""
    p = Pix(76, 170, 60)
    turret(p, 38, 160, 78, 25, 58, windows=((0, 100, 8, 22),), seed=12)
    pennon(p, 38, 128, 11, 24), ivy(p, 20, 158, 30, 3)
    return done(p, 162, 110)


ALL = dict(citadel=citadel, smithy=smithy, tavern=tavern, archive=archive, observatory=observatory, pavilion=pavilion, stall=lambda: stall('fruit'), stall_fish=lambda: stall('fish'), stall_cloth=lambda: stall('cloth'),
           nexus_heart=nexus_heart, arc_lamp=arc_lamp, bench=bench, hedge=hedge, banner_post=banner_post, tavern_table=tavern_table, weapon_rack=weapon_rack, target=target, wagon=wagon, board=board,
           campfire=campfire, watchtower=watchtower, **{'town_%d' % i: (lambda i=i: town_house(i)) for i in (1, 2, 3)})
if __name__ == '__main__':
    for name in sys.argv[1:] or ALL:
        im = ALL[name]()
        im.save(os.path.join(ROOT, 'assets', 'world', 'props', name + '.png'), optimize=True)
        print(name, im.size)
