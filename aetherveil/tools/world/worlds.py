"""Casas y establos nacidos de las tierras del Velo: dunas, fragua, arrecife y porcelana.

  python3 tools/world/worlds.py      assets/world/props/{cabin_*, barn_*}.png y sus máscaras para teñir

Cada uno se reconoce por la silueta: cúpulas bajas, una chimenea enorme, una caracola en espiral y tejados que levantan las puntas.
Las piezas de obra están en houses.py y styles.py.
"""
import math

from garden import GRASS
from houses import (CAP, DARK, FLESH, GLASS, GOLD, INK, LEAF, LIME, SAND, STONE, TAGS, TRIM, WOOD, Build, barrel, beam, bloom, box, chip, dim, door, finial, front_roof, grass, hx, ivy, lamp,
                    planter, put, save, slant, stones, tile)
from styles import arch, band, crystal, mouth, ring_arch, round_window, steps
from yard import FIRE, IRON

ADOBE = hx('#7a4a34 #a8704a #cf9a66 #e6bd88 #f5dcae #fff0cc')
GLAZE = hx('#123444 #1c5868 #2c8490 #4fb0b0 #8cd8c8 #d4f6e4')
BASALT = hx('#17141f #292633 #3c3846 #524d5a #6d6670 #8f8688')
RUST = hx('#26141a #4a2224 #74322c #9c4836 #c4684a #ea9a6c')
PEARL = hx('#6a4668 #a06c88 #d098a4 #ecc0b8 #fbe0d0 #fff6ea')
REEF = hx('#5e1c3a #a03452 #dc5c68 #ff8f80 #ffc0a4')
JADE = hx('#10302e #1c5048 #2e7664 #4f9e80 #86c8a0 #ccf0cc')
CHINA = hx('#8e8ca8 #b4b4ca #d4d6e2 #ecedf2 #fbfaf8 #ffffff')
LACQUER = hx('#3a1018 #6a1c26 #9a2c30 #c44a40 #e88060')
TAGS.update({id(r): part for part, ramps in ((1, (GLAZE, RUST, PEARL, JADE)), (2, (ADOBE, BASALT, CHINA)), (3, (LACQUER, REEF))) for r in ramps})


# ---------------------------------------------------------------- dunas
def adobe(p, x0, x1, top, base, seed=0, vigas=True):
    """Bloque de barro: esquinas comidas por el viento, pretil escalonado y cabezas de viga con su sombra."""
    for y in range(top - 6, base + 1):
        for x in range(x0, x1):
            a, b = x - x0, x1 - 1 - x
            merlon = ((x - x0) // 7) % 2 == 0
            if y < top and not merlon or y < top + 5 and min(a, b) < 3 - (y - top + 6) // 4:
                continue
            u = a / (x1 - x0)
            t = 3.7 - 1.5 * u + (y < top + 2) - .9 * (b < 4) - .8 * (y > base - 5) + .7 * (a < 2)
            t -= (chip(x // 9, y // 5, seed) > .86) * .8 - (chip(x // 6, y // 3, seed + 4) > .9) * .7
            put(p, x, y, ADOBE, t)
            if y in (top + 4, top + 5):
                put(p, x, y, ADOBE, 1 if y == top + 5 else 5 - 2 * u)
    if vigas:
        for x in range(x0 + 6, x1 - 6, 11):
            for j in range(5):                                                             # sombra que cae en diagonal
                dim(p, x + 2 + j, top + 13 + j, x + 5 + j, top + 14 + j, .7)
            box(p, x - 1, top + 9, x + 4, top + 14, INK), box(p, x, top + 10, x + 3, top + 13, WOOD[3]), p.dot(x, top + 10, WOOD[5])


def dome(p, cx, eave, r, high, ramp=GLAZE):
    """Cúpula de loza: gajos que se cierran arriba, hiladas y aro de oro."""
    for y in range(int(eave - high), int(eave) + 5):
        for x in range(int(cx - r), int(cx + r) + 1):
            u = (x - cx) / (r + .5)
            v = (eave - y) / high
            edge = math.sqrt(max(0, 1 - max(0, v) ** 2)) * (1 + .07 * math.sin(max(0, v) * math.pi))
            if abs(u) > edge or y > eave + 4 * math.sqrt(max(0, 1 - u * u)):
                continue
            k = (math.asin(max(-1, min(1, u / max(.02, edge)))) / math.pi + .5) * 9
            row = (v + .06 * (1 - u * u)) * high / 6
            t = 3.3 - 1.9 * u + 1.2 * max(0, v) - 1.5 * (k % 1 < .12) - .8 * (row % 1 < .18) + (chip(int(k), int(row)) > .78)
            put(p, x, y, ramp, max(0, t))
    band(p, cx, eave - 1, r + 1, GOLD, 3)
    finial(p, cx, eave - high + 3)


def keyhole(p, cx, base, w=20, h=32):
    """Puerta de herradura con dovelas de dos colores."""
    r = w * .62
    top = base - h
    for y in range(int(top - 7), base + 1):
        for x in range(int(cx - r) - 7, int(cx + r) + 8):
            d = math.hypot(x - cx, y - top - r)
            leg_ = y > top + r * 1.55
            inside = d < r or leg_ and abs(x - cx) < w * .46
            rim = d < r + 5 if not leg_ else abs(x - cx) < w * .46 + 5
            if inside:
                i = int(x - cx + 40) % 5
                put(p, x, y, WOOD, 2 + (i == 1) - 2 * (i == 0) - (d > r - 2.5 and not leg_) + (y > base - 4) * 0)
            elif rim:
                a = int((math.atan2(y - top - r, x - cx) + 7) * 4.2) if not leg_ else int(y // 6)
                put(p, x, y, GLAZE if a % 2 else TRIM, 3 - (x > cx))
    for y in (top + 9, base - 9):
        box(p, cx - w * .4, y, cx + w * .4, y + 2, GOLD[1]), box(p, cx - w * .4, y, cx + w * .4, y + 1, GOLD[2])
    box(p, cx + 4, base - 17, cx + 6, base - 13, GOLD[3])


def niche(p, cx, y, w=7, h=13):
    """Ventanita con luz y celosía."""
    for j in range(-2, h + 2):
        for i in range(-w // 2 - 2, w // 2 + 3):
            cut = math.hypot(i / (w / 2 + .5), min(0, j - w / 2) / (w / 2 + .5))
            if cut <= 1 and 0 <= j < h:
                put(p, cx + i, y + j, GLASS, 0 if (i + j) % 4 == 0 or (i - j) % 4 == 0 else 3 - j * 2 // h)
            elif cut < 1.5:
                put(p, cx + i, y + j, ADOBE, 1 if i > 0 or j < 0 else 5)


def awning(p, x0, x1, y, drop=12):
    """Toldo a rayas con puntas, en dos palos."""
    for s in (x0 + 2, x1 - 4):
        beam(p, s, y + 4, s + 3, y + 34, WOOD, 1)
    for x in range(x0 - 2, x1 + 2):
        k = (x - x0 + 2) // 6
        sag = 3 * math.sin((x - x0) / (x1 - x0) * math.pi)
        for j in range(drop + int(3 - abs((x - x0 + 2) % 6 - 2.5))):
            put(p, x, y + j * .9 + sag * j / drop, CAP if k % 2 else TRIM, 4 - j * 2.6 / drop - (x > x1 - 8))
    dim(p, x0, y + drop + 4, x1, y + drop + 10, .7)


def pot(p, x, y, r=5, plant=True):
    """Tinaja con cacto."""
    if plant:
        for j in range(14):
            for i in range(-2, 3):
                put(p, x + i, y - r * 2 - j, LEAF, 4 - (i > 0) - (i > 1) - (i == -2) * 0 + (j == 13))
        for s, h in ((-1, 5), (1, 8)):
            for j in range(6):
                put(p, x + s * 4, y - r * 2 - h - j, LEAF, 3 - s), put(p, x + s * 5, y - r * 2 - h - j, LEAF, 2 - s)
            put(p, x + s * 3, y - r * 2 - h, LEAF, 2)
        p.dot(x, y - r * 2 - 15, REEF[3]), p.dot(x + 1, y - r * 2 - 14, REEF[2]), p.dot(x - 1, y - r * 2 - 14, REEF[4])
    for j in range(r * 2 + 1):
        w = r * (.62 + .5 * math.sin(min(1, j / (r * 2)) * math.pi * .9 + .1))
        for i in range(-int(w), int(w) + 1):
            put(p, x + i, y - r * 2 + j, CAP if 3 < j < 6 else ADOBE, 3 - i / w * 1.4 - (j > r * 2 - 2) + (j == 0))


def dunes(level):
    w, h = ((150, 132), (222, 168), (292, 208))[level - 1]
    p = Build(w, h, 70 + level)
    base = h - 14
    if level == 1:
        adobe(p, 20, 62, base - 42, base - 4, 2), niche(p, 40, base - 30)
        dome(p, 84, base - 62, 31, 32), adobe(p, 48, 122, base - 62, base, 1)
        keyhole(p, 84, base + 1), niche(p, 60, base - 42), niche(p, 109, base - 42)
        awning(p, 116, 146, base - 34)
        pots, cx = ((28, 6), (132, 7), (54, 9)), 84
    elif level == 2:
        dome(p, 46, base - 78, 24, 28), adobe(p, 20, 72, base - 78, base - 5, 4)
        for y in (base - 64, base - 32):
            niche(p, 36, y), niche(p, 56, y)
        adobe(p, 134, 196, base - 46, base - 4, 2)
        for x in (158, 180):
            niche(p, x, base - 32)
        dome(p, 104, base - 74, 42, 44), adobe(p, 54, 154, base - 74, base, 1)
        arch(p, 104, base - 60, 9, 12, False)
        keyhole(p, 104, base + 1, 22, 35), niche(p, 72, base - 46, 8, 15), niche(p, 137, base - 46, 8, 15)
        awning(p, 178, 216, base - 36)
        pots, cx = ((14, 4), (62, 10), (146, 10), (190, 9), (205, 6)), 104
    else:
        for x, k in ((40, 4), (252, 6)):
            dome(p, x, base - 110, 23, 30), adobe(p, x - 25, x + 26, base - 110, base - 5, k)
            for y in (base - 96, base - 64, base - 32):
                niche(p, x - 9, y), niche(p, x + 10, y)
        for a, b in ((60, 110), (182, 232)):
            adobe(p, a, b, base - 62, base - 3, a), niche(p, a + 16, base - 46, 8, 15), niche(p, b - 16, base - 46, 8, 15)
        dome(p, 146, base - 96, 54, 62), adobe(p, 90, 202, base - 96, base, 1)
        for x in (118, 146, 174):
            arch(p, x, base - 80, 9, 14, False)
        keyhole(p, 146, base + 1, 24, 40), niche(p, 110, base - 46, 9, 17), niche(p, 182, base - 46, 9, 17)
        awning(p, 54, 92, base - 34), awning(p, 200, 238, base - 34)
        pots, cx = ((16, 5), (72, 9), (100, 12), (192, 12), (220, 9), (276, 5)), 146
    lamp(p, cx - 20, base - 32), lamp(p, cx + 21, base - 32)
    steps(p, cx, base + 1, 15)
    for i, (x, d) in enumerate(pots):
        pot(p, x, base + d, 5 + i % 2, i % 3 != 1)
    grass(p, 8, cx - 30, base + 10), grass(p, cx + 30, w - 8, base + 10)
    return p


def caravan(level):
    """Establo de las dunas: patio de barro con portal y toldo."""
    w, h = ((112, 104), (148, 128))[level - 1]
    p = Build(w, h, 80 + level)
    base, cx = h - 9, w // 2
    if level > 1:
        for s in (-1, 1):
            dome(p, cx + s * 54, base - 66, 13, 17), adobe(p, cx + s * 54 - 15, cx + s * 54 + 16, base - 66, base - 2, 3 + s), niche(p, cx + s * 54, base - 48), niche(p, cx + s * 54, base - 24)
    r = (34, 40)[level - 1]
    dome(p, cx, base - (50, 58)[level - 1], r - 8, (30, 38)[level - 1]), adobe(p, cx - r - 6, cx + r + 7, base - (50, 58)[level - 1], base, 1)
    wide, tall = (16, 20)[level - 1], (33, 38)[level - 1]
    mouth(p, cx, base + 2, wide, tall, None, True), ring_arch(p, cx, base + 2, wide, tall, GLAZE)
    for s in (-1, 1):
        lamp(p, cx + s * (wide + 11), base - 30)
    pot(p, cx - r - 2, base + 4, 5), grass(p, 4, cx - wide - 6, base + 5), grass(p, cx + wide + 8, w - 4, base + 5)
    return p


# ---------------------------------------------------------------- fragua
def basalt(p, x0, y0, x1, y1, seed=3, veins=3):
    """Bloques de basalto; por algunas juntas asoma la lava."""
    stones(p, x0, y0, x1, y1, BASALT, 10, seed)
    for k in range(veins):
        x, y = x0 + 5 + chip(k, seed) * (x1 - x0 - 12), y1 - 3 - chip(seed, k) * (y1 - y0) * .35
        for i in range(9 + int(chip(k, seed, 2) * 9)):
            if x0 + 1 < x < x1 - 2 and y > y0 + 3:
                p.dot(x, y, FIRE[3 if i % 4 == 0 else 2]), p.dot(x + 1, y, FIRE[1])
            x, y = x + chip(i, k, seed) * 3 - 1.3, y - (chip(k, i, 7) > .35)


def grate(p, cx, y0, w, h, round_=True):
    """Ventana de horno: reja de hierro con fuego detrás."""
    for y in range(y0 - 3, y0 + h + 3):
        for x in range(int(cx - w / 2) - 3, int(cx + w / 2) + 4):
            d = math.hypot((x - cx) / (w / 2), min(0, y - y0 - w / 2) / (w / 2)) if round_ else abs(x - cx) / (w / 2)
            if d <= 1 and y0 <= y < y0 + h:
                bar = int(x - cx + 30) % 4 == 2 or (y - y0) % 7 == 5
                put(p, x, y, IRON if bar else FIRE, 1 if bar else 1 + 3 * (y - y0) / h + (chip(x // 2, y // 2) > .6))
            elif d < 1 + 6.5 / w:
                put(p, x, y, IRON, 3 - (x > cx) - (y > y0 + h))


def stack(p, cx, base, top, w, rings=3):
    """Chimenea de horno: se estrecha al subir, con aros de hierro y boca encendida."""
    for y in range(top, base):
        half = w / 2 * (1 - .28 * (base - y) / (base - top))
        row = y // 8
        for x in range(int(cx - half), int(cx + half) + 1):
            u = (x - cx) / half
            i = (x + row % 2 * 5) % 10
            put(p, x, y, BASALT, 0 if y % 8 == 0 or i == 0 or abs(u) > .97 else 3.4 - 1.6 * u + (chip(row, (x + row % 2 * 5) // 10) > .7))
    for k in range(rings):
        y = top + 10 + (base - top - 14) * k // rings
        half = w / 2 * (1 - .28 * (base - y) / (base - top)) + 2
        for x in range(int(cx - half), int(cx + half) + 1):
            for j in range(5):
                put(p, x, y + j, IRON, 0 if j in (0, 4) else 4 - j - (x > cx + half * .3)) if j else p.dot(x, y, INK)
            if int(x - cx + 50) % 7 == 0:
                p.dot(x, y + 2, GOLD[2])
    half = w * .36 + 4
    beam(p, cx - half, top - 2, cx + half + 1, top + 6, IRON, 1)
    box(p, cx - half + 3, top - 4, cx + half - 2, top, DARK[0]), box(p, cx - half + 5, top - 3, cx + half - 4, top, FIRE[2]), box(p, cx - half + 8, top - 3, cx + half - 7, top - 1, FIRE[4])


def forge_wing(p, x0, x1, base, wall, roof, seed=1, lights=()):
    """Cuerpo de basalto con tejado de chapa roja, muy inclinado, y remaches en el alero."""
    top = base - wall
    basalt(p, x0, top, x1, base, seed, 1 + (x1 - x0) // 26)
    for x in lights:
        grate(p, x, top + 13, 11, min(18, wall - 20))
    for x in (x0, x1 - 7):
        beam(p, x, top, x + 7, base + 1, IRON, 0)
    dim(p, x0, top, x1, top + 9, .55)
    front_roof(p, x0 - 7, x1 + 7, top - roof, top + 4, RUST, (11, 11), 2)
    beam(p, x0 - 10, top + 4, x1 + 10, top + 10, IRON, 1)
    for x in range(x0 - 6, x1 + 8, 8):
        p.dot(x, top + 6, GOLD[2])
    beam(p, x0 - 11, top - roof - 6, x1 + 11, top - roof + 2, IRON, 1)
    for s in (x0 - 9, x1 + 5):                                                           # puntas
        slant(p, (s + 2, top - roof), (s + 2, top - roof - 14), 4, IRON, 1)
    return top


def iron_door(p, cx, base, w, h):
    for y in range(base - h, base + 1):
        for x in range(int(cx - w / 2) - 4, int(cx + w / 2) + 5):
            d = math.hypot((x - cx) / (w / 2), min(0, y - base + h - w * .3) / (w * .4))
            if d <= 1:
                i = int(x - cx + 50) % 9
                hinge = (y - base + h) in (14, 15, 16, h - 9, h - 8, h - 7)
                put(p, x, y, IRON, 2.6 - (x > cx) * .6 - (i == 0) * 1.6 + hinge * 1.2)
                if hinge and i == 4 and (y - base + h) in (15, h - 8):
                    p.dot(x, y, GOLD[3])
            elif d < 1 + 8 / w:
                put(p, x, y, BASALT, 5 - (x > cx) - 3 * (int(math.atan2(y - base + h * .4, x - cx) * 5) % 2 == 0) * (y < base - h * .5))
    grate(p, cx, base - h + 9, 10, 7, False)


def coals(p, x, y):
    """Cubo de brasas."""
    for j in range(9):
        for i in range(-6 + j // 4, 7 - j // 4):
            put(p, x + i, y - 8 + j, IRON, 3 - (i > 1) - (j > 6))
    for i in range(-5, 6):
        for j in range(3):
            put(p, x + i, y - 10 + j - (abs(i) < 3), FIRE, 1 + 3 * chip(i, j, x))


def forge(level):
    w, h = ((152, 158), (218, 190), (290, 232))[level - 1]
    p = Build(w, h, 90 + level)
    base = h - 14
    if level == 1:
        stack(p, 122, base - 10, 14, 30, 3)
        forge_wing(p, 24, 112, base, 50, 48, 1, (42, 96))
        cx = 69
        iron_door(p, cx, base + 1, 24, 36)
        extra = ((130, 6), (18, 7))
    elif level == 2:
        stack(p, 168, base - 30, 12, 36, 4)
        forge_wing(p, 134, 200, base - 5, 42, 36, 4, (156, 178))
        forge_wing(p, 24, 138, base, 62, 56, 1, (44, 118))
        cx = 81
        iron_door(p, cx, base + 1, 28, 42), grate(p, cx, base - 58, 18, 12)
        extra = ((148, 8), (16, 8), (206, 6))
    else:
        stack(p, 62, base - 40, 30, 36, 4), stack(p, 232, base - 40, 30, 36, 4)
        forge_wing(p, 18, 98, base - 6, 50, 44, 4, (40, 74)), forge_wing(p, 194, 274, base - 6, 50, 44, 6, (218, 252))
        stack(p, 146, base - 90, 8, 40, 3)
        forge_wing(p, 84, 208, base, 76, 66, 1, (106, 186))
        cx = 146
        iron_door(p, cx, base + 1, 34, 48), grate(p, cx, base - 72, 24, 15)
        grate(p, 106, base - 26, 11, 13, False), grate(p, 186, base - 26, 11, 13, False)
        extra = ((74, 9), (218, 9), (12, 5), (280, 5))
    for s in (-1, 1) if level > 1 else ():
        lamp(p, cx + s * (20 + level * 2), base - 34 - level * 2)
    steps(p, cx, base + 1, 16 + level)
    for x, d in extra:
        coals(p, x, base + d)
    grass(p, 8, cx - 30, base + 9), grass(p, cx + 30, w - 8, base + 9)
    return p


def foundry(level):
    """Establo de la fragua: los animales duermen al calor del horno."""
    w, h = ((118, 124), (146, 150))[level - 1]
    p = Build(w, h, 100 + level)
    base, cx = h - 9, w // 2
    half = (44, 56)[level - 1]
    for s in ((1,), (-1, 1))[level - 1]:
        stack(p, cx + s * (half - 8), base - 50, 10, 24, 2)
    forge_wing(p, cx - half, cx + half + 1, base, (46, 54)[level - 1], (38, 46)[level - 1], 2)
    wide, tall = (16, 20)[level - 1], (32, 38)[level - 1]
    mouth(p, cx, base + 2, wide, tall, None, True), ring_arch(p, cx, base + 2, wide, tall, IRON)
    for s in (-1, 1):
        grate(p, cx + s * (half - 14), base - 28, 10, 15)
    coals(p, cx - wide - 14, base + 4), grass(p, 4, cx - wide - 6, base + 5), grass(p, cx + wide + 8, w - 4, base + 5)
    return p


# ---------------------------------------------------------------- arrecife
def conch(p, cx, base, r, high, lean=0., seed=0, turns=5):
    """Caracola de pie: vueltas que se estrechan, costillas que siguen la curva, costura honda y punta de nácar."""
    k = .68
    unit = high / sum(k ** i for i in range(turns))
    whorls, y = [], base
    for i in range(turns):
        whorls.append((y, unit * k ** i, r * (.72 ** i), cx + lean * (base - y)))
        y -= unit * k ** i
    for i, (y1, tall, rad, x0) in reversed(list(enumerate(whorls))):
        for y in range(int(y1 - tall * 1.18), int(y1 + rad * .16) + 1):
            for x in range(int(x0 - rad) - 1, int(x0 + rad) + 2):
                u = (x - x0) / (rad + .5)
                if abs(u) > 1:
                    continue
                tilt = u * rad * .13
                v = (y1 - y + tilt) / tall + .14 * (1 - u * u) - .14
                bulge = math.sqrt(max(0, 1 - ((v - .42) / .64) ** 2))
                if abs(u) > bulge or v < -.16 * math.sqrt(1 - u * u) - .05 or v > 1.06:
                    continue
                a = math.asin(max(-1, min(1, u / max(.05, bulge)))) / math.pi * (11 - i)
                rib = math.cos((a + v * .8 + seed) * math.tau)
                t = 3.4 - 1.5 * u + 1.0 * math.sin(min(1, max(0, v)) * math.pi) - .6 + .8 * rib - 1.7 * (v < .07) - .5 * (v > .9)
                stripe = .58 < v < .68 or .36 < v < .4
                put(p, x, y, REEF if stripe else PEARL, max(0, t - .5) if stripe else max(0, t))
    top = whorls[-1]
    for j in range(7):
        for i in range(-(j // 2), j // 2 + 1):
            put(p, top[3] + i, top[0] - top[1] - 5 + j, PEARL, 5 - (i > 0))
    return whorls


def coral(p, x, y, tall=20, seed=0, ramp=REEF):
    """Rama de coral que se bifurca."""
    def grow(a, b, turn, long, thick):
        ex, ey = a + math.sin(turn) * long, b - math.cos(turn) * long
        for i in range(int(long * 2)):
            q = i / (long * 2)
            for o in range(-thick, thick + 1):
                put(p, a + (ex - a) * q + o, b + (ey - b) * q, ramp, 3 - (o > 0) - (o == thick and thick > 0) + (o < 0))
        if thick > 0 and long > 3:
            grow(ex, ey, turn - .5 - chip(seed, long) * .3, long * .72, thick - (chip(seed, long, 2) > .4)), grow(ex, ey, turn + .5 + chip(long, seed) * .3, long * .66, thick - 1)
        else:
            p.dot(ex, ey, ramp[-1]), p.dot(ex + 1, ey, ramp[-2])
    grow(x, y, chip(seed) * .3 - .15, tall * .42, 2)


def pearl(p, x, y, r=4):
    for b in range(-r, r + 1):
        for a in range(-r, r + 1):
            d = math.hypot(a, b)
            if d <= r + .2:
                p.dot(x + a, y + b, INK) if d > r - .7 else put(p, x + a, y + b, CHINA, 4 - (a + b) / r * 1.3)
    p.dot(x - r // 3, y - r // 3, CHINA[5])


def shell_door(p, cx, base, w, h):
    """Boca de la caracola: labio de nácar y hoja redonda."""
    for y in range(base - h - 6, base + 1):
        for x in range(int(cx - w / 2) - 7, int(cx + w / 2) + 8):
            d = math.hypot((x - cx) / (w / 2), min(0, y - base + h * .55) / (h * .45))
            if d <= 1:
                i = int(x - cx + 50) % 5
                put(p, x, y, WOOD, 2 + (i == 1) - 2 * (i == 0) - (d > .86))
            elif d < 1 + 11 / w:
                a = math.atan2(y - base + h * .5, x - cx) * 6
                put(p, x, y, PEARL, 5 - 2 * (x > cx) - 1.6 * (d > 1 + 9 / w) - (a % 1 < .2))
    round_window(p, cx, base - h + 11, 4)
    box(p, cx + w // 2 - 5, base - 15, cx + w // 2 - 3, base - 12, GOLD[2])


def reef(level):
    w, h = ((146, 154), (216, 192), (290, 236))[level - 1]
    p = Build(w, h, 110 + level)
    base = h - 14
    if level == 1:
        conch(p, 122, base - 4, 20, 56, .06, 2, 4), round_window(p, 131, base - 21, 4)
        conch(p, 70, base, 50, 122, -.03, 1)
        cx, corals, pearls = 70, ((18, 4, 24), (134, 7, 18), (106, 8, 14)), ((30, 8), (96, 9))
        for x in (44, 97):
            round_window(p, x, base - 30, 6)
        round_window(p, 70, base - 68, 5)
    elif level == 2:
        conch(p, 172, base - 5, 34, 94, .05, 2), round_window(p, 166, base - 26, 6), round_window(p, 186, base - 30, 5)
        conch(p, 24, base - 4, 17, 52, -.06, 4, 4), round_window(p, 24, base - 20, 4)
        conch(p, 90, base, 62, 158, -.02, 1)
        cx, corals, pearls = 90, ((10, 7, 20), (150, 9, 24), (204, 7, 28), (128, 11, 16)), ((48, 10), (118, 11), (190, 9))
        for x, y in ((56, 36), (124, 36), (74, 88), (104, 88)):
            round_window(p, x, base - y, 6)
    else:
        for x, s in ((46, -1), (246, 1)):
            conch(p, x, base - 6, 38, 124, s * .04, x), round_window(p, x - 12, base - 32, 6), round_window(p, x + 13, base - 32, 6), round_window(p, x, base - 70, 5)
        conch(p, 146, base, 76, 200, 0., 1, 6)
        cx, corals, pearls = 146, ((10, 7, 26), (86, 10, 26), (208, 10, 26), (282, 7, 26)), ((66, 11), (110, 12), (184, 12), (228, 11))
        for x, y, r in ((102, 46, 7), (190, 46, 7), (124, 108, 7), (168, 108, 7), (146, 112, 6), (146, 156, 5)):
            round_window(p, x, base - y, r)
    shell_door(p, cx, base + 1, 22 + level * 2, 32 + level * 3)
    if level > 2:
        lamp(p, cx - 26, base - 34), lamp(p, cx + 26, base - 34)
    steps(p, cx, base + 1, 14 + level)
    for i, (x, d, t) in enumerate(corals):
        coral(p, x, base + d, t, i + level, REEF if i % 2 == 0 else CAP)
    for x, d in pearls:
        pearl(p, x, base + d - 3)
    grass(p, 6, cx - 28, base + 10), grass(p, cx + 28, w - 6, base + 10)
    return p


def grotto(level):
    """Establo del arrecife: una caracola tumbada con la boca llena de paja."""
    w, h = ((126, 116), (160, 138))[level - 1]
    p = Build(w, h, 120 + level)
    base, cx = h - 9, w // 2
    if level > 1:
        for s in (-1, 1):
            conch(p, cx + s * 58, base - 3, 18, 60, s * .07, s + 3, 4), round_window(p, cx + s * 58, base - 22, 4)
    r = (50, 56)[level - 1]
    conch(p, cx, base, r, (98, 118)[level - 1], .04, 5, 4)
    wide, tall = (17, 21)[level - 1], (33, 39)[level - 1]
    mouth(p, cx, base + 2, wide, tall, None, True), ring_arch(p, cx, base + 2, wide, tall, PEARL, 13)
    coral(p, cx - r - 4, base + 4, 24, 2), coral(p, cx + r + 4, base + 4, 20, 5, CAP)
    pearl(p, cx - wide - 11, base), pearl(p, cx + wide + 11, base)
    grass(p, 4, cx - wide - 8, base + 5), grass(p, cx + wide + 8, w - 4, base + 5)
    return p


# ---------------------------------------------------------------- porcelana
def china(p, x0, y0, x1, y1, seed=0):
    """Pared de porcelana remendada con oro, entre pies lacados."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            put(p, x, y, CHINA, 3.6 - 1.3 * (x - x0) / (x1 - x0) + .5 * math.sin(x * .2 + y * .07) - (y < y0 + 8) * 1.4)
    for k in range(2 + (x1 - x0) // 34):
        x, y = x0 + chip(k, seed) * (x1 - x0), float(y0 + 4)
        turn = chip(seed, k) * 2 - 1
        while y < y1 - 3 and x0 < x < x1 - 1:
            p.dot(x, y, GOLD[2]), p.dot(x + 1, y, GOLD[1])
            turn += chip(int(y), k, seed) * 1.6 - .8
            turn = max(-1.4, min(1.4, turn))
            x, y = x + turn, y + 1


def pagoda(p, cx, top, eave, ridge, half, lift=9, ramp=JADE):
    """Tejado de puntas levantadas: canales de teja, curva honda y alero de oro."""
    rise = eave - top
    for x in range(int(cx - half), int(cx + half) + 1):
        d = abs(x - cx)
        out = max(0, d - ridge) / (half - ridge)
        low = eave - lift * (d / half) ** 4 - 2 * math.cos(d / half * math.pi)
        high = top + rise * out ** .5 - lift * out ** 4
        for y in range(int(high), int(low) + 1):
            f = (y - high) / max(1, low - high)
            i = int(x - cx + 300 + out * (1 if x > cx else -1) * (y - top) * .25) % 6
            course = int((y - low) + 600) % 7
            t = (2, 4, 4.6, 3.4, 2, .6)[i] - .9 * (course == 0) + .5 * (course == 1) - 1.1 * (x > cx + half * .3) * (d / half) - .5 * (f < .12) + .3 * (x < cx)
            put(p, x, y, ramp, max(0, t))
        for j in range(5):
            p.dot(x, low + j, INK) if j in (0, 4) else put(p, x, low + j, GOLD, 3.2 - j - (x > cx) + (x % 6 == 2))
    beam(p, cx - ridge - 4, top - 6, cx + ridge + 5, top + 3, ramp, 1)
    for s in (-1, 1):                                                                    # cabezas de la cumbrera y campanillas
        for a, b in ((4, -6), (5, -9), (4, -12), (2, -13)):
            box(p, cx + s * (ridge + a) - 2, top + b - 1, cx + s * (ridge + a) + 3, top + b + 3, INK), box(p, cx + s * (ridge + a) - 1, top + b, cx + s * (ridge + a) + 2, top + b + 2, GOLD[2])
        x, y = cx + s * (half - 2), eave - lift + 7
        p.line((x, y - 3), (x, y), INK), box(p, x - 2, y, x + 3, y + 5, GOLD[1]), box(p, x - 1, y, x + 1, y + 4, GOLD[3])


def moon_gate(p, cx, base, r):
    """Puerta redonda de luna."""
    cy = base - r
    for y in range(cy - r - 5, base + 1):
        for x in range(cx - r - 5, cx + r + 6):
            d = math.hypot(x - cx, y - cy)
            if d <= r:
                i = (x - cx + 60) % 7
                grid = i == 0 or (y - cy + 60) % 9 == 0
                put(p, x, y, LACQUER if grid or abs(x - cx) < 1 else GLASS, (1 if x > cx else 2) if grid or abs(x - cx) < 1 else 3 - (d > r * .6) - (d > r * .85))
            elif d <= r + 4.4:
                put(p, x, y, GOLD if d > r + 3 else LACQUER, 2 - (x > cx) if d > r + 3 else 3 - (x > cx))


def storey(p, x0, x1, top, base, seed=0, bays=3, panes=True):
    china(p, x0, top, x1, base, seed)
    for i in range(bays + 1):
        x = x0 + (x1 - x0 - 6) * i // bays
        beam(p, x, top, x + 6, base, LACQUER, 0)
    beam(p, x0 - 2, base - 6, x1 + 2, base, LACQUER, 0), beam(p, x0, top + 9, x1, top + 14, LACQUER, 0)
    if panes:
        for i in range(bays):
            a, b = x0 + (x1 - x0 - 6) * i // bays + 10, x0 + (x1 - x0 - 6) * (i + 1) // bays - 4
            for y in range(top + 18, base - 10):
                for x in range(a, b):
                    e = min(x - a, b - 1 - x, y - top - 18, base - 11 - y)
                    grid = e == 0 or (x - a) % 5 == 0 or (y - top - 18) % 6 == 0
                    put(p, x, y, LACQUER if grid else GLASS, 1 if grid else 3 - (y > base - 18))
    dim(p, x0, top, x1, top + 7, .55)


def bamboo(p, x, y, n=4, tall=34, seed=0):
    for k in range(n):
        a, high = x + k * 4 + chip(k, seed) * 2, int(tall * (.7 + chip(seed, k) * .5))
        for j in range(high):
            off = (j / high) ** 2 * (chip(k, 3) * 6 - 3)
            put(p, a + off, y - j, LEAF, 1 if j % 8 == 0 else 4), put(p, a + 1 + off, y - j, LEAF, 1 if j % 8 == 0 else 2)
            if j > high * .45 and j % 5 == 0:
                s = 1 if j % 2 else -1
                for q in range(6):
                    put(p, a + off + s * q, y - j - 2 + q * .6, LEAF, 4 - q // 3)


def jade(level):
    w, h = ((152, 146), (224, 186), (296, 240))[level - 1]
    p = Build(w, h, 130 + level)
    base = h - 14
    if level == 1:
        storey(p, 30, 122, base - 52, base, 1, 3, False)
        pagoda(p, 76, base - 104, base - 46, 30, 68)
        for x in (44, 108):
            round_window(p, x, base - 24, 6)
        cx, r = 76, 15
    elif level == 2:
        storey(p, 148, 204, base - 44, base - 5, 4, 2), pagoda(p, 176, base - 84, base - 40, 18, 44, 7)
        storey(p, 56, 128, base - 104, base - 70, 2, 3), pagoda(p, 92, base - 150, base - 100, 24, 60, 9)
        storey(p, 34, 150, base - 54, base, 1, 3, False), pagoda(p, 92, base - 86, base - 48, 40, 84, 10)
        for x in (52, 132):
            round_window(p, x, base - 25, 7)
        cx, r = 92, 17
    else:
        for x, k in ((42, 4), (254, 5)):
            storey(p, x - 26, x + 27, base - 92, base - 62, k, 2), pagoda(p, x, base - 130, base - 88, 12, 38, 8)
            storey(p, x - 30, x + 31, base - 48, base - 5, k, 2), pagoda(p, x, base - 76, base - 44, 20, 46, 8)
        storey(p, 124, 173, base - 156, base - 126, 3, 2), pagoda(p, 148, base - 204, base - 152, 14, 46, 10)
        storey(p, 104, 193, base - 112, base - 74, 2, 3), pagoda(p, 148, base - 138, base - 106, 32, 68, 10)
        storey(p, 84, 213, base - 62, base, 1, 3, False), pagoda(p, 148, base - 92, base - 56, 48, 92, 12)
        for x in (102, 195):
            round_window(p, x, base - 29, 8)
        cx, r = 148, 20
    moon_gate(p, cx, base + 1, r)
    lamp(p, cx - r - 10, base - 36), lamp(p, cx + r + 10, base - 36)
    steps(p, cx, base + 1, 15 + level)
    bamboo(p, 8, base + 6, 3 + level, 34, 2), bamboo(p, w - 24, base + 7, 3 + level, 30, 5)
    planter(p, cx + r + 14, base + 4, 24, 6, 1.5), planter(p, cx - r - 38, base + 4, 24, 6, 1.5)
    grass(p, 6, cx - 28, base + 10), grass(p, cx + 28, w - 6, base + 10)
    return p


def teahouse(level):
    """Establo de porcelana."""
    w, h = ((130, 120), (164, 152))[level - 1]
    p = Build(w, h, 140 + level)
    base, cx = h - 9, w // 2
    half = (42, 54)[level - 1]
    if level > 1:
        storey(p, cx - 26, cx + 27, base - 92, base - 62, 4, 3), pagoda(p, cx, base - 128, base - 88, 16, 46, 8)
    storey(p, cx - half, cx + half + 1, base - 48, base, 2, 4, False), pagoda(p, cx, base - (92, 80)[level - 1], base - 42, (24, 34)[level - 1], half + 18, 9)
    wide, tall = (17, 21)[level - 1], (31, 34)[level - 1]
    mouth(p, cx, base + 2, wide, tall, None, True), ring_arch(p, cx, base + 2, wide, tall, LACQUER)
    for s in (-1, 1):
        round_window(p, cx + s * (half - 11), base - 20, 5)
    bamboo(p, 4, base + 3, 3, 26, 2), grass(p, 4, cx - wide - 6, base + 5), grass(p, cx + wide + 8, w - 4, base + 5)
    return p


HOUSES = dict(dunes=dunes, forge=forge, reef=reef, jade=jade)
BARNS = dict(dunes=caravan, forge=foundry, reef=grotto, jade=teahouse)
ALL = {**{'cabin_%s_%d' % (n, k): (lambda f=f, k=k: f(k)) for n, f in HOUSES.items() for k in (1, 2, 3)}, **{'barn_%s_%d' % (n, k): (lambda f=f, k=k: f(k)) for n, f in BARNS.items() for k in (1, 2)}}
if __name__ == '__main__':
    save(ALL)
