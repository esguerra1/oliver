"""Muebles de la cabaña: cama, hogar, cocina, estudio, alfombras, arcones, pecera...

  python3 tools/world/parlor.py [nombre ...]      assets/world/props/{home_bed, fireplace, counter...}.png

Mismo oficio que las casas por fuera (houses.py): madera con testa y canto claro, tela con pliegues, metal con remaches. Cada mueble
enseña su plano de arriba y su frente, lleva encima lo que se usa de verdad y pisa el suelo con una sola línea: `base`. Los nueve
trofeos están en trophies.py.
"""
import math
import os
import sys

from garden import INK, LEAF, ROOT, WOOD, Pix, hx
from houses import CLAY, DARK, GLASS, GOLD, STONE, beam, box, chip, dim, put, slant
from town import MARBLE, NIGHT, VIOLET, ashlar, done
from yard import BRICK, COPPER, FIRE, IRON, PLUM, ROSE, TEAL, disc, embers, flask, hoop, staves

LINEN = hx('#8a7a92 #b8a8b4 #dccfcc #f4ebdc #fffaf0')
WINE = hx('#2e1226 #571e38 #86304a #b04a58 #d47a72 #f0b494')
OAK = hx('#2c1a20 #4a2c28 #6e4532 #946140 #bd8a58 #e4bc84')
PAPER = hx('#7a5a40 #b08c60 #d8b884 #f0dcae #fff4d4')
BOOKS = (PLUM, WINE, TEAL, GOLD, hx('#1e2c50 #34508a #5a80c0 #98b8e4 #d8e8ff'), hx('#1c3a2a #2e6040 #4c8c58 #80b878 #c4e0a4'), PAPER)


def pleat(p, x0, x1, y0, y1, ramp, seed=0, wide=7, hem=True):
    """Tela que cae: pliegues redondos, sombra arriba y dobladillo."""
    for x in range(int(x0), int(x1)):
        u = (x + chip(x // wide, seed) * 2) % wide / wide
        t = 3.4 + 1.3 * math.cos(u * math.tau) - 1.4 * (x - x0) / max(1, x1 - x0)
        for y in range(int(y0), int(y1)):
            put(p, x, y, ramp, max(0, t - 1.2 * (y - y0 < 2) - (hem and y > y1 - 3)))


def cushion(p, x0, y0, w, h, ramp, tone=3.4):
    """Cojín mullido: claro arriba a la izquierda, hundido en medio, con su costura."""
    for y in range(h):
        for x in range(w):
            u, v = (x + .5) / w * 2 - 1, (y + .5) / h * 2 - 1
            if abs(u) ** 3.4 + abs(v) ** 3.4 <= 1:
                put(p, x0 + x, y0 + y, ramp, tone - u * .7 - v * 1.1 - (abs(u) ** 3.4 + abs(v) ** 3.4 > .74) * .9 * (u + v > 0) - 1.1 * max(0, .3 - math.hypot(u, v)))


def leg(p, x, y0, y1, ramp=OAK, wide=4):
    """Pata torneada."""
    for y in range(int(y0), int(y1)):
        k = wide + (1 if (y - y0) % 7 in (2, 3) else 0) - (y > y1 - 4)
        for i in range(k):
            put(p, x + i - (k - wide) // 2, y, ramp, 4 - i * 3 // k)


def slab(p, x0, x1, y0, deep, ramp=OAK, edge=3):
    """Tablero visto desde arriba, con vetas a lo largo y su canto."""
    for y in range(int(y0), int(y0 + deep)):
        for x in range(int(x0), int(x1)):
            row = (y - int(y0)) // 5
            t = 4 - ((y - int(y0)) % 5 == 4) - (chip((x + row * 13) // 11, row, 3) > .8) + (y == int(y0)) - (x > x1 - 5)
            put(p, x, y, ramp, t)
    beam(p, x0 - 1, y0 + deep, x1 + 1, y0 + deep + edge + 1, ramp, 1)


def panel(p, x0, y0, x1, y1, ramp=OAK, knob=True):
    """Puerta o cajón: bastidor, tablero hundido y tirador de latón."""
    for y in range(int(y0), int(y1)):
        for x in range(int(x0), int(x1)):
            a, b = min(x - x0, x1 - 1 - x), min(y - y0, y1 - 1 - y)
            e = min(a, b)
            t = 0 if e == 0 else 4 if e == 1 and (y - y0 < 3 or x - x0 < 3) else 2 if e == 1 else 1 if e == 2 and (y - y0 < 4 or x - x0 < 4) else 3 - (chip(x // 2, y // 6) > .8)
            put(p, x, y, ramp, t)
    if knob:
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        p.dot(cx, cy, GOLD[3]), p.dot(cx - 1, cy, GOLD[2]), p.dot(cx, cy + 1, GOLD[0])


def candle(p, x, y, tall=7, wide=3):
    for j in range(tall):
        for i in range(wide):
            put(p, x + i, y - j, LINEN, 4 - i - (j < 2) + (j == tall - 1))
    p.dot(x + wide // 2, y - tall, FIRE[1]), p.dot(x + wide // 2, y - tall - 1, FIRE[3]), p.dot(x + wide // 2, y - tall - 2, FIRE[4])


def book_row(p, x0, x1, y, high, seed):
    """Lomos de distinto alto y grosor, con filetes de oro; alguno tumbado y algún hueco con un objeto."""
    x, k = x0, 0
    while x < x1 - 1:
        r = chip(k, seed, 2)
        ramp = BOOKS[int(chip(k, seed, 5) * len(BOOKS))]
        if r > .87 and x + 9 < x1:                                                       # tres tumbados
            for j in range(3):
                c = BOOKS[int(chip(k, j, seed) * len(BOOKS))]
                w = 9 - j
                for i in range(w):
                    for q in range(3):
                        put(p, x + i, y - j * 3 - q, c, 3 - (q == 0) - (i == w - 1) + (i == 1))
            x += 10
        elif r < .1 and x + 7 < x1:                                                      # un frasco
            flask(p, x + 3, y - 3, 3, TEAL, 2), box(p, x, y, x + 1, y + 1, DARK[0])
            x += 8
        else:
            w, h = 3 + (r > .5), high - int(chip(k, seed, 8) * 4)
            for i in range(w):
                for j in range(h):
                    t = 0 if i == w - 1 and w > 3 else 3 - i + (j == h - 1)
                    put(p, x + i, y - j, ramp, max(1, t) if not (w > 3 and i == w - 1) else 1)
            if h > 6:
                for i in range(w - 1):
                    p.dot(x + i, y - 2, GOLD[2]), p.dot(x + i, y - h + 3, GOLD[2] if ramp is not GOLD else WINE[2])
            x += w
        k += 1


# ---------------------------------------------------------------- dormir
def home_bed():
    """Cama: cabecero tallado con la luna, dos almohadas, embozo y colcha de retales que cae por los lados."""
    p = Pix(58, 84, 3)
    base = 78
    for y in range(4, 34):                                                               # cabecero en arco
        for x in range(6, 52):
            u = (x - 28.5) / 23
            if y >= 11 - 7 * math.sqrt(max(0, 1 - u * u)):
                rim = y < 14 - 7 * math.sqrt(max(0, 1 - u * u)) + 1
                put(p, x, y, OAK, 5 if rim and u < .2 else 4 if rim else 2 - (x % 8 == 0) + (chip(x // 8, 3) > .5))
    for y in range(8, 21):                                                               # luna de oro
        for x in range(21, 37):
            if math.hypot(x - 28.5, y - 14) < 5.4 and math.hypot(x - 30.8, y - 12.6) > 4.3:
                put(p, x, y, GOLD, 3 if x < 27 else 2)
    for a, b in ((32, 12), (16, 17), (41, 17)):
        p.dot(a, b, GOLD[3]), p.dot(a + 1, b, GOLD[2]), p.dot(a, b + 1, GOLD[2])
    for x in (3, 49):
        leg(p, x, 8, 44, OAK, 6), disc(p, x + 2.5, 6, 3.4, 3.2, GOLD, 2)
    for y in range(24, 62):                                                              # colchón y sábana
        for x in range(8, 50):
            put(p, x, y, LINEN, 3 - (x > 44) - (y < 27))
    cushion(p, 9, 24, 19, 12, LINEN, 3.3), cushion(p, 30, 24, 19, 12, LINEN, 3.1)
    cushion(p, 20, 28, 18, 10, PLUM, 2.8)
    for i in range(3):
        p.dot(28 + i, 32, GOLD[2]), p.dot(29, 31 + i, GOLD[3])
    for x in range(6, 52):                                                               # embozo
        for j in range(5):
            put(p, x, 39 + j + (abs(x - 29) > 20), LINEN, 4 - (j > 2) - (x > 45) - (j == 4) * 2)
    PATCH = (PLUM, VIOLET, WINE, PLUM, TEAL)
    for y in range(44, 68):                                                              # colcha a rombos
        for x in range(5, 53):
            a, b = (x + (y - 44) * 1.25) // 11, (x - (y - 44) * 1.25) // 11
            da, db = (x + (y - 44) * 1.25) % 11, (x - (y - 44) * 1.25) % 11
            ramp = PATCH[int(chip(a, b, 6) * 5)]
            seam = da < 1.3 or db < 1.3
            wave = .7 * math.sin(x * .32 + 1) + .5 * math.sin((x + y) * .21)
            put(p, x, y, GOLD if seam and (x + y) % 3 == 0 else ramp, 1 if seam else 2.3 + wave - (x > 46) - (y > 64) * .7)
    pleat(p, 5, 53, 66, 73, PLUM, 2)
    for x in range(6, 52, 3):
        p.dot(x, 72, GOLD[2])
    beam(p, 6, 70, 52, 76, OAK, 0)                                                       # piecero
    for x in (3, 49):
        leg(p, x, 62, base, OAK, 6), disc(p, x + 2.5, 61, 3.6, 2.6, GOLD, 2)
    return done(p, base)


# ---------------------------------------------------------------- el hogar
def fireplace():
    """Chimenea de obra: campana que sube por la pared, repisa de roble con lo que se guarda a la vista y hogar de ladrillo."""
    p = Pix(102, 96, 31)
    base = 90
    ashlar(p, 21, 0, 81, 34, STONE, 8, 15, 4)
    dim(p, 72, 0, 81, 34, .74)
    for y in range(6, 27):                                                               # escudo de la luna sobre la campana
        for x in range(40, 62):
            u, v = abs(x - 50.5) / 9.5, (y - 6) / 20
            if u <= (1 if v < .5 else 1 - ((v - .5) * 2) ** 2):
                edge = u > (1 if v < .5 else 1 - ((v - .5) * 2) ** 2) - .24 or v < .1
                put(p, x, y, GOLD if edge else VIOLET, (2 if x < 51 else 1) if edge else 2 - (x > 50))
    for y in range(9, 22):
        for x in range(44, 58):
            if math.hypot(x - 50.5, y - 15) < 4.6 and math.hypot(x - 52.5, y - 13.6) > 3.6:
                put(p, x, y, LINEN, 4)
    ashlar(p, 10, 42, 92, base, STONE, 9, 16, 9)
    for x0, x1 in ((10, 20), (82, 92)):                                                  # jambas que avanzan
        beam(p, x0 - 2, 44, x1 + 2, base, STONE, 1)
        for y in range(50, base - 4, 9):
            box(p, x0 - 1, y, x1 + 1, y + 1, STONE[1])
        beam(p, x0 - 4, base - 6, x1 + 4, base + 1, STONE, 1)
    for y in range(50, base):                                                            # boca en arco
        for x in range(24, 78):
            d = math.hypot((x - 50.5) / 23, min(0, y - 66) / 15)
            if d <= 1:
                row = (y - 50) // 5
                lit = max(0, (y - 60) / 26) * (1 - abs(x - 50.5) / 30)
                joint = (y - 50) % 5 == 0 or (x + row * 5) % 10 == 0
                put(p, x, y, BRICK, 0 if joint else .6 + 2.2 * lit - (d > .9))
            elif d <= 1.2:                                                               # dovelas
                a = math.atan2(min(0, y - 66) / 15, (x - 50.5) / 23)
                put(p, x, y, STONE, 1 if (y < 66 and abs((a * 5) % 1) < .12) or (y >= 66 and y % 8 == 0) or d > 1.17 else 4 - (x > 50))
    for x0, y0, x1, y1 in ((36, 84, 62, 89), (40, 79, 58, 84)):                          # leña en morillos
        beam(p, x0, y0, x1, y1, WOOD, -1)
        disc(p, x0 + 1, (y0 + y1) / 2 - .5, 2, 2.2, WOOD, 5), disc(p, x1 - 2, (y0 + y1) / 2 - .5, 2, 2.2, WOOD, 4)
    embers(p, 49, 80, 9), embers(p, 49, 88, 13)
    for x in (33, 66):
        box(p, x, 76, x + 2, base, IRON[1]), box(p, x, 76, x + 1, base, IRON[3]), disc(p, x + .5, 75, 2, 2, GOLD, 2)
    beam(p, 2, 33, 100, 43, OAK, 1)                                                      # repisa y canes
    for x in range(8, 96, 11):
        p.dot(x, 38, OAK[1]), p.dot(x + 1, 38, OAK[5]), p.dot(x + 1, 37, OAK[1])
    for x in (9, 85):
        slant(p, (x + 4, 43), (x + 4, 50), 7, OAK)
    candle(p, 8, 32, 9), candle(p, 13, 32, 6), candle(p, 90, 32, 8)
    flask(p, 84, 29, 3, TEAL, 3)
    for j, ramp in enumerate((WINE, TEAL, GOLD)):                                        # libros acostados
        for i in range(12 - j * 2):
            put(p, 21 + j + i, 32 - j * 2, ramp, 2), put(p, 21 + j + i, 31 - j * 2, ramp, 3 - (i > 8))
    for i, (x, y) in enumerate(((72, 31), (75, 30), (69, 30), (73, 28), (77, 32), (70, 32))):    # hiedra que cuelga
        p.ball(x, y, 2.6, 2.2, LEAF)
    for i in range(9):
        put(p, 74 + math.sin(i * .9) * 2, 33 + i, LEAF, 3 + i % 2), put(p, 75 + math.sin(i * .9) * 2, 33 + i, LEAF, 2)
    return done(p, base)


# ---------------------------------------------------------------- leer
def bookshelf():
    """Librero de roble con cornisa: tres baldas de libros desparejos y dos cajones."""
    p = Pix(60, 92, 7)
    base = 86
    box(p, 4, 8, 56, 82, OAK[1])
    for y in range(8, 82):
        for x in range(8, 52):
            put(p, x, y, OAK, 0 + (x % 11 == 3))
    for i, y in enumerate((28, 46, 64)):
        book_row(p, 9, 51, y - 1, 13, i * 7 + 2)
        for x in range(8, 52):                                                           # sombra de la balda de arriba
            dim(p, x, y - 16, x + 1, y - 14, .55)
        beam(p, 7, y, 53, y + 4, OAK, 1)
    beam(p, 3, 7, 9, base, OAK, 1), beam(p, 51, 7, 57, base, OAK, 0)
    panel(p, 9, 69, 30, 82), panel(p, 30, 69, 51, 82)
    beam(p, 1, 3, 59, 9, OAK, 1), beam(p, 4, 0, 56, 4, OAK, 0)
    beam(p, 2, 81, 58, base, OAK, 0)
    for x in range(6, 56, 6):
        p.dot(x, 6, GOLD[2])
    return done(p, base)


def desk():
    """Mesa de estudio: mapa abierto, pluma, vela y la silla arrimada."""
    p = Pix(72, 66, 9)
    base = 52
    slab(p, 5, 67, 18, 16)
    panel(p, 6, 38, 24, 47), panel(p, 48, 38, 66, 47), box(p, 24, 38, 48, 41, OAK[1])
    for x in (5, 62):
        leg(p, x, 46, base, OAK, 5)
    for y in range(19, 32):                                                              # mapa
        for x in range(20, 50):
            curl = abs(x - 35) > 13
            sea = math.sin(x * .37) + math.sin(y * .6 + x * .2) > .5
            put(p, x, y, PAPER, 2 if curl else 3 - sea * 1.0 + (chip(x, y) > .94))
    for a, b in ((27, 24), (31, 26), (35, 25), (39, 28), (43, 26)):
        p.dot(a, b, WINE[3]), p.dot(a + 1, b, WINE[2])
    candle(p, 10, 27, 8), disc(p, 11, 28, 3, 1.4, GOLD, 2)
    for j, ramp in enumerate((PLUM, GOLD, TEAL)):
        for i in range(11):
            put(p, 53 + i - j % 2, 27 - j * 3, ramp, 3 - (i > 8)), put(p, 53 + i - j % 2, 28 - j * 3, LINEN, 2 + (i < 5)), put(p, 53 + i - j % 2, 29 - j * 3, ramp, 1)
    for i in range(9):                                                                   # pluma en su tintero
        put(p, 50 + i * .5, 19 - i, LINEN, 3 + i % 2), put(p, 51 + i * .5, 19 - i, LINEN, 2)
    box(p, 48, 18, 53, 22, DARK[1]), box(p, 48, 18, 52, 19, IRON[3])
    for y in range(36, 50):                                                              # respaldo de la silla, delante
        for x in range(27, 46):
            e = x in (27, 28, 44, 45) or y < 39
            if e:
                put(p, x, y, OAK, 5 if y < 37 or x == 27 else 3)
            elif y < 47:
                put(p, x, y, WINE, 3 - (x > 40) - ((x + y) % 5 == 0))
    for x in (27, 43):
        leg(p, x, 49, 58, OAK, 3)
    beam(p, 28, 48, 45, 52, OAK)
    return done(p, 58)


def armchair():
    """Butaca orejera capitoné, con su cojín y la manta echada en un brazo."""
    p = Pix(56, 66, 11)
    base = 60
    for y in range(4, 42):                                                               # respaldo con orejas
        for x in range(8, 48):
            u = (x - 27.5) / 20
            if y >= 13 - 9 * math.sqrt(max(0, 1 - u * u)):
                d = (x + y) % 9 == 0 or (x - y) % 9 == 0
                b = (x + y) % 9 == 0 and (x - y) % 9 == 0
                put(p, x, y, GOLD if b else WINE, 2 if b else 4 - 1.7 * abs(u + .25) - d - (y > 36) + (y < 16 - 9 * math.sqrt(max(0, 1 - u * u))) * .8)
    cushion(p, 10, 35, 36, 13, WINE, 3.9), cushion(p, 18, 21, 21, 17, GOLD, 1.9)
    for i in range(18, 39, 4):
        p.dot(i, 29 + (i // 4) % 2, WINE[3])
    for side in (0, 1):                                                                  # brazos redondos
        x0 = 3 if side == 0 else 42
        for y in range(26, 56):
            for x in range(x0, x0 + 11):
                u = (x - x0 - 5) / 5.5
                if y > 30 or u * u + ((y - 31) / 5) ** 2 <= 1:
                    put(p, x, y, WINE, 4 - 1.6 * max(0, u) - side * .8 - (y > 50) + (y < 31) * .6)
        disc(p, x0 + 5, 32, 3.4, 3.4, WINE, 2), p.dot(x0 + 5, 32, GOLD[2])
    for x in range(14, 42):
        for y in range(47, 56):
            put(p, x, y, WINE, 3 - (y > 52) - (x > 36) - (y == 47) * 2)
    for y in range(28, 47):                                                              # manta
        for x in range(43, 55):
            put(p, x, y, TEAL if (y // 4) % 2 else LINEN, 2 - (x > 50) + (x % 4 == 0) * .8 + ((y // 4) % 2 == 0))
    for x in range(43, 55, 2):
        p.dot(x, 47, LINEN[2]), p.dot(x, 48, LINEN[1])
    for x in (5, 45):
        leg(p, x, 55, base, OAK, 5)
    for x in range(4, 53, 3):
        p.dot(x, 55, GOLD[2])
    return done(p, base)


def globe():
    """Globo de suelo: aro de latón graduado, mares, tierras y un pie torneado."""
    p = Pix(46, 68, 13)
    base = 62
    cx, cy = 22, 22
    for y in range(cy - 17, cy + 18):
        for x in range(cx - 17, cx + 18):
            d = math.hypot(x - cx, y - cy)
            if d < 15.5:
                u, v = (x - cx) / 15.5, (y - cy) / 15.5
                z = math.sqrt(max(0, 1 - u * u - v * v))
                a, b = math.atan2(u, z) * 2.4, v * 2.4
                land = math.sin(a * 1.9 + 1) + math.cos(b * 2.3 + a) + .5 * math.sin(a * 4 + b * 3) > .55
                k = 2.4 - 1.5 * u - 1.3 * v + .9 * z - 1.2
                put(p, x, y, (GOLD if (b < -1.9 or b > 1.9) else hx('#1c3a2a #3c7048 #6ca05c #a8cc7c #e0f0b0')) if land else hx('#12344e #1c5a78 #2f88a0 #64bcc4 #c0ecE4'), k + .4)
    for i in range(200):                                                                 # meridiano
        a = math.radians(-112 + i * 1.24)
        x, y = cx + 17.5 * math.cos(a), cy + 17.5 * math.sin(a)
        put(p, x, y, GOLD, 3 - (i % 12 == 0) * 2), put(p, x + 1, y, GOLD, 1)
    for x in range(4, 41):                                                               # aro del horizonte
        u = (x - cx) / 18.5
        if abs(u) <= 1:
            y = cy + 5 + 5 * math.sqrt(1 - u * u)
            for j, t in enumerate((5, 4, 2, 1)):
                put(p, x, y + j, OAK, t - (u > .4))
    for s in (-1, 1):
        slant(p, (cx + s * 15, 33), (cx + s * 7, 52), 4, OAK, s < 0)
    leg(p, cx - 2, 41, 54, OAK, 5)
    slant(p, (cx, 53), (cx - 12, 60), 4, OAK, 1), slant(p, (cx, 53), (cx + 12, 60), 4, OAK), disc(p, cx, 53, 6, 2.6, OAK, 4)
    for s in (-1, 1):
        disc(p, cx + s * 12.5, 60, 2.2, 2, GOLD, 2)
    return done(p, base)


# ---------------------------------------------------------------- comer
def loaf(p, x, y, w=9):
    for i in range(w):
        for j in range(5):
            if (i - w / 2 + .5) ** 2 / (w / 2) ** 2 + (j - 2.4) ** 2 / 7 <= 1:
                put(p, x + i, y - 4 + j, COPPER, 4 - (j > 2) - (i > w * .7) + (i % 3 == 1 and j < 3))


def counter():
    """Cocina: armario bajo con encimera de mármol, fregadero, pan a medio cortar y, en la pared, cazos, hierbas y tarros."""
    p = Pix(84, 98, 17)
    base = 92
    beam(p, 6, 30, 78, 34, OAK, 1)                                                       # balda de los tarros
    for x in (12, 68):
        slant(p, (x + 2, 34), (x + 2, 40), 4, OAK)
    for i, (x, ramp) in enumerate(((9, WINE), (18, GOLD), (27, TEAL), (55, CLAY), (64, BOOKS[5]))):
        for y in range(19, 30):
            for a in range(7):
                put(p, x + a, y, LINEN if y < 22 else ramp, 4 - a // 2 - (y == 22) if y > 20 else 1 + (a < 3))
        box(p, x + 1, 17, x + 6, 20, OAK[3]), box(p, x + 1, 17, x + 5, 18, OAK[5])
    for y in range(17, 30):                                                              # jarra
        for a in range(9):
            if y > 18 or 1 < a < 6:
                put(p, 38 + a, y, LINEN, 3.6 - a * .36 - (24 < y < 27) * 1.5)
    for y in range(20, 27):
        p.dot(48 + (y in (20, 26)) * -1, y, LINEN[1])
    box(p, 10, 44, 74, 46, IRON[1]), box(p, 10, 44, 74, 45, IRON[4])                      # barra con cazos y manojos
    for x, r in ((18, 6), (33, 5)):
        box(p, x, 46, x + 2, 51, IRON[3]), disc(p, x + .5, 51 + r, r, r, COPPER, 2), disc(p, x - .6, 50 + r, r * .62, r * .62, COPPER, 3)
    for x, ramp in ((46, LEAF), (54, PLUM), (63, WINE)):
        for i in range(22):
            put(p, x + (chip(i, x) - .5) * (3 + i * .28), 47 + i * .62, LEAF if i < 8 else ramp, 1 + 3 * chip(i, x, 3))
        p.dot(x, 47, GOLD[1]), p.dot(x + 1, 48, GOLD[2])
    for y in range(64, 74):                                                              # encimera
        for x in range(2, 82):
            vein = abs(math.sin(x * .21 + y * .5) + math.sin(x * .07 - y * .9)) < .1
            put(p, x, y, MARBLE, 4 - vein - (x > 74) + (y == 64))
    beam(p, 1, 73, 83, 78, MARBLE, 0)
    for y in range(66, 72):                                                              # pila con agua
        for x in range(55, 74):
            e = y == 66 or x in (55, 73) or y == 71
            put(p, x, y, IRON if e else TEAL, 4 if e and (y == 66 or x == 55) else 2 if e else 1 + (y > 68) + (chip(x, y) > .8) * 2)
    box(p, 63, 57, 65, 66, GOLD[1]), box(p, 63, 57, 64, 66, GOLD[3]), box(p, 63, 57, 68, 59, GOLD[2]), p.dot(67, 59, GOLD[1])
    for y in range(66, 72):                                                              # tabla, pan y cuchillo
        for x in range(8, 33):
            put(p, x, y, WOOD, 4 - (y == 71) * 2 - (x % 8 == 0))
    loaf(p, 10, 69, 12), loaf(p, 23, 70, 4)
    box(p, 28, 67, 36, 68, IRON[5]), box(p, 36, 67, 40, 69, OAK[2])
    for x, ramp in ((43, CLAY), (47, GOLD), (45, hx('#7a1f2c #b83040 #e0605a #ffb09a'))):
        p.ball(x, 70 - (x == 45) * 3, 2.6, 2.4, ramp)
    for i in range(4):
        x0 = 4 + i * 19
        panel(p, x0, 78, x0 + 19, 89)
    beam(p, 3, 88, 81, base, OAK, -1)
    return done(p, base)


def table():
    """Mesa puesta para dos: mantel, guiso, pan y velas, con una banqueta a cada lado."""
    p = Pix(86, 58, 19)
    base = 50
    for x in (4, 69):                                                                    # banquetas
        disc(p, x + 6, 36, 7, 3.6, WINE, 3)
        for i in range(-6, 7):
            put(p, x + 6 + i, 39 + math.sqrt(max(0, 1 - (i / 7) ** 2)) * 1.6, GOLD, 1 + (i < 0))
        slant(p, (x + 2, 41), (x + 1, 49), 3, OAK, 1), slant(p, (x + 10, 41), (x + 11, 49), 3, OAK)
    for x in (22, 58):
        leg(p, x, 34, base, OAK, 6)
    disc(p, 43, 24, 28, 13, OAK, 4)
    for x in range(15, 72):
        u = (x - 43) / 28.5
        y = 24 + 13 * math.sqrt(max(0, 1 - u * u))
        for j in range(4):
            put(p, x, y + j, OAK, 3 - j - (u > .4) + (j == 0))
    for y in range(13, 42):                                                              # camino de mesa
        for x in range(33, 54):
            if (y - 24) ** 2 / 169 + (x - 43) ** 2 / 784 <= 1 or 36 <= y < 42:
                e = x in (33, 34, 52, 53)
                put(p, x, y, GOLD if e else PLUM, 2 - (x > 43) if e else 2 + ((x + y) % 6 == 0) - (y > 36) * (1 + (x % 5 == 0)))
    for x in range(33, 54, 2):
        p.dot(x, 42, GOLD[2])
    for x in (24, 62):                                                                   # platos
        disc(p, x, 26, 6, 3.2, LINEN, 3), disc(p, x, 26, 3.6, 1.8, LINEN, 2)
    disc(p, 43, 27, 7.5, 3.8, IRON, 3), disc(p, 43, 26.6, 6, 2.6, COPPER, 2)              # olla
    for i, c in enumerate((FIRE[2], LEAF[4], LINEN[3], FIRE[1])):
        p.dot(39 + i * 2.4, 26 + i % 2, c)
    loaf(p, 27, 20, 9)
    candle(p, 53, 21, 7, 2), candle(p, 57, 22, 5, 2)
    for y in range(15, 22):
        for a in range(4):
            put(p, 62 + a, y, COPPER, 4 - a + (y == 15))
    return done(p, base)


def game_table():
    """Mesa de juego: tablero de hexágonos con fichas, cartas repartidas y dos banquetas."""
    p = Pix(88, 62, 23)
    base = 54
    for x in (3, 72):
        disc(p, x + 6, 38, 7, 3.6, TEAL, 2)
        slant(p, (x + 2, 41), (x + 1, 51), 3, OAK, 1), slant(p, (x + 10, 41), (x + 11, 51), 3, OAK), box(p, x + 1, 46, x + 12, 48, OAK[2])
    leg(p, 40, 36, 52, OAK, 8), slant(p, (44, 48), (30, 53), 5, OAK, 1), slant(p, (44, 48), (58, 53), 5, OAK)
    for y in range(8, 42):
        for x in range(14, 75):
            u, v = abs(x - 44) / 30, abs(y - 24) / 15
            if v <= 1 and u + v * .36 <= 1.04:
                rim = v > .84 or u + v * .36 > .94
                hexa = math.cos(x * .785) + math.cos(x * .39 + y * .9) + math.cos(x * .39 - y * .9) > 1.55
                put(p, x, y, OAK if rim else hx('#12342e #1c5448 #2c7460 #4c9a78'), (5 if y < 24 and x < 50 else 3) if rim else 1 + hexa)
    for x in range(16, 73):
        u = abs(x - 44) / 30
        y = 24 + 15 * min(1, max(0, (1.04 - u) / .36))
        for j in range(4):
            put(p, x, y + j, OAK, 2 - j + (x < 44))
    for x, y, ramp in ((34, 22, WINE), (41, 27, GOLD), (47, 19, WINE), (52, 25, PLUM), (38, 17, PLUM), (45, 31, GOLD)):  # fichas
        disc(p, x, y, 2.4, 1.6, ramp, 1), disc(p, x, y - 2, 2, 1.4, ramp, 3), box(p, x - 1, y - 6, x + 1, y - 2, ramp[2]), p.dot(x - 1, y - 6, ramp[3])
    for i, (x, y) in enumerate(((22, 25), (25, 26), (28, 28), (61, 22), (64, 24))):
        for a in range(4):
            for b in range(5):
                put(p, x + a, y + b, LINEN if a in (0, 3) or b in (0, 4) else VIOLET if i < 3 else WINE, 3)
    for x in (56, 59):
        box(p, x, 31, x + 2, 33, LINEN[4]), p.dot(x, 31, DARK[0])
    candle(p, 62, 17, 6), disc(p, 63, 18, 3, 1.3, GOLD, 2)
    return done(p, base)


# ---------------------------------------------------------------- guardar y vestir
def chest(ramp, metal, jewel=None, seed=1):
    """Arcón con tapa de media caña, bandas remachadas y cerradura."""
    p = Pix(56, 48, seed)
    base = 42
    for x in range(4, 52):                                                               # tapa
        for y in range(5, 22):
            if x in (4, 51) and y < 8:
                continue
            v = (y - 5) / 17
            put(p, x, y, ramp, 4.6 - 3 * v * v - 2 * ((y - 5) % 6 == 5) - (x > 44) - (chip(x // 13, (y - 5) // 6, seed) > .7))
    for y in range(22, 39):
        for x in range(5, 51):
            put(p, x, y, ramp, 1 if (y - 22) % 8 == 7 else 3 - (x > 42) - (y < 25) - (chip(x // 11, (y - 22) // 8, seed) > .66))
    beam(p, 3, 19, 53, 24, metal, 0)
    for x in (3, 47):                                                                    # cantoneras
        for y0, y1 in ((4, 12), (29, 39)):
            box(p, x, y0, x + 6, y1, metal[2]), box(p, x + 1, y0 + 1, x + 4, y1 - 1, metal[3]), p.dot(x + 2, y0 + 3, metal[-1]), p.dot(x + 2, y1 - 3, metal[-1])
    for x in (12, 39):
        for y in range(4, 39):
            for a in range(5):
                put(p, x + a, y, metal, 1 if a == 4 else 4 - a // 2 - (y > 22) - (y > 34) + (y < 9))
        for y in (8, 15, 27, 34):
            p.dot(x + 2, y, metal[-1]), p.dot(x + 3, y + 1, metal[0])
    beam(p, 2, 37, 54, base, metal, -1)
    for y in range(15, 32):
        for x in range(22, 34):
            u, v = abs(x - 27.5) / 6, (y - 15) / 17
            if u <= (1 if v < .55 else 1 - (v - .55) ** 2 * 4):
                put(p, x, y, GOLD, 3 - (x > 27) - (y > 27) - (u > .8))
    if jewel:
        for y in range(17, 27):
            for x in range(23, 33):
                if abs(x - 27.5) / 4.4 + abs(y - 21.5) / 5 < 1:
                    put(p, x, y, jewel, 4 - (x > 27) - (y > 22) - (abs(x - 27.5) + abs(y - 21.5) < 1.4) * -1)
    else:
        box(p, 26, 21, 30, 24, DARK[0]), box(p, 27, 23, 29, 28, DARK[0])
    return done(p, base)


def stand():
    """Tarima de sastre para el maniquí: madera, terciopelo y cordón de oro."""
    p = Pix(56, 36, 27)
    base = 26
    for x in range(3, 53):
        u = (x - 27.5) / 25
        y = 15 + 10 * math.sqrt(max(0, 1 - u * u))
        for j in range(8):
            put(p, x, y + j - 1, OAK, 4 - j // 2 - (u > .3) if j < 6 else 1)
        put(p, x, y + 1, GOLD, 3 - (u > .2) - (x % 4 == 0))
    disc(p, 27.5, 14, 25, 10, OAK, 4), disc(p, 27.5, 14, 21.5, 8.2, PLUM, 2), disc(p, 27.5, 14, 17, 6.2, PLUM, 1)
    for i in range(8):
        a = i * math.tau / 8
        x, y = 27.5 + 19 * math.cos(a), 14 + 7.2 * math.sin(a)
        p.dot(x, y, GOLD[3]), p.dot(x + 1, y, GOLD[1])
    return done(p, base)


def plant():
    """Monstera en tiesto de barro vidriado: hojas grandes partidas, cada una con su nervio."""
    p = Pix(46, 62, 29)
    base = 56
    def leaf(x, y, a, r, t):
        dx, dy = math.cos(a), math.sin(a)
        for j in range(-int(r) - 2, int(r) + 3):
            for i in range(-int(r) - 2, int(r) + 3):
                u, v = (i * dx + j * dy) / r, (-i * dy + j * dx) / r
                if u * u + (v * 1.45) ** 2 <= 1 and not (abs(v) > .3 and (u * 5 + 9) % 2 < .5):
                    put(p, x + i, y + j, LEAF, 4 if abs(v) < .1 else t - v * (1.3 if dx > 0 else -1.3) - (abs(v) > .55))
    for x, y, a in ((22, 42, -1.57), (22, 42, -2.3), (22, 42, -.8), (22, 42, -2.8), (22, 42, -.3)):
        p.line((x, y), (x + 15 * math.cos(a), y + 20 * math.sin(a)), LEAF[1], 2)
    for x, y, a, r, t in ((9, 30, -2.7, 9, 2), (36, 30, -.4, 9, 2), (13, 18, -2.2, 10, 3), (32, 17, -.9, 10, 2), (22, 11, -1.57, 10, 3), (17, 30, 2.2, 8, 3), (28, 31, .9, 8, 3), (22, 24, -1.3, 9, 4)):
        leaf(x, y, a, r, t)
    for y in range(40, base):
        half = 10 - (y - 40) * .22
        for x in range(int(22.5 - half), int(22.5 + half) + 1):
            u = (x - 22.5) / half
            put(p, x, y, TEAL if (y - 44) % 7 == 0 else VIOLET, 3 - 1.8 * max(0, u) - (u < -.8))
    beam(p, 10, 38, 35, 43, VIOLET, 0)
    return done(p, base)


def fish_tank():
    """Pecera de latón sobre armario: arena, algas y corales. Los peces y las burbujas son LiveArt (fish)."""
    p = Pix(66, 72, 33)
    base = 66
    SEA = hx('#0f2c50 #17507c #2480a4 #3cb4c4 #8ce8e0 #e8fffa')
    for y in range(8, 40):
        for x in range(6, 60):
            ray = ((x - y * .6) % 17 < 4) and y < 30
            put(p, x, y, SEA, 2.6 - (y - 8) * .06 + ray * .7 + (y < 11) * 1.6)
    for x in range(6, 60):
        h = 35 + 1.6 * math.sin(x * .3)
        for y in range(int(h), 41):
            put(p, x, y, PAPER, 3 - (y > h + 2) - (chip(x, y) > .8))
    for x, tall, ramp, lean in ((11, 18, LEAF, 3), (14, 12, LEAF, -3), (52, 20, LEAF, -3), (56, 13, LEAF, 2), (48, 9, LEAF, 3)):
        p.blade(x, 36, tall, lean, ramp[1:], 2)
    for a in range(-3, 4):
        p.line((22, 37), (22 + a * 2.6, 28 - (3 - abs(a)) * 1.6), WINE[3 + a % 2], 2)
    for x, y, r, ramp in ((38, 36, 4, MARBLE), (43, 37, 3, PLUM), (30, 37, 2.4, MARBLE)):
        p.ball(x, y, r, r * .8, ramp)
    for x0, x1 in ((4, 7), (59, 62)):
        beam(p, x0, 5, x1, 42, GOLD, -1)
    beam(p, 3, 4, 63, 9, GOLD, -1), beam(p, 3, 39, 63, 44, GOLD, -1)
    p.line((11, 12), (9, 20), SEA[5], 2), p.line((15, 11), (14, 14), SEA[5])
    box(p, 5, 43, 61, 62, OAK[1]), panel(p, 6, 44, 24, 62), panel(p, 24, 44, 42, 62), panel(p, 42, 44, 60, 62)
    beam(p, 4, 61, 62, base, OAK, 0)
    return done(p, base)


# ---------------------------------------------------------------- suelo y pared
def rug(ramp, trim, kind, w=160, h=76):
    """Alfombra tejida: cenefas, campo con dibujo simétrico, trama a la vista y flecos."""
    p = Pix(w + 8, h + 4, 5)
    cx, cy = (w + 8) / 2 - .5, (h + 4) / 2 - .5
    for y in range(2, h + 2):
        for x in range(4, w + 4):
            u, v = abs(x - cx), abs(y - cy)
            if kind == 'moon':
                d = math.hypot(u / (w / 2), v / (h / 2))
                if d > 1:
                    continue
                e = (1 - d) * 46
                a = math.atan2((y - cy) * w / h, x - cx)
                star = abs(((a / math.tau * 16) % 1) - .5) * 2
                inner = d < .36
                moon = inner and math.hypot((x - cx) / 23, (y - cy) / 11) < 1 and math.hypot((x - cx - 8) / 20, (y - cy + 2) / 9.6) > 1
                t, c = (1, ramp) if e < 1.6 else (2, trim) if e < 4 else (1, ramp) if e < 5.4 else (3 if star > .5 + (e - 10) * .1 else 2, ramp) if e < 12 else (2, trim) if e < 13.6 else \
                    (3, trim) if moon else (1, ramp) if inner else (2, trim) if 1 - star > .55 + d * .42 else (3 if star > .78 else 2, ramp)
            elif kind == 'leaf':
                if (max(0, u - w / 2 + 16) / 16) ** 2 + (max(0, v - h / 2 + 16) / 16) ** 2 > 1:
                    continue
                e = min(w / 2 - u, h / 2 - v)
                vine = abs(v - 8 * math.sin(u * .16) - 14) < 1.3
                leaf = math.cos(u * .32) > .35 and 1.5 < abs(v - 8 * math.sin(u * .16) - 14) < 6.5 - 3 * abs(math.sin(u * .32))
                flower = math.hypot(u, v * 1.2) < 13
                petal = flower and math.cos(math.atan2(v, u) * 8) * 3 + 9.5 > math.hypot(u, v * 1.2)
                t, c = (1, ramp) if e < 2 else (2, trim) if e < 4.5 else (1, ramp) if e < 6 else (3, trim) if petal and math.hypot(u, v) < 4 else (4, ramp) if petal else (1, trim) if vine else (4 if leaf and u % 20 < 10 else 3, ramp) if leaf else (2, ramp)
            else:
                e = min(w / 2 - u, h / 2 - v)
                step = (int(u) // 4) * 4
                z = (step * .5 + (int(v) // 2) * 2) % 30
                medal = step / 42 + (int(v) // 2) * 2 / 26
                t, c = (1, ramp) if e < 2 else (2, trim) if e < 4 else ((3, trim) if (int(u + v) // 3) % 2 else (1, ramp)) if e < 9 else (2, trim) if e < 10.5 else \
                    (3, trim) if medal < .3 else (1, ramp) if medal < .55 else (2, trim) if medal < .68 else (3, ramp) if medal < .95 else (1, ramp) if medal < 1.08 else (4, ramp) if z < 3 else (2, trim) if 13 < z < 15 else (2, ramp)
            put(p, x, y, c, t - ((x + y) % 2 == 0 and (x * 3 + y * 5) % 7 < 2) * 1 + (y % 4 == 0 and (x + y // 4) % 3 == 0) * .5)
    if kind != 'moon':
        for y in range(10 if kind == 'leaf' else 3, h - (8 if kind == 'leaf' else 0), 2):
            for s in (0, 1):
                for i in range(4):
                    put(p, 3 - i if s == 0 else w + 4 + i, y + (i == 3), LINEN, 2 + (i < 2))
    return p.image(below=1)


def wall_map():
    """Mapa del Velo enmarcado: tierras, rutas con sus sellos y una rosa de los vientos."""
    p = Pix(64, 60, 37)
    base = 54
    beam(p, 2, 4, 62, 44, OAK, 1)
    for y in range(8, 40):
        for x in range(6, 58):
            n = math.sin(x * .28 + 1) + math.cos(y * .34 + x * .09) + .6 * math.sin(x * .61 - y * .4)
            edge = abs(n - .55) < .16
            tint = (LEAF, GOLD, PLUM, TEAL)[(x > 32) + 2 * (y > 24)]
            put(p, x, y, tint if n > .7 else PAPER, 2 + (chip(x // 2, y) > .8) if n > .7 else 0 if edge else 3 - (min(x - 6, 57 - x, y - 8, 39 - y) < 3) - (chip(x // 3, y // 3) > .9))
    path = ((13, 32), (20, 25), (29, 29), (37, 20), (46, 24), (51, 14))
    for a, b in zip(path, path[1:]):
        n = 9
        for i in range(0, n, 2):
            p.dot(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, WINE[2])
    for x, y in path:
        box(p, x - 1, y - 1, x + 2, y + 2, WINE[1]), p.dot(x, y, FIRE[3])
    for i in range(-5, 6):
        put(p, 50 + i, 33, WINE if i else GOLD, 2), put(p, 50, 33 + i * .8, WINE, 2)
    p.ball(50, 33, 2, 2, GOLD)
    for x, y in ((5, 7), (58, 7), (5, 40), (58, 40)):
        disc(p, x, y, 2.4, 2.4, GOLD, 2)
    return done(p, base)


def wall_banner():
    """Estandarte del Velo: paño pesado con pliegues, la luna partida bordada en oro y borlas."""
    p = Pix(50, 66, 41)
    base = 60
    for y in range(6, 54):
        v = (y - 6) / 48
        for x in range(8, 42):
            u = (x - 24.5) / 17
            if y > 53 - abs(u) * 11 and abs(u) > .03 or y > 53:
                if y > 42 + abs(u) * 0 and (53 - y) < (abs(u)) * 11:
                    continue
            wave = math.cos(x * .74 + math.sin(y * .09) * 1.4)
            e = abs(u) > .86 or (53 - abs(u) * 11 - y) < 3
            put(p, x, y, GOLD if e else VIOLET, 2 + (u < 0) - (wave < -.3) if e else 2.2 + wave * .9 - v * .4 - (y < 10) * 1.2)
    for y in range(12, 42):
        for x in range(12, 38):
            d, d2 = math.hypot(x - 24.5, y - 26), math.hypot(x - 28, y - 23.5)
            if d < 10.5 and d2 > 8.6:
                put(p, x, y, GOLD, 3 - (x > 22) - (d > 9.4))
            elif abs(x - 27) + abs(y - 25) * .7 < 3.4:
                put(p, x, y, TEAL, 4 - (x > 27))
    beam(p, 3, 3, 47, 8, GOLD, -1)
    for x in (3, 46):
        disc(p, x, 5, 3.2, 3.2, GOLD, 2)
    for x, y in ((8, 43), (41, 43), (24, 54)):
        box(p, x - 1, y, x + 2, y + 2, GOLD[3])
        for i in range(4):
            p.dot(x - 1, y + 2 + i, GOLD[1]), p.dot(x, y + 2 + i, GOLD[2]), p.dot(x + 1, y + 2 + i, GOLD[1])
    return done(p, base)


def wall_horns():
    """Cornamenta sobre tabla de nogal: astas que se abren con sus candiles y una calavera limpia."""
    p = Pix(70, 66, 43)
    base = 60
    BONE = hx('#5c4a48 #94806c #c4b090 #e8dab8 #fffbe8')
    for y in range(20, 54):
        for x in range(22, 48):
            u, v = abs(x - 34.5) / 12, (y - 20) / 33
            lim = 1 if v < .5 else 1 - ((v - .5) * 2) ** 2.2 * .96
            if u <= lim:
                put(p, x, y, OAK, 5 if u > lim - .17 and x < 35 else 1 if u > lim - .17 else 2 + (x % 6 == 0) * -1)
    def antler(s):
        pts = [(34.5 + s * 4, 29), (34.5 + s * 13, 23), (34.5 + s * 22, 20), (34.5 + s * 28, 12), (34.5 + s * 29, 3)]
        for i in range(81):
            t = i / 80 * 4
            k = min(3, int(t))
            x = pts[k][0] + (pts[k + 1][0] - pts[k][0]) * (t - k)
            y = pts[k][1] + (pts[k + 1][1] - pts[k][1]) * (t - k)
            r = 2.9 - t * .52
            for b in range(-3, 4):
                for a in range(-3, 4):
                    if math.hypot(a, b) <= r:
                        put(p, x + a, y + b, BONE, 3 - (a + b > r * .5) + (a + b < -r * .6) - (i % 9 == 0))
        for x0, y0, x1, y1 in ((11, 24, 9, 11), (19, 21, 17, 7), (26, 15, 21, 5)):
            p.line((34.5 + s * x0, y0), (34.5 + s * x1, y1), BONE[3 if s < 0 else 2], 2), p.line((34.5 + s * x0 + 1, y0 + 1), (34.5 + s * x1 + 1, y1 + 2), BONE[1])
    antler(-1), antler(1)
    for y in range(25, 48):
        for x in range(26, 44):
            v = (y - 25) / 23
            half = 7 - 3.2 * v + (v < .3) * .8
            if abs(x - 34.5) <= half:
                put(p, x, y, BONE, 4 - (x > 36) - (y > 44) - (v > .5) * .4)
    for s in (-1, 1):
        box(p, 34.5 + s * 4 - 1.5, 32, 34.5 + s * 4 + 1.5, 36, DARK[0]), p.dot(34.5 + s * 1.2, 44, DARK[0]), p.dot(34.5 + s * 1.2, 45, DARK[0])
    p.line((34, 27), (34, 40), BONE[2])
    return done(p, base)


ALL = dict(home_bed=home_bed, fireplace=fireplace, bookshelf=bookshelf, desk=desk, armchair=armchair, globe=globe, counter=counter, table=table, game_table=game_table,
           arcon=lambda: chest(OAK, IRON, seed=3), arcon_gold=lambda: chest(WINE, GOLD[:1] + GOLD[:1] + GOLD[1:] + [GOLD[3]], TEAL, 5), coffer=lambda: chest(WOOD, IRON, PLUM, 9), stand=stand, plant=plant, fish_tank=fish_tank,
           rug_moon=lambda: rug(VIOLET, GOLD, 'moon'), rug_ember=lambda: rug(WINE, GOLD, 'step'), rug_leaf=lambda: rug(LEAF, GOLD, 'leaf'), wall_map=wall_map, wall_banner=wall_banner, wall_horns=wall_horns)
if __name__ == '__main__':
    for name, draw in ALL.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            draw().save(os.path.join(ROOT, 'assets', 'world', 'props', name + '.png'), optimize=True)
    print('muebles', len(ALL))
