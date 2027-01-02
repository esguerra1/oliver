"""Lo que se usa al aire libre: taller, pozo, colmenas, comedero, barriles, cofres... con las mismas piezas de obra que houses.py.

  python3 tools/world/yard.py      assets/world/props/{furnace, oven, alembic...}.png

Cada cosa se entiende por cómo está hecha: duelas y aros, tablas con su testa, sillares, herrajes con remaches. Nada de cajas lisas.
"""
import math
import os

from garden import GRASS, INK, LEAF, ROOT, WOOD, Pix, hx
from houses import CLAY, DARK, GLASS, GOLD, LIME, SLATE, STONE, STRAW, beam, bloom, box, chip, cone, dim, front_roof, grass, put, round_wall, slant, stones

IRON = hx('#1f212c #373b4a #565c6e #80889a #b2bac6 #e2e8ec')
FIRE = hx('#b0301c #f0641e #ffa02c #ffd650 #fff6c0')
BRICK = hx('#3a1a22 #6a2a2c #94403a #b85c48 #d88262 #eeb088')
TEAL = hx('#17525c #1f8a8c #44c8bc #a0f4e0 #f0fffa')
PLUM = hx('#3a2160 #6440a0 #9468d8 #c8a4ff #f4e8ff')
ROSE = hx('#4a1c30 #7c2c40 #a84450 #cc6a64 #eaa088 #f8d0b0')
COPPER = hx('#4a2018 #86401f #bc6a30 #e09a54 #f8cc8c #fff0cc')


def disc(p, cx, cy, rx, ry, ramp, tone=3, rim=True):
    """Tapa redonda vista a tres cuartos."""
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d <= 1:
                put(p, x, y, ramp, tone + (d > .72 and y < cy and rim) - (d > .8 and y > cy and rim))


def embers(p, cx, y, w):
    """Brasas: la llama que arde encima es de LiveArt."""
    for x in range(int(cx - w), int(cx + w) + 1):
        for j in range(1 + int(2.6 * chip(x // 2, 4))):
            put(p, x, y - j, FIRE, 1 + 3 * chip(x // 2, j, 7))


def logs(p, cx, y, n=3):
    for i in range(n):
        x = cx + (i - (n - 1) / 2) * 7
        for a in range(-4, 5):
            for b in range(-3, 4):
                d = math.hypot(a / 1.2, b)
                if d < 3.6:
                    put(p, x + a, y - 2 + b, WOOD, 0 if d > 2.9 else 5 if d < 1 else 4 - int(d) % 2)


def hoop(p, cx, y, half, ramp=IRON, sag=2):
    for x in range(int(cx - half), int(cx + half) + 1):
        u = (x - cx) / half
        d = math.sqrt(max(0, 1 - u * u)) * sag
        for j, t in enumerate((3, 2)):
            put(p, x, y + d + j, ramp, t + (u < -.25) + (-.6 < u < -.4) - (u > .5))


def staves(p, cx, base, top, r0, belly, ramp=WOOD, wide=5):
    """Duelas: pared curva de tablas, más ancha en medio."""
    for y in range(int(top), int(base)):
        t = (y - top) / (base - top)
        r = r0 + belly * math.sin(t * math.pi)
        for x in range(int(cx - r), int(cx + r) + 1):
            u = (x - cx) / (r + .5)
            a = (math.asin(max(-1, min(1, u))) / math.pi + .5) * max(4, round(r * 3 / wide))
            tone = 3.7 - 2.2 * max(0, u + .1) + (u < -.35) - (u < -.85) + (chip(int(a), 3) > .6) * .8 - (chip(int(a), y // 3, 5) > .88)
            put(p, x, y, ramp, 1 if a % 1 < .16 else max(1, tone))


# ---------------------------------------------------------------- taller
def furnace():
    """Fragua: boca en arco con brasas, campana de sillares que se cierra hacia el tiro, y el fuelle al lado."""
    p = Pix(104, 128, 3)
    cx, base = 46, 122
    hood = lambda x, y: abs(x - cx) <= 32 - max(0, 80 - y) * .72
    stones(p, cx - 34, 76, cx + 35, base, tall=8, seed=4)
    stones(p, cx - 32, 46, cx + 33, 76, tall=7, seed=9, inside=hood)
    stones(p, cx - 11, 10, cx + 12, 48, tall=7, seed=2)
    dim(p, cx + 18, 46, cx + 36, base, .74), dim(p, cx + 5, 10, cx + 12, 46, .76)
    beam(p, cx - 14, 4, cx + 15, 12, STONE, 1), box(p, cx - 9, 5, cx + 10, 8, DARK[0])
    beam(p, cx - 37, 72, cx + 38, 80, STONE, 1)
    for y in range(84, base):                                                             # la boca, con su arco de ladrillo
        for x in range(cx - 24, cx + 25):
            d = math.hypot((x - cx) / 1., min(0, y - 104) * 1.)
            if d < 18:
                put(p, x, y, DARK, 0 if y < 104 else 1)
            elif d < 24:
                k = math.atan2(min(0, y - 104), x - cx) * 7 if y < 104 else y / 6
                put(p, x, y, BRICK, 0 if k % 1 < .16 or d < 18.9 or d > 23.2 else 3 + (x < cx) - (chip(int(k), 4) > .6))
    for x in range(cx - 17, cx + 18):                                                     # lecho de brasas
        for j in range(int(5 + 3 * chip(x // 3, 2))):
            put(p, x, 117 - j, FIRE, 4 * chip(x // 2, j // 2, 7))
    embers(p, cx, 113, 13)
    beam(p, cx - 27, 117, cx + 28, base + 1, IRON, 1)
    slant(p, (cx - 30, 96), (cx - 27, 70), 2, IRON), slant(p, (cx + 29, 98), (cx + 27, 70), 2, IRON)      # tenazas y atizador colgados
    for y in range(92, 112):                                                              # fuelle de cuero
        half = 9 - abs(y - 101) * .62
        for x in range(int(88 - half), int(88 + half) + 1):
            put(p, x, y, ROSE, 2 + (x < 88) - (y % 4 == 0) * 2 + (y % 4 == 1))
    beam(p, 78, 88, 100, 93, lit=1), beam(p, 78, 111, 100, 116, lit=0), beam(p, 80, 116, 84, base), beam(p, 94, 116, 98, base)
    box(p, 76, 104, 80, 107, IRON[3])
    grass(p, 10, 24, base + 2), grass(p, 76, 102, base + 2)
    return p.image()


def oven():
    """Horno de pan: bóveda de barro con grietas, boca de ladrillo, leña debajo y su pala apoyada."""
    p = Pix(78, 94, 4)
    cx, base = 38, 90
    stones(p, cx - 27, 62, cx + 28, base, tall=7, seed=5)
    dim(p, cx + 14, 62, cx + 28, base, .78)
    for y in range(72, base):
        for x in range(cx - 14, cx + 15):
            if math.hypot(x - cx, min(0, y - 84) * 1.1) < 14:
                p.dot(x, y, DARK[0])
    logs(p, cx, 88, 3), logs(p, cx, 82, 2)
    for y in range(20, 62):
        for x in range(cx - 26, cx + 27):
            u, v = (x - cx) / 26.5, (y - 60) / 38
            if u * u + v * v < 1:
                k = 3.6 - 1.9 * (u * .8 + (v + .9) * .55) + .5 * (chip(x // 6, y // 5, 3) > .7) - (chip(x // 4, y // 3, 5) > .86)
                put(p, x, y, LIME, max(0, k))
    stones(p, cx + 6, 6, cx + 17, 32, tall=6, seed=7), beam(p, cx + 3, 3, cx + 20, 9, STONE, 1)
    for y in range(36, 62):
        for x in range(cx - 18, cx + 19):
            d = math.hypot(x - cx, min(0, y - 54))
            if d < 11:
                p.dot(x, y, DARK[0])
            elif d < 16:
                k = math.atan2(min(0, y - 54), x - cx) * 5 if y < 54 else y / 5
                put(p, x, y, BRICK, 0 if k % 1 < .18 or d < 11.9 or d > 15.3 else 3 + (x < cx) - (chip(int(k), 2) > .6))
    embers(p, cx, 60, 9)
    beam(p, cx - 30, 60, cx + 31, 66, STONE, 1)
    slant(p, (70, 90), (66, 44), 3), disc(p, 66, 38, 5.5, 7, WOOD, 4)
    grass(p, 8, 22, base + 2), grass(p, 54, 72, base + 2)
    return p.image()


def flask(p, cx, y, r, ramp, neck=6):
    for j in range(neck):
        for i in (-1, 0, 1, 2):
            put(p, cx + i, y - r * 2 - j + 2, IRON, 5 - (i > 0))
    put(p, cx, y - r * 2 - neck + 1, WOOD, 3), put(p, cx + 1, y - r * 2 - neck + 1, WOOD, 2)
    p.ball(cx + .5, y - r, r, r, ramp)
    for x in range(int(cx - r), int(cx + r) + 1):
        if (x - cx) ** 2 < r * r * .7:
            put(p, x, y - r * 1.3, ramp, 4)
    put(p, cx - r * .5, y - r * 1.5, ramp, 4)


def alembic():
    """Mesa de alquimia: patas con travesaño, libros y tarros en la balda, y arriba la destilería de cobre goteando en su redoma."""
    p = Pix(92, 92, 5)
    base = 88
    for x in (8, 78):
        beam(p, x, 52, x + 7, base)
    beam(p, 11, 72, 82, 78, lit=-1)
    box(p, 13, 57, 80, 72, DARK[1])
    for i, (c, h) in enumerate(((ROSE, 11), (TEAL, 13), (GOLD, 10), (PLUM, 12), (ROSE, 12))):   # libros
        for y in range(72 - h, 72):
            for j in range(5):
                put(p, 15 + i * 5 + j, y, c, 0 if j == 0 else 2 + (j == 1) - (y in (72 - h + 2, 69)))
    flask(p, 50, 72, 4, PLUM, 3), flask(p, 61, 72, 5, TEAL, 2), flask(p, 72, 72, 4, GOLD, 3)
    for y in range(44, 50):
        for x in range(4, 89):
            k = (x - 4) % 12
            put(p, x, y, WOOD, 1 if k == 0 else 4 - (chip((x - 4) // 12, 3) > .6) + (y == 44))
    beam(p, 3, 49, 90, 55, lit=0)
    for x in range(20, 68):                                                               # paño con borde de oro
        for y in range(44, 58 + (abs(x - 44) % 6 < 3)):
            put(p, x, y, PLUM, 3 if y in (55, 56) else 1 + (y < 49))
    for y in range(40, 47):                                                               # hornillo
        for x in range(24, 41):
            put(p, x, y, IRON, 3 - (x > 34) - 2 * (y in (40, 46)))
    embers(p, 32, 42, 5)
    p.ball(32, 28, 11, 10, COPPER), hoop(p, 32, 26, 11, GOLD)
    for y in range(8, 20):
        half = 3 + max(0, y - 13) * .5
        for x in range(int(32 - half), int(32 + half) + 1):
            put(p, x, y, COPPER, 4 - (x > 32) - (x > 34))
    slant(p, (33, 9), (50, 13), 4, COPPER, 1), slant(p, (50, 13), (59, 30), 4, COPPER)
    flask(p, 59, 46, 7, TEAL, 4)
    flask(p, 76, 45, 5, PLUM, 4), box(p, 70, 42, 72, 45, GOLD[2])
    grass(p, 3, 14, base + 2), grass(p, 74, 88, base + 2)
    return p.image()


def anvil():
    """Yunque de verdad (cuerno, mesa y talón) sobre un tocón zunchado, con el martillo encima y el cubo de templar al lado."""
    p = Pix(74, 58, 6)
    cx, base = 32, 54
    staves(p, cx, base - 2, 32, 13, 1, WOOD, 4), disc(p, cx, 32, 13.5, 5, WOOD, 4), disc(p, cx, 32, 9, 3.2, WOOD, 3), hoop(p, cx, 43, 14)
    for y in range(11, 33):                                                                # cintura y pie
        half = 13 if y < 19 else 7 + abs(y - 24) * .5 if y < 28 else 12
        for x in range(int(cx - half), int(cx + half) + 1):
            put(p, x, y, IRON, 3 - (x > cx + 2) - (x > cx + 8) + (x == int(cx - half)) - (y in (19, 20)))
    for x in range(cx - 24, cx - 12):                                                     # cuerno
        t = (cx - 12 - x) / 12
        for y in range(12, int(20 - 6 * t) + 1):
            put(p, x, y, IRON, 4 - (y > 14) - (y > 17))
    box(p, cx + 13, 11, cx + 19, 17, IRON[2])
    for x in range(cx - 14, cx + 20):
        put(p, x, 9, IRON, 5), put(p, x, 10, IRON, 4), put(p, x, 11, IRON, 4)
    box(p, cx + 13, 10, cx + 15, 12, IRON[0])
    slant(p, (cx - 4, 8), (cx + 15, 3), 3, WOOD, 1)
    beam(p, cx - 9, 1, cx - 1, 9, IRON, 1)
    staves(p, 62, base, 38, 8, .8, WOOD, 4), disc(p, 62, 38, 8.5, 3.4, TEAL, 2), hoop(p, 62, 42, 8.6), hoop(p, 62, 48, 8.8)
    grass(p, 18, 30, base + 2), grass(p, 48, 72, base + 2)
    return p.image()


def workbench():
    """Banco de trabajo: tornillo, serrucho, tablón a medio cepillar y virutas."""
    p = Pix(84, 58, 8)
    base = 54
    for x in (6, 70):
        beam(p, x, 26, x + 8, base)
    slant(p, (12, 50), (70, 32), 4, WOOD, -1), slant(p, (70, 50), (12, 32), 4, WOOD, -1)
    for y in range(16, 23):
        for x in range(3, 82):
            k = (x - 3) % 16
            put(p, x, y, WOOD, 1 if k == 0 else 4 - (chip((x - 3) // 16, 9) > .55) + (y == 16))
    beam(p, 2, 22, 83, 29)
    beam(p, 26, 11, 66, 17, WOOD, 2)
    for i in range(12):
        put(p, 30 + chip(i, 1) * 44, 18 + chip(i, 2) * 4, STRAW, 4)
    beam(p, 8, 9, 20, 18, IRON, 1), slant(p, (9, 20), (22, 6), 3, IRON, 1)
    slant(p, (54, 11), (72, 6), 5, IRON, 1), beam(p, 70, 2, 78, 11)
    for i in range(18):
        put(p, 14 + chip(i, 4) * 54, base - 1 - chip(i, 6) * 3, STRAW, 3 + chip(i, 7))
    grass(p, 2, 16, base + 2), grass(p, 68, 82, base + 2)
    return p.image()


# ---------------------------------------------------------------- la plazuela
def relic_dais():
    """Pedestal: dos gradas redondas de sillares, un fuste corto y el plato con su anillo de runas."""
    p = Pix(92, 62, 7)
    cx = 46
    def drum(y0, y1, r, ry, seed):
        for y in range(y0, y1 + int(ry) + 1):
            for x in range(cx - r, cx + r + 1):
                u = (x - cx) / (r + .5)
                sag = math.sqrt(max(0, 1 - u * u)) * ry
                if y0 <= y - 0 and y <= y1 + sag:
                    a = (math.asin(u) / math.pi + .5) * r / 4.5
                    put(p, x, y, STONE, 0 if a % 1 < .1 or y > y1 + sag - 1 else 3.6 - 2. * max(0, u + .1) - (chip(int(a), seed) > .7))
        disc(p, cx, y0, r, ry, STONE, 4)
        for i in range(0, 360, 1):
            t = math.radians(i)
            put(p, cx + (r - 3) * math.cos(t), y0 + (ry - 1.4) * math.sin(t), STONE, 2 + (math.sin(t) < 0))
    drum(38, 46, 43, 13, 1)
    drum(28, 36, 30, 9, 2)
    drum(14, 26, 17, 5, 3)
    disc(p, cx, 13, 20, 6.4, STONE, 4)
    for i in range(0, 360, 3):
        t = math.radians(i)
        if i % 30 < 20:
            put(p, cx + 15 * math.cos(t), 13 + 4.4 * math.sin(t), PLUM, 3 + (i % 9 == 0))
    disc(p, cx, 13, 8, 2.6, PLUM, 2)
    for i in range(7):
        x = cx - 33 + i * 11
        sag = math.sqrt(max(0, 1 - ((x - cx) / 43) ** 2)) * 13
        for a, b in ((0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (-1, 1), (2, 1)):
            put(p, x + a, 41 + sag + b, PLUM, 3 - (b > 1))
    for x, y in ((8, 50), (80, 49), (70, 56), (20, 56)):
        for i in range(12):
            put(p, x + chip(i, x) * 9 - 4, y - chip(i, y) * 5, LEAF, 2 + 3 * chip(i, 3))
    return p.image()


def well():
    """Pozo: brocal redondo de piedra, pies derechos, torno con su cuerda y cubo, y tejadillo."""
    p = Pix(84, 100, 8)
    cx, base = 42, 94
    round_wall(p, cx, base, 72, 27, 27, STONE, 3)
    disc(p, cx, 72, 28, 9, STONE, 4), disc(p, cx, 72, 22, 6.4, DARK, 0)
    for y in range(72, 79):
        for x in range(cx - 20, cx + 21):
            if ((x - cx) / 21) ** 2 + ((y - 73) / 5.6) ** 2 < 1:
                put(p, x, y, TEAL, 1 + (y > 74) + (chip(x // 4, y) > .8))
    for x in (cx - 27, cx + 20):
        beam(p, x, 30, x + 7, 78, lit=1)
    beam(p, cx - 30, 44, cx + 31, 50), beam(p, cx - 9, 42, cx + 10, 52, lit=1)
    for x in range(cx - 7, cx + 9, 3):
        p.line((x, 43), (x - 1, 50), LIME[3])
    p.line((cx, 52), (cx, 60), LIME[3], 2)
    staves(p, cx, 70, 60, 6, .5, WOOD, 4), disc(p, cx, 60, 6, 2.2, DARK, 1), hoop(p, cx, 63, 6, sag=1)
    slant(p, (cx + 29, 47), (cx + 36, 41), 3, IRON, 1)
    front_roof(p, cx - 31, cx + 32, 8, 34, CLAY, flare=3)
    beam(p, cx - 34, 4, cx + 35, 11, lit=1)
    for x in (cx - 37, cx + 32):
        beam(p, x, 8, x + 6, 38)
    bloom(p, cx - 36, base + 3, 18, 1.3), bloom(p, cx + 18, base + 3, 18, 1.3)
    return p.image()


def beehive():
    """Colmena de paja trenzada sobre su banco."""
    p = Pix(36, 50, 9)
    for x in (5, 26):
        beam(p, x, 36, x + 5, 47)
    for y in range(4, 34):
        half = 13 * math.sqrt(max(0, 1 - ((y - 27) / 24) ** 2)) if y < 27 else 13 - (y - 27) * .3
        for x in range(int(18 - half), int(18 + half) + 1):
            u = (x - 18) / (half + .5)
            sag = math.sqrt(max(0, 1 - u * u)) * 2
            v = (y - sag) % 5
            put(p, x, y, STRAW, max(0, 3.8 - 2 * max(0, u) - 2.2 * (v < 1) + (1 <= v < 2) + (u < -.4) - (chip(x // 2, int(y - sag) // 5, 4) > .8)))
    disc(p, 18, 26, 3.6, 3, DARK, 0)
    beam(p, 1, 33, 35, 39, lit=1)
    for x, y in ((6, 9), (29, 15), (25, 29)):
        box(p, x, y, x + 3, y + 2, GOLD[2]), p.dot(x + 1, y, INK), p.dot(x, y - 1, LIME[4])
    grass(p, 2, 34, 48)
    return p.image()


def trough(full):
    """Comedero de tablas con cantos de hierro."""
    p = Pix(66, 36, 10)
    for x in (6, 52):
        beam(p, x, 20, x + 7, 33)
    box(p, 3, 8, 63, 16, DARK[1])
    if full:
        for i in range(150):
            x, y = 5 + chip(i, 1) * 55, 13 - chip(i, 2) * 8 * math.sin(chip(i, 1) * math.pi)
            put(p, x, y, (STRAW, GOLD, LEAF, ROSE)[int(chip(i, 3) * 4)], 2 + 3 * chip(i, 5)), put(p, x + 1, y, STRAW, 3)
    beam(p, 2, 12, 64, 20, lit=1), beam(p, 3, 19, 63, 27)
    for x in (2, 31, 59):
        box(p, x, 11, x + 5, 27, IRON[1]), box(p, x + 1, 12, x + 3, 26, IRON[3])
        p.dot(x + 2, 15, IRON[5]), p.dot(x + 2, 23, IRON[5])
    grass(p, 2, 62, 34)
    return p.image()


def mailbox():
    p = Pix(34, 52, 11)
    beam(p, 13, 22, 20, 48, lit=1)
    slant(p, (16, 34), (26, 24), 3)
    for y in range(4, 23):
        half = 13 if y > 12 else 13 * math.sqrt(max(0, 1 - ((12 - y) / 9) ** 2))
        for x in range(int(17 - half), int(17 + half) + 1):
            put(p, x, y, ROSE, 3 + (y < 9) + (x < 9) - (x > 22) - (y > 19) - 3 * (y == 22 or x == 8 and y > 6))
    box(p, 13, 11, 25, 13, DARK[0]), box(p, 13, 13, 25, 14, GOLD[2])
    beam(p, 28, 3, 32, 15, GOLD), box(p, 27, 3, 29, 8, GOLD[2])
    bloom(p, 4, 49, 24, 1.4)
    return p.image()


# ---------------------------------------------------------------- almacén
def barrel():
    p = Pix(28, 36, 12)
    staves(p, 14, 32, 7, 10, 2.4), disc(p, 14, 7, 10.4, 3.8, WOOD, 4), disc(p, 14, 7.4, 8, 2.6, WOOD, 2)
    for x in (9, 14, 19):
        p.line((x, 5), (x, 9), WOOD[1])
    hoop(p, 14, 11, 11.6), hoop(p, 14, 26, 11.4)
    for x in range(6, 23):
        put(p, x, 32 + math.sqrt(max(0, 1 - ((x - 14) / 10) ** 2)) * 1.6, WOOD, 2 - (x > 16))
    return p.image()


def crate():
    """Cajón claveteado con aspa: tapa arriba, costado abajo."""
    p = Pix(32, 34, 13)
    for y in range(2, 12):
        for x in range(2, 30):
            put(p, x, y, WOOD, 1 if (y - 2) % 5 == 4 else 5 - (chip(y // 5, x // 11) > .6))
    box(p, 2, 12, 30, 32, WOOD[1])
    for y in range(13, 31):
        for x in range(4, 28):
            put(p, x, y, WOOD, 1 if (y - 13) % 6 == 5 else 3 - (x > 20))
    slant(p, (5, 30), (26, 14), 4, WOOD, 1)
    beam(p, 1, 11, 31, 16, lit=1), beam(p, 1, 28, 31, 33), beam(p, 1, 11, 6, 33, lit=1), beam(p, 26, 11, 31, 33)
    for x in (3, 28):
        for y in (13, 30):
            p.dot(x, y, IRON[5])
    return p.image()


def coffer():
    """Arcón: tapa abombada de tablas, cantoneras de hierro y cerradura."""
    p = Pix(46, 38, 14)
    for y in range(3, 19):
        half = 21 if y > 8 else 21 - (8 - y) * .6
        for x in range(int(23 - half), int(23 + half) + 1):
            put(p, x, y, WOOD, 5 - (y > 6) - (y > 11) - (y > 15) - 2 * ((y - 3) % 5 == 4) - (x > 36))
    box(p, 2, 19, 44, 35, WOOD[2])
    for y in range(20, 35):
        for x in range(3, 43):
            put(p, x, y, WOOD, 1 if (y - 20) % 7 == 6 else 3 - (x > 32) - (chip(x // 9, (y - 20) // 7) > .7))
    box(p, 1, 17, 45, 21, IRON[1]), box(p, 2, 18, 44, 19, IRON[4])
    for x in (2, 12, 30, 39):
        box(p, x, 4, x + 5, 35, IRON[1]), box(p, x + 1, 4, x + 3, 34, IRON[3]), box(p, x + 1, 4, x + 2, 12, IRON[4])
        for y in (7, 14, 24, 31):
            p.dot(x + 2, y, IRON[5])
    beam(p, 19, 15, 28, 27, GOLD, -1), box(p, 22, 19, 25, 22, DARK[0]), box(p, 23, 21, 24, 24, DARK[0])
    return p.image()


def bale(p, x0, y0, w=24, d=8, h=12):
    """Paca: pajas peinadas, cuerda doble."""
    for y in range(y0, y0 + d + h):
        for x in range(x0, x0 + w):
            lid = y < y0 + d
            cord = (x - x0) in (6, w - 8)
            k = chip(x // (1 if lid else 3), y // (2 if lid else 1), x0)
            put(p, x, y, WOOD if cord else STRAW, (3 if lid else 2) if cord else (4 if lid else 2.6) + (k > .7) - (k < .25) - (x > x0 + w * .75) * (not lid) - (y == y0 + d))
    for x in range(x0 - 1, x0 + w + 1, 2):
        if chip(x, y0) > .5:
            put(p, x, y0 - 1, STRAW, 4), put(p, x + 1, y0 + d + h, STRAW, 2)
    for y in range(y0, y0 + d + h):
        p.dot(x0 - 1, y, INK), p.dot(x0 + w, y, INK)
    for x in range(x0, x0 + w):
        p.dot(x, y0 + d + h, INK) if chip(x, 3) > .3 else None


def hay():
    p = Pix(58, 48, 15)
    bale(p, 4, 24), bale(p, 30, 25), bale(p, 17, 6)
    return p.image()


def pumpkins():
    p = Pix(56, 34, 16)
    ramp = hx('#7a2c18 #b8481c #e8742a #ffa044 #ffd080')
    for cx, cy, r in ((15, 17, 10), (41, 18, 9), (28, 23, 11)):
        for y in range(int(cy - r * .8), int(cy + r * .85) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                u, v = (x - cx) / (r + .5), (y - cy) / (r * .85)
                if u * u + v * v <= 1:
                    rib = abs((u / math.sqrt(max(.05, 1 - v * v * .8)) * 2.4 + 9) % 1 - .5) * 2
                    put(p, x, y, ramp, max(0, 2.6 - 1.3 * u - 1.1 * v - 1.4 * (rib > .78)))
        beam(p, cx - 1, cy - r * .8 - 5, cx + 3, cy - r * .8 + 2, LEAF, 0)
    for x, y in ((6, 30), (48, 31), (20, 31)):
        disc(p, x, y - 1, 6, 2.8, LEAF, 3)
    return p.image()


def urn():
    """Ánfora de barro con friso."""
    p = Pix(28, 38, 17)
    for y in range(3, 35):
        t = (y - 3) / 32
        half = 6 if y < 5 else 4.5 if y < 9 else 4.5 + 7.5 * math.sin(min(1, (t - .18) / .5) * math.pi / 2) if t < .6 else 12 - 6 * ((t - .6) / .4) ** 1.6
        for x in range(int(14 - half), int(14 + half) + 1):
            u = (x - 14) / (half + .5)
            put(p, x, y, BRICK, max(1, 3.9 - 2.4 * max(0, u) + (-.65 < u < -.3) - (u < -.85)))
            if y in (17, 23):
                put(p, x, y, LIME, 3 - 2 * (u > .4))
            if 18 <= y <= 22 and (x + y) % 6 < 2:
                put(p, x, y, LIME, 3 - 2 * (u > .4))
    for s in (-1, 1):
        p.line((14 + s * 5, 6), (14 + s * 9, 9), BRICK[2], 2), p.line((14 + s * 9, 9), (14 + s * 9, 14), BRICK[2], 2)
    disc(p, 14, 3.5, 6, 2, DARK, 0)
    return p.image()


def lantern():
    """Farol de camino: poste con jabalcón y farol de hierro."""
    p = Pix(38, 46, 18)
    beam(p, 8, 4, 14, 43, lit=1), beam(p, 5, 7, 31, 12, lit=1), slant(p, (13, 21), (23, 12), 3)
    p.line((26, 12), (26, 16), IRON[3])
    box(p, 20, 17, 33, 30, IRON[0]), box(p, 21, 16, 32, 18, IRON[3]), box(p, 22, 14, 31, 16, IRON[1])
    for y in range(19, 28):
        for x in range(21, 32):
            put(p, x, y, GLASS, 4 - min(3, int(math.hypot(x - 26, y - 23) / 1.9)))
    for y in range(18, 29):
        p.dot(26 if y < 20 else 21, y, IRON[1]), p.dot(31, y, IRON[1])
    box(p, 20, 28, 33, 30, IRON[3])
    stones(p, 4, 39, 19, 45, tall=6, seed=3), grass(p, 2, 21, 45)
    return p.image()


ALL = dict(furnace=furnace, oven=oven, alembic=alembic, anvil=anvil, workbench=workbench, relic_dais=relic_dais, well=well, beehive=beehive, trough=lambda: trough(False), trough_full=lambda: trough(True),
           mailbox=mailbox, barrel=barrel, crate=crate, coffer=coffer, hay=hay, pumpkins=pumpkins, urn=urn, lantern=lantern)
if __name__ == '__main__':
    for name, draw in ALL.items():
        draw().save(os.path.join(ROOT, 'assets', 'world', 'props', name + '.png'), optimize=True)
    print('patio', len(ALL))
