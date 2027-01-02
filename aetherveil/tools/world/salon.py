"""Catálogo para decorar: camas, chimeneas y vallas de cada estilo, muebles, cuadros, alfombras y adornos del prado.

  python3 tools/world/salon.py [nombre ...]      assets/world/props/{home_bed_*, fireplace_*, rail_*_*, sofa, piano...}.png

Se venden en Decor y HomeStyle. Mismas reglas que parlor.py: vistos de frente y un poco desde arriba, luz arriba a la izquierda.
"""
import math
import os
import sys

from garden import GRASS, INK, LEAF, POST, ROOT, WOOD, Pix, hx
from houses import CAP, CLAY, DARK, GLASS, GOLD, STONE, beam, box, chip, dim, put, slant
from parlor import LINEN, OAK, PAPER, WINE, armchair, book_row, candle, cushion, leg, panel, pleat, rug, slab
from styles import crystal
from town import MARBLE, NIGHT, VIOLET, ashlar, done
from worlds import ADOBE, BASALT, CHINA, GLAZE, JADE, LACQUER, PEARL, REEF, bamboo, coral, pearl
from yard import BRICK, COPPER, FIRE, IRON, PLUM, ROSE, TEAL, disc, embers, flask, hoop, staves

TIDE = hx('#123048 #1a4a64 #24687e #3a8c98 #6ab8b4 #b4e4d4')
EBONY = hx('#100c18 #1e1828 #2e2638 #443a50 #6a5e78 #a89cb4')
SNOW = hx('#8a94b8 #b0bcd8 #d4def0 #eef4fc #ffffff')


def curve(p, pts, ramp, thick=1, t=3):
    """Línea gruesa con luz a la izquierda."""
    for (a, b), (c, d) in zip(pts, pts[1:]):
        n = int(max(abs(c - a), abs(d - b))) * 2 + 1
        for i in range(n + 1):
            x, y = a + (c - a) * i / n, b + (d - b) * i / n
            for o in range(-thick, thick + 1):
                for q in range(-thick, thick + 1):
                    if o * o + q * q <= thick * thick + .3:
                        put(p, x + o, y + q, ramp, t - (o + q > 0) + (o + q < 0))


# ---------------------------------------------------------------- camas: la misma huella, otro cabecero y otra colcha
def bed(kind):
    p = Pix(58, 96, 3)
    base, head = 90, 14
    frame, quilt, trim = dict(leaf=(OAK, LEAF, GOLD), moon=(EBONY, NIGHT, GOLD), forge=(IRON, WINE, COPPER), reef=(PEARL, TIDE, REEF), jade=(LACQUER, JADE, GOLD))[kind]
    for y in range(2, 48):                                                               # cabecero
        for x in range(4, 54):
            u = (x - 28.5) / 24
            if kind == 'reef':                                                           # concha abierta
                a = math.atan2(45 - y, x - 28.5)
                d = math.hypot(x - 28.5, y - 45)
                if d < 40 + 2.5 * math.cos(a * 18) and abs(u) < 1.02:
                    put(p, x, y, frame, 3 + 1.3 * math.cos(a * 18) - (u > .3) - (d > 39) * 1.5 + (d < 20))
            elif kind == 'forge':                                                        # barrotes
                top = 20 - 11 * math.sqrt(max(0, 1 - u * u))
                if top <= y < top + 4 or 30 <= y < 33 or (y > top and int(x - 4) % 8 in (1, 2, 3)):
                    put(p, x, y, frame, 4 - (int(x - 4) % 8 == 3) * 2 - (u > .5) - (y >= top + 3))
            elif kind == 'jade':                                                         # círculo de luna en un biombo
                if y > 12:
                    d = math.hypot(x - 28.5, y - 29)
                    put(p, x, y, frame if min(x - 4, 53 - x, y - 13) < 3 or 12 < d < 14.5 else GOLD if d < 12 else CHINA, 3 - (x > 30) if min(x - 4, 53 - x, y - 13) < 3 or 12 < d < 14.5 else 2 + (x < 24) if d < 12 else 3 - (u > .3))
            elif kind == 'leaf':                                                         # tronco tallado
                top = 15 - 8 * abs(math.sin(u * 4.2)) * (1 - u * u * .6)
                if y > top:
                    put(p, x, y, frame, 3 - ((x + int(3 * math.sin(y * .2))) % 7 == 0) * 1.5 + (y < top + 2) - (u > .6))
            elif y > 16 and abs(u) < 1:                                                  # noche
                put(p, x, y, NIGHT, 1 + (chip(x // 4, y // 5) > .6))
    if kind == 'moon':                                                                   # dosel
        for x in (3, 49):
            beam(p, x, 6, x + 6, 74, frame, 1)
        beam(p, 1, 4, 57, 11, frame, 1)
        for side, (a, b) in enumerate(((7, 15), (43, 51))):
            pleat(p, a, b, 11, 56, VIOLET, side, 4)
            for x in range(a, b):
                put(p, x, 36, GOLD, 2), put(p, x, 37, GOLD, 1)
        for x in range(8, 50):
            for j in range(int(7 + 3 * abs(math.sin(x * .3)))):
                put(p, x, 11 + j, VIOLET, 3 - (x % 5 == 0) - (j > 6))
        for i, (x, y) in enumerate(((19, 24), (28, 21), (37, 25), (23, 30), (33, 31))):
            p.dot(x, y, GOLD[3])
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                put(p, x + a, y + b, GOLD, 1 + i % 2)
    if kind == 'jade':
        bamboo(p, 22, 40, 3, 18, 3)
    if kind == 'leaf':
        for i in range(70):
            x = 5 + chip(i, 1) * 48
            put(p, x, 12 + chip(i, 2) * 6 - 5 * math.sin((x - 4) / 50 * math.pi), LEAF, 1 + 4 * chip(i, 3))
        for x, y in ((12, 11), (30, 7), (45, 12)):
            disc(p, x, y, 2, 2, ROSE, 3), p.dot(x, y, GOLD[3])
    for y in range(40, 70):                                                              # sábana
        for x in range(8, 50):
            put(p, x, y, LINEN, 3 - (x > 44) - (y < 42))
    cushion(p, 9, 38, 19, 12, LINEN, 3.3), cushion(p, 30, 38, 19, 12, LINEN, 3.1), cushion(p, 20, 42, 18, 10, trim if trim is not GOLD else quilt, 2.8)
    for x in range(6, 52):
        for j in range(5):
            put(p, x, 52 + j + (abs(x - 29) > 20), LINEN, 4 - (j > 2) - (x > 45) - (j == 4) * 2)
    for y in range(57, 82):                                                              # colcha
        for x in range(5, 53):
            v = y - 57
            wave = .6 * math.sin(x * .32 + 1) + .5 * math.sin((x + y) * .21) - (x > 46)
            hit = {'leaf': abs((x % 16) - 8) + abs(v % 12 - 6) * 1.2 < 5, 'moon': chip(x, y, 4) > .96, 'forge': (x // 6 + v // 6) % 2 == 0, 'reef': abs(math.hypot(x % 12 - 6, v % 8 - 8) - 6) < 1,
                   'jade': abs(v - 12 - 3 * math.sin(x * .4)) < 1 or abs(v - 18 - 3 * math.sin(x * .4)) < 1}[kind]
            put(p, x, y, trim if hit and kind in ('moon', 'jade') else quilt, 2.6 + wave + (1.1 if hit else 0) if not (hit and kind in ('moon', 'jade')) else 3 if kind == 'moon' else 1)
    for x in range(5, 53, 3):
        p.dot(x, 81, trim[2])
    beam(p, 5, 80, 53, 88, frame, 0)
    for x in (3, 49):
        leg(p, x, 74, base, frame, 6), disc(p, x + 2.5, 73, 3.6, 2.8, trim, 2)
    return done(p, base)


# ---------------------------------------------------------------- chimeneas: misma boca, para que la llama (LiveArt) caiga en su sitio
def hearth(kind):
    p = Pix(102, 96, 31)
    base = 90
    wall, edge = dict(forge=(BASALT, IRON), dunes=(ADOBE, GLAZE), jade=(CHINA, LACQUER), arcane=(MARBLE, GOLD))[kind]
    for y in range(0, 36):                                                               # campana
        half = {'forge': 24 + y * .55, 'dunes': 20 + 24 * math.sin(min(1, y / 34) * math.pi / 2) ** 2, 'jade': 30 + (y > 22) * (y - 22) * 1.1, 'arcane': 26}[kind]
        for x in range(int(50.5 - half), int(50.5 + half) + 1):
            u = (x - 50.5) / half
            brick = kind == 'forge' and (y % 9 == 0 or (x + y // 9 % 2 * 7) % 14 == 0)
            put(p, x, y, wall, 0 if brick else 3.4 - 1.5 * u - (abs(u) > .96) * 1.5 + (chip(x // 8, y // 5) > .8) * .5)
    if kind == 'forge':
        for y in (8, 25):
            half = 25 + y * .55
            beam(p, 50 - half, y, 52 + half, y + 5, IRON, 1)
            for x in range(int(50 - half) + 4, int(50 + half), 7):
                p.dot(x, y + 2, COPPER[3])
    if kind == 'dunes':
        for x in range(26, 76):
            k = (x - 26) % 10 - 5
            for y in range(20, 30):
                d = abs(k) + abs(y - 25)
                if d <= 5 and abs(x - 50.5) < 20 + 24 * math.sin(min(1, y / 34) * math.pi / 2) ** 2 - 3:
                    put(p, x, y, GOLD if d < 2 else GLAZE, 2 if d < 2 else 3 - (d > 4) * 2)
    if kind == 'jade':
        x, y = 34., 0.
        while y < 32:
            p.dot(x, y, GOLD[2]), p.dot(x + 1, y, GOLD[1])
            x, y = x + chip(int(y), 7) * 3 - .9, y + 1
        bamboo(p, 58, 29, 4, 22, 2)
    if kind == 'arcane':
        for y in range(5, 29):
            for x in range(34, 68):
                d = math.hypot(x - 50.5, (y - 17) * 1.35)
                if 12 < d < 14 or d < 3:
                    put(p, x, y, GOLD, 2 + (x < 50))
                elif d < 12:
                    put(p, x, y, NIGHT, 1 + d / 6)
                    if chip(x, y) > .94:
                        p.dot(x, y, LINEN[4])
        crystal(p, 50, 25, 11)
    for y in range(42, base):                                                            # cuerpo y boca
        for x in range(10, 92):
            d = math.hypot((x - 50.5) / 23, min(0, y - 66) / 15)
            if 24 <= x < 78 and d <= 1 and y >= 50:
                row = (y - 50) // 5
                lit = max(0, (y - 60) / 26) * (1 - abs(x - 50.5) / 30)
                put(p, x, y, BRICK, 0 if (y - 50) % 5 == 0 or (x + row * 5) % 10 == 0 else .6 + 2.2 * lit - (d > .9))
            elif d <= 1.2 and y >= 47:
                a = int((math.atan2(min(0, y - 66) / 15, (x - 50.5) / 23) * 5) if y < 66 else y / 7)
                put(p, x, y, edge, (1 if d > 1.17 else 3 - (x > 50)) + (a % 2 == 0) * .9)
            else:
                brick = kind in ('forge', 'arcane') and ((y - 42) % 12 == 0 or (x + (y - 42) // 12 % 2 * 9) % 18 == 0)
                tiled = kind == 'dunes' and y > 74
                k = abs((x % 10) - 5) + abs((y - 74) % 8 - 4)
                put(p, x, y, GLAZE if tiled else wall, (2 if k > 4 else 4) if tiled else 1 if brick else 3.3 - (x > 80) - (x < 12) * -.6 + (chip(x // 9, y // 6) > .75) * .6)
    for x0, x1 in ((8, 18), (84, 94)):
        beam(p, x0, 44, x1, base, edge if kind != 'arcane' else MARBLE, 0 if kind != 'arcane' else 1)
        beam(p, x0 - 2, base - 6, x1 + 2, base + 1, edge, 0)
    beam(p, 2, 34, 100, 44, {'forge': IRON, 'dunes': OAK, 'jade': LACQUER, 'arcane': GOLD}[kind], 1 if kind != 'arcane' else 0)
    for x0, y0, x1, y1 in ((36, 84, 62, 89), (40, 79, 58, 84)):
        beam(p, x0, y0, x1, y1, WOOD, -1)
        disc(p, x0 + 1, (y0 + y1) / 2 - .5, 2, 2.2, WOOD, 5), disc(p, x1 - 2, (y0 + y1) / 2 - .5, 2, 2.2, WOOD, 4)
    embers(p, 49, 80, 9), embers(p, 49, 88, 13)
    if kind == 'forge':
        slant(p, (12, 33), (20, 22), 4, IRON, 1), disc(p, 86, 29, 5, 4, COPPER, 3), box(p, 82, 25, 91, 27, COPPER[1])
    elif kind == 'dunes':
        for x, r in ((12, 5), (88, 4)):
            disc(p, x, 33 - r, r, r, CLAY, 3), box(p, x - 2, 31 - r * 2, x + 3, 33 - r * 2, CLAY[4]), put(p, x, 30 - r * 2, CLAY, 1)
    elif kind == 'jade':
        candle(p, 9, 33, 6), flask(p, 89, 29, 4, TEAL, 3)
        for i in range(8):
            put(p, 89 + math.sin(i) * 2, 21 - i, WOOD, 2), put(p, 88 + chip(i) * 5, 20 - i, ROSE, 3)
    else:
        candle(p, 9, 33, 9), candle(p, 14, 33, 6), candle(p, 85, 33, 6), candle(p, 90, 33, 9)
    return done(p, base)


# ---------------------------------------------------------------- vallas: tramo, último poste y la que se aleja
def fence(kind, part):
    w, h = {'fence': (POST, 27), 'post': (9, 27), 'side': (9, POST + 3)}[part]
    p = Pix(w, h)
    ramp = dict(picket=LINEN, stone=STONE, iron=EBONY, hedge=LEAF)[kind]
    if part == 'side':
        for y in range(h - 1):
            wide = 4 if kind == 'stone' else 4 if kind == 'hedge' else 1
            for x in range(4 - wide, 5 + wide - (wide == 1)):
                t = 3 - (x > 4) + (x == 4 - wide) * .8
                if kind == 'stone':
                    t = 1 if (y + (x > 4) * 4) % 8 == 0 else t + (chip(y // 8, x > 4) > .6)
                elif kind == 'hedge':
                    t = 2 + 2.4 * chip(x // 2, y // 2, 3) - (x > 5)
                put(p, x, y, ramp, t)
        return p.image()
    if kind == 'stone':
        for y in range(11, 26):
            for x in range(w):
                row, v = (y - 11) // 5, (y - 11) % 5
                i = (x + row % 2 * 6) % 12
                put(p, x, y, ramp, 5 - (v == 4) * 2 if y < 14 else 0 if v == 0 or i == 0 else 2 + (chip(row, (x + row % 2 * 6) // 12 % 2) > .5) + (v == 1))
        if part == 'post':
            beam(p, 0, 6, 9, 26, ramp, 1)
    elif kind == 'hedge':
        for y in range(7, 26):
            for x in range(w):
                edge = 8 + 2 * abs(math.sin(x * math.pi / 12))
                if y >= edge:
                    t = 2.2 + 2.2 * chip(x // 2 % 12, y // 2, 5) + (y < edge + 3) - (y > 21) * 1.3
                    put(p, x, y, ramp, t)
                    if chip(x % POST, y, 9) > .982 and y < 21:
                        put(p, x, y, ROSE, 4)
    elif kind == 'picket':
        for x0 in range(0, w - 3, 6):
            if part == 'fence':
                box(p, x0, 13, x0 + 6, 16, ramp[2]), box(p, x0, 15, x0 + 6, 16, ramp[0]), box(p, x0, 20, x0 + 6, 22, ramp[1])
            for y in range(6, 26):
                for i in range(4):
                    if y - 6 >= abs(i - 1.5) - .5:
                        put(p, x0 + 1 + i, y, ramp, 4 - i * .8 - (y > 22))
    else:
        if part == 'fence':
            for y in (10, 21):
                box(p, 0, y, w, y + 2, ramp[3]), box(p, 0, y + 1, w, y + 2, ramp[1])
        for x0 in range(3, w, 6):
            box(p, x0, 5, x0 + 2, 25, ramp[2]), box(p, x0, 5, x0 + 1, 25, ramp[4])
            put(p, x0, 3, GOLD, 3), put(p, x0, 4, GOLD, 2), put(p, x0 + 1, 4, GOLD, 1)
            if part == 'fence':
                for a in range(6):
                    put(p, x0 + 1 + a, 15 + 2.4 * math.sin(a / 5 * math.pi), ramp, 4)
        if part == 'post':
            box(p, 2, 4, 6, 26, INK), box(p, 3, 4, 5, 26, ramp[3]), disc(p, 4, 3, 2.4, 2.4, GOLD, 2)
    return p.image()


# ---------------------------------------------------------------- muebles
def sofa():
    """Sofá de dos plazas, botonado."""
    p = Pix(92, 56, 5)
    base = 50
    for y in range(3, 34):
        for x in range(8, 84):
            u = (x - 45.5) / 38
            top = 10 - 7 * max(0, 1 - ((abs(u) - .5) / .5) ** 2) ** .5
            if y >= top:
                a, b = (x + y) % 11, (x - y) % 11
                put(p, x, y, GOLD if a == 0 and b == 0 else TIDE, 2 if a == 0 and b == 0 else 3.8 - 1.2 * u - (a == 0 or b == 0) + (y < top + 2) - (y > 28))
    cushion(p, 10, 27, 36, 13, TIDE, 4.2), cushion(p, 45, 27, 36, 13, TIDE, 3.9)
    cushion(p, 14, 15, 17, 15, GOLD, 2), cushion(p, 60, 15, 17, 15, ROSE, 3)
    for side, x0 in enumerate((2, 78)):
        for y in range(18, 46):
            for x in range(x0, x0 + 12):
                u = (x - x0 - 5.5) / 6
                if y > 23 or u * u + ((y - 24) / 6) ** 2 <= 1:
                    put(p, x, y, TIDE, 4.2 - 1.6 * max(0, u) - side * .8 - (y > 41))
        disc(p, x0 + 5.5, 24, 3.6, 3.6, TIDE, 2), p.dot(x0 + 5, 24, GOLD[2])
    for x in range(13, 79):
        for y in range(38, 46):
            put(p, x, y, TIDE, 3 - (y > 43) - (x > 70) - (y == 38) * 2)
    for x in range(4, 90, 3):
        p.dot(x, 45, GOLD[2])
    for x in (4, 82):
        leg(p, x, 45, base, OAK, 5)
    return done(p, base)


def piano():
    """Piano de pared con velas y partitura."""
    p = Pix(84, 76, 6)
    base = 70
    beam(p, 4, 6, 80, 40, EBONY, 0)
    for x0, x1 in ((9, 40), (44, 75)):
        panel(p, x0, 13, x1, 35, EBONY, False)
        for i in range(x0 + 4, x1 - 4):
            put(p, i, 24 + 5 * math.sin((i - x0) * .42), GOLD, 2), put(p, i, 24 - 5 * math.sin((i - x0) * .42), GOLD, 1)
    beam(p, 2, 2, 82, 8, EBONY, 1)
    for y in range(40, 50):                                                              # teclado
        for x in range(7, 77):
            black = (x - 7) % 14 in (3, 4, 7, 8, 11) and y < 46
            put(p, x, y, EBONY if black else LINEN, 1 if black else 4 - ((x - 7) % 4 == 0) * 2 - (y > 47))
    beam(p, 2, 49, 82, 55, EBONY, 1)
    for x in (4, 74):
        leg(p, x, 54, base, EBONY, 6)
    for y in range(55, base - 3):
        for x in range(12, 72):
            put(p, x, y, EBONY, 1 + (x % 20 == 0))
    for x in (38, 44):
        box(p, x, base - 5, x + 3, base - 1, GOLD[2])
    for y in range(25, 40):
        for x in range(33, 51):
            put(p, x, y, PAPER, 1 if (y % 4 == 0 and 35 < x < 49 and x != 42) or x == 42 else 4 - (x > 42))
    for x in (7, 75):
        curve(p, ((x, 30), (x + (3 if x < 40 else -3), 33)), GOLD, 1, 2), candle(p, x + (1 if x < 40 else -4), 29, 6)
    return done(p, base)


def harp():
    p = Pix(50, 76, 7)
    base = 70
    for i in range(9):
        x = 14 + i * 3
        p.line((x, 12 + abs(i - 3) * 1.2), (x, 60 - i * 5.2), LINEN[3 if i % 2 else 4])
    curve(p, ((9, 8), (16, 13), (25, 12), (33, 6), (41, 10)), GOLD, 2, 2)
    curve(p, ((40, 10), (38, 24), (28, 46), (12, 64)), GOLD, 3, 2)
    curve(p, ((9, 8), (9, 64)), GOLD, 2, 2)
    for y in range(14, 60, 7):
        disc(p, 9, y, 3.2, 1.6, GOLD, 3)
    disc(p, 9, 5, 3.6, 3.6, GOLD, 3), disc(p, 42, 9, 3, 3, GOLD, 2)
    beam(p, 3, 63, 26, base, OAK, 1)
    return done(p, base)


def wardrobe():
    """Ropero con espejo."""
    p = Pix(62, 96, 8)
    base = 90
    beam(p, 4, 10, 58, 86, OAK, 0)
    for x in range(1, 61):
        top = 7 - 5 * max(0, 1 - ((x - 30.5) / 18) ** 2) ** .5
        for y in range(int(top), 13):
            put(p, x, y, OAK, 5 - (y > top + 1) - (y > 9) * 2 - (x > 44))
    disc(p, 30.5, 7, 3.4, 3, GOLD, 2)
    panel(p, 8, 15, 31, 68), panel(p, 31, 15, 54, 68)
    for y in range(20, 63):
        for x in range(12, 27):
            put(p, x, y, TEAL, 2 + ((x + y) % 17 < 4) * 1.5 + (x < 15) - (y > 50))
            put(p, x + 23, y, OAK, 3 - ((x + 23) % 4 == 0) * 2)
    for x in (28, 32):
        box(p, x, 40, x + 2, 46, GOLD[2])
    panel(p, 8, 70, 31, 82), panel(p, 31, 70, 54, 82)
    beam(p, 2, 83, 60, base, OAK, 1)
    return done(p, base)


def clock_tall():
    """Reloj de pie."""
    p = Pix(32, 98, 9)
    base = 92
    for x in range(2, 30):
        top = 8 - 6 * max(0, 1 - ((x - 15.5) / 14) ** 2) ** .5
        for y in range(int(top), 34):
            put(p, x, y, OAK, 4 - (x > 24) - (y > top + 2) - (min(x - 2, 29 - x) == 0) * 2)
    for y in range(8, 32):
        for x in range(4, 28):
            d = math.hypot(x - 15.5, y - 20)
            if d < 10.6:
                put(p, x, y, GOLD if d > 9 else LINEN, 2 if d > 9 else 3 - (x + y > 40) - (d > 7.4 and int(math.atan2(y - 20, x - 15.5) * 6 / math.pi * 2 + 24) % 2 == 0) * 3)
    p.line((15, 20), (15, 14), INK), p.line((15, 20), (20, 22), INK), p.dot(15, 20, GOLD[3])
    beam(p, 6, 33, 26, 76, OAK, 0), box(p, 9, 37, 23, 72, DARK[0])
    for x in (12, 19):
        p.line((x, 37), (x, 50 + x % 5), GOLD[1]), box(p, x - 1, 50 + x % 5, x + 2, 59 + x % 5, GOLD[2]), box(p, x - 1, 50 + x % 5, x, 59 + x % 5, GOLD[3])
    p.line((15, 37), (16, 62), GOLD[2]), disc(p, 16, 65, 4, 4, GOLD, 2)
    beam(p, 2, 75, 30, base, OAK, 1), panel(p, 6, 78, 26, 89, OAK, False)
    return done(p, base)


def cauldron():
    """Caldero de alquimia sobre brasas."""
    p = Pix(52, 52, 10)
    base = 46
    embers(p, 26, 44, 13)
    for x in (10, 38):
        beam(p, x, 36, x + 4, base + 1, IRON, 0)
    for y in range(14, 42):
        for x in range(4, 49):
            u, v = (x - 26) / 21, (y - 26) / 15.5
            if u * u + v * v <= 1:
                put(p, x, y, IRON, 3 - 1.8 * u - v * .9 + (u * u + v * v > .88) * -1.4 + (math.hypot(u + .45, v + .1) < .18) * 1.6)
    for y in range(8, 20):
        for x in range(4, 49):
            d = math.hypot((x - 26) / 21, (y - 14) / 5.6)
            if d <= 1:
                put(p, x, y, IRON if d > .84 else LEAF, (4 - (x > 30)) if d > .84 else 2.5 + 1.6 * math.sin(x * .5 + y) + (d < .3))
    for x, y, r in ((18, 11, 3), (31, 13, 4), (25, 8, 2), (37, 5, 2)):
        disc(p, x, y, r, r, LEAF, 4), p.dot(x - 1, y - 1, LINEN[4])
    return done(p, base)


def potion_shelf():
    p = Pix(56, 86, 12)
    base = 80
    beam(p, 3, 4, 53, 78, OAK, 0), box(p, 7, 8, 49, 74, DARK[1])
    for i, y in enumerate((24, 41, 58)):
        for k in range(5):
            ramp = (TEAL, ROSE, VIOLET, LEAF, FIRE)[int(chip(i, k, 4) * 5)]
            flask(p, 12 + k * 8, y - 4, 3 + (chip(k, i) > .5), ramp, 2 + int(chip(i, k) * 4))
        beam(p, 6, y, 50, y + 4, OAK, 1)
    book_row(p, 9, 47, 73, 10, 3)
    beam(p, 1, 1, 55, 7, OAK, 1), beam(p, 2, 75, 54, base, OAK, 0)
    for i in range(16):
        put(p, 8 + math.sin(i) * 2, 6 + i, LEAF, 3 + i % 2), put(p, 46 + math.cos(i) * 2, 5 + i * .8, LEAF, 2 + i % 3)
    return done(p, base)


def tea_table():
    """Mesita baja con juego de té y cojines."""
    p = Pix(84, 44, 13)
    base = 38
    cushion(p, 2, 20, 20, 13, ROSE, 3.2), cushion(p, 62, 20, 20, 13, TEAL, 3)
    for y in range(4, 26):
        for x in range(16, 69):
            d = ((x - 42) / 26) ** 2 + ((y - 14) / 9.5) ** 2
            if d <= 1:
                put(p, x, y, LACQUER, 4 - (d > .8) * 2 - (x > 54) + (.62 < d < .7))
    for x in (22, 56):
        leg(p, x, 22, base, LACQUER, 5)
    for x in range(18, 67):
        y = 14 + 9.5 * math.sqrt(max(0, 1 - ((x - 42) / 26) ** 2))
        for j in range(4):
            put(p, x, y + j, LACQUER, 2 - (j > 1) - (x > 52))
    disc(p, 42, 11, 6, 5, CHINA, 3), box(p, 40, 4, 44, 6, CHINA[2]), p.dot(41, 3, GOLD[3]), curve(p, ((48, 11), (52, 8)), CHINA, 1, 3), curve(p, ((36, 8), (33, 11), (36, 14)), CHINA, 0, 2)
    for x, y in ((28, 14), (54, 17)):
        disc(p, x, y, 3.4, 2.6, CHINA, 3), put(p, x, y - 1, LEAF, 3), put(p, x + 1, y - 1, LEAF, 2)
    for x in range(36, 48):
        put(p, x, 12, TIDE, 3 if x % 3 else 1)
    return done(p, base)


def vase():
    """Jarrón de porcelana remendado, con ramas en flor."""
    p = Pix(44, 78, 14)
    base = 72
    curve(p, ((22, 42), (19, 30), (24, 18), (20, 8)), WOOD, 1, 2), curve(p, ((21, 30), (12, 22), (9, 12)), WOOD, 0, 3), curve(p, ((23, 22), (33, 14), (36, 6)), WOOD, 0, 2)
    for i in range(34):
        k, q = chip(i, 2), chip(i, 5)
        a, b = ((20 + 3 * math.sin(q * 6), 8 + q * 26), (21 - 12 * q, 30 - 18 * q), (23 + 13 * q, 22 - 16 * q))[int(k * 3)]
        disc(p, a + chip(i, 7) * 6 - 3, b + chip(i, 8) * 6 - 3, 1.8, 1.6, ROSE, 3 + 1.4 * chip(i, 9))
    for y in range(40, base):
        v = (y - 40) / (base - 40)
        half = 6 + 8 * math.sin(min(1, max(0, v - .08) * 1.25) * math.pi) ** .8 if v > .08 else 7
        for x in range(int(22 - half), int(22 + half) + 1):
            u = (x - 22) / (half + .5)
            blue = .3 < v < .78 and math.sin(x * .7 + math.sin(y * .5) * 2) * math.cos(y * .55) > .35
            put(p, x, y, TIDE if blue else CHINA, 3.5 - 1.6 * u - (abs(u) > .92) * 1.4 - (v > .95))
    x = 15.
    for y in range(50, 70):
        p.dot(x, y, GOLD[2]), p.dot(x + 1, y, GOLD[1])
        x += chip(y, 3) * 1.8 - .5
    return done(p, base)


def bust():
    """Busto de mármol sin nombre, sobre columna."""
    p = Pix(36, 84, 15)
    base = 78
    for y in range(4, 42):
        for x in range(4, 33):
            face = math.hypot((x - 18) / 7.5, (y - 14) / 10)
            hair = math.hypot((x - 18) / 9.5, (y - 11) / 9.5) < 1 and (y < 11 or abs(x - 18) > 6.5)
            neck = 22 <= y < 30 and abs(x - 18) < 4
            chest = y >= 28 and abs(x - 18) < 5 + 9 * math.sqrt(min(1, (y - 27) / 9)) and y < 42
            if hair or face < 1 or neck or chest:
                u = (x - 18) / 10
                t = 4 - 1.6 * u - (neck and y < 25) * 1.5 - (hair and (x * 2 + y) % 5 == 0) * 1.5 - (chest and (x + y * 2) % 9 == 0)
                put(p, x, y, MARBLE, max(1, t))
    for x in (15, 21):
        box(p, x - 1, 13, x + 2, 14, MARBLE[1]), p.dot(x, 15, MARBLE[2])
    for y in range(14, 19):
        put(p, 19, y, MARBLE, 2)
    box(p, 16, 21, 21, 22, MARBLE[1])
    y = 6.
    for x in range(20, 27):
        p.dot(x, y, GOLD[2]), p.dot(x, y + 1, GOLD[1])
        y += chip(x) * 3
    beam(p, 5, 42, 32, 48, MARBLE, 1)
    for y in range(48, 72):
        for x in range(8, 29):
            put(p, x, y, MARBLE, 4 - (x - 8) / 9 - ((x - 8) % 4 == 3) * 1.3)
    beam(p, 4, 71, 33, base, MARBLE, 1)
    return done(p, base)


def pet_bed():
    """Cesta con cojín para la mascota."""
    p = Pix(46, 30, 16)
    base = 24
    for y in range(4, 25):
        for x in range(2, 44):
            d = math.hypot((x - 23) / 20.5, (y - 14) / 10)
            if d <= 1:
                weave = ((x // 3) + (y // 2)) % 2
                front = y > 14
                put(p, x, y, CLAY if d > .76 or front and d > .68 else ROSE, 3 + weave - (x > 32) - (y > 21) if d > .76 or front and d > .68 else 3.6 - math.hypot((x - 21) / 16, (y - 11) / 8) * 1.3)
    for i, (x, y) in enumerate(((20, 11), (24, 10), (28, 11), (24, 14))):
        disc(p, x, y, 1.6 + (i == 3) * 1.4, 1.5 + (i == 3), LINEN, 3)
    return done(p, base)


def floor_lamp():
    p = Pix(34, 84, 17)
    base = 78
    for y in range(4, 28):
        half = 8 + (y - 4) * .33
        for x in range(int(17 - half), int(17 + half) + 1):
            u = (x - 17) / half
            put(p, x, y, GLASS, 3.6 - abs(u) * 1.7 - (int((u + 1) * 4) != int((u + 1 + 1.1 / half) * 4)) * 1.6 + (y > 18) * .5)
    beam(p, 8, 2, 27, 5, GOLD, 0), beam(p, 1, 27, 33, 31, GOLD, 0)
    for x in range(3, 32, 3):
        p.line((x, 31), (x, 34), GOLD[1 + x % 2])
    box(p, 16, 31, 19, base - 4, INK), box(p, 16, 31, 18, base - 4, GOLD[1]), box(p, 16, 31, 17, base - 4, GOLD[3])
    disc(p, 17, 50, 3, 3, GOLD, 2), disc(p, 17, base - 2, 9, 3, GOLD, 2), disc(p, 17, base - 4, 5, 2, GOLD, 3)
    return done(p, base)


def bonsai():
    p = Pix(52, 62, 18)
    base = 56
    curve(p, ((25, 42), (22, 34), (30, 27), (24, 18)), WOOD, 2, 3), curve(p, ((28, 28), (39, 23)), WOOD, 1, 2), curve(p, ((23, 35), (12, 30)), WOOD, 1, 3)
    for cx, cy, rx, ry in ((25, 13, 15, 9), (41, 21, 10, 6), (11, 28, 10, 6)):
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx), int(cx + rx) + 1):
                u, v = (x - cx) / rx, (y - cy) / ry
                if u * u + v * v + chip(x // 2, y // 2) * .3 < 1.1:
                    put(p, x, y, LEAF, 3.2 - 1.2 * v - .8 * u + 1.2 * (chip(x // 2, y // 2, 6) > .65) - .8 * (chip(x // 2, y // 2, 8) > .7))
    for y in range(42, 52):
        half = 15 - (y - 42) * .4
        for x in range(int(25 - half), int(25 + half) + 1):
            put(p, x, y, TIDE, 5 - (y > 43) * 2 - (x > 32) - (y > 49))
    for x in range(12, 39):
        put(p, x, 41, LEAF, 2 + x % 2)
    beam(p, 6, 51, 45, base, OAK, 0)
    return done(p, base)


def kegs():
    """Tres toneles con su grifo."""
    p = Pix(72, 64, 19)
    base = 58
    for cx, cy in ((36, 17), (20, 41), (52, 41)):
        for y in range(cy - 16, cy + 17):
            for x in range(cx - 16, cx + 17):
                d = math.hypot(x - cx, y - cy)
                if d < 15.8:
                    iron = 11.8 < d < 13.6
                    put(p, x, y, IRON if iron else OAK, (4 - (x > cx) * 1.5) if iron else 0 if d > 15 else 3 - ((x - cx + 40) % 6 == 0) * 2 + (chip((x - cx + 40) // 6, cx) > .6) - (x > cx + 7))
        box(p, cx - 1, cy + 3, cx + 2, cy + 8, GOLD[1]), box(p, cx - 3, cy + 2, cx + 4, cy + 4, GOLD[2]), p.dot(cx, cy + 9, FIRE[3])
    for x in (4, 32, 60):
        slant(p, (x, base - 1), (x + 8, base - 1), 5, OAK)
    return done(p, base)


def screen():
    """Biombo pintado de cuatro hojas."""
    p = Pix(86, 72, 20)
    base = 66
    for k in range(4):
        x0, sk = 3 + k * 20, (0, 4, 0, 4)[k]
        for x in range(x0, x0 + 20):
            lean = int((x - x0) / 20 * 4) if k % 2 == 0 else 4 - int((x - x0) / 20 * 4)
            for y in range(4 + lean, base - 4 + lean):
                e = min(x - x0, x0 + 19 - x, y - 4 - lean, base - 5 + lean - y)
                hill = 44 + 6 * math.sin(x * .09) + 3 * math.sin(x * .23)
                sun = math.hypot(x - 62, y - 20)
                if e < 2:
                    put(p, x, y, LACQUER, 3 - (e == 1) - (k % 2))
                elif sun < 7:
                    put(p, x, y, FIRE, 2 + (sun < 5))
                else:
                    put(p, x, y, TIDE if y > hill else PAPER, (2 + (y > hill + 7) + (int(y - hill) % 5 == 0)) if y > hill else 3.4 - (k % 2) * .7)
    for a, b in ((14, 26), (20, 20), (28, 28)):
        for s in (-1, 1):
            curve(p, ((a, b), (a + s * 3, b - 2), (a + s * 5, b - 1)), EBONY, 0, 2)
    return done(p, base)


# ---------------------------------------------------------------- en la pared
def framed(w, h, frame, art):
    """Marco y dentro lo que pinte `art(u, v, x, y)`, que devuelve rampa y tono."""
    p = Pix(w + 10, h + 16, 21)
    beam(p, 2, 4, w + 8, h + 10, frame, 1)
    for y in range(h):
        for x in range(w):
            ramp, t = art(x / w, y / h, x, y)
            put(p, x + 5, y + 7, ramp, t - (min(x, y) < 1) * 1.5)
    for x, y in ((4, 6), (w + 5, 6), (4, h + 7), (w + 5, h + 7)):
        disc(p, x, y, 2, 2, GOLD, 2)
    return done(p, h + 10)


def wall_portrait():
    """El retrato de quien fundó la ciudad; la cara se ha borrado."""
    def art(u, v, x, y):
        cx, face = .5, math.hypot((u - .5) / .17, (v - .36) / .2)
        if face < 1:
            return LINEN, 3.4 - (u > .55) * 1.2 - (chip(x // 2, y) > .75)
        if math.hypot((u - .5) / .25, (v - .33) / .27) < 1:
            return WOOD, 2 + (x % 3 == 0)
        if v > .58 and abs(u - .5) < .12 + (v - .55) * 1.1:
            return (GOLD, 2) if abs(u - .5) < .05 else (WINE, 3 - (u > .6) - (x % 5 == 0))
        return NIGHT, 1 + (1 - math.hypot(u - .4, v - .4)) * 1.6
    return framed(30, 36, GOLD, art)


def wall_marine():
    """Marina: el Arrecife antes de hundirse."""
    def art(u, v, x, y):
        if math.hypot((u - .7), (v - .3) * .7) < .1:
            return GOLD, 3
        if v < .5:
            return ROSE if v > .3 else PLUM, 3 + v * 2
        return TIDE, 2 + 1.5 * math.sin(x * .5 + y * 1.3) * (v - .3) + (abs(u - .7) < .1 and y % 2 == 0) * 2
    p = framed(50, 30, OAK, art).copy()
    px = p.load()
    for j in range(12):                                                                  # barco
        for i in range(j + 1):
            px[18 + i // 2 + 1, 10 + j] = (*LINEN[4 - (i > j / 2)], 255)
    for i in range(-5, 8):
        for j in range(3 - abs(i) // 4):
            px[20 + i, 23 + j] = (*WOOD[2 + (j == 0)], 255)
    return p


def wall_clock():
    """Cuco."""
    p = Pix(36, 52, 23)
    for y in range(4, 32):
        for x in range(4, 33):
            d = abs(x - 18)
            if y > 4 + d * .75 and d < 12 or abs(y - 5 - d * .75) < 2.4 and d < 15:
                roof = abs(y - 5 - d * .75) < 2.4
                put(p, x, y, CAP if roof else OAK, 3 - (x > 18) if roof else 3 - (x % 5 == 0) - (x > 25))
    for y in range(14, 31):
        for x in range(9, 28):
            d = math.hypot(x - 18, y - 22)
            if d < 7:
                put(p, x, y, GOLD if d > 5.6 else LINEN, 2 if d > 5.6 else 4 - (x + y > 43))
    p.line((18, 22), (18, 18), INK), p.line((18, 22), (21, 23), INK)
    for i in range(10):
        put(p, 6 + chip(i) * 5, 30 + chip(i, 2) * 4, LEAF, 2 + 2 * chip(i, 3)), put(p, 26 + chip(i) * 5, 30 + chip(i, 4) * 4, LEAF, 2 + 2 * chip(i, 5))
    for x, y in ((13, 42), (23, 45)):
        p.line((x, 32), (x, y), GOLD[1]), box(p, x - 1, y, x + 2, y + 6, WOOD[2]), box(p, x - 1, y, x, y + 6, WOOD[4])
    return done(p, 46)


def wall_tapestry():
    """Tapiz del árbol del mundo."""
    p = Pix(58, 62, 24)
    beam(p, 1, 2, 57, 7, OAK, 1), disc(p, 2, 4, 3, 3, GOLD, 2), disc(p, 55, 4, 3, 3, GOLD, 2)
    for y in range(7, 54):
        for x in range(5, 53):
            e = min(x - 5, 52 - x, y - 7, 53 - y)
            crown = math.hypot((x - 29) / 17, (y - 22) / 11)
            trunk = abs(x - 29 - math.sin(y * .3)) < 2 + max(0, y - 38) * .5 and y > 24
            ramp, t = (GOLD, 1 + (x + y) % 2) if e in (1, 4) else (TEAL, 2) if e < 4 else (GOLD, 2) if trunk else (LEAF, 2 + 2.4 * chip(x // 2, y // 2)) if crown < 1 else (PLUM, 1 + (y > 42))
            if ramp is LEAF and chip(x // 2, y // 2, 8) > .88:
                ramp, t = FIRE, 3
            put(p, x, y, ramp, t - ((x + y) % 2 == 0) * .4 + .5 * math.cos(x * .5))
    for x in range(5, 53, 2):
        p.line((x, 54), (x, 57), GOLD[1 + x // 2 % 2])
    return done(p, 56)


def wall_shelf():
    """Balda con plantas colgantes y libros."""
    p = Pix(64, 50, 25)
    book_row(p, 16, 42, 21, 13, 11)
    flask(p, 50, 17, 4, VIOLET, 4), disc(p, 9, 17, 5, 4, CLAY, 3)
    for i in range(60):
        q = chip(i, 1)
        put(p, 9 + (chip(i, 2) - .5) * 14, 13 - 6 * chip(i, 3) + q * 3, LEAF, 1 + 3 * chip(i, 4))
    for x, n in ((5, 18), (12, 12), (56, 15)):
        for i in range(n):
            for o in (0, 1):
                put(p, x + math.sin(i * .8) * 1.6 + o, 18 + i, LEAF, 4 - o - (i % 3 == 0))
    beam(p, 1, 22, 63, 28, OAK, 1)
    for x in (8, 50):
        slant(p, (x + 2, 28), (x + 2, 38), 5, OAK)
    for x in (22, 30, 38):
        p.line((x, 28), (x, 32), IRON[2]), disc(p, x, 35, 3, 3, (COPPER, LINEN, COPPER)[x // 8 % 3], 3)
    return done(p, 44)


def wall_swords():
    """Escudo con dos espadas cruzadas."""
    p = Pix(56, 54, 26)
    for s in (-1, 1):
        for i in range(46):
            x, y = 28 - s * (22 - i * .92), 5 + i * .9
            for o in range(-1, 2):
                put(p, x + o, y, IRON if i < 34 else WOOD, 5 - (o > 0) * 2 if i < 34 else 2)
            if 33 < i < 37:
                for q in range(-5, 6):
                    put(p, x + q * .7, y + s * q * .7, GOLD, 2)
        disc(p, 28 + s * 21, 47, 2, 2, GOLD, 2)
    for y in range(12, 46):
        for x in range(13, 44):
            u, v = abs(x - 28) / 14, (y - 12) / 33
            edge = 1 if v < .45 else max(0, 1 - ((v - .45) / .55) ** 1.8)
            if u <= edge:
                rim = u > edge - .2 or v < .07
                sun = math.hypot(x - 28, y - 25)
                put(p, x, y, GOLD if rim or sun < 5 or (sun < 9 and int(math.atan2(y - 25, x - 28) * 8 / math.pi + 16) % 2 == 0) else WINE, (2 - (x > 28)) if rim else 3 if sun < 5 else 2 if sun < 9 and int(math.atan2(y - 25, x - 28) * 8 / math.pi + 16) % 2 == 0 else 3 - (x > 28))
    return done(p, 48)


def wall_mirror():
    """Espejo de sol."""
    p = Pix(50, 56, 27)
    for y in range(2, 50):
        for x in range(1, 49):
            d, a = math.hypot(x - 24.5, y - 25.5), math.atan2(y - 25.5, x - 24.5)
            ray = 15 + 8 * abs(((a / math.tau * 14) % 1) - .5) * 2
            if d < 12:
                put(p, x, y, TEAL, 3 + ((x + y) % 19 < 5) * 1.6 - (d > 10) - (x + y > 62))
            elif d < 15:
                put(p, x, y, GOLD, 3 - (x + y > 52) - (d > 14) * 1.2)
            elif d < ray:
                put(p, x, y, GOLD, 2 - (x + y > 54))
    return done(p, 50)


# ---------------------------------------------------------------- el prado
def rose_arch():
    """Arco de rosas: se pasa por debajo."""
    p = Pix(84, 92, 28)
    base = 86
    for s in (0, 1):
        x = 6 if s == 0 else 66
        for k in (0, 9):
            beam(p, x + k, 30, x + k + 4, base, LINEN, -1 + (k == 0))
        for y in range(36, base - 4, 9):
            slant(p, (x + 2, y), (x + 11, y + 7), 2, LINEN), slant(p, (x + 11, y), (x + 2, y + 7), 2, LINEN)
    for i in range(60):
        a = math.pi + math.pi * i / 59
        for r in (28, 35):
            put(p, 41.5 + r * math.cos(a), 33 + r * .82 * math.sin(a), LINEN, 3), put(p, 41.5 + r * math.cos(a) + 1, 33 + r * .82 * math.sin(a) + 1, LINEN, 1)
    for i in range(1100):
        q = chip(i, 1)
        if q < .62:
            a = math.pi + math.pi * q / .62
            r = 31 + chip(i, 2) * 13 - 6
            x, y = 41.5 + r * math.cos(a), 33 + r * .82 * math.sin(a)
        else:
            x, y = (12 if chip(i, 3) < .5 else 72) + chip(i, 4) * 15 - 7, 32 + chip(i, 5) ** 1.5 * 50
        put(p, x, y, LEAF, 1 + 3.6 * chip(i, 6)), put(p, x + 1, y, LEAF, 1 + 2.6 * chip(i, 6))
        if chip(i, 7) > .92:
            disc(p, x, y, 2.3, 2.1, ROSE if chip(i, 8) > .4 else CAP, 3), p.dot(x, y, GOLD[3])
    return done(p, base)


def swing():
    """Columpio de jardín."""
    p = Pix(78, 78, 29)
    base = 72
    for s in (-1, 1):
        slant(p, (39 + s * 27, 8), (39 + s * 34, base - 1), 5, WOOD, 1), slant(p, (39 + s * 27, 8), (39 + s * 24, base - 6), 4, WOOD)
    beam(p, 6, 5, 72, 12, WOOD, 1)
    for x in (24, 54):
        for y in range(12, 46):
            put(p, x, y, GOLD, 1 + (y % 3 == 0))
    for y in range(32, 46):
        for x in range(20, 59):
            if (x - 20) % 6 < 4 or y in (33, 34, 43, 44):
                put(p, x, y, WOOD, 4 - (x > 48) - ((x - 20) % 6 == 3))
    beam(p, 18, 45, 61, 52, WOOD, 1)
    cushion(p, 22, 34, 15, 12, ROSE, 3.2), cushion(p, 42, 34, 15, 12, TEAL, 3)
    for i in range(70):
        x = 6 + chip(i, 1) * 66
        put(p, x, 4 + chip(i, 2) * 7, LEAF, 1 + 4 * chip(i, 3))
        if chip(i, 4) > .85:
            disc(p, x, 6 + chip(i, 2) * 5, 1.7, 1.6, VIOLET, 4)
    return done(p, base)


def scarecrow():
    p = Pix(58, 74, 30)
    base = 68
    beam(p, 27, 24, 31, base, WOOD, 0), beam(p, 5, 29, 53, 33, WOOD, 0)
    for y in range(26, 52):
        for x in range(8, 51):
            body = abs(x - 29) < 9 + (y - 26) * .12 and y < 50 - 3 * (x % 5 == 0)
            arm = 26 <= y < 36 + (x % 4 == 0) * 2 and abs(x - 29) < 20
            if body or arm:
                put(p, x, y, TIDE if (x // 4 + y // 4) % 2 else WINE, 3 - (x > 34) - (arm and not body and y > 33))
    for s in (-1, 1):
        for i in range(8):
            p.line((29 + s * 20, 31), (29 + s * (24 + chip(i) * 4), 27 + i * 1.4), GOLD[2 - i % 2])
    for i in range(12):
        p.line((22 + i * 1.2, 49), (21 + i * 1.3, 53 + chip(i) * 4), GOLD[1 + i % 2])
    disc(p, 29, 17, 9, 9, PAPER, 3)
    for x in (25, 32):
        box(p, x, 15, x + 2, 18, INK)
    for x in range(24, 35):
        p.dot(x, 21 + abs(x - 29) * -.3, INK) if x % 2 else None
    for x in range(14, 45):
        for j in range(3):
            put(p, x, 9 + j + abs(x - 29) * .12, GOLD, 2 - (j > 0) - (x > 36))
    for y in range(0, 10):
        for x in range(int(29 - 2 - y * .75), int(29 + 3 + y * .75)):
            put(p, x + (y < 4), y, GOLD, 2 - (x > 32) + (x % 4 == 0) - (y == 7) * 2)
    disc(p, 48, 24, 4, 3.4, EBONY, 3), disc(p, 45, 21, 2.6, 2.4, EBONY, 3), p.dot(44, 20, LINEN[4]), p.dot(42, 21, GOLD[2]), slant(p, (50, 25), (55, 28), 2, EBONY)
    return done(p, base)


def bird_bath():
    p = Pix(50, 56, 32)
    base = 50
    beam(p, 15, 43, 35, base, STONE, 1)
    for y in range(20, 44):
        half = 4 + 2.4 * abs(math.sin(y * .28))
        for x in range(int(25 - half), int(25 + half) + 1):
            put(p, x, y, STONE, 4 - (x - 20) / 4)
    for y in range(6, 25):
        for x in range(3, 48):
            d, e = math.hypot((x - 25) / 21, (y - 13) / 6.4), math.hypot((x - 25) / 21, (y - 12) / 12)
            if d <= 1:
                put(p, x, y, STONE if d > .84 else TEAL, (5 - (x > 30)) if d > .84 else 3 + (int(d * 8 + 1) % 3 == 0) - (x > 32))
            elif e <= 1 and y > 12:
                put(p, x, y, STONE, 3 - (x - 20) / 12 - (y > 20))
    for x, y, f in ((9, 5, 1), (40, 7, -1)):
        disc(p, x, y, 4.4, 3, TIDE, 3.5), disc(p, x + f * 3, y - 3, 2.5, 2.3, TIDE, 4), p.dot(x + f * 4, y - 4, INK), p.dot(x + f * 6, y - 3, GOLD[2]), slant(p, (x - f * 3, y), (x - f * 8, y - 1), 2, TIDE), disc(p, x + f, y + 1, 2, 1.5, FIRE, 3)
    return done(p, base)


def stone_lantern():
    """Farol de piedra con su musgo."""
    p = Pix(40, 64, 33)
    base = 58
    beam(p, 8, 50, 32, base, STONE, 1)
    for y in range(34, 51):
        for x in range(16, 25):
            put(p, x, y, STONE, 4 - (x - 16) / 4)
    beam(p, 9, 29, 31, 35, STONE, 1), beam(p, 11, 16, 29, 30, STONE, 0)
    for y in range(19, 27):
        for x in range(15, 26):
            put(p, x, y, GLASS, 4 - abs(x - 20) // 2 - (x in (20,)) * 3)
    for x in range(2, 38):
        d = abs(x - 20) / 18
        for y in range(int(6 + 7 * d ** .6), int(17 - 3 * d ** 4) + 1):
            put(p, x, y, STONE, 4 - (x > 24) - (y > 14) - (y < 7 + 7 * d ** .6) * -1)
    disc(p, 20, 4, 3, 4, STONE, 4)
    for i in range(40):
        put(p, 4 + chip(i, 1) * 20, 8 + chip(i, 2) * 6, LEAF, 1 + 3 * chip(i, 3)) if chip(i, 5) > .4 else put(p, 9 + chip(i, 1) * 22, base - 2 + chip(i, 2) * 3, LEAF, 1 + 3 * chip(i, 3))
    return done(p, base)


def dovecote():
    """Palomar en su poste."""
    p = Pix(48, 90, 34)
    base = 84
    beam(p, 21, 44, 28, base, WOOD, 1), slant(p, (15, 48), (23, 60), 4, WOOD), slant(p, (34, 48), (26, 60), 4, WOOD)
    beam(p, 8, 22, 41, 46, LINEN, -1)
    for x, y in ((17, 30), (31, 30), (24, 39)):
        disc(p, x, y, 3.6, 3.8, DARK, 1), box(p, x - 4, y + 4, x + 5, y + 6, WOOD[3])
    for y in range(4, 25):
        half = (y - 4) * .95 + 1
        for x in range(int(24.5 - half), int(24.5 + half) + 1):
            put(p, x, y, CAP, 4 - (x - 24.5 + half) / half * 1.2 - (y % 5 == 0) * 1.6 - ((x + y // 5 * 3) % 6 == 0))
    beam(p, 5, 45, 44, 49, WOOD, 1), disc(p, 24.5, 3, 2.4, 2.4, GOLD, 2)
    for x, y, f in ((38, 19, 1), (10, 43, -1)):
        disc(p, x, y - 2, 4, 2.8, SNOW, 3), disc(p, x + f * 3, y - 5, 2.1, 2, SNOW, 4), p.dot(x + f * 4, y - 5, INK), p.dot(x + f * 6, y - 5, FIRE[2]), slant(p, (x - f * 3, y - 2), (x - f * 7, y), 2, SNOW)
    return done(p, base)


def totem():
    """Tótem con las tres caras de los primeros guardianes."""
    p = Pix(56, 100, 35)
    base = 94
    for k, (y0, ramp) in enumerate(((66, TIDE), (40, CAP), (14, LEAF))):
        for y in range(y0, y0 + 27):
            for x in range(14, 42):
                u = (x - 27.5) / 14
                put(p, x, y, WOOD, 4 - 1.7 * max(0, u) - (abs(u) > .93) * 2 - ((y - y0) < 2) * 2 + (x % 7 == 0) * -.7)
        for s in (-1, 1):
            cx = 27.5 + s * 6
            disc(p, cx, y0 + 9, 4.2, 3.8, ramp, 3), disc(p, cx, y0 + 9, 2, 2, LINEN, 4), p.dot(cx, y0 + 9, INK)
            slant(p, (cx - s * 4, y0 + 5), (cx + s * 5, y0 + 2), 3, ramp, 1)
        if k == 0:
            box(p, 20, y0 + 17, 36, y0 + 23, DARK[0])
            for x in range(21, 36, 3):
                box(p, x, y0 + 17, x + 2, y0 + 20, LINEN[4]), box(p, x + 1, y0 + 21, x + 2, y0 + 23, LINEN[3])
        elif k == 1:
            for j in range(9):
                for i in range(-4 + j // 2, 5 - j // 2):
                    put(p, 27.5 + i, y0 + 12 + j, GOLD, 3 - (i > 0) - (j > 6))
        else:
            box(p, 23, y0 + 19, 33, y0 + 21, DARK[0]), disc(p, 27.5, y0 + 15, 3, 2, ramp, 2)
    for s in (-1, 1):                                                                    # alas
        for i in range(5):
            slant(p, (27.5 + s * 14, 46 + i * 2), (27.5 + s * 26, 40 + i * 5), 4, (CAP, GOLD)[i % 2])
        slant(p, (27.5 + s * 9, 15), (27.5 + s * 15, 2), 5, LINEN, 1)
    for i in range(30):
        put(p, 14 + chip(i, 1) * 27, base - 3 + chip(i, 2) * 4, LEAF, 1 + 3 * chip(i, 3))
    return done(p, base)


def koi_pond():
    """Estanque con orilla de piedra, nenúfares y peces."""
    p = Pix(104, 62, 36)
    base = 56
    for y in range(2, 56):
        for x in range(2, 102):
            d = math.hypot((x - 52) / 42, (y - 29) / 19) + .05 * math.sin(math.atan2(y - 29, x - 52) * 5)
            if d < 1:
                put(p, x, y, TIDE, 2 + 1.2 * math.sin(x * .2 + math.sin(y * .4) * 1.5) * .7 - (d > .88) + (y < 18) * -.6)
    for i in range(30):
        a = i / 30 * math.tau
        k = 1 + .05 * math.sin(a * 5)
        x, y = 52 + 45 / k * math.cos(a), 30 + 21 / k * math.sin(a)
        r = 4.4 + chip(i) * 2
        for b in range(-int(r), int(r) + 1):
            for c in range(-int(r) - 1, int(r) + 2):
                e = math.hypot(c / (r + 1), b / (r * .8))
                if e <= 1:
                    put(p, x + c, y + b, STONE, 0 if e > .86 else 4 - (c + b) / r * 1.1 + (chip(i, 3) > .6) * .5)
        if chip(i, 6) > .5:
            put(p, x, y - r * .7, LEAF, 3), put(p, x + 1, y - r * .7, LEAF, 4), put(p, x - 1, y - r * .6, LEAF, 2)
    for x, y, f in ((40, 26, 1), (62, 34, -1), (54, 21, 1)):
        for i in range(-5, 6):
            for j in range(-2, 3):
                if (i / 5.4) ** 2 + (j / 2.3) ** 2 < 1:
                    put(p, x + i, y + j + math.sin(i * .5), FIRE if chip(i // 2, j, x) > .4 else LINEN, 3 - (j > 0))
        put(p, x - f * 6, y - 1, FIRE, 3), put(p, x - f * 7, y - 2, FIRE, 2), put(p, x - f * 7, y + 1, FIRE, 2)
    for x, y, r in ((30, 36, 6), (74, 24, 7), (67, 42, 5)):
        for b in range(-r, r + 1):
            for c in range(-r, r + 1):
                if math.hypot(c, b * 1.7) < r and not (c > 0 and abs(b) < c * .3):
                    put(p, x + c, y + b, LEAF, 3 + (c < 0) - (math.hypot(c, b * 1.7) > r - 1.4))
    disc(p, 73, 22, 3, 2.4, ROSE, 4), p.dot(73, 21, GOLD[3])
    return done(p, base)


def snow_golem():
    """Muñeco de nieve de las Cumbres; no se derrite."""
    p = Pix(50, 70, 38)
    base = 64
    for cx, cy, r in ((25, 49, 15), (25, 29, 11), (25, 14, 8.5)):
        for y in range(int(cy - r), int(cy + r) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                d = math.hypot(x - cx, y - cy)
                if d <= r:
                    put(p, x, y, SNOW, 4 - (x - cx + y - cy + r * .5) / r * 1.5 - (d > r - 1) * .6)
    for s, a in ((-1, (14, 27)), (1, (36, 27))):
        curve(p, (a, (a[0] + s * 9, 19), (a[0] + s * 12, 12)), WOOD, 0, 3), curve(p, ((a[0] + s * 9, 19), (a[0] + s * 13, 20)), WOOD, 0, 2)
    for x in (22, 28):
        box(p, x, 11, x + 2, 14, INK)
    slant(p, (25, 16), (33, 18), 3, FIRE)
    for y in (27, 33, 45):
        box(p, 24, y, 26, y + 2, INK)
    for x in range(15, 36):
        for j in range(5):
            put(p, x, 21 + j + 1.5 * math.sin((x - 15) / 20 * math.pi), WINE if (x // 3) % 2 else GOLD, 3 - (j > 3) if (x // 3) % 2 else 2)
    for y in range(24, 38):
        for x in range(31, 36):
            put(p, x, y, WINE if (y // 3) % 2 else GOLD, 3 if (y // 3) % 2 else 2)
    beam(p, 14, 5, 37, 8, EBONY, 1), beam(p, 18, 0, 32, 6, EBONY, 0), box(p, 18, 4, 32, 6, WINE[3])
    return done(p, base)


def fountain_small():
    """Fuente de dos tazas."""
    p = Pix(76, 78, 39)
    base = 72
    def bowl(cx, cy, r, ry, deep):
        for y in range(int(cy - ry), int(cy + deep) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                d = math.hypot((x - cx) / r, (y - cy) / ry)
                if d <= 1:
                    put(p, x, y, MARBLE if d > .85 else TEAL, 5 - (x > cx + 6) if d > .85 else 3 + (int(d * 9) % 3 == 0))
                elif y > cy and math.hypot((x - cx) / r, (y - cy) / deep) <= 1:
                    put(p, x, y, MARBLE, 4 - (x - cx + r) / r * 1.3 - ((x - int(cx)) % 7 == 0))
    for y in range(52, base + 1):
        for x in range(4, 73):
            if abs(x - 38) < 34 * math.sqrt(max(0, 1 - ((y - 52) / 22) ** 4)):
                put(p, x, y, MARBLE, 4 - x / 34 - (y > base - 4) - ((x + 2) % 11 == 0) + (y > base - 6) * .8)
    bowl(38, 50, 35, 10, 10)
    beam(p, 34, 26, 43, 50, MARBLE, 1), bowl(38, 25, 19, 6, 11), beam(p, 36, 8, 41, 24, MARBLE, 1), disc(p, 38.5, 7, 4, 4, GOLD, 2)
    for s in (-1, 1):
        for q, (r0, r1) in enumerate(((17, 24), (10, 13))):
            for i in range(24):
                u = i / 23
                if (i + q * 3) % 7 < 5:
                    put(p, 38 + s * (r0 + (r1 - r0) * u), 27 + q * 2 + 23 * u * u, TEAL, 5 - (i % 3 == 0)), put(p, 39 + s * (r0 + (r1 - r0) * u), 27 + q * 2 + 23 * u * u, TEAL, 3)
    return done(p, base)


ALL = {**{'home_bed_' + k: (lambda k=k: bed(k)) for k in ('leaf', 'moon', 'forge', 'reef', 'jade')}, **{'fireplace_' + k: (lambda k=k: hearth(k)) for k in ('forge', 'dunes', 'jade', 'arcane')},
       **{'rail_%s_%s' % (part, k): (lambda part=part, k=k: fence(k, part)) for k in ('picket', 'stone', 'iron', 'hedge') for part in ('fence', 'post', 'side')},
       **{f.__name__: f for f in (sofa, piano, harp, wardrobe, clock_tall, cauldron, potion_shelf, tea_table, vase, bust, pet_bed, floor_lamp, bonsai, kegs, screen, wall_portrait, wall_marine, wall_clock, wall_tapestry,
                                  wall_shelf, wall_swords, wall_mirror, rose_arch, swing, scarecrow, bird_bath, stone_lantern, dovecote, totem, koi_pond, snow_golem, fountain_small)},
       'rug_sun': lambda: rug(CLAY, GOLD, 'step'), 'rug_tide': lambda: rug(TIDE, GOLD, 'leaf'), 'rug_rose': lambda: rug(ROSE, LINEN, 'leaf'), 'rug_star': lambda: rug(NIGHT, GOLD, 'moon')}
if __name__ == '__main__':
    for name, draw in ALL.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            draw().save(os.path.join(ROOT, 'assets', 'world', 'props', name + '.png'), optimize=True)
    print('salón', len(ALL))
