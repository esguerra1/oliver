"""Las otras arquitecturas de la isla: torre arcana, casa seta y salón del norte; y los establos que les van.

  python3 tools/world/styles.py      assets/world/props/{cabin_*, barn_*}.png y sus máscaras para teñir

Cada estilo tiene su idea: la arcana sube en torres redondas, la seta es toda curva y el salón del norte es un tejado hasta el suelo.
Los niveles crecen sumando cuerpos, nunca estirando el mismo. Las piezas de obra están en houses.py.
"""
import math

from houses import (ASHLAR, CAP, DARK, DUSK, FLESH, GLASS, GOLD, INK, LEAF, PLANK, SLATE, STONE, STRAW, TRIM, WOOD, Build, barge, barrel, beam, body, boards, bloom,
                    box, chimney, chip, cone, deck, dim, door, finial, gable_roof, grass, ivy, lamp, planter, put, rail, round_wall, save, slant, stones, window)


# ---------------------------------------------------------------- piezas
def ashlar(p, x0, y0, x1, y1):
    """Sillares a hueso: hiladas iguales, junta fina."""
    for y in range(int(y0), int(y1)):
        row, v = divmod(int(y1 - 1 - y), 9)
        for x in range(int(x0), int(x1)):
            u = x - int(x0) + (row % 2) * 8
            i, k = u % 16, u // 16
            t = 3 + (chip(row, k, 4) > .7) - (chip(row, k, 9) > .78) + (v == 7 or i == 1) - (v == 0 and i > 2)
            put(p, x, y, ASHLAR, 1 if v == 8 or i == 0 else t - 2 * (y - y0 < 4))


def band(p, cx, y, r, ramp=GOLD, tall=4, sag=4):
    """Imposta que abraza un muro redondo."""
    for x in range(int(cx - r), int(cx + r) + 1):
        s = sag * math.sqrt(max(0, 1 - ((x - cx) / (r + .5)) ** 2))
        for j in range(tall + 2):
            edge = j in (0, tall + 1)
            p.dot(x, y + j + s, INK) if edge else put(p, x, y + j + s, ramp, (len(ramp) - 1) * (.8 - .22 * (j - 1)) - (x > cx + r * .4) - (x > cx + r * .75))


def arch(p, cx, y0, w, h, sill=True):
    """Ventana apuntada con vidriera."""
    for y in range(y0 - 3, y0 + h + 3):
        for x in range(int(cx - w / 2) - 3, int(cx + w / 2) + 4):
            up = max(0, y0 + w * .55 - y) / (w * .75)
            half = w / 2 * math.sqrt(max(0, 1 - up * up))
            d = abs(x - cx) - half
            if y < y0 + h and d <= 0 and up < 1:
                lead = abs(x - cx) < .6 or (y - y0) % 6 == 5
                put(p, x, y, GLASS, 0 if lead else 3 - (y - y0) * 2 // h + (x < cx))
            elif d <= 2.6 and up < 1.32 and y < y0 + h + 2:
                put(p, x, y, GOLD, 2 - (x > cx)) if d < 1.6 else p.dot(x, y, INK)
    if sill:
        beam(p, cx - w / 2 - 4, y0 + h, cx + w / 2 + 5, y0 + h + 5, STONE, 1)


def tower(p, cx, base, top, r, peak, over=9, seed=0, roof=DUSK, lights=()):
    """Torre redonda: zócalo, sillares, imposta dorada y chapitel."""
    round_wall(p, cx, base, top, r + 2, r, ASHLAR, seed)
    band(p, cx, base - 9, r + 4, STONE, 7), band(p, cx, base - 15, r + 2, GOLD, 2)
    band(p, cx, top + 10, r + 1, GOLD, 2)
    for x, y, w, h in lights:
        arch(p, x, y, w, h)
    dim(p, cx - r - 1, top, cx + r + 2, top + 9, .58)
    cone(p, cx, peak, top, r + over, roof)
    finial(p, cx, peak + 2)


def steps(p, cx, y, wide=17):
    for j in range(3):
        beam(p, cx - wide - j * 2, y + j * 4, cx + wide + 1 + j * 2, y + 5 + j * 4, STONE, 1 - (j == 2))


def crystal(p, x, y, tall=13):
    """Cristal de éter que flota en su pie de oro."""
    for j in range(tall):
        w = 3.4 * (1 - abs(j - tall * .4) / (tall * .62))
        for i in range(int(-w), int(w) + 1):
            p.dot(x + i, y - tall - 4 + j, ((120, 236, 226) if i < 0 else (70, 170, 206)) if abs(i) < int(w) or w < 1 else (38, 74, 120))
    p.dot(x - 1, y - tall, (236, 255, 250))
    beam(p, x - 4, y - 3, x + 5, y + 1, GOLD, -1)


def stem(p, cx, base, top, r0, r1, seed=0):
    """Pie de seta: fibras que suben, más ancho abajo."""
    for y in range(int(top), int(base) + 5):
        t = min(1, (base - y) / (base - top))
        r = r0 + (r1 - r0) * math.sin(max(0, t) * math.pi / 2)
        for x in range(int(cx - r), int(cx + r) + 1):
            u = (x - cx) / (r + .5)
            if y > base + 4 * math.sqrt(max(0, 1 - u * u)):
                continue
            fibre = math.sin(u * 17 + math.sin(y * .09 + seed) * .9 + seed)
            put(p, x, y, FLESH, 3.7 - 2.3 * max(0, u + .1) ** 1.2 - 1.2 * (u < -.9) + .9 * (fibre > .86) - .9 * (fibre < -.84) - 1.4 * (y > base - 4))


def cap(p, cx, top, eave, r, seed=0, ramp=CAP):
    """Sombrero: cúpula con lunares que siguen la curva, borde grueso y laminillas en sombra."""
    high = eave - top
    spots = [(-.52, .42, .17), (.05, .72, .2), (.5, .36, .16), (-.12, .2, .12), (-.8, .12, .1), (.82, .1, .09), (.28, .1, .08), (.34, .74, .09), (-.4, .78, .1)]
    for x in range(int(cx - r), int(cx + r) + 1):                                         # laminillas
        u = (x - cx) / (r + .5)
        lip = 7 * math.sqrt(1 - u * u)
        for y in range(int(eave - 6), int(eave + lip) + 1):
            p.dot(x, y, FLESH[0] if int(math.asin(u) * 15 + 60) % 2 else tuple(int(c * .66) for c in FLESH[0]))
    for y in range(int(top), int(eave) + 8):
        for x in range(int(cx - r) - 2, int(cx + r) + 3):
            u = (x - cx) / (r + .5)
            if abs(u) > 1:
                continue
            arc = math.sqrt(1 - u * u)
            v = (eave + 1 - y) / high
            if v > arc ** .8 or y > eave - 3 + 6 * arc:
                continue
            z = math.sqrt(max(0, 1 - min(1, u * u + max(0, v) ** 2)))
            t = 3 - 1.5 * u + 1.5 * max(0, v) + .6 * z - 1.1 * (v < .1) - .9 * (y > eave - 5 + 6 * arc) - 1.2 * (u > .72) + .5 * (chip(x // 3, y // 2, seed) > .86)
            put(p, x, y, ramp, max(0, t))
            for a, b, s in spots:
                a += .06 * math.sin(seed * 3 + a * 9)
                d = math.hypot((u - a) / (s * max(.4, math.sqrt(1 - a * a))), (v - b) / (s * 1.15 * max(.45, math.sqrt(max(0, 1 - b * b)))))
                if d < 1:
                    p.dot(x, y, FLESH[5 if d < .72 and u - a < 0 else 4 if d < .74 else 2])
    for i in range(int(r * 1.1)):                                                        # musgo en lo alto
        x = cx + (chip(i, seed) * 1.2 - .6) * r
        y = eave + 1 - high * math.sqrt(max(0, 1 - ((x - cx) / r) ** 2)) ** .8 + chip(i, 5) * 4
        put(p, x, y, LEAF, 2 + chip(i, 3) * 3)


def round_window(p, cx, cy, r):
    for y in range(cy - r - 4, cy + r + 5):
        for x in range(int(cx) - r - 4, int(cx) + r + 5):
            d = math.hypot(x - cx, y - cy)
            if d <= r + 3.4:
                lead = abs(x - cx) < .7 or abs(y - cy) < .7
                p.dot(x, y, INK) if d > r + 2.6 else put(p, x, y, WOOD, 4 - (x > cx) - (y > cy)) if d > r else put(p, x, y, GLASS, 0 if lead else 3 - (y > cy) + (x < cx and y < cy))


def mouth(p, cx, base, wide, tall, leaf=None, arched=False):
    """Portón abierto: penumbra y paja dentro; `leaf`, color de las dos hojas."""
    for y in range(base - tall, base + 1):
        for x in range(cx - wide, cx + wide + 1):
            if arched and math.hypot((x - cx) / (wide + .5), min(0, y - base + tall - wide * .8) / (wide * .8)) > 1:
                continue
            put(p, x, y, DARK, (y - base + tall) / tall * 2.4)
            if y > base - 5 - 5 * math.sqrt(max(0, 1 - ((x - cx + 3) / wide) ** 2)) - 3 * chip(x, 3):
                put(p, x, y, STRAW, 1 + 3 * chip(x // 2, y, 5) + (y < base - 8))
    if leaf is None:
        return
    beam(p, cx - wide - 5, base - tall - 5, cx + wide + 6, base - tall + 1, lit=1)
    for side in (-1, 1):
        x = cx + side * (wide + wide // 2 + 2)
        a, b = x - wide // 2 - 2, x + wide // 2 + 2
        boards(p, a, base - tall, b, base, leaf, 5, 0)
        slant(p, (a + 1, base - 3), (b - 2, base - tall + 3), 4, TRIM), slant(p, (b - 2, base - 3), (a + 1, base - tall + 3), 4, TRIM)
        for c in ((a, base - tall, b, base - tall + 4), (a, base - 4, b, base), (a, base - tall, a + 4, base), (b - 4, base - tall, b, base)):
            beam(p, *c, TRIM)


def ring_arch(p, cx, base, wide, tall, ramp, n=11):
    """Dovelas de un arco."""
    spring = base - tall + wide * .8
    for y in range(base - tall - 6, base + 1):
        for x in range(cx - wide - 6, cx + wide + 7):
            d = math.hypot((x - cx) / (wide + .5), min(0, y - spring) / (wide * .8))
            if 1 < d < 1 + 5.5 / wide:
                a = (math.atan2(y - spring, x - cx) / -math.pi) * n if y < spring else (y - spring) / 7
                edge = d > 1 + 4.6 / wide or a % 1 < .14
                p.dot(x, y, INK) if edge else put(p, x, y, ramp, len(ramp) - 2 - (x > cx))


def shield(p, cx, cy, r, ramp):
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = math.hypot(x - cx, y - cy)
            if d <= r + .3:
                p.dot(x, y, INK) if d > r - .8 else put(p, x, y, GOLD if d < 2.4 or d > r - 2.2 else ramp if (x < cx) == (y < cy) else TRIM, 2 + (x < cx) * (d < 2.4))


def hall(p, cx, hw, base, rise, deep, roof, skin, lift=6):
    """Nave de tejado a dos aguas hasta casi el suelo, con la fachada de tablas y las cabezas de viga cruzadas."""
    top = base - lift - rise
    f = lambda d: top + rise * (d / hw) ** .86
    boards(p, cx - hw + 4, 0, cx + hw - 3, base - 3, skin, 6, 10, lambda x: f(abs(x - cx)) + 2)
    gable_roof(p, cx, hw, f, lambda d: deep * (1 - .25 * d / hw), roof)
    stones(p, cx - hw + 6, base - 6, cx + hw - 5, base + 1, tall=6, seed=hw)
    beam(p, cx - 2, top - deep - 1, cx + 4, top + 2, lit=1)
    barge(p, cx, hw, f, 6, WOOD)
    for side in (-1, 1):                                                                  # cabezas talladas
        slant(p, (cx - side * 2, top + 6), (cx + side * 11, top - 15), 5, WOOD, 1)
        for q, (a, b) in enumerate(((11, -15), (14, -17), (17, -16), (18, -13))):
            box(p, cx + side * a - 2, top + b - 1, cx + side * a + 3, top + b + 3, INK), box(p, cx + side * a - 1, top + b, cx + side * a + 2, top + b + 2, GOLD[2 if q < 3 else 3])
    return top, f


# ---------------------------------------------------------------- torre arcana
def arcane_1():
    p = Build(156, 176, 11)
    base = 162
    tower(p, 122, base - 6, 96, 17, 54, 7, 3, lights=((122, 112, 7, 12),))
    tower(p, 72, base, 84, 40, 14, 10, 1, lights=((44, 108, 8, 14), (100, 108, 8, 14)))
    door(p, 72, base + 2, 20, 33)
    lamp(p, 54, base - 31), lamp(p, 90, base - 31)
    steps(p, 72, base + 1)
    planter(p, 20, base + 4, 30, 6, 1.4), planter(p, 96, base + 4, 34, 6, 1.4)
    ivy(p, 34, base, 46, 3), grass(p, 10, 48, base + 9), grass(p, 98, 146, base + 9)
    return p


def arcane_2():
    p = Build(212, 206, 12)
    base = 192
    body(p, 104, 184, base - 3, 32, 44, DUSK, bays=1, windows=(), skin=ashlar)
    arch(p, 144, base - 41, 9, 16), arch(p, 170, base - 41, 9, 16)
    tower(p, 182, base + 1, 104, 18, 60, 7, 5, lights=((182, 120, 7, 12), (182, 150, 7, 12)))
    tower(p, 32, base - 4, 82, 20, 34, 8, 7, lights=((32, 100, 8, 13), (32, 138, 8, 13)))
    tower(p, 92, base + 2, 96, 42, 20, 11, 1, lights=((64, 122, 9, 15), (120, 122, 9, 15)))
    arch(p, 92, 112, 10, 15, False)
    door(p, 92, base + 4, 22, 35)
    lamp(p, 72, base - 30), lamp(p, 112, base - 30)
    steps(p, 92, base + 3)
    planter(p, 130, base + 4, 48, 7, 1.6), crystal(p, 56, base + 8), crystal(p, 128, base + 10)
    ivy(p, 14, base - 4, 52, 2), ivy(p, 198, base, 40, 6), grass(p, 8, 50, base + 9), grass(p, 136, 204, base + 11)
    return p


def arcane_3():
    p = Build(284, 252, 13)
    base = 238
    for x0, x1 in ((44, 110), (172, 238)):
        body(p, x0, x1, base - 3, 38, 46, DUSK, bays=1, windows=(), skin=ashlar)
        arch(p, (x0 + x1) // 2 - 8 if x0 < 100 else (x0 + x1) // 2 + 8, base - 48, 10, 19)
    for cx, seed in ((30, 5), (252, 8)):
        tower(p, cx, base, 118, 21, 66, 8, seed, lights=((cx, 136, 8, 14), (cx, 178, 8, 14)))
    round_wall(p, 141, 128, 78, 29, 27, ASHLAR, 9)                                        # cuerpo alto, el observatorio
    band(p, 141, 88, 28, GOLD, 2)
    for x in (122, 141, 160):
        arch(p, x, 100 + (x == 141) * 3, 8, 14, False)
    dim(p, 112, 78, 171, 88, .58)
    cone(p, 141, 18, 78, 38, DUSK), finial(p, 141, 20)
    tower(p, 141, base + 2, 136, 46, 106, 10, 1, lights=((110, 164, 10, 17), (172, 164, 10, 17)))
    box(p, 113, 104, 170, 128, INK), round_wall(p, 141, 126, 98, 29, 29, ASHLAR, 9)       # asoma sobre el faldón
    for x in (122, 141, 160):
        arch(p, x, 100 + (x == 141) * 3, 8, 14, False)
    band(p, 141, 122, 31, GOLD, 3)
    arch(p, 141, 156, 11, 16, False)
    door(p, 141, base + 4, 24, 37)
    lamp(p, 120, base - 32), lamp(p, 162, base - 32)
    steps(p, 141, base + 3, 20)
    planter(p, 60, base + 4, 44, 7, 1.7), planter(p, 180, base + 4, 44, 7, 1.7)
    crystal(p, 110, base + 10, 16), crystal(p, 173, base + 10, 16)
    ivy(p, 12, base, 62, 2), ivy(p, 270, base, 54, 6), ivy(p, 98, base - 2, 30, 4)
    grass(p, 8, 104, base + 10), grass(p, 178, 276, base + 10)
    return p


# ---------------------------------------------------------------- casa seta
def shroom_1():
    p = Build(150, 138, 21)
    base = 126
    chimney(p, 112, 52, 14, 13)
    stem(p, 74, base, 62, 40, 31, 1)
    dim(p, 36, 62, 112, 84, .62)
    cap(p, 74, 16, 72, 62, 1)
    door(p, 74, base + 2, 20, 32)
    round_window(p, 48, 98, 6), round_window(p, 100, 98, 6)
    lamp(p, 58, 88), lamp(p, 90, 88)
    steps(p, 74, base + 1, 14)
    planter(p, 100, base + 5, 30, 6, 1.5)
    grass(p, 18, 56, base + 8), grass(p, 94, 136, base + 9), bloom(p, 22, base + 7, 24, 1.2)
    return p


def shroom_2():
    p = Build(216, 176, 22)
    base = 164
    stem(p, 162, base - 6, 104, 30, 23, 4)
    dim(p, 130, 104, 196, 120, .62)
    cap(p, 162, 72, 112, 45, 4)
    round_window(p, 166, 136, 6)
    chimney(p, 124, 56, 18, 15)
    stem(p, 82, base, 78, 47, 37, 1)
    dim(p, 36, 78, 128, 104, .62)
    cap(p, 82, 20, 90, 74, 1)
    door(p, 82, base + 2, 22, 35)
    round_window(p, 51, 122, 7), round_window(p, 113, 122, 7), round_window(p, 82, 110, 5)
    lamp(p, 64, 122), lamp(p, 100, 122)
    deck(p, 46, 118, base + 1, 9, 82), rail(p, 46, 64, base + 1), rail(p, 101, 119, base + 1)
    planter(p, 130, base + 2, 52, 7, 1.7)
    stem(p, 20, base + 6, 138, 7, 5, 2), cap(p, 20, 126, 141, 15, 6)
    grass(p, 6, 44, base + 10), grass(p, 124, 206, base + 10), ivy(p, 188, base - 6, 36, 3)
    return p


def shroom_3():
    p = Build(284, 222, 23)
    base = 210
    stem(p, 228, base - 4, 128, 36, 27, 4)
    dim(p, 190, 128, 268, 148, .62)
    cap(p, 228, 90, 138, 53, 4)
    round_window(p, 236, 170, 7)
    stem(p, 52, base - 6, 104, 29, 21, 7)
    dim(p, 22, 104, 84, 124, .62)
    cap(p, 52, 66, 113, 48, 7)
    round_window(p, 46, 140, 6), round_window(p, 46, 174, 6)
    chimney(p, 192, 66, 22, 17)
    stem(p, 140, base, 96, 55, 44, 1)
    dim(p, 84, 96, 196, 126, .6)
    cap(p, 140, 20, 110, 88, 1)
    for y in range(138, 147):                                                            # balcón corrido
        for x in range(92, 189):
            s = 6 * math.sqrt(max(0, 1 - ((x - 140) / 48.5) ** 2))
            put(p, x, y + s, WOOD, (0, 5, 4, 3, 2, 1, 1, 0, 0)[y - 138] - (x > 160))
    for x in range(94, 188, 8):
        s = 6 * math.sqrt(max(0, 1 - ((x - 140) / 48.5) ** 2))
        beam(p, x, 128 + s, x + 3, 139 + s, lit=1)
    for x in range(92, 189):
        s = 6 * math.sqrt(max(0, 1 - ((x - 140) / 48.5) ** 2))
        put(p, x, 127 + s, WOOD, 5), put(p, x, 128 + s, WOOD, 3), put(p, x, 129 + s, WOOD, 0)
    round_window(p, 140, 126, 7)
    door(p, 140, base + 2, 24, 37)
    round_window(p, 104, 170, 7), round_window(p, 176, 170, 7)
    lamp(p, 120, 166), lamp(p, 160, 166)
    deck(p, 96, 184, base + 1, 10, 140), rail(p, 96, 120, base + 1), rail(p, 161, 185, base + 1)
    planter(p, 196, base + 3, 56, 7, 1.7)
    for x, y, r, k in ((18, base + 7, 14, 6), (36, base + 9, 10, 2), (266, base + 7, 13, 3)):
        stem(p, x, y, y - r * 1.4, r * .48, r * .34, k), cap(p, x, y - r * 2.2, y - r * 1.2, r, k)
    grass(p, 4, 88, base + 4), grass(p, 192, 278, base + 6), ivy(p, 258, base - 4, 44, 3)
    return p


# ---------------------------------------------------------------- salón del norte
def north_1():
    p = Build(148, 174, 31)
    cx, base = 74, 160
    chimney(p, 106, 112, 60, 14)
    hall(p, cx, 52, base, 88, 34, SLATE, PLANK)
    beam(p, cx - 27, base - 44, cx + 28, base - 37, lit=1)
    round_window(p, cx, base - 62, 7)
    door(p, cx, base - 1, 20, 31)
    shield(p, cx - 24, base - 24, 8, CAP), shield(p, cx + 24, base - 24, 8, DUSK)
    lamp(p, cx - 15, base - 30), lamp(p, cx + 15, base - 30)
    deck(p, 46, 102, base + 1, 9, cx)
    barrel(p, 24, base + 6), grass(p, 8, 46, base + 9), grass(p, 102, 142, base + 9), bloom(p, 108, base + 8, 24, 1.2)
    return p


def north_2():
    p = Build(212, 204, 32)
    base = 190
    hall(p, 162, 38, base - 6, 62, 30, SLATE, PLANK)
    round_window(p, 166, base - 34, 6)
    chimney(p, 120, 124, 66, 16)
    cx = 84
    hall(p, cx, 64, base, 108, 42, SLATE, PLANK)
    for y in (base - 46, base - 78):
        beam(p, cx - (40 if y > base - 60 else 22), y, cx + (41 if y > base - 60 else 23), y + 7, lit=1)
    round_window(p, cx, base - 60, 8)
    door(p, cx, base - 1, 24, 35)
    window(p, cx - 33, base - 31, 9, 11), window(p, cx + 34, base - 31, 9, 11)
    lamp(p, cx - 18, base - 33), lamp(p, cx + 18, base - 33)
    deck(p, 42, 126, base + 1, 10, cx), rail(p, 42, 66, base + 1), rail(p, 103, 127, base + 1)
    barrel(p, 142, base + 7), barrel(p, 156, base + 5)
    grass(p, 6, 42, base + 11), grass(p, 128, 206, base + 10), ivy(p, 192, base - 8, 26, 4)
    return p


def north_3():
    p = Build(288, 240, 33)
    base = 226
    for cx, k in ((46, 1), (242, 2)):
        hall(p, cx, 42, base - 7, 72, 32, SLATE, PLANK)
        round_window(p, cx, base - 40, 7), shield(p, cx - 16, base - 20, 7, CAP if k == 1 else DUSK), shield(p, cx + 16, base - 20, 7, DUSK if k == 1 else CAP)
    chimney(p, 190, 148, 80, 18)
    cx = 144
    top, _ = hall(p, cx, 80, base, 132, 52, SLATE, PLANK)
    for y, w in ((base - 56, 52), (base - 92, 30)):
        beam(p, cx - w, y, cx + w + 1, y + 8, lit=1)
    for a, b in (((-44, -50), (-18, -84)), ((44, -50), (18, -84))):
        slant(p, (cx + a[0], base + a[1]), (cx + b[0], base + b[1]), 5, WOOD)
    round_window(p, cx, base - 72, 9), round_window(p, cx, base - 104, 5)
    door(p, cx, base - 1, 30, 41)
    window(p, cx - 42, base - 34, 11, 13), window(p, cx + 43, base - 34, 11, 13)
    shield(p, cx - 24, base - 30, 8, CAP), shield(p, cx + 24, base - 30, 8, DUSK)
    lamp(p, cx - 24, base - 48), lamp(p, cx + 24, base - 48)
    deck(p, 92, 196, base + 1, 11, cx), rail(p, 92, 122, base + 1), rail(p, 167, 197, base + 1)
    barrel(p, 82, base + 8), barrel(p, 208, base + 8)
    grass(p, 6, 90, base + 4), grass(p, 200, 282, base + 4), ivy(p, 10, base - 8, 24, 4), ivy(p, 276, base - 8, 22, 6)
    return p


# ---------------------------------------------------------------- establos
def rotunda(level):
    """Establo redondo: muro bajo de sillares, galería de postes y chapitel con linterna."""
    r = (42, 54)[level - 1]
    p = Build(r * 2 + 34, (124, 152)[level - 1], 40 + level)
    cx, base = p.w // 2, p.h - 9
    top = base - (38, 46)[level - 1]
    round_wall(p, cx, base, top, r, r - 1, PLANK, 3)
    for k in range(-4, 5):                                                               # tablas de pie
        x = cx + math.sin(k / 9 * math.pi) * (r - 2)
        beam(p, x - 2, top, x + 3, base - 4, WOOD)
    band(p, cx, base - 9, r + 1, STONE, 7)
    dim(p, cx - r, top, cx + r + 1, top + 10, .6)
    cone(p, cx, top - (58, 72)[level - 1], top + 1, r + 9, SLATE)
    tall, wide = (30, 36)[level - 1], (15, 19)[level - 1]
    mouth(p, cx, base + 3, wide, tall, None, True), ring_arch(p, cx, base + 3, wide, tall, TRIM)
    for side in (-1, 1):
        round_window(p, cx + side * (r - 14), base - 20, 5)
    y = top - (40, 52)[level - 1]
    boards(p, cx - 8, y - 12, cx + 9, y + 6, TRIM, 4, 2), box(p, cx - 8, y - 12, cx - 7, y + 6, INK), box(p, cx + 8, y - 12, cx + 9, y + 6, INK)
    cone(p, cx, y - 27, y - 12, 13, SLATE, (6, 5)), finial(p, cx, y - 25)
    if level > 1:
        lamp(p, cx - wide - 10, base - 30), lamp(p, cx + wide + 10, base - 30)
    grass(p, 6, cx - wide - 4, base + 5), grass(p, cx + wide + 6, p.w - 6, base + 5)
    return p


def burrow(level):
    """Establo seta: un sombrero enorme y una boca redonda llena de paja."""
    r = (58, 72)[level - 1]
    p = Build(r * 2 + (14, 40)[level - 1], (112, 138)[level - 1], 50 + level)
    cx, base = r + 7, p.h - 9
    if level > 1:
        stem(p, p.w - 26, base - 1, base - 46, 15, 11, 5), cap(p, p.w - 27, base - 72, base - 40, 25, 5), round_window(p, p.w - 25, base - 21, 4)
    stem(p, cx, base, base - 58, r - 20, r - 26, 2)
    dim(p, cx - r + 18, base - 58, cx + r - 17, base - 36, .62)
    cap(p, cx, base - (98, 122)[level - 1], base - (42, 50)[level - 1], r, 3)
    wide, tall = (16, 20)[level - 1], (31, 37)[level - 1]
    mouth(p, cx, base + 3, wide, tall, None, True), ring_arch(p, cx, base + 3, wide, tall, TRIM)
    for side in (-1, 1):
        lamp(p, cx + side * (wide + 11), base - 32)
    grass(p, 6, cx - wide - 4, base + 5), grass(p, cx + wide + 6, p.w - 6, base + 5), bloom(p, cx + wide + 10, base + 4, 20, 1.2)
    return p


def byre(level):
    """Establo del norte: nave de tejado hasta el suelo."""
    hw = (50, 62)[level - 1]
    p = Build(hw * 2 + 30, (132, 160)[level - 1], 60 + level)
    cx, base = p.w // 2, p.h - 8
    hall(p, cx, hw, base, (76, 94)[level - 1], (26, 32)[level - 1], SLATE, PLANK)
    wide, tall = (14, 17)[level - 1], (28, 32)[level - 1]
    beam(p, cx - wide * 2, base - tall - 10, cx + wide * 2 + 1, base - tall - 4, lit=1)
    mouth(p, cx, base, wide, tall, PLANK)
    round_window(p, cx, base - tall - 22, 6)
    if level > 1:
        shield(p, cx, base - tall - 40, 6, CAP)
    grass(p, 4, cx - wide * 2 - 4, base + 2), grass(p, cx + wide * 2 + 6, p.w - 4, base + 2)
    return p


ALL = {'cabin_arcane_1': arcane_1, 'cabin_arcane_2': arcane_2, 'cabin_arcane_3': arcane_3, 'cabin_shroom_1': shroom_1, 'cabin_shroom_2': shroom_2, 'cabin_shroom_3': shroom_3,
       'cabin_north_1': north_1, 'cabin_north_2': north_2, 'cabin_north_3': north_3, **{'barn_%s_%d' % (n, k): (lambda f=f, k=k: f(k)) for n, f in (('round', rotunda), ('shroom', burrow), ('north', byre)) for k in (1, 2)}}
if __name__ == '__main__':
    save(ALL)
